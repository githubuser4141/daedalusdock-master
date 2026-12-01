#define MAIN_MODULE_PA "mainmodulepa"
#define PASSIVE_MODULE_PA "passivemodulepa"

/obj/item/ms13/pa_module
	name = "circuit board"
	icon = 'icons/obj/module.dmi'
	icon_state = "circuit_map"
	inhand_icon_state = "electronic"
	lefthand_file = 'icons/mob/inhands/misc/devices_lefthand.dmi'
	righthand_file = 'icons/mob/inhands/misc/devices_righthand.dmi'
	w_class = WEIGHT_CLASS_SMALL
	var/class_type = MAIN_MODULE_PA
	var/list/actions_modules = null
	var/zone = null
	var/obj/item/ms13/power_armor/part_pa = null

/obj/item/ms13/pa_module/proc/added_to_pa()
	return

/obj/item/ms13/pa_module/proc/removed_from_pa()
	return

/obj/item/ms13/pa_module/Initialize(mapload)
	. = ..()
	for(var/i in actions_modules)
		actions_modules -= i
		actions_modules += new i(src)

/obj/item/ms13/pa_module/Destroy(force)
	if(part_pa)
		if(part_pa.modules[class_type] == src)
			part_pa.modules[class_type] = null
		LAZYREMOVE(part_pa.actions_modules, actions_modules)
	removed_from_pa()
	part_pa = null
	QDEL_LIST(actions_modules)
	return ..()

/obj/item/ms13/pa_module/minimap
	name = "Circuit board minimap"
	zone = BODY_ZONE_HEAD

/obj/item/ms13/pa_module/kinesis
	name = "power armor kinesis module"
	desc = "A right-arm gravity manipulator. Toggle Kinesis, then middle-click to grab or launch; right-click to release. It can also drive a manual generator. Uses the armor's cell."
	icon = 'icons/obj/clothing/modsuit/mod_modules.dmi'
	icon_state = "kinesis"
	zone = BODY_ZONE_R_ARM
	actions_modules = list(/datum/action/item_action/ms13_kinesis)
	var/obj/item/mod/module/anomaly_locked/kinesis/power_armor/controller
	var/obj/item/clothing/suit/space/hardsuit/ms13/power_armor/installed_frame

/obj/item/ms13/pa_module/kinesis/Initialize(mapload)
	. = ..()
	controller = new(src)

/obj/item/ms13/pa_module/kinesis/Destroy()
	QDEL_NULL(controller)
	return ..()

/obj/item/ms13/pa_module/kinesis/added_to_pa()
	removed_from_pa()
	installed_frame = part_pa?.frame
	if(!installed_frame)
		return
	RegisterSignal(installed_frame, COMSIG_PARENT_QDELETING, PROC_REF(removed_from_pa))
	installed_frame.update_actions()
	LAZYOR(installed_frame.actions, actions_modules)
	var/mob/living/carbon/human/wearer = installed_frame.loc
	if(istype(wearer) && wearer.wear_suit == installed_frame)
		for(var/datum/action/action as anything in actions_modules)
			action.Grant(wearer)

/obj/item/ms13/pa_module/kinesis/removed_from_pa()
	disable()
	for(var/datum/action/action as anything in actions_modules)
		if(action.owner)
			action.Remove(action.owner)
	if(installed_frame)
		UnregisterSignal(installed_frame, COMSIG_PARENT_QDELETING)
		LAZYREMOVE(installed_frame.actions, actions_modules)
		installed_frame.update_actions()
		installed_frame = null

/obj/item/ms13/pa_module/kinesis/ui_action_click(mob/living/user)
	if(controller.kinesis_user)
		disable()
		balloon_alert(user, "kinesis off")
		return
	controller.kinesis_user = user
	if(!controller.check_power(controller.use_power_cost))
		controller.kinesis_user = null
		balloon_alert(user, "armor unpowered or damaged!")
		return
	RegisterSignal(user, COMSIG_MOB_MIDDLECLICKON, PROC_REF(on_middle_click))
	balloon_alert(user, "kinesis on: middle-click to use")

/obj/item/ms13/pa_module/kinesis/proc/disable()
	if(!controller)
		return
	if(controller.kinesis_user)
		UnregisterSignal(controller.kinesis_user, COMSIG_MOB_MIDDLECLICKON)
	controller.clear_grab(FALSE)
	controller.kinesis_user = null

/obj/item/ms13/pa_module/kinesis/proc/on_middle_click(mob/source, atom/target)
	SIGNAL_HANDLER
	if(!controller.check_power(controller.use_power_cost / 10))
		disable()
		return COMSIG_MOB_CANCEL_CLICKON
	if(COOLDOWN_FINISHED(controller, cooldown_timer))
		controller.use_kinesis(target)
		COOLDOWN_START(controller, cooldown_timer, controller.cooldown_time)
	return COMSIG_MOB_CANCEL_CLICKON

/datum/action/item_action/ms13_kinesis
	name = "Toggle Kinesis"

/datum/action/item_action/ms13_kinesis/Remove(mob/remove_from)
	var/obj/item/ms13/pa_module/kinesis/module = target
	module?.disable()
	return ..()

/// Use the MOD controller's beam, cursor, sounds and throws with the PA cell.
/obj/item/mod/module/anomaly_locked/kinesis/power_armor
	accepted_anomalies = null

/obj/item/mod/module/anomaly_locked/kinesis/power_armor/check_power(amount)
	var/obj/item/ms13/pa_module/kinesis/module = loc
	if(!istype(module) || QDELETED(module.part_pa) || module.loc != module.part_pa)
		return FALSE
	var/obj/item/clothing/suit/space/hardsuit/ms13/power_armor/frame = module.part_pa.frame
	var/mob/living/carbon/human/wearer = kinesis_user
	if(QDELETED(frame) || !istype(wearer) || QDELETED(wearer) || wearer.wear_suit != frame || frame.loc != wearer)
		return FALSE
	if(frame.module_armor[module.part_pa.zone] != module.part_pa || frame.get_integrity() <= 0 || module.part_pa.get_integrity() <= 0)
		return FALSE
	return frame.cell?.charge >= max(amount, 0.01)

/obj/item/mod/module/anomaly_locked/kinesis/power_armor/drain_power(amount)
	if(!check_power(amount))
		return FALSE
	var/obj/item/ms13/pa_module/kinesis/module = loc
	return module.part_pa.frame.cell.use(amount)

/// Heavy things sit anchored at rest, but the frame is stronger than anything with heft.
/obj/item/mod/module/anomaly_locked/kinesis/power_armor/can_grab(atom/target)
	var/obj/heavy = target
	if(isobj(heavy) && heavy.heft && heavy.anchored)
		return !heavy.throwing && heavy.move_resist < MOVE_FORCE_OVERPOWERING
	return ..()

/obj/item/mod/module/anomaly_locked/kinesis/power_armor/grab_atom(atom/movable/target)
	var/obj/heavy = target
	if(isobj(heavy) && heavy.heft)
		heavy.lift()
	return ..()

/obj/item/mod/module/anomaly_locked/kinesis/power_armor/clear_grab(playsound = TRUE)
	var/obj/heavy = grabbed_atom
	. = ..()
	if(isobj(heavy) && heavy.heft)
		heavy.set_down()

/// Stays loose in flight, and comes to rest where it lands.
/obj/item/mod/module/anomaly_locked/kinesis/power_armor/launch(atom/movable/launched_object)
	var/obj/heavy = launched_object
	if(isobj(heavy) && heavy.heft)
		heavy.lift()
		RegisterSignal(heavy, COMSIG_MOVABLE_THROW_LANDED, PROC_REF(launch_landed))
	. = ..()
	if(isobj(heavy) && heavy.heft && !heavy.throwing)
		launch_landed(heavy)

/obj/item/mod/module/anomaly_locked/kinesis/power_armor/proc/launch_landed(obj/heavy)
	SIGNAL_HANDLER
	UnregisterSignal(heavy, COMSIG_MOVABLE_THROW_LANDED)
	heavy.set_down()

#ifdef UNIT_TESTS
/datum/unit_test/ms13_pa_kinesis_heavy
	name = "POWER ARMOR: Kinesis Lifts Heavy Things, Anchored At Rest Or Not, And Really Moves Them"

/datum/unit_test/ms13_pa_kinesis_heavy/Run()
	var/mob/living/carbon/human/ms13_kinesis_test/user = allocate(/mob/living/carbon/human/ms13_kinesis_test, run_loc_floor_bottom_left)
	var/obj/item/clothing/suit/space/hardsuit/ms13/power_armor/frame = allocate(/obj/item/clothing/suit/space/hardsuit/ms13/power_armor, user)
	var/obj/item/ms13/power_armor/arm/right/arm = allocate(/obj/item/ms13/power_armor/arm/right, null)
	frame.module_armor[BODY_ZONE_R_ARM] = arm
	arm.frame = frame
	var/obj/item/ms13/pa_module/kinesis/module = allocate(/obj/item/ms13/pa_module/kinesis, arm)
	arm.modules[MAIN_MODULE_PA] = module
	arm.actions_modules = module.actions_modules.Copy()
	module.part_pa = arm
	user.equip_to_slot_if_possible(frame, ITEM_SLOT_OCLOTHING, disable_warning = TRUE)
	module.added_to_pa()
	module.ui_action_click(user)
	var/obj/item/mod/module/anomaly_locked/kinesis/power_armor/controller = module.controller

	var/atom/movable/screen/fullscreen/cursor_catcher/kinesis/catcher_type = /atom/movable/screen/fullscreen/cursor_catcher/kinesis
	if(initial(catcher_type.icon_state) != "fullscreen_blocker")
		Fail("Kinesis still tints the screen.")

	var/turf/spot = locate(run_loc_floor_bottom_left.x + 1, run_loc_floor_bottom_left.y + 1, run_loc_floor_bottom_left.z)
	for(var/heavy_type in list(/obj/structure/closet/ms13/metal, /obj/structure/table/ms13/metal/small))
		var/obj/heavy = allocate(heavy_type, spot)
		var/was_anchored = heavy.anchored
		var/turf/next_spot = get_step(spot, EAST)
		if(!heavy.heft || !controller.can_grab(heavy))
			Fail("Kinesis wouldn't grab [heavy_type].")
			continue
		heavy.Move(next_spot, EAST)
		if(heavy.loc != spot)
			Fail("[heavy_type] moved without anyone holding it.")
		controller.grab_atom(heavy)
		controller.kinesis_catcher.given_turf = next_spot
		controller.move_grabbed()
		if(heavy.loc != next_spot)
			Fail("Kinesis held [heavy_type] but couldn't move it.")
		controller.clear_grab(FALSE)
		if(heavy.anchored != was_anchored || heavy.lifted || heavy.hauled)
			Fail("[heavy_type] didn't go back to how it was once let go.")

		// Thrown, it flies, then comes to rest.
		controller.grab_atom(heavy)
		controller.clear_grab(FALSE)
		var/turf/before_throw = heavy.loc
		controller.launch(heavy)
		for(var/tick in 1 to 30)
			if(!heavy.throwing)
				break
			sleep(1)
		if(heavy.loc == before_throw)
			Fail("Kinesis couldn't launch [heavy_type].")
		if(heavy.anchored != was_anchored || heavy.lifted || heavy.hauled)
			Fail("[heavy_type] didn't come to rest after being launched.")
		qdel(heavy)

	// One with no heft stays put.
	var/obj/structure/ms13_heft_test/bolted/bolted = allocate(/obj/structure/ms13_heft_test/bolted, spot)
	if(controller.can_grab(bolted))
		Fail("Kinesis grabbed something bolted down.")
#endif

