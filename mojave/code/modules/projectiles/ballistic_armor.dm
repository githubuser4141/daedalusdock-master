/*
 * Ballistic armor (docs/BALLISTICS_SPEC.md). A layer is a material, a quality (0-40) and a thickness tier (real mm). A round's
 * power against it comes from its kinetic energy (bullet_mass x velocity squared) over its width, how much the
 * material cares about speed, and how far the round is too soft for it. Power under the layer's resistance stops
 * it, with some of its energy reaching the wearer as a blow; over it, the round goes on, poorer and more mangled the
 * closer it came to stopping. Damage stays the round's energy budget throughout, and is never added to.
 *
 * ponytail: material numbers were fitted offline (tools/ballistics_fit) against the spec's section 5 tables for the
 * round values in its tracker, with thickness tiers held at real millimetres. Refit if those change; the rig
 * (Phase 8) checks them in game.
 */

GLOBAL_LIST_INIT(ballistic_materials, init_subtypes_w_path_keys(/datum/ballistic_material))

GLOBAL_LIST_INIT(ballistic_zone_aliases, list(
	BA_UPPER_TORSO = list(BA_UPPER_TORSO_FRONT),
	BA_LOWER_TORSO = list(BA_LOWER_TORSO_FRONT),
	BA_BACK_TORSO = list(BA_UPPER_TORSO_BACK, BA_LOWER_TORSO_BACK),
	BA_SIDES = list(BA_UPPER_TORSO_SIDES, BA_LOWER_TORSO_SIDES),
	BA_ENTIRE_TORSO = list(BA_UPPER_TORSO_FRONT, BA_UPPER_TORSO_BACK, BA_UPPER_TORSO_SIDES, BA_LOWER_TORSO_FRONT, BA_LOWER_TORSO_BACK, BA_LOWER_TORSO_SIDES),
	BA_ENTIRE_BODY = list(BA_UPPER_TORSO_FRONT, BA_UPPER_TORSO_BACK, BA_UPPER_TORSO_SIDES, BA_LOWER_TORSO_FRONT, BA_LOWER_TORSO_BACK, BA_LOWER_TORSO_SIDES, BA_ARMS, BA_LEGS),
))

/// zone/alias = value (or a plain list of them) to concrete zone = value. Later entries win, so an alias can be narrowed after it.
/proc/expand_ballistic_zones(list/zones)
	. = list()
	for(var/zone in zones)
		var/value = zones[zone]
		for(var/concrete in GLOB.ballistic_zone_aliases[zone] || list(zone))
			.[concrete] = isnull(value) ? TRUE : value

/datum/ballistic_material
	var/name
	/// Thickness in mm at each tier (BA_THICKNESS_*).
	var/list/tier_mm
	/// Resistance = this x quality x mm to thickness_exponent.
	var/resistance_coeff
	/// How fast resistance grows with thickness: about linear for leather and mild steel, faster for hard plate,
	/// as with real perforation (de Marre-style).
	var/thickness_exponent = 1
	/// Quality of a typical armor of this material.
	var/default_quality
	/// How much speed matters on top of energy: fibers get cut by fast rounds, hard plates care about weight instead.
	var/velocity_exponent = 0
	/// A round softer than this (get_own_hardness_ratio()) flattens against it...
	var/hardness = 1
	/// ...and loses power by (its hardness / this hardness) to this power.
	var/softness_exponent = 0
	/// Share of a round it barely stops that reaches the wearer as a blow; rigid plates spread it, fibers give.
	var/blunt_transfer
	/// How fast that blow falls off with how far short the round fell.
	var/blunt_exponent
	/// How fast the energy a round loses getting through falls off with how far ahead of the armor it was.
	var/loss_exponent
	/// How badly getting through mangles a round.
	var/round_deform
	/// Max integrity per thickness tier.
	var/integrity_per_tier
	/// Integrity lost per point of energy it absorbs.
	var/brittleness
	/// Share of max integrity one hit can take, short of anti-materiel rounds.
	var/per_hit_integrity_cap = 1

/datum/ballistic_material/leather
	name = "leather"
	tier_mm = list(6.5, 12, 18, 26, 80)
	resistance_coeff = 0.511
	thickness_exponent = 1.04
	default_quality = 4
	velocity_exponent = 0.14
	hardness = 0.67
	softness_exponent = 4
	blunt_transfer = 0.24
	blunt_exponent = 0.86
	loss_exponent = 1
	round_deform = 0.2
	integrity_per_tier = 40
	brittleness = 0.5

/datum/ballistic_material/fiber
	name = "ballistic fiber"
	tier_mm = list(4, 8, 12, 18, 30)
	resistance_coeff = 8.18
	thickness_exponent = 0.75
	default_quality = 9
	velocity_exponent = 1.29
	hardness = 0.75
	softness_exponent = 4
	blunt_transfer = 0.41
	blunt_exponent = 0.3
	loss_exponent = 4
	round_deform = 0.3
	integrity_per_tier = 40
	brittleness = 0.6

/datum/ballistic_material/mild_steel
	name = "mild steel"
	tier_mm = list(2, 4, 8, 14, 30)
	resistance_coeff = 1.587
	thickness_exponent = 0.89
	default_quality = 13
	velocity_exponent = -0.63
	hardness = 2.25
	softness_exponent = 0.65
	blunt_transfer = 0.18
	blunt_exponent = 1.36
	loss_exponent = 1.74
	round_deform = 0.7
	integrity_per_tier = 60
	brittleness = 0.4

/datum/ballistic_material/ballistic_steel
	name = "ballistic steel"
	tier_mm = list(3, 6.5, 10, 25, 40)
	resistance_coeff = 0.0853
	thickness_exponent = 1.45
	default_quality = 25
	velocity_exponent = -1.2
	hardness = 2.25
	softness_exponent = 2.48
	blunt_transfer = 0.37
	blunt_exponent = 1.19
	loss_exponent = 4
	round_deform = 1
	integrity_per_tier = 80
	brittleness = 0.25

/// Ceramic over a backing: shatters rounds, but cracks doing it.
/datum/ballistic_material/composite
	name = "composite"
	tier_mm = list(8, 12, 20, 45, 55)
	resistance_coeff = 0.0703
	thickness_exponent = 1.36
	default_quality = 32
	velocity_exponent = -0.97
	hardness = 1.98
	softness_exponent = 2.32
	blunt_transfer = 0.35
	blunt_exponent = 0.6
	loss_exponent = 4
	round_deform = 1.5
	integrity_per_tier = 30
	brittleness = 1.2
	per_hit_integrity_cap = 0.15

/// Utility power armor's plating: composite built to soak blows rather than shatter rounds.
/datum/ballistic_material/composite/impact
	name = "impact-absorbing composite"
	default_quality = 28
	blunt_transfer = 0.3
	brittleness = 0.8

/datum/ballistic_armor
	var/name = "armor"
	/// A /datum/ballistic_material path, swapped for the shared instance on New().
	var/datum/ballistic_material/material = /datum/ballistic_material/leather
	/// 0-40. Null takes the material's.
	var/quality
	var/thickness = BA_THICKNESS_MEDIUM
	/// Null takes the material's integrity_per_tier for its thickness.
	var/max_integrity
	var/integrity
	/// Zone or alias = percent chance a hit there lands on this armor.
	var/list/coverage = list(BA_ENTIRE_BODY = 100)
	/// Zones where stopping a round keeps it off the vitals.
	var/list/vital_zones = list(BA_ENTIRE_BODY)
	/// BA_SUBARMOR_*, for the armor under this one.
	var/subarmor_type
	/// A /datum/ballistic_armor path, made on New().
	var/datum/ballistic_armor/subarmor
	/// Power armor: what it stops is taken by the plate, not the wearer, short of vehicle-grade rounds.
	var/grounds_blunt = FALSE
	/// Wear goes onto the item worn (its atom_integrity, so it breaks and repairs like it), not this datum's own.
	var/uses_holder_integrity = TRUE

/datum/ballistic_armor/New(new_material, new_thickness)
	material = GLOB.ballistic_materials[new_material || material]
	thickness = new_thickness || thickness
	quality ||= material.default_quality
	max_integrity ||= material.integrity_per_tier * thickness
	integrity = max_integrity
	coverage = expand_ballistic_zones(coverage)
	vital_zones = expand_ballistic_zones(vital_zones)
	if(subarmor)
		subarmor = new subarmor

/datum/ballistic_armor/Destroy(force)
	QDEL_NULL(subarmor)
	return ..()

/// Whether a hit on `zone` (from get_ballistic_zone()) lands on this armor rather than a gap in it.
/datum/ballistic_armor/proc/covers(zone)
	return prob(coverage[zone])

/// Whether stopping a round on `zone` keeps it off the vitals behind.
/datum/ballistic_armor/proc/guards_vitals(zone)
	return !!vital_zones[zone]

/**
 * Where on the body P lands, as a BA_* zone. def_zone is the hit location already rolled (aim, miss chance, and
 * settle_torso_zone() for which half of the torso); for the torso this adds which way the wearer faces the round.
 */
/mob/living/carbon/human/proc/get_ballistic_zone(def_zone, obj/projectile/P)
	switch(deprecise_zone(def_zone))
		if(BODY_ZONE_HEAD)
			return BA_HEAD
		if(BODY_ZONE_L_ARM, BODY_ZONE_R_ARM)
			return BA_ARMS
		if(BODY_ZONE_L_LEG, BODY_ZONE_R_LEG)
			return BA_LEGS
	var/lower = def_zone == BODY_ZONE_PRECISE_GROIN
	// The round comes from the opposite of where it's heading.
	var/off_facing = abs(closer_angle_difference(dir2angle(dir), P.Angle + 180))
	if(off_facing <= MS13_BALLISTIC_FRONT_ARC)
		return lower ? BA_LOWER_TORSO_FRONT : BA_UPPER_TORSO_FRONT
	if(off_facing >= 180 - MS13_BALLISTIC_FRONT_ARC)
		return lower ? BA_LOWER_TORSO_BACK : BA_UPPER_TORSO_BACK
	return lower ? BA_LOWER_TORSO_SIDES : BA_UPPER_TORSO_SIDES

/// Share of its integrity left, on the item worn if it keeps it there.
/datum/ballistic_armor/proc/get_integrity_ratio(obj/holder)
	if(uses_holder_integrity && holder?.uses_integrity)
		return holder.get_integrity() / holder.max_integrity
	return integrity / max_integrity

/datum/ballistic_armor/proc/get_resistance(obj/holder)
	return quality * material.resistance_coeff * material.tier_mm[thickness] ** material.thickness_exponent * (MS13_BALLISTIC_BROKEN_RESISTANCE + (1 - MS13_BALLISTIC_BROKEN_RESISTANCE) * get_integrity_ratio(holder))

/datum/ballistic_armor/proc/get_round_power(obj/projectile/P)
	var/energy_density = P.get_kinetic_energy() / max(P.bullet_width, 0.5)
	var/softness = min(1, P.get_own_hardness_ratio() / material.hardness) ** material.softness_exponent
	return MS13_BALLISTIC_POWER_SCALE * energy_density ** MS13_BALLISTIC_ENERGY_EXPONENT * P.get_velocity() ** material.velocity_exponent * softness

/**
 * Runs P into this layer. Returns the blow the wearer takes if it stopped P (P is left as it hit, for the caller to
 * end), or null if P got through, poorer, slower and more mangled for it.
 */
/datum/ballistic_armor/proc/resolve(obj/projectile/P, variance = TRUE, obj/holder)
	var/energy = P.damage
	var/ratio = get_round_power(P) / max(get_resistance(holder), 0.01)
	if(variance)
		ratio *= clamp(gaussian(1, MS13_BALLISTIC_VARIANCE), 0.6, 1.4)
	if(ratio < 1)
		var/blunt = energy * material.blunt_transfer * ratio ** material.blunt_exponent
		if(grounds_blunt && P.get_kinetic_energy() < MS13_BALLISTIC_VEHICLE_KE)
			blunt = 0
		absorb(P, energy - blunt, holder)
		return blunt
	var/lost = energy / ratio ** material.loss_exponent
	absorb(P, lost, holder)
	P.spend_energy(lost)
	var/deform = min(MS13_BULLET_DEFORM * lost / max(energy, 1) * material.round_deform * P.get_destabilisation_factor(), P.getBIntegrity() - 1)
	if(deform > 0)
		P.adjustIntegrity(-deform)
	return null

/// Integrity lost to `energy` absorbed from P. On the item worn, it's the same share of that item's integrity.
/datum/ballistic_armor/proc/absorb(obj/projectile/P, energy, obj/holder)
	var/loss = energy * material.brittleness
	if(P.get_kinetic_energy() < MS13_BALLISTIC_ANTI_MATERIEL_KE)
		loss = min(loss, max_integrity * material.per_hit_integrity_cap)
	if(uses_holder_integrity && holder?.uses_integrity)
		if(loss > 0 && !QDELETED(holder))
			holder.take_damage(loss / max_integrity * holder.max_integrity, BRUTE, null, FALSE)
		return
	integrity = max(integrity - loss, 0)

/**
 * P against this armor and what's under it, on `zone`. A gap in it lets P on to an underlayer (a backer only sits
 * behind the plate). Returns list(blow, the layer that stopped it) if one did, or null if P got through them all.
 */
/datum/ballistic_armor/proc/resolve_worn(obj/projectile/P, zone, obj/holder)
	if(!covers(zone))
		return subarmor_type == BA_SUBARMOR_UNDERLAYER ? subarmor.resolve_worn(P, zone) : null
	var/blunt = resolve(P, TRUE, holder)
	if(!isnull(blunt))
		return list(blunt, src)
	return subarmor?.resolve_worn(P, zone)

/obj/item
	/// A /datum/ballistic_armor path, made the first time a round meets it (get_ballistic_armor()).
	var/datum/ballistic_armor/ballistic_armor

/obj/item/proc/get_ballistic_armor()
	if(ispath(ballistic_armor))
		ballistic_armor = new ballistic_armor
	return ballistic_armor

// Armor profiles (spec section 7). A guide to how each material wears, not a closed list (D4).

/datum/ballistic_armor/leather_mk1
	name = "leather armor"

/datum/ballistic_armor/leather_mk2
	name = "thick leather armor"
	thickness = BA_THICKNESS_HIGH

/// The soft layer behind a composite plate. Only ever reached through the plate.
/datum/ballistic_armor/composite_backer
	name = "composite backer"
	material = /datum/ballistic_material/fiber
	thickness = BA_THICKNESS_LOW
	uses_holder_integrity = FALSE

/datum/ballistic_armor/combat_mk1
	name = "combat armor"
	material = /datum/ballistic_material/composite
	coverage = list(BA_UPPER_TORSO = 90, BA_LOWER_TORSO = 50, BA_SIDES = 15, BA_BACK_TORSO = 50)
	vital_zones = list(BA_UPPER_TORSO, BA_LOWER_TORSO, BA_BACK_TORSO)
	subarmor_type = BA_SUBARMOR_BACKER
	subarmor = /datum/ballistic_armor/composite_backer

/datum/ballistic_armor/combat_mk2
	name = "advanced combat armor"
	material = /datum/ballistic_material/composite
	thickness = BA_THICKNESS_HIGH
	coverage = list(BA_UPPER_TORSO = 100, BA_LOWER_TORSO = 70, BA_SIDES = 30, BA_BACK_TORSO = 90)
	vital_zones = list(BA_UPPER_TORSO, BA_LOWER_TORSO, BA_BACK_TORSO)
	subarmor_type = BA_SUBARMOR_BACKER
	subarmor = /datum/ballistic_armor/composite_backer

/// The leather worn under metal plates, wearing on its own.
/datum/ballistic_armor/leather_mk1/underlayer
	uses_holder_integrity = FALSE

/datum/ballistic_armor/leather_mk2/underlayer
	uses_holder_integrity = FALSE

/datum/ballistic_armor/metal
	name = "metal armor"
	material = /datum/ballistic_material/mild_steel
	thickness = BA_THICKNESS_LOW
	coverage = list(BA_UPPER_TORSO = 70, BA_LOWER_TORSO = 50, BA_SIDES = 30, BA_BACK_TORSO = 70)
	vital_zones = list(BA_UPPER_TORSO, BA_LOWER_TORSO, BA_BACK_TORSO)
	subarmor_type = BA_SUBARMOR_UNDERLAYER
	subarmor = /datum/ballistic_armor/leather_mk1/underlayer

/datum/ballistic_armor/metal/mk2
	name = "reinforced metal armor"
	thickness = BA_THICKNESS_MEDIUM

/datum/ballistic_armor/metal/mk3
	name = "heavy metal armor"
	thickness = BA_THICKNESS_HIGH
	coverage = list(BA_UPPER_TORSO = 100, BA_LOWER_TORSO = 80, BA_SIDES = 50, BA_BACK_TORSO = 90)
	vital_zones = list(BA_ENTIRE_BODY)
	subarmor = /datum/ballistic_armor/leather_mk2/underlayer

/datum/ballistic_armor/metal/mk3/reinforced
	name = "hardened metal armor"
	material = /datum/ballistic_material/ballistic_steel
	coverage = list(BA_UPPER_TORSO = 100, BA_LOWER_TORSO = 100, BA_SIDES = 70, BA_BACK_TORSO = 100)

/datum/ballistic_armor/kevlar_slim
	name = "slim kevlar vest"
	material = /datum/ballistic_material/fiber
	thickness = BA_THICKNESS_LOW
	coverage = list(BA_UPPER_TORSO = 75)
	vital_zones = list(BA_UPPER_TORSO)

/datum/ballistic_armor/kevlar
	name = "kevlar vest"
	material = /datum/ballistic_material/fiber
	coverage = list(BA_UPPER_TORSO = 75)
	vital_zones = list(BA_UPPER_TORSO)

/datum/ballistic_armor/kevlar/reinforced
	name = "reinforced kevlar vest"
	thickness = BA_THICKNESS_HIGH
	coverage = list(BA_UPPER_TORSO = 75, BA_LOWER_TORSO = 25, BA_SIDES = 25, BA_BACK_TORSO = 50)
	vital_zones = list(BA_ENTIRE_TORSO)

/datum/ballistic_armor/kevlar/military
	name = "military kevlar vest"
	thickness = BA_THICKNESS_HIGH
	coverage = list(BA_UPPER_TORSO = 90, BA_LOWER_TORSO = 50, BA_SIDES = 50, BA_BACK_TORSO = 75)
	vital_zones = list(BA_ENTIRE_TORSO)

/datum/ballistic_armor/kevlar/full_body
	name = "full-body kevlar armor"
	thickness = BA_THICKNESS_HIGH
	coverage = list(BA_ENTIRE_TORSO = 100, BA_LEGS = 75, BA_ARMS = 75)
	vital_zones = list(BA_ENTIRE_BODY)

/// Plain clothes: worse than thin leather. Only read on what the garment covers, so it covers it all.
/datum/ballistic_armor/cloth
	name = "cloth"
	material = /datum/ballistic_material/leather
	thickness = BA_THICKNESS_LOW
	quality = 2
	coverage = list(BA_ENTIRE_BODY = 100, BA_HEAD = 100)

/// Coats, jackets and heavy work clothes: about thin leather.
/datum/ballistic_armor/cloth/heavy
	name = "heavy cloth"
	quality = null

/// Riot gear: composite over the torso, with arm and leg guards.
/datum/ballistic_armor/riot
	name = "riot gear"
	material = /datum/ballistic_material/composite
	coverage = list(BA_UPPER_TORSO = 95, BA_LOWER_TORSO = 70, BA_SIDES = 40, BA_BACK_TORSO = 80, BA_ARMS = 60, BA_LEGS = 60)
	vital_zones = list(BA_ENTIRE_TORSO)
	subarmor_type = BA_SUBARMOR_BACKER
	subarmor = /datum/ballistic_armor/composite_backer

/// An open helmet: the crown, back and sides of the head, not the face.
/datum/ballistic_armor/helmet
	name = "steel helmet"
	material = /datum/ballistic_material/mild_steel
	thickness = BA_THICKNESS_LOW
	coverage = list(BA_HEAD = 60)
	vital_zones = list(BA_HEAD)

/// Closed or visored: most of the face too.
/datum/ballistic_armor/helmet/heavy
	name = "heavy steel helmet"
	thickness = BA_THICKNESS_MEDIUM
	coverage = list(BA_HEAD = 85)

/datum/ballistic_armor/helmet/heavy/plated
	name = "plated steel helmet"
	thickness = BA_THICKNESS_HIGH
	coverage = list(BA_HEAD = 90)

/datum/ballistic_armor/helmet/leather
	name = "hardened leather helmet"
	material = /datum/ballistic_material/leather
	thickness = BA_THICKNESS_MEDIUM

/datum/ballistic_armor/helmet/kevlar
	name = "kevlar helmet"
	material = /datum/ballistic_material/fiber
	thickness = BA_THICKNESS_MEDIUM
	coverage = list(BA_HEAD = 65)

/datum/ballistic_armor/helmet/kevlar/light
	name = "light kevlar helmet"
	thickness = BA_THICKNESS_LOW

/datum/ballistic_armor/helmet/combat
	name = "combat helmet"
	material = /datum/ballistic_material/composite
	thickness = BA_THICKNESS_MEDIUM
	coverage = list(BA_HEAD = 70)

/datum/ballistic_armor/helmet/riot
	name = "riot helmet"
	material = /datum/ballistic_material/composite
	thickness = BA_THICKNESS_LOW
	coverage = list(BA_HEAD = 85)

/datum/ballistic_armor/helmet/riot/heavy
	name = "heavy riot helmet"
	thickness = BA_THICKNESS_MEDIUM

/// What a power armor frame wears under its plates: a layer of its own, there whether the plates are or not.
/datum/ballistic_armor/pa_underlayer
	name = "power armor underlayer"
	material = /datum/ballistic_material/fiber
	coverage = list(BA_ENTIRE_BODY = 100, BA_HEAD = 100)
	vital_zones = list(BA_ENTIRE_BODY, BA_HEAD)
	uses_holder_integrity = FALSE

/datum/ballistic_armor/pa_underlayer/enhanced
	name = "enhanced power armor underlayer"
	thickness = BA_THICKNESS_VERY_HIGH

/// Power armor plates. Each part carries one, so coverage is only read for that part's own zones.
/datum/ballistic_armor/power_armor
	name = "power armor plating"
	grounds_blunt = TRUE
	vital_zones = list(BA_ENTIRE_BODY, BA_HEAD)

/datum/ballistic_armor/power_armor/utility
	material = /datum/ballistic_material/composite/impact
	thickness = BA_THICKNESS_VERY_HIGH
	coverage = list(BA_UPPER_TORSO = 100, BA_LOWER_TORSO = 80, BA_SIDES = 80, BA_BACK_TORSO = 90, BA_ARMS = 75, BA_LEGS = 75, BA_HEAD = 100)

/datum/ballistic_armor/power_armor/t45
	material = /datum/ballistic_material/ballistic_steel
	thickness = BA_THICKNESS_HIGH
	coverage = list(BA_UPPER_TORSO = 100, BA_LOWER_TORSO = 85, BA_SIDES = 85, BA_BACK_TORSO = 100, BA_ARMS = 80, BA_LEGS = 80, BA_HEAD = 100)

/datum/ballistic_armor/power_armor/t51
	material = /datum/ballistic_material/composite
	thickness = BA_THICKNESS_VERY_HIGH
	coverage = list(BA_UPPER_TORSO = 100, BA_LOWER_TORSO = 85, BA_SIDES = 85, BA_BACK_TORSO = 100, BA_ARMS = 80, BA_LEGS = 80, BA_HEAD = 100)

/datum/ballistic_armor/power_armor/enclave
	material = /datum/ballistic_material/composite
	thickness = BA_THICKNESS_EXTREME
	coverage = list(BA_ENTIRE_TORSO = 100, BA_ARMS = 90, BA_LEGS = 90, BA_HEAD = 100)

/obj/projectile/proc/get_kinetic_energy()
	return bullet_mass * get_velocity() ** 2

/// Takes `amount` of this round's energy. Its speed drops with it, energy going with speed squared.
/obj/projectile/proc/spend_energy(amount)
	var/before = damage
	damage = max(damage - amount, 0)
	if(before > 0)
		speed = min(speed * sqrt(before / max(damage, 0.01)), BULLET_THRESHOLD_TOOSLOW)

#ifdef UNIT_TESTS
/// The spec tracker's reference rounds (energy, velocity, mass, width, hardness), until Phase 7 makes the real ammo match.
GLOBAL_LIST_INIT(ms13_reference_rounds, list(
	".22" = list(25, 1.1, 0.25, 0.95, 0.7),
	"9mm" = list(40, 1.1, 0.85, 1.2, 0.9),
	".44" = list(60, 1.25, 1.75, 1.3, 0.9),
	"5.56" = list(50, 2, 0.8, 1, 1.1),
	".308" = list(80, 1.67, 2.3, 1.15, 1),
	".308 AP" = list(80, 1.67, 2.3, 1.15, 1.7),
	".50" = list(150, 1.67, 11.5, 1.5, 1.2),
	"autocannon" = list(240, 2.5, 25, 2, 2.5),
))

/// A reference round by name, or from its own stats list.
/datum/unit_test/proc/make_reference_round(round_name_or_stats)
	var/list/stats = islist(round_name_or_stats) ? round_name_or_stats : GLOB.ms13_reference_rounds[round_name_or_stats]
	var/obj/projectile/bullet/ms13/P = allocate(/obj/projectile/bullet/ms13)
	P.damage = stats[1]
	P.speed = BULLET_SPEED_BASELINE / stats[2]
	P.bullet_mass = stats[3]
	P.bullet_width = stats[4]
	P.bulletTipType = BULLET_SHARP
	P.armor = getArmor(puncture = MS13_BULLET_HARDNESS_BASELINE * (stats[5] / GLOB.bulletTipHardness["[BULLET_SHARP]"]) ** 2)
	return P

/// Spot checks of the spec's section 5 tables, away from the borderline cells, plus energy never growing.
/datum/unit_test/ms13_ballistic_armor
	name = "BULLETS: Ballistic Armor Materials"

/datum/unit_test/ms13_ballistic_armor/Run()
	// material, thickness, round, stopped?
	var/list/cells = list(
		list(/datum/ballistic_material/leather, BA_THICKNESS_LOW, "9mm", FALSE),
		list(/datum/ballistic_material/leather, BA_THICKNESS_EXTREME, "9mm", TRUE),
		list(/datum/ballistic_material/leather, BA_THICKNESS_EXTREME, ".308", FALSE),
		list(/datum/ballistic_material/fiber, BA_THICKNESS_LOW, "9mm", TRUE),
		list(/datum/ballistic_material/fiber, BA_THICKNESS_LOW, "5.56", FALSE),
		list(/datum/ballistic_material/mild_steel, BA_THICKNESS_MEDIUM, "9mm", TRUE),
		list(/datum/ballistic_material/mild_steel, BA_THICKNESS_MEDIUM, ".44", FALSE),
		list(/datum/ballistic_material/mild_steel, BA_THICKNESS_HIGH, "5.56", TRUE),
		list(/datum/ballistic_material/mild_steel, BA_THICKNESS_HIGH, ".50", FALSE),
		list(/datum/ballistic_material/ballistic_steel, BA_THICKNESS_LOW, "9mm", TRUE),
		list(/datum/ballistic_material/ballistic_steel, BA_THICKNESS_MEDIUM, ".308", TRUE),
		list(/datum/ballistic_material/ballistic_steel, BA_THICKNESS_VERY_HIGH, ".50", TRUE),
		list(/datum/ballistic_material/composite, BA_THICKNESS_LOW, ".308", TRUE),
		list(/datum/ballistic_material/composite, BA_THICKNESS_LOW, ".308 AP", FALSE),
		list(/datum/ballistic_material/composite, BA_THICKNESS_HIGH, ".50", TRUE),
		list(/datum/ballistic_material/composite, BA_THICKNESS_VERY_HIGH, "autocannon", FALSE),
	)
	for(var/list/cell in cells)
		var/datum/ballistic_armor/layer = new(cell[1], cell[2])
		var/obj/projectile/P = make_reference_round(cell[3])
		var/energy = P.damage
		var/blunt = layer.resolve(P, FALSE)
		var/stopped = !isnull(blunt)
		if(stopped != cell[4])
			Fail("[cell[3]] [stopped ? "was stopped by" : "got through"] [layer.material.name] at thickness [cell[2]].")
		if((stopped ? blunt : P.damage) > energy)
			Fail("[cell[3]] came out of [layer.material.name] with more energy than it went in with.")
		if(stopped && blunt > 52)
			Fail("[cell[3]] stopped by [layer.material.name] still landed a [blunt] blow.")

	// Power armor grounds a stopped rifle round's blow, but not an autocannon shell's. Top-grade plate, as Extreme
	// composite at its usual grade only barely stops a slowed shell.
	var/datum/ballistic_armor/plate = new /datum/ballistic_armor(/datum/ballistic_material/composite, BA_THICKNESS_EXTREME)
	plate.quality = 40
	plate.grounds_blunt = TRUE
	var/rifle_blow = plate.resolve(make_reference_round(".308"), FALSE)
	if(rifle_blow != 0)
		Fail("Power armor let a stopped rifle round's blow through ([rifle_blow]).")
	var/list/shell = GLOB.ms13_reference_rounds["autocannon"]
	shell = shell.Copy()
	shell[2] = 2
	var/shell_blow = plate.resolve(make_reference_round(shell), FALSE)
	if(!(shell_blow >= 72))
		Fail("A slowed autocannon shell power armor stopped landed only a [shell_blow] blow, short of Lethal.")

	// Getting through costs a round speed along with energy.
	var/datum/ballistic_armor/vest = new
	var/obj/projectile/rifle = make_reference_round(".308")
	var/speed = rifle.speed
	vest.resolve(rifle, FALSE)
	if(rifle.speed <= speed)
		Fail("A round got through leather without slowing.")

/// Hit location first, by facing and aim, then whether the armor's there.
/datum/unit_test/ms13_ballistic_zones
	name = "BULLETS: Ballistic Hit Zones & Coverage"

/datum/unit_test/ms13_ballistic_zones/Run()
	var/mob/living/carbon/human/consistent/target = allocate(/mob/living/carbon/human/consistent)
	target.setDir(NORTH)
	var/obj/projectile/bullet/ms13/P = allocate(/obj/projectile/bullet/ms13)
	// Heading, and the side of someone facing north it comes in on.
	var/list/facings = list("180" = "front", "0" = "back", "90" = "sides", "270" = "sides", "225" = "front", "45" = "back")
	for(var/heading in facings)
		P.Angle = text2num(heading)
		var/zone = target.get_ballistic_zone(BODY_ZONE_CHEST, P)
		if(!findtext(zone, facings[heading]))
			Fail("A round heading [heading] degrees at someone facing north hit their [zone], not their [facings[heading]].")
	if(target.get_ballistic_zone(BODY_ZONE_L_LEG, P) != BA_LEGS || target.get_ballistic_zone(BODY_ZONE_PRECISE_EYES, P) != BA_HEAD)
		Fail("Limb or head hits didn't map to their zones.")
	P.Angle = 180
	if(target.get_ballistic_zone(BODY_ZONE_PRECISE_GROIN, P) != BA_LOWER_TORSO_FRONT || target.get_ballistic_zone(BODY_ZONE_CHEST, P) != BA_UPPER_TORSO_FRONT)
		Fail("Groin and chest hits didn't map to lower and upper torso.")

	// A torso hit aimed low mostly lands low, one aimed high mostly doesn't.
	var/lower_aimed = 0
	var/lower_stray = 0
	for(var/i in 1 to 200)
		P.aimed_def_zone = BODY_ZONE_PRECISE_GROIN
		lower_aimed += P.settle_torso_zone(BODY_ZONE_CHEST) == BODY_ZONE_PRECISE_GROIN
		P.aimed_def_zone = BODY_ZONE_CHEST
		lower_stray += P.settle_torso_zone(BODY_ZONE_CHEST) == BODY_ZONE_PRECISE_GROIN
	if(lower_aimed < 120 || lower_aimed > 180 || lower_stray < 20 || lower_stray > 80)
		Fail("Torso hits split badly: [lower_aimed]/200 low when aimed low, [lower_stray]/200 when aimed high.")

	// A front plate: aliases expand, and only covered zones are covered.
	var/datum/ballistic_armor/vest = new
	vest.coverage = expand_ballistic_zones(list(BA_UPPER_TORSO = 100, BA_SIDES = 0, BA_BACK_TORSO = 50))
	vest.vital_zones = expand_ballistic_zones(list(BA_UPPER_TORSO))
	if(!vest.covers(BA_UPPER_TORSO_FRONT) || vest.covers(BA_LOWER_TORSO_SIDES) || vest.covers(BA_LEGS) || vest.coverage[BA_LOWER_TORSO_BACK] != 50)
		Fail("Coverage didn't expand or roll as set: [json_encode(vest.coverage)].")
	if(!vest.guards_vitals(BA_UPPER_TORSO_FRONT) || vest.guards_vitals(BA_UPPER_TORSO_BACK))
		Fail("Vital zones didn't expand as set: [json_encode(vest.vital_zones)].")

	// The lower torso has its own organs: a round there never crosses the heart or lungs.
	var/mob/living/carbon/human/consistent/gut_shot = allocate(/mob/living/carbon/human/consistent)
	for(var/obj/item/organ/O as anything in gut_shot.organs)
		O.bullet_hit_chance = (istype(O, /obj/item/organ/heart) || istype(O, /obj/item/organ/lungs) || istype(O, /obj/item/organ/liver)) ? 100 : 0
	var/obj/projectile/bullet/ms13/c9mm/round = allocate(/obj/projectile/bullet/ms13/c9mm)
	round.penetrating_hit(gut_shot, BODY_ZONE_PRECISE_GROIN)
	var/obj/item/organ/heart = gut_shot.getorganslot(ORGAN_SLOT_HEART)
	var/obj/item/organ/lungs = gut_shot.getorganslot(ORGAN_SLOT_LUNGS)
	var/obj/item/organ/liver = gut_shot.getorganslot(ORGAN_SLOT_LIVER)
	if(heart.damage || lungs.damage || !liver.damage)
		var/list/hurt = list()
		for(var/obj/item/organ/O as anything in gut_shot.organs)
			hurt += "[O.name] [O.damage]"
		Fail("A lower torso hit hurt the heart or lungs, or missed the liver: [english_list(hurt)].")

/**
 * Spec Phase 8: 50 shots of every in-game round (reference stats where the game has none) into every §5 material and
 * thickness, and into a bare chest. Fails only if energy grows; the outcomes go to data/ballistics_verify.json for
 * tools/ballistics_fit/verify.py to hold against the spec's tables.
 */
/datum/unit_test/ms13_ballistics_verify
	name = "BULLETS: 50-Shot Verification Against The Spec"
	var/static/list/rounds = list(
		"22" = /obj/projectile/bullet/ms13/c22,
		"9junk" = /obj/projectile/bullet/ms13/c9mm/junk,
		"9mm" = /obj/projectile/bullet/ms13/c9mm,
		"45junk" = /obj/projectile/bullet/ms13/c45/junk,
		"45" = /obj/projectile/bullet/ms13/c45,
		"hs" = list(35, 2, 0.3, 1, 1.1),
		"44" = /obj/projectile/bullet/ms13/m44,
		"556" = /obj/projectile/bullet/ms13/a556,
		"556ap" = /obj/projectile/bullet/ms13/a556/ap,
		"308" = /obj/projectile/bullet/ms13/a308,
		"308ap" = /obj/projectile/bullet/ms13/a308/ap,
		"4570" = /obj/projectile/bullet/ms13/c4570,
		"mag" = list(110, 1.85, 2.9, 1.15, 1.1),
		"maglow" = list(100, 1.5, 2.9, 1.15, 1.1),
		"magap" = list(110, 1.85, 2.9, 1.15, 1.7),
		"50" = /obj/projectile/bullet/ms13/a50MG,
		"50ap" = /obj/projectile/bullet/ms13/a50MG/ap,
		"ac" = /obj/projectile/bullet/ms13/vehicle_autocannon,
		"acweak" = /obj/projectile/bullet/ms13/vehicle_autocannon,
	)
	var/static/list/materials = list(
		/datum/ballistic_material/leather = "leather",
		/datum/ballistic_material/fiber = "fiber",
		/datum/ballistic_material/mild_steel = "mild",
		/datum/ballistic_material/ballistic_steel = "bsteel",
		/datum/ballistic_material/composite = "comp",
	)

/datum/unit_test/ms13_ballistics_verify/proc/make_round(key)
	var/spec = rounds[key]
	if(islist(spec))
		return make_reference_round(spec)
	var/obj/projectile/P = new spec(run_loc_floor_bottom_left)
	if(key == "acweak")
		P.speed = BULLET_SPEED_BASELINE / 2
	return P

/// list(mean, min, max), or null for no shots.
/datum/unit_test/ms13_ballistics_verify/proc/spread(list/values)
	if(!length(values))
		return null
	var/total = 0
	for(var/value in values)
		total += value
	return list(round(total / length(values), 0.01), round(min(values), 0.01), round(max(values), 0.01))

/datum/unit_test/ms13_ballistics_verify/Run()
	var/shots = 50
	var/list/armor = list()
	var/list/body = list()
	var/list/grew = list()
	var/list/tier_names = list("low", "med", "high", "vh", "ext")
	for(var/material in materials)
		for(var/tier in 1 to 5)
			var/datum/ballistic_armor/layer = new(material, tier)
			for(var/key in rounds)
				var/pens = 0
				var/list/blows = list()
				var/list/lost = list()
				for(var/i in 1 to shots)
					layer.integrity = layer.max_integrity
					var/obj/projectile/P = make_round(key)
					var/energy = P.damage
					var/blow = layer.resolve(P)
					if(isnull(blow))
						pens++
						lost += (energy - P.damage) / energy
					else
						blows += blow
					if((isnull(blow) ? P.damage : blow) > energy + 0.01)
						grew += "[key] vs [materials[material]] [tier_names[tier]]"
					qdel(P)
				armor["[materials[material]] [tier_names[tier]] [key]"] = list("pen" = pens / shots, "blow" = spread(blows), "lost" = spread(lost))
			qdel(layer)

	for(var/key in rounds)
		var/list/dealt = list()
		var/list/exits = list()
		for(var/i in 1 to shots)
			var/mob/living/carbon/human/consistent/H = new(run_loc_floor_bottom_left)
			H.setDir(NORTH)
			var/obj/projectile/P = make_round(key)
			P.Angle = 180
			var/energy = P.damage
			var/before = total_body_damage(H)
			var/left = P.penetrating_hit(H, BODY_ZONE_CHEST) == BULLET_ACT_FORCE_PIERCE ? P.damage : 0
			var/taken = total_body_damage(H) - before
			dealt += taken
			if(left > 0)
				exits += left
			// Each limb and organ rounds to 0.1 (see bullet_damage_conservation).
			if(taken + left > energy + 0.5)
				grew += "[key] into a bare chest ([taken] + [left] from [energy])"
			qdel(P)
			qdel(H)
		body[key] = list("dealt" = spread(dealt), "overpen" = length(exits) / shots, "exit" = spread(exits))

	var/out_path = "data/ballistics_verify.json"
	fdel(out_path)
	text2file(json_encode(list("shots" = shots, "armor" = armor, "body" = body)), out_path)
	if(length(grew))
		Fail("Rounds came out with more energy than they went in with: [english_list(grew)].")
#endif
