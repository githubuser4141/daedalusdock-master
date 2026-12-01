// How NPCs use crawlspaces. To a route search a gap is a wall, so an ordinary search stays as cheap as ever and never goes
// through one on a whim. Only when walking finds no way, and the NPC has a reason to get there, does it search again with
// gaps open. How to set this up on a map: ENCOUNTERS.md.

#define NPC_CRAWL_NEVER 0
/// Only for something it's really after, when there's no walking there.
#define NPC_CRAWL_RELUCTANT 1
/// Also while wandering, when there's no walking there, and goes in after whatever it's chasing.
#define NPC_CRAWL_KEEN 2

#define CRAWL_MOTIVE_NONE 0
#define CRAWL_MOTIVE_WANDER 1
#define CRAWL_MOTIVE_GOAL 2

/// How long one decision to crawl lasts. Past this, an NPC still inside heads for the way out.
#define NPC_CRAWL_ROUTE_TIME 60 SECONDS
#define NPC_CRAWL_WATCH_DELAY 10 SECONDS
/// How far off a gap can be and still be worth a second search, which costs as much as the first when it fails.
#define NPC_CRAWL_GAP_RANGE 60

GLOBAL_LIST_EMPTY(ms13_crawl_gaps)

/mob/living
	var/npc_crawl = NPC_CRAWL_KEEN
	/// Until this time gaps count as open to this NPC's route searches, and it may go through them.
	var/tmp/crawl_route_until = 0
	/// A search with gaps open found nothing: no more of those until this time.
	var/tmp/crawl_retry_at = 0
	var/tmp/crawl_pry_timer
	var/tmp/crawl_watching = FALSE
	var/tmp/turf/crawl_last_turf
	var/tmp/crawl_stuck_count = 0
	/// Its own route in after someone or back out. Outranks the AI's routes, so it ends as soon as it's out.
	var/tmp/datum/weakref/crawl_loop

/mob/living/carbon/human
	npc_crawl = NPC_CRAWL_RELUCTANT

/mob/living/basic/ms13/raider
	npc_crawl = NPC_CRAWL_RELUCTANT

/mob/living/basic/ms13/robot
	npc_crawl = NPC_CRAWL_NEVER

/mob/living/simple_animal/hostile/ms13/robot
	npc_crawl = NPC_CRAWL_NEVER

/mob/living/simple_animal/hostile/retaliate/ms13/robot
	npc_crawl = NPC_CRAWL_NEVER

/mob/living/simple_animal/hostile/ms13/robot/eyebot
	npc_crawl = NPC_CRAWL_KEEN

/mob/living/simple_animal/hostile/retaliate/ms13/robot/eyebot
	npc_crawl = NPC_CRAWL_KEEN

/mob/living/simple_animal/hostile/ms13/terrain_hivemind/heavy
	npc_crawl = NPC_CRAWL_NEVER

/mob/living/simple_animal/hostile/ms13/yaoguai
	npc_crawl = NPC_CRAWL_NEVER

/mob/living/simple_animal/hostile/ms13/hellpig
	npc_crawl = NPC_CRAWL_NEVER

/mob/living/simple_animal/hostile/ms13/radstag
	npc_crawl = NPC_CRAWL_NEVER

/mob/living/simple_animal/hostile/ms13/mirelurk
	npc_crawl = NPC_CRAWL_NEVER

/mob/living/simple_animal/hostile/ms13/radscorpion
	npc_crawl = NPC_CRAWL_NEVER

/mob/living/simple_animal/hostile/ms13/honeybeast
	npc_crawl = NPC_CRAWL_NEVER

/mob/living/simple_animal/hostile/ms13/cdda/zombie/brute
	npc_crawl = NPC_CRAWL_NEVER

/mob/living/proc/crawl_skill()
	return mob_size > MOB_SIZE_HUMAN ? NPC_CRAWL_NEVER : npc_crawl

/// Everything of this kind is large unless it says otherwise, down to a radroach, so that says nothing: the big ones set npc_crawl.
/mob/living/simple_animal/hostile/ms13/crawl_skill()
	return mob_size > MOB_SIZE_LARGE ? NPC_CRAWL_NEVER : npc_crawl

/// Nearly everything basic is the default size, so wildlife goes by its own.
/mob/living/basic/crawl_skill()
	return wildlife_size > 3 ? NPC_CRAWL_NEVER : ..()

/// Why this NPC would crawl to goal. What each family wants its routes for differs, so they each say.
/mob/living/proc/crawl_motive(atom/goal)
	return CRAWL_MOTIVE_GOAL

/mob/living/basic/crawl_motive(atom/goal)
	var/datum/ai_controller/basic_controller/ms13_wildlife/controller = ai_controller
	if(!istype(controller))
		return ..()
	switch(controller.job)
		if("patrol", "graze")
			return CRAWL_MOTIVE_WANDER
		if("escape")
			return CRAWL_MOTIVE_NONE
	return CRAWL_MOTIVE_GOAL

/mob/living/simple_animal/hostile/ms13/terrain_hivemind/crawl_motive(atom/goal)
	return goal == roam_target ? CRAWL_MOTIVE_WANDER : CRAWL_MOTIVE_GOAL

/// Who this NPC is fighting, if anyone.
/mob/living/proc/crawl_target()
	return ms13_current_target()

/mob/living/carbon/human/ms13_squad/crawl_target()
	return threat?.resolve()

/// Hurt just now, or its enemy is in plain sight. Gaps are opaque, so someone who went through one isn't.
/mob/living/proc/crawl_fighting()
	if(world.time < ms13_hurt_at + 5 SECONDS)
		return TRUE
	var/mob/living/enemy = crawl_target()
	if(QDELETED(enemy) || (istype(enemy) && enemy.stat == DEAD))
		return FALSE
	return enemy.z == z && can_see(src, enemy, ms13_sight_range())

/mob/living/proc/in_crawlspace()
	return istype(get_area(src), /area/ms13/crawlspace) || (locate(/obj/structure/ms13_crawl_gap/through_wall) in loc)

/// Walking won't get this NPC to goal: is crawling worth a try?
/mob/living/proc/wants_crawl_route(atom/goal)
	if(client || stat != CONSCIOUS || world.time < crawl_retry_at || buckled || length(active_grabs) || length(grabbed_by) || crawl_fighting())
		return FALSE
	var/skill = crawl_skill()
	var/motive = crawl_motive(goal)
	if(!skill || !motive || (skill == NPC_CRAWL_RELUCTANT && motive != CRAWL_MOTIVE_GOAL))
		return FALSE
	// Nothing to wander in there for: it's a way through or nothing.
	if(motive == CRAWL_MOTIVE_WANDER && istype(get_area(goal), /area/ms13/crawlspace))
		return FALSE
	if(crawl_blocker(WEIGHT_CLASS_BULKY))
		return FALSE
	for(var/obj/structure/ms13_crawl_gap/gap as anything in GLOB.ms13_crawl_gaps)
		if(gap.z == z && get_dist(gap, src) <= NPC_CRAWL_GAP_RANGE)
			return TRUE
	return FALSE

/// Whether gaps are open to this NPC right now. Whoever is inside can always get back out, however they got in.
/mob/living/proc/crawl_route_open()
	return !client && (world.time < crawl_route_until || in_crawlspace())

/mob/living/proc/may_crawl_through(turf/where, max_gear)
	// Pocket mouths move whoever crosses them to another level, which no route search can plan for.
	if(!crawl_route_open() || (locate(/obj/effect/ms13_pocket_mouth) in where))
		return FALSE
	return in_crawlspace() || (crawl_skill() && !crawl_blocker(max_gear))

/obj/structure/ms13_crawl_gap/Initialize(mapload)
	. = ..()
	GLOB.ms13_crawl_gaps += src

/obj/structure/ms13_crawl_gap/Destroy()
	GLOB.ms13_crawl_gaps -= src
	return ..()

/obj/structure/ms13_crawl_gap/CanAStarPass(to_dir, datum/can_pass_info/pass_info)
	if(..())
		return TRUE
	var/mob/living/crawler = pass_info?.caller_ref?.resolve()
	return isliving(crawler) && crawler.may_crawl_through(loc, max_gear)

/// A second search when the first found nothing. TRUE means the result is put aside, and the loop should search again.
/datum/move_loop/has_target/proc/crawl_retry(list/path)
	var/mob/living/mover = moving
	if(length(path) || !isliving(mover))
		return FALSE
	if(world.time < mover.crawl_route_until)
		mover.crawl_route_until = 0
		mover.crawl_retry_at = world.time + 15 SECONDS
		return FALSE
	if(!mover.wants_crawl_route(target))
		return FALSE
	mover.crawl_route_until = world.time + NPC_CRAWL_ROUTE_TIME
	return TRUE

/datum/move_loop/has_target/proc/crawl_step_failed(list/path)
	var/mob/living/mover = moving
	if(isliving(mover) && length(path))
		mover.crawl_blocked_at(path[1])

/datum/move_loop/has_target/jps/on_finish_pathing(list/path)
	if(!crawl_retry(path))
		return ..()
	is_pathing = FALSE
	no_path_until = 0
	COOLDOWN_RESET(src, repath_cooldown)
	INVOKE_ASYNC(src, PROC_REF(recalculate_path))

/datum/move_loop/has_target/astar/on_finish_pathing(list/path)
	if(!crawl_retry(path))
		return ..()
	is_pathing = FALSE
	COOLDOWN_RESET(src, repath_cooldown)
	INVOKE_ASYNC(src, PROC_REF(recalculate_path))

/datum/move_loop/has_target/jps/move()
	. = ..()
	if(. == MOVELOOP_FAILURE && !QDELETED(src))
		crawl_step_failed(movement_path)

/datum/move_loop/has_target/astar/move()
	. = ..()
	if(. == MOVELOOP_FAILURE && !QDELETED(src))
		crawl_step_failed(movement_path)

/// A door on the way into a crawlspace, or in one. Not just any door on the way: they're only forced to get through.
/obj/machinery/door/proc/hides_crawlspace()
	return FALSE

/obj/machinery/door/proc/crawl_force_open()
	return open()

/// Whether, shut, this stops someone coming onto its tile from that side.
/obj/machinery/door/proc/blocks_way_in(direction)
	return TRUE

/// Whether, shut, this stops someone on its tile leaving that way.
/obj/machinery/door/proc/blocks_way_out(direction)
	return FALSE

/obj/machinery/door/unpowered/ms13/hides_crawlspace()
	if(istype(get_area(src), /area/ms13/crawlspace) || (locate(/obj/structure/ms13_crawl_gap) in loc))
		return TRUE
	for(var/direction in GLOB.cardinals)
		var/turf/beside = get_step(src, direction)
		if(beside && (istype(beside.loc, /area/ms13/crawlspace) || (locate(/obj/structure/ms13_crawl_gap) in beside)))
			return TRUE
	return FALSE

/mob/living/proc/crawl_can_pry(obj/machinery/door/door)
	return mob_biotypes & MOB_HUMANOID

/mob/living/simple_animal/hostile/ms13/terrain_hivemind/crawl_can_pry(obj/machinery/door/door)
	return can_hive_pry_door(door) || (force_opens_doors && network?.active && istype(door, /obj/machinery/door/airlock/ms13/small))

/mob/living/proc/crawl_can_pass_door(obj/machinery/door/door)
	return crawl_route_open() && door.hides_crawlspace() && crawl_can_pry(door)

/obj/machinery/door/unpowered/ms13/CanAStarPass(to_dir, datum/can_pass_info/pass_info)
	if(density)
		var/mob/living/crawler = pass_info?.caller_ref?.resolve()
		if(isliving(crawler) && crawler.crawl_can_pass_door(src))
			return TRUE
	return ..()

/mob/living/proc/crawl_blocked_at(turf/next_step)
	if(!crawl_route_open())
		return
	for(var/obj/machinery/door/door in next_step)
		if(door.density && door.blocks_way_in(get_dir(next_step, src)) && crawl_can_pass_door(door))
			crawl_pry_door(door)
			return
	for(var/obj/machinery/door/door in loc)
		if(door.density && door.blocks_way_out(get_dir(src, next_step)) && crawl_can_pass_door(door))
			crawl_pry_door(door)
			return

/mob/living/proc/crawl_pry_door(obj/machinery/door/door)
	if(crawl_pry_timer || !Adjacent(door))
		return
	visible_message(span_warning("[src] starts forcing [door] open!"))
	crawl_pry_timer = addtimer(CALLBACK(src, PROC_REF(finish_crawl_pry), WEAKREF(door)), 3 SECONDS, TIMER_STOPPABLE)

/mob/living/simple_animal/hostile/ms13/terrain_hivemind/crawl_pry_door(obj/machinery/door/door)
	// Their own forcing leaves mechanical doors alone, small ones included.
	if(!begin_door_pry(door))
		return ..()

/mob/living/proc/finish_crawl_pry(datum/weakref/door_ref)
	crawl_pry_timer = null
	var/obj/machinery/door/door = door_ref.resolve()
	if(!door?.density)
		return
	if(!Adjacent(door) || incapacitated() || crawl_fighting() || !door.crawl_force_open())
		crawl_route_until = 0
		crawl_retry_at = world.time + 15 SECONDS

/// Gets someone it's after who just went in. Only those keen to crawl follow: the rest wait for them to come out.
/mob/living/proc/crawl_pursue(mob/living/quarry)
	if(QDELETED(src) || QDELETED(quarry) || npc_crawl != NPC_CRAWL_KEEN || !wants_crawl_route(quarry))
		return
	crawl_route_until = world.time + NPC_CRAWL_ROUTE_TIME
	crawl_loop = WEAKREF(SSmove_manager.jps_move(src, quarry, delay = max(movement_delay, 2), timeout = 30 SECONDS, repath_delay = 1 SECONDS, max_path_length = 40, minimum_distance = 1, simulated_only = FALSE, skip_first = TRUE, priority = MOVEMENT_ABOVE_SPACE_PRIORITY, flags = MOVEMENT_LOOP_IGNORE_GLIDE))

/area/ms13/crawlspace/Entered(atom/movable/arrived, area/old_area)
	. = ..()
	if(!isliving(arrived) || istype(old_area, /area/ms13/crawlspace))
		return
	var/mob/living/entrant = arrived
	entrant.entered_crawlspace()

/area/ms13/crawlspace/Exited(atom/movable/gone, direction)
	. = ..()
	if(isliving(gone))
		var/mob/living/left = gone
		left.left_crawlspace()

/// Anyone chasing it may come in after it, and if it's an NPC someone keeps an eye on it getting out again.
/mob/living/proc/entered_crawlspace()
	start_crawl_watch()
	for(var/mob/living/pursuer in range(9, src))
		if(pursuer != src && pursuer.crawl_target() == src)
			addtimer(CALLBACK(pursuer, TYPE_PROC_REF(/mob/living, crawl_pursue), src), 2 SECONDS)

/mob/living/proc/left_crawlspace()
	if(in_crawlspace())
		return
	crawl_route_until = 0
	crawl_stuck_count = 0
	qdel(crawl_loop?.resolve())
	crawl_loop = null

/mob/living/proc/start_crawl_watch()
	if(!crawl_watching)
		crawl_watching = TRUE
		addtimer(CALLBACK(src, PROC_REF(crawl_watch)), NPC_CRAWL_WATCH_DELAY)

/// Sees an NPC back out of a crawlspace once it has no more reason to be there.
/mob/living/proc/crawl_watch()
	crawl_watching = FALSE
	if(QDELETED(src) || stat == DEAD || client || !in_crawlspace())
		return
	start_crawl_watch()
	if(stat != CONSCIOUS || ms13_asleep || world.time < crawl_route_until || crawl_fighting())
		crawl_stuck_count = 0
		return
	var/turf/way_out = crawl_exit_turf()
	if(!way_out)
		return
	crawl_stuck_count = crawl_last_turf == get_turf(src) ? crawl_stuck_count + 1 : 0
	crawl_last_turf = get_turf(src)
	// ponytail: moves it unseen if nothing else gets it out, say the tunnel filled up behind it. It's out of sight in there.
	if(crawl_stuck_count >= 3)
		forceMove(way_out)
		return
	crawl_loop = WEAKREF(SSmove_manager.jps_move(src, way_out, delay = max(movement_delay, 2), timeout = NPC_CRAWL_WATCH_DELAY, repath_delay = 1 SECONDS, max_path_length = 80, minimum_distance = 0, simulated_only = FALSE, skip_first = TRUE, priority = MOVEMENT_ABOVE_SPACE_PRIORITY, flags = MOVEMENT_LOOP_IGNORE_GLIDE))

/// The nearest open tile just outside a gap.
/mob/living/proc/crawl_exit_turf()
	var/turf/best
	for(var/obj/structure/ms13_crawl_gap/gap as anything in GLOB.ms13_crawl_gaps)
		if(gap.z != z || (locate(/obj/effect/ms13_pocket_mouth) in gap.loc))
			continue
		for(var/direction in GLOB.cardinals)
			var/turf/outside = get_step(gap, direction)
			if(gap.opens_towards(direction) && outside && !outside.density && !istype(outside.loc, /area/ms13/crawlspace) && !(locate(/obj/structure/ms13_crawl_gap/through_wall) in outside) && (!best || get_dist(src, outside) < get_dist(src, best)))
				best = outside
	return best

#ifdef UNIT_TESTS
/datum/unit_test/ms13_crawl_npcs
	name = "MOJAVE SUN: NPCs Crawl Only When It Gets Them Somewhere, And Don't Get Stuck Doing It"
	var/z_level

/// Walks mover to goal on a route of its own, and says whether it got there.
/datum/unit_test/ms13_crawl_npcs/proc/route(mob/living/mover, turf/goal, seconds)
	SSmove_manager.jps_move(mover, goal, delay = 1, repath_delay = 0.5 SECONDS, max_path_length = 60, minimum_distance = 0, simulated_only = FALSE, skip_first = TRUE)
	for(var/tick in 1 to seconds * 2)
		sleep(0.5 SECONDS)
		if(get_turf(mover) == goal)
			break
	SSmove_manager.stop_looping(mover)
	return get_turf(mover) == goal

/datum/unit_test/ms13_crawl_npcs/proc/place(type, x)
	var/mob/living/placed = allocate(type, locate(x, 30, z_level))
	placed.ai_controller?.set_ai_status(AI_STATUS_OFF)
	return placed

/datum/unit_test/ms13_crawl_npcs/Run()
	z_level = SSms13_encounters.add_level("Crawling NPC test")
	for(var/turf/ground in block(locate(15, 25, z_level), locate(45, 36, z_level)))
		ground.ChangeTurf(/turf/closed/indestructible/rock/ms13/drought)
	var/area/crawl_area = GLOB.areas_by_type[/area/ms13/crawlspace] || new /area/ms13/crawlspace(null)
	var/area/open_area = GLOB.areas_by_type[/area/ms13/wayside] || new /area/ms13/wayside(null)
	// Rooms at x 20-23 and x 35-38 with no way between them on foot, joined by a tunnel with a gap at each end.
	for(var/turf/ground in block(locate(20, 30, z_level), locate(38, 30, z_level)))
		ground.ChangeTurf(/turf/open/floor/plating)
		ground.change_area(ground.loc, ground.x >= 24 && ground.x <= 34 ? crawl_area : open_area)
	allocate(/obj/structure/ms13_crawl_gap, locate(24, 30, z_level))
	allocate(/obj/structure/ms13_crawl_gap, locate(34, 30, z_level))
	var/turf/west = locate(21, 30, z_level)
	var/turf/east = locate(37, 30, z_level)
	var/turf/inside = locate(29, 30, z_level)

	// Nothing else to it: no walking there, so it crawls, and is done with crawling once through.
	var/mob/living/basic/ms13/raider/raider = place(/mob/living/basic/ms13/raider, 21)
	if(length(SSpathfinder.jps_pathfind_now(raider, east, max_steps = 60, mintargetdist = 0)))
		Fail("An ordinary search went through a crawl gap.")
	if(!route(raider, east, 30))
		Fail("A raider with no walking route didn't crawl: it got to [raider.x].")
	if(raider.crawl_route_until)
		Fail("A raider kept its crawl route after coming out.")
	// The rooms are one tile wide, so everyone clears out of the way when done with.
	raider.forceMove(locate(38, 30, z_level))

	// Robots stay out, and a failed try doesn't leave them with the way open. So does anything too big.
	var/mob/living/basic/ms13/robot/robot = place(/mob/living/basic/ms13/robot, 21)
	if(route(robot, east, 5) || robot.in_crawlspace() || robot.crawl_route_until)
		Fail("A robot crawled.")
	qdel(robot)
	var/mob/living/simple_animal/hostile/ms13/robot/eyebot/eyebot = allocate(/mob/living/simple_animal/hostile/ms13/robot/eyebot, west)
	if(eyebot.crawl_skill() != NPC_CRAWL_KEEN)
		Fail("An eyebot isn't small and keen enough to go through a gap.")
	qdel(eyebot)
	var/mob/living/basic/ms13/hostile_animal/beast = place(/mob/living/basic/ms13/hostile_animal, 21)
	beast.wildlife_size = 6
	if(beast.crawl_skill())
		Fail("A huge animal would crawl.")
	qdel(beast)
	var/mob/living/simple_animal/hostile/ms13/yaoguai/yaoguai = allocate(/mob/living/simple_animal/hostile/ms13/yaoguai, west)
	var/mob/living/simple_animal/hostile/ms13/radroach/roach = allocate(/mob/living/simple_animal/hostile/ms13/radroach, west)
	if(yaoguai.crawl_skill() || roach.crawl_skill() != NPC_CRAWL_KEEN)
		Fail("A yao guai would crawl, or a radroach wouldn't.")
	qdel(yaoguai)
	qdel(roach)

	// Wandering: never just to be inside, only somewhere it couldn't otherwise go, and only for those keen to.
	var/mob/living/simple_animal/hostile/ms13/terrain_hivemind/footsoldier/wanderer = allocate(/mob/living/simple_animal/hostile/ms13/terrain_hivemind/footsoldier, west, new /datum/ms13_terrain_hivemind/necromorph)
	allocated += wanderer.network
	wanderer.toggle_ai(AI_OFF)
	wanderer.roam_target = inside
	if(wanderer.wants_crawl_route(inside))
		Fail("A wanderer would crawl just to be in a crawlspace.")
	wanderer.roam_target = east
	if(!wanderer.wants_crawl_route(east))
		Fail("A keen wanderer wouldn't crawl somewhere it can't walk to.")
	wanderer.npc_crawl = NPC_CRAWL_RELUCTANT
	if(wanderer.wants_crawl_route(east))
		Fail("A reluctant wanderer would crawl.")
	wanderer.npc_crawl = NPC_CRAWL_KEEN
	// Hive units go through the same search on routes of their own.
	wanderer.network.active = TRUE
	wanderer.terrain_dependent = FALSE
	for(var/second in 1 to 30)
		wanderer.Goto(east, wanderer.move_to_delay, 0, FALSE)
		sleep(1 SECONDS)
		if(get_turf(wanderer) == east)
			break
	if(get_turf(wanderer) != east || wanderer.crawl_route_until)
		Fail("A hive unit didn't crawl on its own route: it got to [wanderer.x].")
	qdel(wanderer)

	// In a fight they stay out, whether they can see the enemy or have just been hurt, even partway to the gap already.
	var/mob/living/basic/ms13/raider/fighter = place(/mob/living/basic/ms13/raider, 23)
	var/mob/living/carbon/human/consistent/enemy = place(/mob/living/carbon/human/consistent, 21)
	fighter.ai_controller.set_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET, enemy)
	if(!fighter.crawl_fighting() || fighter.wants_crawl_route(east))
		Fail("A raider would crawl away in the middle of a fight.")
	fighter.crawl_route_until = world.time + NPC_CRAWL_ROUTE_TIME
	fighter.Move(locate(24, 30, z_level), EAST)
	if(fighter.in_crawlspace())
		Fail("A raider who'd planned to crawl went in anyway when a fight started.")
	fighter.crawl_route_until = 0
	// The enemy can't be seen past a gap, but only those keen to crawl go in after it.
	enemy.forceMove(locate(27, 30, z_level))
	if(fighter.crawl_fighting())
		Fail("A gap didn't break sight of an enemy.")
	fighter.forceMove(locate(20, 30, z_level))
	var/mob/living/basic/ms13/ghoul/ghoul = place(/mob/living/basic/ms13/ghoul, 22)
	ghoul.ai_controller.set_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET, enemy)
	enemy.forceMove(locate(22, 30, z_level))
	enemy.forceMove(inside)
	sleep(2.5 SECONDS)
	for(var/tick in 1 to 40)
		if(ghoul.Adjacent(enemy))
			break
		sleep(0.5 SECONDS)
	if(!ghoul.Adjacent(enemy))
		Fail("A ghoul didn't go in after someone it was chasing: it got to [ghoul.x].")
	if(fighter.in_crawlspace())
		Fail("A raider went in after someone it was chasing.")
	// Fighting in there is fine. It doesn't try to leave mid-fight, and it does once it's over.
	SSmove_manager.stop_looping(ghoul)
	ghoul.crawl_route_until = 0
	ghoul.crawl_watch()
	if(SSmove_manager.processing_on(ghoul, SSmovement))
		Fail("A ghoul tried to leave a crawlspace in the middle of a fight.")
	ghoul.ai_controller.clear_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET)
	for(var/tick in 1 to 50)
		if(!ghoul.in_crawlspace())
			break
		sleep(0.5 SECONDS)
	if(ghoul.in_crawlspace() || ghoul.crawl_route_until)
		Fail("A ghoul with nothing left to do stayed in a crawlspace: it got to [ghoul.x].")
	qdel(ghoul)
	qdel(fighter)
	// All of that with its AI running, which has routes and targets of its own going on.
	var/mob/living/carbon/human/consistent/quarry = place(/mob/living/carbon/human/consistent, 20)
	ghoul = place(/mob/living/basic/ms13/ghoul, 22)
	ghoul.ai_controller.set_ai_status(AI_STATUS_ON)
	ghoul.ai_controller.set_blackboard_key(BB_BASIC_MOB_CURRENT_TARGET, quarry)
	quarry.forceMove(locate(27, 30, z_level))
	for(var/tick in 1 to 60)
		sleep(0.5 SECONDS)
		if(ghoul.in_crawlspace() && ghoul.Adjacent(quarry))
			break
	if(!ghoul.in_crawlspace() || !ghoul.Adjacent(quarry))
		Fail("A ghoul with its AI on didn't go in after someone: it got to [ghoul.x].")
	qdel(ghoul)
	qdel(quarry)

	// Someone human drops to crawl for the tunnel, and gets back up after.
	enemy.forceMove(west)
	var/lay_down = FALSE
	SSmove_manager.jps_move(enemy, east, delay = 1, repath_delay = 0.5 SECONDS, max_path_length = 60, minimum_distance = 0, simulated_only = FALSE, skip_first = TRUE)
	for(var/tick in 1 to 60)
		sleep(0.5 SECONDS)
		lay_down ||= enemy.in_crawlspace() && enemy.body_position == LYING_DOWN
		if(get_turf(enemy) == east)
			break
	SSmove_manager.stop_looping(enemy)
	if(!lay_down || get_turf(enemy) != east)
		Fail("A human NPC didn't crawl through: it got to [enemy.x], lying down in there: [lay_down].")
	sleep(2 SECONDS)
	if(enemy.body_position != STANDING_UP)
		Fail("A human NPC stayed down after coming out of a crawlspace.")
	qdel(enemy)

	// Boxed in somewhere with no route out, it's still got out in the end rather than stuck for good.
	var/mob/living/basic/ms13/raider/boxed = place(/mob/living/basic/ms13/raider, 29)
	boxed.crawl_last_turf = null
	locate(28, 30, z_level):ChangeTurf(/turf/closed/indestructible/rock/ms13/drought)
	locate(30, 30, z_level):ChangeTurf(/turf/closed/indestructible/rock/ms13/drought)
	for(var/attempt in 1 to 4)
		boxed.crawl_watch()
	if(boxed.in_crawlspace())
		Fail("Something boxed in inside a crawlspace was left there.")
	qdel(boxed)
	for(var/x in list(28, 30))
		var/turf/opened = locate(x, 30, z_level)
		opened.ChangeTurf(/turf/open/floor/plating)
		opened.change_area(opened.loc, crawl_area)

	// A door hiding the way in gets forced, by something with hands, and no other door does.
	var/turf/door_turf = locate(23, 30, z_level)
	var/obj/machinery/door/unpowered/ms13/metal/door = allocate(/obj/machinery/door/unpowered/ms13/metal, door_turf)
	door.locked = TRUE
	if(!door.hides_crawlspace())
		Fail("A door by a gap didn't count as hiding a crawlspace.")
	beast = place(/mob/living/basic/ms13/hostile_animal, 21)
	if(beast.crawl_can_pry(door))
		Fail("An animal could force a door.")
	if(route(beast, east, 5) || beast.in_crawlspace())
		Fail("An animal got through a closed door to a crawlspace.")
	if(world.time >= beast.crawl_retry_at)
		Fail("A failed search with gaps open wasn't held off from repeating.")
	qdel(beast)
	raider.forceMove(west)
	if(!route(raider, east, 30) || door.density)
		Fail("A raider didn't force a door to get to a crawlspace: it got to [raider.x].")
	qdel(door)

	// The same place with a way round on foot: no crawling, though the tunnel is far shorter.
	for(var/turf/ground in block(locate(21, 31, z_level), locate(21, 34, z_level)) + block(locate(21, 34, z_level), locate(37, 34, z_level)) + block(locate(37, 31, z_level), locate(37, 34, z_level)))
		ground.ChangeTurf(/turf/open/floor/plating)
		ground.change_area(ground.loc, open_area)
	raider.forceMove(west)
	var/crawled = FALSE
	SSmove_manager.jps_move(raider, east, delay = 1, repath_delay = 0.5 SECONDS, max_path_length = 60, minimum_distance = 0, simulated_only = FALSE, skip_first = TRUE)
	for(var/tick in 1 to 60)
		sleep(0.5 SECONDS)
		crawled ||= raider.in_crawlspace()
		if(get_turf(raider) == east)
			break
	SSmove_manager.stop_looping(raider)
	if(crawled || raider.crawl_route_until || get_turf(raider) != east)
		Fail("A raider with a way round on foot crawled, or didn't get there: it got to [raider.x], crawled: [crawled].")
#endif

#ifdef UNIT_TESTS
/datum/unit_test/ms13_crawl_walls
	name = "MAPPING: Crawling Through A Wall, One Way Through, And The Small Door"

/datum/unit_test/ms13_crawl_walls/Run()
	var/z_level = SSms13_encounters.add_level("Crawl through wall test")
	for(var/turf/ground in block(locate(15, 15, z_level), locate(45, 45, z_level)))
		ground.ChangeTurf(/turf/open/floor/plating)
	var/turf/wall = locate(30, 30, z_level)
	wall.ChangeTurf(/turf/closed/wall/ms13/concrete/cdda/t_concrete_wall)
	var/turf/north = locate(30, 31, z_level)
	var/turf/south = locate(30, 29, z_level)
	var/turf/east = locate(31, 30, z_level)
	var/obj/structure/ms13_crawl_gap/through_wall/gap = allocate(/obj/structure/ms13_crawl_gap/through_wall, wall)
	gap.setDir(NORTH)
	if(!wall.opacity || !iswallturf(wall))
		Fail("A crawlway stopped its wall being a wall.")
	gap.dir = null
	if(!gap.opens_towards(SOUTH) || gap.opens_towards(EAST))
		Fail("A crawlway with its dir cleared didn't go north to south, as the map editor shows it.")
	gap.setDir(NORTH)
	// The hole only shows where a room to the south looks onto a way in.
	if(!gap.icon || gap.icon_state != "through_wall_hole" || !(gap.icon_state in icon_states(gap.icon)))
		Fail("A crawlway opening south onto open floor didn't show its hole.")
	gap.setDir(EAST)
	if(gap.icon)
		Fail("An east to west crawlway showed a hole in the wall's face.")
	gap.setDir(SOUTHEAST)
	if(!gap.icon)
		Fail("A corner opening south onto open floor didn't show its hole.")
	gap.setDir(NORTHEAST)
	if(gap.icon)
		Fail("A corner opening north showed a hole in the wall's face.")
	south.ChangeTurf(/turf/closed/indestructible/rock/ms13/drought)
	gap.setDir(NORTH)
	if(gap.icon)
		Fail("A crawlway with more wall to the south showed a hole.")
	south.ChangeTurf(/turf/open/floor/plating)
	gap.setDir(NORTH)
	var/mob/living/carbon/human/consistent/crawler = allocate(/mob/living/carbon/human/consistent, south)

	// Walls have no air of their own, whatever kind they are.
	var/mob/living/carbon/human/consistent/breather = allocate(/mob/living/carbon/human/consistent, wall)
	breather.breathe(TRUE)
	if(breather.failed_last_breath || wall.return_air().returnPressure() < ONE_ATMOSPHERE * 0.9)
		Fail("Someone couldn't breathe in a crawlway: [wall.return_air().returnPressure()] kPa.")
	qdel(breather)

	crawler.Move(wall, NORTH)
	if(crawler.loc != south)
		Fail("Someone standing walked into a crawlway.")
	crawler.set_resting(TRUE, TRUE, TRUE)
	// North means north and south, and no other way in.
	crawler.forceMove(east)
	sleep(1)
	crawler.Move(wall, WEST)
	if(crawler.loc != east)
		Fail("Someone crawled into a north to south crawlway from the east.")
	crawler.forceMove(south)
	sleep(1)
	crawler.Move(wall, NORTH)
	if(crawler.loc != wall || !gap.crawl_lid || !crawler.in_crawlspace())
		Fail("Someone crawling couldn't get into a crawlway, or wasn't hidden in it.")
	crawler.set_resting(FALSE, TRUE, TRUE)
	sleep(2 SECONDS)
	if(crawler.body_position != LYING_DOWN)
		Fail("Someone stood up inside a wall.")
	crawler.Move(east, EAST)
	if(crawler.loc != wall)
		Fail("Someone crawled out of the side of a north to south crawlway.")
	// Nothing reaches through its sides, either way, but it opens at the ends and the wall is still a wall.
	var/obj/item/on_side = allocate(/obj/item, east)
	var/obj/item/at_end = allocate(/obj/item, north)
	var/mob/living/carbon/human/consistent/beside_wall = allocate(/mob/living/carbon/human/consistent, east)
	if(crawler.Adjacent(on_side) || beside_wall.Adjacent(crawler))
		Fail("Someone reached through the side of a crawlway.")
	if(!crawler.Adjacent(at_end) || !beside_wall.Adjacent(wall))
		Fail("A crawlway stopped someone reaching out of its end, or reaching the wall it's in.")
	qdel(on_side)
	qdel(at_end)
	qdel(beside_wall)
	crawler.Move(north, NORTH)
	if(crawler.loc != north || gap.crawl_lid || crawler.in_crawlspace())
		Fail("Someone couldn't crawl out the far side of a crawlway, or it kept its effects.")
	if(crawler.wants_crawlspace_view())
		Fail("A crawlway on its own zoomed the view.")
	sleep(2 SECONDS)
	if(crawler.body_position != STANDING_UP)
		Fail("Someone stayed down after crawling through a wall.")

	// East means east and west, for crawlers and for routes.
	gap.setDir(EAST)
	var/datum/can_pass_info/pass_info = new(crawler)
	crawler.crawl_route_until = world.time + 10 SECONDS
	if(gap.CanAStarPass(NORTH, pass_info) || !gap.CanAStarPass(EAST, pass_info) || !gap.CanAStarPass(WEST, pass_info))
		Fail("A route went the wrong way through an east to west crawlway.")
	crawler.crawl_route_until = 0
	if(east.LinkBlockedWithAccess(wall, pass_info))
		crawler.crawl_route_until = world.time + 10 SECONDS
		if(east.LinkBlockedWithAccess(wall, pass_info))
			Fail("A route with crawling allowed couldn't enter an east to west crawlway.")
		crawler.crawl_route_until = 0
	else
		Fail("A route with no crawling allowed went into a crawlway.")
	gap.setDir(NORTH)

	// The small door, by itself, on the south edge of its tile: shut, it stops everyone. Open, it stops anyone on foot.
	var/turf/door_turf = locate(35, 30, z_level)
	var/turf/before_door = locate(35, 29, z_level)
	var/obj/machinery/door/airlock/ms13/small/door = allocate(/obj/machinery/door/airlock/ms13/small, door_turf)
	door.autoclose = FALSE
	door.setDir(SOUTH)
	// The other sides of its tile are free, and it isn't in the way of being on the tile, seeing across it or breathing.
	var/turf/after_door = locate(35, 31, z_level)
	crawler.forceMove(after_door)
	sleep(1)
	crawler.Move(door_turf, SOUTH)
	if(crawler.loc != door_turf || door_turf.opacity)
		Fail("A small door got in the way on a side it isn't on.")
	crawler.Move(before_door, SOUTH)
	if(crawler.loc != door_turf)
		Fail("Someone walked out through a shut small door.")
	crawler.Move(locate(36, 30, z_level), EAST)
	if(crawler.loc != locate(36, 30, z_level))
		Fail("A small door stopped someone walking off its tile another way.")
	crawler.forceMove(before_door)
	sleep(1)
	crawler.Move(door_turf, NORTH)
	if(crawler.loc != before_door)
		Fail("Someone walked through a shut small door.")
	door.open(2)
	if(door.density)
		Fail("A small door didn't open.")
	crawler.Move(door_turf, NORTH)
	if(crawler.loc != before_door)
		Fail("Someone walked through an open small door standing up.")
	crawler.set_resting(TRUE, TRUE, TRUE)
	crawler.Move(door_turf, NORTH)
	if(crawler.loc != door_turf)
		Fail("Someone crawling couldn't get through an open small door.")
	crawler.forceMove(before_door)
	crawler.set_resting(FALSE, TRUE, TRUE)
	// Someone on its tile doesn't stop it shutting, and doesn't get crushed.
	var/mob/living/carbon/human/consistent/on_door_tile = allocate(/mob/living/carbon/human/consistent, door_turf)
	door.close(2)
	sleep(2 SECONDS)
	if(!door.density || on_door_tile.getBruteLoss())
		Fail("A small door didn't close with someone on its tile, or hurt them: [door.density], [on_door_tile.getBruteLoss()].")
	qdel(on_door_tile)
	// Each way it can face sits on that edge, and routes are only stopped at that edge.
	door.setDir(NORTH)
	if(door.pixel_y <= 0 || door.pixel_x)
		Fail("A small door facing north isn't on the north edge of its tile.")
	var/datum/can_pass_info/door_info = new(crawler)
	if(door.CanAStarPass(NORTH, door_info) || !door.CanAStarPass(SOUTH, door_info) || !door.CanAStarPass(EAST, door_info))
		Fail("A route was stopped at the wrong edge of a small door's tile.")
	qdel(door)

	// An NPC forces a small door in a crawlway to get through the wall, locked or not, and only there.
	for(var/turf/ground in block(locate(1, 30, z_level), locate(world.maxx, 30, z_level)))
		if(ground != wall)
			ground.ChangeTurf(/turf/closed/indestructible/rock/ms13/drought)
	var/obj/machinery/door/airlock/ms13/small/hatch = allocate(/obj/machinery/door/airlock/ms13/small, wall)
	hatch.autoclose = FALSE
	hatch.locked = TRUE
	var/mob/living/basic/ms13/raider/raider = allocate(/mob/living/basic/ms13/raider, south)
	raider.ai_controller?.set_ai_status(AI_STATUS_OFF)
	SSmove_manager.jps_move(raider, north, delay = 1, repath_delay = 0.5 SECONDS, max_path_length = 60, minimum_distance = 0, simulated_only = FALSE, skip_first = TRUE)
	for(var/tick in 1 to 40)
		sleep(0.5 SECONDS)
		if(get_turf(raider) == north)
			break
	SSmove_manager.stop_looping(raider)
	if(QDELETED(hatch) || get_turf(raider) != north || hatch.density || raider.crawl_route_until)
		Fail("A raider didn't force a small door to get through a wall: it got to [raider.y], door shut: [hatch.density].")
	qdel(hatch)
	qdel(raider)

	// A run of them along inside a wall, around a corner: down from y 44, then west along y 41 and out at x 24.
	for(var/turf/ground in block(locate(25, 39, z_level), locate(35, 43, z_level)))
		ground.ChangeTurf(/turf/closed/indestructible/rock/ms13/drought)
	var/list/turf/run = list()
	for(var/y in 43 to 41 step -1)
		run += locate(30, y, z_level)
	for(var/x in 29 to 25 step -1)
		run += locate(x, 41, z_level)
	for(var/turf/tile as anything in run)
		var/obj/structure/ms13_crawl_gap/through_wall/piece = allocate(/obj/structure/ms13_crawl_gap/through_wall, tile)
		piece.setDir(tile.x == 30 ? (tile.y == 41 ? NORTHWEST : NORTH) : EAST)
	var/obj/structure/ms13_crawl_gap/through_wall/corner = locate() in locate(30, 41, z_level)
	if(!corner.opens_towards(NORTH) || !corner.opens_towards(WEST) || corner.opens_towards(SOUTH) || corner.opens_towards(EAST) || corner.opens_towards(NORTHWEST))
		Fail("A northwest corner didn't join just north and west.")
	crawler.forceMove(locate(30, 44, z_level))
	crawler.set_resting(TRUE, TRUE, TRUE)
	sleep(1)
	for(var/turf/tile as anything in run)
		crawler.Move(tile, get_dir(crawler, tile))
		if(crawler.loc != tile)
			Fail("Someone couldn't crawl along a run of crawlways: stopped before [tile.x],[tile.y].")
			break
		// Wanting up makes no difference until they're out.
		crawler.set_resting(FALSE, TRUE, TRUE)
		if(crawler.body_position != LYING_DOWN || !crawler.wants_crawlspace_view())
			Fail("A run of crawlways at [tile.x],[tile.y] let someone up, or wasn't close like a crawlspace.")
		if(!(locate(/obj/structure/ms13_crawl_gap/through_wall) in crawler.loc) || !HAS_TRAIT(crawler, TRAIT_FLOORED))
			Fail("Someone wasn't held down in a run of crawlways at [tile.x],[tile.y].")
		sleep(1)
		if(tile == corner.loc)
			crawler.Move(locate(31, 41, z_level), EAST)
			crawler.Move(locate(30, 40, z_level), SOUTH)
			if(crawler.loc != tile)
				Fail("Someone crawled out of a corner on a side it doesn't open on.")
	// Along the tunnel, and straight on out of the end, but not to either side of it.
	var/obj/structure/ms13_crawl_gap/through_wall/middle = locate() in locate(27, 41, z_level)
	var/list/seen_in_middle = middle.tunnel_view()
	if(!seen_in_middle.Find(locate(26, 41, z_level)) || !seen_in_middle.Find(locate(28, 41, z_level)) || seen_in_middle.Find(locate(27, 42, z_level)) || seen_in_middle.Find(locate(27, 40, z_level)) || seen_in_middle.Find(locate(25, 41, z_level)))
		Fail("The middle of a tunnel shows the wrong tiles.")
	var/obj/structure/ms13_crawl_gap/through_wall/far_end = locate() in locate(25, 41, z_level)
	var/list/seen_at_end = far_end.tunnel_view()
	if(!seen_at_end.Find(locate(24, 41, z_level)) || !seen_at_end.Find(locate(23, 41, z_level)) || seen_at_end.Find(locate(24, 42, z_level)) || seen_at_end.Find(locate(25, 42, z_level)))
		Fail("The end of a tunnel shows the wrong tiles.")
	// Down the middle the floor it's set to, hiding the hole and any lid, and wall on each side that doesn't open.
	var/list/inside_middle = middle.inside_images()
	var/image/middle_floor = inside_middle[1]
	if(!middle_floor.override || middle_floor.loc != middle.loc || !(initial(middle.floor_type.icon_state) in icon_states(initial(middle.floor_type.icon))))
		Fail("A tunnel's floor isn't drawn from a real sprite in place of the wall.")
	var/list/side_turfs = list()
	for(var/image/piece_image as anything in inside_middle)
		if(piece_image.plane == FULLSCREEN_PLANE)
			side_turfs += piece_image.loc
	if(length(side_turfs) != 2 || !side_turfs.Find(locate(27, 42, z_level)) || !side_turfs.Find(locate(27, 40, z_level)))
		Fail("An east to west tunnel didn't draw wall on its north and south sides only.")
	side_turfs = list()
	for(var/image/piece_image as anything in corner.inside_images())
		if(piece_image.plane == FULLSCREEN_PLANE)
			side_turfs += piece_image.loc
	if(length(side_turfs) != 2 || !side_turfs.Find(locate(31, 41, z_level)) || !side_turfs.Find(locate(30, 40, z_level)))
		Fail("A northwest corner didn't draw wall on its south and east sides only.")
	var/obj/structure/ms13_crawl_gap/through_wall/last_piece = locate() in crawler.loc
	if(last_piece?.crawl_lid?.alpha != 255)
		Fail("Someone in a tunnel could be seen through the wall.")
	var/turf/way_out = locate(24, 41, z_level)
	crawler.Move(way_out, WEST)
	if(crawler.loc != way_out || crawler.wants_crawlspace_view())
		Fail("Someone couldn't leave a run of crawlways, or it kept its effects.")
	sleep(2 SECONDS)
	if(crawler.body_position != STANDING_UP)
		Fail("Someone stayed down after a run of crawlways.")
	// A route goes along it, around the corner, and out the far end only.
	crawler.crawl_route_until = world.time + 10 SECONDS
	var/datum/can_pass_info/run_info = new(crawler)
	if(locate(30, 42, z_level):LinkBlockedWithAccess(corner.loc, run_info) || corner.loc:LinkBlockedWithAccess(locate(29, 41, z_level), run_info))
		Fail("A route couldn't go around a crawlway corner.")
	var/turf/beside_corner = locate(31, 41, z_level)
	beside_corner.ChangeTurf(/turf/open/floor/plating)
	if(!corner.loc:LinkBlockedWithAccess(beside_corner, run_info))
		Fail("A route went out of a crawlway corner the wrong way.")
	beside_corner.ChangeTurf(/turf/closed/indestructible/rock/ms13/drought)
	crawler.crawl_route_until = 0
	crawler.forceMove(locate(27, 41, z_level))
	var/turf/nearest = crawler.crawl_exit_turf()
	crawler.forceMove(way_out)
	if(nearest != way_out && nearest != locate(30, 44, z_level))
		Fail("The way out of a run of crawlways wasn't one of its ends: [nearest?.x],[nearest?.y].")

	// The wall coming down takes the crawlway with it.
	wall.ChangeTurf(/turf/open/floor/plating)
	if(!QDELETED(gap))
		Fail("A crawlway outlived its wall.")
#endif

#undef NPC_CRAWL_NEVER
#undef NPC_CRAWL_RELUCTANT
#undef NPC_CRAWL_KEEN
#undef CRAWL_MOTIVE_NONE
#undef CRAWL_MOTIVE_WANDER
#undef CRAWL_MOTIVE_GOAL
#undef NPC_CRAWL_ROUTE_TIME
#undef NPC_CRAWL_WATCH_DELAY
#undef NPC_CRAWL_GAP_RANGE
