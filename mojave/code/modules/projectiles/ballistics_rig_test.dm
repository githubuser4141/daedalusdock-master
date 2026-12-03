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

/// A person that notes what each round did to it: hits, rounds its armor stopped, and energy carried on out.
/mob/living/carbon/human/consistent/ballistics_dummy
	var/tmp/rig_hits = 0
	var/tmp/rig_stops = 0
	var/tmp/rig_carried = 0
	var/tmp/rig_head_hits = 0

/mob/living/carbon/human/consistent/ballistics_dummy/get_bullet_transfer_fraction(obj/projectile/P, def_zone)
	var/energy = P.damage
	. = ..()
	rig_hits++
	rig_head_hits += deprecise_zone(def_zone) == BODY_ZONE_HEAD
	rig_carried += energy * (1 - .)

/mob/living/carbon/human/consistent/ballistics_dummy/stop_bullet_with_armor(obj/projectile/P, obj/item/bodypart/part, zone)
	. = ..()
	if(.)
		rig_stops++

/**
 * Real guns, picked up, wielded and fired by a person at people dressed in real outfits, facing the shooter, 7 tiles
 * off, 10 shots a cell, chest and head. Writes data/ballistics_live_report.md.
 */
/datum/unit_test/ms13_ballistics_rig/live
	name = "BULLETS: Live Fire From Real Guns At Dressed People"

/datum/unit_test/ms13_ballistics_rig/live/proc/dress(mob/living/carbon/human/H, list/outfit)
	for(var/path in outfit)
		var/obj/item/clothing/C = new path(get_turf(H))
		var/slot = ispath(path, /obj/item/clothing/under) ? ITEM_SLOT_ICLOTHING : ispath(path, /obj/item/clothing/head) ? ITEM_SLOT_HEAD : ITEM_SLOT_OCLOTHING
		H.equip_to_slot_if_possible(C, slot, TRUE, TRUE, bypass_equip_delay_self = TRUE)

/// Fires one shot from a fresh `gun_type` and flies everything it put out. Returns how many projectiles left the gun.
/datum/unit_test/ms13_ballistics_rig/live/proc/shoot(gun_type, mob/living/carbon/human/shooter, atom/target)
	var/obj/item/gun/ballistic/gun = new gun_type(get_turf(shooter))
	if(!gun.chambered)
		gun.chamber_round()
	shooter.put_in_hands(gun, forced = TRUE)
	gun.wield(shooter)
	shooter.gun_recoil = 0
	gun.try_fire_gun(target, shooter, FALSE, null)
	var/list/flying = list()
	for(var/obj/projectile/P in range(1, shooter))
		flying += P
	for(var/obj/projectile/P as anything in flying)
		var/steps = 0
		while(!QDELETED(P) && steps++ < 80)
			P.pixel_move(1)
		if(!QDELETED(P))
			qdel(P)
	qdel(gun)
	return length(flying)

/datum/unit_test/ms13_ballistics_rig/live/Run()
	var/z = run_loc_floor_bottom_left.z
	var/base_x = 15
	var/lane_y = 30
	build_lane(base_x, lane_y, 12, z)
	var/turf/origin = locate(base_x, lane_y, z)
	var/turf/spot = locate(base_x + 7, lane_y, z)
	var/mob/living/carbon/human/consistent/shooter = allocate(/mob/living/carbon/human/consistent, origin)
	shooter.setDir(EAST)
	shooter.set_combat_mode(TRUE)

	var/list/guns = list(
		".22 pistol" = /obj/item/gun/ballistic/automatic/pistol/ms13/pistol22,
		"9mm pistol" = /obj/item/gun/ballistic/automatic/pistol/ms13/m9mm,
		".45 pistol" = /obj/item/gun/ballistic/automatic/pistol/ms13/pistol45,
		".44 revolver" = /obj/item/gun/ballistic/revolver/ms13/rev44,
		"12g buckshot" = /obj/item/gun/ballistic/shotgun/ms13/huntingshot,
		"5.56 service" = /obj/item/gun/ballistic/automatic/ms13/semi/service,
		".308 hunting" = /obj/item/gun/ballistic/rifle/ms13/hunting,
		".45-70 revolver" = /obj/item/gun/ballistic/revolver/ms13/huntingrev,
		".50 AMR" = /obj/item/gun/ballistic/rifle/ms13/hunting/scoped/amr,
	)
	var/clothes = list(/obj/item/clothing/under/ms13/wasteland/pants, /obj/item/clothing/suit/toggle/ms13/wjacket)
	var/list/outfits = list(
		"Naked" = list(),
		"Clothes" = clothes,
		"Raider kevlar" = list(/obj/item/clothing/suit/ms13/raider/kevlar),
		"Leather" = list(/obj/item/clothing/suit/armor/ms13/leatherarmor),
		"Leather mk2" = list(/obj/item/clothing/suit/armor/ms13/leatherarmor/reinforced),
		"NCR vest" = list(/obj/item/clothing/suit/armor/ms13/ncr),
		"NCR mantle" = list(/obj/item/clothing/suit/armor/ms13/ncr/mantle),
		"Military kevlar" = list(/obj/item/clothing/suit/armor/ms13/vest/military),
		"Metal" = list(/obj/item/clothing/suit/armor/ms13/metal),
		"Heavy metal" = list(/obj/item/clothing/suit/armor/ms13/metal/heavy),
		"Combat" = list(/obj/item/clothing/suit/armor/ms13/combat),
		"Adv combat" = list(/obj/item/clothing/suit/armor/ms13/combat/advanced),
		"Riot" = list(/obj/item/clothing/suit/armor/ms13/eliteriot),
		"PA Utility" = list(/obj/item/clothing/suit/space/hardsuit/ms13/power_armor/utility),
		"PA T-45" = list(/obj/item/clothing/suit/space/hardsuit/ms13/power_armor/t45),
		"PA T-51" = list(/obj/item/clothing/suit/space/hardsuit/ms13/power_armor/t51),
		"PA Enclave" = list(/obj/item/clothing/suit/space/hardsuit/ms13/power_armor/advanced),
	)
	var/list/headgear = list(
		"Bare head" = list(),
		"Army helmet" = list(/obj/item/clothing/head/helmet/ms13/army),
		"Metal helmet" = list(/obj/item/clothing/head/helmet/ms13/metal),
		"Combat helmet" = list(/obj/item/clothing/head/helmet/ms13/combat),
		"Riot helmet" = list(/obj/item/clothing/head/helmet/ms13/eliteriot),
		"PA T-51" = list(/obj/item/clothing/suit/space/hardsuit/ms13/power_armor/t51),
	)

	var/shots = 10
	var/list/report = list(
		"# Live Fire Report",
		"",
		"Real guns, fresh and loaded, wielded by a person (all SPECIAL 5) and fired at a person 7 tiles off facing them.",
		"[shots] shots a cell, each into a fresh person. Cell: `wound score (its biggest parts), damage, stopped by armor/got out the back/hits`.",
		"Wound score is get_wound_score() 20s after the hit, averaged over hits: 0 unhurt, 100 dead (wound_score.dm).",
		"Damage is limb brute plus organ damage; stopped = the armor held; got out = carried energy on past them.",
		"",
	)
	var/list/never_fired = list()
	for(var/aim in list(BODY_ZONE_CHEST, BODY_ZONE_HEAD))
		var/list/rows = aim == BODY_ZONE_CHEST ? outfits : headgear
		report += "## Aimed at the [aim]"
		var/header = "| Wearing |"
		var/sep = "| :--- |"
		for(var/gun_name in guns)
			header += " [gun_name] |"
			sep += " :---: |"
		report += header
		report += sep
		shooter.zone_selected = aim
		for(var/row_name in rows)
			var/row = "| **[row_name]** |"
			for(var/gun_name in guns)
				var/damage = 0
				var/hit_shots = 0
				var/stops = 0
				var/exits = 0
				var/list/score_sums = list()
				var/fired = 0
				var/head_hits = 0
				var/brain = 0
				for(var/i in 1 to shots)
					// The lane never zones, so its air never mixes: give each victim fresh air, not the last one's breath.
					spot.make_air()
					var/mob/living/carbon/human/consistent/ballistics_dummy/victim = new(spot)
					victim.setDir(WEST)
					dress(victim, rows[row_name])
					fired += shoot(guns[gun_name], shooter, victim)
					var/list/m = measure_human(victim, check_survival = TRUE)
					if(victim.rig_hits)
						hit_shots++
						damage += m["total"]
						var/list/score = victim.get_wound_score()
						for(var/part in score)
							score_sums[part] += score[part]
						stops += victim.rig_stops ? 1 : 0
						exits += victim.rig_carried > 0 ? 1 : 0
					head_hits += victim.rig_head_hits ? 1 : 0
					var/obj/item/organ/brain/B = victim.getorganslot(ORGAN_SLOT_BRAIN)
					brain += B?.damage
					qdel(victim)
				if(!fired)
					never_fired |= gun_name
				for(var/part in score_sums)
					score_sums[part] = round(score_sums[part] / max(hit_shots, 1))
				row += " [hit_shots ? "[shooter.wound_score_text(score_sums, 2)], [round(damage / hit_shots, 1)]" : "-"], [stops]/[exits]/[hit_shots][aim == BODY_ZONE_HEAD ? ", [head_hits] on head, brain [round(brain / max(head_hits, 1), 1)]" : ""] |"
			report += row
		report += ""

	var/out_path = "data/ballistics_live_report.md"
	fdel(out_path)
	text2file(jointext(report, "\n"), out_path)
	if(length(never_fired))
		Fail("Never got a shot off with: [english_list(never_fired)].")
#endif
