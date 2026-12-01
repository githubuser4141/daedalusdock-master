// Salvage: one rule for what anything gives back. Whatever has a recipe gives back that recipe's ingredients, from the
// cheapest recipe that makes it, and whatever doesn't uses its own ms13_breakdown_result as what it's made of. Taken
// apart, you keep a share that grows with Intelligence. Destroyed, you keep less. Either way it's always less than it
// cost, so nothing makes materials out of nothing.

/// Kept when taken apart at baseline Intelligence, and the change per point either side.
#define SALVAGE_SHARE 0.5
#define SALVAGE_SHARE_PER_INTELLIGENCE 0.05
#define SALVAGE_SHARE_MIN 0.25
#define SALVAGE_SHARE_MAX 0.75
/// Kept when it's broken rather than taken apart.
#define SALVAGE_SHARE_DESTROYED 0.25

/// Result type -> what its cheapest recipe uses, as type -> amount. Built once, from the bench and material recipes.
/proc/ms13_recipe_ingredients(result_type)
	var/static/list/ingredients_by_result
	if(!ingredients_by_result)
		ingredients_by_result = list()
		var/list/cost_by_result = list()
		for(var/datum/crafting_recipe/recipe as anything in GLOB.crafting_recipes)
			if(!recipe.crafting_interface || !ms13_salvageable_type(recipe.result))
				continue
			var/list/parts = list()
			var/cost = 0
			for(var/part in recipe.reqs)
				// Reagents are used up, not built in.
				if(ispath(part, /datum/reagent))
					continue
				parts[part] = recipe.reqs[part]
				cost += recipe.reqs[part]
			ms13_offer_recipe(ingredients_by_result, cost_by_result, recipe.result, parts, cost)
		var/list/hand_recipes = ms13_hand_recipes()
		for(var/ref in hand_recipes)
			var/list/hand_recipe = hand_recipes[ref]
			if(ms13_salvageable_type(hand_recipe[5]))
				ms13_offer_recipe(ingredients_by_result, cost_by_result, hand_recipe[5], list("[hand_recipe[2]]" = hand_recipe[3]), hand_recipe[3])
	return ingredients_by_result[result_type]

/proc/ms13_offer_recipe(list/ingredients_by_result, list/cost_by_result, result_type, list/parts, cost)
	if(!length(parts) || (!isnull(cost_by_result[result_type]) && cost_by_result[result_type] <= cost))
		return
	var/list/typed_parts = list()
	for(var/part in parts)
		typed_parts[istext(part) ? text2path(part) : part] = parts[part]
	ingredients_by_result[result_type] = typed_parts
	cost_by_result[result_type] = cost

/// Things made from something, rather than things that are something: materials, food and medicine aren't taken apart.
/proc/ms13_salvageable_type(result_type)
	if(!ispath(result_type, /obj))
		return FALSE
	for(var/raw_type in list(/obj/item/stack, /obj/item/food, /obj/item/reagent_containers, /obj/item/organ, /obj/item/bodypart, /obj/item/seeds))
		if(ispath(result_type, raw_type))
			return FALSE
	return TRUE

/// How much of what went in comes back: more for someone cleverer, taking it apart properly.
/proc/ms13_salvage_share(mob/living/user, disassembled)
	if(!disassembled)
		return SALVAGE_SHARE_DESTROYED
	if(!isliving(user))
		return SALVAGE_SHARE
	return clamp(SALVAGE_SHARE + user.get_special_offset(SPECIAL_INTELLIGENCE) * SALVAGE_SHARE_PER_INTELLIGENCE, SALVAGE_SHARE_MIN, SALVAGE_SHARE_MAX)

/// What this is made of, before any is lost. Null if nothing says.
/obj/proc/ms13_salvage_base()
	return ms13_recipe_ingredients(type)

/obj/item/ms13_salvage_base()
	return ..() || ms13_breakdown_result

/// What comes back, as type -> amount. Materials come back in proportion, and whole parts each have that chance to survive.
/obj/proc/ms13_salvage_parts(mob/living/user, disassembled)
	. = list()
	var/list/base = ms13_salvage_base()
	var/share = ms13_salvage_share(user, disassembled)
	for(var/part_type in base)
		var/amount = base[part_type]
		var/kept = 0
		if(ispath(part_type, /obj/item/stack))
			kept = round(amount * share)
		else
			for(var/i in 1 to amount)
				if(prob(share * 100))
					kept++
		if(kept)
			.[part_type] = kept

/// Leaves the salvage on drop_turf. FALSE if this is made of nothing anyone wrote down, so its own drops apply.
/// ponytail: deconstruct() isn't told who did it, so this asks usr, which is whoever's click led here. Without one, it's
/// baseline Intelligence. Passing the user through every deconstruct() would fix that.
/obj/proc/ms13_drop_salvage(disassembled, mob/living/user = usr, turf/drop_turf = drop_location())
	if(!ms13_salvage_base() || !drop_turf)
		return FALSE
	ms13_drop_parts(ms13_salvage_parts(user, disassembled), drop_turf)
	return TRUE

/proc/ms13_drop_parts(list/parts, turf/drop_turf)
	for(var/part_type in parts)
		if(ispath(part_type, /obj/item/stack))
			new part_type(drop_turf, parts[part_type])
			continue
		for(var/i in 1 to parts[part_type])
			new part_type(drop_turf)

/obj/item/proc/ms13_can_break_down()
	return !isnull(ms13_salvage_base())

// Built furniture goes back to what it was built from, wherever it was mapped. The shared table, chair and bed code would
// drop a fixed stack instead.
/obj/structure/table/ms13/deconstruct(disassembled = TRUE, wrench_disassembly = 0)
	if(!(flags_1 & NODECONSTRUCT_1) && ms13_drop_salvage(disassembled))
		qdel(src)
		return
	return ..()

/obj/structure/chair/ms13/deconstruct(disassembled)
	if(!(flags_1 & NODECONSTRUCT_1) && ms13_drop_salvage(disassembled))
		qdel(src)
		return
	return ..()

/obj/structure/bed/ms13/deconstruct(disassembled = TRUE)
	if(!(flags_1 & NODECONSTRUCT_1) && ms13_drop_salvage(disassembled))
		qdel(src)
		return
	return ..()

/// What most of this is made of, by its salvage: "wood", "metal", or null if nothing says.
/obj/proc/ms13_made_of()
	var/static/list/metals = typecacheof(list(
		/obj/item/stack/sheet/ms13/scrap,
		/obj/item/stack/sheet/ms13/scrap_parts,
		/obj/item/stack/sheet/ms13/scrap_steel,
		/obj/item/stack/sheet/ms13/scrap_alu,
		/obj/item/stack/sheet/ms13/scrap_copper,
		/obj/item/stack/sheet/ms13/scrap_lead,
		/obj/item/stack/sheet/ms13/scrap_brass,
		/obj/item/stack/sheet/ms13/refined_steel,
		/obj/item/stack/sheet/ms13/refined_alu,
	))
	var/wood = 0
	var/metal = 0
	var/list/base = ms13_salvage_base()
	for(var/part_type in base)
		if(ispath(part_type, /obj/item/stack/sheet/ms13/wood))
			wood += base[part_type]
		else if(metals[part_type])
			metal += base[part_type]
	if(wood || metal)
		return wood >= metal ? "wood" : "metal"

/// Something hit that has no sound of its own sounds like what it's made of, rather than SS13's all-purpose smash.
/obj/play_attack_sound(damage_amount, damage_type = BRUTE, damage_flag = 0)
	if(hitted_sound || damage_type != BRUTE || !damage_amount)
		return ..()
	switch(ms13_made_of())
		if("wood")
			playsound(src, pick('mojave/sound/ms13effects/impact/wood/wood_generic_1.wav', 'mojave/sound/ms13effects/impact/wood/wood_generic_2.wav', 'mojave/sound/ms13effects/impact/wood/wood_generic_3.wav'), 50, TRUE)
		if("metal")
			playsound(src, pick('mojave/sound/ms13effects/impact/metal/metal_generic_1.wav', 'mojave/sound/ms13effects/impact/metal/metal_generic_2.wav', 'mojave/sound/ms13effects/impact/metal/metal_generic_3.wav'), 50, TRUE)
		else
			return ..()

#ifdef UNIT_TESTS
/datum/unit_test/ms13_salvage
	name = "CRAFTING: Things Give Back Part Of What They Cost, More For The Clever, Less When Broken"

/datum/unit_test/ms13_salvage/proc/count_on(turf/spot, part_type)
	. = 0
	for(var/obj/item/stack/pile in spot)
		if(istype(pile, part_type))
			. += pile.amount

/datum/unit_test/ms13_salvage/Run()
	// Nothing ever gives back more than its cheapest recipe took, even to the cleverest.
	var/mob/living/carbon/human/consistent/genius = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	genius.set_special_base(SPECIAL_INTELLIGENCE, SPECIAL_MAXIMUM)
	for(var/datum/crafting_recipe/recipe as anything in GLOB.crafting_recipes)
		var/list/base = ms13_recipe_ingredients(recipe.result)
		if(!base)
			continue
		for(var/part in base)
			if(ispath(part, /obj/item/stack) && round(base[part] * ms13_salvage_share(genius, TRUE)) > base[part])
				Fail("[recipe.result] gives back more [part] than it costs.")

	// An average hand keeps half of a smelter's cheapest recipe, the cleverest three quarters, and wrecking it a quarter.
	var/turf/spot = get_step(run_loc_floor_bottom_left, EAST)
	var/mob/living/carbon/human/consistent/average = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	var/list/smelter_cost = ms13_recipe_ingredients(/obj/structure/ms13/smelter)
	var/scrap_type = length(smelter_cost) && smelter_cost[1]
	var/scrap_cost = scrap_type && smelter_cost[scrap_type]
	if(!scrap_cost)
		return Fail("The smelter's recipe wasn't found: [json_encode(smelter_cost)].")
	var/obj/structure/ms13/smelter/smelter = allocate(/obj/structure/ms13/smelter, spot)
	smelter.ms13_drop_salvage(TRUE, average)
	qdel(smelter)
	if(count_on(spot, scrap_type) != round(scrap_cost * SALVAGE_SHARE))
		Fail("An average hand took a smelter apart for [count_on(spot, scrap_type)] scrap, not [round(scrap_cost * SALVAGE_SHARE)].")
	for(var/obj/item/stack/pile in spot)
		qdel(pile)
	smelter = allocate(/obj/structure/ms13/smelter, spot)
	smelter.ms13_drop_salvage(TRUE, genius)
	qdel(smelter)
	if(count_on(spot, scrap_type) != round(scrap_cost * SALVAGE_SHARE_MAX))
		Fail("The cleverest took a smelter apart for [count_on(spot, scrap_type)] scrap, not [round(scrap_cost * SALVAGE_SHARE_MAX)].")
	for(var/obj/item/stack/pile in spot)
		qdel(pile)
	smelter = allocate(/obj/structure/ms13/smelter, spot)
	smelter.deconstruct(FALSE)
	if(count_on(spot, scrap_type) != round(scrap_cost * SALVAGE_SHARE_DESTROYED))
		Fail("A wrecked smelter left [count_on(spot, scrap_type)] scrap, not [round(scrap_cost * SALVAGE_SHARE_DESTROYED)].")
	for(var/obj/item/stack/pile in spot)
		qdel(pile)

	// A crafted item breaks down the same way at a workbench, and food doesn't break down at all.
	var/obj/item/ms13/lockpick/basic/lockpick = allocate(/obj/item/ms13/lockpick/basic, spot)
	if(!lockpick.ms13_can_break_down() || ms13_salvageable_type(/obj/item/food))
		Fail("A crafted lockpick couldn't be broken down, or food could.")
	// Mapped furniture with a recipe gives back that recipe, not the shared table code's fixed stack.
	var/obj/structure/table/ms13/wood/constructed/table = allocate(/obj/structure/table/ms13/wood/constructed, spot)
	var/list/table_cost = ms13_recipe_ingredients(table.type)
	if(!table_cost)
		return Fail("The crude wood table's recipe wasn't found.")
	table.deconstruct(TRUE)
	for(var/part in table_cost)
		if(ispath(part, /obj/item/stack) && count_on(spot, part) != round(table_cost[part] * SALVAGE_SHARE))
			Fail("A crude wood table gave back [count_on(spot, part)] [part], not [round(table_cost[part] * SALVAGE_SHARE)].")
#endif

#undef SALVAGE_SHARE
#undef SALVAGE_SHARE_PER_INTELLIGENCE
#undef SALVAGE_SHARE_MIN
#undef SALVAGE_SHARE_MAX
#undef SALVAGE_SHARE_DESTROYED
