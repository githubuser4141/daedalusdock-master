// Bullets through a body. A round crosses the limb's own soft tissue, then whichever organs its path happens
// to cross, shallow to deep (bullet_depth), and each soaks a share of the energy that reaches it: its armor against
// the round, through the same stopping-power maths as walls and plating (get_bullet_stopping_power(), bullet_math.dm),
// set against the round's remaining power. Soaking energy deforms the round, so everything after it soaks a bigger
// share of what's left. What an organ soaks isn't lost the way a steel plate sheds it: it goes into the organ and the
// wound channel around it. Whatever gets through all of it flies on, through DD's own BULLET_ACT_FORCE_PIERCE
// (penetrating_hit(), bullet_math.dm).
//
// Nothing adds damage. A round stays in when it has too little left to get out (MS13_BULLET_OVERPEN_MIN_REMAINING), or
// when a bone turns it aside, and then what's left goes into the last thing it reached.

/obj/item/organ
	/// Percent chance a round through this organ's limb crosses it.
	var/bullet_hit_chance = 0
	/// How deep it sits (BULLET_DEPTH_*). A round crosses shallower organs first.
	var/bullet_depth = BULLET_DEPTH_INNER
	/// In the torso, the half it sits in (BODY_ZONE_CHEST or BODY_ZONE_PRECISE_GROIN). Null spans both.
	var/bullet_torso_zone
	/// A vital organ or major vessel: Luck steers rounds off it a little (SPECIAL_LUCK_VITAL_DODGE).
	var/bullet_vital = FALSE
	/// The organ type this one sits inside (the brain in the skull). A round reaches it only where that shell is.
	var/bullet_behind
	/// Integrity a round's channel tears from it per point of energy it soaks, like a plate's brittleness, times
	/// hydrostatic shock (MS13_BULLET_SHOCK_EXPONENT); never under 1 for 1. It costs the round nothing more. 0 for
	/// tissue the cavity doesn't burst. Blows from stopped rounds tear 1 for 1.
	var/bullet_brittleness = 1
	/// Of its damage, what rounds tore beyond the energy they put in. Not energy, so conservation checks leave it out.
	var/tmp/bullet_shock_damage = 0

/// TRUE when this sits inside a shell (bullet_behind) that isn't among `path`: no round or splash reaches it there.
/obj/item/organ/proc/bullet_shielded(list/path)
	if(!bullet_behind)
		return FALSE
	var/obj/item/organ/shell = locate(bullet_behind) in ownerlimb?.contained_organs
	return shell && !(shell in path)

/// How much of a round's power this organ soaks: its armor, and for muscle and bone its owner's Strength
/// (get_strength_density(), muscle.dm).
/obj/item/organ/proc/get_bullet_soak_power(obj/projectile/P)
	return get_bullet_stopping_power(P) * get_strength_density()

/obj/item/bodypart
	/// Skin, fat and connective tissue, crossed by every round through the limb before any organ: an armor rating
	/// through the same maths as organ armor. Kept off the limb's own armor, which already guards it from every hit.
	var/soft_tissue_armor = 14

/obj/item/bodypart/chest
	soft_tissue_armor = 18

/obj/item/bodypart/head
	soft_tissue_armor = 10

// DD's own chest and head organs. Mojave's tissue organs set theirs in muscle.dm, bone.dm and vessel.dm. Organ armor
// is only read by bullets, so PUNCTURE is how much of a round each soaks.

TYPEINFO_DEF(/obj/item/organ/brain)
	default_armor = list(BLUNT = 10, PUNCTURE = 18, SLASH = 5, LASER = 10, ENERGY = 0, BOMB = 0, BIO = 100, FIRE = 10, ACID = 10)

/obj/item/organ/brain
	// Of what's behind the skull: about 70% of head hits.
	bullet_hit_chance = 82
	bullet_depth = BULLET_DEPTH_INNER
	bullet_vital = TRUE
	bullet_behind = /obj/item/organ/bone/head
	// Soft, and shut in bone with nowhere for a cavity to go.
	bullet_brittleness = 12

TYPEINFO_DEF(/obj/item/organ/eyes)
	default_armor = list(BLUNT = 10, PUNCTURE = 10, SLASH = 5, LASER = 10, ENERGY = 0, BOMB = 0, BIO = 100, FIRE = 10, ACID = 10)

/obj/item/organ/eyes
	bullet_hit_chance = 5
	bullet_depth = BULLET_DEPTH_MIDDLE

/datum/typeinfo/obj/item/organ/lungs
	default_armor = list(BLUNT = 10, PUNCTURE = 10, SLASH = 5, LASER = 10, ENERGY = 0, BOMB = 0, BIO = 100, FIRE = 10, ACID = 10)

/obj/item/organ/lungs
	maxHealth = 50
	bullet_hit_chance = 60
	bullet_torso_zone = BODY_ZONE_CHEST
	bullet_depth = BULLET_DEPTH_INNER
	bullet_vital = TRUE

/datum/typeinfo/obj/item/organ/heart
	default_armor = list(BLUNT = 10, PUNCTURE = 28, SLASH = 5, LASER = 10, ENERGY = 0, BOMB = 0, BIO = 100, FIRE = 10, ACID = 10)

/obj/item/organ/heart
	maxHealth = 30
	bullet_hit_chance = 20
	bullet_torso_zone = BODY_ZONE_CHEST
	bullet_depth = BULLET_DEPTH_INNER
	bullet_vital = TRUE

TYPEINFO_DEF(/obj/item/organ/liver)
	default_armor = list(BLUNT = 10, PUNCTURE = 30, SLASH = 5, LASER = 10, ENERGY = 0, BOMB = 0, BIO = 100, FIRE = 10, ACID = 10)

/obj/item/organ/liver
	maxHealth = 30
	bullet_hit_chance = 35
	bullet_torso_zone = BODY_ZONE_PRECISE_GROIN
	bullet_depth = BULLET_DEPTH_INNER
	bullet_vital = TRUE

TYPEINFO_DEF(/obj/item/organ/stomach)
	default_armor = list(BLUNT = 10, PUNCTURE = 20, SLASH = 5, LASER = 10, ENERGY = 0, BOMB = 0, BIO = 100, FIRE = 10, ACID = 10)

/obj/item/organ/stomach
	maxHealth = 40
	bullet_hit_chance = 35
	bullet_torso_zone = BODY_ZONE_PRECISE_GROIN
	bullet_depth = BULLET_DEPTH_INNER

TYPEINFO_DEF(/obj/item/organ/kidneys)
	default_armor = list(BLUNT = 10, PUNCTURE = 28, SLASH = 5, LASER = 10, ENERGY = 0, BOMB = 0, BIO = 100, FIRE = 10, ACID = 10)

/obj/item/organ/kidneys
	maxHealth = 30
	bullet_hit_chance = 15
	bullet_torso_zone = BODY_ZONE_PRECISE_GROIN

/obj/item/organ/appendix
	bullet_hit_chance = 5
	bullet_torso_zone = BODY_ZONE_PRECISE_GROIN
	bullet_depth = BULLET_DEPTH_INNER

/proc/cmp_organ_bullet_depth(obj/item/organ/a, obj/item/organ/b)
	return a.bullet_depth - b.bullet_depth

/mob/living/carbon/human
	/// What get_bullet_transfer_fraction() left for each organ it crossed, as organ = damage, waiting to see whether the hit lands.
	var/tmp/list/pending_bullet_organs
	var/tmp/obj/item/bodypart/pending_bullet_part
	/// The half of the torso that hit landed on (BODY_ZONE_CHEST or BODY_ZONE_PRECISE_GROIN).
	var/tmp/pending_bullet_torso_half
	/// Of the energy that path stopped, the share that became damage.
	var/tmp/pending_bullet_damage_share

/mob/living/carbon/human/get_bullet_transfer_fraction(obj/projectile/P, def_zone)
	pending_bullet_organs = null
	pending_bullet_part = null
	pending_bullet_damage_share = null
	var/obj/item/bodypart/hit_part = isbodypart(def_zone) ? def_zone : get_bodypart(deprecise_zone(def_zone))
	if(!hit_part || P.damage <= 0)
		return ..()

	// Armor first (ballistic_armor.dm), then the body, in one go: whatever gets through the armor reaches the body as
	// it came out, slower, poorer and more mangled. Neither the round's lost energy nor its speed is put back until the
	// end, so the body sees it as it is.
	var/start_damage = P.damage
	var/start_speed = P.speed
	var/torso_half = def_zone == BODY_ZONE_PRECISE_GROIN ? BODY_ZONE_PRECISE_GROIN : BODY_ZONE_CHEST
	var/zone = get_ballistic_zone(def_zone, P)
	var/list/stopped = stop_bullet_with_armor(P, hit_part, zone)
	if(stopped)
		P.damage = start_damage
		P.speed = start_speed
		return land_armor_blow(P, hit_part, torso_half, zone, stopped[1], stopped[2])

	var/remaining = P.damage
	var/wound = 0
	var/list/organ_damage = list()
	var/list/crossed = list()
	// Which organs lie on its path. Luck steers it a little off the vital ones.
	var/list/on_path = list()
	var/luck = get_special_offset(SPECIAL_LUCK)
	for(var/obj/item/organ/O in hit_part.contained_organs)
		if(O.cosmetic_only || (O.bullet_torso_zone && O.bullet_torso_zone != torso_half))
			continue
		if(prob(O.bullet_hit_chance * (O.bullet_vital ? 1 - SPECIAL_LUCK_VITAL_DODGE * luck : 1)))
			on_path += O
	for(var/obj/item/organ/O as anything in on_path)
		if(O.organ_flags & ORGAN_DEAD)
			continue
		// Inside a shell, reached only where the shell is, whole or cracked: no skull on the path, no brain.
		if(O.bullet_shielded(on_path))
			continue
		crossed += O
	shuffle_inplace(crossed) // Organs at the same depth come in any order.
	sortTim(crossed, GLOBAL_PROC_REF(cmp_organ_bullet_depth))

	var/list/path = list(hit_part) + crossed
	var/width = max(P.bullet_width, 0.5)
	// Weight over frontal area keeps a round boring on; a light, fast one yaws and gives up sooner.
	var/drive = (P.bullet_mass / width ** 2 / MS13_BULLET_TISSUE_DENSITY_REFERENCE / P.get_destabilisation_factor()) ** MS13_BULLET_TISSUE_DENSITY_EXPONENT
	// The temporary cavity, by frontal area and speed, split evenly over everything the round reaches.
	var/cavity = remaining * clamp(MS13_BULLET_CAVITY * (width ** 2 * P.get_velocity() ** 2 - 1), 0, MS13_BULLET_CAVITY_MAX)
	remaining -= cavity

	var/atom/deepest = hit_part
	for(var/i in 1 to length(path))
		var/atom/layer = path[i]
		var/obj/item/organ/organ = isorgan(layer) ? layer : null
		var/stopping = (organ ? organ.get_bullet_soak_power(P) : ms13_armor_stopping_power(hit_part.soft_tissue_armor, P)) * body_depth
		var/share = stopping / max(stopping + remaining * P.get_velocity() * P.get_own_hardness_ratio() * drive, 1)
		deepest = layer
		var/cavity_here = cavity / (length(path) - i + 1)
		cavity -= cavity_here
		wound += soak_bullet(layer, cavity_here, organ_damage)
		var/is_bone = istype(organ, /obj/item/organ/bone)
		// A bone now and then turns aside a round it would have soaked most of anyway, sparing what's behind it. A
		// heavy round is harder to throw off.
		if(is_bone && prob(100 * share ** MS13_BULLET_BONE_DEFLECT_EXPONENT * P.get_destabilisation_factor()))
			wound += soak_bullet(layer, remaining + cavity, organ_damage)
			remaining = 0
			break
		var/soaked = remaining * share
		remaining -= soaked
		wound += soak_bullet(layer, soaked, organ_damage)
		// It deforms by what it gave up: a round that had to dump half its energy comes out of it mangled. On bone a
		// light, fast round yaws and breaks up more, a heavy one less (get_destabilisation_factor()). Kept above 0
		// integrity, which would delete it in the middle of this hit.
		var/deform = min(MS13_BULLET_DEFORM * share * (is_bone ? P.get_destabilisation_factor() : 1), P.getBIntegrity() - 1)
		if(deform > 0)
			P.adjustIntegrity(-deform)

	// Too little left to get out: it stops in the deepest thing it reached.
	if(remaining < MS13_BULLET_OVERPEN_MIN_REMAINING)
		wound += soak_bullet(deepest, remaining, organ_damage)
		remaining = 0

	// Put back as it came in: penetrating_hit() takes what this stopped out of it, speed and all.
	P.damage = start_damage
	P.speed = start_speed
	var/damage = wound
	for(var/obj/item/organ/O as anything in organ_damage)
		damage += organ_damage[O]
	// What the armor took is stopped too, but none of it is damage to the body.
	pending_bullet_damage_share = min(1, damage / max(start_damage - remaining, 0.01))
	if(length(organ_damage))
		pending_bullet_organs = organ_damage
		pending_bullet_part = hit_part
		pending_bullet_torso_half = torso_half
	if(P.firer)
		var/list/names = list()
		for(var/obj/item/organ/O as anything in organ_damage)
			names += "[O] ([round(organ_damage[O], 0.1)])"
		log_combat(P.firer, src, "shot in the [zone]", P, "through [length(names) ? english_list(names) : "flesh only"], [round(damage, 0.1)] damage, [round(remaining, 0.1)]/[start_damage] carried on, integrity [round(P.getBIntegrity(), 1)]")
	return 1 - remaining / start_damage

/// Worn ballistic armor over `part`, outermost first: a power armor plate, then clothing.
/mob/living/carbon/human/proc/get_ballistic_layers(obj/item/bodypart/part)
	. = list()
	if(wearing_power_armor())
		var/obj/item/clothing/suit/space/hardsuit/ms13/power_armor/suit = wear_suit
		var/obj/item/plate = suit.module_armor[part.body_zone]
		if(plate?.get_integrity() > 0 && plate.get_ballistic_armor())
			. += plate
	for(var/obj/item/clothing/worn as anything in clothingonpart(part))
		if(worn.get_ballistic_armor())
			. += worn

/// Runs P through the armor on `zone`. Returns list(blow, layer that stopped it), or null if it got through.
/mob/living/carbon/human/proc/stop_bullet_with_armor(obj/projectile/P, obj/item/bodypart/part, zone)
	for(var/obj/item/worn as anything in get_ballistic_layers(part))
		var/datum/ballistic_armor/armor = worn.get_ballistic_armor()
		var/list/stopped = armor.resolve_worn(P, zone, worn)
		if(stopped)
			if(P.firer)
				log_combat(P.firer, src, "shot in the [zone]", P, "stopped by [worn] ([armor.name]), [round(stopped[1], 0.1)] blow")
			return stopped

/**
 * A round armor stopped lands as a blow: a bruise, not a wound channel. Where the armor guards the vitals, all of it
 * stays in the flesh; elsewhere part of it carries into an organ behind. Returns the stop fraction (always all of it).
 */
/mob/living/carbon/human/proc/land_armor_blow(obj/projectile/P, obj/item/bodypart/part, torso_half, zone, blunt, datum/ballistic_armor/stopper)
	P.sharpness = NONE
	P.embedding = null
	pending_bullet_damage_share = blunt / P.damage
	if(blunt <= 0 || stopper.guards_vitals(zone))
		return 1
	var/list/behind = list()
	for(var/obj/item/organ/O in part.contained_organs)
		if((O.bullet_torso_zone && O.bullet_torso_zone != torso_half) || (O.organ_flags & ORGAN_DEAD) || O.cosmetic_only)
			continue
		if(O.bullet_hit_chance > 0)
			behind[O] = O.bullet_hit_chance
	if(!length(behind))
		return 1
	var/obj/item/organ/struck = pick_weight(behind)
	pending_bullet_organs = list()
	pending_bullet_organs[struck] = blunt * MS13_BALLISTIC_VITAL_BLUNT_SHARE
	pending_bullet_part = part
	pending_bullet_torso_half = torso_half
	return 1

/// Of what a layer soaks, its bullet_damage_ratio becomes damage. An organ keeps MS13_BULLET_ORGAN_SHARE of that;
/// the rest, and all of the soft tissue's, is the wound in the limb. Returns the wound's part.
/mob/living/carbon/human/proc/soak_bullet(atom/layer, soaked, list/organ_damage)
	var/damage = soaked * clamp(layer.bullet_damage_ratio, 0, 1)
	if(!isorgan(layer))
		return damage
	organ_damage[layer] += damage * MS13_BULLET_ORGAN_SHARE
	return damage * (1 - MS13_BULLET_ORGAN_SHARE)

/mob/living/carbon/human/get_bullet_damage_share(obj/projectile/P, stop_fraction)
	return isnull(pending_bullet_damage_share) ? ..() : pending_bullet_damage_share

/// The organs' damage comes out of the limb's, never on top of it.
/mob/living/carbon/human/divert_bullet_damage(obj/projectile/P)
	. = 0
	for(var/obj/item/organ/O as anything in pending_bullet_organs)
		. += pending_bullet_organs[O]

/// The organs on the round's path take their share once the hit has landed.
/mob/living/carbon/human/finish_bullet_hit(obj/projectile/P, diverted, landed)
	var/list/organ_damage = pending_bullet_organs
	var/obj/item/bodypart/part = pending_bullet_part
	pending_bullet_organs = null
	pending_bullet_part = null
	pending_bullet_damage_share = null
	var/torso_half = pending_bullet_torso_half
	pending_bullet_torso_half = null
	if(!landed || !part || diverted <= 0)
		return
	for(var/obj/item/organ/O as anything in organ_damage)
		apply_bullet_organ_damage(part, O, organ_damage[O], organ_damage, P.firer, torso_half, P.sharpness ? P.get_velocity() ** MS13_BULLET_SHOCK_EXPONENT : 0)

/// Some of an organ's damage bursts out into organs near it that weren't on the round's path, taken out of that
/// organ's own, never added to it. A round's channel (`shock`, 0 for a blow) tears each by its brittleness times that.
/mob/living/carbon/human/proc/apply_bullet_organ_damage(obj/item/bodypart/hit_part, obj/item/organ/struck, amount, list/on_path, atom/firer, torso_half, shock)
	var/left = amount
	for(var/obj/item/organ/O in hit_part.contained_organs)
		if((O.bullet_torso_zone && O.bullet_torso_zone != torso_half) || (O in on_path) || O.bullet_shielded(on_path) || (O.organ_flags & ORGAN_DEAD) || O.cosmetic_only || !prob(O.bullet_hit_chance * MS13_BULLET_SPLASH_CHANCE_MULT))
			continue
		var/splash = min(left, amount * MS13_BULLET_SPLASH_SHARE)
		if(splash <= 0)
			break
		O.bullet_tear(splash, shock)
		left -= splash
		if(firer)
			log_combat(firer, src, "bullet splash hit [O]", addition = "[round(splash, 0.1)] damage")
	struck.bullet_tear(left, shock)

/// Tears it by `energy` a round put in, times its brittleness and `shock` for a round's channel.
/obj/item/organ/proc/bullet_tear(energy, shock)
	var/before = damage
	tear(energy * max(bullet_brittleness * shock, 1))
	bullet_shock_damage += max(damage - before - energy, 0)

#ifdef UNIT_TESTS
/// A simple bullet lands on a body like a blow: it hurts, it stays in, and it never takes the path through.
/datum/unit_test/ms13_simple_bullet
	name = "BULLETS: Simple Bullets Land Like A Blow"

/datum/unit_test/ms13_simple_bullet/Run()
	var/mob/living/carbon/human/victim = allocate(/mob/living/carbon/human/consistent)
	var/obj/projectile/bullet/ms13/a762/bullet = allocate(/obj/projectile/bullet/ms13/a762)
	bullet.simple_bullet = TRUE
	var/integrity = bullet.getBIntegrity()
	var/brute = victim.getBruteLoss()
	var/result = bullet.penetrating_hit(victim, BODY_ZONE_CHEST)
	if(result == BULLET_ACT_FORCE_PIERCE || victim.getBruteLoss() <= brute || bullet.getBIntegrity() != integrity)
		Fail("A simple bullet went through a body, did no harm, or took the path through it.")

/// A human facing north, hit from the front, with every armor they wear covering every zone.
/datum/unit_test/proc/make_ballistic_target(list/worn)
	var/mob/living/carbon/human/consistent/target = allocate(/mob/living/carbon/human/consistent)
	target.setDir(NORTH)
	for(var/path in worn)
		var/obj/item/item = allocate(path)
		target.equip_to_slot_if_possible(item, ispath(path, /obj/item/clothing/under) ? ITEM_SLOT_ICLOTHING : ITEM_SLOT_OCLOTHING, TRUE, TRUE, bypass_equip_delay_self = TRUE)
	return target

/datum/unit_test/proc/cover_fully(datum/ballistic_armor/armor)
	for(var/zone in armor.coverage)
		armor.coverage[zone] = 100

/// The energy a body took: limb damage, and organ damage less what shock tore beyond it.
/datum/unit_test/proc/total_body_damage(mob/living/carbon/human/H)
	. = H.getBruteLoss()
	for(var/obj/item/organ/O as anything in H.organs)
		. += max(O.damage - O.bullet_shock_damage, 0)

/// Power armor takes what it stops on the plate; only a vehicle-grade round still hurts the wearer.
/datum/unit_test/ms13_power_armor_stops_rounds
	name = "BULLETS: Power Armor Grounds What It Stops"

/datum/unit_test/ms13_power_armor_stops_rounds/Run()
	var/mob/living/carbon/human/wearer = make_ballistic_target(list(/obj/item/clothing/suit/space/hardsuit/ms13/power_armor/t51))
	var/obj/item/ms13/power_armor/plate = astype(wearer.wear_suit, /obj/item/clothing/suit/space/hardsuit/ms13/power_armor).module_armor[BODY_ZONE_CHEST]
	cover_fully(plate.get_ballistic_armor())
	var/plate_before = plate.get_integrity()
	for(var/round_name in list("9mm", ".308", ".50"))
		var/obj/projectile/P = make_reference_round(round_name)
		P.Angle = 180
		var/result = P.penetrating_hit(wearer, BODY_ZONE_CHEST)
		if(result == BULLET_ACT_FORCE_PIERCE || total_body_damage(wearer))
			Fail("T-51 plating let a [round_name] through ([result]) or passed its blow on ([total_body_damage(wearer)] damage).")
	if(plate.get_integrity() >= plate_before)
		Fail("The plating stopped three rounds without wearing.")

	for(var/shell_type in list(/obj/projectile/bullet/ms13/vehicle_autocannon, /obj/projectile/bullet/cannonball/ms13_vehicle/medium))
		var/obj/projectile/shell = allocate(shell_type)
		shell.Angle = 180
		var/before = total_body_damage(wearer)
		shell.penetrating_hit(wearer, BODY_ZONE_CHEST)
		if(total_body_damage(wearer) <= before)
			Fail("A [shell] didn't hurt someone in T-51 plating.")

/// Worn armor by the spec: what it covers stops what it should with a light blow, AP gets through poorer, and a gap
/// or an uncovered zone is no armor at all.
/datum/unit_test/ms13_bullet_worn_armor
	name = "BULLETS: Worn Armor"

/datum/unit_test/ms13_bullet_worn_armor/Run()
	// Combat armor (medium composite) stops a 9mm with a light blow kept off the vitals.
	var/mob/living/carbon/human/vest_wearer = make_ballistic_target(list(/obj/item/clothing/suit/armor/ms13/combat))
	var/obj/item/clothing/suit = vest_wearer.wear_suit
	cover_fully(suit.get_ballistic_armor())
	var/suit_before = suit.get_integrity()
	var/obj/projectile/pistol = make_reference_round("9mm")
	pistol.Angle = 180
	if(pistol.penetrating_hit(vest_wearer, BODY_ZONE_CHEST) == BULLET_ACT_FORCE_PIERCE)
		Fail("A 9mm got through combat armor.")
	var/pistol_blow = vest_wearer.getBruteLoss()
	var/organ_damage = total_body_damage(vest_wearer) - pistol_blow
	if(pistol_blow <= 0 || pistol_blow > 12 || organ_damage > 0)
		Fail("A 9mm stopped by combat armor landed a [pistol_blow] blow and [organ_damage] organ damage (expected 1-12, none).")
	if(suit.get_integrity() >= suit_before)
		Fail("Combat armor stopped a 9mm without wearing.")

	// An AP rifle round gets through it into the body, and the armor, body and what flies on never add up to more
	// than it brought.
	var/mob/living/carbon/human/armored = make_ballistic_target(list(/obj/item/clothing/suit/armor/ms13/combat))
	var/obj/item/clothing/plate = armored.wear_suit
	cover_fully(plate.get_ballistic_armor())
	var/plate_before = plate.get_integrity()
	var/obj/projectile/rifle = make_reference_round(".308 AP")
	rifle.Angle = 180
	var/energy = rifle.damage
	var/carried_on = rifle.penetrating_hit(armored, BODY_ZONE_CHEST) == BULLET_ACT_FORCE_PIERCE ? rifle.damage : 0
	var/dealt = total_body_damage(armored)
	if(dealt <= 0 || plate.get_integrity() >= plate_before || dealt + carried_on > energy + 0.25)
		Fail("AP .308 through combat armor: [dealt] dealt, [carried_on] carried on of [energy], plate [plate_before] -> [plate.get_integrity()].")

	// A vest over the chest does nothing for a round in the gut.
	var/mob/living/carbon/human/gut_shot = make_ballistic_target(list(/obj/item/clothing/suit/armor/ms13/vest))
	var/obj/item/clothing/vest = gut_shot.wear_suit
	var/vest_before = vest.get_integrity()
	var/obj/projectile/low = make_reference_round("9mm")
	low.Angle = 180
	low.penetrating_hit(gut_shot, BODY_ZONE_PRECISE_GROIN)
	if(vest.get_integrity() != vest_before)
		Fail("A kevlar vest over the chest took a round in the lower torso.")
/// Sets every organ in `zone` to the hit chance `chances` gives its type, 0 for the rest.
/datum/unit_test/proc/set_bullet_paths(mob/living/carbon/human/H, zone, list/chances)
	var/obj/item/bodypart/part = H.get_bodypart(zone)
	for(var/obj/item/organ/O in part.contained_organs)
		O.bullet_hit_chance = 0
		for(var/path in chances)
			if(istype(O, path))
				O.bullet_hit_chance = chances[path]

/// The brain is reached only through the skull, a weak round off a rib now and then spares the heart behind it, and a
/// round breaks only the bone it crosses.
/datum/unit_test/ms13_bullet_biology
	name = "BULLETS: Skull, Bone Deflection And Fractures"

/datum/unit_test/ms13_bullet_biology/Run()
	for(var/i in 1 to 10)
		var/mob/living/carbon/human/H = make_ballistic_target(list())
		set_bullet_paths(H, BODY_ZONE_HEAD, list(/obj/item/organ/brain = 100, /obj/item/organ/eyes = 100))
		var/obj/projectile/P = allocate(/obj/projectile/bullet/ms13/a308)
		P.Angle = 180
		P.penetrating_hit(H, BODY_ZONE_HEAD)
		var/obj/item/organ/brain/brain = H.getorganslot(ORGAN_SLOT_BRAIN)
		if(brain.damage)
			Fail("A round that missed the skull hurt the brain ([brain.damage]).")
			break

	var/list/spared = list()
	for(var/round_type in list(/obj/projectile/bullet/ms13/c22, /obj/projectile/bullet/ms13/a50MG))
		spared[round_type] = 0
		for(var/i in 1 to 200)
			var/mob/living/carbon/human/H = make_ballistic_target(list())
			set_bullet_paths(H, BODY_ZONE_CHEST, list(/obj/item/organ/bone/chest = 100, /obj/item/organ/heart = 100))
			var/obj/item/organ/heart/heart = H.getorganslot(ORGAN_SLOT_HEART)
			heart.bullet_torso_zone = null
			var/obj/projectile/P = allocate(round_type)
			P.Angle = 180
			P.penetrating_hit(H, BODY_ZONE_CHEST)
			if(!heart.damage)
				spared[round_type]++
	// ponytail: statistical; a .22 is turned aside ~15% of the time (expect ~30 of 200), a .50 essentially never.
	if(spared[/obj/projectile/bullet/ms13/c22] < 10 || spared[/obj/projectile/bullet/ms13/a50MG] > 3)
		Fail("Ribs spared the heart from [spared[/obj/projectile/bullet/ms13/c22]] of 200 .22s and [spared[/obj/projectile/bullet/ms13/a50MG]] of 200 .50s.")

	// A thinner body catches less of the same round: a person, and a creature.
	var/list/caught = list()
	for(var/depth in list(1, 0.85))
		var/mob/living/carbon/human/H = make_ballistic_target(list())
		set_bullet_paths(H, BODY_ZONE_CHEST, list(/obj/item/organ/muscle = 100))
		H.body_depth = depth
		var/mob/living/basic/ms13/ghoul/ghoul = allocate(/mob/living/basic/ms13/ghoul)
		ghoul.body_depth = depth
		caught += H.get_bullet_transfer_fraction(allocate(/obj/projectile/bullet/ms13/a308), BODY_ZONE_CHEST)
		caught += ghoul.get_bullet_transfer_fraction(allocate(/obj/projectile/bullet/ms13/a308), BODY_ZONE_CHEST)
	if(caught[3] >= caught[1] || caught[4] >= caught[2])
		Fail("A thinner body caught as much of a .308 or more: person [caught[1]] -> [caught[3]], ghoul [caught[2]] -> [caught[4]].")

	for(var/i in 1 to 10)
		var/mob/living/carbon/human/H = make_ballistic_target(list())
		set_bullet_paths(H, BODY_ZONE_CHEST, list(/obj/item/organ/muscle = 100, /obj/item/organ/lungs = 100))
		var/obj/projectile/P = allocate(/obj/projectile/bullet/ms13/vehicle_autocannon)
		P.Angle = 180
		P.penetrating_hit(H, BODY_ZONE_CHEST)
		var/obj/item/organ/bone/chest/ribs = H.getorganslot(ORGAN_SLOT_BONE_CHEST)
		if(ribs.damage)
			Fail("A 30mm shell that missed the ribs broke them anyway ([ribs.damage]).")
			break

#endif
