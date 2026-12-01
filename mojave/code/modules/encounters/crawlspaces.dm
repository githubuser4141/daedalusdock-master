// Crawlspaces: spaces too low to stand in. The view closes in, and you can only get in lying down through a gap.
// How to make them: ENCOUNTERS.md.

#define CRAWLSPACE_TRAIT "crawlspace"
/// How far past fitting the window the map is zoomed. The view stays the same size: the map control just crops it, the
/// way a large pixel size setting does. Shrinking the view instead leaves everything sized for 15x15, like the field of
/// vision masks, sticking out of it, and BYOND grows its render bounds to fit them, which shoves the map off centre.
#define CRAWLSPACE_ZOOM 1.5
#define CRAWL_UNDER_TRAIT "crawl_under"
#define CRAWL_WALL_TRAIT "crawl_wall"
/// Both on the plane of fullscreen effects, underneath the effects themselves.
#define TUNNEL_MASK_LAYER 0.1
#define TUNNEL_SIDE_LAYER 0.2

/area/ms13/crawlspace
	name = "Crawlspace"
	outdoors = FALSE
	area_lighting = AREA_LIGHTING_DYNAMIC
	house_power = FALSE
	dissipation_rate = 0.18

/area/ms13/crawlspace/Entered(atom/movable/arrived, area/old_area)
	. = ..()
	if(ishuman(arrived))
		var/mob/living/carbon/human/crawler = arrived
		crawler.update_in_crawlspace()

/area/ms13/crawlspace/Exited(atom/movable/gone, direction)
	. = ..()
	if(ishuman(gone))
		var/mob/living/carbon/human/crawler = gone
		crawler.update_in_crawlspace()

/// Goes by where the mob is now, so stepping from one low space straight into another changes nothing.
/mob/living/carbon/human/proc/update_in_crawlspace()
	var/inside = in_low_space()
	if(inside)
		ADD_TRAIT(src, TRAIT_FLOORED, CRAWLSPACE_TRAIT)
		overlay_fullscreen("crawlspace", /atom/movable/screen/fullscreen/impaired, 2)
	else
		REMOVE_TRAIT(src, TRAIT_FLOORED, CRAWLSPACE_TRAIT)
		clear_fullscreen("crawlspace")
	update_crawlspace_view()

/// In a crawlspace, or a crawlway that's part of a longer way through. One on its own is just a hole to get through.
/mob/living/proc/in_low_space()
	if(istype(get_area(src), /area/ms13/crawlspace))
		return TRUE
	var/obj/structure/ms13_crawl_gap/through_wall/crawlway = locate() in loc
	return crawlway?.part_of_tunnel()

/mob/proc/wants_crawlspace_view()
	return FALSE

/mob/living/carbon/human/wants_crawlspace_view()
	return crawling_under || in_low_space()

/datum/view_data
	var/crawlspace_zoom = FALSE

/// Anything that widens the view, like a scope, sets the map's zoom itself, and this puts the close zoom back after it.
/datum/view_data/resetFormat()
	. = ..()
	if(crawlspace_zoom)
		INVOKE_ASYNC(src, PROC_REF(apply_crawlspace_zoom))

/datum/view_data/proc/apply_crawlspace_zoom()
	var/list/map_size = splittext(winget(chief, "mapwindow.map", "size"), "x")
	if(!chief || !crawlspace_zoom || isZooming() || length(map_size) != 2)
		return
	var/list/tiles = getviewsize(getView())
	winset(chief, "mapwindow.map", "zoom=[crawlspace_zoom_for(text2num(map_size[1]), text2num(map_size[2]), tiles[1], tiles[2])]")

/proc/crawlspace_zoom_for(map_width, map_height, view_width, view_height)
	return min(map_width / (view_width * world.icon_size), map_height / (view_height * world.icon_size)) * CRAWLSPACE_ZOOM

/// Views belong to the client, not the mob, so this also runs on login: a ghost leaving a body keeps its full view.
/mob/proc/update_crawlspace_view()
	// A client's first login comes before it has a view to change.
	if(!client?.view_size)
		return
	var/wanted = wants_crawlspace_view()
	if(wanted == client.view_size.crawlspace_zoom)
		return
	client.view_size.crawlspace_zoom = wanted
	if(wanted)
		INVOKE_ASYNC(client.view_size, TYPE_PROC_REF(/datum/view_data, apply_crawlspace_zoom))
	else
		client.view_size.afterViewChange()
	// The zoom can't be animated, so a quick fade through black covers the jump.
	overlay_fullscreen("crawlspace_fade", /atom/movable/screen/fullscreen/flash/black)
	clear_fullscreen("crawlspace_fade", 0.5 SECONDS)

/mob/Login()
	. = ..()
	if(. && client)
		update_crawlspace_view()
		client.update_tunnel_mask()

/// A way in that's too low to walk through. Paint it on the crawlspace's first tile, or on a pocket mouth to make it crawl-only.
/obj/structure/ms13_crawl_gap
	name = "low gap"
	desc = "A gap in the rock, close to the ground. Somebody could get through it, if they got down on their belly."
	icon = 'mojave/icons/structure/crawl_gap.dmi'
	icon_state = "rock"
	anchored = TRUE
	density = TRUE
	opacity = TRUE
	pass_flags_self = LETPASSTHROW
	resistance_flags = INDESTRUCTIBLE | LAVA_PROOF | FIRE_PROOF | UNACIDABLE | ACID_PROOF
	/// The biggest thing that fits through, worn or in hand. WEIGHT_CLASS_NORMAL makes it too tight for backpacks and rifles.
	var/max_gear = WEIGHT_CLASS_BULKY
	COOLDOWN_DECLARE(hint_cooldown)

/obj/structure/ms13_crawl_gap/concrete
	name = "broken vent"
	desc = "A low square hole, where a vent cover used to be. You'd have to crawl."
	icon_state = "concrete"

/// Whether this gap can be crossed heading that way.
/obj/structure/ms13_crawl_gap/proc/opens_towards(direction)
	return TRUE

/obj/structure/ms13_crawl_gap/CanAllowThrough(atom/movable/mover, border_dir)
	. = ..()
	if(. || !isliving(mover))
		return
	var/mob/living/crawler = mover
	return crawler.can_crawl_past(loc, max_gear)

/// Whether this mob gets past something low on where, carrying no more than max_gear.
/mob/living/proc/can_crawl_past(turf/where, max_gear)
	if(mob_size <= MOB_SIZE_SMALL)
		return TRUE
	// An NPC on a crawl route goes straight in, and drops to crawl once it's inside. Not with a fight going on, though.
	if(may_crawl_through(where, max_gear) && (in_crawlspace() || !crawl_fighting()))
		return TRUE
	if(body_position != LYING_DOWN || buckled)
		return FALSE
	// Never a way to get stuck: whatever you picked up in there, you can always drag it back out.
	return in_crawlspace() || !crawl_blocker(max_gear)

/// What's stopping this mob fitting somewhere low, if anything.
/mob/living/proc/crawl_blocker(max_gear)
	for(var/obj/item/gear as anything in get_equipped_items(TRUE) + held_items)
		if(gear && (gear.w_class > max_gear || istype(gear, /obj/item/clothing/suit/space/hardsuit/ms13/power_armor)))
			return gear

/obj/structure/ms13_crawl_gap/BumpedBy(atom/movable/bumped_atom)
	. = ..()
	if(!isliving(bumped_atom) || !COOLDOWN_FINISHED(src, hint_cooldown))
		return
	COOLDOWN_START(src, hint_cooldown, 3 SECONDS)
	var/mob/living/crawler = bumped_atom
	if(crawler.body_position != LYING_DOWN)
		to_chat(crawler, span_notice("[src] is too low. You'd have to get down and crawl."))
		return
	var/obj/item/gear = crawler.crawl_blocker(max_gear)
	if(gear)
		to_chat(crawler, span_warning("[gear] won't fit through [src]."))

/// A crawlspace inside a wall. Paint it on a wall, and the wall stays as it is apart from letting crawlers through. Its dir
/// sets the way through: north or south goes north to south, east or west goes east to west, and a diagonal is a corner
/// joining those two sides, so northwest joins north and west.
/obj/structure/ms13_crawl_gap/through_wall
	name = "crawlway"
	desc = "A low hole right through the wall. Somebody could get through it, if they got down on their belly."
	icon_state = "through_wall"
	/// The floor someone inside sees in place of the wall. Any floor type will do.
	var/turf/open/floor/floor_type = /turf/open/floor/ms13/concrete

/obj/structure/ms13_crawl_gap/through_wall/Initialize(mapload)
	. = ..()
	var/static/list/loc_connections = list(
		COMSIG_ATOM_ENTERED = PROC_REF(on_entered),
		COMSIG_ATOM_EXITED = PROC_REF(on_exited),
		COMSIG_ATOM_EXIT = PROC_REF(on_exit),
	)
	AddElement(/datum/element/connect_loc, loc_connections)
	// This gap decides who gets onto the tile. Everything else about the wall carries on: sight, air, how it looks.
	var/turf/wall = loc
	wall.set_density(FALSE)
	// ponytail: each tile keeps its own air, so gas and smoke don't travel the tunnel. Fine until something needs them to.
	wall.initial_gas = OPENTURF_DEFAULT_ATMOS
	wall.temperature = T20C
	wall.make_air()
	RegisterSignal(wall, COMSIG_TURF_CHANGE, PROC_REF(wall_gone))
	update_hole()

/obj/structure/ms13_crawl_gap/through_wall/setDir(newdir)
	. = ..()
	update_hole()

/// Its sprite in the map editor shows the way through. In game there's only something to see if a room looks onto a way in:
/// walls are seen from the south, so that's a hole in the wall's face, and everywhere else the wall gives nothing away.
/obj/structure/ms13_crawl_gap/through_wall/proc/update_hole()
	var/turf/south = get_step(src, SOUTH)
	icon_state = "through_wall_hole"
	icon = (opens_towards(SOUTH) && south && !isclosedturf(south)) ? initial(icon) : null

/obj/structure/ms13_crawl_gap/through_wall/Destroy()
	var/turf/wall = loc
	for(var/mob/living/carbon/human/crawler in wall)
		REMOVE_TRAIT(crawler, TRAIT_FLOORED, CRAWL_WALL_TRAIT)
	for(var/mob/living/crawler in wall)
		crawler.client?.clear_tunnel_mask()
	wall?.set_density(initial(wall.density))
	return ..()

/obj/structure/ms13_crawl_gap/through_wall/proc/wall_gone(datum/source)
	SIGNAL_HANDLER
	qdel(src)

/obj/structure/ms13_crawl_gap/through_wall/opens_towards(direction)
	// A map can clear dir altogether, which the map editor shows as the default, south.
	var/way = dir || SOUTH
	var/sides = ISDIAGONALDIR(way) ? way : ((way & (NORTH|SOUTH)) ? (NORTH|SOUTH) : (EAST|WEST))
	// One side at a time: a corner isn't a way through diagonally.
	return !direction || (!ISDIAGONALDIR(direction) && (direction & sides))

/// What someone inside can see: the tiles it opens on, and straight on out of an end. A tile doesn't block sight from
/// inside itself, and opacity can't be one-sided, so the wall alone would show them the rooms to each side.
/obj/structure/ms13_crawl_gap/through_wall/proc/tunnel_view()
	. = list(loc)
	for(var/direction in GLOB.cardinals)
		if(!opens_towards(direction))
			continue
		var/turf/ahead = get_step(src, direction)
		for(var/tile in 1 to 4)
			if(!ahead)
				break
			. += ahead
			if(ahead.opacity || (locate(/obj/structure/ms13_crawl_gap) in ahead))
				break
			ahead = get_step(ahead, direction)

/// What this piece looks like to someone in the tunnel: its floor down the middle, and wall down the sides that don't open.
/obj/structure/ms13_crawl_gap/through_wall/proc/inside_images()
	. = list()
	var/turf/wall = loc
	var/image/floor = image(initial(floor_type.icon), wall, initial(floor_type.icon_state))
	floor.override = TRUE
	floor.plane = wall.plane
	floor.layer = wall.layer
	. += floor
	// The hole's sprite and the lid are for those looking from outside. An override with nothing in it hides them.
	for(var/atom/hidden as anything in list(src, crawl_lid))
		if(hidden)
			var/image/nothing = image(null, hidden)
			nothing.override = TRUE
			. += nothing
	for(var/direction in GLOB.cardinals)
		var/turf/beside = get_step(src, direction)
		if(!beside || opens_towards(direction))
			continue
		// Over whatever is really there, which may well be someone's room. Dimmed, since it's above the lighting.
		var/turf/looks_like = isclosedturf(beside) ? beside : wall
		var/image/side = image(null, beside)
		side.appearance = looks_like.appearance
		side.loc = beside
		side.plane = FULLSCREEN_PLANE
		side.layer = TUNNEL_SIDE_LAYER
		side.color = "#808080"
		side.appearance_flags = RESET_COLOR|RESET_ALPHA|RESET_TRANSFORM
		side.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
		. += side

/// Someone's lid has come or gone: those in the tunnel nearby need it hidden, or no longer hidden.
/obj/structure/ms13_crawl_gap/through_wall/proc/refresh_tunnel_views()
	for(var/mob/living/nearby in range(4, src))
		nearby.client?.update_tunnel_mask()

/client
	var/list/image/tunnel_mask
	var/list/image/tunnel_inside

/// Blacks out everything a crawler in a tunnel of crawlways shouldn't be able to see, for this client only.
/client/proc/update_tunnel_mask()
	var/turf/here = mob?.loc
	var/obj/structure/ms13_crawl_gap/through_wall/crawlway = (isliving(mob) && isturf(here)) ? (locate() in here) : null
	if(!crawlway?.part_of_tunnel())
		clear_tunnel_mask()
		return
	var/list/view_size = getviewsize(view)
	var/radius = CEILING(max(view_size[1], view_size[2]) / 2, 1) + 1
	if(!tunnel_mask)
		tunnel_mask = list()
		for(var/tile in 1 to (radius * 2 + 1) ** 2)
			var/image/mask = image('icons/effects/alphacolors.dmi', null, "")
			mask.color = COLOR_BLACK
			mask.plane = FULLSCREEN_PLANE
			mask.layer = TUNNEL_MASK_LAYER
			mask.appearance_flags = RESET_COLOR|RESET_ALPHA|RESET_TRANSFORM
			mask.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
			tunnel_mask += mask
		images += tunnel_mask
	var/list/shown = crawlway.tunnel_view()
	var/index = 0
	for(var/turf/tile in block(locate(max(here.x - radius, 1), max(here.y - radius, 1), here.z), locate(min(here.x + radius, world.maxx), min(here.y + radius, world.maxy), here.z)))
		var/image/mask = tunnel_mask[++index]
		mask.loc = (tile in shown) ? null : tile
	// Near the map edge there are fewer tiles than masks.
	while(index < length(tunnel_mask))
		var/image/mask = tunnel_mask[++index]
		mask.loc = null
	if(tunnel_inside)
		images -= tunnel_inside
	tunnel_inside = list()
	for(var/turf/tile as anything in shown)
		var/obj/structure/ms13_crawl_gap/through_wall/piece = locate() in tile
		if(piece)
			tunnel_inside += piece.inside_images()
	images += tunnel_inside

/client/proc/clear_tunnel_mask()
	if(tunnel_mask)
		images -= tunnel_mask
		tunnel_mask = null
	if(tunnel_inside)
		images -= tunnel_inside
		tunnel_inside = null

/// Nobody reaches across the sides of a crawlway, either way, though the wall itself can still be reached.
/turf/closed/ClickCross(target_dir, border_only, atom/target, atom/movable/mover)
	var/obj/structure/ms13_crawl_gap/through_wall/crawlway = locate() in src
	if(crawlway && target != src && !crawlway.opens_towards(target_dir))
		return FALSE
	return ..()

/obj/structure/ms13_crawl_gap/through_wall/proc/part_of_tunnel()
	for(var/direction in GLOB.cardinals)
		var/turf/beside = get_step(src, direction)
		if(beside && opens_towards(direction) && (istype(beside.loc, /area/ms13/crawlspace) || (locate(/obj/structure/ms13_crawl_gap/through_wall) in beside)))
			return TRUE
	return FALSE

/obj/structure/ms13_crawl_gap/through_wall/CanAllowThrough(atom/movable/mover, border_dir)
	return opens_towards(border_dir) && ..()

/obj/structure/ms13_crawl_gap/through_wall/CanAStarPass(to_dir, datum/can_pass_info/pass_info)
	return opens_towards(to_dir) && ..()

/obj/structure/ms13_crawl_gap/through_wall/proc/on_exit(datum/source, atom/movable/leaving, direction)
	SIGNAL_HANDLER
	if(leaving != src && !opens_towards(direction))
		leaving.Bump(src)
		return COMPONENT_ATOM_BLOCK_EXIT

/obj/structure/ms13_crawl_gap/through_wall/proc/on_entered(datum/source, atom/movable/arrived, atom/old_loc, list/atom/old_locs)
	SIGNAL_HANDLER
	if(!isliving(arrived))
		return
	var/mob/living/crawler = arrived
	crawler.entered_crawlspace()
	if(ishuman(crawler))
		var/mob/living/carbon/human/person = crawler
		ADD_TRAIT(person, TRAIT_FLOORED, CRAWL_WALL_TRAIT)
		person.update_in_crawlspace()
	// Drawn over them, so they're in the wall rather than on top of it.
	if(!crawl_lid)
		crawl_lid = new(loc, loc)
		crawl_lid.alpha = 255
	refresh_tunnel_views()

/obj/structure/ms13_crawl_gap/through_wall/proc/on_exited(datum/source, atom/movable/gone, direction)
	SIGNAL_HANDLER
	if(!isliving(gone))
		return
	var/mob/living/crawler = gone
	if(ishuman(crawler))
		var/mob/living/carbon/human/person = crawler
		if(!(locate(/obj/structure/ms13_crawl_gap/through_wall) in person.loc))
			REMOVE_TRAIT(person, TRAIT_FLOORED, CRAWL_WALL_TRAIT)
		person.update_in_crawlspace()
	crawler.left_crawlspace()
	crawler.client?.update_tunnel_mask()
	if(!(locate(/mob/living) in loc))
		QDEL_NULL(crawl_lid)
		refresh_tunnel_views()

/// A hatch for a crawlspace: the mechanical door at half the height, so you have to crawl through it even when it's open.
/// It sits on the edge of its tile that its dir points at, like a windoor, and the rest of the tile is free to use.
/obj/machinery/door/airlock/ms13/small
	name = "small mechanical door"
	desc = "A mechanical door for a much lower doorway. Open or shut, you won't get through it standing up."
	icon = 'mojave/icons/objects/airlocks/small.dmi'
	overlays_file = 'mojave/icons/objects/airlocks/small_overlays.dmi'
	manual_open_time = 5 SECONDS
	// Open, it still stops anyone on foot, so route searches have to ask.
	can_astar_pass = CANASTARPASS_ALWAYS_PROC
	// Only ever blocks one edge, so it can't hold up sight or air across the tile, or crush anyone on it when it shuts.
	visible = FALSE
	opacity = FALSE
	can_atmos_pass = CANPASS_ALWAYS
	dont_close_on_dense_objects = FALSE
	/// The biggest thing that fits through, worn or in hand.
	var/max_gear = WEIGHT_CLASS_BULKY

/obj/machinery/door/airlock/ms13/small/Initialize(mapload)
	. = ..()
	flags_1 = (flags_1 | ON_BORDER_1) & ~PREVENT_CLICK_UNDER_1
	var/static/list/loc_connections = list(
		COMSIG_ATOM_EXIT = PROC_REF(on_exit),
	)
	AddElement(/datum/element/connect_loc, loc_connections)
	// Offsets set by hand on the map win.
	if(!pixel_x && !pixel_y)
		align_to_edge()

/obj/machinery/door/airlock/ms13/small/setDir(newdir)
	. = ..()
	align_to_edge()

/// The sprite's feet stand 4 pixels up its tile, and the sides are drawn side on, down the middle of it.
/obj/machinery/door/airlock/ms13/small/proc/align_to_edge()
	pixel_x = 0
	pixel_y = 0
	switch(dir)
		if(NORTH)
			pixel_y = 28
		if(SOUTH)
			pixel_y = -4
		if(EAST)
			pixel_x = 16
		if(WEST)
			pixel_x = -16

/obj/machinery/door/airlock/ms13/small/crush()
	return

/obj/machinery/door/airlock/ms13/small/close(forced = FALSE, force_crush = FALSE)
	. = ..()
	flags_1 &= ~PREVENT_CLICK_UNDER_1

/obj/machinery/door/airlock/ms13/small/CanAllowThrough(atom/movable/mover, border_dir)
	if(border_dir != dir)
		return TRUE
	. = ..()
	if(. && isliving(mover))
		var/mob/living/crawler = mover
		return crawler.can_crawl_past(loc, max_gear)

/obj/machinery/door/airlock/ms13/small/proc/on_exit(datum/source, atom/movable/leaving, direction)
	SIGNAL_HANDLER
	if(leaving == src || direction != dir || (leaving.movement_type & PHASING))
		return
	var/mob/living/crawler = leaving
	if(density || (isliving(crawler) && !crawler.can_crawl_past(loc, max_gear)))
		leaving.Bump(src)
		return COMPONENT_ATOM_BLOCK_EXIT

/obj/machinery/door/airlock/ms13/small/CanAStarPass(to_dir, datum/can_pass_info/pass_info)
	if(to_dir != dir)
		return TRUE
	var/mob/living/crawler = pass_info?.caller_ref?.resolve()
	if(!isliving(crawler))
		return !density
	return density ? crawler.crawl_can_pass_door(src) : crawler.may_crawl_through(loc, max_gear)

/obj/machinery/door/airlock/ms13/small/blocks_way_in(direction)
	return direction == dir

/obj/machinery/door/airlock/ms13/small/blocks_way_out(direction)
	return direction == dir

/obj/machinery/door/airlock/ms13/small/hides_crawlspace()
	return TRUE

/obj/machinery/door/airlock/ms13/small/crawl_force_open()
	locked = FALSE
	lock_locked = FALSE
	return open(2)

/// Things you can crawl underneath: anyone on foot is blocked as usual, and anyone under one can't stand up.
/obj/structure
	var/crawl_under = FALSE
	/// Whether this needs a copy of itself drawn above mobs to hide someone underneath. Mobs are relayed onto the world
	/// plane from their own, and only a higher plane draws over them, which is where vehicle roofs are. Wrecks already are.
	var/crawl_under_needs_lid = TRUE
	var/list/mob/living/carbon/human/crawlers
	var/obj/effect/overlay/crawl_lid/crawl_lid

/obj/structure/proc/can_crawl_under()
	return crawl_under && !QDELING(src)

/obj/structure/table/can_crawl_under()
	return ..() && !is_flipped()

/obj/structure/table/ms13
	crawl_under = TRUE

/obj/structure/table/ms13/low_wall
	crawl_under = FALSE

/obj/structure/table/ms13/no_smooth/counter
	crawl_under = FALSE

/obj/structure/table/ms13/conveyor_belt
	crawl_under = FALSE

/obj/structure/table/ms13/crafting
	crawl_under = FALSE

/obj/structure/table/ms13/wood/bar
	crawl_under = FALSE

/obj/structure/table/ms13/no_smooth/cable_reel
	crawl_under = FALSE

/obj/structure/table/ms13/no_smooth/dice
	crawl_under = FALSE

/obj/structure/ms13/vehicle_ruin
	crawl_under = TRUE
	crawl_under_needs_lid = FALSE

/obj/structure/CanAllowThrough(atom/movable/mover, border_dir)
	. = ..()
	if(. || !crawl_under || !ishuman(mover) || !can_crawl_under())
		return
	var/mob/living/carbon/human/crawler = mover
	if(crawler.body_position != LYING_DOWN || crawler.buckled || crawler.crawl_blocker(WEIGHT_CLASS_BULKY))
		return
	// Lying on top of one table, the next one is still a table to climb across, not to go under.
	if(!crawler.crawling_under && (locate(/obj/structure/table) in crawler.loc))
		return
	crawler.crawl_approved_time = world.time
	return TRUE

/obj/structure/BumpedBy(atom/movable/bumped_atom)
	. = ..()
	if(!crawl_under || !ishuman(bumped_atom) || !can_crawl_under())
		return
	var/mob/living/carbon/human/crawler = bumped_atom
	var/obj/item/gear = crawler.body_position == LYING_DOWN && crawler.crawl_blocker(WEIGHT_CLASS_BULKY)
	if(gear && COOLDOWN_FINISHED(crawler, crawl_hint_cooldown))
		COOLDOWN_START(crawler, crawl_hint_cooldown, 3 SECONDS)
		to_chat(crawler, span_warning("[gear] won't fit under [src]."))

/obj/structure/examine(mob/user)
	. = ..()
	if(can_crawl_under())
		. += span_notice("There's room to crawl underneath.")

/obj/structure/Destroy()
	for(var/mob/living/carbon/human/crawler as anything in crawlers)
		crawler.set_crawling_under(null)
	QDEL_NULL(crawl_lid)
	return ..()

/obj/effect/overlay/crawl_lid
	anchored = TRUE

/obj/effect/overlay/crawl_lid/Initialize(mapload, atom/lid_of)
	. = ..()
	appearance = lid_of.appearance
	plane = GAME_PLANE
	opacity = FALSE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	// See through enough to tell someone's there.
	alpha = 210

/obj/structure/proc/add_crawler(mob/living/carbon/human/crawler)
	LAZYADD(crawlers, crawler)
	if(crawl_under_needs_lid && !crawl_lid)
		crawl_lid = new(loc, src)

/obj/structure/proc/remove_crawler(mob/living/carbon/human/crawler)
	LAZYREMOVE(crawlers, crawler)
	// Outlasts the crawl to the next tile, or they pop out from under it on the way. An empty lid can't be seen anyway.
	if(!crawlers)
		addtimer(CALLBACK(src, PROC_REF(remove_crawl_lid)), 3 SECONDS, TIMER_UNIQUE|TIMER_OVERRIDE)

/obj/structure/proc/remove_crawl_lid()
	if(!crawlers)
		QDEL_NULL(crawl_lid)

/obj/structure/table/flip(user, direction, skip_delay)
	if(crawlers)
		to_chat(user, span_warning("There's someone under [src]."))
		return FALSE
	. = ..()
	if(.)
		QDEL_NULL(crawl_lid)

/// The tabletop takes bullets for whoever is under it, as often as lying behind one does.
/obj/structure/table/check_cover(obj/projectile/P, turf/from)
	. = ..()
	if(. && (P.original in crawlers) && get_dist(P.starting, loc) > 1 && prob(40))
		return FALSE

/mob/living/carbon/human
	/// When a structure last let us crawl into its tile. Being placed or thrown onto a table isn't a crawl, and stays on top.
	var/crawl_approved_time = -1
	COOLDOWN_DECLARE(crawl_hint_cooldown)
	var/obj/structure/crawling_under

/mob/living/carbon/human/Moved(atom/old_loc, movement_dir, forced, list/old_locs, momentum_change = TRUE)
	. = ..()
	if(body_position == LYING_DOWN || crawling_under)
		update_crawling_under()

/mob/living/carbon/human/proc/update_crawling_under()
	var/obj/structure/cover
	if(crawling_under || crawl_approved_time == world.time)
		for(var/obj/structure/candidate in loc)
			if(candidate.can_crawl_under())
				cover = candidate
				break
	set_crawling_under(cover)

/mob/living/carbon/human/proc/set_crawling_under(obj/structure/cover)
	if(cover == crawling_under)
		return
	crawling_under?.remove_crawler(src)
	crawling_under = cover
	if(cover)
		cover.add_crawler(src)
		ADD_TRAIT(src, TRAIT_FLOORED, CRAWL_UNDER_TRAIT)
	else
		REMOVE_TRAIT(src, TRAIT_FLOORED, CRAWL_UNDER_TRAIT)
	update_crawlspace_view()

/mob/living/carbon/human/Destroy()
	set_crawling_under(null)
	return ..()

#ifdef UNIT_TESTS
/// Nobody in a test has a client to zoom, so this checks the zoom gets asked for at all.
/mob/living/carbon/human/consistent/crawl_view_probe
	var/view_updates = 0

/mob/living/carbon/human/consistent/crawl_view_probe/update_crawlspace_view()
	view_updates++

/datum/unit_test/ms13_crawl_under
	name = "MAPPING: People can crawl under tables and wrecks, and not when standing or on top"

/datum/unit_test/ms13_crawl_under/Run()
	var/z_level = SSms13_encounters.add_level("Crawl under test")
	for(var/turf/ground in block(locate(20, 20, z_level), locate(40, 40, z_level)))
		ground.ChangeTurf(/turf/open/floor/plating)
	var/turf/start = locate(25, 30, z_level)
	var/turf/table_turf = locate(26, 30, z_level)
	var/turf/far_side = locate(27, 30, z_level)
	var/obj/structure/table/ms13/wood/table = allocate(/obj/structure/table/ms13/wood, table_turf)
	var/mob/living/carbon/human/consistent/crawl_view_probe/crawler = allocate(/mob/living/carbon/human/consistent/crawl_view_probe, start)

	crawler.Move(table_turf, EAST)
	if(crawler.loc != start)
		Fail("Someone standing walked into a table.")
	crawler.set_resting(TRUE, TRUE, TRUE)
	var/obj/item/huge_gear = allocate(/obj/item)
	huge_gear.w_class = WEIGHT_CLASS_HUGE
	crawler.put_in_active_hand(huge_gear, TRUE)
	crawler.Move(table_turf, EAST)
	if(crawler.loc != start)
		Fail("Oversized gear fit under a table.")
	crawler.dropItemToGround(huge_gear, TRUE)
	crawler.Move(table_turf, EAST)
	if(crawler.loc != table_turf || crawler.crawling_under != table)
		Fail("Someone crawling didn't go under a table.")
	if(!table.crawl_lid || table.crawl_lid.loc != table_turf || table.crawl_lid.plane != GAME_PLANE || table.crawl_lid.icon != table.icon)
		Fail("A table didn't draw itself over someone underneath.")
	if(table.flip(crawler, NORTH, TRUE))
		Fail("A table flipped with someone under it.")
	if(!crawler.wants_crawlspace_view() || !crawler.view_updates)
		Fail("Being under a table didn't ask for the close view.")
	crawler.set_resting(FALSE, TRUE, TRUE)
	sleep(2 SECONDS)
	if(crawler.body_position != LYING_DOWN)
		Fail("Someone stood up under a table.")
	// Straight on under the next one: both lids stay up while the crawl between them is seen.
	var/obj/structure/table/ms13/wood/second_table = allocate(/obj/structure/table/ms13/wood, far_side)
	crawler.Move(far_side, EAST)
	if(crawler.crawling_under != second_table || !table.crawl_lid || !second_table.crawl_lid)
		Fail("Crawling between tables left one without its lid.")
	var/updates_under = crawler.view_updates
	qdel(second_table)
	if(crawler.crawling_under || crawler.wants_crawlspace_view() || crawler.view_updates == updates_under)
		Fail("Coming out from under a table kept its effects.")
	sleep(4 SECONDS)
	if(table.crawl_lid || table.crawlers)
		Fail("A table kept its lid long after the crawler left.")
	// Ordinary armor fits.
	crawler.forceMove(start)
	sleep(1)
	crawler.set_resting(TRUE, TRUE, TRUE)
	var/obj/item/clothing/suit/armor/ms13/kit/armor = allocate(/obj/item/clothing/suit/armor/ms13/kit)
	crawler.equip_to_slot_if_possible(armor, ITEM_SLOT_OCLOTHING, TRUE, TRUE)
	if(crawler.wear_suit != armor)
		Fail("The armor for the test didn't go on.")
	crawler.Move(table_turf, EAST)
	if(crawler.loc != table_turf)
		Fail("Armor stopped someone crawling under a table.")
	crawler.Move(far_side, EAST)
	crawler.dropItemToGround(armor, TRUE)
	crawler.set_resting(FALSE, TRUE, TRUE)
	sleep(2 SECONDS)
	if(crawler.body_position != STANDING_UP)
		Fail("Someone who chose to stand didn't get up after crawling out.")

	// Put on top of a table by someone else, lying down or not, you stay on top.
	crawler.set_resting(TRUE, TRUE, TRUE)
	sleep(1)
	crawler.forceMove(table_turf)
	if(crawler.crawling_under)
		Fail("Being placed on a table put someone under it.")
	var/obj/structure/table/ms13/wood/next_table = allocate(/obj/structure/table/ms13/wood, far_side)
	crawler.Move(far_side, EAST)
	if(crawler.crawling_under)
		Fail("Moving along tables from on top of one went under the next.")
	qdel(next_table)
	sleep(1)
	crawler.forceMove(start)

	// Deleting the table lets them back up.
	crawler.Move(table_turf, EAST)
	qdel(table)
	if(HAS_TRAIT_FROM(crawler, TRAIT_FLOORED, CRAWL_UNDER_TRAIT) || crawler.crawling_under)
		Fail("Someone under a destroyed table stayed stuck down.")
	crawler.forceMove(start)

	var/obj/structure/table/ms13/low_wall/low_wall = allocate(/obj/structure/table/ms13/low_wall, table_turf)
	crawler.Move(table_turf, EAST)
	if(crawler.loc != start)
		Fail("Someone crawled through a low wall.")
	qdel(low_wall)
	var/obj/structure/table/ms13/wood/flipped_table = allocate(/obj/structure/table/ms13/wood, table_turf)
	flipped_table.flip(crawler, EAST, TRUE)
	if(flipped_table.is_flipped() && flipped_table.can_crawl_under())
		Fail("A flipped table could still be crawled under.")
	qdel(flipped_table)

	// The whole width of a wreck, past its origin tile.
	var/turf/wreck_start = locate(25, 35, z_level)
	var/turf/wreck_turf = locate(27, 35, z_level)
	var/obj/structure/ms13/vehicle_ruin/van/wreck = allocate(/obj/structure/ms13/vehicle_ruin/van, locate(26, 35, z_level))
	crawler.forceMove(wreck_start)
	crawler.Move(get_step(wreck_start, EAST), EAST)
	if(crawler.crawling_under != wreck)
		Fail("Someone crawling didn't go under a wreck: under [crawler.crawling_under || "nothing"] at [AREACOORD(crawler)].")
	crawler.Move(wreck_turf, EAST)
	if(crawler.loc != wreck_turf || crawler.crawling_under != wreck)
		Fail("Someone couldn't crawl along under a wreck: under [crawler.crawling_under || "nothing"] at [AREACOORD(crawler)].")
	if(wreck.crawl_lid)
		Fail("A wreck made a lid when it already draws over mobs.")
	crawler.forceMove(start)

	// A pocket mouth hidden under a table: nobody on foot can find their way through, crawlers can.
	var/turf/hidden_turf = locate(30, 25, z_level)
	allocate(/obj/structure/table/ms13/wood, hidden_turf)
	var/obj/effect/ms13_pocket_mouth/mouth = allocate(/obj/effect/ms13_pocket_mouth, hidden_turf)
	mouth.dir = NORTH
	mouth.view_depth = 0
	GLOB.ms13_unlinked_pocket_mouths -= mouth
	var/turf/hidden_arrival = locate(35, 35, z_level)
	SSms13_encounters.link_mouth(mouth, hidden_arrival, NORTH)
	crawler.forceMove(locate(30, 24, z_level))
	crawler.Move(hidden_turf, NORTH)
	if(crawler.loc != hidden_arrival)
		Fail("Someone crawling under a table didn't reach the mouth hidden there: [AREACOORD(crawler)].")
	if(crawler.crawling_under || HAS_TRAIT_FROM(crawler, TRAIT_FLOORED, CRAWL_UNDER_TRAIT))
		Fail("Crossing a mouth under a table left someone counted as under it.")
	crawler.set_resting(FALSE, TRUE, TRUE)
	sleep(2 SECONDS)
	crawler.forceMove(locate(30, 24, z_level))
	crawler.Move(hidden_turf, NORTH)
	if(crawler.y != 24)
		Fail("Someone on foot got through a mouth hidden under a table.")

/datum/unit_test/ms13_crawlspaces
	name = "MAPPING: Crawlspaces take crawlers only, keep them down and never trap them"

/datum/unit_test/ms13_crawlspaces/Run()
	var/z_level = SSms13_encounters.add_level("Crawlspace test")
	for(var/turf/ground in block(locate(20, 20, z_level), locate(40, 40, z_level)))
		ground.ChangeTurf(/turf/open/floor/plating)
	var/area/crawl_area = GLOB.areas_by_type[/area/ms13/crawlspace] || new /area/ms13/crawlspace(null)
	var/area/open_area = GLOB.areas_by_type[/area/ms13/wayside] || new /area/ms13/wayside(null)
	for(var/turf/ground in block(locate(20, 20, z_level), locate(40, 29, z_level)))
		ground.change_area(ground.loc, open_area)
	// x 25 to 31 along y 30: open at 24, a gap on the first tile, crawlspace from there on.
	for(var/x in 25 to 31)
		var/turf/inside = locate(x, 30, z_level)
		inside.change_area(inside.loc, crawl_area)
	var/turf/outside = locate(24, 30, z_level)
	outside.change_area(outside.loc, open_area)
	var/turf/first = locate(25, 30, z_level)
	var/obj/structure/ms13_crawl_gap/gap = allocate(/obj/structure/ms13_crawl_gap, first)
	var/mob/living/carbon/human/consistent/crawler = allocate(/mob/living/carbon/human/consistent, outside)

	crawler.Move(first, EAST)
	if(crawler.loc != outside)
		Fail("Someone standing walked through a crawl gap.")

	crawler.set_resting(TRUE, TRUE, TRUE)
	var/obj/item/huge_gear = allocate(/obj/item)
	huge_gear.w_class = WEIGHT_CLASS_HUGE
	crawler.put_in_active_hand(huge_gear, TRUE)
	crawler.Move(first, EAST)
	if(crawler.loc != outside)
		Fail("Oversized gear fit through a crawl gap.")
	crawler.dropItemToGround(huge_gear, TRUE)

	crawler.Move(first, EAST)
	if(crawler.loc != first)
		Fail("Someone crawling didn't get through a crawl gap.")
	if(!HAS_TRAIT_FROM(crawler, TRAIT_FLOORED, CRAWLSPACE_TRAIT) || !crawler.wants_crawlspace_view())
		Fail("Entering a crawlspace didn't keep the crawler down, or didn't ask for the close view.")
	if(!crawler.screens["crawlspace"])
		Fail("Entering a crawlspace didn't darken the crawler's view, or left them with no light at all.")
	// Fits 480 pixels of view into a 960 pixel map at 2x, then goes past that, cropped by the shorter side.
	if(crawlspace_zoom_for(1500, 960, 15, 15) != 2 * CRAWLSPACE_ZOOM)
		Fail("The crawlspace zoom came to [crawlspace_zoom_for(1500, 960, 15, 15)].")

	crawler.set_resting(FALSE, TRUE, TRUE)
	sleep(2 SECONDS)
	if(crawler.body_position != LYING_DOWN)
		Fail("Someone stood up in a crawlspace.")

	// Whatever they find in there, they can bring it back out through the way they came.
	crawler.Move(locate(26, 30, z_level), EAST)
	crawler.put_in_active_hand(huge_gear, TRUE)
	crawler.Move(first, WEST)
	if(crawler.loc != first)
		Fail("Oversized gear picked up inside trapped someone in a crawlspace.")

	crawler.Move(outside, WEST)
	if(HAS_TRAIT_FROM(crawler, TRAIT_FLOORED, CRAWLSPACE_TRAIT) || crawler.wants_crawlspace_view())
		Fail("Leaving a crawlspace kept its effects.")
	if(crawler.screens["crawlspace"] && crawler.screens["crawlspace"].alpha)
		sleep(2 SECONDS)
		if(crawler.screens["crawlspace"])
			Fail("Leaving a crawlspace didn't clear the darkened view.")
	sleep(2 SECONDS)
	if(crawler.body_position != STANDING_UP)
		Fail("Someone who chose to stand didn't get up after leaving a crawlspace.")

	// Forced in without crawling, like being thrown: down they go, rather than standing in the low space.
	crawler.forceMove(locate(28, 30, z_level))
	if(crawler.body_position != LYING_DOWN)
		Fail("Being moved into a crawlspace left someone standing.")
	crawler.forceMove(outside)
	qdel(gap)

	var/mob/dead/observer/ghost = allocate(/mob/dead/observer, locate(28, 30, z_level))
	if(ghost.wants_crawlspace_view())
		Fail("A ghost in a crawlspace would get the close view.")

	// A gap on a pocket mouth makes that mouth crawl-only, and vehicles can't use it at all.
	var/obj/effect/ms13_pocket_mouth/mouth = allocate(/obj/effect/ms13_pocket_mouth, locate(30, 25, z_level))
	mouth.dir = NORTH
	mouth.pocket = "crawl_test_none"
	mouth.view_depth = 0
	var/obj/effect/ms13_pocket_mouth/inside_mouth = allocate(/obj/effect/ms13_pocket_mouth, locate(30, 35, z_level))
	GLOB.ms13_unlinked_pocket_mouths -= list(mouth, inside_mouth)
	SSms13_encounters.link_mouth(mouth, locate(30, 36, z_level), NORTH)
	if(locate(/atom/movable/mirage_holder) in mouth.loc)
		Fail("A mouth with no view depth still showed the far side.")
	allocate(/obj/structure/ms13_crawl_gap, mouth.loc)
	crawler.forceMove(locate(30, 24, z_level))
	crawler.set_resting(FALSE, TRUE, TRUE)
	sleep(2 SECONDS)
	crawler.Move(mouth.loc, NORTH)
	if(crawler.z != z_level || crawler.y != 24)
		Fail("Someone standing walked through a crawl-only mouth.")
	crawler.set_resting(TRUE, TRUE, TRUE)
	crawler.dropItemToGround(huge_gear, TRUE)
	crawler.Move(mouth.loc, NORTH)
	if(crawler.y != 36)
		Fail("Someone crawling didn't cross a crawl-only mouth: [AREACOORD(crawler)].")
#endif

#undef CRAWLSPACE_TRAIT
#undef CRAWL_WALL_TRAIT
#undef TUNNEL_MASK_LAYER
#undef TUNNEL_SIDE_LAYER
#undef CRAWLSPACE_ZOOM
#undef CRAWL_UNDER_TRAIT
