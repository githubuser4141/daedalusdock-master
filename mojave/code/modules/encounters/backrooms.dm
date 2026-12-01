// Backrooms prototype: a fixed set of cells in empty space on the centcom level, joined by portals in their doorways.
// A cell nobody can reach any more is wiped and rebuilt with a new layout, so you never walk into the same room twice.

/// Each cell's size, counting its outer wall.
#define BACKROOMS_CELL 13
#define BACKROOMS_INNER (BACKROOMS_CELL - 2)
#define BACKROOMS_STRIDE 15
#define BACKROOMS_COLUMNS 5
#define BACKROOMS_ROWS 4
#define BACKROOMS_X 20
#define BACKROOMS_Y 190
#define BACKROOMS_INDEX(i, j) ((i) + (j) * BACKROOMS_CELL + 1)
/// How much of a room goes up each tick. A room takes a few seconds, and can't cause a hitch however busy the server is.
#define BACKROOMS_PIECES_PER_TICK 8

#define LAYOUT_OPEN 0
#define LAYOUT_WALL 1
/// Open, and kept clear of props because it's the way between the doors.
#define LAYOUT_PATH 2

#define CELL_READY 1
#define CELL_IN_USE 2
#define CELL_DIRTY 3
#define CELL_BUILDING 4

GLOBAL_DATUM(ms13_backrooms, /datum/ms13_backrooms)

/area/ms13/backrooms
	name = "Somewhere"
	icon_state = "desert"
	outdoors = FALSE
	has_gravity = STANDARD_GRAVITY
	area_lighting = AREA_LIGHTING_STATIC
	base_lighting_color = COLOR_WHITE
	base_lighting_alpha = 255
	ambient_buzz = 'sound/ambience/shipambience.ogg'
	ambient_buzz_vol = 35
	ambientsounds = null

/turf/open/floor/ms13/backrooms
	name = "damp carpet"
	desc = "It's wet. You'd rather not think about why."
	icon = 'mojave/icons/structure/backrooms.dmi'
	icon_state = "carpet1"
	// Breathable, but nothing here ever needs working out: no air zones to build, and nothing to deplete.
	simulated = FALSE
	temperature = T20C
	footstep = FOOTSTEP_CARPET
	barefootstep = FOOTSTEP_CARPET_BAREFOOT
	clawfootstep = FOOTSTEP_CARPET_BAREFOOT
	heavyfootstep = FOOTSTEP_GENERIC_HEAVY

/// Solid fill between the cells, so nothing but more wall can be seen through a door.
/turf/closed/indestructible/ms13_backrooms_fill
	name = "wallpaper"
	icon = 'mojave/icons/structure/backrooms.dmi'
	icon_state = "wall_top"
	simulated = FALSE

/// An object, not a turf, so rebuilding a room never touches turfs or air.
/obj/structure/ms13_backrooms_wall
	name = "wallpaper"
	desc = "Yellow, and peeling slightly. It goes on for a long way."
	icon = 'mojave/icons/structure/backrooms.dmi'
	icon_state = "wall"
	anchored = TRUE
	density = TRUE
	opacity = TRUE
	resistance_flags = INDESTRUCTIBLE | LAVA_PROOF | FIRE_PROOF | UNACIDABLE | ACID_PROOF

/obj/effect/ms13_backrooms_light
	name = "ceiling light"
	icon = 'mojave/icons/structure/backrooms.dmi'
	icon_state = "light"
	anchored = TRUE
	layer = ABOVE_MOB_LAYER
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

/obj/effect/ms13_pocket_mouth/backrooms
	view_depth = 5

/// Linked by the cells, never by the pocket loader.
/obj/effect/ms13_pocket_mouth/backrooms/register()
	return

/// The room ahead gets its doors before anyone can see it.
/obj/effect/ms13_pocket_mouth/backrooms/on_entered(datum/source, atom/movable/arrived, atom/old_loc)
	if(target && isliving(arrived))
		var/datum/ms13_backrooms/backrooms = GLOB.ms13_backrooms
		var/datum/ms13_backrooms_cell/ahead = backrooms.cell_at(target)
		ahead?.prepare()
	return ..()

/obj/effect/ms13_pocket_mouth/backrooms/proc/unlink()
	var/turf/here = loc
	if(target && view_depth)
		here.RemoveElement(/datum/element/mirage_border)
	target = null
	cross_dir = null

/// Picks a layout: a list of BACKROOMS_CELL squared values, reached with BACKROOMS_INDEX. door_offsets is side -> place along it.
/proc/ms13_backrooms_layout(list/door_offsets)
	var/list/layout = new /list(BACKROOMS_CELL ** 2)
	for(var/j in 0 to BACKROOMS_CELL - 1)
		for(var/i in 0 to BACKROOMS_CELL - 1)
			var/ring = i == 0 || j == 0 || i == BACKROOMS_CELL - 1 || j == BACKROOMS_CELL - 1
			layout[BACKROOMS_INDEX(i, j)] = ring ? LAYOUT_WALL : LAYOUT_OPEN
	var/style = pick_weight(list("empty" = 2, "pillars" = 3, "partitions" = 4, "halls" = 4, "blobs" = 2, "cramped" = 3))
	switch(style)
		if("pillars")
			var/gap = rand(2, 4)
			var/offset = rand(0, gap - 1)
			for(var/j in 1 to BACKROOMS_INNER)
				for(var/i in 1 to BACKROOMS_INNER)
					if((i + offset) % gap == 0 && (j + offset) % gap == 0)
						layout[BACKROOMS_INDEX(i, j)] = LAYOUT_WALL
		if("partitions")
			for(var/wall in 1 to rand(2, 4))
				var/at = rand(2, BACKROOMS_INNER - 1)
				var/vertical = prob(50)
				for(var/along in 1 to BACKROOMS_INNER)
					layout[vertical ? BACKROOMS_INDEX(at, along) : BACKROOMS_INDEX(along, at)] = LAYOUT_WALL
		if("halls")
			for(var/j in 1 to BACKROOMS_INNER)
				for(var/i in 1 to BACKROOMS_INNER)
					layout[BACKROOMS_INDEX(i, j)] = LAYOUT_WALL
		if("blobs")
			for(var/j in 1 to BACKROOMS_INNER)
				for(var/i in 1 to BACKROOMS_INNER)
					if(prob(42))
						layout[BACKROOMS_INDEX(i, j)] = LAYOUT_WALL
		if("cramped")
			var/left = rand(1, 3)
			var/right = rand(BACKROOMS_INNER - 2, BACKROOMS_INNER)
			var/bottom = rand(1, 3)
			var/top = rand(BACKROOMS_INNER - 2, BACKROOMS_INNER)
			for(var/j in 1 to BACKROOMS_INNER)
				for(var/i in 1 to BACKROOMS_INNER)
					if(i < left || i > right || j < bottom || j > top)
						layout[BACKROOMS_INDEX(i, j)] = LAYOUT_WALL
	var/hub_x = rand(4, 8)
	var/hub_y = rand(4, 8)
	layout[BACKROOMS_INDEX(hub_x, hub_y)] = LAYOUT_PATH
	for(var/side in door_offsets)
		var/list/door = ms13_backrooms_door_coords(text2num(side), door_offsets[side])
		layout[BACKROOMS_INDEX(door[1], door[2])] = LAYOUT_PATH
		var/inside_x = clamp(door[1], 1, BACKROOMS_INNER)
		var/inside_y = clamp(door[2], 1, BACKROOMS_INNER)
		layout[BACKROOMS_INDEX(inside_x, inside_y)] = LAYOUT_PATH
		ms13_backrooms_carve(layout, inside_x, inside_y, hub_x, hub_y, style == "halls" && prob(50))
	if(style == "halls")
		for(var/spur in 1 to rand(2, 4))
			ms13_backrooms_carve(layout, hub_x, hub_y, rand(1, BACKROOMS_INNER), rand(1, BACKROOMS_INNER), FALSE)
	return layout

/proc/ms13_backrooms_door_coords(side, offset)
	switch(side)
		if(NORTH)
			return list(offset, BACKROOMS_CELL - 1)
		if(SOUTH)
			return list(offset, 0)
		if(EAST)
			return list(BACKROOMS_CELL - 1, offset)
	return list(0, offset)

/// An L-shaped way between two points, turning at a random corner. Stays inside the outer wall, doors aside.
/proc/ms13_backrooms_carve(list/layout, from_x, from_y, to_x, to_y, wide)
	var/x = from_x
	var/y = from_y
	var/horizontal_first = prob(50)
	for(var/leg in 1 to 2)
		var/horizontal = (leg == 1) == horizontal_first
		while(horizontal ? x != to_x : y != to_y)
			if(horizontal)
				x += SIGN(to_x - x)
			else
				y += SIGN(to_y - y)
			if(x < 1 || y < 1 || x > BACKROOMS_INNER || y > BACKROOMS_INNER)
				continue
			layout[BACKROOMS_INDEX(x, y)] = LAYOUT_PATH
			if(wide)
				var/beside_x = horizontal ? x : min(x + 1, BACKROOMS_INNER)
				var/beside_y = horizontal ? min(y + 1, BACKROOMS_INNER) : y
				layout[BACKROOMS_INDEX(beside_x, beside_y)] = LAYOUT_PATH

/// What a room is built from: taken from around someone on their way in, and filled out from who they are.
/datum/ms13_backrooms_theme
	var/wall_type
	var/floor_type
	var/list/furniture = list()

/datum/ms13_backrooms_theme/New(mob/living/traveler)
	var/list/walls = list()
	var/list/floors = list()
	var/list/pieces = list()
	// ponytail: only sees where they stood on the way in. A longer memory means sampling everyone all round.
	for(var/turf/seen in range(7, traveler))
		if(istype(seen, /turf/closed/wall/ms13))
			walls[seen.type] += 1
		else if(isfloorturf(seen) && !istype(seen, /turf/open/floor/ms13/backrooms))
			floors[seen.type] += 1
		for(var/obj/structure/piece in seen)
			if(piece.heft)
				pieces[piece.type] += 1
	wall_type = ms13_most_common(walls)
	floor_type = ms13_most_common(floors)
	for(var/piece_type in pieces)
		furniture += piece_type
	var/list/kit = ms13_backrooms_faction_kit(traveler.mind?.assigned_role?.type)
	wall_type ||= kit[1]
	floor_type ||= kit[2]
	if(length(furniture) < 2)
		furniture |= kit[3]

/proc/ms13_most_common(list/counts)
	var/highest = 0
	for(var/key in counts)
		if(counts[key] > highest)
			highest = counts[key]
			. = key

/// A wall, a floor and furniture to assume of someone, for when their surroundings don't say. Nulls leave the wallpaper.
/proc/ms13_backrooms_faction_kit(job_type)
	if(ispath(job_type, /datum/job/ms13/bos))
		return list(/turf/closed/wall/ms13/vault, /turf/open/floor/ms13/concrete/industrial, list(/obj/structure/table/ms13/metal, /obj/structure/closet/ms13/metal, /obj/structure/chair/office/ms13, /obj/structure/chair/ms13/metal))
	if(ispath(job_type, /datum/job/ms13/ncr) || ispath(job_type, /datum/job/ms13/town) || ispath(job_type, /datum/job/ms13/town_drought) || ispath(job_type, /datum/job/ms13/ranger))
		return list(/turf/closed/wall/ms13/wood, /turf/open/floor/wood/ms13/common, list(/obj/structure/table/ms13/wood, /obj/structure/chair/ms13/wood, /obj/structure/filingcabinet/ms13, /obj/structure/ms13/storage/bookshelf))
	if(ispath(job_type, /datum/job/ms13/raiders) || ispath(job_type, /datum/job/ms13/legion) || ispath(job_type, /datum/job/ms13/drylander) || ispath(job_type, /datum/job/ms13/goldman))
		return list(/turf/closed/wall/ms13/scrap, /turf/open/floor/ms13/concrete, list(/obj/structure/table/ms13/metal/small, /obj/structure/chair/ms13/metal/broken, /obj/structure/ms13/barrel, /obj/structure/ms13/storage/trashcan))
	return list(null, null, list())

/datum/ms13_backrooms_cell
	var/x
	var/y
	var/z
	var/state = CELL_DIRTY
	/// Everything to delete when this cell is wiped.
	var/list/atom/movable/furnishings = list()
	/// Side -> place along that side.
	var/list/door_offsets = list()
	/// Side -> the wall filling that door while it leads nowhere.
	var/list/obj/structure/ms13_backrooms_wall/plugs = list()
	/// Side -> the door's mouth.
	var/list/obj/effect/ms13_pocket_mouth/backrooms/mouths = list()
	/// Side -> the cell it leads to.
	var/list/datum/ms13_backrooms_cell/links = list()
	/// Null for plain wallpaper.
	var/datum/ms13_backrooms_theme/theme
	var/list/layout
	/// Built knowing somebody was in here to theme it for.
	var/built_for_travelers = FALSE
	var/list/turf/open/wet_floors = list()
	var/placed = 0
	var/batch_start = 0
	/// The most any one tick of building has cost, in milliseconds.
	var/worst_batch_ms = 0

/datum/ms13_backrooms_cell/New(x, y, z)
	src.x = x
	src.y = y
	src.z = z

/datum/ms13_backrooms_cell/proc/tile(i, j)
	return locate(x + i, y + j, z)

/datum/ms13_backrooms_cell/proc/door_turf(side)
	var/list/door = ms13_backrooms_door_coords(side, door_offsets["[side]"])
	return tile(door[1], door[2])

/// The tile you arrive on, coming in through that side's door.
/datum/ms13_backrooms_cell/proc/arrival_turf(side)
	return get_step(door_turf(side), turn(side, 180))

/// Gives this cell's doors somewhere to go. A door stays walled up if no room is ready, rather than building one on the spot.
/datum/ms13_backrooms_cell/proc/prepare()
	state = CELL_IN_USE
	for(var/side_text in door_offsets)
		if(links[side_text])
			continue
		var/side = text2num(side_text)
		var/datum/ms13_backrooms_cell/next = GLOB.ms13_backrooms.ready_cell(turn(side, 180))
		if(next)
			link_to(next, side)

/datum/ms13_backrooms_cell/proc/link_to(datum/ms13_backrooms_cell/next, side)
	var/back = turn(side, 180)
	next.state = CELL_IN_USE
	links["[side]"] = next
	next.links["[back]"] = src
	open_door(side, next.arrival_turf(back))
	next.open_door(back, arrival_turf(side))

/datum/ms13_backrooms_cell/proc/open_door(side, turf/target)
	var/obj/structure/ms13_backrooms_wall/plug = plugs["[side]"]
	furnishings -= plug
	plugs -= "[side]"
	qdel(plug)
	SSms13_encounters.link_mouth(mouths["[side]"], target, side)

/datum/ms13_backrooms_cell/proc/close_door(side)
	var/obj/effect/ms13_pocket_mouth/backrooms/mouth = mouths["[side]"]
	mouth.unlink()
	links -= "[side]"
	if(plugs["[side]"])
		return
	var/list/door = ms13_backrooms_door_coords(side, door_offsets["[side]"])
	plugs["[side]"] = place_wall(door[1], door[2], side == NORTH)

/datum/ms13_backrooms_cell/proc/place_wall(i, j, face, stain_chance = 0, wall_color)
	var/obj/structure/ms13_backrooms_wall/wall = new(tile(i, j))
	if(theme?.wall_type)
		var/turf/closed/wall/ms13/wall_type = theme.wall_type
		var/junction = wall_junction(i, j)
		wall.name = initial(wall_type.name)
		wall.icon = initial(wall_type.icon)
		wall.icon_state = "[initial(wall_type.base_icon_state)]-[junction]"
		if(initial(wall_type.frill_icon))
			wall.add_overlay(get_frill_object(initial(wall_type.frill_icon), junction, pixel_y = 32))
	else
		wall.icon_state = face ? (prob(stain_chance) ? "wall_stain" : "wall") : "wall_top"
		wall.color = wall_color
	furnishings += wall
	return wall

/// Which smoothed wall sprite fits here, going by the layout. Beyond the outer wall counts as more wall.
/datum/ms13_backrooms_cell/proc/wall_junction(i, j)
	. = NONE
	var/north = is_solid(i, j + 1)
	var/south = is_solid(i, j - 1)
	var/east = is_solid(i + 1, j)
	var/west = is_solid(i - 1, j)
	if(north)
		. |= NORTH_JUNCTION
	if(south)
		. |= SOUTH_JUNCTION
	if(east)
		. |= EAST_JUNCTION
	if(west)
		. |= WEST_JUNCTION
	if(north && east && is_solid(i + 1, j + 1))
		. |= NORTHEAST_JUNCTION
	if(south && east && is_solid(i + 1, j - 1))
		. |= SOUTHEAST_JUNCTION
	if(south && west && is_solid(i - 1, j - 1))
		. |= SOUTHWEST_JUNCTION
	if(north && west && is_solid(i - 1, j + 1))
		. |= NORTHWEST_JUNCTION

/datum/ms13_backrooms_cell/proc/is_solid(i, j)
	if(i < 0 || j < 0 || i >= BACKROOMS_CELL || j >= BACKROOMS_CELL)
		return TRUE
	return layout[BACKROOMS_INDEX(i, j)] == LAYOUT_WALL

/// Holds a rebuild to a few pieces a tick. Skipped when nobody can be waiting on it, as on the first build.
/datum/ms13_backrooms_cell/proc/pace(hurry)
	if(hurry || ++placed % BACKROOMS_PIECES_PER_TICK)
		return
	worst_batch_ms = max(worst_batch_ms, TICK_USAGE_TO_MS(batch_start))
	stoplag(1)
	batch_start = TICK_USAGE_REAL

/// Nobody can get here any more: cut it off from its neighbours, ready to be rebuilt.
/datum/ms13_backrooms_cell/proc/release()
	for(var/side_text in links.Copy())
		var/side = text2num(side_text)
		var/datum/ms13_backrooms_cell/neighbour = links[side_text]
		neighbour.close_door(turn(side, 180))
		close_door(side)
	state = CELL_DIRTY

/datum/ms13_backrooms_cell/proc/rebuild(datum/ms13_backrooms_theme/new_theme, hurry = FALSE)
	state = CELL_BUILDING
	batch_start = TICK_USAGE_REAL
	for(var/side_text in mouths)
		var/obj/effect/ms13_pocket_mouth/backrooms/mouth = mouths[side_text]
		mouth.unlink()
	mouths.Cut()
	plugs.Cut()
	links.Cut()
	for(var/turf/open/wet as anything in wet_floors)
		qdel(wet.GetComponent(/datum/component/slippery))
	wet_floors.Cut()
	var/list/old_pieces = furnishings
	furnishings = list()
	for(var/atom/movable/piece as anything in old_pieces)
		qdel(piece)
		pace(hurry)

	theme = new_theme
	built_for_travelers = !isnull(new_theme) || length(GLOB.ms13_backrooms?.themes)
	door_offsets.Cut()
	var/list/sides = shuffle(GLOB.cardinals.Copy())
	for(var/side_index in 1 to rand(2, 4))
		door_offsets["[sides[side_index]]"] = rand(2, BACKROOMS_INNER - 1)
	layout = ms13_backrooms_layout(door_offsets)

	var/mood = pick("clean", "clean", "damp", "damp", "dead")
	var/stain_chance = mood == "clean" ? 5 : 25
	var/wet_chance = mood == "clean" ? 2 : 16
	var/room_color = pick(mood == "dead" ? list("#8C8876", "#6F6B5C") : list("#FFFFFF", "#EFE6C4", "#D9DCAE", "#E6C9A2"))
	var/turf/open/floor/theme_floor = theme?.floor_type
	var/list/edge_tiles = list()
	var/list/path_tiles = list()
	for(var/j in 0 to BACKROOMS_CELL - 1)
		for(var/i in 0 to BACKROOMS_CELL - 1)
			var/turf/open/floor/ms13/backrooms/floor = tile(i, j)
			if(theme_floor)
				floor.icon = initial(theme_floor.icon)
				floor.icon_state = initial(theme_floor.icon_state)
				floor.color = mood == "dead" ? room_color : null
			else
				floor.icon = initial(floor.icon)
				floor.icon_state = prob(wet_chance) ? "carpet_wet" : "carpet[rand(1, 3)]"
				floor.color = room_color
			var/value = layout[BACKROOMS_INDEX(i, j)]
			if(value == LAYOUT_WALL)
				place_wall(i, j, !is_solid(i, j - 1), stain_chance, room_color)
				pace(hurry)
			else if(value == LAYOUT_PATH)
				if(i > 0 && j > 0 && i < BACKROOMS_CELL - 1 && j < BACKROOMS_CELL - 1)
					path_tiles += floor
			else if(is_solid(i + 1, j) || is_solid(i - 1, j) || is_solid(i, j + 1) || is_solid(i, j - 1))
				edge_tiles += floor
		pace(hurry)

	for(var/side_text in door_offsets)
		var/side = text2num(side_text)
		var/list/door = ms13_backrooms_door_coords(side, door_offsets[side_text])
		var/obj/effect/ms13_pocket_mouth/backrooms/mouth = new(tile(door[1], door[2]))
		mouth.dir = side
		mouths[side_text] = mouth
		furnishings += mouth
		plugs[side_text] = place_wall(door[1], door[2], side == NORTH, 0, room_color)
		path_tiles -= arrival_turf(side)

	for(var/j in 2 to BACKROOMS_INNER step 4)
		for(var/i in 2 to BACKROOMS_INNER step 4)
			if(layout[BACKROOMS_INDEX(i, j)] == LAYOUT_WALL)
				continue
			var/obj/effect/ms13_backrooms_light/light = new(tile(i, j))
			if(mood == "dead")
				light.icon_state = prob(75) ? "light_dead" : "light_flicker"
			else if(mood == "damp" && prob(30))
				light.icon_state = pick("light_flicker", "light_dead")
			furnishings += light
			pace(hurry)

	place_furniture(edge_tiles, hurry)
	place_obstacles(path_tiles, mood, hurry)
	worst_batch_ms = max(worst_batch_ms, TICK_USAGE_TO_MS(batch_start))
	state = CELL_READY

/// Against the walls, so it can't get in the way of the doors. Mostly nothing in plain rooms: that's the point of the place.
/datum/ms13_backrooms_cell/proc/place_furniture(list/edge_tiles, hurry)
	var/static/list/plain_props = list(
		/obj/structure/ms13/trash/papers,
		/obj/structure/ms13/trash/cardboard,
		/obj/structure/chair/ms13,
		/obj/structure/table/ms13/metal/small,
	)
	var/list/props = length(theme?.furniture) ? theme.furniture : plain_props
	var/count = props == plain_props ? pick(0, 0, 0, 1, 2) : rand(1, 5)
	for(var/prop in 1 to min(count, length(edge_tiles)))
		var/prop_type = pick(props)
		furnishings += new prop_type(pick_n_take(edge_tiles))
		pace(hurry)

/// Things in the way, to slow someone down: all of them can be crawled under, climbed over or crawled through.
/datum/ms13_backrooms_cell/proc/place_obstacles(list/path_tiles, mood, hurry)
	var/table_type = /obj/structure/table/ms13/wood
	for(var/furniture_type in theme?.furniture)
		if(ispath(furniture_type, /obj/structure/table) && !ispath(furniture_type, /obj/structure/table/ms13/low_wall))
			table_type = furniture_type
			break
	for(var/obstacle in 1 to min(pick(0, 1, 1, 2, 3), length(path_tiles)))
		var/obstacle_type = pick(table_type, table_type, /obj/structure/table/ms13/low_wall/concrete, /obj/structure/ms13_crawl_gap/concrete)
		furnishings += new obstacle_type(pick_n_take(path_tiles))
		pace(hurry)
	// Only on the carpet, where the wet sprite shows it coming. Walking is safe.
	if(mood != "damp" || theme?.floor_type)
		return
	for(var/wet in 1 to min(rand(1, 4), length(path_tiles)))
		var/turf/open/floor/ms13/backrooms/slick = pick_n_take(path_tiles)
		slick.icon_state = "carpet_wet"
		slick.AddComponent(/datum/component/slippery, 40, NO_SLIP_WHEN_WALKING)
		wet_floors += slick

/datum/ms13_backrooms
	var/list/datum/ms13_backrooms_cell/cells = list()
	/// Who's in here, and where to send them back to. Their rooms stay as they are, bodies included.
	var/list/return_turfs = list()
	/// Who's in here -> what their rooms are built from.
	var/list/themes = list()
	var/rebuilding = FALSE

/// Lays the floors down once. Everything after this only touches objects.
/datum/ms13_backrooms/New(rooms_at_start = 6)
	var/z_level = SSmapping.levels_by_trait(ZTRAIT_CENTCOM)[1]
	var/area/backrooms_area = GLOB.areas_by_type[/area/ms13/backrooms] || new /area/ms13/backrooms(null)
	for(var/row in 0 to BACKROOMS_ROWS - 1)
		for(var/column in 0 to BACKROOMS_COLUMNS - 1)
			cells += new /datum/ms13_backrooms_cell(BACKROOMS_X + column * BACKROOMS_STRIDE, BACKROOMS_Y + row * BACKROOMS_STRIDE, z_level)
	var/turf/low_corner = locate(BACKROOMS_X - 1, BACKROOMS_Y - 1, z_level)
	var/turf/high_corner = locate(BACKROOMS_X + BACKROOMS_COLUMNS * BACKROOMS_STRIDE - 2, BACKROOMS_Y + BACKROOMS_ROWS * BACKROOMS_STRIDE - 2, z_level)
	var/list/turf/plot = block(low_corner, high_corner)
	for(var/turf/ground as anything in plot)
		if(!isspaceturf(ground))
			CRASH("The backrooms' spot on the centcom level isn't empty: [ground.type] at [AREACOORD(ground)].")
	for(var/turf/ground as anything in plot)
		var/in_cell = ground.x >= BACKROOMS_X && ground.y >= BACKROOMS_Y && (ground.x - BACKROOMS_X) % BACKROOMS_STRIDE < BACKROOMS_CELL && (ground.y - BACKROOMS_Y) % BACKROOMS_STRIDE < BACKROOMS_CELL
		ground = ground.ChangeTurf(in_cell ? /turf/open/floor/ms13/backrooms : /turf/closed/indestructible/ms13_backrooms_fill)
		ground.change_area(ground.loc, backrooms_area)
		CHECK_TICK
	// Enough to walk into straight away. The rest follow, a few pieces a tick.
	for(var/cell_number in 1 to rooms_at_start)
		var/datum/ms13_backrooms_cell/cell = cells[cell_number]
		cell.rebuild(hurry = TRUE)
	START_PROCESSING(SSprocessing, src)

/datum/ms13_backrooms/proc/cell_at(turf/where)
	if(!where || !length(cells) || where.z != cells[1].z)
		return null
	var/column = FLOOR((where.x - BACKROOMS_X) / BACKROOMS_STRIDE, 1)
	var/row = FLOOR((where.y - BACKROOMS_Y) / BACKROOMS_STRIDE, 1)
	if(column < 0 || row < 0 || column >= BACKROOMS_COLUMNS || row >= BACKROOMS_ROWS)
		return null
	return cells[row * BACKROOMS_COLUMNS + column + 1]

/datum/ms13_backrooms/proc/ready_cell(side)
	for(var/datum/ms13_backrooms_cell/cell as anything in shuffle(cells.Copy()))
		if(cell.state == CELL_READY && cell.door_offsets["[side]"])
			return cell

/// Keeps the rooms people are in and those next to them, and recycles the rest.
/datum/ms13_backrooms/process(delta_time)
	var/list/keep = list()
	for(var/mob/living/traveler as anything in return_turfs)
		var/datum/ms13_backrooms_cell/cell = cell_at(get_turf(traveler))
		if(!cell)
			forget(traveler)
			continue
		cell.prepare()
		keep |= cell
		for(var/side_text in cell.links)
			keep |= cell.links[side_text]
	for(var/datum/ms13_backrooms_cell/cell as anything in cells)
		if(cell.state == CELL_IN_USE && !(cell in keep))
			cell.release()
	if(rebuilding)
		return
	for(var/datum/ms13_backrooms_cell/cell as anything in cells)
		if(cell.state == CELL_DIRTY)
			start_rebuild(cell)
			return
	// Nothing needs doing: bring rooms made before anyone came in up to date.
	if(!length(themes))
		return
	for(var/datum/ms13_backrooms_cell/cell as anything in cells)
		if(cell.state == CELL_READY && !cell.built_for_travelers)
			start_rebuild(cell)
			return

/datum/ms13_backrooms/proc/start_rebuild(datum/ms13_backrooms_cell/cell)
	rebuilding = TRUE
	INVOKE_ASYNC(src, PROC_REF(rebuild_cell), cell)

/datum/ms13_backrooms/proc/rebuild_cell(datum/ms13_backrooms_cell/cell)
	// Some rooms stay plain wallpaper, so it never quite feels like home.
	var/datum/ms13_backrooms_theme/theme
	if(length(themes) && prob(70))
		theme = themes[pick(themes)]
	cell.rebuild(theme)
	rebuilding = FALSE

/datum/ms13_backrooms/proc/forget(mob/living/traveler)
	return_turfs -= traveler
	themes -= traveler

/// Drops someone into a fresh room.
/datum/ms13_backrooms/proc/bring_in(mob/living/traveler)
	for(var/side in shuffle(GLOB.cardinals.Copy()))
		var/datum/ms13_backrooms_cell/cell = ready_cell(side)
		if(!cell)
			continue
		return_turfs[traveler] = get_turf(traveler)
		themes[traveler] = new /datum/ms13_backrooms_theme(traveler)
		cell.prepare()
		traveler.forceMove(cell.arrival_turf(side))
		return TRUE
	return FALSE

/client/proc/ms13_toggle_backrooms()
	set category = "Debug"
	set name = "Enter/Leave Backrooms"
	if(!check_rights(R_DEBUG) || !isliving(mob))
		return
	if(!GLOB.ms13_backrooms)
		to_chat(src, span_notice("Building the backrooms..."), confidential = TRUE)
		GLOB.ms13_backrooms = new
	var/datum/ms13_backrooms/backrooms = GLOB.ms13_backrooms
	if(backrooms.cell_at(get_turf(mob)))
		var/turf/way_home = backrooms.return_turfs[mob]
		backrooms.forget(mob)
		mob.forceMove(way_home || locate(world.maxx / 2, world.maxy / 2, SSmapping.levels_by_trait(ZTRAIT_STATION)[1]))
		return
	if(!backrooms.bring_in(mob))
		to_chat(src, span_warning("No room is ready yet."), confidential = TRUE)
		return
	log_admin("[key_name(src)] entered the backrooms.")

#ifdef UNIT_TESTS
/datum/unit_test/ms13_backrooms
	name = "MAPPING: Backrooms Cells Connect Their Doors, Link Both Ways And Come Back Different"

/datum/unit_test/ms13_backrooms/Run()
	// Whatever a layout rolls, every door reaches every other.
	for(var/attempt in 1 to 300)
		var/list/offsets = list("[NORTH]" = rand(2, 10), "[SOUTH]" = rand(2, 10), "[EAST]" = rand(2, 10), "[WEST]" = rand(2, 10))
		var/list/layout = ms13_backrooms_layout(offsets)
		var/list/first = ms13_backrooms_door_coords(NORTH, offsets["[NORTH]"])
		var/list/seen = list("[BACKROOMS_INDEX(first[1], first[2])]" = TRUE)
		var/list/stack = list(first)
		while(length(stack))
			var/list/at = stack[length(stack)]
			stack.len--
			for(var/direction in GLOB.cardinals)
				var/next_x = at[1] + (direction == EAST ? 1 : (direction == WEST ? -1 : 0))
				var/next_y = at[2] + (direction == NORTH ? 1 : (direction == SOUTH ? -1 : 0))
				if(next_x < 0 || next_y < 0 || next_x >= BACKROOMS_CELL || next_y >= BACKROOMS_CELL)
					continue
				var/index = BACKROOMS_INDEX(next_x, next_y)
				if(layout[index] != LAYOUT_WALL && !seen["[index]"])
					seen["[index]"] = TRUE
					stack[++stack.len] = list(next_x, next_y)
		for(var/side in offsets)
			var/list/door = ms13_backrooms_door_coords(text2num(side), offsets[side])
			if(!seen["[BACKROOMS_INDEX(door[1], door[2])]"])
				Fail("A layout cut its [side] door off.")
				return

	var/start_time = REALTIMEOFDAY
	var/datum/ms13_backrooms/backrooms = new(BACKROOMS_COLUMNS * BACKROOMS_ROWS)
	GLOB.ms13_backrooms = backrooms
	log_world("Backrooms: first build of [length(backrooms.cells)] cells took [(REALTIMEOFDAY - start_time) / 10] seconds.")
	STOP_PROCESSING(SSprocessing, backrooms)
	var/datum/ms13_backrooms_cell/timed = backrooms.cells[1]
	start_time = REALTIMEOFDAY
	for(var/run in 1 to 20)
		timed.rebuild()
	log_world("Backrooms: one rebuild took [(REALTIMEOFDAY - start_time) / 20] deciseconds on average, with [length(timed.furnishings)] objects in the last, and at worst [timed.worst_batch_ms] ms in a tick.")

	// Surroundings come first, then who you are, and either way the sprites have to exist.
	var/mob/living/carbon/human/consistent/local = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	var/turf/test_wall = get_step(run_loc_floor_bottom_left, NORTH)
	var/old_wall_type = test_wall.type
	test_wall.ChangeTurf(/turf/closed/wall/ms13/brick)
	var/obj/structure/table/ms13/wood/nearby_table = allocate(/obj/structure/table/ms13/wood, get_step(run_loc_floor_bottom_left, EAST))
	var/datum/ms13_backrooms_theme/surroundings = new(local)
	if(surroundings.wall_type != /turf/closed/wall/ms13/brick || !(nearby_table.type in surroundings.furniture))
		Fail("A theme ignored what was around someone: wall [surroundings.wall_type], furniture [json_encode(surroundings.furniture)].")
	test_wall.ChangeTurf(old_wall_type)
	for(var/job_type in list(/datum/job/ms13/bos, /datum/job/ms13/ncr, /datum/job/ms13/raiders))
		var/list/kit = ms13_backrooms_faction_kit(job_type)
		var/turf/closed/wall/ms13/kit_wall = kit[1]
		if(!("wall-0" in icon_states(initial(kit_wall.icon))))
			Fail("[job_type]'s wall has no smoothed sprites.")
	var/datum/ms13_backrooms_theme/kit_theme = new(local)
	kit_theme.wall_type = /turf/closed/wall/ms13/vault
	kit_theme.floor_type = /turf/open/floor/ms13/concrete/industrial
	kit_theme.furniture = list(/obj/structure/closet/ms13/metal)
	timed.rebuild(kit_theme, TRUE)
	var/obj/structure/ms13_backrooms_wall/themed_wall = locate() in timed.tile(0, 0)
	var/turf/themed_floor = timed.tile(6, 6)
	if(themed_wall?.icon != initial(/turf/closed/wall/ms13/vault::icon) || !(themed_wall.icon_state in icon_states(themed_wall.icon)) || themed_floor.icon != initial(/turf/open/floor/ms13/concrete/industrial::icon))
		Fail("A themed room wasn't built from its theme: wall [themed_wall?.icon] [themed_wall?.icon_state], floor [themed_floor.icon].")
	timed.rebuild(null, TRUE)

	// Every obstacle can be got past, lying down or by climbing.
	for(var/obstacle_type in list(/obj/structure/table/ms13/wood, /obj/structure/table/ms13/metal/small, /obj/structure/ms13_crawl_gap/concrete))
		var/atom/movable/obstacle = allocate(obstacle_type, get_step(run_loc_floor_bottom_left, NORTHEAST))
		local.forceMove(get_step(obstacle, WEST))
		local.set_resting(TRUE, TRUE, TRUE)
		local.Move(get_turf(obstacle), EAST)
		if(local.loc != obstacle.loc)
			Fail("Someone crawling couldn't get past [obstacle_type].")
		local.forceMove(run_loc_floor_bottom_left)
		qdel(obstacle)
		sleep(1)

	var/mob/living/carbon/human/consistent/walker = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	if(!backrooms.bring_in(walker))
		return Fail("Nobody could be brought into the backrooms.")
	var/datum/ms13_backrooms_cell/room = backrooms.cell_at(get_turf(walker))
	if(!room || room.state != CELL_IN_USE)
		return Fail("Bringing someone in didn't put them in a room in use.")
	var/turf/air_turf = get_turf(walker)
	if(air_turf.simulated || air_turf.zone)
		Fail("The backrooms' floors are being simulated for air.")
	walker.breathe(TRUE)
	if(walker.failed_last_breath)
		Fail("Someone couldn't breathe in the backrooms: [air_turf.return_air().returnPressure()] kPa.")

	var/atom/movable/first_room_piece = room.furnishings[1]
	var/list/visited = list()
	for(var/step_count in 1 to 8)
		visited += room
		var/side_text
		for(var/candidate in room.links)
			side_text = candidate
			if(room.links[candidate] && !(room.links[candidate] in visited))
				break
		if(!side_text)
			return Fail("A room in use had no linked door at step [step_count]: doors [json_encode(room.door_offsets)].")
		var/side = text2num(side_text)
		var/datum/ms13_backrooms_cell/next = room.links[side_text]
		var/turf/door = room.door_turf(side)
		if(door.density || (locate(/obj/structure/ms13_backrooms_wall) in door))
			return Fail("A linked door was still walled up.")
		// Walk the last step, as a player would.
		walker.forceMove(room.arrival_turf(side))
		sleep(1)
		walker.Move(door, side)
		if(get_turf(walker) != next.arrival_turf(turn(side, 180)))
			return Fail("Crossing a door put someone at [AREACOORD(walker)], not in the room it leads to.")
		// And the way back is the room they came from.
		if(next.links["[turn(side, 180)]"] != room)
			return Fail("A door didn't lead back to the room it came from.")
		backrooms.process(1)
		room = next
		sleep(5)

	// Rebuilds go one at a time, a few pieces a tick, so give the queue a chance to clear.
	for(var/turn in 1 to 120)
		if(QDELETED(first_room_piece))
			break
		backrooms.process(1)
		sleep(5)
	if(!QDELETED(first_room_piece))
		Fail("A room left far behind was never rebuilt.")
	if(!backrooms.cell_at(get_turf(walker)))
		Fail("The walker left the backrooms by accident.")
	walker.forceMove(run_loc_floor_bottom_left)
	backrooms.process(1)
	for(var/datum/ms13_backrooms_cell/cell as anything in backrooms.cells)
		if(cell.state == CELL_IN_USE)
			Fail("A room stayed in use with nobody near it.")
			break
#endif

#undef BACKROOMS_CELL
#undef BACKROOMS_INNER
#undef BACKROOMS_STRIDE
#undef BACKROOMS_COLUMNS
#undef BACKROOMS_ROWS
#undef BACKROOMS_X
#undef BACKROOMS_Y
#undef BACKROOMS_INDEX
#undef BACKROOMS_PIECES_PER_TICK
#undef LAYOUT_OPEN
#undef LAYOUT_WALL
#undef LAYOUT_PATH
#undef CELL_READY
#undef CELL_IN_USE
#undef CELL_DIRTY
#undef CELL_BUILDING
