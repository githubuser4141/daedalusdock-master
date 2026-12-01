// Encounters: a hand-built map, random sections stamped into it, then rolled spawns, on a z-level reused between trips.
// How to make the maps: ENCOUNTERS.md, beside this file.

#define ENCOUNTER_LEVELS_DIR "_maps/ms13_encounters/levels/"
#define ENCOUNTER_SECTIONS_DIR "_maps/ms13_encounters/sections/"
/// BYOND can't remove a z-level, so this is also the most the world ever grows by.
#define ENCOUNTER_MAX_LEVELS 4
/// Stops a section that holds a slot for its own folder from looping forever.
#define ENCOUNTER_MAX_SECTIONS 64
/// How long a level waits with no player in it before it's wiped.
#define ENCOUNTER_IDLE_TIME (3 MINUTES)

/area/ms13/wayside
	name = "Wasteland"
	icon_state = "desert"

/area/ms13/wayside/interior
	name = "Ruin"
	outdoors = FALSE
	area_lighting = AREA_LIGHTING_DYNAMIC

/proc/ms13_encounter_maps(folder)
	. = list()
	for(var/entry in flist(folder))
		if(findtext(entry, ".dmm", -4))
			. += folder + entry

SUBSYSTEM_DEF(ms13_encounters)
	name = "Encounters"
	wait = 30 SECONDS
	// Pockets load here, and light themselves. Before SSlighting's sweep of the world, they'd get lit twice.
	init_order = INIT_ORDER_LIGHTING - 1
	flags = SS_BACKGROUND
	runlevels = RUNLEVEL_GAME | RUNLEVEL_POSTGAME
	var/list/datum/ms13_encounter/encounters = list()
	/// Wiped z-levels waiting for their next trip.
	var/list/free_levels = list()
	var/levels_made = 0
	/// The one encounter being built. Markers initializing in its map hand themselves to it.
	var/datum/ms13_encounter/building
	/// Pocket name = its loaded pocket, or FALSE if it failed to load.
	var/list/pockets = list()
	/// Where the next pocket goes, rows filling up each pocket level in turn.
	var/pocket_z
	var/pocket_x = 0
	var/pocket_y = 0
	var/pocket_row_height = 0

/datum/controller/subsystem/ms13_encounters/Initialize(timeofday)
	connect_pockets()
	return ..()

/datum/controller/subsystem/ms13_encounters/proc/add_level(name)
	var/datum/space_level/level = SSmapping.add_new_zlevel(name, list(ZTRAIT_AWAY = TRUE, ZTRAIT_GRAVITY = TRUE, ZTRAIT_BASETURF = /turf/open/floor/plating/ms13/ground/desert))
	return level.z_value

// Map loads pause, and a wall beside a half loaded section would smooth against objects that haven't initialized.
/datum/controller/subsystem/icon_smooth/fire(resumed)
	if(SSms13_encounters.building)
		return
	return ..()

/datum/controller/subsystem/ms13_encounters/fire(resumed)
	for(var/datum/ms13_encounter/encounter as anything in encounters.Copy())
		if(encounter.occupied())
			encounter.last_occupied = world.time
		else if(world.time - encounter.last_occupied > ENCOUNTER_IDLE_TIME)
			INVOKE_ASYNC(encounter, TYPE_PROC_REF(/datum/ms13_encounter, release))

/// Builds an encounter from a random map in the folder, or from mapfile. Null if there's no room or the map is bad.
/datum/controller/subsystem/ms13_encounters/proc/start(folder, turf/origin, turf/destination, mapfile, obj/structure/ms13_trail/sign/sign)
	UNTIL(!building)
	if(sign?.encounter)
		return sign.encounter
	if(!mapfile)
		var/list/maps = ms13_encounter_maps(ENCOUNTER_LEVELS_DIR + folder + "/")
		if(!length(maps))
			log_mapping("No encounter maps in the [folder] folder.")
			return null
		mapfile = pick(maps)
	if(!length(free_levels) && levels_made >= ENCOUNTER_MAX_LEVELS)
		return null
	var/datum/ms13_encounter/encounter = new(origin, destination, sign)
	building = encounter
	var/built = encounter.build(mapfile)
	building = null
	if(!built)
		encounter.release()
		return null
	encounters += encounter
	if(sign)
		sign.encounter = encounter
	log_game("Encounter [mapfile] built on z[encounter.z], setting out from [AREACOORD(origin)].")
	return encounter

/datum/controller/subsystem/ms13_encounters/proc/encounter_on(z)
	for(var/datum/ms13_encounter/encounter as anything in encounters)
		if(encounter.z == z)
			return encounter

/datum/ms13_encounter
	var/z
	/// The rectangle this encounter dirtied, wall included: min_x, min_y, max_x, max_y.
	var/list/bounds
	/// Where the way back leads.
	var/turf/origin
	/// Where the way onward leads. Without one, it leads back too.
	var/turf/destination
	var/obj/structure/ms13_trail/sign/sign
	var/list/turf/arrivals = list()
	var/list/obj/effect/ms13_encounter/slot/slots = list()
	var/list/obj/effect/ms13_encounter/spawn_point/spawn_points = list()
	var/last_occupied = 0
	var/released = FALSE

/datum/ms13_encounter/New(turf/origin, turf/destination, sign)
	src.origin = origin
	src.destination = destination
	src.sign = sign
	last_occupied = world.time

/// Picks where the map goes, setting our z. Returns its bottom left corner.
/datum/ms13_encounter/proc/claim_space(datum/map_template/template)
	if(length(SSms13_encounters.free_levels))
		z = pop(SSms13_encounters.free_levels)
	else
		SSms13_encounters.levels_made++
		z = SSms13_encounters.add_level("Encounter [SSms13_encounters.levels_made]")
	return locate(round((world.maxx - template.width) / 2) + 1, round((world.maxy - template.height) / 2) + 1, z)

/// Whether the loaded map has what it needs to be used.
/datum/ms13_encounter/proc/usable(mapfile)
	if(length(arrivals))
		return TRUE
	log_mapping("Encounter map [mapfile] has no arrival marker.")
	return FALSE

/datum/ms13_encounter/proc/build(mapfile)
	var/datum/map_template/template = new(mapfile, mapfile)
	// The wall around the map needs a tile each side of it.
	if(!template.width || template.width > world.maxx - 3 || template.height > world.maxy - 3)
		log_mapping("Encounter map [mapfile] is missing or doesn't fit the [world.maxx]x[world.maxy] world.")
		return FALSE
	template.should_place_on_top = FALSE
	var/turf/corner = claim_space(template)
	bounds = list(corner.x - 1, corner.y - 1, corner.x + template.width, corner.y + template.height)
	if(!template.load(corner))
		log_mapping("Encounter map [mapfile] failed to load.")
		return FALSE
	wall_in()
	var/sections = 0
	while(length(slots))
		var/obj/effect/ms13_encounter/slot/slot = popleft(slots)
		if(++sections <= ENCOUNTER_MAX_SECTIONS)
			slot.fill(src)
		else
			log_mapping("Encounter map [mapfile] hit the limit of [ENCOUNTER_MAX_SECTIONS] sections.")
		qdel(slot)
	roll_spawns()
	if(!usable(mapfile))
		return FALSE
	sunlight_outer_walls()
	// Sunlight is only set up by itself for station levels.
	for(var/turf/lit as anything in turfs())
		var/area/lit_area = lit.loc
		if(lit_area.area_lighting == AREA_LIGHTING_STATIC)
			GLOB.SUNLIGHT_QUEUE_WORK += lit
	return TRUE

/datum/ms13_encounter/proc/turfs()
	return block(locate(bounds[1], bounds[2], z), locate(bounds[3], bounds[4], z))

/// Rock around the map, so what's beyond it can't be seen or reached.
/datum/ms13_encounter/proc/wall_in()
	var/turf/corner = locate(bounds[1] + 1, bounds[2] + 1, z)
	var/area/map_area = corner.loc
	for(var/turf/edge as anything in turfs())
		if(edge.x != bounds[1] && edge.x != bounds[3] && edge.y != bounds[2] && edge.y != bounds[4])
			continue
		edge.change_area(edge.loc, map_area)
		edge.ChangeTurf(/turf/closed/indestructible/rock/ms13/drought)

/// Sunlight doesn't show on dynamically lit tiles, so a building's outer wall is pitch black from outside if it's in the
/// building's area. Anything opaque facing open ground goes in that ground's area instead. Inner walls stay dark.
/datum/ms13_encounter/proc/sunlight_outer_walls()
	for(var/turf/wall as anything in turfs())
		var/area/wall_area = wall.loc
		if(wall_area.area_lighting != AREA_LIGHTING_DYNAMIC || !IS_OPAQUE_TURF(wall))
			continue
		for(var/turf/beside as anything in get_adjacent_open_turfs(wall))
			var/area/beside_area = beside.loc
			if(beside_area.outdoors && beside_area.area_lighting == AREA_LIGHTING_STATIC)
				wall.change_area(wall_area, beside_area)
				break

/// Each kind of marker fills its fill fraction of its points, on a random pick of them.
/datum/ms13_encounter/proc/roll_spawns()
	var/list/points_by_type = list()
	for(var/obj/effect/ms13_encounter/spawn_point/point as anything in spawn_points)
		LAZYADD(points_by_type[point.type], point)
	for(var/point_type in points_by_type)
		var/list/points = shuffle(points_by_type[point_type])
		var/obj/effect/ms13_encounter/spawn_point/first = points[1]
		// Rounded at random, so a lone marker with a fill of 0.5 is there half of the time.
		var/count = min(length(points), round(length(points) * first.fill + rand()))
		for(var/i in 1 to count)
			var/obj/effect/ms13_encounter/spawn_point/point = points[i]
			point.fill_point()
	QDEL_LIST(spawn_points)

/datum/ms13_encounter/proc/occupied()
	for(var/mob/living/player as anything in GLOB.alive_player_list)
		var/turf/player_turf = get_turf(player)
		if(player_turf?.z == z)
			return TRUE
	return FALSE

/datum/ms13_encounter/proc/bring_in(mob/living/traveler)
	ms13_move_party(traveler, pick(arrivals))
	to_chat(traveler, span_notice("You leave the trail behind."))

/datum/ms13_encounter/proc/send_out(mob/living/traveler, onward)
	ms13_move_party(traveler, (onward && destination) || origin)

/// Whoever the traveler is dragging comes along, and so does anything buckled to them.
/proc/ms13_move_party(atom/movable/traveler, turf/target)
	traveler.forceMoveWithGroup(target, ZMOVING_LATERAL)
	if(!isliving(traveler))
		return
	var/mob/living/living_traveler = traveler
	for(var/obj/item/hand_item/grab/grab as anything in living_traveler.recursively_get_conga_line())
		grab.affecting.forceMoveWithGroup(target, ZMOVING_LATERAL)

/// Sends anyone left behind home, bodies included, wipes the level and gives it back.
/datum/ms13_encounter/proc/release()
	if(released)
		return
	released = TRUE
	SSms13_encounters.encounters -= src
	if(sign)
		sign.encounter = null
	// A map that couldn't even be read never took a level.
	if(!bounds)
		qdel(src)
		return
	for(var/mob/stranded as anything in GLOB.mob_list)
		var/turf/stranded_turf = get_turf(stranded)
		if(stranded_turf?.z == z && !isobserver(stranded) && (stranded.ckey || stranded.mind))
			stranded.forceMove(origin)
	var/area/empty_area = GLOB.areas_by_type[world.area]
	for(var/turf/wiped as anything in turfs())
		wiped.empty(world.turf, world.turf)
		wiped.change_area(wiped.loc, empty_area)
		CHECK_TICK
	SSms13_encounters.free_levels += z
	qdel(src)

/datum/ms13_encounter/Destroy(force)
	origin = null
	destination = null
	sign = null
	return ..()

// What mappers paint into an encounter map. Unsure where to look? These are all under /obj/effect/ms13_encounter.
/obj/effect/ms13_encounter
	name = "encounter marker"
	icon = 'icons/effects/landmarks_static.dmi'
	icon_state = "x"
	invisibility = INVISIBILITY_ABSTRACT
	anchored = TRUE

/obj/effect/ms13_encounter/Initialize(mapload)
	. = ..()
	var/datum/ms13_encounter/encounter = SSms13_encounters.building
	if(!encounter)
		log_mapping("[type] at [AREACOORD(src)] is only read in encounter maps.")
		return INITIALIZE_HINT_QDEL
	return join(encounter)

/obj/effect/ms13_encounter/proc/join(datum/ms13_encounter/encounter)
	return

/// Where a party appears. With several, each party gets a random one.
/obj/effect/ms13_encounter/arrival
	name = "encounter arrival"
	icon_state = "navigate"

/obj/effect/ms13_encounter/arrival/join(datum/ms13_encounter/encounter)
	encounter.arrivals += get_turf(src)
	return INITIALIZE_HINT_QDEL

/// Stamps a random map from sections/[folder]/ with its bottom left corner here.
/obj/effect/ms13_encounter/slot
	name = "encounter section slot"
	icon_state = "x2"
	/// The folder under _maps/ms13_encounters/sections/ to pick from.
	var/folder
	/// Percent chance of a section at all.
	var/chance = 100

/obj/effect/ms13_encounter/slot/join(datum/ms13_encounter/encounter)
	encounter.slots += src

/obj/effect/ms13_encounter/slot/proc/fill(datum/ms13_encounter/encounter)
	if(!prob(chance))
		return
	var/list/sections = ms13_encounter_maps("[ENCOUNTER_SECTIONS_DIR][folder]/")
	if(!length(sections))
		log_mapping("Encounter slot at [AREACOORD(src)] has no sections in folder [folder].")
		return
	var/datum/map_template/section = new(pick(sections), folder)
	if(x + section.width > encounter.bounds[3] || y + section.height > encounter.bounds[4])
		log_mapping("Encounter section [section.mappath] sticks out of its map at [AREACOORD(src)].")
		return
	section.load(get_turf(src))

/// Spawns one of its table on a random share of the markers of its type. Add a subtype to add a table.
/obj/effect/ms13_encounter/spawn_point
	name = "encounter spawn"
	/// type = weight. Random loot spawners work, so the normal loot tables can be reused here.
	var/list/spawn_table
	/// The share of this marker type's points in a map that get used.
	var/fill = 1

/obj/effect/ms13_encounter/spawn_point/join(datum/ms13_encounter/encounter)
	encounter.spawn_points += src

/obj/effect/ms13_encounter/spawn_point/proc/fill_point()
	var/spawned_type = pick_weight(spawn_table)
	new spawned_type(loc)
	// Closets only took what was on them when they loaded, which was before this.
	var/obj/structure/closet/closet = locate() in loc
	closet?.take_contents()

/obj/effect/ms13_encounter/spawn_point/raider
	name = "raider spawn"
	icon_state = "pest_spawn"
	fill = 0.65
	spawn_table = list(
		/mob/living/basic/ms13/raider = 4,
		/mob/living/basic/ms13/raider/metal = 2,
		/mob/living/basic/ms13/raider/firefighter = 1,
		/mob/living/basic/ms13/raider/tribal = 2,
		/mob/living/basic/ms13/raider/baseball = 2,
		/mob/living/basic/ms13/raider/badlands = 1,
	)

/obj/effect/ms13_encounter/spawn_point/raider_boss
	name = "raider boss spawn"
	icon_state = "snukeop_leader_spawn"
	fill = 0.5
	spawn_table = list(/mob/living/basic/ms13/raider/boss = 1)

/obj/effect/ms13_encounter/spawn_point/ghoul
	name = "ghoul spawn"
	icon_state = "xeno_spawn"
	fill = 0.7
	spawn_table = list(
		/mob/living/basic/ms13/ghoul = 5,
		/mob/living/basic/ms13/ghoul/brown = 3,
		/mob/living/basic/ms13/ghoul/radioactive = 1,
	)

/obj/effect/ms13_encounter/spawn_point/critter
	name = "critter spawn"
	icon_state = "carp_spawn"
	fill = 0.6
	spawn_table = list(
		/mob/living/basic/ms13/hostile_animal/radroach = 4,
		/mob/living/basic/ms13/hostile_animal/molerat = 3,
		/mob/living/basic/ms13/hostile_animal/gecko = 3,
		/mob/living/basic/ms13/hostile_animal/giantant = 1,
	)

/obj/effect/ms13_encounter/spawn_point/loot_junk
	name = "junk loot spawn"
	icon_state = "random_trash"
	fill = 0.7
	spawn_table = list(
		/obj/effect/spawner/random/ms13/crafting/lowrandom = 4,
		/obj/effect/spawner/random/ms13/tools/tool = 2,
		/obj/effect/spawner/random/ms13/crafting/household = 2,
		/obj/effect/spawner/random/ms13/food/trash = 2,
	)

/obj/effect/ms13_encounter/spawn_point/loot_supplies
	name = "supplies loot spawn"
	icon_state = "random_loot"
	fill = 0.6
	spawn_table = list(
		/obj/effect/spawner/random/ms13/medical/lowrandom = 3,
		/obj/effect/spawner/random/ms13/food/random = 3,
		/obj/effect/spawner/random/ms13/drink/alcohol_beer = 1,
		/obj/effect/spawner/random/ms13/currency/drought/lowrandom = 3,
	)

/obj/effect/ms13_encounter/spawn_point/loot_gear
	name = "gear loot spawn"
	icon_state = "secequipment"
	fill = 0.4
	spawn_table = list(
		/obj/effect/spawner/random/ms13/gun/lowrandom = 2,
		/obj/effect/spawner/random/ms13/melee/lowrandom = 3,
		/obj/effect/spawner/random/ms13/clothing/under = 1,
	)

/// Put several of these in out of the way places: only about one in three will have anything in it.
/obj/effect/ms13_encounter/spawn_point/secret_cache
	name = "secret cache spawn"
	icon_state = "loot_site"
	fill = 0.34
	spawn_table = list(
		/obj/effect/spawner/random/ms13/gun/highrandom = 2,
		/obj/effect/spawner/random/ms13/currency/drought/prewar/lowrandom = 2,
		/obj/effect/spawner/random/ms13/medical/lowrandom = 1,
	)

/obj/effect/ms13_encounter/spawn_point/remains
	name = "remains spawn"
	icon_state = "generic_event"
	fill = 0.6
	spawn_table = list(
		/obj/effect/mob_spawn/corpse/human/ms13/nomad = 2,
		/obj/effect/mob_spawn/corpse/human/ms13/wastelander = 2,
		/obj/structure/ms13/skeleton = 3,
		/obj/structure/ms13/bonepile = 1,
	)

// The way in: a marker on the main map, placed in the map editor. Everything using it shares one encounter at a time.
/obj/structure/ms13_trail
	name = "trail marker"
	desc = "A worn path leads off into the wastes, past a pile of rocks somebody once thought was worth stacking."
	icon = 'mojave/icons/structure/departure.dmi'
	icon_state = "location_exit"
	anchored = TRUE
	density = TRUE
	layer = ABOVE_MOB_LAYER
	resistance_flags = INDESTRUCTIBLE | FIRE_PROOF | ACID_PROOF
	var/question = "Follow the trail?"

/obj/structure/ms13_trail/attack_hand(mob/living/user, list/modifiers)
	. = ..()
	if(. || !isliving(user))
		return
	INVOKE_ASYNC(src, PROC_REF(try_travel), user)
	return TRUE

/obj/structure/ms13_trail/proc/try_travel(mob/living/user)
	if(tgui_alert(user, question, name, list("Yes", "No")) != "Yes")
		return
	if(!do_after(user, src, 3 SECONDS))
		return
	travel(user)

/obj/structure/ms13_trail/proc/travel(mob/living/user)
	return

/obj/structure/ms13_trail/sign
	/// The folder under _maps/ms13_encounters/levels/ to pick a map from.
	var/folder = "wasteland"
	/// Set on two signs with each other's route_id to make the encounter the road between them: the way onward leads to the other sign.
	var/route_id
	var/route_to
	var/datum/ms13_encounter/encounter

/obj/structure/ms13_trail/sign/Initialize(mapload)
	. = ..()
	GLOB.ms13_trail_signs += src

/obj/structure/ms13_trail/sign/Destroy()
	GLOB.ms13_trail_signs -= src
	encounter = null
	return ..()

/obj/structure/ms13_trail/sign/travel(mob/living/user)
	var/datum/ms13_encounter/trip = SSms13_encounters.start(folder, get_turf(user), route_destination(), sign = src)
	if(!trip)
		to_chat(user, span_warning("The trail peters out. Best to try again later."))
		return
	trip.bring_in(user)

/obj/structure/ms13_trail/sign/proc/route_destination()
	if(!route_to)
		return null
	for(var/obj/structure/ms13_trail/sign/other as anything in GLOB.ms13_trail_signs)
		if(other.route_id == route_to)
			for(var/turf/beside as anything in get_adjacent_open_turfs(other))
				if(!beside.is_blocked_turf(TRUE))
					return beside
	log_mapping("Trail sign at [AREACOORD(src)] routes to [route_to], which has no open sign.")
	return null

GLOBAL_LIST_EMPTY(ms13_trail_signs)

// The way out. Mapped into encounter levels, with at least one of them.
/obj/structure/ms13_trail/exit
	name = "way back"
	desc = "The way you came."
	question = "Head back the way you came?"
	/// Leads on to the far end of a route rather than back. On a trip with no far end, this leads back too.
	var/onward = FALSE

/obj/structure/ms13_trail/exit/onward
	name = "way onward"
	desc = "The trail carries on from here."
	question = "Carry on along the trail?"
	onward = TRUE

/obj/structure/ms13_trail/exit/travel(mob/living/user)
	var/datum/ms13_encounter/trip = SSms13_encounters.encounter_on(z)
	if(trip)
		trip.send_out(user, onward)
		return
	var/turf/safe_turf = find_safe_turf(zlevels = SSmapping.levels_by_trait(ZTRAIT_STATION))
	if(safe_turf)
		user.forceMove(safe_turf)

/// A way in that doesn't need a mapped sign: reads anywhere, is used up, and the way out comes back to where it was read.
/obj/item/ms13/fluff/trail_map
	name = "hand-drawn map"
	desc = "Somebody's scrawled route to somewhere they thought was worth going. There's a cross at the end of it."
	icon_state = "map"
	var/folder = "wasteland"

/obj/item/ms13/fluff/trail_map/attack_self(mob/user, modifiers)
	. = ..()
	if(. || !isliving(user))
		return
	INVOKE_ASYNC(src, PROC_REF(follow), user)
	return TRUE

/obj/item/ms13/fluff/trail_map/proc/follow(mob/living/user)
	if(tgui_alert(user, "Follow the map?", name, list("Yes", "No")) != "Yes")
		return
	if(!do_after(user, user, 3 SECONDS))
		return
	var/datum/ms13_encounter/trip = SSms13_encounters.start(folder, get_turf(user))
	if(!trip)
		to_chat(user, span_warning("The map doesn't make any sense today. Best to try again later."))
		return
	trip.bring_in(user)
	qdel(src)

/world/AVerbsDebug()
	return ..() + /client/proc/ms13_start_encounter + /client/proc/ms13_toggle_backrooms

/client/proc/ms13_start_encounter()
	set category = "Debug"
	set name = "Start Encounter"
	if(!check_rights(R_DEBUG))
		return
	var/list/maps = list()
	for(var/folder in flist(ENCOUNTER_LEVELS_DIR))
		maps += ms13_encounter_maps(ENCOUNTER_LEVELS_DIR + folder)
	var/mapfile = input(src, "Which encounter map?", "Start Encounter") as null|anything in sort_list(maps)
	if(!mapfile || !isliving(mob))
		return
	var/datum/ms13_encounter/trip = SSms13_encounters.start(null, get_turf(mob), mapfile = mapfile)
	if(!trip)
		to_chat(src, span_warning("That encounter couldn't start: see the mapping log."), confidential = TRUE)
		return
	message_admins("[key_name_admin(src)] started encounter [mapfile] on z[trip.z].")
	log_admin("[key_name(src)] started encounter [mapfile] on z[trip.z].")
	trip.bring_in(mob)

#ifdef UNIT_TESTS
/datum/unit_test/ms13_encounters
	name = "MAPPING: Encounter maps build, fill, empty out and get reused"

/datum/unit_test/ms13_encounters/Run()
	var/list/levels = list()
	for(var/folder in flist(ENCOUNTER_LEVELS_DIR))
		levels += ms13_encounter_maps(ENCOUNTER_LEVELS_DIR + folder)
	if(length(levels) < 2)
		Fail("Expected at least the two stock encounter levels, found [length(levels)].")
	// Sections of a folder share one slot, so they have to share its footprint.
	for(var/folder in flist(ENCOUNTER_SECTIONS_DIR))
		var/datum/map_template/first
		for(var/mapfile in ms13_encounter_maps(ENCOUNTER_SECTIONS_DIR + folder))
			var/datum/map_template/section = new(mapfile)
			first ||= section
			if(section.width != first.width || section.height != first.height)
				Fail("[mapfile] is [section.width]x[section.height], but [first.mappath] is [first.width]x[first.height].")
	var/turf/home = run_loc_floor_bottom_left
	var/used_z
	for(var/mapfile in levels)
		var/datum/ms13_encounter/trip = SSms13_encounters.start(null, home, mapfile = mapfile)
		if(!trip)
			Fail("[mapfile] didn't build.")
			continue
		if(used_z && trip.z != used_z)
			Fail("[mapfile] made a new z-level rather than reusing z[used_z].")
		used_z = trip.z
		check_trip(trip, mapfile, home)
	// Without a sign to reuse, levels are capped, and the cap refuses rather than growing.
	var/list/trips = list()
	while(TRUE)
		var/datum/ms13_encounter/trip = SSms13_encounters.start(null, home, mapfile = levels[1])
		if(!trip)
			break
		trips += trip
		if(length(trips) > ENCOUNTER_MAX_LEVELS)
			Fail("Encounters grew past their cap of [ENCOUNTER_MAX_LEVELS] levels.")
			break
	for(var/datum/ms13_encounter/trip as anything in trips)
		trip.release()
	if(SSms13_encounters.start(null, home, mapfile = "_maps/ms13_encounters/no such map.dmm"))
		Fail("A missing map built an encounter.")
	if(SSms13_encounters.building)
		Fail("A failed build left the builder locked.")
	check_route(home)

/// Two signs routed at each other: a shared trip, where the way back and the way onward lead to different signs.
/datum/unit_test/ms13_encounters/proc/check_route(turf/home)
	var/turf/far_end = locate(home.x + 6, home.y + 6, home.z)
	var/obj/structure/ms13_trail/sign/near_sign = allocate(/obj/structure/ms13_trail/sign, get_step(home, NORTH))
	var/obj/structure/ms13_trail/sign/far_sign = allocate(/obj/structure/ms13_trail/sign, far_end)
	near_sign.route_id = "near"
	near_sign.route_to = "far"
	far_sign.route_id = "far"
	far_sign.route_to = "near"
	var/mob/living/carbon/human/first = allocate(/mob/living/carbon/human/consistent, home)
	var/mob/living/carbon/human/second = allocate(/mob/living/carbon/human/consistent, home)
	near_sign.travel(first)
	var/datum/ms13_encounter/trip = near_sign.encounter
	if(!trip || first.z != trip.z)
		Fail("A trail sign didn't send its traveler to an encounter.")
		return
	near_sign.travel(second)
	if(near_sign.encounter != trip || second.z != trip.z)
		Fail("A second traveler at the same sign didn't join the same trip.")
	var/obj/structure/ms13_trail/exit/onward/onward_exit = allocate(/obj/structure/ms13_trail/exit/onward, first.loc)
	onward_exit.travel(first)
	if(first.z != far_end.z || get_dist(first, far_sign) != 1)
		Fail("The way onward didn't come out beside the far sign: [AREACOORD(first)].")
	var/obj/structure/ms13_trail/exit/back_exit = allocate(/obj/structure/ms13_trail/exit, second.loc)
	back_exit.travel(second)
	if(second.loc != home)
		Fail("The way back didn't lead to where the trip set out from: [AREACOORD(second)].")
	trip.release()
	if(near_sign.encounter)
		Fail("A released trip stayed on its sign, so nobody could set out from it again.")
	near_sign.travel(first)
	if(!near_sign.encounter || first.z != near_sign.encounter.z)
		Fail("A sign couldn't start a new trip after its last one was released.")
	near_sign.encounter?.release()

/datum/unit_test/ms13_encounters/proc/check_trip(datum/ms13_encounter/trip, mapfile, turf/home)
	var/exits = 0
	var/spawned = 0
	for(var/turf/level_turf as anything in trip.turfs())
		for(var/atom/movable/thing as anything in level_turf)
			if(istype(thing, /obj/effect/ms13_encounter))
				Fail("[mapfile] left a [thing.type] behind at [level_turf.x],[level_turf.y].")
			if(istype(thing, /obj/structure/ms13_trail/exit))
				exits++
			if(isliving(thing) || isitem(thing))
				spawned++
	if(!exits)
		Fail("[mapfile] has no way out.")
	if(!spawned)
		Fail("[mapfile] has nothing in it.")
	var/turf/outdoors = locate(trip.bounds[1] + 1, trip.bounds[2] + 1, trip.z)
	var/waited = 0
	while(length(GLOB.SUNLIGHT_QUEUE_WORK) && waited++ < 100)
		sleep(1)
	for(var/turf/level_turf as anything in trip.turfs())
		var/area/level_area = level_turf.loc
		if(level_area.outdoors && !isclosedturf(level_turf))
			outdoors = level_turf
			break
	if(!outdoors.outdoor_effect)
		Fail("[mapfile] never got sunlight at [outdoors.x],[outdoors.y].")
	for(var/turf/edge as anything in trip.turfs())
		if((edge.x == trip.bounds[1] || edge.y == trip.bounds[4]) && !istype(edge, /turf/closed))
			Fail("[mapfile] isn't walled in at [edge.x],[edge.y].")
			break
	for(var/turf/wall as anything in trip.turfs())
		var/area/wall_area = wall.loc
		if(wall_area.area_lighting != AREA_LIGHTING_DYNAMIC || !IS_OPAQUE_TURF(wall))
			continue
		for(var/turf/beside as anything in get_adjacent_open_turfs(wall))
			var/area/beside_area = beside.loc
			if(beside_area.outdoors && beside_area.area_lighting == AREA_LIGHTING_STATIC)
				Fail("[mapfile] left a dark wall facing open ground at [wall.x],[wall.y].")
				break
	var/mob/living/carbon/human/traveler = allocate(/mob/living/carbon/human/consistent, home)
	var/mob/living/carbon/human/dragged = allocate(/mob/living/carbon/human/consistent, get_step(home, EAST))
	traveler.try_make_grab(dragged)
	trip.bring_in(traveler)
	if(traveler.z != trip.z || dragged.z != trip.z)
		Fail("[mapfile] didn't bring the party in.")
	trip.send_out(traveler, onward = TRUE)
	if(traveler.loc != home || dragged.loc != home)
		Fail("[mapfile] didn't send the party home when there's nowhere onward.")
	// Stranded, dead and with a mind: release has to return the body before wiping.
	trip.bring_in(traveler)
	traveler.mind_initialize()
	traveler.death()
	var/z_level = trip.z
	var/list/level_turfs = trip.turfs()
	trip.release()
	if(traveler.z == z_level)
		Fail("[mapfile] wiped a stranded body along with the level.")
	if(!(z_level in SSms13_encounters.free_levels))
		Fail("[mapfile] didn't give its level back.")
	for(var/turf/wiped as anything in level_turfs)
		if(!isspaceturf(wiped))
			Fail("[mapfile] left [wiped.type] at [wiped.x],[wiped.y] after the wipe.")
			break
		// Sunlight recomputes itself on every changed turf, and it's replaced when the level is next loaded.
		for(var/atom/movable/left as anything in wiped)
			if(!istype(left, /atom/movable/outdoor_effect))
				Fail("[mapfile] left [left.type] at [wiped.x],[wiped.y] after the wipe.")
				return
#endif

#undef ENCOUNTER_LEVELS_DIR
#undef ENCOUNTER_SECTIONS_DIR
#undef ENCOUNTER_MAX_LEVELS
#undef ENCOUNTER_MAX_SECTIONS
#undef ENCOUNTER_IDLE_TIME
