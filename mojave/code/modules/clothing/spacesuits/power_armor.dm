//Generic power armor helmet
TYPEINFO_DEF(/obj/item/clothing/head/helmet/space/hardsuit/ms13/power_armor)
	default_armor = list(BLUNT = 0, PUNCTURE = 0, LASER = 0, ENERGY = 0, BOMB = 0, BIO = 0,  FIRE = 0, ACID = 0)

/obj/item/clothing/head/helmet/space/hardsuit/ms13/power_armor
	name = "Generic Power Armor Helmet"
	desc = "A helmet belonging to Power Armor"
	icon = 'mojave/icons/mob/large-worn-icons/32x48/head.dmi'
	worn_icon = 'mojave/icons/mob/large-worn-icons/32x48/head.dmi'
	icon_state = "null"
	basestate = "helmet"
	strip_delay = 15 SECONDS
	max_integrity = 500
	resistance_flags = FIRE_PROOF | ACID_PROOF
	worn_x_dimension = 32
	worn_y_dimension = 48
	worn_y_offset = 2
	clothing_flags = STOPSPRESSUREDAMAGE | THICKMATERIAL | SNUG_FIT | BLOCKS_SHOVE_KNOCKDOWN
	// Seen out of through a visor: a step less than its wearer's own eyes, so a sharp-eyed soldier sees more.
	fov_visor_steps = 1
	var/obj/item/radio/headset/ms13/powerarmor/radio //Instantiated radio
	var/radiotype = /obj/item/radio/headset/ms13/powerarmor //Typepath of the radio
	actions_types = list(/datum/action/item_action/toggle_helmet_light) //New ability to modify the radio's settings

//No touchy
/obj/item/clothing/head/helmet/space/hardsuit/ms13/power_armor/Initialize()
	. = ..()
	interaction_flags_item &= ~INTERACT_ITEM_ATTACK_HAND_PICKUP
	ADD_TRAIT(src, TRAIT_NODROP, STICKY_NODROP) //Somehow it's stuck to your body, no questioning.
	radio = new radiotype(src)
	AddElement(/datum/element/radiation_protected_clothing)
	// AI EDIT: disabled, not fixed - see the note on /obj/item/clothing/head/helmet/ms13/init_fov() in helmet.dm

/obj/item/clothing/head/helmet/space/hardsuit/ms13/power_armor/Destroy()
	suit?.helmet = null
	suit = null
	. = ..()

/obj/item/clothing/head/helmet/space/hardsuit/ms13/power_armor/take_damage(damage_amount, damage_type = BRUTE, damage_flag = NONE, sound_effect = TRUE, attack_dir, armor_penetration = 0, allow_break = TRUE, def_zone)
	if(!uses_integrity)
		CRASH("[src] had /atom/proc/take_damage() called on it without it being a type that has uses_integrity = TRUE!")
	if(QDELETED(src))
		CRASH("[src] taking damage after deletion")
	if(atom_integrity <= 0)
		return damage_amount
	if(sound_effect)
		play_attack_sound(damage_amount, damage_type, damage_flag)
	if(resistance_flags & INDESTRUCTIBLE)
		return
	damage_amount = run_atom_subarmor(damage_amount, damage_type, damage_flag, attack_dir, armor_penetration)
	if(damage_amount < DAMAGE_PRECISION)
		return
	if(SEND_SIGNAL(src, COMSIG_ATOM_TAKE_DAMAGE, damage_amount, damage_type, damage_flag, sound_effect, attack_dir, armor_penetration) & COMPONENT_NO_TAKE_DAMAGE)
		return

	. = damage_amount

	update_integrity(atom_integrity - damage_amount)

	//BREAKING
	if(allow_break && integrity_failure && atom_integrity <= integrity_failure * max_integrity)
		atom_break(damage_flag)

	if(atom_integrity <= 0)
		atom_destruction(damage_flag)

/obj/item/clothing/head/helmet/space/hardsuit/ms13/power_armor/atom_break(damage_flag)
	. = ..()

/obj/item/clothing/head/helmet/space/hardsuit/ms13/power_armor/atom_destruction(damage_flag)
	return

/obj/item/clothing/head/helmet/space/hardsuit/ms13/power_armor/get_examine_string(mob/user, thats, damage = TRUE)
	var/damage_txt = ""
	if(damage)
		if(atom_integrity <= 0)
			damage_txt ="This part is broken"
		if(atom_integrity > 0 && (atom_integrity < (max_integrity / 3)))
			damage_txt ="This part is heavily damaged"
		if((atom_integrity > (max_integrity / 3)) && (atom_integrity < (max_integrity * (2/3))))
			damage_txt = "This part is damaged"
		if((atom_integrity > (max_integrity * (2/3))) && (atom_integrity < max_integrity))
			damage_txt = "This part is lightly damaged"
		if(atom_integrity == max_integrity)
			damage_txt = "This part is not damaged"
	return "[icon2html(src, user)] [thats? "That's ":""][get_examine_name(user)]. [damage_txt]"

/obj/item/radio/headset/ms13/
	force_superspace = TRUE // ignore tcoms and zlevels

/obj/item/radio/headset/ms13/powerarmor
	name = "integrated power armor headset"
	actions_types = list(/datum/action/item_action/toggle_radio)
	icon = 'mojave/icons/objects/tools/tools_inventory.dmi'
	icon_state = "handradio"
	subspace_transmission = FALSE
	freerange = TRUE

/obj/item/radio/headset/ms13/powerarmor/Initialize()
	. = ..()
	interaction_flags_item &= ~INTERACT_ITEM_ATTACK_HAND_PICKUP

/obj/item/radio/headset/ms13/powerarmor/attackby(obj/item/I, mob/user, params)
	return

/obj/item/radio/headset/ms13/powerarmor/ui_action_click(mob/user, action)
    if(istype(action, /datum/action/item_action/toggle_radio))
        ui_interact(user)

/obj/item/radio/headset/ms13/powerarmor/t45
    name = "integrated T-45D power armor radio"
    desc = "A mediocre quality radio internally attached to a T-45D power armor helmet."
    radio_broadcast = RADIOSTATIC_MEDIUM

/obj/item/radio/headset/ms13/powerarmor/t51
    name = "integrated T-51B power armor radio"
    desc = "A high quality radio internally attached to a T-51B power armor helmet."
    radio_broadcast = RADIOSTATIC_LIGHT

/obj/item/radio/headset/ms13/powerarmor/advanced
	name = "integrated advanced power armor radio"
	desc = "A high quality radio internally attached to a advanced power armor helmet."
	radio_broadcast = RADIOSTATIC_HEAVY

//Click the ability to access the settings of the integrated radio
/datum/action/item_action/toggle_radio
	name = "Toggle Internal Radio Settings"

//Frame power armor based off of the hardsuit
TYPEINFO_DEF(/obj/item/clothing/suit/space/hardsuit/ms13/power_armor)
	default_armor = list(BLUNT = 0, PUNCTURE = 0, LASER = 0, ENERGY = 0, BOMB = 0, BIO = 0,  FIRE = 0, ACID = 0)

/obj/item/clothing/suit/space/hardsuit/ms13/power_armor
	ballistic_armor = /datum/ballistic_armor/pa_underlayer
	name = "Power Armor"
	desc = "A power armour frame. It is capable of accepting any armor module with a bit of elbow grease."
	icon = 'mojave/icons/mob/large-worn-icons/32x48/armor.dmi'
	worn_icon = 'mojave/icons/mob/large-worn-icons/32x48/armor.dmi'
	icon_state = "frame"
	worn_icon_state = "frame"
	density = TRUE //It's a suit of armor man
	anchored = TRUE
	allowed = list(/obj/item)
	strip_delay = 15 SECONDS
	integrity_failure = 0.5
	max_integrity = 450
	resistance_flags = FIRE_PROOF | ACID_PROOF
	subarmor = list(SUBARMOR_FLAGS = NONE, \
					EDGE_PROTECTION = CLASS2_EDGE, \
					CRUSHING = CLASS2_CRUSH, \
					CUTTING = CLASS2_CUT, \
					PIERCING = CLASS2_PIERCE, \
					IMPALING = CLASS2_STAB, \
					LASER = CLASS2_LASER, \
					ENERGY = CLASS1_PLASMA, \
					FIRE = CLASS2_FIRE)

	var/list/module_armor = list(
		BODY_ZONE_HEAD = null,
		BODY_ZONE_CHEST = null,
		BODY_ZONE_L_ARM = null,
		BODY_ZONE_R_ARM = null,
		BODY_ZONE_L_LEG = null,
		BODY_ZONE_R_LEG = null
	)
	actions_types = null //No helmet toggle, sorry dude
	worn_x_dimension = 32
	worn_y_dimension = 20
	helmettype = null //no helmet; default PA is frame = /obj/item/clothing/head/helmet/space/hardsuit/power_armor
	clothing_traits = list()
	item_flags = NO_PIXEL_RANDOM_DROP
	ms13_flags_1 = LOCKABLE_1
	clothing_flags = LARGE_WORN_ICON | STOPSPRESSUREDAMAGE | THICKMATERIAL | SNUG_FIT | BLOCKS_SHOVE_KNOCKDOWN
	slowdown = 1.55
	/// Stands in for its wearer's Strength: past what any person reaches (SPECIAL_MAXIMUM), whoever's inside.
	var/strength = 13
	/// Literally just whether or not we allow fatties to wear this power armor
	var/no_fatties = TRUE
	var/mob/listeningTo
	var/obj/structure/ms13/pa_jack/link_to
	var/list/actions_modules = list()
	COOLDOWN_DECLARE(jostle_cooldown)

/obj/item/clothing/suit/space/hardsuit/ms13/power_armor/Initialize()
	. = ..()
	interaction_flags_item &= ~INTERACT_ITEM_ATTACK_HAND_PICKUP
	ADD_TRAIT(src, TRAIT_NODROP, STICKY_NODROP) //Somehow it's stuck to your body, no questioning.
	AddElement(/datum/element/radiation_protected_clothing)
	RegisterSignal(src, COMSIG_ATOM_CAN_BE_GRABBED, PROC_REF(reject_pulls))

	for(var/i in module_armor)
		if(isnull(module_armor[i]))
			continue
		if(i == BODY_ZONE_HEAD)
			var/type = module_armor[i]
			var/obj/item/ms13/power_armor/head/H = new type(null)
			module_armor[i] = H
			helmettype = H.type_helmet
			MakeHelmet()
			continue
		var/type = module_armor[i]
		var/obj/item/ms13/power_armor/PA_part = new type(null)
		PA_part.frame = src
		module_armor[i] = PA_part
		var/icon/PA = new(icon, icon_state = PA_part.icon_state_pa)
		add_overlay(PA)

		for(var/k in PA_part.modules)
			if(isnull(PA_part.modules[k]))
				continue
			var/obj/item/ms13/pa_module/PA_m = PA_part.modules[k]
			PA_m.added_to_pa()

/obj/item/clothing/suit/space/hardsuit/ms13/power_armor/Destroy()
	. = ..()
	link_to = null
	for(var/i in module_armor)
		if(isnull(module_armor[i]))
			continue
		qdel(module_armor[i])
	actions_modules = list()
	listeningTo = null
	UnregisterSignal(src, COMSIG_ATOM_CAN_BE_GRABBED)

/obj/item/clothing/suit/space/hardsuit/ms13/power_armor/proc/update_actions()
	actions_modules = null
	for(var/i in module_armor)
		if(isnull(module_armor[i]))
			continue
		var/obj/item/ms13/power_armor/PA = module_armor[i]
		if(PA.actions_modules)
			LAZYINITLIST(actions_modules)
			actions_modules |= PA.actions_modules

/obj/item/clothing/suit/space/hardsuit/ms13/power_armor/proc/update_parts_icons()
	cut_overlays()
	for(var/i in module_armor)
		if(isnull(module_armor[i]))
			continue
		if(i == BODY_ZONE_HEAD)
			continue
		var/obj/item/ms13/power_armor/PA_part = module_armor[i]
		var/icon/PA = new(icon, icon_state = PA_part.icon_state_pa)
		add_overlay(PA)

/obj/item/clothing/suit/space/hardsuit/ms13/power_armor/build_worn_icon(mob/living/carbon/wearer, default_layer = 0, default_icon_file = null, isinhands = FALSE, female_uniform = NO_FEMALE_UNIFORM, override_state = null, override_file = null, fallback = null)
	var/mutable_appearance/standing = ..()
	for(var/i in module_armor)
		if(isnull(module_armor[i]))
			continue
		if(i == BODY_ZONE_HEAD)
			continue
		var/obj/item/ms13/power_armor/PA_part = module_armor[i]
		var/icon/PA = new(icon, icon_state = PA_part.icon_state_pa)
		// AI EDIT: darken a destroyed component's overlay so a broken piece is visibly different -
		// there's no separate "broken" sprite for these, and nothing was refreshing the worn icon
		// when a component's integrity changed at all (see atom_destruction() below).
		if(PA_part.atom_integrity <= 0)
			PA.Blend("#404040", ICON_MULTIPLY)
		standing.overlays.Add(PA)

	return standing

/obj/item/clothing/suit/space/hardsuit/ms13/power_armor/get_examine_string(mob/user, thats, damage = TRUE)
	var/damage_txt = ""
	if(damage)
		if(atom_integrity <= 0)
			damage_txt ="The frame is broken"
		if(atom_integrity > 0 && (atom_integrity < (max_integrity / 3)))
			damage_txt ="The frame is heavily damaged"
		if((atom_integrity > (max_integrity / 3)) && (atom_integrity < (max_integrity * (2/3))))
			damage_txt = "The frame is damaged"
		if((atom_integrity > (max_integrity * (2/3))) && (atom_integrity < max_integrity))
			damage_txt = "The frame is lightly damaged"
		if(atom_integrity == max_integrity)
			damage_txt = "The frame is not damaged"
	return "[icon2html(src, user)] [thats? "That's ":""][get_examine_name(user)]. [damage_txt]"

/obj/item/clothing/suit/space/hardsuit/ms13/power_armor/examine(mob/user)
	. = ..()
	for(var/i in module_armor)
		if(isnull(module_armor[i]))
			continue
		var/obj/item/ms13/power_armor/PA = module_armor[i]
		if(PA.zone == BODY_ZONE_HEAD)
			. +=  "[helmet.get_examine_string(user, TRUE)]"
			continue
		. += "[PA.get_examine_string(user, TRUE)]"
	. += "Alt+left click this power armor to get into and out of it."
	var/mob/living/carbon/carbon_user = user
	if(istype(carbon_user) && (carbon_user.fatness == FATNESS_OBESE))
		. += span_warning("Your fat ass probably won't fit inside.")

/obj/item/clothing/suit/space/hardsuit/ms13/power_armor/mob_can_equip(mob/living/M, mob/living/equipper, slot, disable_warning, bypass_equip_delay_self)
	if((slot == ITEM_SLOT_OCLOTHING) && no_fatties && iscarbon(M))
		var/mob/living/carbon/carbon_fatass = M
		if(carbon_fatass.fatness == FATNESS_OBESE)
			return FALSE
	return ..()

//We want to be able to strip the PA as usual but also have the benefits of NO_DROP to disallow stuff like drag clicking PA into hand slot
/obj/item/clothing/suit/space/hardsuit/ms13/power_armor/canStrip(mob/stripper, mob/owner)
	return !(item_flags & ABSTRACT)

/obj/item/clothing/suit/space/hardsuit/ms13/power_armor/doStrip(mob/stripper, mob/owner)
	GetOutside(owner)
	return TRUE

/obj/item/clothing/suit/space/hardsuit/ms13/power_armor/attackby(obj/item/I, mob/user, params)
	if(I.item_flags & LOCKING_ITEM && ms13_flags_1 & LOCKABLE_1)
		if(lock_locked)
			to_chat(user, span_warning("The [name] already has a lock."))
			return
		if(!can_be_picked)
			return
		var/obj/item/ms13/lock/L = I
		if(!L.lock_open)
			to_chat(user, span_warning("The [name] is closed."))
			return
		if(!user.transferItemToLoc(L, src))
			return
		lock = I
		to_chat(user, span_notice("You attach the [lock.name] to the [name]."))
		update_appearance()
		return
	else if(I.tool_behaviour == TOOL_CROWBAR)
		toggle_spacesuit_cell(user)
		return
	else if(cell_cover_open && istype(I, /obj/item/stock_parts/cell))
		if(cell)
			to_chat(user, span_warning("[src] already has a cell installed."))
			return
		if(user.transferItemToLoc(I, src))
			cell = I
			to_chat(user, span_notice("You successfully install \the [cell] into [src]."))
			return
	else if(istype(I, /obj/item/light) && helmettype)
		if(src == user.get_item_by_slot(ITEM_SLOT_OCLOTHING))
			to_chat(user, span_warning("You cannot replace the bulb in the helmet of [src] while wearing it."))
			return
		if(helmet)
			to_chat(user, span_warning("The helmet of [src] does not require a new bulb."))
			return
		var/obj/item/light/L = I
		if(L.status)
			to_chat(user, span_warning("This bulb is too damaged to use as a replacement!"))
			return
		if(do_after(user, src, 5 SECONDS))
			qdel(I)
			MakeHelmet() // links helmet.suit
			to_chat(user, span_notice("You have successfully repaired [src]'s helmet."))
			new /obj/item/light/bulb/broken(drop_location())
			return
	else if(istype(I, /obj/item/ms13/power_armor))
		if(!link_to)
			to_chat(user, span_warning("You need connect power armor to a jack to modify!"))
			return
		var/obj/item/ms13/power_armor/PA = I
		if(module_armor[PA.zone])
			to_chat(user, span_warning("This module power armor is already in power armor!"))
			return
		playsound(src, 'mojave/sound/ms13effects/crafting/wrenchturn.ogg', 25, TRUE)
		if(do_after(user, user, 5 SECONDS) && user.transferItemToLoc(I, src))
			module_armor[PA.zone] = PA
			if(PA.zone == BODY_ZONE_HEAD)
				helmettype = PA:type_helmet
				MakeHelmet()
			update_actions()
			update_parts_icons()
			PA.frame = src
			for(var/k in PA.modules)
				if(isnull(PA.modules[k]))
					continue
				var/obj/item/ms13/pa_module/PA_m = PA.modules[k]
				PA_m.added_to_pa()
			playsound(src, 'mojave/sound/ms13effects/crafting/wrenchthreeturn.ogg', 25, TRUE)
			to_chat(user, span_notice("You successfully install \the [PA] onto the [src]."))
		return
	else if(I.tool_behaviour == TOOL_WRENCH)
		if(!link_to)
			to_chat(user, span_warning("You need connect the power armor to a jack to modify!"))
			return

		var/list/radial_options = list()
		var/list/part_to_zone = list()
		for(var/i in module_armor)
			if(isnull(module_armor[i]))
				continue
			var/obj/item/ms13/power_armor/PA = module_armor[i]
			radial_options[PA.name] = image(PA.icon, PA.icon_state)
			part_to_zone[PA.name] = PA.zone

		if(!radial_options.len)
			to_chat(user, span_warning("The Power armor doesn't have modules!"))
			return

		var/radial_result = part_to_zone[show_radial_menu(user, src, radial_options, require_near = TRUE, tooltips = TRUE)]
		//var/hand = user.get_empty_held_index_for_side(LEFT_HANDS) || user.get_empty_held_index_for_side(RIGHT_HANDS) // Heavy ahhh armour. Just put it on the ground now fow now
		playsound(src, 'mojave/sound/ms13effects/crafting/wrenchthreeturn.ogg', 25, TRUE)
		if(radial_result && do_after(user, user, 5 SECONDS))
			playsound(src, 'mojave/sound/ms13effects/crafting/wrenchturn.ogg', 25, TRUE)
			var/obj/item/ms13/power_armor/PA = module_armor[radial_result]
			//if(!user.put_in_hand(PA, hand))
			PA.forceMove(user.loc)
			module_armor[radial_result] = null
			if(radial_result == BODY_ZONE_HEAD)
				helmettype = null
				qdel(helmet)
			update_parts_icons()
			PA.frame = null
			for(var/k in PA.modules)
				if(isnull(PA.modules[k]))
					continue
				var/obj/item/ms13/pa_module/PA_m = PA.modules[k]
				PA_m.removed_from_pa()
			to_chat(user, span_notice("You successfully uninstall [PA] from the [src]."))
	else if(I.tool_behaviour == TOOL_WELDER)
		for(var/i in module_armor)
			if(!isnull(module_armor[i]))
				to_chat(user, span_notice("You need to remove all armour from the [src]."))
				return
		if(!(atom_integrity <= max_integrity - 10))
			to_chat(user, span_warning("The [src] doesn't need repairs."))
			return
		var/obj/item/stack/sheet/ms13/scrap_steel/repair_metal = user.is_holding_item_of_type(/obj/item/stack/sheet/ms13/scrap_steel)
		if(!repair_metal)
			to_chat(user, span_warning("You need scrap steel in your other hand to repair [src]."))
			return
		if(!I.tool_start_check(user, amount=1))
			return
		user.visible_message(
			span_notice("[user] begins patching up the [src] with [I]."),
			span_notice("You begin restoring the [src]..."))
		playsound(src, 'mojave/sound/ms13effects/crafting/welding-2.ogg', 45, TRUE)
		if(!I.use_tool(src, user, 1.5 SECONDS, volume=0, amount=1))
			return
		if(!repair_metal.use(1))
			return
		var/was_destroyed = atom_integrity <= 0
		user.visible_message(
			span_notice("[user] fixes up the [src]!"),
			span_notice("You mend the damage of the [src]."))
		repair_damage(25)
		if(was_destroyed)
			var/list/base_subarmor = initial(subarmor)
			subarmor = getSubarmor(arglist(base_subarmor))
			listeningTo?.remove_movespeed_modifier(/datum/movespeed_modifier/ms13/pa_broken)
		playsound(src, 'mojave/sound/ms13effects/crafting/welding-3.ogg', 45, TRUE)
		update_appearance()
		update_overlays()
		listeningTo?.update_worn_oversuit()
		return ..()

/obj/item/clothing/suit/space/hardsuit/ms13/power_armor/take_damage(damage_amount, damage_type = BRUTE, damage_flag = NONE, sound_effect = TRUE, attack_dir, armor_penetration = 0, allow_break = TRUE, def_zone = BODY_ZONE_CHEST)
	if(!uses_integrity)
		CRASH("[src] had /atom/proc/take_damage() called on it without it being a type that has uses_integrity = TRUE!")
	if(QDELETED(src))
		CRASH("[src] taking damage after deletion")
	if(sound_effect)
		play_attack_sound(damage_amount, damage_type, damage_flag)
	if(resistance_flags & INDESTRUCTIBLE)
		return

	if(def_zone == BODY_ZONE_PRECISE_GROIN)
		def_zone = BODY_ZONE_CHEST
	if(def_zone == BODY_ZONE_PRECISE_EYES || def_zone == BODY_ZONE_PRECISE_MOUTH)
		def_zone = BODY_ZONE_HEAD

	if(def_zone == BODY_ZONE_HEAD)
		if(helmet && helmet.get_integrity() > 0)
			var/damage_to_human = - (helmet.get_integrity() - helmet.take_damage(damage_amount, damage_type, damage_flag, null, attack_dir, armor_penetration, allow_break, def_zone))
			return max(0, damage_to_human)
		else
			return damage_amount

	var/obj/item/ms13/power_armor/PA_item = module_armor[def_zone]
	if(istype(PA_item) && PA_item.get_integrity() > 0)
		var/damage_to_frame = - (PA_item.get_integrity() - PA_item.take_damage(damage_amount, damage_type, damage_flag, null, attack_dir, armor_penetration, allow_break, def_zone))
		if(damage_to_frame <= 0)
			return 0
		damage_amount = damage_to_frame

	if(atom_integrity <= 0)
		return damage_amount

	damage_amount = run_atom_subarmor(damage_amount, damage_type, damage_flag, attack_dir, armor_penetration)
	if(damage_amount < DAMAGE_PRECISION)
		return
	if(SEND_SIGNAL(src, COMSIG_ATOM_TAKE_DAMAGE, damage_amount, damage_type, damage_flag, sound_effect, attack_dir, armor_penetration) & COMPONENT_NO_TAKE_DAMAGE)
		return

	. = max(damage_amount - atom_integrity, 0)

	update_integrity(atom_integrity - damage_amount)

	//BREAKING
	if(allow_break && integrity_failure && atom_integrity <= integrity_failure * max_integrity)
		atom_break(damage_flag)

	if(atom_integrity <= 0)
		atom_destruction(damage_flag)

/obj/item/clothing/suit/space/hardsuit/ms13/power_armor/atom_break(damage_flag)
	. = ..()
	if(prob(35)) //SPARK
		do_sparks(2, FALSE, src)

/obj/item/clothing/suit/space/hardsuit/ms13/power_armor/atom_destruction(damage_flag)
	subarmor = subarmor.setRating(NONE, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)
	listeningTo?.add_movespeed_modifier(/datum/movespeed_modifier/ms13/pa_broken)

/obj/item/clothing/suit/space/hardsuit/ms13/power_armor/equipped(mob/living/carbon/human/user, slot)
	if(actions_modules)
		actions = actions_modules
	. = ..()
	if(slot != ITEM_SLOT_OCLOTHING)
		return
	if(!QDELETED(user))
		user.RemoveElement(/datum/element/footstep, FOOTSTEP_MOB_HUMAN, 1, -6, TRUE)
		user.AddElement(/datum/element/footstep, FOOTSTEP_PA, 1, -6, TRUE)
	listeningTo = user
	// How do you buckle a suit of power armor to something?
	user.can_buckle_to = FALSE
	user.base_pixel_y = user.base_pixel_y + 6
	user.pixel_y = user.base_pixel_y
	if(atom_integrity == 0)
		listeningTo.add_movespeed_modifier(/datum/movespeed_modifier/ms13/pa_broken)
	ADD_TRAIT(user, TRAIT_FORCED_STANDING, "power_armor") //It's a suit of armor, it ain't going to fall over just because the pilot is dead
	ADD_TRAIT(user, TRAIT_NO_SLIP_ALL, "power_armor")
	ADD_TRAIT(user, TRAIT_STUNIMMUNE, "power_armor")
	ADD_TRAIT(user, TRAIT_NOMOBSWAP, "power_armor")
	ADD_TRAIT(user, TRAIT_PIERCEIMMUNE, "power_armor")
	ADD_TRAIT(user, TRAIT_QUICKER_CARRY, "power_armor")
	ADD_TRAIT(user, TRAIT_PUSHIMMUNE, "power_armor")
	ADD_TRAIT(user, TRAIT_NON_FLAMMABLE, "power_armor")
	ADD_TRAIT(user, TRAIT_IN_POWERARMOUR, "power_armor")
	ADD_TRAIT(user, TRAIT_SHOVEIMMUNE, "power_armor")
	user.add_movespeed_mod_immunities(src, /datum/movespeed_modifier/pain)
	RegisterSignal(user, COMSIG_MOVABLE_MOVED, PROC_REF(jostle_wounds))
	RegisterSignal(user, COMSIG_ATOM_CAN_BE_GRABBED, PROC_REF(reject_pulls))
	user.special_changed()

/obj/item/clothing/suit/space/hardsuit/ms13/power_armor/unequipped(mob/living/carbon/human/user)
	. = ..()
	// So that you can be buckled again on leaving the suit of armor.
	user.can_buckle_to = TRUE
	user.base_pixel_y = user.base_pixel_y - 6
	user.pixel_y = user.base_pixel_y
	if(!QDELETED(user)) // unequipped by the wearer's own Destroy
		user.RemoveElement(/datum/element/footstep, FOOTSTEP_PA, 1, -6, TRUE)
		user.AddElement(/datum/element/footstep, FOOTSTEP_MOB_HUMAN, 1, -6, TRUE)
	listeningTo.remove_movespeed_modifier(/datum/movespeed_modifier/ms13/pa_broken)
	listeningTo = null
	REMOVE_TRAIT(user, TRAIT_FORCED_STANDING, "power_armor") //It's a suit of armor, it ain't going to fall over just because the pilot is dead
	REMOVE_TRAIT(user, TRAIT_NO_SLIP_ALL, "power_armor")
	REMOVE_TRAIT(user, TRAIT_STUNIMMUNE, "power_armor")
	REMOVE_TRAIT(user, TRAIT_NOMOBSWAP, "power_armor")
	REMOVE_TRAIT(user, TRAIT_PIERCEIMMUNE, "power_armor")
	REMOVE_TRAIT(user, TRAIT_QUICKER_CARRY, "power_armor")
	REMOVE_TRAIT(user, TRAIT_PUSHIMMUNE, "power_armor")
	REMOVE_TRAIT(user, TRAIT_NON_FLAMMABLE, "power_armor")
	REMOVE_TRAIT(user, TRAIT_IN_POWERARMOUR, "power_armor")
	REMOVE_TRAIT(user, TRAIT_SHOVEIMMUNE, "power_armor")
	user.remove_movespeed_mod_immunities(src, /datum/movespeed_modifier/pain)
	UnregisterSignal(user, COMSIG_MOVABLE_MOVED)
	UnregisterSignal(user, COMSIG_ATOM_CAN_BE_GRABBED)
	user.special_changed()

/obj/item/clothing/suit/space/hardsuit/ms13/power_armor/proc/jostle_wounds(mob/living/carbon/human/user, atom/old_loc, direction, forced, list/old_locs, momentum_change)
	SIGNAL_HANDLER
	if(forced || !momentum_change || user.moving_diagonally == SECOND_DIAG_STEP || user.m_intent == MOVE_INTENT_WALK || user.stat != CONSCIOUS || user.buckled || user.throwing || !user.has_gravity() || (user.movement_type & (FLYING | FLOATING)))
		return
	if(!COOLDOWN_FINISHED(src, jostle_cooldown))
		return
	COOLDOWN_START(src, jostle_cooldown, 5 SECONDS)
	if(!prob(user.m_intent == MOVE_INTENT_SPRINT ? 15 : 5))
		return
	var/list/wounds = user.get_wounds()
	shuffle_inplace(wounds)
	for(var/datum/wound/wound as anything in wounds)
		if(wound.damage <= 0 || wound.wound_type == WOUND_BURN || wound.is_surgical() || wound.is_treated() || wound.clamped || !IS_ORGANIC_LIMB(wound.parent))
			continue
		wound.open_wound(min(2, wound.damage * 0.05))
		user.updatehealth()
		to_chat(user, span_warning("The armor's stride jostles your injured [wound.parent.plaintext_zone]!"))
		break

/datum/status_effect/limp/check_step(mob/whocares, OldLoc, Dir, forced)
	if(HAS_TRAIT(owner, TRAIT_IN_POWERARMOUR))
		return
	return ..()

// AI EDIT: COMSIG_ATOM_CAN_BE_PULLED/COMSIG_ATOM_CANT_PULL are the original Mojave Sun signal names (confirmed
// against github.com/Mojave-Sun/mojave-sun-13) - DD's grab system renamed them to
// COMSIG_ATOM_CAN_BE_GRABBED/COMSIG_ATOM_NO_GRAB (code/__DEFINES/dcs/signals/signals_atom/signals_atom_movement.dm),
// same signal shape (sent to the target, blockable by returning the "no" bit).
/obj/item/clothing/suit/space/hardsuit/ms13/power_armor/proc/reject_pulls(datum/source, mob/living/puller)
	SIGNAL_HANDLER
	if(puller != loc) // != the wearer
		to_chat(puller, span_warning("The power armor resists your attempt at pulling it!"))
		return COMSIG_ATOM_NO_GRAB

//No helmet toggles for now when helmet is up
/obj/item/clothing/suit/space/hardsuit/ms13/power_armor/ToggleHelmet()
	if(helmet_on || (helmettype == null))
		return
	return ..()

//Let's get into the power armor (or not)
/obj/item/clothing/suit/space/hardsuit/ms13/power_armor/AltClick(mob/living/carbon/human/user)
	if(ms13_flags_1 & LOCKABLE_1 && lock_locked)
		to_chat(user, span_warning("The [name] is locked."))
		playsound(src, 'mojave/sound/ms13effects/door_locked.ogg', 50, TRUE)
		return
	if(!istype(user))
		return FALSE
	else
		if(user.wear_suit == src)
			to_chat(user, "You begin exiting the [src].")
			if(do_after(user, src, 8 SECONDS, DO_IGNORE_INCAPACITATED) && !density && (get_dist(user, src) <= 1))
				GetOutside(user)
				return TRUE
			return FALSE

	if(!CheckEquippedClothing(user) || get_dist(user, src) > 1 || link_to)
		return FALSE
	if(user.fatness == FATNESS_OBESE)
		to_chat(user, span_warning("Your fat ass is too huge to fit in."))
		return FALSE
	to_chat(user, "You begin entering the [src].")
	if(do_after(user, src, 8 SECONDS) && CheckEquippedClothing(user) && density)
		GetInside(user)
		return TRUE
	return FALSE

//A proc that checks if the user is already wearing clothing that obstructs the equipping of the power armor
/obj/item/clothing/suit/space/hardsuit/ms13/power_armor/proc/CheckEquippedClothing(mob/living/carbon/human/user)
	if(helmet && user.head && (user.head != helmet) || user.wear_suit && (user.wear_suit != src) || user.back || user.belt || user.ears)
		to_chat(user, span_warning("You're unable to climb into the [src] due to already having a helmet, backpack, belt, ear accessories or outer suit equipped!"))
		return FALSE
	return TRUE

//Let's actually get into the power armor
/obj/item/clothing/suit/space/hardsuit/ms13/power_armor/proc/GetInside(mob/living/carbon/human/user)
	if(!istype(user))
		return

	//Nothing can possibly go wrong
	user.dna.species.no_equip_flags += ITEM_SLOT_BACK
	user.dna.species.no_equip_flags += ITEM_SLOT_BELT

	density = FALSE
	anchored = FALSE
	user.visible_message("<span class='warning'>[user] enters the [src]!</span>")
	user.forceMove(get_turf(src))
	user.equip_to_slot_if_possible(src, ITEM_SLOT_OCLOTHING)
	if(helmettype)
		ToggleHelmet()
		var/obj/item/clothing/head/helmet/space/hardsuit/ms13/power_armor/helmet2 = helmet
		if(helmet2?.radio)
			user.equip_to_slot(helmet2.radio, ITEM_SLOT_EARS)
			for(var/X in helmet2.radio.actions)
				var/datum/action/A = X
				A.Grant(user)

//Nevermind let's get out
/obj/item/clothing/suit/space/hardsuit/ms13/power_armor/proc/GetOutside(mob/living/carbon/human/user)
	user.visible_message("<span class='warning'>[user] exits from the [src].</span>")
	playsound(src.loc, 'sound/mecha/mechmove03.ogg', 50, TRUE)
	user.dropItemToGround(src, force = TRUE)
	density = TRUE
	anchored = TRUE
	//Nothing can possibly go wrong
	user.dna.species.no_equip_flags -= ITEM_SLOT_BACK
	user.dna.species.no_equip_flags -= ITEM_SLOT_BELT
	var/obj/item/clothing/head/helmet/space/hardsuit/ms13/power_armor/helmet2 = helmet
	if(helmet2?.radio)
		user.transferItemToLoc(helmet2.radio, helmet)
		for(var/X in helmet2.radio.actions)
			var/datum/action/A = X
			A.Remove(user)

//TODO for later involving integrity and ricochets
// AI EDIT: signature previously inserted an unused "final_block_chance" param before damage (shifting it)
// and dropped block_success - DD's real base is /obj/item/proc/hit_reaction(owner, hitby, attack_text,
// damage, attack_type, block_success). Any caller passing block_success= (named) crashed with "bad arg
// name 'block_success'", aborting the whole hit_reaction() call - including this sparks effect.
/obj/item/clothing/suit/space/hardsuit/ms13/power_armor/hit_reaction(mob/living/carbon/human/owner, atom/movable/hitby, attack_text = "the attack", damage = 0, attack_type = MELEE_ATTACK, block_success = TRUE)
	if(prob(50))
		var/datum/effect_system/spark_spread/spark_system = new /datum/effect_system/spark_spread
		spark_system.start()
	return ..()

// T-51 PA set //
/obj/item/clothing/head/helmet/space/hardsuit/ms13/power_armor/t51
	name = "T-51B Power Armor Helmet"
	desc = "A more advanced helmet for a more advanced piece of power armor. Comes with a high quality headlamp and integrated radio."
	icon_state = "helmet0-t51"
	hardsuit_type = "t51" //Determines used sprites: hardsuit[on]-[type]
	light_outer_range = 4.20
	light_power = 0.9
	light_color = "#d1c58d"
	max_integrity = 340
	radiotype = /obj/item/radio/headset/ms13/powerarmor/t51
	subarmor = list(SUBARMOR_FLAGS = NONE, \
                EDGE_PROTECTION = CLASS4_EDGE, \
                CRUSHING = CLASS5_CRUSH, \
                CUTTING = CLASS5_CUT, \
                PIERCING = CLASS4_PIERCE, \
                IMPALING = CLASS5_STAB, \
                LASER = CLASS4_LASER, \
                ENERGY = CLASS4_PLASMA, \
                FIRE = CLASS5_FIRE)

/obj/item/clothing/suit/space/hardsuit/ms13/power_armor/t51
	module_armor = list(
		BODY_ZONE_HEAD =  /obj/item/ms13/power_armor/head/t51,
		BODY_ZONE_CHEST = /obj/item/ms13/power_armor/chest/t51,
		BODY_ZONE_L_ARM = /obj/item/ms13/power_armor/arm/left/t51,
		BODY_ZONE_R_ARM = /obj/item/ms13/power_armor/arm/right/t51,
		BODY_ZONE_L_LEG = /obj/item/ms13/power_armor/leg/left/t51,
		BODY_ZONE_R_LEG = /obj/item/ms13/power_armor/leg/right/t51
	)

/obj/item/clothing/suit/space/hardsuit/ms13/power_armor/t51/random/Initialize()
	random_type()
	. = ..()

// T-45 PA set //
/obj/item/clothing/head/helmet/space/hardsuit/ms13/power_armor/t45
	name = "T-45D Power Armor Helmet"
	desc = "The helmet to a T-45 powered combat armor suit. Stare your foe down as they can only scrape your paint. Comes with a decent quality headlamp and integrated radio."
	icon_state = "helmet0-t45"
	hardsuit_type = "t45"
	light_outer_range = 4
	light_power = 0.8
	light_color = "#dabc7c"
	max_integrity = 240
	radiotype = /obj/item/radio/headset/ms13/powerarmor/t45
	subarmor = list(SUBARMOR_FLAGS = NONE, \
                EDGE_PROTECTION = CLASS4_EDGE, \
                CRUSHING = CLASS4_CRUSH, \
                CUTTING = CLASS5_CUT, \
                PIERCING = CLASS4_PIERCE, \
                IMPALING = CLASS5_STAB, \
                LASER = CLASS3_LASER, \
                ENERGY = CLASS3_PLASMA, \
                FIRE = CLASS5_FIRE)


/obj/item/clothing/suit/space/hardsuit/ms13/power_armor/t45
	module_armor = list(
		BODY_ZONE_HEAD = /obj/item/ms13/power_armor/head/t45,
		BODY_ZONE_CHEST = /obj/item/ms13/power_armor/chest/t45,
		BODY_ZONE_L_ARM = /obj/item/ms13/power_armor/arm/left/t45,
		BODY_ZONE_R_ARM = /obj/item/ms13/power_armor/arm/right/t45,
		BODY_ZONE_L_LEG = /obj/item/ms13/power_armor/leg/left/t45,
		BODY_ZONE_R_LEG = /obj/item/ms13/power_armor/leg/right/t45
	)

/obj/item/clothing/suit/space/hardsuit/ms13/power_armor/t45/random/Initialize()
	random_type()
	. = ..()

/obj/item/clothing/head/helmet/space/hardsuit/ms13/power_armor/advanced
	name = "Advanced Power Armor Helmet"
	desc = "A more advanced helmet for a more advanced piece of power armor. Comes with a high quality headlamp and integrated radio."
	icon_state = "helmet0-apa"
	hardsuit_type = "advanced" //Determines used sprites: hardsuit[on]-[type]
	actions_types = null // No light for this one. When we get our NV working, we can make it a module and make them usually come with it, though.
	radiotype = /obj/item/radio/headset/ms13/powerarmor/advanced
	subarmor = list(SUBARMOR_FLAGS = NONE, \
                EDGE_PROTECTION = CLASS4_EDGE, \
                CRUSHING = CLASS5_CRUSH, \
                CUTTING = CLASS5_CUT, \
                PIERCING = CLASS5_PIERCE, \
                IMPALING = CLASS5_STAB, \
                LASER = CLASS5_LASER, \
                ENERGY = CLASS4_PLASMA, \
                FIRE = CLASS5_FIRE)

/obj/item/clothing/suit/space/hardsuit/ms13/power_armor/advanced
	ballistic_armor = /datum/ballistic_armor/pa_underlayer/enhanced
	module_armor = list(
		BODY_ZONE_HEAD = /obj/item/ms13/power_armor/head/advanced,
		BODY_ZONE_CHEST = /obj/item/ms13/power_armor/chest/advanced,
		BODY_ZONE_L_ARM = /obj/item/ms13/power_armor/arm/left/advanced,
		BODY_ZONE_R_ARM = /obj/item/ms13/power_armor/arm/right/advanced,
		BODY_ZONE_L_LEG = /obj/item/ms13/power_armor/leg/left/advanced,
		BODY_ZONE_R_LEG = /obj/item/ms13/power_armor/leg/right/advanced
	)

/obj/item/clothing/suit/space/hardsuit/ms13/power_armor/advanced/random/Initialize()
	random_type()
	. = ..()

/obj/item/clothing/suit/space/hardsuit/ms13/power_armor/random/Initialize()
	var/list/L = subtypesof(/obj/item/ms13/power_armor/head)
	var/obj/item/ms13/power_armor/part
	for(var/obj/item/ms13/power_armor/i as anything in L)
		part = new i(null)
		L[i] = part.chance
		qdel(part)

	L["None"] = 60
	var/item = pick_weight(L)
	if(item != "None")
		module_armor[BODY_ZONE_HEAD] = item

	L = subtypesof(/obj/item/ms13/power_armor/leg/left)
	for(var/obj/item/ms13/power_armor/i as anything in L)
		part = new i(null)
		L[i] = part.chance
		qdel(part)

	L["None"] = 60
	item = pick_weight(L)
	if(item != "None")
		module_armor[BODY_ZONE_L_LEG] = item

	L = subtypesof(/obj/item/ms13/power_armor/leg/right)
	for(var/obj/item/ms13/power_armor/i as anything in L)
		part = new i(null)
		L[i] = part.chance
		qdel(part)

	L["None"] = 60
	item = pick_weight(L)
	if(item != "None")
		module_armor[BODY_ZONE_R_LEG] = item

	L = subtypesof(/obj/item/ms13/power_armor/chest)
	for(var/obj/item/ms13/power_armor/i as anything in L)
		part = new i(null)
		L[i] = part.chance
		qdel(part)

	L["None"] = 60
	item = pick_weight(L)
	if(item != "None")
		module_armor[BODY_ZONE_CHEST] = item

	L = subtypesof(/obj/item/ms13/power_armor/arm/left)
	for(var/obj/item/ms13/power_armor/i as anything in L)
		part = new i(null)
		L[i] = part.chance
		qdel(part)

	L["None"] = 60
	item = pick_weight(L)
	if(item != "None")
		module_armor[BODY_ZONE_L_ARM] = item

	L = subtypesof(/obj/item/ms13/power_armor/arm/right)
	for(var/obj/item/ms13/power_armor/i as anything in L)
		part = new i(null)
		L[i] = part.chance
		qdel(part)

	L["None"] = 60
	item = pick_weight(L)
	if(item != "None")
		module_armor[BODY_ZONE_R_ARM] = item


	. = ..()

/obj/item/clothing/suit/space/hardsuit/ms13/power_armor/proc/random_type()
	var/list/L = list(module_armor[BODY_ZONE_HEAD] = 7, "None" = 3)
	var/item = pick_weight(L)
	if(item == "None")
		module_armor[BODY_ZONE_HEAD] = null

	L  = list(module_armor[BODY_ZONE_CHEST] = 7, "None" = 3)
	item = pick_weight(L)
	if(item == "None")
		module_armor[BODY_ZONE_CHEST] = null

	L = list(module_armor[BODY_ZONE_L_ARM] = 7, "None" = 3)
	item = pick_weight(L)
	if(item == "None")
		module_armor[BODY_ZONE_L_ARM] = null

	L = list(module_armor[BODY_ZONE_R_ARM] = 7, "None" = 3)
	item = pick_weight(L)
	if(item == "None")
		module_armor[BODY_ZONE_R_ARM] = null

	L = list(module_armor[BODY_ZONE_L_LEG] = 7, "None" = 3)
	item = pick_weight(L)
	if(item == "None")
		module_armor[BODY_ZONE_L_LEG] = null

	L = list(module_armor[BODY_ZONE_R_LEG] = 7, "None" = 3)
	item = pick_weight(L)
	if(item == "None")
		module_armor[BODY_ZONE_R_LEG] = null


// PA Slowdowns

/datum/movespeed_modifier/ms13/pa_broken
	slowdown = 3

#ifdef UNIT_TESTS
/mob/living/carbon/human/consistent/ms13_multiz_listener/pa/playsound_local(turf/turf_source, soundin, vol, vary, frequency, falloff_exponent, channel, pressure_affected, sound/sound_to_use, max_distance, falloff_distance, distance_multiplier, use_reverb, wait)
	if(findtext("[soundin]", "footsteps/PA/"))
		local_sounds++
	else if(findtext("[soundin]", "footstep/"))
		distant_sounds++
	return TRUE

/datum/unit_test/ms13_pa_movement
	name = "POWER ARMOR: Storage, Footsteps, Pain And Jostling"

/datum/unit_test/ms13_pa_movement/Run()
	var/mob/living/carbon/human/consistent/ms13_multiz_listener/pa/user = allocate(/mob/living/carbon/human/consistent/ms13_multiz_listener/pa, run_loc_floor_bottom_left)
	SSmobs.clients_by_zlevel[user.z] |= user
	var/obj/item/clothing/suit/space/hardsuit/ms13/power_armor/frame = allocate(/obj/item/clothing/suit/space/hardsuit/ms13/power_armor)
	user.equip_to_slot(frame, ITEM_SLOT_OCLOTHING)
	if((user.wear_suit) != (frame))
		Fail("Could not wear the frame.")
	for(var/path in list(/obj/item/storage/ms13, /obj/item/wrench, /obj/item/gun/ballistic))
		var/obj/item/cargo = allocate(path)
		if(!(cargo.mob_can_equip(user, user, ITEM_SLOT_SUITSTORE, TRUE, TRUE)))
			Fail("PA rejected [path] in suit storage.")
		user.equip_to_slot(cargo, ITEM_SLOT_SUITSTORE)
		if((user.s_store) != (cargo))
			Fail("Allowed cargo was not equipped.")
		user.dropItemToGround(cargo, TRUE)
	var/obj/item/oversized = allocate(/obj/item)
	oversized.w_class = WEIGHT_CLASS_HUGE
	if(!(!oversized.mob_can_equip(user, user, ITEM_SLOT_SUITSTORE, TRUE)))
		Fail("PA bypassed the size limit.")
	oversized.w_class = WEIGHT_CLASS_SMALL
	ADD_TRAIT(oversized, TRAIT_NODROP, INNATE_TRAIT)
	if(!(!oversized.mob_can_equip(user, user, ITEM_SLOT_SUITSTORE, TRUE)))
		Fail("PA stored an undroppable item.")
	user.add_or_update_variable_movespeed_modifier(/datum/movespeed_modifier/pain, slowdown = 2)
	if(!(!user.get_movespeed_modifiers()?["/datum/movespeed_modifier/pain"]))
		Fail("Pain still slows a PA wearer.")
	user.set_move_intent(MOVE_INTENT_RUN)
	for(var/step in 1 to 8)
		user.Move(get_step(user, step % 2 ? EAST : WEST))
	if(!(user.local_sounds > 0))
		Fail("Moving in PA produced no heavy footsteps.")
	if((user.distant_sounds) != (0))
		Fail("PA also played normal human footsteps.")
	if((user.getBruteLoss()) != (0))
		Fail("Healthy movement caused an injury.")
	var/obj/item/bodypart/leg = user.get_bodypart(BODY_ZONE_L_LEG)
	leg.receive_damage(20)
	var/datum/wound/wound = leg.wounds[1]
	var/before = wound.damage
	user.set_move_intent(MOVE_INTENT_WALK)
	for(var/step in 1 to 100)
		frame.jostle_cooldown = 0
		SEND_SIGNAL(user, COMSIG_MOVABLE_MOVED, user.loc, EAST, FALSE, null, TRUE)
	if((wound.damage) != (before))
		Fail("Walking aggravated an injury.")
	user.set_move_intent(MOVE_INTENT_SPRINT)
	for(var/step in 1 to 100)
		frame.jostle_cooldown = 0
		SEND_SIGNAL(user, COMSIG_MOVABLE_MOVED, user.loc, EAST, TRUE, null, TRUE)
	if((wound.damage) != (before))
		Fail("Forced movement aggravated an injury.")
	for(var/step in 1 to 1000)
		frame.jostle_cooldown = 0
		SEND_SIGNAL(user, COMSIG_MOVABLE_MOVED, user.loc, EAST, FALSE, null, TRUE)
		if(wound.damage > before)
			break
	if(!(wound.damage > before && wound.damage <= before + 2))
		Fail("Sprinting never aggravated an untreated wound, or did excessive damage.")
	before = wound.damage
	for(var/step in 1 to 100)
		SEND_SIGNAL(user, COMSIG_MOVABLE_MOVED, user.loc, EAST, FALSE, null, TRUE)
	if((wound.damage) != (before))
		Fail("Jostling ignored its cooldown.")
	wound.clamp_wound()
	for(var/step in 1 to 100)
		frame.jostle_cooldown = 0
		SEND_SIGNAL(user, COMSIG_MOVABLE_MOVED, user.loc, EAST, FALSE, null, TRUE)
	if((wound.damage) != (before))
		Fail("Jostling reopened a clamped wound.")
	user.dropItemToGround(frame, TRUE)
	if(!(user.get_movespeed_modifiers()?["/datum/movespeed_modifier/pain"]))
		Fail("Pain slowdown did not return after removing PA.")
	user.local_sounds = 0
	user.distant_sounds = 0
	wound.clamped = FALSE
	for(var/step in 1 to 100)
		frame.jostle_cooldown = 0
		SEND_SIGNAL(user, COMSIG_MOVABLE_MOVED, user.loc, EAST, FALSE, null, TRUE)
	if((wound.damage) != (before))
		Fail("Removed PA still jostled its former wearer.")
	if((user.local_sounds) != (0))
		Fail("Heavy footsteps remained after removing PA.")
	if(!(user.distant_sounds > 0))
		Fail("Normal footsteps were not restored.")
#endif
