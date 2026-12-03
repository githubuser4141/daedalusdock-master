TYPEINFO_DEF(/obj/structure/window/ms13_vehicle_wall)
	default_armor = list(BLUNT = 50, PUNCTURE = ARMOR_VEHICLE_LIGHT_MILITARY, SLASH = 50, LASER = 30, ENERGY = 20, BOMB = 20, BIO = 100, FIRE = 60, ACID = 40)
	default_subarmor = list(CUTTING = 5)

/**
 * One side's worth of vehicle hull - a directional/border object. Extends the game's existing window
 * type (code/game/objects/structures/window.dm) specifically for its ON_BORDER_1 + CanAllowThrough()
 * behavior: it only blocks movement and gunfire crossing the one edge of the tile it's mounted on.
 * The other 3 sides of that same tile stay completely open - this is the specific behavior that
 * made Civ13's own vehicle walls interesting rather than just a solid box, and it comes for free from
 * the same border-object pipeline every window/railing in the game already uses, armor and all.
 *
 * Icons ported from Civ13 (github.com/Civ13/Civ13, icons/obj/vehicles/vehicleparts.dmi, AGPLv3).
 */
/obj/structure/window/ms13_vehicle_wall
	name = "vehicle plating"
	desc = "A section of vehicle armor plating."
	icon = 'mojave/icons/objects/vehicles_ground/vehicleparts.dmi'
	icon_state = "c_wall"
	// Keep the exterior hull visible over the opaque roof shown to bystanders.
	plane = GAME_PLANE
	layer = ABOVE_ALL_MOB_LAYER + 0.01
	max_integrity = 150
	/// Below this share of integrity the wall is holed (see atom_break()); it is only destroyed at 0.
	integrity_failure = 0.35
	fulltile = FALSE
	wtype = "metal"
	var/obj/structure/ms13_vehicle_frame/parent_frame
	/// Same vehicle-local coordinates as the frame it's mounted on - see _vehicle_base.dm's
	/// get_relative_turf().
	var/forward_offset = 0
	var/right_offset = 0
	/// This wall's own facing, as a fixed angle offset from the vehicle's forward dir (e.g. 0 for the
	/// front wall, 90/270 for the sides) - set once at spawn_wall() and never changes, so turning just
	/// re-applies turn(new_dir, relative_turn) to get this wall's new absolute facing.
	var/relative_turn = 0
	/// Solid panels and closed shutters use this logical boundary instead of tile-wide opacity.
	var/blocks_vision = FALSE
	/// Keeps outside light out even while see-through, like a narrow periscope block.
	var/light_proof = FALSE
	/// A see-through wall only lets you see out from within this many tiles of it. Null: from anywhere aboard.
	var/vision_range
	/// Part of the outer hull. Interior bulkheads don't mark the roof as damaged.
	var/exterior = TRUE
	/// Holed by damage but still standing: most of its armor is gone and it no longer blocks sight or light.
	var/hull_broken = FALSE
	/// Share of its armor a holed wall keeps. Bullet stopping power follows armor, so rounds get through.
	var/broken_armor_mult = 0.15
	/// Damaged art, used when it has a match for this wall's icon_state.
	var/broken_icon = 'mojave/icons/objects/vehicles_ground/vehicleparts_damaged.dmi'
	/// Drawn over walls with no damaged art of their own.
	var/broken_fallback_state = "c_window"
	var/datum/armor/intact_armor
	/// Oversized hull art is an outside-only client image; occupants retain this small interactive edge.
	var/full_hull_art = FALSE
	var/interior_icon_state = "c_window"
	var/icon/exterior_icon
	var/icon/exterior_broken_icon
	var/exterior_icon_state
	var/exterior_pixel_x = 0
	var/exterior_pixel_y = 0
	var/image/exterior_image
	bullet_damage_ratio = 1
	// Plating, not glass: a laser hits it rather than passing through like a window, and only burns on through
	// with what its laser armor doesn't stop (see /obj/projectile/beam/can_overpenetrate()).
	pass_flags_self = NONE

/obj/structure/window/ms13_vehicle_wall/proc/blocks_sight()
	return blocks_vision && !hull_broken

/obj/structure/window/ms13_vehicle_wall
	/// Add-on armor bolted over this panel. It takes each hit first; see take_damage().
	var/obj/item/ms13_vehicle_armor/addon

/// A round has to get through the plate and then the panel.
/obj/structure/window/ms13_vehicle_wall/get_bullet_stopping_power(obj/projectile/P)
	. = ..()
	if(addon)
		. += addon.get_bullet_stopping_power(P)

/// The plate takes the hit, with its own armor; only what it cannot hold goes through to the panel beneath.
/obj/structure/window/ms13_vehicle_wall/take_damage(damage_amount, damage_type = BRUTE, damage_flag = NONE, sound_effect = TRUE, attack_dir, armor_penetration = 0, allow_break = TRUE)
	if(!addon || damage_amount <= 0)
		return ..()
	var/obj/item/ms13_vehicle_armor/plate = addon
	var/plate_left = plate.get_integrity()
	plate.resolving_bullet_hit = resolving_bullet_hit
	var/dealt = plate.take_damage(damage_amount, damage_type, damage_flag, sound_effect, attack_dir, armor_penetration)
	if(!QDELETED(plate))
		plate.resolving_bullet_hit = FALSE
	// The plate's share is damage dealt too, so a blow it soaks whole still lands (and sounds) as one.
	if(dealt <= plate_left)
		return dealt
	return dealt + ..(damage_amount * (dealt - plate_left) / dealt, damage_type, damage_flag, FALSE, attack_dir, armor_penetration, allow_break)

/obj/structure/window/ms13_vehicle_wall/attackby(obj/item/used_item, mob/user, params)
	if(!istype(used_item, /obj/item/ms13_vehicle_armor))
		return ..()
	if(!exterior)
		balloon_alert(user, "not an outer panel!")
		return TRUE
	if(addon)
		balloon_alert(user, "already plated!")
		return TRUE
	balloon_alert(user, "bolting on the plate...")
	if(!do_after(user, src, 5 SECONDS) || addon || !user.transferItemToLoc(used_item, src))
		return TRUE
	fit_addon(used_item)
	playsound(src, 'sound/items/ratchet.ogg', 50, TRUE)
	return TRUE

/obj/structure/window/ms13_vehicle_wall/crowbar_act(mob/living/user, obj/item/tool)
	if(!addon)
		return ..()
	var/obj/item/ms13_vehicle_armor/plate = addon
	if(!tool.use_tool(src, user, 5 SECONDS, volume = 50) || addon != plate)
		return TRUE
	remove_addon()
	plate.forceMove(user.drop_location())
	return TRUE

/obj/structure/window/ms13_vehicle_wall/examine(mob/user)
	. = ..()
	if(addon)
		. += span_notice("[addon] is bolted over it, [round(addon.get_integrity_percentage())]% intact. A crowbar prises it off.")

/obj/structure/window/ms13_vehicle_wall/proc/fit_addon(obj/item/ms13_vehicle_armor/plate)
	addon = plate
	plate.mounted_on = src
	if(plate.loc != src)
		plate.forceMove(src)
	update_appearance()

/obj/structure/window/ms13_vehicle_wall/proc/remove_addon()
	if(addon?.mounted_on == src)
		addon.mounted_on = null
	addon = null
	update_appearance()

/// The plate as it shows on the hull: a slab standing a few pixels proud of the panel.
/obj/structure/window/ms13_vehicle_wall/proc/addon_appearance(shift_x = 0, shift_y = 0)
	var/mutable_appearance/plate = mutable_appearance('mojave/icons/objects/vehicles_ground/vehicleparts.dmi', "c_armoredwall")
	plate.dir = dir
	plate.color = addon.plate_color
	plate.appearance_flags = RESET_COLOR | RESET_ALPHA
	plate.pixel_x = (dir == EAST ? 3 : dir == WEST ? -3 : 0) + shift_x
	plate.pixel_y = (dir == NORTH ? 3 : dir == SOUTH ? -3 : 0) + shift_y
	return plate

/obj/structure/window/ms13_vehicle_wall/proc/blocks_light()
	return (blocks_vision || light_proof) && !hull_broken

/obj/structure/window/ms13_vehicle_wall/atom_break(damage_flag)
	. = ..()
	if(hull_broken)
		return
	hull_broken = TRUE
	destroy_mounted_equipment()
	intact_armor = returnArmor()
	bullet_damage_ratio = 0.2
	setArmor(getArmor(
		intact_armor.blunt * broken_armor_mult,
		intact_armor.puncture * broken_armor_mult,
		intact_armor.slash * broken_armor_mult,
		intact_armor.laser * broken_armor_mult,
		intact_armor.energy * broken_armor_mult,
		intact_armor.bomb * broken_armor_mult,
		intact_armor.bio,
		intact_armor.fire * broken_armor_mult,
		intact_armor.acid * broken_armor_mult,
	))
	visible_message(span_warning("[src] buckles and tears open!"))
	update_appearance()
	parent_frame?.vehicle?.update_interior_masks()

/obj/structure/window/ms13_vehicle_wall/atom_fix()
	. = ..()
	if(!hull_broken)
		return
	hull_broken = FALSE
	setArmor(intact_armor)
	intact_armor = null
	bullet_damage_ratio = initial(bullet_damage_ratio)
	update_appearance()
	parent_frame?.vehicle?.update_interior_masks()

/// Window welding sets integrity directly, which never un-breaks anything.
/obj/structure/window/ms13_vehicle_wall/welder_act(mob/living/user, obj/item/tool)
	. = ..()
	if(hull_broken && !is_broken())
		atom_fix()

/obj/structure/window/ms13_vehicle_wall/update_icon_state()
	. = ..()
	if(exterior_image)
		icon = 'mojave/icons/objects/vehicles_ground/vehicleparts.dmi'
		icon_state = get_interior_icon_state()
		sync_exterior_image()
		return
	icon = has_broken_art() ? broken_icon : initial(icon)

/obj/structure/window/ms13_vehicle_wall/update_overlays()
	. = ..()
	if(addon && !exterior_image)
		. += addon_appearance()
	if(hull_broken && !has_broken_art())
		var/mutable_appearance/damage = mutable_appearance(broken_icon, broken_fallback_state, layer)
		damage.dir = dir
		. += damage

/obj/structure/window/ms13_vehicle_wall/setDir(new_dir)
	. = ..()
	sync_exterior_image()
	if(hull_broken)
		update_appearance()

/obj/structure/window/ms13_vehicle_wall/proc/has_broken_art()
	if(!hull_broken || !broken_icon)
		return FALSE
	return ms13_icon_has_state(exterior_broken_icon || broken_icon, exterior_icon_state || icon_state)

/obj/structure/window/ms13_vehicle_wall/proc/get_interior_icon_state()
	return interior_icon_state

/// Keeps Civ13's 96x96 hull art outside while leaving a compact, clickable cabin edge inside.
/obj/structure/window/ms13_vehicle_wall/proc/make_full_hull_exterior()
	if(!full_hull_art || exterior_image)
		return
	exterior_icon = icon
	exterior_broken_icon = broken_icon
	exterior_icon_state = icon_state
	exterior_pixel_x = pixel_x
	exterior_pixel_y = pixel_y
	exterior_image = image(icon = exterior_icon, loc = src, icon_state = exterior_icon_state, layer = layer, dir = dir)
	exterior_image.plane = GAME_PLANE
	exterior_image.mouse_opacity = MOUSE_OPACITY_ICON
	GLOB.ms13_vehicle_exterior_part_images |= exterior_image
	for(var/client/viewer as anything in GLOB.clients)
		viewer.images |= exterior_image
	icon = 'mojave/icons/objects/vehicles_ground/vehicleparts.dmi'
	icon_state = get_interior_icon_state()
	pixel_x = 0
	pixel_y = 0
	sync_exterior_image()

/obj/structure/window/ms13_vehicle_wall/proc/sync_exterior_image()
	if(!exterior_image)
		return
	exterior_image.icon = has_broken_art() ? exterior_broken_icon : exterior_icon
	exterior_image.icon_state = exterior_icon_state
	exterior_image.dir = dir
	exterior_image.pixel_x = exterior_pixel_x
	exterior_image.pixel_y = exterior_pixel_y
	exterior_image.color = color
	exterior_image.alpha = alpha
	// The image carries the hull art's own offset; the plate sits on the panel regardless.
	exterior_image.overlays = addon ? list(addon_appearance(-exterior_pixel_x, -exterior_pixel_y)) : list()

TYPEINFO_DEF(/obj/item/ms13_vehicle_armor)
	default_armor = list(BLUNT = 50, PUNCTURE = ARMOR_RIFLES, SLASH = 50, LASER = 30, ENERGY = 20, BOMB = 40, BIO = 100, FIRE = 60, ACID = 40)
	default_subarmor = list(CUTTING = 10)

/// Add-on armor for a vehicle hull. Use it on an outer hull panel to bolt it on; a crowbar prises it off again.
/obj/item/ms13_vehicle_armor
	name = "steel appliqué plate"
	desc = "A slab of armor plate cut to bolt over a vehicle's hull. It takes each hit before the panel beneath it. Use it on an outer hull panel to fit it."
	icon = 'mojave/icons/objects/materials.dmi'
	icon_state = "sheet-scrap_3"
	w_class = WEIGHT_CLASS_HUGE
	max_integrity = 600
	/// Tint of the plate where it sits on the hull.
	var/plate_color = "#5d5d58"
	var/obj/structure/window/ms13_vehicle_wall/mounted_on

/obj/item/ms13_vehicle_armor/Destroy()
	mounted_on?.remove_addon()
	return ..()

TYPEINFO_DEF(/obj/item/ms13_vehicle_armor/ceramic)
	default_armor = list(BLUNT = 50, PUNCTURE = ARMOR_HEAVY_RIFLES + 30, SLASH = 70, LASER = 70, ENERGY = 50, BOMB = 50, BIO = 100, FIRE = 80, ACID = 60)
/// Hard against shot, brittle against blows.
/obj/item/ms13_vehicle_armor/ceramic
	name = "ceramic add-on armor module"
	desc = "Ceramic tiles in a composite backing, made to bolt over a hull. Very hard against shot, but blows shatter it. Use it on an outer hull panel to fit it."
	max_integrity = 300
	plate_color = "#b3a47f"

/// Bolts plate_type over every outer hull panel, as a factory up-armor kit would.
/datum/ms13_ground_vehicle/proc/fit_addon_armor(plate_type)
	for(var/obj/structure/window/ms13_vehicle_wall/wall as anything in walls)
		if(wall.exterior && !wall.addon)
			wall.fit_addon(new plate_type(wall))

/proc/ms13_icon_has_state(icon_file, state)
	return state in icon_states_cached(icon_file)

/obj/structure/window/ms13_vehicle_wall/proc/finish_mount()
	return

/obj/structure/window/ms13_vehicle_wall/update_integrity(new_value, damage_flag = NONE, allow_break = TRUE)
	. = ..()
	if(exterior)
		parent_frame?.update_roof_damage()

/obj/structure/window/ms13_vehicle_wall/Destroy()
	destroy_mounted_equipment()
	if(addon)
		var/obj/item/ms13_vehicle_armor/plate = addon
		remove_addon()
		plate.forceMove(drop_location())
	var/datum/ms13_ground_vehicle/vehicle = parent_frame?.vehicle
	if(exterior_image)
		GLOB.ms13_vehicle_exterior_part_images -= exterior_image
		for(var/client/viewer as anything in GLOB.clients)
			viewer.images -= exterior_image
		exterior_image = null
	if(parent_frame && exterior)
		parent_frame.roof_hull_breached = TRUE
		parent_frame.update_roof_damage()
	vehicle?.walls -= src
	LAZYREMOVE(parent_frame?.mounted_walls, src)
	vehicle?.update_interior_masks()
	parent_frame = null
	return ..()

/// Accessories use their frame offsets and facing as the mounting edge, not sprite pixel offsets.
/obj/structure/window/ms13_vehicle_wall/proc/destroy_mounted_equipment()
	var/datum/ms13_ground_vehicle/vehicle = parent_frame?.vehicle
	if(!exterior || !vehicle)
		return
	for(var/obj/structure/ms13_vehicle_part/exterior_equipment/part in vehicle.parts.Copy())
		if(part.forward_offset == forward_offset && part.right_offset == right_offset && part.dir == dir)
			part.lose_support()

/**
 * A solid hull panel instead of a see-through pane. It keeps the border-object mechanic for movement
 * and gunfire. Interior clients mask sight rays which cross this boundary; native opacity cannot be
 * used because BYOND applies it to the whole frame tile. The frame roof covers outside viewers.
 */
/obj/structure/window/ms13_vehicle_wall/solid
	name = "vehicle hull plating"
	desc = "A solid section of vehicle armor plating."
	icon_state = "c_armoredwall"
	blocks_vision = TRUE
	bullet_damage_ratio = 0.3
	broken_fallback_state = "c_armoredwall"
	interior_icon_state = "c_armoredwall"

/**
 * A bulkhead between two cabin tiles. Sits under the roof so outsiders never see it, and doesn't count
 * toward hull damage on the roof art.
 */
/obj/structure/window/ms13_vehicle_wall/solid/interior
	name = "bulkhead"
	desc = "A thin steel partition inside the vehicle."
	icon_state = "c_thin"
	layer = ABOVE_MOB_LAYER
	max_integrity = 200
	exterior = FALSE

/** A cabin access panel, e.g. into the engine bay. */
/obj/structure/window/ms13_vehicle_wall/solid/door/interior
	name = "access panel"
	desc = "A bolted panel between compartments. Click to open or close it."
	icon_state = "c_door"
	open_icon_state = "c_thin"
	layer = ABOVE_MOB_LAYER
	max_integrity = 200
	exterior = FALSE

/** A window with manually-operated armored shutters. It remains a normal window while open. */
/obj/structure/window/ms13_vehicle_wall/shuttered
	name = "shuttered vehicle window"
	desc = "A vehicle window fitted with sliding armored shutters. Click to open or close them."
	var/shutters_closed = FALSE
	var/open_icon_state
	var/closed_icon_state = "c_armoredwall"

/obj/structure/window/ms13_vehicle_wall/shuttered/finish_mount()
	// Remounted, it keeps the art it was first fitted with.
	open_icon_state ||= icon_state

/obj/structure/window/ms13_vehicle_wall/shuttered/attack_hand(mob/living/user, list/modifiers)
	if(user.combat_mode)
		return ..()
	shutters_closed = !shutters_closed
	blocks_vision = shutters_closed
	icon_state = shutters_closed ? closed_icon_state : open_icon_state
	update_appearance()
	parent_frame?.vehicle?.update_interior_masks()
	var/third_person_action = shutters_closed ? "closes" : "opens"
	var/second_person_action = shutters_closed ? "close" : "open"
	user.visible_message(span_notice("[user] [third_person_action] [src]'s shutters."), span_notice("You [second_person_action] [src]'s shutters."))
	playsound(src, 'sound/machines/door_open.ogg', 35, TRUE)
	return TRUE

/**
 * A manually-operated door mounted in place of a hull panel - same border mechanic as the rest of the
 * hull, just with toggleable density/vision blocking so it can actually be walked through. Left-click toggles
 * it open/closed (matching the base window's own attack_hand() combat_mode split - a combat-mode click
 * still bashes it like any other wall instead of opening it).
 */
/obj/structure/window/ms13_vehicle_wall/solid/door
	name = "vehicle door"
	desc = "A hinged section of the vehicle's hull. Click to open or close it."
	icon_state = "c_door"
	/// Icon state to show while open - c_thin is the closest thing this sheet has to an empty doorway.
	/// Null keeps the closed art.
	var/open_icon_state = "c_thin"
	var/closed_icon_state
	var/opened = FALSE
	/// Latched shut, so it won't open by hand. Right-click it from inside the vehicle to work the latch.
	var/locked = FALSE
	/// Also worked from the driver's controls, together with every other powered door aboard.
	var/powered = FALSE

/obj/structure/window/ms13_vehicle_wall/solid/door/attack_hand(mob/living/user, list/modifiers)
	if(user.combat_mode)
		return ..()
	if(locked)
		balloon_alert(user, "locked!")
		playsound(src, 'mojave/sound/ms13effects/door_locked.ogg', 20, TRUE)
		return TRUE
	toggle(user)
	return TRUE

/obj/structure/window/ms13_vehicle_wall/solid/door/attack_hand_secondary(mob/user, list/modifiers)
	var/datum/ms13_ground_vehicle/vehicle = parent_frame?.vehicle
	if(!vehicle || get_ms13_ground_vehicle_at(user) != vehicle || (user in vehicle.underneath))
		return ..()
	if(opened)
		balloon_alert(user, "close it first!")
	else
		set_locked(!locked, user)
	return SECONDARY_ATTACK_CANCEL_ATTACK_CHAIN

/// A wrecked power door's motor gives out: it slides open, unlocked, and jams there until it's repaired.
/obj/structure/window/ms13_vehicle_wall/solid/door/atom_break(damage_flag)
	. = ..()
	if(powered)
		set_locked(FALSE)
		open()

/// Only a shut door locks. FALSE if nothing changed.
/obj/structure/window/ms13_vehicle_wall/solid/door/proc/set_locked(lock, mob/user)
	if(locked == lock || (lock && opened))
		return FALSE
	locked = lock
	if(user)
		balloon_alert(user, locked ? "locked" : "unlocked")
	playsound(src, 'mojave/sound/ms13effects/lock_close.ogg', 40, TRUE)
	return TRUE

/obj/structure/window/ms13_vehicle_wall/solid/door/examine(mob/user)
	. = ..()
	. += span_notice("It's [locked ? "locked" : "unlocked"]. Right-click it from inside to [locked ? "unlock" : "lock"] it.")
	if(powered)
		. += hull_broken ? span_warning("Its motor is wrecked, and it's jammed open.") : span_notice("The driver's controls open, close and lock it.")

/obj/structure/window/ms13_vehicle_wall/solid/door/proc/toggle(mob/user)
	if(opened)
		close(user)
	else
		open(user)

/obj/structure/window/ms13_vehicle_wall/solid/door/finish_mount()
	closed_icon_state ||= icon_state

/obj/structure/window/ms13_vehicle_wall/solid/door/proc/open(mob/user)
	if(opened)
		return
	opened = TRUE
	set_density(FALSE)
	blocks_vision = FALSE
	icon_state = open_icon_state || closed_icon_state
	update_appearance()
	parent_frame?.vehicle?.update_interior_masks()
	if(user)
		user.visible_message(span_notice("[user] opens [src]."), span_notice("You open [src]."))
	playsound(src, 'sound/machines/door_open.ogg', 50, TRUE)

/obj/structure/window/ms13_vehicle_wall/solid/door/proc/close(mob/user)
	if(!opened)
		return
	if(powered && hull_broken)
		if(user)
			balloon_alert(user, "jammed open!")
		return
	opened = FALSE
	set_density(TRUE)
	blocks_vision = TRUE
	icon_state = closed_icon_state
	update_appearance()
	parent_frame?.vehicle?.update_interior_masks()
	if(user)
		user.visible_message(span_notice("[user] closes [src]."), span_notice("You close [src]."))
	playsound(src, 'sound/machines/door_close.ogg', 50, TRUE)

/obj/structure/window/ms13_vehicle_wall/solid/door/get_interior_icon_state()
	return opened ? "c_thin" : interior_icon_state

/// A powered sliding door. By hand it works like any door.
/obj/structure/window/ms13_vehicle_wall/solid/door/power
	name = "power door"
	desc = "A powered sliding door. Click to open or close it."
	powered = TRUE

/// The powered doors aboard, which the driver's controls work together.
/datum/ms13_ground_vehicle/proc/power_doors()
	. = list()
	for(var/obj/structure/window/ms13_vehicle_wall/solid/door/door in walls)
		if(door.powered)
			. += door

/// Works every powered door at once, off the battery: "open" unlocks them first, "lock" shuts them first.
/datum/ms13_ground_vehicle/proc/work_power_doors(action, mob/user)
	var/list/doors = power_doors()
	if(!length(doors) || !use_battery(length(doors)))
		if(user)
			to_chat(user, span_warning("The doors don't answer. Check the ignition and the battery."))
		return FALSE
	for(var/obj/structure/window/ms13_vehicle_wall/solid/door/door as anything in doors)
		switch(action)
			if("open")
				door.set_locked(FALSE)
				door.open()
			if("close")
				door.close()
			if("lock")
				door.close()
				door.set_locked(TRUE)
			if("unlock")
				door.set_locked(FALSE)
	return TRUE

// Civ13 96x96 hull plating (soviet_vehicles.dm). The art is drawn centered on its tile and has damaged
// counterparts under the same names.

TYPEINFO_DEF(/obj/structure/window/ms13_vehicle_wall/civ96) // mt lb armor
	default_armor = list(BLUNT = 50, PUNCTURE = ARMOR_VEHICLE_MID_MILITARY, SLASH = 75, LASER = 50, ENERGY = 40, BOMB = 30, BIO = 100, FIRE = 60, ACID = 50)

/// A vision block or firing port: you only see out with your face to it, and it lets almost no light in.
/obj/structure/window/ms13_vehicle_wall/civ96
	name = "vision port"
	desc = "A thick armored vision block."
	icon = 'mojave/icons/objects/vehicles_ground/civ_hulls96.dmi'
	broken_icon = 'mojave/icons/objects/vehicles_ground/civ_hulls96_damaged.dmi'
	pixel_x = -32
	pixel_y = -32
	max_integrity = 500
	light_proof = TRUE
	vision_range = 0
	bullet_damage_ratio = 0.3
	full_hull_art = TRUE

TYPEINFO_DEF(/obj/structure/window/ms13_vehicle_wall/solid/civ96) // mt lb armor
	default_armor = list(BLUNT = 50, PUNCTURE = ARMOR_VEHICLE_MID_MILITARY, SLASH = 75, LASER = 70, ENERGY = 50, BOMB = 40, BIO = 100, FIRE = 60, ACID = 60)

/// Light armor: stops rifle rounds, not heavy machine guns.
/obj/structure/window/ms13_vehicle_wall/solid/civ96
	name = "armor plating"
	icon = 'mojave/icons/objects/vehicles_ground/civ_hulls96.dmi'
	broken_icon = 'mojave/icons/objects/vehicles_ground/civ_hulls96_damaged.dmi'
	pixel_x = -32
	pixel_y = -32
	max_integrity = 1000
	bullet_damage_ratio = 0.25
	full_hull_art = TRUE

TYPEINFO_DEF(/obj/structure/window/ms13_vehicle_wall/solid/civ96/tank)
	default_armor = list(BLUNT = 95, PUNCTURE = ARMOR_VEHICLE_HEAVY_MILITARY, SLASH = 100, LASER = 90, ENERGY = 70, BOMB = 70, BIO = 100, FIRE = 80, ACID = 80)

/// Tank armor stops every gun round, up to a gauss slug, but hits still wear it down.
/obj/structure/window/ms13_vehicle_wall/solid/civ96/tank
	name = "tank armor"
	max_integrity = 3000
	bullet_damage_ratio = 0.05

TYPEINFO_DEF(/obj/structure/window/ms13_vehicle_wall/solid/door/civ96) // mt lb armor
	default_armor = list(BLUNT = 50, PUNCTURE = ARMOR_VEHICLE_MID_MILITARY, SLASH = 75, LASER = 70, ENERGY = 50, BOMB = 40, BIO = 100, FIRE = 60, ACID = 60)

/// A hull hatch. Keeps its art while open, drawn faint so it's still there to click shut.
/obj/structure/window/ms13_vehicle_wall/solid/door/civ96
	name = "hatch"
	desc = "A heavy armored hatch. Click to open or close it."
	icon = 'mojave/icons/objects/vehicles_ground/civ_hulls96.dmi'
	broken_icon = 'mojave/icons/objects/vehicles_ground/civ_hulls96_damaged.dmi'
	pixel_x = -32
	pixel_y = -32
	open_icon_state = null
	max_integrity = 900
	bullet_damage_ratio = 0.25
	full_hull_art = TRUE
	interior_icon_state = "c_door"

/obj/structure/window/ms13_vehicle_wall/solid/door/civ96/open(mob/user)
	. = ..()
	alpha = opened ? 90 : 255
	update_appearance()

/obj/structure/window/ms13_vehicle_wall/solid/door/civ96/close(mob/user)
	. = ..()
	alpha = opened ? 90 : 255
	update_appearance()

TYPEINFO_DEF(/obj/structure/window/ms13_vehicle_wall/solid/door/civ96/tank)
	default_armor = list(BLUNT = 95, PUNCTURE = ARMOR_VEHICLE_HEAVY_MILITARY, SLASH = 100, LASER = 90, ENERGY = 70, BOMB = 70, BIO = 100, FIRE = 80, ACID = 80)

/obj/structure/window/ms13_vehicle_wall/solid/door/civ96/tank
	max_integrity = 2000
	bullet_damage_ratio = 0.05

#ifdef UNIT_TESTS
/datum/unit_test/ms13_vehicle_hull_clicks
	name = "VEHICLES: Hull doors and shutters take real clicks, on a plane the client lets clicks reach"

/datum/unit_test/ms13_vehicle_hull_clicks/Run()
	var/atom/movable/screen/plane_master/seethrough/shared_master = /atom/movable/screen/plane_master/seethrough
	if(initial(shared_master.mouse_opacity) == MOUSE_OPACITY_TRANSPARENT)
		Fail("The plane vehicle hulls are drawn on ignores clicks again.")
	var/datum/space_level/level = SSmapping.add_new_zlevel("Hull clicks", list())
	for(var/turf/ground in block(locate(20, 20, level.z_value), locate(50, 50, level.z_value)))
		ground.ChangeTurf(/turf/open/floor/plating)
	var/obj/structure/ms13_vehicle_frame/armored_truck_front_left/pivot = allocate(/obj/structure/ms13_vehicle_frame/armored_truck_front_left, locate(35, 35, level.z_value))
	var/obj/structure/window/ms13_vehicle_wall/solid/door/door
	var/obj/structure/window/ms13_vehicle_wall/shuttered/shuttered
	for(var/obj/structure/window/ms13_vehicle_wall/wall as anything in pivot.vehicle.walls)
		if(istype(wall, /obj/structure/window/ms13_vehicle_wall/solid/door))
			door = wall
		else if(istype(wall, /obj/structure/window/ms13_vehicle_wall/shuttered))
			shuttered = wall
	var/mob/living/carbon/human/consistent/user = allocate(/mob/living/carbon/human/consistent, locate(25, 25, level.z_value))
	for(var/from_outside in list(FALSE, TRUE))
		user.forceMove(from_outside ? get_step(door, door.dir) : get_turf(door))
		door.close(user)
		click_wrapper(user, door)
		if(!door.opened)
			Fail("Clicking a vehicle door did nothing (from outside: [from_outside]).")
		user.forceMove(from_outside ? get_step(shuttered, shuttered.dir) : get_turf(shuttered))
		var/was_closed = shuttered.shutters_closed
		click_wrapper(user, shuttered)
		if(shuttered.shutters_closed == was_closed)
			Fail("Clicking vehicle shutters did nothing (from outside: [from_outside]).")
	for(var/atom/movable/part as anything in (pivot.vehicle.get_all_parts() | pivot.vehicle.get_manifest()))
		qdel(part)
#endif
