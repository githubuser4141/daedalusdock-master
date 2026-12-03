/datum/unit_test/ms13_faction_base_locks
	name = "MS13 locks: faction bases get no random roundstart locks"

/datum/unit_test/ms13_faction_base_locks/Run()
	// Next to the corner landmarks, since an injector locks the first /obj on its tile.
	var/turf/base_spot = get_step(run_loc_floor_bottom_left, NORTHEAST)
	var/turf/wild_spot = get_step(run_loc_floor_top_right, SOUTHWEST)
	var/turf/base_spawner_spot = get_step(base_spot, EAST)
	var/turf/wild_spawner_spot = get_step(wild_spot, WEST)
	var/area/old_area = base_spot.loc
	var/area/ms13/ncr/base = GLOB.areas_by_type[/area/ms13/ncr] || new /area/ms13/ncr
	base_spot.change_area(old_area, base)
	base_spawner_spot.change_area(old_area, base)

	var/obj/machinery/door/unpowered/ms13/metal/base_door = allocate(/obj/machinery/door/unpowered/ms13/metal, base_spot)
	var/obj/structure/closet/ms13/metal/base_locker = allocate(/obj/structure/closet/ms13/metal, base_spot)
	var/obj/machinery/door/unpowered/ms13/metal/wild_door = allocate(/obj/machinery/door/unpowered/ms13/metal, wild_spot)
	var/obj/structure/closet/ms13/metal/wild_locker = allocate(/obj/structure/closet/ms13/metal, wild_spot)
	for(var/i in 1 to 100)
		base_door.roll_for_roundstart_lock()
		base_locker.roll_for_roundstart_container_lock()
		if(!wild_door.lock)
			wild_door.roll_for_roundstart_lock()
		if(!wild_locker.lock)
			wild_locker.roll_for_roundstart_container_lock()
	GLOB.pending_locked_containers -= list(base_locker, wild_locker)
	if(base_door.lock || base_locker.lock)
		Fail("A door or locker in a faction base rolled a roundstart lock.")
	if(!wild_door.lock || !wild_locker.lock)
		Fail("Outside a faction base the roundstart lock rolls never fired, so the check above proves nothing.")

	var/obj/structure/closet/ms13/metal/base_target = allocate(/obj/structure/closet/ms13/metal, base_spawner_spot)
	var/obj/structure/closet/ms13/metal/wild_target = allocate(/obj/structure/closet/ms13/metal, wild_spawner_spot)
	// Mapload path, one spawner per tile, as on a real map: the injector late-inits after its spawner is gone.
	for(var/i in 1 to 20)
		SSatoms.map_loader_begin(REF(src))
		var/list/spawners = list(
			new /obj/effect/spawner/random/ms13/locked/random/highchance(base_spawner_spot),
			new /obj/effect/spawner/random/ms13/locked/random/highchance(wild_spawner_spot),
		)
		SSatoms.map_loader_stop(REF(src))
		SSatoms.InitializeAtoms(spawners)
	if(base_target.lock_locked)
		Fail("A chance lock spawner fired in a faction base.")
	if(!wild_target.lock_locked)
		Fail("Outside a faction base the chance lock spawners never fired.")

	base_spot.change_area(base, old_area)
	base_spawner_spot.change_area(base, old_area)
