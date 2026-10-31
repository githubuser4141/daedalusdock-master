// Focused extensions kept separate from the framework so variant balance can be tuned independently.

/mob/living
	var/ms13_hive_consumed = FALSE
	var/ms13_hive_implanted = FALSE

// A facehugger starts a real, bounded incubation even when no carrier reaches its victim.
/datum/ms13_hive_incubation
	var/datum/weakref/host_ref
	var/datum/ms13_terrain_hivemind/network

/datum/ms13_hive_incubation/New(mob/living/host, datum/ms13_terrain_hivemind/hive)
	. = ..()
	host_ref = WEAKREF(host)
	network = hive
	START_PROCESSING(SSobj, src)

/datum/ms13_hive_incubation/Destroy()
	STOP_PROCESSING(SSobj, src)
	host_ref = null
	network = null
	return ..()

/datum/ms13_hive_incubation/process(delta_time)
	var/mob/living/host = host_ref?.resolve()
	if(!network?.active || !host || host.stat == DEAD || host.ms13_hive_consumed)
		qdel(src)
		return PROCESS_KILL
	if(istype(network.get_corpse_claim(host), /obj/structure/ms13_hivemind/xenomorph_nest))
		return
	if(network.advance_corpse_conversion(host, src, delta_time, 90, FALSE))
		qdel(src)
		return PROCESS_KILL

/datum/ms13_terrain_hivemind/xenomorph/is_convertible_corpse(mob/living/host)
	if(isliving(host) && !QDELETED(host) && !host.ms13_hive_consumed && host.stat != DEAD && isturf(host.loc) && !is_allied(host) && host.ms13_hive_implanted)
		return TRUE
	return ..()

/// Prefer capturing wounded NPCs before the next melee strike would kill them.
/mob/living/simple_animal/hostile/ms13/terrain_hivemind/proc/try_capture_npc(mob/living/victim)
	if(!can_capture_npc(victim))
		return FALSE
	victim.Paralyze(2 MINUTES, TRUE)
	if(!network.is_convertible_corpse(victim))
		return FALSE
	network.report_corpse(victim)
	LoseTarget()
	if(!corpse_target_ref && network.claim_corpse(victim, src))
		corpse_target_ref = WEAKREF(victim)
	return TRUE

/mob/living/simple_animal/hostile/ms13/terrain_hivemind/proc/can_capture_npc(mob/living/victim)
	if(!istype(network, /datum/ms13_terrain_hivemind/xenomorph) || !istype(victim) || victim.stat == DEAD || victim.ckey || network.is_allied(victim))
		return FALSE
	if(!istype(victim, /mob/living/simple_animal) && !istype(victim, /mob/living/basic))
		return FALSE
	if(victim.health > max(victim.maxHealth * 0.35, melee_damage_upper))
		return FALSE
	return TRUE

/mob/living/simple_animal/hostile/ms13/terrain_hivemind/AttackingTarget(atom/attacked_target)
	var/atom/victim = attacked_target ? attacked_target : target
	if(!victim || !CanAttack(victim))
		return FALSE
	if(try_capture_npc(victim))
		return TRUE
	if(!isliving(victim))
		return hive_breach_obstacle(victim)
	var/mob/living/living_victim = victim
	var/health_before = living_victim.health
	. = ..()
	if(. || QDELETED(living_victim) || living_victim.health < health_before)
		// Human health tracks brain function, so a damaging limb hit need not reduce it.
		hive_route_progress_at = world.time

/mob/living/simple_animal/hostile/ms13/terrain_hivemind/MoveToTarget(list/possible_targets)
	if(length(hive_charge?.charging))
		return TRUE
	if(target && CanAttack(target))
		if(target in possible_targets || Adjacent(target))
			hive_last_seen_turf = get_turf(target)
			hive_last_seen_at = world.time
		else if(hive_last_seen_turf?.z == z && world.time - hive_last_seen_at < 20 SECONDS)
			// Search the last observed position instead of forgetting prey at a corner or tracking it through walls.
			stop_automated_movement = TRUE
			in_melee = FALSE
			if(get_turf(src) == hive_last_seen_turf)
				LoseTarget()
				return FALSE
			if(!Goto(hive_last_seen_turf, move_to_delay, 0))
				hive_abandon_route(target)
				return FALSE
			return TRUE
	if(can_capture_npc(target))
		if(Adjacent(target))
			return try_capture_npc(target)
		Goto(target, move_to_delay, 1)
		return TRUE
	return ..()

/mob/living/simple_animal/hostile/ms13/terrain_hivemind/OpenFire(atom/victim)
	if(can_capture_npc(victim) || !CanAttack(victim))
		return
	return ..()

/mob/living/simple_animal/hostile/ms13/terrain_hivemind/Shoot(atom/victim)
	// Recheck queued burst shots after an earlier projectile disables the target.
	if(can_capture_npc(victim) || !CanAttack(victim))
		return
	return ..()

/// Use existing pathfinding, including its repath throttle, for combat, roaming and hauling.
/mob/living/simple_animal/hostile/ms13/terrain_hivemind/Goto(atom/destination, delay, minimum_distance, track_goal = TRUE)
	if(prying_door_ref || length(hive_charge?.charging) || prevent_goto_movement || !destination || incapacitated() || !isturf(loc))
		return FALSE
	var/turf/destination_turf = get_turf(destination)
	if(!destination_turf)
		return FALSE
	if(destination_turf.z != z)
		return hive_navigate_vertical(destination)
	if(get_dist(src, destination) <= minimum_distance)
		SSmove_manager.stop_looping(src)
		return TRUE
	if(track_goal && !hive_route_ready(destination))
		return FALSE
	approaching_target = FALSE // Random combat dodges would step off the calculated route.
	// ponytail: a route longer than this reads as no route at all, and the unit stands still or bashes the nearest wall.
	// Raising it costs search time on every route that fails. A real fix keeps failed searches from costing the full budget.
	var/datum/move_loop/loop = SSmove_manager.jps_move(src, destination, delay = delay, repath_delay = 3 SECONDS, max_path_length = 120, minimum_distance = minimum_distance, simulated_only = FALSE, skip_first = TRUE, flags = MOVEMENT_LOOP_IGNORE_GLIDE)
	if(loop)
		RegisterSignal(loop, COMSIG_MOVELOOP_POSTPROCESS, PROC_REF(hive_path_step))
	// add_to_loop returns null when this exact route is already running.
	var/datum/move_loop/has_target/jps/current = SSmove_manager.processing_on(src, SSmovement)
	return loop || (istype(current) && current.target == destination)

/mob/living/simple_animal/hostile/ms13/terrain_hivemind
	COOLDOWN_DECLARE(hive_breach_cooldown)
	var/datum/weakref/prying_door_ref
	var/door_pry_started = 0
	var/datum/weakref/failed_door_ref
	COOLDOWN_DECLARE(door_retry_cooldown)

/datum/ms13_terrain_hivemind
	/// Door weakref -> direction of the adjacent wall requested as a bypass.
	var/list/door_breach_requests = list()

/mob/living/simple_animal/hostile/ms13/terrain_hivemind/proc/hive_path_step(datum/move_loop/has_target/jps/loop, result)
	SIGNAL_HANDLER
	if(result != MOVELOOP_FAILURE || incapacitated() || prying_door_ref)
		return
	if(ms13_hive_distance(src, loop.target) <= loop.minimum_distance)
		return
	// A door on a valid route is not a crowd: stop and pry before yielding/repathing.
	var/turf/blocked_step = length(loop.movement_path) ? loop.movement_path[1] : get_step_towards(src, loop.target)
	for(var/obj/machinery/door/door in blocked_step)
		if(begin_door_pry(door))
			return
	if(loop.is_pathing || !COOLDOWN_FINISHED(src, hive_breach_cooldown))
		return
	COOLDOWN_START(src, hive_breach_cooldown, 2 SECONDS)
	// Only breach when the pathfinder cannot use an existing entrance.
	if(length(loop.movement_path))
		// A route exists but a moving crowd can occupy its next tile; make room and repath.
		step_rand(src)
		return
	if(hive_try_nearby_door())
		return
	// A grown hive can still be enclosed. Patrols must approach and clear a viable exit too.
	var/turf/next_step = get_step_towards(src, loop.target)
	if(next_step && Move(next_step, get_dir(src, next_step)))
		return
	var/direction = get_dir(src, loop.target)
	if(ISDIAGONALDIR(direction))
		direction = pick(direction & (NORTH|SOUTH), direction & (EAST|WEST))
	if(DestroyObjectsInDirection(direction))
		return
	// A softer adjacent obstacle may provide a bypass; never spend the next tick hitting an immune wall.
	for(var/side in list(turn(direction, 90), turn(direction, -90)))
		if(DestroyObjectsInDirection(side))
			return
	// No route and no affordable breach: release this job now so the next AI tick can choose other work.
	hive_abandon_route(loop.target)

/mob/living/simple_animal/hostile/ms13/terrain_hivemind/DestroyPathToTarget()
	// Goto's failed-path handler handles breaches after trying existing routes.
	return

/// Both actual movement and pathfinding must agree about Mojave's table-derived low walls.
/proc/ms13_hive_crosses_low_wall(atom/movable/mover)
	var/mob/living/simple_animal/hostile/ms13/terrain_hivemind/unit = mover
	if(istype(unit))
		return unit.network?.can_cross_low_walls && (unit.network.can_haul_over_low_walls || !unit.is_grabbing(unit.corpse_target_ref?.resolve()))
	for(var/obj/item/hand_item/grab/grab as anything in mover?.grabbed_by)
		unit = grab.assailant
		if(istype(unit) && unit.network?.can_cross_low_walls && unit.network.can_haul_over_low_walls)
			return TRUE
	return FALSE

/obj/structure/table/ms13/CanAllowThrough(atom/movable/mover, border_dir)
	return ms13_hive_crosses_low_wall(mover) || ..()

/obj/structure/table/ms13/CanAStarPass(to_dir, datum/can_pass_info/pass_info)
	return ms13_hive_crosses_low_wall(pass_info.caller_ref?.resolve()) || ..()

/obj/structure/railing/ms13/CanAllowThrough(atom/movable/mover, border_dir)
	return ms13_hive_crosses_low_wall(mover) || ..()

/obj/structure/railing/ms13/CanAStarPass(to_dir, datum/can_pass_info/pass_info)
	return ms13_hive_crosses_low_wall(pass_info.caller_ref?.resolve()) || ..()

/obj/structure/railing/ms13/on_exit(datum/source, atom/movable/leaving, direction)
	if(ms13_hive_crosses_low_wall(leaving))
		return
	return ..()

/obj/structure/low_wall/CanAStarPass(to_dir, datum/can_pass_info/pass_info)
	return ms13_hive_crosses_low_wall(pass_info.caller_ref?.resolve()) || ..()

/obj/structure/ms13_hivemind/special/wall/CanAStarPass(to_dir, datum/can_pass_info/pass_info)
	return is_hivemind_wall_mover(pass_info.caller_ref?.resolve()) || ..()

/obj/machinery/door/unpowered/ms13/CanAStarPass(to_dir, datum/can_pass_info/pass_info)
	if(!density)
		return TRUE
	var/mob/living/simple_animal/hostile/ms13/terrain_hivemind/unit = pass_info.caller_ref?.resolve()
	if(istype(unit) && unit.force_opens_doors && unit.network?.active)
		return unit.can_hive_pry_door(src)
	return ..()

/obj/machinery/door/poddoor/CanAStarPass(to_dir, datum/can_pass_info/pass_info)
	var/mob/living/simple_animal/hostile/ms13/terrain_hivemind/unit = pass_info.caller_ref?.resolve()
	if(density && istype(unit) && unit.force_opens_doors && unit.network?.active)
		return unit.can_hive_pry_door(src)
	return ..()

/datum/ms13_terrain_hivemind
	/// A corpse delivered to a core or converter permanently expands the network's storage.
	var/corpse_capacity_value = 5

/datum/ms13_terrain_hivemind/advance_corpse_conversion(mob/living/corpse, datum/converter, delta_time, conversion_time, claim = TRUE)
	var/atom/delivery_structure = istype(converter, /obj/structure/ms13_hivemind) ? converter : null
	var/reanimating_unit = istype(corpse, /mob/living/simple_animal/hostile/ms13/terrain_hivemind)
	var/old_unit_count = length(units)
	var/conversion_subject = corpse?.stat == DEAD ? "remains" : "living host"
	var/conversion_verb = corpse?.stat == DEAD ? "consumes" : "incubates"
	. = ..()
	if(!. || !delivery_structure || reanimating_unit)
		return
	max_resources += corpse_capacity_value
	if(length(units) > old_unit_count)
		delivery_structure.visible_message(span_notice("[delivery_structure] [conversion_verb] the [conversion_subject], expands the hive's biomass reserve, and births a new unit."))
	else
		delivery_structure.visible_message(span_notice("[delivery_structure] [conversion_verb] the [conversion_subject], increasing the hive's biomass capacity and stored resources."))

/datum/ms13_terrain_hivemind/find_reported_corpse(atom/seeker)
	. = ..()
	if(istype(seeker, /mob/living/simple_animal/hostile/ms13/terrain_hivemind/converter) && . && get_dist(seeker, .) > 14)
		return null

/datum/ms13_terrain_hivemind/eris/New(turf/start, new_territory_limit)
	. = ..()
	unit_appearances["suicide"] = list(
		"name" = "hivemind bomber",
		"icon" = 'mojave/icons/wip/terrain_hivemind/eris_hivemind_mobs.dmi',
		"state" = "bomber",
	)
	evolved_mob_types |= /mob/living/simple_animal/hostile/ms13/terrain_hivemind/suicide

/datum/ms13_terrain_hivemind/necromorph/New(turf/start, new_territory_limit)
	. = ..()
	unit_appearances["siege"] = list(
		"name" = "necromorph tripod",
		"icon" = 'mojave/icons/wip/terrain_hivemind/ds13_tripod.dmi',
		"state" = "preview",
		"pixel_x" = -54,
	)
	unit_appearances["suicide"] = list(
		"name" = "necromorph exploder",
		"icon" = 'mojave/icons/wip/terrain_hivemind/ds13_exploder.dmi',
		"state" = "preview",
		"pixel_x" = -8,
		"pixel_y" = -8,
	)
	unit_appearances["regenerator"] = list(
		"name" = "necromorph hunter",
		"icon" = 'mojave/icons/wip/terrain_hivemind/ds13_hunter.dmi',
		"state" = "preview",
		"pixel_x" = -8,
		"pixel_y" = -16,
	)
	elite_mob_types |= /mob/living/simple_animal/hostile/ms13/terrain_hivemind/heavy/siege
	elite_mob_types |= /mob/living/simple_animal/hostile/ms13/terrain_hivemind/suicide/necromorph
	elite_mob_types |= /mob/living/simple_animal/hostile/ms13/terrain_hivemind/heavy/regenerator

/datum/ms13_terrain_hivemind/xenomorph/New(turf/start, new_territory_limit)
	special_types = special_types.Copy()
	special_types -= /obj/structure/ms13_hivemind/special/converter
	special_types += /obj/structure/ms13_hivemind/special/xenomorph_egg
	return ..()

/datum/ms13_terrain_hivemind/xenomorph/prepare_delivered_subject(mob/living/subject, obj/structure/ms13_hivemind/destination)
	if(!is_convertible_corpse(subject) || !is_territory(get_turf(subject)))
		return destination
	for(var/obj/structure/ms13_hivemind/xenomorph_nest/nest in get_turf(subject))
		if(nest.network == src && nest.host_ref?.resolve() == subject)
			return nest
	return new /obj/structure/ms13_hivemind/xenomorph_nest(get_turf(subject), src, subject)

/datum/ms13_terrain_hivemind/xenomorph/process_terrain_corpses(delta_time)
	var/territory_count = length(territory)
	if(!territory_count)
		return
	var/check_count = min(terrain_corpse_scan_budget, territory_count)
	for(var/i in 1 to check_count)
		if(terrain_corpse_scan_cursor > territory_count)
			terrain_corpse_scan_cursor = 1
		var/obj/structure/ms13_hivemind/terrain/growth = territory[terrain_corpse_scan_cursor++]
		if(!growth || QDELETED(growth))
			continue
		for(var/mob/living/host in get_turf(growth))
			if(!is_convertible_corpse(host) || LAZYLEN(host.grabbed_by) || get_corpse_claim(host))
				continue
			var/obj/structure/ms13_hivemind/xenomorph_nest/nest = prepare_delivered_subject(host, core)
			if(!nest)
				continue
			if(!claim_corpse(host, nest))
				qdel(nest)

/datum/ms13_terrain_hivemind/xenomorph/process_structure_corpse(atom/converter, delta_time)
	// Living hosts belong to their individual nests, never the generic core recycler.
	return

/obj/structure/low_wall/CanAllowThrough(atom/movable/mover, border_dir)
	return ms13_hive_crosses_low_wall(mover) || ..()

/obj/structure/ms13_hivemind/special/xenomorph_egg
	name = "xenomorph egg"
	desc = "A taut resin egg holding a single, violently impatient parasite."
	icon = 'icons/mob/alien.dmi'
	icon_state = "egg"
	density = FALSE
	max_integrity = 80
	var/activation_range = 5
	var/spent = FALSE

/obj/structure/ms13_hivemind/special/xenomorph_egg/Initialize(mapload, datum/ms13_terrain_hivemind/join_network)
	. = ..()
	if(network)
		START_PROCESSING(SSobj, src)

/obj/structure/ms13_hivemind/special/xenomorph_egg/Destroy()
	STOP_PROCESSING(SSobj, src)
	return ..()

/obj/structure/ms13_hivemind/special/xenomorph_egg/process(delta_time)
	if(spent || !network?.active)
		return PROCESS_KILL
	for(var/mob/living/carbon/target in viewers(activation_range, src))
		if(target.stat == DEAD || network.is_allied(target) || !target.get_bodypart(BODY_ZONE_HEAD) || istype(target.wear_mask, /obj/item/clothing/mask/facehugger))
			continue
		spent = TRUE
		visible_message(span_danger("[src] splits open and launches a facehugger at [target]!"))
		var/obj/item/clothing/mask/facehugger/ms13_hive/hugger = new(get_turf(src), network)
		hugger.throw_at(target, activation_range, 1, null)
		new /obj/structure/ms13_hivemind/xenomorph_egg_wreck(get_turf(src))
		qdel(src)
		return PROCESS_KILL

/obj/structure/ms13_hivemind/xenomorph_egg_wreck
	name = "wrecked xenomorph egg"
	desc = "An empty, split-open resin shell."
	icon = 'icons/mob/alien.dmi'
	icon_state = "egg_hatched"
	anchored = TRUE
	density = FALSE
	max_integrity = 30

/obj/item/clothing/mask/facehugger/ms13_hive
	name = "hive facehugger"
	var/datum/ms13_terrain_hivemind/network
	var/armor_threshold = 40

/obj/item/clothing/mask/facehugger/ms13_hive/Initialize(mapload, datum/ms13_terrain_hivemind/join_network)
	. = ..()
	network = join_network

/obj/item/clothing/mask/facehugger/ms13_hive/Leap(mob/living/hit_mob)
	if(!iscarbon(hit_mob) || hit_mob.stat == DEAD || !network?.active || !valid_to_attach(hit_mob))
		return FALSE
	var/mob/living/carbon/target = hit_mob
	if(target.wear_mask && istype(target.wear_mask, /obj/item/clothing/mask/facehugger))
		return FALSE
	target.visible_message(span_danger("[src] leaps at [target]'s face!"), span_userdanger("[src] leaps at your face!"))
	if(target.getarmor(BODY_ZONE_HEAD, PUNCTURE) >= armor_threshold)
		target.visible_message(span_warning("[src] cracks against [target]'s head protection and falls away!"), span_notice("Your head protection stops [src]."))
		Die()
		return FALSE
	if(target.head && !target.dropItemToGround(target.head))
		Die()
		return FALSE
	if(target.wear_mask && !target.dropItemToGround(target.wear_mask))
		Die()
		return FALSE
	if(!target.equip_to_slot_if_possible(src, ITEM_SLOT_MASK, 0, 1, 1))
		return FALSE
	log_combat(target, src, "was facehugged by")
	return TRUE

/obj/item/clothing/mask/facehugger/ms13_hive/Impregnate(mob/living/target)
	if(!target || target.stat == DEAD || !iscarbon(target))
		return
	var/mob/living/carbon/carbon_target = target
	if(carbon_target.wear_mask != src)
		return
	target.visible_message(span_danger("[src] falls limp after implanting [target]!"), span_userdanger("[src] falls limp after implanting you!"))
	Die()
	icon_state = "[base_icon_state]_impregnated"
	worn_icon_state = "[base_icon_state]_impregnated"
	if(network?.active)
		if(!target.ms13_hive_implanted)
			target.ms13_hive_implanted = TRUE
			new /datum/ms13_hive_incubation(target, network)
		network.report_corpse(target)
	carbon_target.dropItemToGround(src)

/obj/structure/ms13_hivemind/xenomorph_nest
	name = "resin nest"
	desc = "A cocoon of resin which restrains and stabilizes a living host."
	icon = 'mojave/icons/by_nc/tgmc_xenomorphs/structures.dmi'
	icon_state = "thickmembrane15"
	anchored = TRUE
	density = FALSE
	layer = ABOVE_MOB_LAYER
	max_integrity = 90
	var/datum/weakref/host_ref
	var/bleeding_reduced = FALSE

/obj/structure/ms13_hivemind/xenomorph_nest/Initialize(mapload, datum/ms13_terrain_hivemind/join_network, mob/living/host)
	. = ..()
	if(!join_network || !host)
		return INITIALIZE_HINT_QDEL
	network = join_network
	host_ref = WEAKREF(host)
	// A nest restrains continuously, not just until the next five-second stun expires.
	ADD_TRAIT(host, TRAIT_IMMOBILIZED, REF(src))
	ADD_TRAIT(host, TRAIT_INCAPACITATED, REF(src))
	ADD_TRAIT(host, TRAIT_HANDS_BLOCKED, REF(src))
	var/mob/living/carbon/human/human_host = host
	host.Paralyze(5 SECONDS, TRUE)
	if(istype(human_host) && human_host.physiology)
		human_host.physiology.bleed_mod *= 0.4
		bleeding_reduced = TRUE
	START_PROCESSING(SSobj, src)

/obj/structure/ms13_hivemind/xenomorph_nest/Destroy()
	STOP_PROCESSING(SSobj, src)
	var/mob/living/host = host_ref?.resolve()
	if(host)
		REMOVE_TRAIT(host, TRAIT_IMMOBILIZED, REF(src))
		REMOVE_TRAIT(host, TRAIT_INCAPACITATED, REF(src))
		REMOVE_TRAIT(host, TRAIT_HANDS_BLOCKED, REF(src))
	if(bleeding_reduced && ishuman(host))
		var/mob/living/carbon/human/human_host = host
		if(human_host.physiology)
			human_host.physiology.bleed_mod /= 0.4
	network?.release_corpse_claim(host, src)
	host_ref = null
	network = null
	return ..()

/obj/structure/ms13_hivemind/xenomorph_nest/process(delta_time)
	var/mob/living/host = host_ref?.resolve()
	if(!network?.active || !network.is_convertible_corpse(host) || get_turf(host) != get_turf(src))
		qdel(src)
		return PROCESS_KILL
	host.Paralyze(5 SECONDS, TRUE)
	host.adjustOxyLoss(-0.5 * delta_time)
	if(network.advance_corpse_conversion(host, src, delta_time, network.structure_conversion_time))
		qdel(src)
		return PROCESS_KILL

/mob/living/simple_animal/hostile/ms13/terrain_hivemind
	var/force_opens_doors = TRUE
	COOLDOWN_DECLARE(hive_construction_cooldown)

/// Brutes, tripods and regenerators seed small outposts while roaming, using the hive's normal budget and caps.
/mob/living/simple_animal/hostile/ms13/terrain_hivemind/proc/handle_hive_construction()
	if(!istype(src, /mob/living/simple_animal/hostile/ms13/terrain_hivemind/heavy) || !istype(network, /datum/ms13_terrain_hivemind/necromorph))
		return FALSE
	if(!network.active || incapacitated() || target || corpse_target_ref || !isturf(loc) || !COOLDOWN_FINISHED(src, hive_construction_cooldown))
		return FALSE
	COOLDOWN_START(src, hive_construction_cooldown, 45 SECONDS)
	var/turf/origin = get_turf(src)
	var/list/sites = list(origin)
	for(var/direction in GLOB.cardinals)
		var/turf/site = get_step(origin, direction)
		if(Adjacent(site) && network.can_spawn_unit_at(site))
			sites += site
	var/claimed = 0
	var/built = FALSE
	for(var/turf/site as anything in sites)
		if(claimed < 3 && network.claim_turf(site))
			claimed++
		if(!built && network.is_territory(site))
			built = network.try_build_special(site)
	return claimed || built

/mob/living/simple_animal/hostile/ms13/terrain_hivemind/scout
	force_opens_doors = FALSE

/mob/living/simple_animal/hostile/ms13/terrain_hivemind/converter
	terrain_recovery_health = 0.4
	terrain_recovery_range = 12
	force_opens_doors = FALSE

/mob/living/simple_animal/hostile/ms13/terrain_hivemind/converter/handle_automated_action()
	set waitfor = FALSE
	if(AIStatus == AI_OFF)
		return FALSE
	if(!network?.active)
		return ..()
	if(!incapacitated() && acquire_nearby_hive_target())
		return ..()
	// Once committed, keep still long enough to make progress unless survival is genuinely urgent.
	if(!incapacitated() && !terrain_recovering && health > maxHealth * 0.25 && has_adjacent_conversion_target())
		clear_roam_target()
		return TRUE
	if(handle_converter_recovery())
		return TRUE
	return ..()

/mob/living/simple_animal/hostile/ms13/terrain_hivemind/converter/handle_corpse_work()
	var/mob/living/corpse = corpse_target_ref?.resolve()
	if(corpse && ms13_hive_distance(src, corpse) <= 1 && LAZYLEN(corpse.grabbed_by))
		clear_corpse_task()
		return FALSE
	return ..()

/mob/living/simple_animal/hostile/ms13/terrain_hivemind/converter/pick_roam_target()
	if(!isturf(loc) || roam_range <= 0)
		return
	var/list/candidates = list()
	for(var/obj/structure/ms13_hivemind/terrain/growth as anything in network.territory)
		var/turf/candidate = get_turf(growth)
		var/distance = get_dist(src, candidate)
		if(distance >= roam_min_distance && distance <= roam_range && !get_ms13_ground_vehicle_at(candidate) && !hive_goal_blocked(candidate))
			candidates += candidate
	if(length(candidates))
		return pick(candidates)
	return ..()

/mob/living/simple_animal/hostile/ms13/terrain_hivemind/converter/proc/has_adjacent_conversion_target()
	var/mob/living/corpse = corpse_target_ref?.resolve()
	if(!network?.is_convertible_corpse(corpse) || ms13_hive_distance(src, corpse) > 1 || LAZYLEN(corpse.grabbed_by))
		return FALSE
	var/datum/current_claim = network.get_corpse_claim(corpse)
	return (!current_claim || current_claim == src) && hive_route_ready(corpse)

/mob/living/simple_animal/hostile/ms13/terrain_hivemind/converter/proc/handle_converter_recovery()
	return handle_terrain_recovery(ignore_dependency = TRUE)

/mob/living/simple_animal/hostile/ms13/terrain_hivemind/suicide
	unit_role = "suicide"
	evolution_rank = 2
	health_multiplier = 0.8
	damage_multiplier = 0.5
	corpse_hauler = FALSE
	move_to_delay = 2
	roam_range = 18
	roam_min_distance = 8
	var/fires_shaped_charge_jet = TRUE
	var/blast_devastation_range = -1
	var/blast_heavy_range = -1
	var/blast_light_range = 1
	var/detonating = FALSE

/mob/living/simple_animal/hostile/ms13/terrain_hivemind/suicide/necromorph
	fires_shaped_charge_jet = FALSE
	blast_devastation_range = 1
	blast_heavy_range = 3
	blast_light_range = 5

/mob/living/simple_animal/hostile/ms13/terrain_hivemind/suicide/necromorph/AttackingTarget(atom/attacked_target)
	var/atom/victim = attacked_target || target
	if(!isliving(victim))
		return hive_breach_obstacle(victim)
	return ..()

/mob/living/simple_animal/hostile/ms13/terrain_hivemind/suicide/AttackingTarget(atom/attacked_target)
	if(detonating)
		return FALSE
	var/atom/victim = attacked_target
	if(!victim)
		victim = target
	if(!victim || !CanAttack(victim) || ms13_hive_distance(src, victim) > 1)
		return ..()
	return detonate_hive(victim)

/mob/living/simple_animal/hostile/ms13/terrain_hivemind/suicide/proc/detonate_hive(atom/victim)
	if(detonating || incapacitated() || !Adjacent(victim))
		return FALSE
	detonating = TRUE
	var/turf/origin = get_turf(src)
	var/attack_direction = get_dir(src, victim)
	if(!attack_direction)
		attack_direction = dir
	var/jet_angle = dir2angle(attack_direction)
	var/blast_shape = fires_shaped_charge_jet ? "focused" : "violent"
	visible_message(span_danger("[src] ruptures in a [blast_shape] blast!"))
	if(!fires_shaped_charge_jet)
		playsound(src, 'mojave/sound/wip/necromorphs/exploder_blast_1.ogg', 85, TRUE)
	explosion(origin, devastation_range = blast_devastation_range, heavy_impact_range = blast_heavy_range, light_impact_range = blast_light_range, adminlog = FALSE, explosion_cause = src)
	if(fires_shaped_charge_jet)
		ms13_fire_shaped_charge_jet(origin, jet_angle, 48, 150, 5, 4, src)
	qdel(src)
	return TRUE

/// Sacrifice only for a useful blocked route, never furniture, friendly growth or a wall into solid rock.
/mob/living/simple_animal/hostile/ms13/terrain_hivemind/suicide/necromorph/proc/can_blast_breach(atom/obstacle)
	if(!network?.active || detonating || incapacitated() || !obstacle?.density || !Adjacent(obstacle) || (obstacle.resistance_flags & INDESTRUCTIBLE) || istype(obstacle, /turf/closed/indestructible) || hive_goal_blocked(obstacle))
		return FALSE
	if(!iswallturf(obstacle) && !ismineralturf(obstacle) && !istype(obstacle, /obj/machinery/door))
		return FALSE
	if(istype(obstacle, /obj/machinery/door) && can_hive_pry_door(obstacle))
		return FALSE
	if(network.core && ms13_hive_distance(src, network.core) <= blast_heavy_range)
		return FALSE
	var/atom/goal = target || roam_target
	if(!goal || hive_goal_blocked(goal) || (target && (!isliving(target) || !CanAttack(target))))
		return FALSE
	var/turf/barrier = get_turf(obstacle)
	var/direction = get_dir(src, barrier)
	if(!direction || ISDIAGONALDIR(direction) || !(get_dir(src, goal) & direction))
		return FALSE
	var/turf/beyond = get_step(barrier, direction)
	if(!isopenturf(beyond) || beyond.density || istype(beyond, /turf/open/space) || istype(beyond, /turf/open/openspace) || istype(beyond, /turf/open/chasm) || istype(beyond, /turf/open/lava))
		return FALSE
	if(!target && network.is_territory(beyond))
		return FALSE
	var/hit_damage = ismineralturf(obstacle) ? (obj_damage >= obstacle.damage_deflection ? obj_damage : 0) : obstacle.run_atom_armor(obj_damage, melee_damage_type, BLUNT, get_dir(obstacle, src), armor_penetration)
	if(hit_damage > 0 && obstacle.get_integrity() <= hit_damage * 6)
		return FALSE // A few ordinary blows are cheaper than sacrificing the bomber.
	// Same bounded path search used by normal movement: an existing entrance takes priority.
	return !length(SSpathfinder.jps_pathfind_now(src, goal, max_steps = 60, mintargetdist = 1, simulated_only = FALSE))

/mob/living/simple_animal/hostile/ms13/terrain_hivemind/suicide/necromorph/hive_breach_obstacle(atom/obstacle)
	if(can_blast_breach(obstacle))
		return detonate_hive(obstacle)
	return ..()

/mob/living/simple_animal/hostile/ms13/terrain_hivemind/heavy/siege
	unit_role = "siege"
	health_multiplier = 4
	damage_multiplier = 2.25
	obj_damage = 130
	move_to_delay = 7
	vision_range = 10
	aggro_vision_range = 12

/mob/living/simple_animal/hostile/ms13/terrain_hivemind/heavy/regenerator
	unit_role = "regenerator"
	health_multiplier = 2.75
	damage_multiplier = 1.75
	regeneration_multiplier = 4
	move_to_delay = 4
	vision_range = 10
	aggro_vision_range = 12

/mob/living/simple_animal/hostile/ms13/terrain_hivemind/DestroyObjectsInDirection(direction)
	var/turf/destination = get_step(src, direction)
	if(!destination || !environment_smash)
		return FALSE
	if(smash_own_edge(direction))
		return TRUE
	for(var/obj/structure/ms13_hivemind/friendly in destination)
		if(friendly.network == network && friendly.density)
			return
	if(force_opens_doors)
		var/atom/target_from = GET_TARGETS_FROM(src)
		var/turf/next_turf = get_step(target_from, direction)
		if(next_turf?.Adjacent(target_from))
			for(var/obj/machinery/door/door in next_turf)
				if(begin_door_pry(door))
					return TRUE
	if(destination.density)
		return hive_breach_obstacle(destination)
	for(var/obj/obstacle in destination)
		// Entry tests use the edge facing the mover, just like turf.Enter().
		if(!obstacle.density || obstacle.CanPass(src, REVERSE_DIR(direction)) || !Adjacent(obstacle) || obstacle.IsObscured())
			continue
		if((ismachinery(obstacle) || isstructure(obstacle)) && hive_breach_obstacle(obstacle))
			return TRUE
	return FALSE

/mob/living/simple_animal/hostile/ms13/terrain_hivemind/smash_own_edge(direction)
	for(var/obj/obstacle in loc)
		if(obstacle.density && (obstacle.flags_1 & ON_BORDER_1) && (obstacle.dir & direction) && !obstacle.CanAllowThrough(src, direction) && (ismachinery(obstacle) || isstructure(obstacle)))
			if(hive_breach_obstacle(obstacle))
				return TRUE
	return FALSE

/mob/living/simple_animal/hostile/ms13/terrain_hivemind/proc/hive_breach_obstacle(atom/obstacle)
	if(can_hive_charge_at(obstacle))
		INVOKE_ASYNC(src, PROC_REF(try_hive_charge), obstacle)
		return TRUE
	return hive_attack_obstacle(obstacle)

/mob/living/simple_animal/hostile/ms13/terrain_hivemind/proc/try_force_open_door(obj/machinery/door/door)
	if(!force_opens_doors || !door?.density || !Adjacent(door) || istype(door, /obj/machinery/door/airlock/ms13))
		return FALSE
	var/opened
	if(istype(door, /obj/machinery/door/airlock))
		var/obj/machinery/door/airlock/airlock = door
		opened = airlock.open(2)
	else
		opened = door.open()
	if(opened)
		visible_message(span_warning("[src] forces [door] open!"))
	return opened

/mob/living/simple_animal/hostile/ms13/terrain_hivemind/proc/begin_door_pry(obj/machinery/door/door)
	if(!can_hive_pry_door(door) || !Adjacent(door))
		return FALSE
	if(can_hive_charge_at(door))
		INVOKE_ASYNC(src, PROC_REF(try_hive_charge), door)
		return TRUE
	prying_door_ref = WEAKREF(door)
	door_pry_started = world.time
	in_melee = FALSE
	SSmove_manager.stop_looping(src)
	visible_message(span_warning("[src] braces against [door] and starts forcing it open!"))
	return TRUE

/mob/living/simple_animal/hostile/ms13/terrain_hivemind/proc/can_hive_pry_door(obj/machinery/door/door)
	return network?.active && force_opens_doors && door?.density && !(door.resistance_flags & INDESTRUCTIBLE) \
		&& !istype(door, /obj/machinery/door/airlock/ms13) && !hive_goal_blocked(door) && !hive_goal_blocked(get_turf(door)) \
		&& !network.door_breach_requests[WEAKREF(door)] && (failed_door_ref?.resolve() != door || COOLDOWN_FINISHED(src, door_retry_cooldown))

/mob/living/simple_animal/hostile/ms13/terrain_hivemind/proc/handle_door_pry()
	var/obj/machinery/door/door = prying_door_ref?.resolve()
	if(!door || !door.density || !Adjacent(door) || network.door_breach_requests[prying_door_ref])
		prying_door_ref = null
		return FALSE
	if(world.time < door_pry_started + 2 SECONDS)
		return TRUE
	if(try_force_open_door(door))
		prying_door_ref = null
		return TRUE
	if(world.time < door_pry_started + 8 SECONDS)
		return TRUE
	// ponytail: one adjacent wall tile per request; multi-thick walls need a later breach.
	failed_door_ref = prying_door_ref
	COOLDOWN_START(src, door_retry_cooldown, 30 SECONDS)
	var/approach_direction = get_dir(src, door)
	for(var/side in list(turn(approach_direction, 90), turn(approach_direction, -90)))
		var/turf/wall = get_step(door, side)
		if(iswallturf(wall) && !(wall.resistance_flags & INDESTRUCTIBLE))
			network.door_breach_requests[prying_door_ref] = side
			break
	prying_door_ref = null
	clear_roam_target()
	return FALSE

/mob/living/simple_animal/hostile/ms13/terrain_hivemind/proc/handle_door_breach_requests()
	if(!(environment_smash & ENVIRONMENT_SMASH_WALLS))
		return FALSE
	for(var/datum/weakref/door_ref as anything in network.door_breach_requests)
		var/obj/machinery/door/door = door_ref.resolve()
		var/turf/wall = door ? get_step(door, network.door_breach_requests[door_ref]) : null
		if(!door?.density || !wall?.density)
			network.finish_door_breach(door_ref)
			continue
		if(door.z != z || get_dist(src, door) > 10 || (!CanSmashTurfs(wall) && !(hive_charge?.obstacle_damage && can_hive_damage_obstacle(wall, hive_charge.obstacle_damage, TRUE))) || !hive_route_ready(wall))
			continue
		clear_corpse_task()
		clear_roam_target()
		if(Adjacent(wall))
			SSmove_manager.stop_looping(src)
			hive_breach_obstacle(wall)
			var/turf/bypass = get_step(door, network.door_breach_requests[door_ref])
			if(!bypass.density)
				network.finish_door_breach(door_ref)
		else
			Goto(wall, move_to_delay, 1)
		return TRUE
	return FALSE

/datum/ms13_terrain_hivemind/proc/finish_door_breach(datum/weakref/door_ref)
	door_breach_requests -= door_ref
	for(var/mob/living/simple_animal/hostile/ms13/terrain_hivemind/unit as anything in units)
		if(unit.prying_door_ref == door_ref)
			unit.prying_door_ref = null
			unit.failed_door_ref = door_ref
			COOLDOWN_START(unit, door_retry_cooldown, 30 SECONDS)

#include "terrain_hiveminds_recovery.dm"
#include "terrain_hiveminds_vertical.dm"
#include "necromorph_marker.dm"
