/**
 * An admin firing range for testing armor and rounds: a sealed stage built on a reserved block, away from the map, with
 * three glass-walled lanes. Each lane has a dummy in a chosen loadout and an emplacement that fires chosen rounds at it,
 * and every shot is measured: hit or miss, stopped or through, and what it did to the body, its organs and its armor.
 * Debug > Firing Range.
 */

#define RANGE_WIDTH 19
#define RANGE_HEIGHT 10
#define RANGE_LANES 3
#define RANGE_MAX_DISTANCE 15
#define RANGE_LOG_LENGTH 40

GLOBAL_DATUM(ms13_firing_range, /datum/ms13_firing_range)

/world/AVerbsDebug()
	return ..() + /client/proc/ms13_firing_range

/client/proc/ms13_firing_range()
	set category = "Debug"
	set name = "Firing Range"
	if(!check_rights(R_DEBUG))
		return
	GLOB.ms13_firing_range ||= new
	GLOB.ms13_firing_range.ui_interact(mob)

/area/ms13/firing_range
	name = "Firing Range"
	icon_state = "secret"
	outdoors = FALSE
	house_power = FALSE
	requires_power = FALSE
	base_lighting_color = COLOR_WHITE
	base_lighting_alpha = 255
	ambientsounds = null

/// The emplacement a lane fires from. Only something for the rounds to come out of, and to see where they do.
/obj/effect/ms13_range_gun
	name = "range emplacement"
	desc = "Fires whatever the range is set to load."
	icon = 'icons/obj/turrets.dmi'
	icon_state = "gun_turret"
	anchored = TRUE
	layer = ABOVE_OBJ_LAYER

GLOBAL_LIST_INIT(ms13_range_loadouts, list(
	"Unarmored" = list(/obj/item/clothing/under/ms13/wasteland),
	"Leather armor" = list(/obj/item/clothing/under/ms13/wasteland, /obj/item/clothing/suit/armor/ms13/leatherarmor),
	"Reinforced leather" = list(/obj/item/clothing/under/ms13/wasteland, /obj/item/clothing/suit/armor/ms13/leatherarmor/reinforced),
	"Metal armor" = list(/obj/item/clothing/under/ms13/wasteland, /obj/item/clothing/suit/armor/ms13/metal, /obj/item/clothing/head/helmet/ms13/army),
	"Heavy metal armor" = list(/obj/item/clothing/under/ms13/wasteland, /obj/item/clothing/suit/armor/ms13/metal/heavy, /obj/item/clothing/head/helmet/ms13/army),
	"Combat armor" = list(/obj/item/clothing/under/ms13/wasteland, /obj/item/clothing/suit/armor/ms13/combat, /obj/item/clothing/head/helmet/ms13/military),
	"Advanced combat armor" = list(/obj/item/clothing/under/ms13/wasteland, /obj/item/clothing/suit/armor/ms13/combat/advanced, /obj/item/clothing/head/helmet/ms13/military),
	"Elite riot gear" = list(/obj/item/clothing/under/ms13/ranger, /obj/item/clothing/suit/armor/ms13/eliteriot),
	"Ranger combat armor" = list(/obj/item/clothing/under/ms13/ranger, /obj/item/clothing/suit/armor/ms13/combat/ranger),
	"T-45 power armor" = list(/obj/item/clothing/under/ms13/bos, /obj/item/clothing/suit/space/hardsuit/ms13/power_armor/t45, /obj/item/clothing/head/helmet/space/hardsuit/ms13/power_armor/t45),
	"T-51 power armor" = list(/obj/item/clothing/under/ms13/bos, /obj/item/clothing/suit/space/hardsuit/ms13/power_armor/t51, /obj/item/clothing/head/helmet/space/hardsuit/ms13/power_armor/t51),
	"Advanced power armor" = list(/obj/item/clothing/under/ms13/bos, /obj/item/clothing/suit/space/hardsuit/ms13/power_armor/advanced, /obj/item/clothing/head/helmet/space/hardsuit/ms13/power_armor/advanced),
))

GLOBAL_LIST_INIT(ms13_range_zones, list(BODY_ZONE_HEAD, BODY_ZONE_CHEST, BODY_ZONE_L_ARM, BODY_ZONE_R_ARM, BODY_ZONE_L_LEG, BODY_ZONE_R_LEG, "random"))

/datum/ms13_firing_range
	var/datum/turf_reservation/reservation
	var/list/datum/ms13_range_lane/lanes = list()
	/// ckey = where they stood before stepping onto the range.
	var/list/return_turfs = list()
	/// Every round it can load: path = list(name, damage, penetration power). Built once.
	var/list/rounds
	/// Every Mojave wearable: path = name. Built once.
	var/list/wearables

/datum/ms13_firing_range/Destroy(force)
	teardown()
	if(GLOB.ms13_firing_range == src)
		GLOB.ms13_firing_range = null
	return ..()

/datum/ms13_firing_range/proc/build()
	if(reservation)
		return TRUE
	reservation = SSmapping.RequestBlockReservation(RANGE_WIDTH, RANGE_HEIGHT)
	if(!reservation)
		return FALSE
	var/x0 = reservation.bottom_left_coords[1]
	var/y0 = reservation.bottom_left_coords[2]
	var/z = reservation.bottom_left_coords[3]
	var/area/ms13/firing_range/place = GLOB.areas_by_type[/area/ms13/firing_range] || new /area/ms13/firing_range
	if(!place.area_has_base_lighting)
		place.update_base_lighting()
	// Walls round the edge, lanes on rows 2, 4 and 6 with glass between them, and a gallery on rows 8 and 9.
	for(var/turf/tile as anything in block(locate(x0, y0, z), locate(x0 + RANGE_WIDTH - 1, y0 + RANGE_HEIGHT - 1, z)))
		var/dx = tile.x - x0 + 1
		var/dy = tile.y - y0 + 1
		var/new_type = /turf/open/floor/ms13/concrete
		if(dx == 1 || dx == RANGE_WIDTH || dy == 1 || dy == RANGE_HEIGHT)
			new_type = /turf/closed/indestructible/ms13/metal
		else if(dy == 3 || dy == 5 || dy == 7)
			new_type = /turf/closed/indestructible/fakeglass
		var/area/old_place = tile.loc
		tile = tile.ChangeTurf(new_type)
		tile.change_area(old_place, place)
	for(var/i in 1 to RANGE_LANES)
		lanes += new /datum/ms13_range_lane(src, i, locate(x0 + 1, y0 + i * 2 - 1, z))
	return TRUE

/datum/ms13_firing_range/proc/teardown()
	QDEL_LIST(lanes)
	for(var/ckey in return_turfs)
		var/mob/visitor = get_mob_by_ckey(ckey)
		var/turf/back = return_turfs[ckey]
		if(visitor && back && in_range_area(visitor))
			visitor.forceMove(back)
	return_turfs.Cut()
	if(reservation)
		for(var/turf/tile as anything in range_turfs())
			for(var/atom/movable/thing as anything in tile)
				if(!ismob(thing) || !astype(thing, /mob)?.client)
					qdel(thing)
		QDEL_NULL(reservation)

/datum/ms13_firing_range/proc/range_turfs()
	if(!reservation)
		return list()
	return block(locate(reservation.bottom_left_coords[1], reservation.bottom_left_coords[2], reservation.bottom_left_coords[3]),
		locate(reservation.top_right_coords[1], reservation.top_right_coords[2], reservation.top_right_coords[3]))

/datum/ms13_firing_range/proc/in_range_area(atom/thing)
	return istype(get_area(thing), /area/ms13/firing_range)

/datum/ms13_firing_range/proc/gallery_turf()
	return locate(reservation.bottom_left_coords[1] + RANGE_WIDTH / 2, reservation.bottom_left_coords[2] + 7, reservation.bottom_left_coords[3])

/// Spent casings, blood, dropped shrapnel and loose items: everything but the dummies, the guns and anyone visiting.
/datum/ms13_firing_range/proc/sweep()
	var/list/keep = list()
	for(var/datum/ms13_range_lane/lane as anything in lanes)
		keep += lane.gun
		keep += lane.dummy
		keep += lane.dummy?.get_all_contents()
	for(var/turf/tile as anything in range_turfs())
		for(var/atom/movable/thing as anything in tile)
			if((thing in keep) || ismob(thing) || isprojectile(thing))
				continue
			qdel(thing)

/datum/ms13_firing_range/proc/build_catalogs()
	if(!rounds)
		rounds = list()
		for(var/path in typesof(/obj/projectile/bullet/ms13, /obj/projectile/beam/ms13))
			var/obj/projectile/sample = new path
			if(sample.damage > 0 && !findtext("[path]", "sentry"))
				rounds[path] = list(sample.name, sample.damage, round(sample.get_penetration_power()))
			qdel(sample)
	if(!wearables)
		wearables = list()
		for(var/obj/item/clothing/path as anything in typesof(/obj/item/clothing))
			if(findtext("[path]", "ms13") && initial(path.icon_state) && initial(path.slot_flags))
				wearables[path] = initial(path.name)

/datum/ms13_firing_range/ui_state(mob/user)
	return GLOB.admin_state

/datum/ms13_firing_range/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "MS13FiringRange", "Firing Range")
		ui.open()

/datum/ms13_firing_range/ui_static_data(mob/user)
	build_catalogs()
	var/list/round_list = list()
	for(var/path in rounds)
		var/list/info = rounds[path]
		round_list += list(list("path" = "[path]", "name" = info[1], "damage" = info[2], "power" = info[3]))
	var/list/wearable_list = list()
	for(var/path in wearables)
		wearable_list += list(list("path" = "[path]", "name" = wearables[path]))
	return list(
		"loadouts" = assoc_to_keys(GLOB.ms13_range_loadouts),
		"zones" = GLOB.ms13_range_zones,
		"rounds" = round_list,
		"wearables" = wearable_list,
		"max_distance" = RANGE_MAX_DISTANCE,
	)

/datum/ms13_firing_range/ui_data(mob/user)
	var/list/lane_data = list()
	for(var/datum/ms13_range_lane/lane as anything in lanes)
		lane_data += list(lane.lane_data())
	return list(
		"built" = !!reservation,
		"inside" = in_range_area(user),
		"lanes" = lane_data,
	)

/datum/ms13_firing_range/ui_act(action, list/params)
	. = ..()
	if(.)
		return
	var/mob/user = usr
	switch(action)
		if("build")
			if(!build())
				to_chat(user, span_warning("No room could be reserved for the range."))
			else
				log_admin("[key_name(user)] built the firing range.")
			return TRUE
		if("close")
			teardown()
			log_admin("[key_name(user)] closed the firing range.")
			return TRUE
		if("enter")
			if(!reservation || in_range_area(user))
				return
			return_turfs[user.ckey] = get_turf(user)
			user.forceMove(gallery_turf())
			return TRUE
		if("leave")
			var/turf/back = return_turfs[user.ckey]
			if(!back || !in_range_area(user))
				return
			return_turfs -= user.ckey
			user.forceMove(back)
			return TRUE
		if("sweep")
			sweep()
			return TRUE
		if("fire_all")
			for(var/datum/ms13_range_lane/lane as anything in lanes)
				lane.fire()
			return TRUE
		if("reset_all")
			for(var/datum/ms13_range_lane/lane as anything in lanes)
				lane.respawn()
			return TRUE
	var/index = text2num(params["lane"])
	if(!isnum(index) || index < 1 || index > length(lanes))
		return
	return lanes[index].act(action, params, src)

/datum/ms13_range_lane
	var/datum/ms13_firing_range/range
	var/index
	var/obj/effect/ms13_range_gun/gun
	var/mob/living/carbon/human/dummy
	var/loadout = "Unarmored"
	/// Items worn on top of the loadout, as paths.
	var/list/extra = list()
	var/distance = 6
	var/round_type = /obj/projectile/bullet/ms13/c9mm
	var/shots = 1
	var/interval = 0.5
	var/zone = BODY_ZONE_CHEST
	/// Hit the zone aimed at every time, rather than with the usual chance of hitting another.
	var/exact = TRUE
	var/shots_fired = 0
	var/list/shot_log = list()
	/// The dummy as last measured, to tell what each hit did.
	var/list/last_state
	/// Rounds in flight: projectile = list(shot number, zone aimed, hit yet).
	var/list/in_flight = list()

/datum/ms13_range_lane/New(datum/ms13_firing_range/range, index, turf/gun_turf)
	src.range = range
	src.index = index
	gun = new(gun_turf)
	respawn()

/datum/ms13_range_lane/Destroy(force)
	QDEL_NULL(dummy)
	QDEL_NULL(gun)
	for(var/obj/projectile/round as anything in in_flight)
		qdel(round)
	in_flight.Cut()
	range = null
	return ..()

/datum/ms13_range_lane/proc/target_turf()
	return locate(gun.x + distance, gun.y, gun.z)

/datum/ms13_range_lane/proc/respawn()
	QDEL_NULL(dummy)
	dummy = new(target_turf())
	dummy.real_name = "lane [index] dummy"
	dummy.name = dummy.real_name
	for(var/path in GLOB.ms13_range_loadouts[loadout] + extra)
		var/obj/item/worn = new path(dummy.loc)
		// Straight on, without the seconds power armor takes to climb into.
		for(var/slot in list(ITEM_SLOT_ICLOTHING, ITEM_SLOT_OCLOTHING, ITEM_SLOT_HEAD, ITEM_SLOT_MASK, ITEM_SLOT_NECK, ITEM_SLOT_FEET, ITEM_SLOT_GLOVES, ITEM_SLOT_EYES, ITEM_SLOT_EARS, ITEM_SLOT_BELT, ITEM_SLOT_BACK, ITEM_SLOT_ID))
			if(dummy.equip_to_slot_if_possible(worn, slot, FALSE, TRUE, FALSE, TRUE, TRUE))
				break
		if(worn.loc != dummy)
			qdel(worn)
	dummy.setDir(WEST)
	last_state = measure()

/datum/ms13_range_lane/proc/fire()
	if(!dummy)
		respawn()
	for(var/i in 1 to shots)
		addtimer(CALLBACK(src, PROC_REF(fire_one)), (i - 1) * interval SECONDS)

/datum/ms13_range_lane/proc/fire_one()
	if(QDELETED(dummy) || QDELETED(gun))
		return
	var/aim = zone == "random" ? pick(GLOB.ms13_range_zones - "random") : zone
	var/obj/projectile/round = new round_type(get_turf(gun))
	round.firer = gun
	round.fired_from = gun
	round.aimed_def_zone = aim
	round.can_miss_zone = !exact
	round.preparePixelProjectile(dummy, gun)
	in_flight[round] = list(++shots_fired, aim, FALSE)
	RegisterSignal(round, COMSIG_PROJECTILE_SELF_ON_HIT, PROC_REF(on_round_hit))
	RegisterSignal(round, COMSIG_PARENT_QDELETING, PROC_REF(on_round_gone))
	round.fire()

/datum/ms13_range_lane/proc/on_round_hit(obj/projectile/round, atom/movable/firer, atom/target, angle, hit_zone)
	SIGNAL_HANDLER
	var/list/shot = in_flight[round]
	if(!shot || target != dummy || shot[3])
		return
	shot[3] = TRUE
	// The organs are only hurt once the hit has finished resolving, so look a moment later.
	addtimer(CALLBACK(src, PROC_REF(record_hit), round, shot[1], shot[2], hit_zone || shot[2]), 1)

/datum/ms13_range_lane/proc/on_round_gone(obj/projectile/round)
	SIGNAL_HANDLER
	var/list/shot = in_flight[round]
	in_flight -= round
	if(shot && !shot[3])
		add_log(list("shot" = shot[1], "round" = round.name, "aimed" = shot[2], "hit" = "-", "result" = "miss"))

/datum/ms13_range_lane/proc/record_hit(obj/projectile/round, number, aimed, hit_zone)
	var/list/now = measure()
	var/list/before = last_state
	last_state = now
	var/brute = now["brute"] - before["brute"]
	var/burn = now["burn"] - before["burn"]
	var/list/organs = list()
	for(var/organ in now["organs"])
		var/hurt = now["organs"][organ] - (before["organs"][organ] || 0)
		if(hurt >= 0.1)
			organs += "[organ] [round(hurt, 0.1)]"
	var/list/armor = list()
	for(var/piece in now["armor"])
		var/worn = (before["armor"][piece] || now["armor"][piece]) - now["armor"][piece]
		if(worn >= 0.1)
			armor += "[piece] -[round(worn, 0.1)]"
	var/through = !QDELETED(round) && get_turf(round) != get_turf(dummy)
	var/result = through ? "through" : "stopped"
	if(!through && brute < 0.1 && burn < 0.1 && !length(organs) && length(armor))
		result = "armor took it"
	add_log(list(
		"shot" = number,
		"round" = round?.name || "round",
		"aimed" = aimed,
		"hit" = parse_zone(hit_zone),
		"result" = result,
		"brute" = round(brute, 0.1),
		"burn" = round(burn, 0.1),
		"organs" = length(organs) ? jointext(organs, ", ") : "",
		"armor" = length(armor) ? jointext(armor, ", ") : "",
		"blood" = round(now["blood"] - before["blood"], 1),
		"stat" = now["stat"],
	))

/datum/ms13_range_lane/proc/add_log(list/entry)
	shot_log.Insert(1, list(entry))
	if(length(shot_log) > RANGE_LOG_LENGTH)
		shot_log.Cut(RANGE_LOG_LENGTH + 1)

/// The dummy's damage, organs, blood and every piece of armor's integrity, as named numbers.
/datum/ms13_range_lane/proc/measure()
	. = list("brute" = 0, "burn" = 0, "blood" = 0, "organs" = list(), "armor" = list(), "stat" = "gone")
	if(QDELETED(dummy))
		return
	.["brute"] = dummy.getBruteLoss()
	.["burn"] = dummy.getFireLoss()
	.["blood"] = dummy.blood_volume
	.["stat"] = dummy.stat == DEAD ? "dead" : dummy.stat == CONSCIOUS ? (dummy.body_position == LYING_DOWN ? "down" : "standing") : "unconscious"
	for(var/obj/item/organ/organ as anything in dummy.organs)
		if(organ.damage)
			.["organs"]["[organ.name]"] = organ.damage
	for(var/obj/item/clothing/worn in dummy.get_equipped_items())
		if(worn.uses_integrity)
			.["armor"]["[worn.name]"] = worn.get_integrity()
		var/obj/item/clothing/suit/space/hardsuit/ms13/power_armor/suit = worn
		if(istype(suit))
			for(var/zone_name in suit.module_armor)
				var/obj/item/ms13/power_armor/plate = suit.module_armor[zone_name]
				if(plate)
					.["armor"]["[parse_zone(zone_name)] plate"] = plate.get_integrity()

/datum/ms13_range_lane/proc/act(action, list/params, datum/ms13_firing_range/range)
	switch(action)
		if("fire")
			fire()
		if("respawn")
			respawn()
		if("heal")
			dummy?.revive(full_heal = TRUE, admin_revive = TRUE)
			last_state = measure()
		if("clear_log")
			shot_log.Cut()
		if("loadout")
			if(!(params["value"] in GLOB.ms13_range_loadouts))
				return
			loadout = params["value"]
			respawn()
		if("add_item")
			var/path = text2path(params["path"])
			if(!(path in range.wearables))
				return
			extra += path
			respawn()
		if("remove_item")
			var/at = text2num(params["index"])
			if(!isnum(at) || at < 1 || at > length(extra))
				return
			extra.Cut(at, at + 1)
			respawn()
		if("round")
			var/path = text2path(params["path"])
			if(!(path in range.rounds))
				return
			round_type = path
		if("zone")
			if(!(params["value"] in GLOB.ms13_range_zones))
				return
			zone = params["value"]
		if("exact")
			exact = !exact
		if("shots")
			shots = clamp(round(text2num(params["value"]) || 1), 1, 30)
		if("interval")
			interval = clamp(text2num(params["value"]) || 0.5, 0.1, 5)
		if("distance")
			distance = clamp(round(text2num(params["value"]) || 6), 1, RANGE_MAX_DISTANCE)
			if(dummy)
				dummy.forceMove(target_turf())
		else
			return
	return TRUE

/datum/ms13_range_lane/proc/lane_data()
	var/list/status = list()
	if(!QDELETED(dummy))
		var/list/parts = list()
		for(var/obj/item/bodypart/part as anything in dummy.bodyparts)
			parts += list(list("name" = part.plaintext_zone, "brute" = round(part.brute_dam, 0.1), "burn" = round(part.burn_dam, 0.1)))
		var/list/state = measure()
		var/list/organs = list()
		for(var/organ in state["organs"])
			organs += list(list("name" = organ, "damage" = round(state["organs"][organ], 0.1)))
		var/list/armor = list()
		for(var/piece in state["armor"])
			armor += list(list("name" = piece, "integrity" = round(state["armor"][piece], 0.1)))
		status = list(
			"stat" = state["stat"],
			"health" = round(dummy.health, 0.1),
			"blood" = round(dummy.blood_volume),
			"pain" = round(dummy.getPain(), 0.1),
			"oxy" = round(dummy.getOxyLoss(), 0.1),
			"parts" = parts,
			"organs" = organs,
			"armor" = armor,
		)
	var/list/extra_names = list()
	for(var/path in extra)
		extra_names += range.wearables[path] || "[path]"
	return list(
		"index" = index,
		"loadout" = loadout,
		"extra" = extra_names,
		"distance" = distance,
		"round" = "[round_type]",
		"shots" = shots,
		"interval" = interval,
		"zone" = zone,
		"exact" = exact,
		"status" = status,
		"log" = shot_log,
	)

#undef RANGE_WIDTH
#undef RANGE_HEIGHT
#undef RANGE_LANES
#undef RANGE_MAX_DISTANCE
#undef RANGE_LOG_LENGTH

#ifdef UNIT_TESTS
/// Builds the range, fires a 9mm and a 30mm autocannon shell at T-51 power armor and a 9mm at a bare dummy, and checks each is logged.
/datum/unit_test/ms13_firing_range
	name = "BULLETS: Firing Range Logs Shots"

/datum/unit_test/ms13_firing_range/Run()
	var/datum/ms13_firing_range/range = new
	if(!range.build())
		return Fail("Range wasn't built")
	range.build_catalogs()
	var/list/setups = list(list("T-51 power armor", /obj/projectile/bullet/ms13/c9mm), list("T-51 power armor", /obj/projectile/bullet/ms13/vehicle_autocannon), list("Unarmored", /obj/projectile/bullet/ms13/c9mm))
	for(var/i in 1 to 3)
		var/datum/ms13_range_lane/lane = range.lanes[i]
		lane.act("loadout", list("value" = setups[i][1]), range)
		lane.act("round", list("path" = "[setups[i][2]]"), range)
		lane.fire()
	sleep(3 SECONDS)
	var/list/results = list()
	for(var/datum/ms13_range_lane/lane as anything in range.lanes)
		results += length(lane.shot_log) == 1 ? lane.shot_log[1]["result"] : "[length(lane.shot_log)] shots logged"
	var/bare_brute = length(range.lanes[3].shot_log) ? range.lanes[3].shot_log[1]["brute"] : 0
	qdel(range)
	if(results[1] != "armor took it" || results[2] == "miss" || results[2] == "armor took it" || bare_brute <= 0)
		Fail("Range results were 9mm on T-51: [results[1]], 30mm on T-51: [results[2]], 9mm bare: [bare_brute] brute.")
#endif
