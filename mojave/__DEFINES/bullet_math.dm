// This file contains all the math + data structures used for realistic ricochets and any procs / overrides needed

#define BM_LINE(sx,sy,ex,ey) list(sx,sy,ex,ey)
#define INDICE_STARTX 1
#define INDICE_STARTY 2
#define INDICE_ENDX 3
#define INDICE_ENDY 4
#define DIR_N "1"
#define DIR_E "2"
#define DIR_S "4"
#define DIR_W "8"

/datum/hitbox
	var/list/hitboxLines = list()
	var/datum/weakref/parentRef

/datum/hitbox/New(atom/parent)
	if(parent)
		parentRef = parent.create_weakref()

/datum/hitbox/proc/getRelevantLines(atom/parent, list/incoming)
	return hitboxLines

// wx , wy and angle are pointer outputs. Returns TRUE (1) if no edge intersected, FALSE (0) on hit.
/datum/hitbox/proc/getPointOfCollision(list/incoming, wx, wy, angle, atom/override_parent)
	var/atom/parent = override_parent || parentRef?.resolve()
	if(parent == null)
		return 1
	var/xTranslation = (parent.x - 1) * 32
	var/yTranslation = (parent.y - 1) * 32
	var/inc_sx = incoming[INDICE_STARTX]
	var/inc_sy = incoming[INDICE_STARTY]
	var/inc_dx = incoming[INDICE_ENDX] - inc_sx
	var/inc_dy = incoming[INDICE_ENDY] - inc_sy
	var/list/collisions = list()
	for (var/list/line in getRelevantLines(parent, incoming))
		var/sx = line[INDICE_STARTX] + xTranslation
		var/sy = line[INDICE_STARTY] + yTranslation
		var/ex = line[INDICE_ENDX] + xTranslation
		var/ey = line[INDICE_ENDY] + yTranslation
		var/wall_dx = ex - sx
		var/wall_dy = ey - sy

		/*---------------------------------------
		* 1.  Intersection test                *
		*--------------------------------------*/

		var/denominator = (inc_dy * wall_dx) - (inc_dx * wall_dy)
		if (!denominator) // lines are parallel or degenerate
			continue

		var/firstRatio  = (inc_dx * (sy - inc_sy) - inc_dy * (sx - inc_sx)) / denominator
		var/secondRatio = (wall_dx * (sy - inc_sy) - wall_dy * (sx - inc_sx)) / denominator

		// ensure bullet is actually in our segment.
		if (firstRatio >= 0 && firstRatio <= 1 && secondRatio >= 0 && secondRatio <= 1)
			var/lx = sx + firstRatio * wall_dx
			var/ly = sy + firstRatio * wall_dy
			var/dot = inc_dx * wall_dx + inc_dy * wall_dy
			if(dot < 0)
				wall_dx = -wall_dx
				wall_dy = -wall_dy
				dot = -dot
			var/relativeangle = -arctan(dot, inc_dx * wall_dy - inc_dy * wall_dx)
			collisions += 0
			collisions[length(collisions)] = list(lx, ly, relativeangle, (inc_sx - lx)**2 + (inc_sy - ly)**2)

	for(var/i = 1 to length(collisions)-1)
		if(collisions[i][4] > collisions[i+1][4])
			var/temp = collisions[i+1]
			collisions[i+1] = collisions[i]
			collisions[i] = temp
			if(i > 1) i--

	//  No edge intersected the incoming line
	if(length(collisions))
		*wx = collisions[1][1]
		*wy = collisions[1][2]
		*angle = collisions[1][3]
	return length(collisions) == 0

/datum/hitbox/directional
	hitboxLines = list(
		DIR_N = list(
			BM_LINE(0,0,0,32),
			BM_LINE(0,32,32,32),
			BM_LINE(32,32,32,0),
			BM_LINE(32,0,0,0),
		),
		DIR_E = list(
			BM_LINE(0,0,0,32),
			BM_LINE(0,32,32,32),
			BM_LINE(32,32,32,0),
			BM_LINE(32,0,0,0),
		),
		DIR_S = list(
			BM_LINE(0,0,0,32),
			BM_LINE(0,32,32,32),
			BM_LINE(32,32,32,0),
			BM_LINE(32,0,0,0),
		),
		DIR_W = list(
			BM_LINE(0,0,0,32),
			BM_LINE(0,32,32,32),
			BM_LINE(32,32,32,0),
			BM_LINE(32,0,0,0),
		),
	)

/datum/hitbox/directional/getRelevantLines(atom/parent, list/incoming)
	return hitboxLines["[parent.dir]"]

/atom
	var/datum/hitbox/atomHitbox = null
	// AI EDIT: was a plain "var/bIntegrity = 100" - a second, disconnected integrity number that never
	// matched what the atom's real health/damage system (atom_integrity/max_integrity, code/game/atom/
	// atoms.dm) showed or did, even for things that DO track real integrity (most /obj/structure and /obj/
	// machinery). Replaced with getBIntegrity()/setBIntegrity()/getBIntegrityMax() below - they read/write
	// through to atom_integrity when the atom actually uses_integrity (so shooting a structure/machine
	// enough now really damages and can break it through DD's own system, not just a hidden number), and
	// fall back to this standalone var otherwise - which covers both the bullet itself (a projectile never
	// sets uses_integrity) and walls (this codebase's walls don't use atom_integrity at all - they're
	// dismantled/broken through a separate mechanic).
	var/standalone_bIntegrity = 100

/// See standalone_bIntegrity above.
/atom/proc/getBIntegrity()
	if(uses_integrity)
		return atom_integrity
	return standalone_bIntegrity

/// See standalone_bIntegrity above.
/atom/proc/getBIntegrityMax()
	if(uses_integrity)
		return max_integrity
	return 100

/// See standalone_bIntegrity above. Goes through the real update_integrity() (damage overlays, breaking,
/// etc) when the atom uses_integrity, so this now has real, visible consequences instead of silently
/// tracking a number nothing else ever reads.
/atom/proc/setBIntegrity(value)
	if(uses_integrity)
		update_integrity(clamp(value, 0, max_integrity))
	else
		standalone_bIntegrity = clamp(value, 0, 100)

/turf
	var/wallIntegrity = 100

// AI EDIT: this used to also override /atom/New() (plus a bare "/atom \n atomHitbox = /datum/hitbox/standardWall"
// initializer), giving EVERY atom in the game a hitbox - mobs included. Since Impact() below diverts any hit on
// an atom with atomHitbox straight into this wall-integrity ricochet/frag/overpen math and often return TRUE
// before ever reaching the normal bullet_act()/apply_damage() path, that meant shooting a PLAYER could silently
// resolve as a "wall" hit and deal zero real damage - this matches the original bug report ("bullets... cleanly
// went through everything without doing damage") almost exactly. Scoped to walls plus other solid /obj/structure
// and /obj/machinery below (per request - "a lot of other objects" should get this), explicitly excluding mobs
// and the projectile itself.
// Shared stateless 32x32 hitbox so walls, structures and machinery don't each allocate a datum + weakref at boot.
// Subtypes that want a custom shape can still assign an explicit /datum/hitbox instance to atomHitbox.
GLOBAL_DATUM_INIT(standard_wall_hitbox, /datum/hitbox/standardWall, new)

/turf/closed/wall
	atomHitbox = TRUE

/obj/structure
	atomHitbox = TRUE

/obj/machinery
	atomHitbox = TRUE

/datum/hitbox/standardWall
	hitboxLines = list(
		BM_LINE(0,0,0,32),
		BM_LINE(0,32,32,32),
		BM_LINE(32,32,32,0),
		BM_LINE(32,0,0,0),
	)
// stores a angle in simple 0 - 360 for maths
// always counter clockwise!!
/datum/worldAngle
	var/angle = 0

/datum/worldAngle/proc/reduce()
	angle = angle % 360

/datum/worldAngle/proc/fromAny(originalAngle)
	// AI EDIT: tempAngle was computed but never used - angle was set straight from the unreduced
	// originalAngle, so anything outside -360..360 (or exactly 0) didn't land in 0-360 at all.
	var/tempAngle = originalAngle % 360
	if(tempAngle < 0)
		tempAngle += 360 // DM's % can return negative results for a negative left operand
	angle = (360 - tempAngle) % 360

/// BulletTipType defines
// AI EDIT: was 1>>N (right-shift) for all five - right-shifting 1 by anything >=1 gives 0, so
// ROUNDED/ULTRASHARP/FRAGMENTED/FLAT all evaluated to the same value (0) and collided as the same
// key in every GLOBAL_LIST_INIT below. Needed 1<<N (left-shift) to actually produce distinct bitflags.
// Rifle grade sharp
#define BULLET_SHARP 1<<0
// Riot control
#define BULLET_ROUNDED 1<<1
// Very sharp. Tank Ammunition grade
#define BULLET_ULTRASHARP 1<<2
// Fragmented bullet tip, unpredictable performance.
#define BULLET_FRAGMENTED 1<<3
// A flat bullet head
#define BULLET_FLAT 1<<4

GLOBAL_LIST_INIT(bulletStandardRicochetAngles, list(
	"[BULLET_SHARP]" = 18,
	"[BULLET_ROUNDED]" = 35,
	"[BULLET_ULTRASHARP]" = 9,
	"[BULLET_FRAGMENTED]" = 20,
	"[BULLET_FLAT]" = 10 // much more likely to fragment instead.
))
// This is taken from the bullet Speed var. The differenc su sed to apply maluses/modifications to ricochet angle
#define BULLET_SPEED_BASELINE 1
// Minimum bullet speed , anything above this gets deleted
#define BULLET_SPEED_MINIMUM 0.3
// A increase/decrease in ricochet/fragment angles wheter the bullet is going slower/faster than the baseline. This is applied for every 0.1 unit of speed
GLOBAL_LIST_INIT(bulletSpeedAngleMalus, list(
	"[BULLET_SHARP]" = 2,
	"[BULLET_ROUNDED]" = 1,
	"[BULLET_ULTRASHARP]" = 3,
	"[BULLET_FRAGMENTED]" = 5,
	"[BULLET_FLAT]" = 5
))

// left-value is minimum , right angle is maximum
GLOBAL_LIST_INIT(bulletStandardFragmentAngles, list(
	"[BULLET_SHARP]" = list(60, 90),
	"[BULLET_ROUNDED]" = list(50, 90),
	"[BULLET_ULTRASHARP]" = list(80, 90),
	// no fragmentation of the fragmentation pls
	"[BULLET_FRAGMENTED]" = list(180, 180),
	"[BULLET_FLAT]" = list(50, 90)
))
// increases or decreases how much bullet integrity is lost
#define BULLET_INTEGRITYLOSSMULT 1
#define BULLET_INTEGRITYLOSS_RICOCHET 20 * BULLET_INTEGRITYLOSSMULT
#define BULLET_INTEGRITYLOSS_FRAGMENT 50 * BULLET_INTEGRITYLOSSMULT
/// Integrity a round loses crossing part of a body (bullet_penetration.dm), for each whole share of its energy that
/// part soaked: dense muscle that takes half a round costs it 30, the same as a ricochet (20) and then some. A round
/// mangled this way dumps more of what it has left into everything behind.
#define MS13_BULLET_DEFORM 60
/// A bone turns a round aside with chance (its share of the round) ^ this, times how easily the round is thrown off
/// (get_destabilisation_factor()): a .22 or a spent pistol round often, a fresh 9mm now and then, a heavy magnum or
/// a rifle round almost never.
#define MS13_BULLET_BONE_DEFLECT_EXPONENT 4
/// How much a round's weight over its frontal area (bullet_mass / bullet_width squared), against how readily it yaws
/// (get_destabilisation_factor()), drives it through flesh.
#define MS13_BULLET_TISSUE_DENSITY_EXPONENT 0.5
/// The weight-over-area-and-yaw a round drives through flesh at par: about a 5.56's.
#define MS13_BULLET_TISSUE_DENSITY_REFERENCE 0.53
/// A round's temporary cavity: of what reaches a body, it dumps this times (bullet_width squared x velocity squared - 1)
/// into everything on its path, so a wide or fast round tears more than its channel. A 9mm dumps ~4%, a 5.56 ~16%,
/// a .50 ~28%.
#define MS13_BULLET_CAVITY 0.053
#define MS13_BULLET_CAVITY_MAX 0.35
/// Hydrostatic shock: an organ a round's channel crosses is torn by what it soaks, times its bullet_brittleness, times
/// the round's velocity to this power. A pistol (~1.1) barely adds to it, a rifle (~1.7-2) doubles to quadruples it.
#define MS13_BULLET_SHOCK_EXPONENT 2
/// How deep an organ sits, for the order a round crosses them in (bullet_penetration.dm).
#define BULLET_DEPTH_OUTER 1
#define BULLET_DEPTH_MIDDLE 2
#define BULLET_DEPTH_INNER 3
/// Bullet Malus defines for fragmenting or expanding

#define WIDTH_SUBCALIBER 0.9
#define WIDTH_20CAL 1
#define WIDTH_25CAL 1.1
#define WIDTH_30CAL 1.15
#define WIDTH_35CAL 1.2
#define WIDTH_40CAL 1.25
#define WIDTH_45CAL 1.3
#define WIDTH_50CAL 1.5
#define WIDTH_SLUG 1.5
#define WIDTH_AUTOCANNON 2

// Begin Bullet Armors

/// A round's own armor for a hardness of `h` (get_own_hardness_ratio()) on a tip of hardness `tip` (bulletTipHardness).
#define BULLET_HARDNESS(h, tip) list(BLUNT = 0, PUNCTURE = MS13_BULLET_HARDNESS_BASELINE * ((h) / (tip)) ** 2, SLASH = 0, LASER = 0, ENERGY = 0 , BOMB = 0, BIO = 0, FIRE = 0, ACID = 0)
#define BULLET_TIP_SHARP 1.1
#define BULLET_TIP_ROUNDED 0.8

#define FMJ_RIFLE list(BLUNT = 0, PUNCTURE = 50, SLASH = 0, LASER = 0, ENERGY = 0 , BOMB = 0, BIO = 0, FIRE = 0, ACID = 0)

#define GIANT_CAL_RIFLE list(BLUNT = 0, PUNCTURE = 150, SLASH = 0, LASER = 0, ENERGY = 0 , BOMB = 0, BIO = 0, FIRE = 0, ACID = 0)

#define ANTI_MATERIEL list(BLUNT = 0, PUNCTURE = 350, SLASH = 0, LASER = 0, ENERGY = 0 , BOMB = 0, BIO = 0, FIRE = 0, ACID = 0)

// End Bullet Armors

// Begin Armor Ratings
// The least PUNCTURE armor (what bullets test) that stops a class of round outright: its stopping power
// (ms13_armor_stopping_power()) meets the round's penetration power at the muzzle (get_penetration_power()). Further
// off rounds slow and stop sooner. For a barrier, a vehicle panel or a creature: default_armor = list(PUNCTURE =
// ARMOR_RIFLES, ...). A creature also takes that much off as a share, as armor does. Worked out from the ammo in
// mojave/items/guns/projectiles; the ms13_armor_ratings test checks they still hold if the ammo changes.
/// .22, 9mm, .45, 10mm and .357 (bar .357 AP): pistols, and the SMGs, which fire the same.
#define ARMOR_HANDGUNS 55
/// Buckshot, flechettes and slugs.
#define ARMOR_SHOTGUNS 35
/// .44 and 12.7mm, bar 12.7mm high velocity, and .357 AP.
#define ARMOR_MAGNUMS 60
/// 5.56, 7.62, .308 and .45-70, bar 7.62 AP and high velocity .308 and .45-70.
#define ARMOR_RIFLES 100
/// Every rifle round short of .50, AP and high velocity included.
#define ARMOR_HEAVY_RIFLES 140
/// .50 BMG, any load.
#define ARMOR_ANTI_MATERIEL 250
// Vehicle hulls, by what still gets through with MS13_BULLET_OVERPEN_MIN_REMAINING left. The
// ms13_vehicle_hull_tiers test checks each against the rounds that bound it.
/// Pressed steel: even a .22 gets through.
#define ARMOR_VEHICLE_CIVILIAN_CAR 5
/// Stops a .22; pistol rounds get through.
#define ARMOR_VEHICLE_CIVILIAN_TRUCK 10
/// Stops pistols, .357 and .44; .44 FMJ, 12.7mm and rifles get through.
#define ARMOR_VEHICLE_LIGHT_MILITARY 36
/// Stops rifles; AP and high velocity rifle rounds and the .50 get through.
#define ARMOR_VEHICLE_MID_MILITARY 82
/// Stops every gun round, gauss included; only tank guns get through.
#define ARMOR_VEHICLE_HEAVY_MILITARY 900
// End Armor Ratings

// Begin Bullet Damages

#define SLUG_DAMAGE 80

#define SMALL_RIFLE_DAMAGE 35
#define MED_RIFLE_DAMAGE 60
#define BIG_RIFLE_DAMAGE 80

#define COMPACTPISTOL_DAMAGE 20
#define PISTOL_DAMAGE 30
#define MAGNUM_DAMAGE 60
#define GIANT_PISTOL_DAMAGE 70

#define GIANT_RIFLE_DAMAGE 100
#define ANTI_MATERIEL_RIFLE_DAMAGE 150
#define RAILGUN_DAMAGE 200

// End Bullet Damages


#define BULLET_FRAGMENT_MAXANGLEVARIATION  10
#define BULLET_FRAGMENT_SPEEDMALUS 0.1
#define BULLET_FRAGMENT_SPAWNCOUNT 8
/// A fragment computing below this much damage doesn't get spawned at all - see fragmentTowards() below.
#define BULLET_FRAGMENT_MIN_DAMAGE 1

#define BULLET_EXPAND_SPEEDMALUS 0.05

/// What every living mob that isn't a human body (bullet_penetration.dm) always keeps of a round.
#define MS13_BULLET_TRANSFER_CONVERGENCE 0.55
/// The bullet's own construction, from two signals: bulletTipType (shape) and its own armor rating
/// (bulletArmorType via returnArmor()) - that rating represents the bullet's OWN toughness against
/// deforming/fragmenting on impact, not its ability to defeat a target's armor. Combined into one
/// hardness_ratio that scales its penetration power - a tougher round holds together and punches through
/// more, one that deforms/fragments easily (< 1) dumps more of its energy into whatever it hits.
GLOBAL_LIST_INIT(bulletTipHardness, list(
	"[BULLET_SHARP]" = BULLET_TIP_SHARP,
	"[BULLET_ROUNDED]" = BULLET_TIP_ROUNDED,
	"[BULLET_ULTRASHARP]" = 1.4,
	"[BULLET_FRAGMENTED]" = 0.5,
	"[BULLET_FLAT]" = 0.7,
))
/// "Neutral" reference toughness rating (FMJ_RIFLE's PUNCTURE value, 50 above) - a round's own
/// rating divided by this, then sqrt'd (get_bullet_transfer_fraction()), gives its hardness contribution.
/// sqrt because the raw ratings span a 10x range (35 to 350) that would otherwise either clip most tough
/// ammo to the same ceiling, or need a clamp so wide it makes ordinary ammo swing wildly - sqrt compresses
/// that to ~3x while keeping every ammo type distinguishable.
#define MS13_BULLET_HARDNESS_BASELINE 50
#define MS13_BULLET_HARDNESS_MIN 0.5
#define MS13_BULLET_HARDNESS_MAX 2.7
/// Splash: share of what an organ soaks that bursts out into each nearby organ off the round's path (taken out of
/// the organ's own damage, never added to it), and the chance of that, as a share of the nearby organ's own
/// bullet_hit_chance.
#define MS13_BULLET_SPLASH_SHARE 0.15
#define MS13_BULLET_SPLASH_CHANCE_MULT 0.6
/// Below this much leftover damage, the bullet just stops - not worth continuing as an overpenetration hit.
#define MS13_BULLET_OVERPEN_MIN_REMAINING 10

/// Armor is how sturdy something is against bullets: each point of its rating for the round's damage type
/// strips this much penetration power (see get_penetration_power()) from a round crossing it. A round only
/// gets through with what it has left over, so small slow rounds stop in a wall and big fast ones keep going.
/// Rough guide: 5 armor stops nothing, 15 stops a .22, 40 (brick) stops pistol rounds up to a .45.
/// Ratings over 100 are fine: armor never cuts the damage a barrier takes, bullet_damage_ratio does.
#define MS13_BULLET_STOPPING_PER_ARMOR 1.75
/// How fast a stopped round's damage to a barrier falls off as its power falls short of the barrier's
/// stopping power: damage scales by (power / stopping) to this power. 2 = a round with half the power needed
/// does a quarter of the damage.
#define MS13_BULLET_FLATTEN_FALLOFF 2
/// The other side of that: a round that gets through leaves a hole its own size, so the less of it a barrier
/// stopped, the less of that it takes as damage: by the stopped share to this power.
#define MS13_BULLET_HOLE_FALLOFF 0.5
/// Share of what a creature's hide stops that still reaches it as a blow: mid-range of the worn-armor materials'
/// blunt_transfer (ballistic_armor.dm).
#define MS13_BULLET_HIDE_BLUNT 0.3
/// A barrier always takes at least this share of a round that passes through it.
#define MS13_WALL_BULLET_TRANSFER_MIN 0.1
/// Share of what an organ soaks from a round that it keeps as its own damage; the wound channel around it takes the rest.
#define MS13_BULLET_ORGAN_SHARE 0.65
/// Share of a round a glancing hit leaves in the barrier it bounces off.
#define MS13_BULLET_RICOCHET_LOSS 0.2
/// A round this far ahead of a barrier's stopping power (see hitbox_impact()) bites in instead of glancing off.
#define MS13_BULLET_RICOCHET_MAX_MARGIN 0.5
/// Share of a round that flies on as fragments when it breaks up on a barrier; the barrier takes the rest.
#define MS13_BULLET_FRAGMENT_SHARE 0.6
/// Clamp on BULLET_SPEED_BASELINE / speed. Pistols sit near 1.1, rifles near 2.
#define MS13_BULLET_VELOCITY_MIN 0.3
#define MS13_BULLET_VELOCITY_MAX 3

#define BULLET_SPEED_SLOWER -0.05
#define BULLET_SPEED_PISTOL -0.1
#define BULLET_SPEED_MAGNUM -0.2
#define BULLET_SPEED_SMG -0.3
#define BULLET_SPEED_RIFLE -0.4
#define BULLET_SPEED_RIFLE_VFAST -0.5
#define BULLET_SPEED_INSANE -0.6
#define BULLET_SPEED_RAILGUN -0.8

/// Heavy, slow pistol rounds such as the .45 ACP.
#define BULLET_SPEED_SUBSONIC 0.1

#define BULLET_SPEED_SLOWED 0.1
#define BULLET_SPEED_SNAIL 0.4

// threshold at which bullet is too SLOW and should be deleted
#define BULLET_THRESHOLD_TOOSLOW 2

// AI EDIT: was BULLET_SPEED_INSANE (-0.5) - that's a per-gun tuning value, not a sane server-wide
// default. Since this var lives on the base /obj/item/gun and gets added to every fired projectile's
// speed in _firing.dm, defaulting it to a nonzero delta would slow down every gun in the entire game,
// including vanilla DD weapons that were never balanced against this system. 0 = no-op unless a specific
// gun opts in.
/obj/item/gun
	var/speedValueMod = 0

TYPEINFO_DEF(/obj/projectile)
	default_armor = list(BLUNT = 0, PUNCTURE = 50, SLASH = 0, LASER = 0, ENERGY = 0 , BOMB = 0, BIO = 0, FIRE = 0, ACID = 0)


/obj/projectile
	var/speedLossPerTile = 0.1
	var/bulletTipType = BULLET_SHARP
	var/bulletArmorType = PUNCTURE
	var/canRicochet = TRUE
	var/canFragment = TRUE
	/// How physically large/heavy this round is, 1-8 - directly the fragment count on a fragmenting hit (see
	/// the fragmentTowards() call in projectile.dm's Impact()). Deliberately separate from armor_penetration:
	/// an AP round trades size for penetration, so this can't be inferred from the round's own armor rating.
	var/bullet_mass = 3
	/// Relative wound-channel width (1.0 = narrow like .22/2mm, ~1.05-1.15 = pistol/rifle, ~1.22-1.35 = .45-70/slug/.50).
	/// Gently increases how much of the bullet's own energy budget is dumped when passing through flesh, and
	/// deducts every point dumped from the bullet's remaining energy so total damage never exceeds initial damage.
	var/bullet_width = 1
	/// Lands on a body like a blow instead of taking the path through it (bullet_penetration.dm): through armor and the
	/// body's own tissue layers, a plain wound to treat, and it stays in. Far cheaper, for rounds that come in numbers
	/// where the detail's lost anyway.
	var/simple_bullet = FALSE

/// The bullet's own toughness against deforming/fragmenting on impact - shared by the mob overpenetration
/// system (bullet_penetration.dm) and wall overpenetration (wall_integrity.dm) so the same round behaves
/// consistently against either. >1 = holds together, punches through more; <1 = deforms/dumps energy instead.
/obj/projectile/proc/get_own_hardness_ratio()
	var/tip_hardness = GLOB.bulletTipHardness["[bulletTipType]"] || 1
	var/datum/armor/bullet_armor = returnArmor()
	var/rating_hardness = (bullet_armor && bulletArmorType) ? clamp(sqrt(bullet_armor.vars[bulletArmorType] / MS13_BULLET_HARDNESS_BASELINE), MS13_BULLET_HARDNESS_MIN, MS13_BULLET_HARDNESS_MAX) : 1
	var/integrity_ratio = getBIntegrity() / getBIntegrityMax()
	return clamp(tip_hardness * rating_hardness * integrity_ratio, MS13_BULLET_HARDNESS_MIN, MS13_BULLET_HARDNESS_MAX)

/**
 * How hard this round hits whatever it meets. Damage stands in for its energy and speed for how fast it
 * arrives; the round's own armor only says whether it holds together doing so (get_own_hardness_ratio()).
 */
/obj/projectile/proc/get_penetration_power()
	return damage * get_velocity() * get_own_hardness_ratio()

/// How fast this round is going relative to BULLET_SPEED_BASELINE.
/obj/projectile/proc/get_velocity()
	return clamp(BULLET_SPEED_BASELINE / max(speed, 0.1), MS13_BULLET_VELOCITY_MIN, MS13_BULLET_VELOCITY_MAX)

/// How easily this round is destabilised/deformed when overpenetrating armor, barriers, or walls.
/// Light, fast rounds (e.g. 5.56, 2mm) destabilise much more than big, heavy rounds (.50 BMG, .45-70, slugs).
/obj/projectile/proc/get_destabilisation_factor()
	return clamp(get_velocity() / max(bullet_mass, 1), 0.15, 1.5)

/*
 * Penetration, for everything a bullet can hit.
 *
 * Every hit goes through penetrating_hit() (called from process_hit() in projectile.dm). The target says what
 * share of the round it stops (get_bullet_transfer_fraction()); it takes part of that share as damage
 * (get_bullet_damage_share()), and the round carries the rest on to whatever is behind it. Nothing here ever adds
 * damage: across every target a round touches, it never deals more than it started with.
 */

/atom
	/// Share of a round's damage this atom always keeps, however powerful the round.
	var/bullet_min_absorb = MS13_WALL_BULLET_TRANSFER_MIN
	/// Of the energy this atom stops (set by its armor), the share that becomes damage to it, 0-1. The rest is
	/// lost as noise, heat and vibration. Higher takes more damage: a skull or a log soaks it all up (1); a
	/// reinforced wall or armor plate mostly shrugs it off (0.2).
	var/bullet_damage_ratio = 1
	/// Set while penetrating_hit() applies a bullet's damage. Armor already decided that amount, so neither
	/// run_atom_armor() nor natural armor layers (natural_armor.dm) reduce it again.
	var/tmp/resolving_bullet_hit = FALSE

/mob/living
	bullet_min_absorb = MS13_BULLET_TRANSFER_CONVERGENCE
	/// How deep the body is to a round, from its build (1 = an average human). Thinner bodies let rounds through
	/// cleaner, thicker ones catch more of them.
	var/body_depth = 1

/atom/run_atom_armor(damage_amount, damage_type, damage_flag = NONE, attack_dir, armor_penetration = 0)
	if(resolving_bullet_hit)
		return damage_amount
	return ..()

/// Nothing gets through something that can't be broken.
/turf/closed/indestructible
	bullet_min_absorb = 1
	bullet_damage_ratio = 0

/obj/projectile
	/// blocked value from the latest on_hit(); 100 means the target stopped the round without taking it.
	var/tmp/last_hit_blocked = 0

/obj/projectile/on_hit(atom/target, blocked = FALSE, pierce_hit)
	last_hit_blocked = blocked
	return ..()

/// Only solid bullets carry on through things. Lasers, rockets and the like stop where they hit, and so does a
/// simple bullet in a body.
/obj/projectile/proc/can_overpenetrate(atom/target)
	if(simple_bullet && isliving(target))
		return FALSE
	return damage > 0 && damage_type == BRUTE && istype(src, /obj/projectile/bullet) && (target.density || isliving(target))

/// A beam never glances off or breaks up like a round does.
/obj/projectile/beam
	canRicochet = FALSE
	canFragment = FALSE

/// Except that a beam burns on through vehicle plating with whatever its laser armor doesn't stop.
/obj/projectile/beam/can_overpenetrate(atom/target)
	return damage > 0 && istype(target, /obj/structure/window/ms13_vehicle_wall)

/// Light has no construction to hold together or break up.
/obj/projectile/beam/get_own_hardness_ratio()
	return 1

/// Penetration power this atom strips from P, from its armor against P's damage type.
/atom/proc/get_bullet_stopping_power(obj/projectile/P)
	var/datum/armor/armor = returnArmor()
	return ms13_armor_stopping_power(armor ? armor.getRating(P.armor_flag) : 0, P)

/**
 * Penetration power an armor rating strips from P. Harder armor needs a faster round to dig in at all: the
 * velocity needed climbs toward MS13_BULLET_VELOCITY_MAX, reaching half of it at the baseline rating (about 0.3
 * at 5, 1.5 at 50, 2 at 100, 2.8 at 900; pistols move at ~1, rifles ~2). A slower round is resisted by the
 * square of how far short it falls.
 */
/proc/ms13_armor_stopping_power(rating, obj/projectile/P)
	rating = max(rating, 0)
	. = rating * MS13_BULLET_STOPPING_PER_ARMOR
	if(!P || !rating)
		return
	var/needed_velocity = MS13_BULLET_VELOCITY_MAX * rating / (rating + MS13_BULLET_HARDNESS_BASELINE)
	var/velocity = P.get_velocity()
	if(velocity < needed_velocity)
		. *= (needed_velocity / velocity) ** 2

/// Share (0-1) of P's damage this atom stops. The rest may carry on through it.
/atom/proc/get_bullet_transfer_fraction(obj/projectile/P, def_zone)
	return ms13_bullet_stop_fraction(get_bullet_stopping_power(P), bullet_min_absorb, P)

/proc/ms13_bullet_stop_fraction(stopping_power, min_absorb, obj/projectile/P)
	return clamp(max(min_absorb, stopping_power / max(P.get_penetration_power(), 1)), 0, 1)

/**
 * Share (0-1) of what this atom stopped of P that it takes as damage. A round that fell short of getting
 * through flattened against it, and did less the further short it fell; one that got through did less the
 * cleaner it went.
 */
/atom/proc/get_bullet_damage_share(obj/projectile/P, stop_fraction)
	. = clamp(bullet_damage_ratio, 0, 1)
	if(stop_fraction >= 1)
		. *= min(P.get_penetration_power() / max(get_bullet_stopping_power(P), 1), 1) ** MS13_BULLET_FLATTEN_FALLOFF
	else
		. *= max(stop_fraction, 0) ** MS13_BULLET_HOLE_FALLOFF

/// Share of P a creature's own hide or plating (its armor) stops before the round reaches flesh. 1 or more: it never does.
/mob/living/proc/get_bullet_hide_stop(obj/projectile/P)
	return get_bullet_stopping_power(P) / max(P.get_penetration_power(), 1)

/// The hide, then the flesh behind it takes its usual share of what got through.
/mob/living/get_bullet_transfer_fraction(obj/projectile/P, def_zone)
	var/hide = get_bullet_hide_stop(P)
	// bullet_min_absorb is what an average depth of flesh catches; depth compounds it like thickness.
	return hide >= 1 ? 1 : hide + (1 - hide) * (1 - (1 - bullet_min_absorb) ** body_depth)

/// A body takes whatever stops in its flesh, and of what its hide stopped only a blow, smaller the further short a
/// stopped round fell. A hide can fumble a round that would have gone through and keep it in: that hurts more only by
/// the energy it leaves behind.
/mob/living/get_bullet_damage_share(obj/projectile/P, stop_fraction)
	var/hide = get_bullet_hide_stop(P)
	if(hide >= 1)
		return clamp(bullet_damage_ratio, 0, 1) * MS13_BULLET_HIDE_BLUNT / hide ** MS13_BULLET_FLATTEN_FALLOFF
	return clamp(bullet_damage_ratio, 0, 1) * (MS13_BULLET_HIDE_BLUNT * hide + stop_fraction - hide) / max(stop_fraction, 0.01)

/// Damage about to be applied to this atom by a bullet that should land somewhere else instead (an organ).
/// Returns how much to take out of the hit; finish_bullet_hit() is told whether it landed.
/atom/proc/divert_bullet_damage(obj/projectile/P)
	return 0

/// Called once the hit is applied, with what divert_bullet_damage() took out and whether it landed.
/atom/proc/finish_bullet_hit(obj/projectile/P, diverted, landed)
	return

/// Whoever is inside this atom, for a round that gets through it to hit next (a mech's pilot).
/atom/proc/get_bullet_occupant()
	return null

/// Whoever's shut inside a locker, crate, bin or the like, for a round that gets through its sides to hit.
/obj/get_bullet_occupant()
	var/list/inside = list()
	for(var/mob/living/hiding in contents)
		inside += hiding
	return length(inside) ? pick(inside) : null

/**
 * The one place a bullet hit resolves. Takes the target's share out of the round, lets the target apply it
 * through its normal bullet_act(), then sends the remainder on if the target let it through.
 */
/obj/projectile/proc/penetrating_hit(atom/target, def_zone, piercing_hit)
	if(!can_overpenetrate(target))
		return target.bullet_act(src, def_zone, piercing_hit)
	if(ishuman(target))
		def_zone = settle_torso_zone(def_zone)
	var/original_damage = damage
	var/stop_fraction = target.get_bullet_transfer_fraction(src, def_zone)
	if(original_damage * (1 - stop_fraction) < MS13_BULLET_OVERPEN_MIN_REMAINING)
		stop_fraction = 1
	damage = original_damage * stop_fraction * target.get_bullet_damage_share(src, stop_fraction)
	var/diverted = min(target.divert_bullet_damage(src), damage)
	damage -= diverted
	last_hit_blocked = 0

	target.resolving_bullet_hit = TRUE
	. = target.bullet_act(src, def_zone, piercing_hit)
	target.resolving_bullet_hit = FALSE
	if(QDELETED(src))
		return

	var/landed = (. == BULLET_ACT_HIT) && last_hit_blocked < 100
	target.finish_bullet_hit(src, diverted, landed)
	if(!landed || stop_fraction >= 1)
		damage = original_damage
		return
	damage = original_damage
	// Punching through a barrier or wall destabilises light, fast rounds far more than big, heavy ones.
	if(!isliving(target) && stop_fraction > 0)
		var/barrier_deform = min(MS13_BULLET_DEFORM * stop_fraction * get_destabilisation_factor(), getBIntegrity() - 5)
		if(barrier_deform > 0)
			adjustIntegrity(-barrier_deform)
	// It comes out with what it didn't leave behind, and slower for it.
	spend_energy(original_damage * stop_fraction)
	// Through a shell with someone inside, it hits them, and only flies on if it gets through them too.
	var/atom/occupant = QDELETED(target) ? null : target.get_bullet_occupant()
	if(occupant)
		return penetrating_hit(occupant, def_zone)
	return BULLET_ACT_FORCE_PIERCE

/**
 * The torso is one bodypart, but its lower half is a place of its own (BODY_ZONE_PRECISE_GROIN): its own organs and
 * armor coverage. The aim/miss roll only ever lands "chest", so which half a torso hit lands on is settled here.
 */
/obj/projectile/proc/settle_torso_zone(def_zone)
	if(def_zone != BODY_ZONE_CHEST)
		return def_zone
	return prob(aimed_def_zone == BODY_ZONE_PRECISE_GROIN ? MS13_BALLISTIC_LOWER_TORSO_AIMED : MS13_BALLISTIC_LOWER_TORSO_STRAY) ? BODY_ZONE_PRECISE_GROIN : BODY_ZONE_CHEST

/// target stops `amount` of this round's damage and takes its share of that, as for a round it stopped.
/obj/projectile/proc/bullet_barrier_damage(atom/target, amount)
	amount = clamp(amount, 0, damage)
	var/taken = amount * target.get_bullet_damage_share(src, 1)
	damage -= amount
	if(taken > 0 && target.uses_integrity && !QDELETED(target))
		// Its stopping power already set the share; its armor mustn't cut it again.
		target.resolving_bullet_hit = TRUE
		target.take_damage(taken, damage_type, armor_flag, FALSE, turn(dir, 180), armor_penetration)
		if(!QDELETED(target))
			target.resolving_bullet_hit = FALSE

/**
 * Shallow and head-on hits on hitbox atoms (walls, structures, machinery). A glancing hit on something the
 * round can't comfortably punch through ricochets; a head-on hit it can't get through at all can break it
 * apart. Returns TRUE if either happened, otherwise the hit resolves normally through penetrating_hit().
 */
/obj/projectile/proc/hitbox_impact(atom/target)
	if(!can_overpenetrate(target))
		return FALSE
	var/wx
	var/wy
	var/wallHitAngle
	var/datum/hitbox/box = istype(target.atomHitbox, /datum/hitbox) ? target.atomHitbox : GLOB.standard_wall_hitbox
	if(box.getPointOfCollision(BM_LINE(trajectory.starting_x, trajectory.starting_y, trajectory.x + trajectory.mpx * 10, trajectory.y + trajectory.mpy * 10), &wx, &wy, &wallHitAngle, target))
		return FALSE
	var/orig = Angle
	var/ricochetAngle = wallHitAngle
	if(abs(wallHitAngle) > 90)
		ricochetAngle = abs(sign(wallHitAngle) * 180 - wallHitAngle)
	var/reflected_angle = (Angle + wallHitAngle * 2) % 360
	if(reflected_angle > 180)
		reflected_angle -= 360
	else if(reflected_angle < -180)
		reflected_angle += 360

	var/power = get_penetration_power()
	// Below 0 the barrier outclasses the round; above 0 the round could punch through it.
	var/margin = (power - target.get_bullet_stopping_power(src)) / max(power, 1)

	if(canRicochet && margin < MS13_BULLET_RICOCHET_MAX_MARGIN && abs(ricochetAngle) < GLOB.bulletStandardRicochetAngles["[bulletTipType]"])
		impacted[target] = TRUE
		bullet_barrier_damage(target, damage * MS13_BULLET_RICOCHET_LOSS)
		set_angle(reflected_angle)
		trajectory.starting_x = wx
		trajectory.starting_y = wy
		ricochets++
		decayedRange = max(0, decayedRange - 1)
		adjustSpeed(-0.1 * speed)
		adjustIntegrity(-BULLET_INTEGRITYLOSS_RICOCHET)
		return TRUE

	var/list/fragment_angles = GLOB.bulletStandardFragmentAngles["[bulletTipType]"]
	if(canFragment && margin < 0 && getBIntegrity() >= getBIntegrityMax() * 0.3 && abs(ricochetAngle) > fragment_angles[1] && abs(ricochetAngle) <= fragment_angles[2])
		impacted[target] = TRUE
		bullet_barrier_damage(target, damage * (1 - MS13_BULLET_FRAGMENT_SHARE))
		fragmentTowards(target, clamp(bullet_mass, 1, 8), abs(ricochetAngle) > 60 ? (ricochetAngle + orig + abs(ricochetAngle) + 90) : ricochetAngle + orig - sign(reflected_angle) * 3, BULLET_FRAGMENT_MAXANGLEVARIATION, abs(ricochetAngle) > 60)
		qdel(src)
		return TRUE
	return FALSE

/obj/projectile/proc/fragmentTowards(atom/lastHit, fragmentCount, fragmentAngle, maxDeviation, fullLoopPossible)
	// AI EDIT: was "0 to fragmentCount" (off-by-one, fragmentCount+1 fragments) and fired every fragment
	// unconditionally - adjustIntegrity() below can qdel a fragment that inherited low bIntegrity from an
	// already-battered parent bullet, and calling .fire() on that qdeleted object right after was the
	// "Illegal forceMove()"/"Cannot read null.x"/qdeleted-datum crash spam. Root cause: every fragment
	// inherits THIS bullet's current (possibly already-depleted) bIntegrity, so a bullet that's already
	// spent most of its integrity ricocheting/overpenetrating would spawn a whole batch of fragments that
	// are all dead on arrival. bIntegrity doesn't change across this loop, so one check up front covers the
	// whole batch - don't bother fragmenting at all if there isn't enough integrity left for even one
	// fragment to survive being created. The per-fragment QDELETED check stays as a cheap backstop.
	if(getBIntegrity() <= BULLET_INTEGRITYLOSS_FRAGMENT)
		return
	// AI EDIT: fragment damage is a flat 20% of the parent's - a fragment that itself fragmented (before
	// canFragment=FALSE below existed) kept losing another 80% each generation, cascading into a fast-growing
	// swarm of 8x-per-hit projectiles doing next to nothing. Skip spawning entirely once that 20% would round
	// under BULLET_FRAGMENT_MIN_DAMAGE - there's no point creating, moving, and hit-testing a bullet that
	// can't deal a mark of damage.
	// Fragments share what's left of the round between them, so a round never deals more by breaking up.
	fragmentCount = min(fragmentCount, round(damage / BULLET_FRAGMENT_MIN_DAMAGE))
	if(fragmentCount < 1)
		return
	var/fragment_damage = damage / fragmentCount
	for(var/i = 1 to fragmentCount)
		var/obj/projectile/projectile = new /obj/projectile/bullet/shrapnel(get_turf(lastHit))
		projectile.setBIntegrity(getBIntegrity())
		projectile.speed = speed
		projectile.bullet_mass = bullet_mass / fragmentCount
		projectile.firer = firer
		projectile.fired_from = lastHit
		projectile.impacted = list()
		projectile.impacted[lastHit] = TRUE
		// AI EDIT: a fragment used to spawn as a plain /obj/projectile/bullet, which defaults canFragment to
		// TRUE - hitting another wall at the right angle let it fragment AGAIN, and each of its 8 children
		// could too, exponentially. "no fragmentation of the fragmentation" per this file's own
		// bulletStandardFragmentAngles comment - now actually enforced.
		projectile.canFragment = FALSE
		projectile.simple_bullet = TRUE
		projectile.preparePixelProjectile(get_turf_in_angle(fragmentAngle, lastHit, 2), lastHit)
		projectile.adjustSpeed(-BULLET_FRAGMENT_SPEEDMALUS)
		projectile.adjustIntegrity(-BULLET_INTEGRITYLOSS_FRAGMENT)
		if(QDELETED(projectile))
			continue
		projectile.damage = fragment_damage
		projectile.damage_type = damage_type
		projectile.fire(fragmentAngle + rand(0, maxDeviation) * sign(rand(-1,1)) + (fullLoopPossible ? rand(-1,1) > 0 : 0) * 180)

/obj/projectile/proc/adjustIntegrity(value)
	var/old_integrity = getBIntegrity()
	setBIntegrity(max(getBIntegrity() + value, 0))
	if(getBIntegrity() == 0)
		qdel(src)
		return
	// AI EDIT: a damaged bullet is less stable in flight and burns through its remaining potential faster -
	// modeled as less range left, not simulated drag/atmos. Proportional cut so this applies retroactively to
	// every existing integrity-loss source (ricochet, fragment, and mojave's organ-hit loss) for free.
	if(value < 0 && old_integrity > 0)
		range = round(range * (getBIntegrity() / old_integrity))

/obj/projectile/proc/adjustSpeed(value)
	speed = max(speed - value, 0.1)
	if(speed > BULLET_THRESHOLD_TOOSLOW)
		qdel(src)


// You can balance these by going to their wikipedia page and checking how much kinetic energy they have for the bullet(for how much the should pen)

// enough to go through 3-4 walls.
TYPEINFO_DEF(/obj/projectile/bullet/bmg50)
	default_armor = list(BLUNT = 0, PUNCTURE = 350, SLASH = 0, LASER = 0, ENERGY = 0 , BOMB = 0, BIO = 0, FIRE = 0, ACID = 0)

// Fragments (shrapnel) are already-broken pieces, not a constructed round - no self-toughness of their own,
// so they dump their energy on the first hit instead of punching through.
TYPEINFO_DEF(/obj/projectile/bullet/shrapnel)
	default_armor = list(BLUNT = 0, PUNCTURE = 0, SLASH = 0, LASER = 0, ENERGY = 0, BOMB = 0, BIO = 0, FIRE = 0, ACID = 0)

/// A bullet lodged in someone looks like the shrapnel frag grenades leave, not a spent casing.
/obj/item/shrapnel/bullet
	icon = 'icons/obj/shards.dmi'
	icon_state = "large"

/obj/projectile/bullet/bmg50
	name = ".50 BMG"
	damage = 60
	armor_penetration = 10
	// AI EDIT: was `speed = BULLET_SPEED_INSANE` directly - BULLET_SPEED_* are deltas meant to be
	// measured against BULLET_SPEED_BASELINE (per this file's own comment on that define), not
	// assigned as the absolute speed. DD's real /obj/projectile/var/speed is a divisor for movement
	// step count (code/modules/projectiles/projectile.dm:86); assigning a bare negative delta made
	// it negative, breaking the movement math outright (the projectile never actually travels).
	speed = BULLET_SPEED_BASELINE + BULLET_SPEED_INSANE
	bulletTipType = BULLET_SHARP

#ifdef UNIT_TESTS
/obj/structure/ms13_bullet_test_crate
	name = "fragile test crate"
	density = TRUE
	anchored = TRUE
	uses_integrity = TRUE
	max_integrity = 1 // Anything a round leaves in it breaks it.
	armor = list(BLUNT = 0, PUNCTURE = 5, SLASH = 0, LASER = 0, ENERGY = 0, BOMB = 0, BIO = 0, FIRE = 0, ACID = 0)

/datum/unit_test/ms13_bullet_math_bugs
	name = "BULLETS: Hitbox, Fragmentation & Overpenetration"

/datum/unit_test/ms13_bullet_math_bugs/Run()
	var/turf/start = locate(run_loc_floor_bottom_left.x + 1, run_loc_floor_bottom_left.y + 2, run_loc_floor_bottom_left.z)
	var/turf/wall_turf = locate(start.x + 1, start.y, start.z)
	var/turf/off_turf = locate(start.x, start.y + 2, start.z)
	var/obj/structure/ms13_bullet_test_crate/barrier = allocate(/obj/structure/ms13_bullet_test_crate, wall_turf)
	barrier.max_integrity = 500
	barrier.update_integrity(500)
	barrier.armor = getArmor(PUNCTURE = 200)
	var/mob/living/carbon/human/consistent/shooter = allocate(/mob/living/carbon/human/consistent, start)

	if(istype(barrier.atomHitbox, /datum/hitbox))
		Fail("Standard barrier allocated a per-atom hitbox datum instead of using the shared hitbox.")

	// 1. Perpendicular 90-degree hit must report ~90 degrees, not 0, and must NOT ricochet straight through.
	var/obj/projectile/bullet/pistol = allocate(/obj/projectile/bullet, start)
	pistol.damage = 25
	pistol.speed = 1
	pistol.bulletTipType = BULLET_SHARP
	pistol.firer = shooter
	pistol.Angle = 90
	pistol.trajectory = new(
		start.x,
		start.y,
		start.z,
		0,
		0,
		90,
		32,
	)
	var/wx
	var/wy
	var/hit_angle
	var/missed = GLOB.standard_wall_hitbox.getPointOfCollision(
		BM_LINE(pistol.trajectory.starting_x, pistol.trajectory.starting_y, pistol.trajectory.x + pistol.trajectory.mpx * 10, pistol.trajectory.y + pistol.trajectory.mpy * 10),
		&wx,
		&wy,
		&hit_angle,
		barrier,
	)
	if(missed || isnull(wx) || isnull(wy))
		Fail("Perpendicular shot missed hitbox.")
	else if(abs(hit_angle) < 85)
		Fail("Perpendicular shot computed grazing angle [hit_angle] instead of ~90.")

	pistol.canFragment = FALSE
	var/ricocheted = pistol.hitbox_impact(barrier)
	if(ricocheted || pistol.ricochets > 0)
		Fail("Perpendicular 90-degree shot falsely ricocheted (ricocheted=[ricocheted], ricochets=[pistol.ricochets]).")

	// 2. Missed hitbox test must return FALSE and never null out trajectory.starting_x.
	var/obj/projectile/bullet/miss_bullet = allocate(/obj/projectile/bullet, off_turf)
	miss_bullet.damage = 25
	miss_bullet.speed = 1
	miss_bullet.firer = shooter
	miss_bullet.trajectory = new(
		off_turf.x,
		off_turf.y,
		off_turf.z,
		0,
		0,
		90,
		32,
	)
	if(miss_bullet.hitbox_impact(barrier) || isnull(miss_bullet.trajectory.starting_x))
		Fail("Missed hitbox intersection falsely triggered a ricochet or nulled trajectory origin.")

	// 3. fragmentTowards() must preserve shooter firer, set associative impacted[lastHit], and spawn shrapnel.
	var/obj/projectile/bullet/frag_parent = allocate(/obj/projectile/bullet, start)
	frag_parent.damage = 40
	frag_parent.speed = 1
	frag_parent.firer = shooter
	frag_parent.fragmentTowards(barrier, 2, 90, 5, FALSE)
	var/found_frags = 0
	for(var/obj/projectile/bullet/frag in range(6, wall_turf))
		if(frag == frag_parent || frag == pistol || frag == miss_bullet)
			continue
		found_frags++
		if(frag.firer != shooter)
			Fail("Fragment inherited wrong firer ([frag.firer] instead of [shooter]).")
		if(!frag.impacted[barrier])
			Fail("Fragment impacted list did not hash barrier (impacted[barrier] is falsy).")
		if(!istype(frag, /obj/projectile/bullet/shrapnel))
			Fail("Fragment spawned as [frag.type] instead of /obj/projectile/bullet/shrapnel.")
		qdel(frag)
	if(!found_frags)
		Fail("fragmentTowards() spawned no fragments.")

	// 4. Shattering a fragile dense barrier with a heavy round must overpenetrate, not stop dead.
	var/obj/structure/ms13_bullet_test_crate/fragile = allocate(/obj/structure/ms13_bullet_test_crate, wall_turf)
	var/obj/projectile/bullet/bmg50/heavy = allocate(/obj/projectile/bullet/bmg50, start)
	heavy.firer = shooter
	var/pen_result = heavy.penetrating_hit(fragile, BODY_ZONE_CHEST, FALSE)
	if(!QDELETED(fragile))
		Fail("Fragile barrier survived a .50 BMG hit.")
	if(pen_result != BULLET_ACT_FORCE_PIERCE)
		Fail("Heavy round stopped dead after shattering a fragile barrier (result=[pen_result]).")
/// Whatever a round gets through, it comes out slower: speed goes with the square root of the energy it kept.
/datum/unit_test/ms13_bullet_speed_carry
	name = "BULLETS: Rounds Come Out Slower"

/datum/unit_test/ms13_bullet_speed_carry/Run()
	var/obj/structure/window/ms13_vehicle_wall/solid/plate = allocate(/obj/structure/window/ms13_vehicle_wall/solid)
	plate.setArmor(getArmor(puncture = 10))
	var/mob/living/carbon/human/consistent/body = allocate(/mob/living/carbon/human/consistent)
	set_bullet_paths(body, BODY_ZONE_CHEST, list(/obj/item/organ/muscle = 100)) // No bone to turn it aside.
	for(var/atom/target in list(plate, body))
		var/obj/projectile/bullet/ms13/a308/P = allocate(/obj/projectile/bullet/ms13/a308)
		var/energy = P.damage
		var/velocity = P.get_velocity()
		if(P.penetrating_hit(target, BODY_ZONE_CHEST) != BULLET_ACT_FORCE_PIERCE)
			Fail("A .308 didn't get through [target].")
			continue
		var/expected = velocity * sqrt(P.damage / energy)
		if(abs(P.get_velocity() - expected) > 0.01)
			Fail("A .308 came out of [target] at [P.get_velocity()], not [expected] for the [P.damage] of [energy] it kept.")

#endif

