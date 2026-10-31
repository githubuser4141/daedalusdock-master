// Pockets: small permanent spaces on a shared z-level, reached by walking or driving through a mouth on the map.
// They load once at round start, only if a map has a mouth leading to them. How to make them: ENCOUNTERS.md.

#define POCKETS_DIR "_maps/ms13_encounters/pockets/"
/// Tiles left between pockets, so that an explosion in one doesn't reach the next.
#define POCKET_SPACING 16

GLOBAL_LIST_EMPTY(ms13_unlinked_pocket_mouths)

/// One tile of a crossing line. Paint a straight line of them across a gap, with dir set to the way you travel to go in.
/obj/effect/ms13_pocket_mouth
	name = "pocket mouth"
	icon = 'icons/effects/landmarks_static.dmi'
	icon_state = "portal_exit"
	invisibility = INVISIBILITY_ABSTRACT
	anchored = TRUE
	/// The pocket's file name in _maps/ms13_encounters/pockets/, without the .dmm.
	var/pocket
	/// For pockets with more than one way in: matches the inside mouth with the same id.
	var/mouth_id = ""
	/// How many tiles of the far side can be seen past the line. 0 for none, as with a crawl gap on the mouth.
	var/view_depth = 7
	/// Where crossing this tile puts you. Null until linked.
	var/turf/target
	/// The way you have to be heading for this tile to take you across.
	var/cross_dir

/obj/effect/ms13_pocket_mouth/Initialize(mapload)
	. = ..()
	var/static/list/connections = list(COMSIG_ATOM_ENTERED = PROC_REF(on_entered))
	AddElement(/datum/element/connect_loc, connections)
	return register()

/obj/effect/ms13_pocket_mouth/proc/register()
	GLOB.ms13_unlinked_pocket_mouths += src

/obj/effect/ms13_pocket_mouth/Destroy()
	GLOB.ms13_unlinked_pocket_mouths -= src
	target = null
	return ..()

/obj/effect/ms13_pocket_mouth/proc/on_entered(datum/source, atom/movable/arrived, atom/old_loc)
	SIGNAL_HANDLER
	if(!target || !isturf(old_loc) || !(get_dir(old_loc, loc) & cross_dir))
		return
	if(arrived.anchored || arrived.currently_z_moving || LAZYLEN(arrived.grabbed_by) || istype(arrived, /atom/movable/mirage_holder) || istype(arrived, /obj/projectile))
		return
	// Whole hulls cross in cross_pocket_mouth(), and riders with them.
	if(locate(/obj/structure/ms13_vehicle_frame) in loc)
		return
	if(isliving(arrived))
		var/mob/living/rider = arrived
		if(rider.buckled)
			return
	if(target.is_blocked_turf(TRUE) || SEND_SIGNAL(arrived, COMSIG_MOVABLE_LATERAL_Z_MOVE) & COMPONENT_BLOCK_MOVEMENT)
		return
	ms13_move_party(arrived, target)

/// The same, inside a pocket's map. Paint it with the same dir and width as the mouth leading here.
/obj/effect/ms13_pocket_mouth/inside
	name = "pocket mouth (inside)"
	icon_state = "tdome_t1"

/obj/effect/ms13_pocket_mouth/inside/register()
	var/datum/ms13_encounter/pocket/pocket = SSms13_encounters.building
	if(!istype(pocket))
		log_mapping("[type] at [AREACOORD(src)] is only read in pocket maps.")
		return INITIALIZE_HINT_QDEL
	pocket.inside += src

/// Links up every waiting mouth, loading the pockets they lead to. A pocket's own mouths join the wait as it loads.
/datum/controller/subsystem/ms13_encounters/proc/connect_pockets()
	while(length(GLOB.ms13_unlinked_pocket_mouths))
		var/list/lines = list()
		for(var/obj/effect/ms13_pocket_mouth/mouth as anything in GLOB.ms13_unlinked_pocket_mouths)
			LAZYADD(lines["[mouth.pocket]|[mouth.mouth_id]"], mouth)
		for(var/line in lines)
			GLOB.ms13_unlinked_pocket_mouths -= lines[line]
			connect_line(lines[line])

/datum/controller/subsystem/ms13_encounters/proc/get_pocket(name)
	if(!isnull(pockets[name]))
		return pockets[name]
	UNTIL(!building)
	var/datum/ms13_encounter/pocket/pocket = new(null, null, null)
	building = pocket
	var/built = pocket.build(POCKETS_DIR + name + ".dmm")
	building = null
	pockets[name] = built ? pocket : FALSE
	return pockets[name]

/// A problem with a set of mouths being one straight, unbroken line across its dir. Null if there's none.
/datum/controller/subsystem/ms13_encounters/proc/line_problem(list/line)
	var/obj/effect/ms13_pocket_mouth/first = line[1]
	var/across_y = first.dir & (NORTH | SOUTH)
	if(!(first.dir in GLOB.cardinals))
		return "its dir isn't north, south, east or west"
	var/lowest = INFINITY
	var/highest = -INFINITY
	for(var/obj/effect/ms13_pocket_mouth/mouth as anything in line)
		if(mouth.dir != first.dir)
			return "its tiles don't share one dir"
		if(mouth.z != first.z || (across_y ? mouth.y != first.y : mouth.x != first.x))
			return "its tiles aren't in a straight line across its dir"
		var/along = across_y ? mouth.x : mouth.y
		lowest = min(lowest, along)
		highest = max(highest, along)
	if(highest - lowest + 1 != length(line))
		return "its tiles have gaps between them"

/// The tile at the low end of a line, which is what lines up between the two sides.
/datum/controller/subsystem/ms13_encounters/proc/line_start(list/line)
	var/obj/effect/ms13_pocket_mouth/start = line[1]
	for(var/obj/effect/ms13_pocket_mouth/mouth as anything in line)
		if(mouth.x + mouth.y < start.x + start.y)
			start = mouth
	return start

/datum/controller/subsystem/ms13_encounters/proc/connect_line(list/outer)
	var/obj/effect/ms13_pocket_mouth/first = outer[1]
	var/datum/ms13_encounter/pocket/pocket = first.pocket && get_pocket(first.pocket)
	if(!pocket)
		log_mapping("Pocket mouth at [AREACOORD(first)] leads to [first.pocket || "nothing"], which didn't load.")
		return
	var/list/inner = list()
	for(var/obj/effect/ms13_pocket_mouth/mouth as anything in pocket.inside)
		if(mouth.mouth_id == first.mouth_id && !mouth.target)
			inner += mouth
	var/problem
	if(!length(inner))
		problem = "the pocket has no free inside mouth with the id \"[first.mouth_id]\""
	else if(length(inner) != length(outer))
		problem = "it's [length(outer)] wide, but the inside mouth is [length(inner)]"
	else
		var/obj/effect/ms13_pocket_mouth/inner_first = inner[1]
		problem = line_problem(outer) || line_problem(inner)
		if(!problem && inner_first.dir != first.dir)
			problem = "its dir doesn't match the inside mouth's: maps can't be turned"
	if(problem)
		log_mapping("Pocket mouth at [AREACOORD(first)] wasn't linked: [problem].")
		return
	var/obj/effect/ms13_pocket_mouth/outer_start = line_start(outer)
	var/turf/entry = get_step(line_start(inner), first.dir)
	// Crossing is one fixed offset, so each tile shows what's really there on the far side.
	var/offset_x = entry.x - outer_start.x
	var/offset_y = entry.y - outer_start.y
	var/turn_back = turn(first.dir, 180)
	for(var/obj/effect/ms13_pocket_mouth/mouth as anything in outer)
		link_mouth(mouth, locate(mouth.x + offset_x, mouth.y + offset_y, entry.z), first.dir)
	for(var/obj/effect/ms13_pocket_mouth/mouth as anything in inner)
		link_mouth(mouth, locate(mouth.x - offset_x, mouth.y - offset_y, first.z), turn_back)

/datum/controller/subsystem/ms13_encounters/proc/link_mouth(obj/effect/ms13_pocket_mouth/mouth, turf/target, direction)
	if(!target)
		log_mapping("Pocket mouth at [AREACOORD(mouth)] has nothing on its far side.")
		return
	mouth.target = target
	mouth.cross_dir = direction
	if(mouth.view_depth > 0)
		var/turf/mouth_turf = mouth.loc
		mouth_turf.AddElement(/datum/element/mirage_border, target, direction, mouth.view_depth)

/// One small permanent map. It stays for the round: nothing ever releases it.
/datum/ms13_encounter/pocket
	var/list/obj/effect/ms13_pocket_mouth/inside = list()

/datum/ms13_encounter/pocket/claim_space(datum/map_template/template)
	var/datum/controller/subsystem/ms13_encounters/manager = SSms13_encounters
	if(manager.pocket_x + template.width + POCKET_SPACING > world.maxx)
		manager.pocket_x = 0
		manager.pocket_y += manager.pocket_row_height + POCKET_SPACING
		manager.pocket_row_height = 0
	if(!manager.pocket_z || manager.pocket_y + template.height + POCKET_SPACING > world.maxy)
		manager.pocket_z = manager.add_level("Pockets")
		manager.pocket_x = 0
		manager.pocket_y = 0
		manager.pocket_row_height = 0
	z = manager.pocket_z
	var/turf/corner = locate(manager.pocket_x + POCKET_SPACING, manager.pocket_y + POCKET_SPACING, z)
	manager.pocket_x += template.width + POCKET_SPACING
	manager.pocket_row_height = max(manager.pocket_row_height, template.height)
	return corner

/datum/ms13_encounter/pocket/usable(mapfile)
	if(length(inside))
		return TRUE
	log_mapping("Pocket map [mapfile] has no inside mouth.")
	return FALSE

/// Null means an ordinary step, FALSE a blocked mouth, TRUE one successful whole-hull crossing.
/datum/ms13_ground_vehicle/proc/cross_pocket_mouth(direction, bypass_cooldown)
	var/obj/effect/ms13_pocket_mouth/mouth
	var/turf/next
	var/min_x = world.maxx
	var/min_y = world.maxy
	var/max_x = 1
	var/max_y = 1
	for(var/obj/structure/ms13_vehicle_frame/frame as anything in frames)
		min_x = min(min_x, frame.x)
		min_y = min(min_y, frame.y)
		max_x = max(max_x, frame.x)
		max_y = max(max_y, frame.y)
		var/turf/frame_next = get_step(frame, direction)
		var/obj/effect/ms13_pocket_mouth/found = locate() in frame_next
		if(found?.target && found.cross_dir == direction)
			mouth = found
			next = frame_next
	if(!mouth)
		return null
	if(!bypass_cooldown && world.time < next_move_time)
		return FALSE
	// Same offset as anyone on foot, plus the hull's length: it lands whole, its back on the arrival line.
	var/turf/one_step = get_step(next, direction)
	var/hull_length = (direction & (NORTH | SOUTH)) ? max_y - min_y + 1 : max_x - min_x + 1
	var/offset_x = mouth.target.x - next.x + (one_step.x - next.x) * hull_length
	var/offset_y = mouth.target.y - next.y + (one_step.y - next.y) * hull_length
	return translate_hull(offset_x, offset_y, mouth.target.z, bypass_cooldown)

#ifdef UNIT_TESTS
/datum/unit_test/ms13_pockets
	name = "MAPPING: Pocket mouths link up and take people and vehicles both ways"

/datum/unit_test/ms13_pockets/Run()
	var/z_level = SSms13_encounters.add_level("Pocket test")
	for(var/turf/ground in block(locate(20, 20, z_level), locate(50, 50, z_level)))
		ground.ChangeTurf(/turf/open/floor/plating)
	// Every stock pocket has to load with a mouth to link to.
	var/obj/effect/ms13_pocket_mouth/inside_first
	for(var/x in 30 to 32)
		var/obj/effect/ms13_pocket_mouth/mouth = allocate(/obj/effect/ms13_pocket_mouth, locate(x, 40, z_level))
		mouth.dir = NORTH
		mouth.pocket = "dry_culvert"
		inside_first ||= mouth
	var/obj/effect/ms13_pocket_mouth/bad_pocket = allocate(/obj/effect/ms13_pocket_mouth, locate(25, 25, z_level))
	bad_pocket.pocket = "no such pocket"
	var/obj/effect/ms13_pocket_mouth/too_narrow = allocate(/obj/effect/ms13_pocket_mouth, locate(25, 30, z_level))
	too_narrow.dir = NORTH
	too_narrow.pocket = "dry_culvert"
	too_narrow.mouth_id = "no such mouth"
	SSms13_encounters.connect_pockets()
	if(length(GLOB.ms13_unlinked_pocket_mouths))
		Fail("Mouths were left waiting after linking.")
	if(bad_pocket.target || too_narrow.target)
		Fail("A mouth linked to something that doesn't exist.")
	var/obj/effect/ms13_pocket_mouth/mouth = inside_first
	if(!mouth.target)
		Fail("The mouth to the dry culvert didn't link. See the mapping log.")
		return
	if(mouth.target.z == z_level || !(locate(/atom/movable/mirage_holder) in mouth.loc))
		Fail("The mouth didn't lead to another level, or can't see across.")
	var/datum/ms13_encounter/pocket/pocket = SSms13_encounters.pockets["dry_culvert"]
	var/obj/effect/ms13_pocket_mouth/inside = pocket.inside[1]
	if(!inside.target || inside.target.z != z_level)
		Fail("The way back out didn't link.")
		return

	var/mob/living/carbon/human/consistent/walker = allocate(/mob/living/carbon/human/consistent, locate(mouth.x, mouth.y - 1, z_level))
	// Along the line isn't across it.
	walker.forceMove(locate(mouth.x - 1, mouth.y, z_level))
	walker.Move(mouth.loc, EAST)
	if(walker.z != z_level)
		Fail("Stepping along a mouth's line took someone across it.")
	walker.forceMove(locate(mouth.x, mouth.y - 1, z_level))
	var/obj/structure/blocker = allocate(/obj/structure, mouth.target)
	blocker.density = TRUE
	walker.Move(mouth.loc, NORTH)
	if(walker.z != z_level)
		Fail("A mouth moved someone onto a blocked tile.")
	qdel(blocker)
	walker.forceMove(locate(mouth.x, mouth.y - 1, z_level))
	walker.Move(mouth.loc, NORTH)
	if(walker.loc != mouth.target)
		Fail("Walking through a mouth came out at [AREACOORD(walker)], not its target.")
	// One step back must be the inside mouth, leading to where the walker came from.
	walker.Move(get_step(walker, SOUTH), SOUTH)
	if(walker.x != mouth.x || walker.y != mouth.y - 1 || walker.z != z_level)
		Fail("Walking back out came out at [AREACOORD(walker)].")

	var/obj/structure/ms13_vehicle_frame/jeep_front/jeep = allocate(/obj/structure/ms13_vehicle_frame/jeep_front, locate(mouth.x + 1, mouth.y - 2, z_level))
	jeep.setDir(NORTH)
	var/datum/ms13_ground_vehicle/vehicle = jeep.vehicle
	var/start_x = jeep.x
	var/obj/item/cargo = allocate(/obj/item, get_turf(vehicle.frames[length(vehicle.frames)]))
	for(var/step in 1 to 3)
		if(jeep.z != z_level)
			break
		vehicle.do_move(NORTH, TRUE)
	if(jeep.z == z_level)
		Fail("A jeep didn't drive through the mouth.")
	for(var/obj/structure/ms13_vehicle_frame/frame as anything in vehicle.frames)
		if(frame.z != jeep.z)
			Fail("A jeep was split between levels.")
	if(cargo.z != jeep.z)
		Fail("A jeep's cargo was left behind.")
	if(jeep.x != start_x + (mouth.target.x - mouth.x))
		Fail("A jeep came out out of line with the gap it went in through.")
	var/inside_z = jeep.z
	for(var/step in 1 to 6)
		if(jeep.z != inside_z)
			break
		vehicle.do_move(SOUTH, TRUE)
	if(jeep.z != z_level)
		Fail("A jeep didn't reverse back out through the mouth.")
	for(var/atom/movable/part as anything in vehicle.get_all_parts())
		qdel(part)
#endif

#undef POCKETS_DIR
#undef POCKET_SPACING
