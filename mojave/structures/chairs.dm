/obj/structure/chair/ms13
	name = "base class Mojave Sun chair"
	desc = "Scream at the coders if you see this."
	icon = 'mojave/icons/structure/chairs.dmi'
	item_chair = /obj/item/chair/ms13
	layer = BELOW_OBJ_LAYER
	max_integrity = 100
	//projectile_passchance = 100

/obj/structure/chair/ms13/wrench_act_secondary(mob/living/user, obj/item/weapon)
	return

// Metal Chairs //

/obj/structure/chair/ms13/metal
	name = "metal chair"
	desc = "An uncomfortable chair."
	icon_state = "metal_chair"
	item_chair = /obj/item/chair/ms13/metal
	buildstacktype = /obj/item/stack/sheet/ms13/scrap
	buildstackamount = 1

/obj/structure/chair/ms13/metal/broken
	name = "broken metal chair"
	desc = "A broken chair that is somehow more comfortable than a regular one."
	icon_state = "metal_chair_broken"
	item_chair = /obj/item/chair/ms13/metal/broken

/obj/structure/chair/ms13/metal/unfinished
	name = "unfinished metal chair"
	desc = "Without a backrest, this chair is essentially a stool with rods."
	icon_state = "metal_chair_unfinished"
	item_chair = /obj/item/chair/ms13/metal/unfinished

/obj/structure/chair/ms13/metal/blue
	name = "metal chair"
	icon_state = "metal_chair_blue"
	item_chair = /obj/item/chair/ms13/metal/blue

/obj/structure/chair/ms13/metal/blue/broken
	name = "broken metal chair"
	desc = "A broken chair that is somehow more comfortable than a regular one."
	icon_state = "metal_chair_blue_broken"
	item_chair = /obj/item/chair/ms13/metal/blue/broken

/obj/structure/chair/ms13/metal/blue/unfinished
	name = "unfinished metal chair"
	desc = "Without a backrest, this chair is essentially a stool with rods."
	icon_state = "metal_chair_blue_unfinished"
	item_chair = /obj/item/chair/ms13/metal/blue/unfinished

/obj/structure/chair/ms13/metal/red
	icon_state = "metal_chair_red"
	item_chair = /obj/item/chair/ms13/metal/red

/obj/structure/chair/ms13/metal/red/broken
	name = "broken metal chair"
	desc = "A broken chair that is somehow more comfortable than a regular one."
	icon_state = "metal_chair_red_broken"
	item_chair = /obj/item/chair/ms13/metal/red/broken

/obj/structure/chair/ms13/metal/red/unfinished
	name = "unfinished metal chair"
	desc = "Without a backrest, this chair is essentially a stool with rods."
	icon_state = "metal_chair_red_unfinished"
	item_chair = /obj/item/chair/ms13/metal/red/unfinished

/obj/structure/chair/ms13/metal/folding
	name = "metal folding chair"
	desc = "Before the war, These were viewed as the lowest form of seat. Now? What's not to love. It's a chair that's easily moveable. Genius!"
	icon_state = "metal_chair_folding"
	item_chair = /obj/item/chair/ms13/metal/folding

/obj/structure/chair/ms13/metal/stool
	name = "bar stool"
	desc = "A bar stool. It's help up against time rather well. Perfect to prop yourself up on after a long day."
	icon_state = "barstool"
	item_chair = /obj/item/chair/ms13/metal/stool

// Wood Chairs //

/obj/structure/chair/ms13/wood
	name = "wooden chair"
	desc = "An antique wooden chair with a small green cushion."
	icon_state = "wood_chair"
	item_chair = /obj/item/chair/ms13/wood
	buildstacktype = /obj/item/stack/sheet/ms13/wood/scrap_wood
	buildstackamount = 1

/obj/structure/chair/ms13/wood/padded
	name = "padded wooden chair"
	desc = "An antique wooden chair with a large, plush red cushion"
	icon_state = "wood_chair_padded"
	item_chair = /obj/item/chair/ms13/wood/padded

// Quirky Chairs //

/obj/structure/chair/comfy/ms13
	name = "base class Mojave Sun comfy chair"
	desc = "Scream at the coders if you see this."
	icon = 'mojave/icons/structure/chairs.dmi'
	color = null
	buildstacktype = /obj/item/stack/sheet/ms13/leather
	buildstackamount = 1
	max_integrity = 100

/obj/structure/chair/comfy/ms13/wrench_act_secondary(mob/living/user, obj/item/weapon)
	return

/obj/structure/chair/comfy/ms13/GetArmrest()
	return mutable_appearance(icon, "(icon_state)_armrest")

/obj/structure/chair/comfy/ms13/armchair
	name = "armchair"
	desc = "A once plush velour accent piece, this chair's upholstery has faded."
	icon_state = "armchair"

/obj/structure/chair/comfy/ms13/retro
	name = "retro chair"
	desc = "With a fiberglass body, this chair harkens to a future that never came."
	icon_state = "retro_chair"
	buildstacktype = /obj/item/stack/sheet/ms13/scrap

/obj/structure/chair/comfy/ms13/captain
	name = "captain's chair"
	desc = "Show everyone who is in charge."
	icon_state = "captain_chair"

/obj/structure/chair/comfy/ms13/ergo
	name = "ergonomic chair"
	desc = "Even in a nuclear wasteland, one should never neglect their back."
	icon_state = "ergo_chair"
	anchored = FALSE

// AI EDIT: zero-param signature - DD's real base /atom/movable/proc/Moved() takes 5 params including
// momentum_change, so any caller passing that as a named arg crashed with "bad arg name 'momentum_change'".
/obj/structure/chair/comfy/ms13/ergo/Moved(atom/old_loc, movement_dir, forced, list/old_locs, momentum_change = TRUE)
	. = ..()
	if(has_gravity())
		playsound(src, 'sound/effects/roll.ogg', 100, TRUE)

/obj/structure/chair/ms13/overlaypickup/plastic
	name = "plastic chair"
	desc = "The most generic chair known to pre-war man."
	icon_state = "plastic_chair"
	armrest_icon = "plastic_chair_armrest"
	item_chair = /obj/item/chair/ms13/plastic
	buildstacktype = /obj/item/stack/sheet/ms13/plastic
	buildstackamount = 1
	max_integrity = 100

/obj/structure/chair/ms13/overlaypickup //overlay chairs you can pick up
	var/mutable_appearance/armrest
	var/armrest_icon = "comfychair_armrest"

/obj/structure/chair/ms13/overlaypickup/Initialize()
	. = ..()
	armrest = GetArmrest()
	armrest.layer = ABOVE_MOB_LAYER
	return

/obj/structure/chair/ms13/overlaypickup/proc/GetArmrest()
	return mutable_appearance(icon, "(icon_state)_armrest")

/obj/structure/chair/ms13/overlaypickup/Destroy()
	. = ..()
	QDEL_NULL(armrest)
	return

/obj/structure/chair/ms13/overlaypickup/post_buckle_mob(mob/living/M)
	. = ..()
	update_armrest()

/obj/structure/chair/ms13/overlaypickup/proc/update_armrest()
	if(has_buckled_mobs())
		add_overlay(armrest)
	else
		cut_overlay(armrest)

/obj/structure/chair/ms13/overlaypickup/post_unbuckle_mob()
	. = ..()
	update_armrest()

// Office Chairs //

// AI EDIT: was a zero-param override, same bug as the ergo chair above - also fully replaced (rather than
// extended) DD's real /obj/structure/chair/office/Moved() (code/game/objects/structures/beds_chairs/
// chair.dm), silently dropping its "!forced && !CHECK_MOVE_LOOP_FLAGS(...)" guard, so this played its sound
// even during forced/outside-control moves. Restored the guard.
/obj/structure/chair/office/Moved(atom/old_loc, movement_dir, forced, list/old_locs, momentum_change = TRUE)
	. = ..()
	if(!forced && !CHECK_MOVE_LOOP_FLAGS(src, MOVEMENT_LOOP_OUTSIDE_CONTROL) && has_gravity())
		playsound(src, 'mojave/sound/ms13effects/furniture/chair_office_move.ogg', 75, TRUE)

/obj/structure/chair/office/ms13
	name = "base class Mojave sun office chair"
	desc = "Scream at the coders if you see this."
	icon = 'mojave/icons/structure/chairs.dmi'
	buildstacktype = /obj/item/stack/sheet/ms13/scrap
	buildstackamount = 1
	// buckle_sound/unbuckle_sound don't exist on DD's /obj/structure/chair and weren't wired to anything here either - dropped
	max_integrity = 100

/obj/structure/chair/office/ms13/wrench_act_secondary(mob/living/user, obj/item/weapon)
	return

/obj/structure/chair/office/ms13/red
	name = "office chair"
	desc = "Still spins."
	icon_state = "office_chair"

/obj/structure/chair/office/ms13/red/broken
	name = "office chair"
	desc = "Hardly spins."
	icon_state = "office_chair_broken"

/obj/structure/chair/office/ms13/blue
	name = "office chair"
	icon_state = "office_chair_blue"

/obj/structure/chair/office/ms13/blue/broken
	icon_state = "office_chair_blue_broken"

/obj/structure/chair/office/ms13/green
	name = "office chair"
	icon_state = "office_chair_green"

/obj/structure/chair/office/ms13/green/broken
	icon_state = "office_chair_green_broken"

//// ITEM VARIANTS ////

/obj/item/chair/ms13
	name = "base class Mojave Sun chair"
	desc = "Scream at the coders if you see this."
	icon = 'mojave/icons/structure/chairs.dmi'
	icon_state = "metal_chair_toppled"
	inhand_icon_state = "metal_chair"
	lefthand_file = 'mojave/icons/mob/inhands/misc/chairs_lefthand.dmi'
	righthand_file = 'mojave/icons/mob/inhands/misc/chairs_righthand.dmi'
	custom_materials = null
	origin_type = /obj/structure/chair/ms13
	break_chance = 0

// Metal Chair Items //

/obj/item/chair/ms13/metal
	name = "metal chair"
	desc = "An uncomfortable chair."
	icon_state = "metal_chair_toppled"
	inhand_icon_state = "metal_chair"
	origin_type = /obj/structure/chair/ms13/metal

/obj/item/chair/ms13/metal/broken
	desc = "A broken chair that is somehow more comfortable than a regular one."
	icon_state = "metal_chair_broken_toppled"
	inhand_icon_state = "metal_chair_broken"
	origin_type = /obj/structure/chair/ms13/metal/broken

/obj/item/chair/ms13/metal/unfinished
	desc = "Without a backrest, this chair is essentially a stool with rods."
	icon_state = "metal_chair_unfinished_toppled"
	inhand_icon_state = "metal_chair_unfinished"
	origin_type = /obj/structure/chair/ms13/metal/unfinished

/obj/item/chair/ms13/metal/blue
	name = "metal chair"
	desc = "An uncomfortable chair."
	icon_state = "metal_chair_blue_toppled"
	inhand_icon_state = "metal_chair"
	origin_type = /obj/structure/chair/ms13/metal/blue

/obj/item/chair/ms13/metal/blue/broken
	desc = "A broken chair that is somehow more comfortable than a regular one."
	icon_state = "metal_chair_blue_broken_toppled"
	inhand_icon_state = "metal_chair_broken"
	origin_type = /obj/structure/chair/ms13/metal/blue/broken

/obj/item/chair/ms13/metal/blue/unfinished
	desc = "Without a backrest, this chair is essentially a stool with rods."
	icon_state = "metal_chair_blue_unfinished_toppled"
	inhand_icon_state = "metal_chair_unfinished"
	origin_type = /obj/structure/chair/ms13/metal/blue/unfinished

/obj/item/chair/ms13/metal/red
	name = "metal chair"
	desc = "An uncomfortable chair."
	icon_state = "metal_chair_red_toppled"
	inhand_icon_state = "metal_chair"
	origin_type = /obj/structure/chair/ms13/metal/red

/obj/item/chair/ms13/metal/red/broken
	desc = "A broken chair that is somehow more comfortable than a regular one."
	icon_state = "metal_chair_red_broken_toppled"
	inhand_icon_state = "metal_chair_broken"
	origin_type = /obj/structure/chair/ms13/metal/red/broken

/obj/item/chair/ms13/metal/red/unfinished
	desc = "Without a backrest, this chair is essentially a stool with rods."
	icon_state = "metal_chair_red_unfinished_toppled"
	inhand_icon_state = "metal_chair_unfinished"
	origin_type = /obj/structure/chair/ms13/metal/red/unfinished

/obj/item/chair/ms13/metal/folding
	name = "metal folding chair"
	desc = "Before the war, These were viewed as the lowest form of seat. Now? What's not to love. It's a chair that's easily moveable. Genius!"
	icon_state = "metal_chair_folding_toppled"
	inhand_icon_state = "metal_chair_folding"
	origin_type = /obj/structure/chair/ms13/metal/folding

/obj/item/chair/ms13/metal/stool
	name = "bar stool"
	desc = "A bar stool. It's help up against time rather well. Perfect to prop yourself up on after a long day."
	icon_state = "barstool_toppled"
	inhand_icon_state = "stool"
	origin_type = /obj/structure/chair/ms13/metal/stool

// Office Chair Items //

/obj/item/chair/ms13/metal/office
	name = "base class office chair"
	desc = "Scream at the coders if you see this."
	origin_type = /obj/structure/chair/office/ms13

/obj/item/chair/ms13/metal/office/red
	name = "office chair"
	desc = "Still spins, but not like this."
	icon_state = "office_chair_toppled"
	inhand_icon_state = "office_chair"
	origin_type = /obj/structure/chair/office/ms13/red

/obj/item/chair/ms13/metal/office/red/broken
	desc = "Hardly spins. Especially not like this."
	icon_state = "office_chair_broken_toppled"
	inhand_icon_state = "office_chair_broken"
	origin_type = /obj/structure/chair/office/ms13/red/broken

/obj/item/chair/ms13/metal/office/blue
	name = "office chair"
	desc = "Still spins, but not like this."
	icon_state = "office_chair_blue_toppled"
	inhand_icon_state = "office_chair_blue"
	origin_type = /obj/structure/chair/office/ms13/blue

/obj/item/chair/ms13/metal/office/blue/broken
	desc = "Hardly spins. Especially not like this."
	icon_state = "office_chair_blue_broken_toppled"
	inhand_icon_state = "office_chair_blue"
	origin_type = /obj/structure/chair/office/ms13/blue/broken

/obj/item/chair/ms13/metal/office/green
	name = "office chair"
	desc = "Still spins, but not like this."
	icon_state = "office_chair_green_toppled"
	inhand_icon_state = "office_chair_green"
	origin_type = /obj/structure/chair/office/ms13/green

/obj/item/chair/ms13/metal/office/green/broken
	desc = "Hardly spins. Especially not like this."
	icon_state = "office_chair_green_broken_toppled"
	inhand_icon_state = "office_chair_green"
	origin_type = /obj/structure/chair/office/ms13/green/broken

// Wood Chair Items //

/obj/item/chair/ms13/wood
	name = "wooden chair"
	desc = "An antique wooden chair with a small green cushion."
	icon_state = "wood_chair_toppled"
	inhand_icon_state = "wood_chair"
	custom_materials = list(/datum/material/wood = 2000)
	origin_type = /obj/structure/chair/ms13/wood

/obj/item/chair/ms13/wood/padded
	name = "padded wooden chair"
	desc = "An antique wooden chair with a large, plush red cushion"
	icon_state = "wood_chair_padded_toppled"
	inhand_icon_state = "wood_chair_padded"
	origin_type = /obj/structure/chair/ms13/wood/padded

// Misc Chair Items //

/obj/item/chair/ms13/plastic
	name = "plastic chair"
	desc = "The most generic chair known to pre-war man."
	hitsound = "mojave/sound/ms13weapons/meleesounds/plastic_slam.ogg"
	w_class = WEIGHT_CLASS_NORMAL
	force = 7
	throw_range = 5
	break_chance = 5
	icon_state = "plastic_chair_toppled"
	inhand_icon_state = "plastic_chair"
	origin_type = /obj/structure/chair/ms13/overlaypickup/plastic

/obj/structure/chair/comfy/ms13/diner
	name = "diner seat"
	desc = "A nice padded diner style seat. A fantastic place to rest your feet."
	icon_state = "diner_chair"
	buildstacktype = /obj/item/stack/sheet/ms13/scrap
	buildstackamount = 1

/obj/structure/chair/stool/blue
	name = "padded stool"
	desc = "A grey metal stool with a dark blue cushion. The padding has seen better days."
	icon = 'mojave/icons/structure/stools.dmi'
	item_chair = /obj/item/chair/stool/blue

MAPPING_DIRECTIONAL_HELPERS(/obj/structure/chair/stool/blue, 0)

/obj/item/chair/stool/blue
	name = "padded stool"
	icon = 'mojave/icons/structure/stools.dmi'
	lefthand_file = 'mojave/icons/mob/inhands/stools_lefthand.dmi'
	righthand_file = 'mojave/icons/mob/inhands/stools_righthand.dmi'
	origin_type = /obj/structure/chair/stool/blue

#ifdef UNIT_TESTS
/datum/unit_test/ms13_blue_stool
	name = "MAPPING: The padded stool has all its sprites, and stays itself when picked up and set down"

/datum/unit_test/ms13_blue_stool/Run()
	var/obj/item/chair/stool/blue/held = allocate(/obj/item/chair/stool/blue, run_loc_floor_bottom_left)
	var/obj/structure/chair/stool/blue/north = allocate(/obj/structure/chair/stool/blue/directional/north, run_loc_floor_bottom_left)
	if(!(north.icon_state in icon_states(north.icon)) || !(held.icon_state in icon_states(held.icon)))
		Fail("The padded stool is missing a sprite.")
	for(var/file in list(held.lefthand_file, held.righthand_file))
		if(!(held.inhand_icon_state in icon_states(file)))
			Fail("The padded stool is missing its sprite in hand in [file].")
	if(north.dir != NORTH || north.item_chair != held.type || held.origin_type != /obj/structure/chair/stool/blue)
		Fail("The padded stool would turn into something else when picked up or set down.")
#endif
