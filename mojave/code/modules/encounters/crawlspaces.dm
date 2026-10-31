// Crawlspaces: spaces too low to stand in. The view closes in, and you can only get in lying down through a gap.
// How to make them: ENCOUNTERS.md.

#define CRAWLSPACE_TRAIT "crawlspace"
/// How far past fitting the window the map is zoomed. The view stays the same size: the map control just crops it, the
/// way a large pixel size setting does. Shrinking the view instead leaves everything sized for 15x15, like the field of
/// vision masks, sticking out of it, and BYOND grows its render bounds to fit them, which shoves the map off centre.
#define CRAWLSPACE_ZOOM 1.5
#define CRAWL_UNDER_TRAIT "crawl_under"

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
		crawler.set_in_crawlspace(TRUE)

/area/ms13/crawlspace/Exited(atom/movable/gone, direction)
	. = ..()
	if(ishuman(gone))
		var/mob/living/carbon/human/crawler = gone
		crawler.set_in_crawlspace(FALSE)

/mob/living/carbon/human/proc/set_in_crawlspace(inside)
	QDEL_NULL(crawlspace_light)
	if(inside)
		ADD_TRAIT(src, TRAIT_FLOORED, CRAWLSPACE_TRAIT)
		overlay_fullscreen("crawlspace", /atom/movable/screen/fullscreen/impaired, 2)
		// Barely enough to feel your way by: without it you can't even see yourself.
		crawlspace_light = mob_light(2, 0.4)
	else
		REMOVE_TRAIT(src, TRAIT_FLOORED, CRAWLSPACE_TRAIT)
		clear_fullscreen("crawlspace")
	update_crawlspace_view()

/mob/proc/wants_crawlspace_view()
	return FALSE

/mob/living/carbon/human/wants_crawlspace_view()
	return crawling_under || istype(get_area(src), /area/ms13/crawlspace)

/mob/living/carbon/human
	var/obj/effect/dummy/lighting_obj/moblight/crawlspace_light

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

/obj/structure/ms13_crawl_gap/CanAllowThrough(atom/movable/mover, border_dir)
	. = ..()
	if(. || !isliving(mover))
		return
	var/mob/living/crawler = mover
	if(crawler.mob_size <= MOB_SIZE_SMALL)
		return TRUE
	if(crawler.body_position != LYING_DOWN || crawler.buckled)
		return FALSE
	// Never a way to get stuck: whatever you picked up in there, you can always drag it back out.
	return istype(get_area(crawler), /area/ms13/crawlspace) || !crawler.crawl_blocker(max_gear)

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

/obj/effect/overlay/crawl_lid/Initialize(mapload, obj/structure/lid_of)
	. = ..()
	appearance = lid_of.appearance
	plane = GAME_PLANE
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
	if(!crawler.screens["crawlspace"] || !crawler.crawlspace_light)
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
	if(HAS_TRAIT_FROM(crawler, TRAIT_FLOORED, CRAWLSPACE_TRAIT) || crawler.wants_crawlspace_view() || crawler.crawlspace_light)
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
#undef CRAWLSPACE_ZOOM
#undef CRAWL_UNDER_TRAIT
