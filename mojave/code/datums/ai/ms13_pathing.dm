/// Sent by a JPS move loop when a search found no way to its target.
#define COMSIG_MOVELOOP_JPS_NO_PATH "ms13_moveloop_jps_no_path"

/datum/move_loop/has_target/jps
	/// Where the mover and its target stood when the last search found no way through. Until one of them moves,
	/// searching again mostly repeats it: a wildlife patrol point behind a wall was searched every 0.5s, in full,
	/// for the ten seconds the animal stood waiting for its job to time out.
	var/turf/no_path_from
	var/turf/no_path_to
	/// A door can open or a wall come down meanwhile, so an unchanged failure is still retried after this.
	var/no_path_until = 0

/datum/move_loop/has_target/jps/recalculate_path()
	if(world.time < no_path_until && no_path_to == get_turf(target) && no_path_from == get_turf(moving))
		return
	var/was_ready = COOLDOWN_FINISHED(src, repath_cooldown)
	. = ..()
	// start() failing synchronously (e.g. target past max_path_length or on another Z-level) never invokes
	// on_finish_pathing(), so trigger the same backoff and fixed-turf cancel here unless we're already on target.
	if(was_ready && !is_pathing && get_turf(moving) != get_turf(target))
		on_finish_pathing(null)

/datum/move_loop/has_target/jps/on_finish_pathing(list/path)
	. = ..()
	if(length(path))
		no_path_until = 0
		return
	no_path_from = get_turf(moving)
	no_path_to = get_turf(target)
	no_path_until = world.time + max(2 SECONDS, repath_delay)
	SEND_SIGNAL(src, COMSIG_MOVELOOP_JPS_NO_PATH)

/datum/ai_movement/jps/start_moving_towards(datum/ai_controller/controller, atom/current_movement_target, min_distance)
	. = ..()
	var/datum/move_loop/loop = controller.pawn.move_packet?.existing_loops[SSai_movement]
	if(loop)
		RegisterSignal(loop, COMSIG_MOVELOOP_JPS_NO_PATH, PROC_REF(no_path), override = TRUE)

/// A fixed spot it can't reach won't come any closer: give the behaviour up now instead of standing through every
/// attempt. A moving target keeps the usual patience, since it may step somewhere reachable.
/datum/ai_movement/jps/proc/no_path(datum/move_loop/has_target/source)
	SIGNAL_HANDLER
	if(!isturf(source.target))
		return
	var/datum/ai_controller/controller = source.extra_info
	controller?.CancelActions()

#undef COMSIG_MOVELOOP_JPS_NO_PATH

#ifdef UNIT_TESTS
/obj/structure/ms13_path_test_wall
	density = TRUE
	anchored = TRUE

/// Both pathfinders prune by their step budget; pruning must never lose a route that fits it.
/datum/unit_test/ms13_path_budgets
	name = "PATHING: Budget Pruning Keeps Every Route That Fits"

/datum/unit_test/ms13_path_budgets/Run()
	var/turf/corner = run_loc_floor_bottom_left
	var/height = run_loc_floor_top_right.y - corner.y + 1
	if(run_loc_floor_top_right.x - corner.x < 4 || height < 4)
		return Fail("The test room is too small.")
	// A wall up column 2, open only along the top row: from (0,1) to (4,1) the way round goes over it.
	for(var/y in 0 to height - 2)
		allocate(/obj/structure/ms13_path_test_wall, locate(corner.x + 2, corner.y + y, corner.z))
	var/turf/start = locate(corner.x, corner.y + 1, corner.z)
	var/turf/goal = locate(corner.x + 4, corner.y + 1, corner.z)
	var/mob/living/carbon/human/consistent/walker = allocate(/mob/living/carbon/human/consistent, start)
	var/shortest = 2 * (height - 2) + 4

	var/list/path = SSpathfinder.astar_pathfind_now(walker, goal, max_steps = shortest, mintargetdist = 0, use_diagonals = FALSE)
	if(length(path) != shortest || path[length(path)] != goal)
		return Fail("A* went [length(path)] steps round the wall, not the [shortest] that fit its budget exactly.")
	if(length(SSpathfinder.astar_pathfind_now(walker, goal, max_steps = shortest - 1, mintargetdist = 0, use_diagonals = FALSE)))
		return Fail("A* returned a route longer than its budget.")

	// JPS counts a diagonal as one move, so over the gap and back down takes at least this many.
	var/fewest_moves = 2 * max(2, height - 2)
	path = SSpathfinder.jps_pathfind_now(walker, goal, fewest_moves + 2, 0)
	if(!length(path) || path[length(path)] != goal)
		return Fail("JPS found no way round the wall within [fewest_moves + 2] moves.")
	if(length(SSpathfinder.jps_pathfind_now(walker, goal, fewest_moves - 1, 0)))
		return Fail("JPS returned a route longer than its budget.")
	path = SSpathfinder.jps_pathfind_now(walker, goal, 0, 0)
	if(!length(path) || path[length(path)] != goal)
		return Fail("JPS with max_steps = 0 (unbounded) failed to find a valid route.")

	allocate(/obj/structure/ms13_path_test_wall, locate(corner.x + 2, corner.y + height - 1, corner.z))
	if(length(SSpathfinder.astar_pathfind_now(walker, goal, max_steps = 30, mintargetdist = 0, use_diagonals = FALSE)) || length(SSpathfinder.jps_pathfind_now(walker, goal, 30, 0)))
		return Fail("A route went through a closed wall.")
#endif
