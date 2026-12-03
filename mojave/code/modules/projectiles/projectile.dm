/obj/projectile
	var/subtractible_armour_penetration = 0
	var/weak_against_subtractible_armour = FALSE
	/// Chance, out of 100, of a hit on an object or wall throwing up impact smoke and debris. Lower it on guns that
	/// hose fire, whose every hit would otherwise spawn its own particles.
	var/debris_chance = 100

/atom/spawn_debris(obj/projectile/P)
	if(!prob(P.debris_chance))
		return
	return ..()

/// Where a round that missed the part it was aimed at lands instead. A player's misses go anywhere on the body;
/// an NPC's mostly land on the torso, as it aims for the middle, so it rarely gets a headshot.
/obj/projectile/proc/stray_zone(mob/living/carbon/target, zone)
	var/mob/shooter = firer
	if(deprecise_zone(zone) == deprecise_zone(aimed_def_zone) || (istype(shooter) && shooter.client))
		return zone
	return target.get_random_valid_zone(BODY_ZONE_CHEST)

#ifdef UNIT_TESTS
/datum/unit_test/ms13_npc_stray_zone
	name = "BALLISTICS: NPC Stray Rounds Rarely Hit The Head"

/datum/unit_test/ms13_npc_stray_zone/Run()
	var/mob/living/carbon/human/shooter = allocate(/mob/living/carbon/human/consistent)
	var/mob/living/carbon/human/target = allocate(/mob/living/carbon/human/consistent)
	var/obj/projectile/P = allocate(/obj/projectile)
	P.firer = shooter
	P.aimed_def_zone = BODY_ZONE_CHEST
	if(P.stray_zone(target, BODY_ZONE_CHEST) != BODY_ZONE_CHEST)
		return Fail("An NPC hit on its aim was moved.")
	var/heads = 0
	var/chests = 0
	for(var/i in 1 to 1000)
		var/zone = P.stray_zone(target, BODY_ZONE_HEAD)
		heads += zone == BODY_ZONE_HEAD
		chests += zone == BODY_ZONE_CHEST
	if(heads >= 50 || chests <= 750)
		return Fail("An NPC's stray rounds hit the head [heads] and the chest [chests] times in 1000.")
#endif
