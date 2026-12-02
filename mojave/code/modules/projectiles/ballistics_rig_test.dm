#ifdef UNIT_TESTS
/**
 * In-game Ballistics Testing Rig.
 *
 * Builds an isolated firing range sealed on all sides with /turf/closed/indestructible walls, with an adjacent
 * canary lane to verify zero damage/overpenetration/ricochet leakage. Fires real projectiles across real tiles
 * and writes the full measurement table to data/ballistics_rig_report.md.
 */
/datum/unit_test/ms13_ballistics_rig
	name = "BULLETS: In-Game Ballistics Testing Rig"

/datum/unit_test/ms13_ballistics_rig/proc/measure_human(mob/living/carbon/human/H, check_survival = FALSE)
	var/brute = H.getBruteLoss()
	var/organ_dmg = 0
	var/list/organ_details = list()
	for(var/obj/item/organ/O as anything in H.organs)
		if(O.damage > 0)
			organ_dmg += O.damage
			organ_details += "[O.name]:[round(O.damage, 0.1)]"
	var/status_str = "ALIVE"
	var/blood_after = H.blood_volume
	var/oxy_after = round(H.getOxyLoss(), 0.1)
	if(check_survival)
		// Advance 10 life ticks (~20s) to see whether bleeding, lung/heart trauma, or shock kills/incapacitates them.
		for(var/t in 1 to 10)
			if(QDELETED(H) || H.stat == DEAD)
				break
			H.Life(2)
		blood_after = round(H.blood_volume, 1)
		oxy_after = round(H.getOxyLoss(), 0.1)
		if(H.stat == DEAD)
			status_str = "DEAD"
		else if(H.stat == UNCONSCIOUS || H.health <= HEALTH_THRESHOLD_CRIT)
			status_str = "CRIT"
		else if(H.getPain() >= 60 || blood_after < BLOOD_VOLUME_SAFE)
			status_str = "WOUNDED"
	else if(H.stat == DEAD)
		status_str = "DEAD"
	return list(
		"brute" = round(brute, 0.1),
		"organ" = round(organ_dmg, 0.1),
		"total" = round(brute + organ_dmg, 0.1),
		"organs" = length(organ_details) ? jointext(organ_details, ", ") : "none",
		"status" = status_str,
		"blood" = blood_after,
		"oxy" = oxy_after,
	)

/datum/unit_test/ms13_ballistics_rig/proc/equip_armor(mob/living/carbon/human/H, armor_type)
	if(!armor_type)
		return
	var/obj/item/suit = new armor_type(get_turf(H))
	H.equip_to_slot_if_possible(suit, ITEM_SLOT_OCLOTHING, TRUE, TRUE, bypass_equip_delay_self = TRUE)

/datum/unit_test/ms13_ballistics_rig/proc/fire_and_wait(proj_type, turf/origin, turf/aim_turf, mob/living/firer, angle_override = null)
	var/obj/projectile/P = new proj_type(origin)
	P.firer = firer
	P.fired_from = firer
	P.aimed_def_zone = BODY_ZONE_CHEST
	P.can_miss_zone = FALSE
	P.range = max(P.range, 40)
	P.decayedRange = P.range
	P.preparePixelProjectile(aim_turf, origin)
	P.fire(angle_override)
	var/steps = 0
	while(!QDELETED(P) && steps < 80)
		P.pixel_move(1)
		steps++
	if(!QDELETED(P))
		qdel(P)

/datum/unit_test/ms13_ballistics_rig/proc/build_lane(start_x, lane_y, length, z)
	for(var/x in (start_x - 1) to (start_x + length + 1))
		var/turf/top = locate(x, lane_y + 1, z)
		var/turf/bot = locate(x, lane_y - 1, z)
		top?.ChangeTurf(/turf/closed/indestructible)
		bot?.ChangeTurf(/turf/closed/indestructible)
	var/turf/left = locate(start_x - 1, lane_y, z)
	var/turf/right = locate(start_x + length + 1, lane_y, z)
	left?.ChangeTurf(/turf/closed/indestructible)
	right?.ChangeTurf(/turf/closed/indestructible)
	for(var/x in start_x to (start_x + length))
		var/turf/T = locate(x, lane_y, z)
		if(T)
			T.ChangeTurf(/turf/open/floor/iron)
			for(var/atom/movable/AM in T)
				if(!ismob(AM))
					qdel(AM)

/datum/unit_test/ms13_ballistics_rig/Run()
	var/z = run_loc_floor_bottom_left.z
	var/base_x = 15
	var/lane_y = 20
	var/canary_y = 22
	var/ric_y = 26

	// Sealed 34-tile active firing lane + sealed adjacent canary lane + sealed ricochet chamber.
	build_lane(base_x, lane_y, 34, z)
	build_lane(base_x, canary_y, 34, z)

	// Ricochet chamber: 3 tiles tall (ric_y..ric_y+2) bounded by indestructible walls; top wall is the bounce surface.
	for(var/x in (base_x - 1) to (base_x + 12))
		locate(x, ric_y - 1, z)?.ChangeTurf(/turf/closed/indestructible)
		locate(x, ric_y + 3, z)?.ChangeTurf(/turf/closed/indestructible)
	for(var/y in ric_y to (ric_y + 2))
		locate(base_x - 1, y, z)?.ChangeTurf(/turf/closed/indestructible)
		locate(base_x + 12, y, z)?.ChangeTurf(/turf/closed/indestructible)
		for(var/x in base_x to (base_x + 11))
			locate(x, y, z)?.ChangeTurf(/turf/open/floor/iron)
	// Hard metal bounce wall along the north edge of the ricochet chamber so bullets can ricochet off it.
	for(var/x in (base_x + 2) to (base_x + 6))
		locate(x, ric_y + 2, z)?.ChangeTurf(/turf/closed/wall/ms13/metal/reinforced)

	// Canary mob in the adjacent sealed lane — must take 0 damage across the entire run.
	var/mob/living/carbon/human/consistent/canary = allocate(/mob/living/carbon/human/consistent, locate(base_x + 8, canary_y, z))
	var/mob/living/carbon/human/consistent/shooter = allocate(/mob/living/carbon/human/consistent, locate(base_x, lane_y, z))

	var/list/calibers = list(
		".22 LR"   = /obj/projectile/bullet/ms13/c22,
		"9mm"      = /obj/projectile/bullet/ms13/c9mm,
		".45 ACP"  = /obj/projectile/bullet/ms13/c45,
		".44 Mag"  = /obj/projectile/bullet/ms13/m44,
		"5.56"     = /obj/projectile/bullet/ms13/a556,
		"Slug"     = /obj/projectile/bullet/ms13/slug,
		".308"     = /obj/projectile/bullet/ms13/a308,
		".45-70"   = /obj/projectile/bullet/ms13/c4570,
		".50 BMG"  = /obj/projectile/bullet/ms13/a50MG,
	)

	var/list/armors = list(
		"Unarmored"   = null,
		"Light"       = /obj/item/clothing/suit/armor/ms13/kit,
		"Leather"     = /obj/item/clothing/suit/armor/ms13/leatherarmor,
		"Metal"       = /obj/item/clothing/suit/armor/ms13/metal,
		"Combat"      = /obj/item/clothing/suit/armor/ms13/combat,
		"Adv Combat"  = /obj/item/clothing/suit/armor/ms13/combat/advanced,
		"Utility PA"  = /obj/item/clothing/suit/space/hardsuit/ms13/power_armor/utility,
		"T-45 PA"     = /obj/item/clothing/suit/space/hardsuit/ms13/power_armor/t45,
		"Enclave PA"  = /obj/item/clothing/suit/space/hardsuit/ms13/power_armor/advanced,
	)

	var/list/report = list("# In-Game Ballistics Rig Report", "")
	var/mobs_tested = 0
	var/turf/fire_origin = locate(base_x, lane_y, z)
	var/turf/target_8 = locate(base_x + 8, lane_y, z)
	var/turf/cover_pos = locate(base_x + 6, lane_y, z)
	var/turf/target_30 = locate(base_x + 30, lane_y, z)
	var/turf/cover_30 = locate(base_x + 28, lane_y, z)

	// ------------------------------------------------------------------
	// 1. Direct 8-tile shots vs all 9 armor tiers (3-shot average per cell)
	// ------------------------------------------------------------------
	report += "## 1. Direct Shots (8 tiles) — All Armor Tiers (3-shot average)"
	report += "Format: `avg_total (avg_limb+avg_organ) worst_status`"
	report += ""
	var/header = "| Armor |"
	var/sep = "| :--- |"
	for(var/cal in calibers)
		header += " [cal] |"
		sep += " :---: |"
	report += header
	report += sep

	var/list/organ_log = list()
	for(var/aname in armors)
		var/row = "| **[aname]** |"
		for(var/cal in calibers)
			var/sum_total = 0
			var/sum_brute = 0
			var/sum_organ = 0
			var/worst_status = "ALIVE"
			var/list/sample_m
			for(var/trial in 1 to 3)
				var/mob/living/carbon/human/consistent/victim = new(target_8)
				equip_armor(victim, armors[aname])
				mobs_tested++
				fire_and_wait(calibers[cal], fire_origin, target_8, shooter)
				var/list/m = measure_human(victim, check_survival = TRUE)
				sum_total += m["total"]
				sum_brute += m["brute"]
				sum_organ += m["organ"]
				if(m["status"] == "DEAD" || (m["status"] == "CRIT" && worst_status != "DEAD") || (m["status"] == "WOUNDED" && worst_status == "ALIVE"))
					worst_status = m["status"]
				if(!sample_m || m["organ"] > sample_m["organ"])
					sample_m = m
				qdel(victim)
			var/avg_t = round(sum_total / 3, 0.1)
			var/avg_b = round(sum_brute / 3, 0.1)
			var/avg_o = round(sum_organ / 3, 0.1)
			row += " [avg_t] ([avg_b]+[avg_o]) [worst_status] |"
			if(sample_m && (sample_m["organ"] > 0 || worst_status != "ALIVE"))
				organ_log += "| [aname] | [cal] | [avg_t] | [worst_status] | [sample_m["blood"]] | [sample_m["oxy"]] | [sample_m["organs"]] |"
		report += row
	report += ""

	report += "## 1b. Internal Organ Damage & 20s Post-Shot Survivability (Direct 8-tile Shots)"
	report += "| Armor | Caliber | Total Dmg | 20s Status | Blood | Oxy | Damaged Organs |"
	report += "| :--- | :---: | :---: | :---: | :---: | :---: | :--- |"
	for(var/line in organ_log)
		report += line
	report += ""

	// ------------------------------------------------------------------
	// 2. Behind Cover / Barriers (8 tiles, unarmored target)
	// ------------------------------------------------------------------
	var/list/barriers = list(
		"Light (Pallet)"       = /obj/structure/ms13/pallet/stack,
		"Medium (Sandbag)"     = /obj/structure/ms13/sandbag,
		"Heavy (Brickstack)"   = /obj/structure/ms13/brickstack,
		"Reinforced (Concrete)" = /obj/structure/ms13/road_barrier/concrete,
	)
	report += "## 2. Behind Cover / Barriers (8 tiles, Unarmored Target)"
	report += header
	report += sep
	for(var/bname in barriers)
		var/row = "| **[bname]** |"
		for(var/cal in calibers)
			var/btype = barriers[bname]
			var/obj/structure/B = new btype(cover_pos)
			B.projectile_passchance = 0 // Guarantee barrier intercept rather than random bypass
			var/mob/living/carbon/human/consistent/victim = new(target_8)
			mobs_tested++
			fire_and_wait(calibers[cal], fire_origin, target_8, shooter)
			var/list/m = measure_human(victim)
			row += " [m["total"]] |"
			qdel(victim)
			if(!QDELETED(B))
				qdel(B)
		report += row
	report += ""

	// ------------------------------------------------------------------
	// 3. Behind Walls (8 tiles, unarmored target)
	// ------------------------------------------------------------------
	var/list/walls = list(
		"Weak (Wood)"          = /turf/closed/wall/ms13/wood,
		"Medium (Brick)"       = /turf/closed/wall/ms13/brick,
		"Strong (Reinf Metal)" = /turf/closed/wall/ms13/metal/reinforced,
	)
	report += "## 3. Behind Walls (8 tiles, Unarmored Target)"
	report += header
	report += sep
	for(var/wname in walls)
		var/row = "| **[wname]** |"
		for(var/cal in calibers)
			cover_pos.ChangeTurf(walls[wname])
			var/mob/living/carbon/human/consistent/victim = new(target_8)
			mobs_tested++
			fire_and_wait(calibers[cal], fire_origin, target_8, shooter)
			var/list/m = measure_human(victim)
			row += " [m["total"]] |"
			qdel(victim)
			cover_pos.ChangeTurf(/turf/open/floor/iron)
		report += row
	report += ""

	// ------------------------------------------------------------------
	// 4. Behind Human Shield (Unarmored & Armored, 8 tiles)
	// ------------------------------------------------------------------
	var/list/shield_armors = list(
		"Unarmored Human"   = null,
		"Leather Human"     = /obj/item/clothing/suit/armor/ms13/leatherarmor,
		"Metal Human"       = /obj/item/clothing/suit/armor/ms13/metal,
		"Combat Human"      = /obj/item/clothing/suit/armor/ms13/combat,
		"Adv Combat Human"  = /obj/item/clothing/suit/armor/ms13/combat/advanced,
	)
	report += "## 4. Behind Another Human (8 tiles, Rear Target Unarmored)"
	report += "Format: `rear_dmg (front_dmg)`"
	report += ""
	report += header
	report += sep
	for(var/sname in shield_armors)
		var/row = "| **[sname]** |"
		for(var/cal in calibers)
			var/mob/living/carbon/human/consistent/front = new(cover_pos)
			equip_armor(front, shield_armors[sname])
			var/mob/living/carbon/human/consistent/rear = new(target_8)
			mobs_tested += 2
			fire_and_wait(calibers[cal], fire_origin, target_8, shooter)
			var/list/mf = measure_human(front)
			var/list/mr = measure_human(rear)
			row += " [mr["total"]] ([mf["total"]]) |"
			qdel(front)
			qdel(rear)
		report += row
	report += ""

	// ------------------------------------------------------------------
	// 5. Behind Animal / Robot Mob (8 tiles, Rear Human Unarmored)
	// ------------------------------------------------------------------
	var/list/creatures = list(
		"Gecko"       = /mob/living/basic/ms13/hostile_animal/gecko,
		"Molerat"     = /mob/living/basic/ms13/hostile_animal/molerat,
		"Brahmin"     = /mob/living/simple_animal/hostile/retaliate/ms13/brahmin,
		"Big Boar"    = /mob/living/basic/ms13/hostile_animal/boar,
		"Protectron"  = /mob/living/simple_animal/hostile/ms13/robot/protectron,
		"Assaultron"  = /mob/living/simple_animal/hostile/ms13/robot/assaultron,
		"Sentry Bot"  = /mob/living/simple_animal/hostile/ms13/robot/sentrybot,
	)
	report += "## 5. Behind Animal / Robot Mob (8 tiles, Rear Human Unarmored)"
	report += "Format: `rear_human_dmg (mob_dmg_taken)`"
	report += ""
	report += header
	report += sep
	for(var/cname in creatures)
		var/row = "| **[cname]** |"
		for(var/cal in calibers)
			var/ctype = creatures[cname]
			var/mob/living/shield = new ctype(cover_pos)
			var/start_hp = shield.health
			var/mob/living/carbon/human/consistent/rear = new(target_8)
			mobs_tested += 2
			fire_and_wait(calibers[cal], fire_origin, target_8, shooter)
			var/mob_dmg = QDELETED(shield) ? start_hp : round(start_hp - shield.health, 0.1)
			var/list/mr = measure_human(rear)
			row += " [mr["total"]] ([mob_dmg]) |"
			qdel(rear)
			if(!QDELETED(shield))
				qdel(shield)
		report += row
	report += ""

	// ------------------------------------------------------------------
	// 6. Ricochet Damage (shallow ~10 deg bounce off north wall into target)
	// ------------------------------------------------------------------
	var/turf/ric_origin = locate(base_x, ric_y, z)
	var/turf/ric_target = locate(base_x + 9, ric_y, z)
	var/turf/ric_cover = locate(base_x + 7, ric_y, z)
	var/list/ric_cases = list(
		"No Armor / No Cover"      = list(null, null),
		"Light Armor / No Cover"   = list(/obj/item/clothing/suit/armor/ms13/kit, null),
		"Metal Armor / No Cover"   = list(/obj/item/clothing/suit/armor/ms13/metal, null),
		"No Armor / Light Cover"   = list(null, /obj/structure/ms13/pallet/stack),
		"No Armor / Medium Cover"  = list(null, /obj/structure/ms13/sandbag),
	)
	report += "## 6. Ricochet Damage (Shallow ~12 deg Bounce Off Reinforced Wall)"
	report += header
	report += sep
	for(var/rcase in ric_cases)
		var/row = "| **[rcase]** |"
		var/list/cfg = ric_cases[rcase]
		for(var/cal in calibers)
			var/obj/structure/B
			var/btype = cfg[2]
			if(btype)
				B = new btype(ric_cover)
				B.projectile_passchance = 0
			var/mob/living/carbon/human/consistent/victim = new(ric_target)
			equip_armor(victim, cfg[1])
			mobs_tested++
			// 78 deg = 12 deg north of east -> grazes north wall at ~12 deg and reflects toward ric_target (102 deg).
			fire_and_wait(calibers[cal], ric_origin, locate(base_x + 5, ric_y + 2, z), shooter, angle_override = 78)
			var/list/m = measure_human(victim)
			row += " [m["total"]] |"
			qdel(victim)
			if(B && !QDELETED(B))
				qdel(B)
		report += row
	report += ""

	// ------------------------------------------------------------------
	// 7. Long Range (30 tiles) — Reduced Setup
	// ------------------------------------------------------------------
	var/list/range_cases = list(
		"Leather / No Cover"       = list(/obj/item/clothing/suit/armor/ms13/leatherarmor, null),
		"Metal / No Cover"         = list(/obj/item/clothing/suit/armor/ms13/metal, null),
		"Combat / No Cover"        = list(/obj/item/clothing/suit/armor/ms13/combat, null),
		"Leather / Light Cover"    = list(/obj/item/clothing/suit/armor/ms13/leatherarmor, /obj/structure/ms13/pallet/stack),
		"Metal / Medium Cover"     = list(/obj/item/clothing/suit/armor/ms13/metal, /obj/structure/ms13/sandbag),
		"Combat / Medium Cover"    = list(/obj/item/clothing/suit/armor/ms13/combat, /obj/structure/ms13/sandbag),
	)
	report += "## 7. Long Range (30 tiles) — Reduced Setup"
	report += header
	report += sep
	for(var/lcase in range_cases)
		var/row = "| **[lcase]** |"
		var/list/cfg = range_cases[lcase]
		for(var/cal in calibers)
			var/obj/structure/B
			var/btype = cfg[2]
			if(btype)
				B = new btype(cover_30)
				B.projectile_passchance = 0
			var/mob/living/carbon/human/consistent/victim = new(target_30)
			equip_armor(victim, cfg[1])
			mobs_tested++
			fire_and_wait(calibers[cal], fire_origin, target_30, shooter)
			var/list/m = measure_human(victim)
			row += " [m["total"]] |"
			qdel(victim)
			if(B && !QDELETED(B))
				qdel(B)
		report += row
	report += ""

	// Verify canary in adjacent indestructible-walled lane took ZERO damage.
	var/list/cm = measure_human(canary)
	report += "## Leakage Check & Summary"
	report += "- **Total mobs tested**: [mobs_tested]"
	report += "- **Canary mob in adjacent indestructible-walled lane**: [cm["total"]] damage (brute=[cm["brute"]], organ=[cm["organ"]])"

	var/out_path = "data/ballistics_rig_report.md"
	fdel(out_path)
	text2file(jointext(report, "\n"), out_path)

	if(cm["total"] > 0)
		Fail("Damage leaked across indestructible wall into canary lane: [cm["total"]] damage!")
	if(mobs_tested < 30)
		Fail("Expected at least 30 mobs tested, got [mobs_tested].")
#endif
