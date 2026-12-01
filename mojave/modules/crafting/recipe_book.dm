// The recipe book: the craft button on the HUD. It lists every recipe there is and where it's made, and marks the ones
// you're carrying the materials for, so you can see what you could make before going to a bench. Only recipes made by
// hand can be made from it: benches still do the rest, and show only their own.

/// Where each kind of recipe is made, as the recipe book names it.
GLOBAL_LIST_INIT(ms13_crafting_stations, list(
	"[CRAFTING_BENCH_HANDS]" = "by hand",
	"[CRAFTING_BENCH_GENERAL]" = "workbench",
	"[CRAFTING_BENCH_ELECTRIC]" = "electronics bench",
	"[CRAFTING_BENCH_ARMTAILOR]" = "armor and tailoring bench",
	"[CRAFTING_BENCH_WEAPONS]" = "weapon bench",
	"[CRAFTING_BENCH_RELOADING]" = "loading bench",
	"[CRAFTING_BENCH_SMELTER]" = "smelter",
	"[CRAFTING_BENCH_CAMPFIRE]" = "campfire",
	"[CRAFTING_BENCH_CHEM]" = "chemistry set",
))

#define RECIPE_BOOK_HAND_CATEGORY "Built From Materials"

/proc/ms13_crafting_station_text(interface)
	var/list/names = list()
	for(var/flag in GLOB.ms13_crafting_stations)
		if(interface & text2num(flag))
			names += GLOB.ms13_crafting_stations[flag]
	return english_list(names, and_text = " or ")

/// Recipes made by using a stack of material in hand, which live on the stacks rather than with the other recipes. Each is
/// ref -> list(name, the stack type it needs, how many, the stack's name, what it makes).
/proc/ms13_hand_recipes()
	var/static/list/hand_recipes
	if(hand_recipes)
		return hand_recipes
	hand_recipes = list()
	var/list/seen_stacks = list()
	for(var/sheet_type in subtypesof(/obj/item/stack/sheet/ms13))
		var/obj/item/stack/sheet/sheet = new sheet_type(null)
		// Stacks of five, ten and so on share their recipes with the plain stack.
		if(sheet.merge_type in seen_stacks)
			qdel(sheet)
			continue
		seen_stacks += sheet.merge_type
		var/list/stack_recipes = sheet.recipes ? sheet.recipes.Copy() : list()
		for(var/datum/stack_recipe_list/group in sheet.recipes)
			stack_recipes += group.recipes
		for(var/datum/stack_recipe/stack_recipe in stack_recipes)
			hand_recipes["hand:[length(hand_recipes) + 1]"] = list(stack_recipe.title, sheet.merge_type, stack_recipe.req_amount, sheet.name, stack_recipe.result_type)
		qdel(sheet)
	return hand_recipes

/datum/component/personal_crafting/proc/is_book()
	return ismob(parent)

/// Whether this user may make the recipe at all, wherever it's made.
/datum/component/personal_crafting/proc/has_learned(mob/user, datum/crafting_recipe/recipe)
	if(!recipe || !recipe.crafting_interface || recipe.name == "")
		return FALSE
	if(!recipe.always_available && !(recipe.type in user?.mind?.learned_recipes))
		return FALSE
	return !recipe.trait || (user?.mind && HAS_TRAIT(user.mind, recipe.trait))

/datum/component/personal_crafting/ui_static_data(mob/user)
	if(!is_book())
		return ..()
	var/list/crafting_recipes = list()
	for(var/datum/crafting_recipe/recipe as anything in GLOB.crafting_recipes)
		if(!has_learned(user, recipe))
			continue
		var/list/entry = build_recipe_data(recipe)
		entry["station"] = ms13_crafting_station_text(recipe.crafting_interface)
		add_book_entry(crafting_recipes, recipe.category, recipe.subcategory, entry)
	var/list/hand_recipes = ms13_hand_recipes()
	for(var/ref in hand_recipes)
		var/list/hand_recipe = hand_recipes[ref]
		add_book_entry(crafting_recipes, RECIPE_BOOK_HAND_CATEGORY, CAT_NONE, list(
			"name" = hand_recipe[1],
			"ref" = ref,
			"req_text" = "[hand_recipe[3]] [hand_recipe[4]]",
			"station" = "using [hand_recipe[4]] in hand",
		))
	return list("book" = TRUE, "crafting_recipes" = crafting_recipes)

/datum/component/personal_crafting/proc/add_book_entry(list/crafting_recipes, category, subcategory, list/entry)
	if(isnull(crafting_recipes[category]))
		crafting_recipes[category] = list()
	if(subcategory == CAT_NONE)
		crafting_recipes[category] += list(entry)
		return
	if(isnull(crafting_recipes[category][subcategory]))
		crafting_recipes[category][subcategory] = list()
		crafting_recipes[category]["has_subcats"] = TRUE
	crafting_recipes[category][subcategory] += list(entry)

/// Checks only the page being looked at: that's all the book shows at once, and every recipe is a lot to check.
/datum/component/personal_crafting/ui_data(mob/user)
	if(!is_book())
		return ..()
	var/list/data = list(
		"book" = TRUE,
		"busy" = busy,
		"category" = cur_category,
		"subcategory" = cur_subcategory,
		"display_craftable_only" = display_craftable_only,
		"display_compact" = display_compact,
	)
	var/list/surroundings = get_surroundings(user)
	var/list/craftability = list()
	var/list/have_materials = list()
	for(var/datum/crafting_recipe/recipe as anything in GLOB.crafting_recipes)
		if(recipe.category != cur_category || recipe.subcategory != cur_subcategory || !has_learned(user, recipe))
			continue
		var/ref = "[REF(recipe)]"
		have_materials[ref] = check_contents(user, recipe, surroundings)
		craftability[ref] = have_materials[ref] && (recipe.crafting_interface & CRAFTING_BENCH_HANDS) && check_tools(user, recipe, surroundings)
	if(cur_category == RECIPE_BOOK_HAND_CATEGORY)
		var/list/carried = surroundings["other"]
		var/list/hand_recipes = ms13_hand_recipes()
		for(var/ref in hand_recipes)
			var/list/hand_recipe = hand_recipes[ref]
			var/amount = 0
			for(var/carried_type in carried)
				if(ispath(carried_type, hand_recipe[2]))
					amount += carried[carried_type]
			have_materials[ref] = amount >= hand_recipe[3]
	data["craftability"] = craftability
	data["have_materials"] = have_materials
	return data

/// The book only makes what's made by hand. Everything else needs its bench.
/datum/component/personal_crafting/construct_item(atom/source, datum/crafting_recipe/recipe)
	if(recipe && is_book() && !(recipe.crafting_interface & CRAFTING_BENCH_HANDS))
		return ", that has to be made at a [ms13_crafting_station_text(recipe.crafting_interface)]."
	return ..()

#ifdef UNIT_TESTS
/datum/unit_test/ms13_recipe_book
	name = "CRAFTING: The Recipe Book Lists Every Recipe And Where It's Made, And Nothing From SS13"

/datum/unit_test/ms13_recipe_book/Run()
	var/mob/living/carbon/human/consistent/crafter = allocate(/mob/living/carbon/human/consistent, run_loc_floor_bottom_left)
	var/datum/component/personal_crafting/book = crafter.GetComponent(/datum/component/personal_crafting)
	if(!book?.is_book())
		return Fail("Someone had no recipe book.")
	var/list/listed = list()
	var/list/pages = book.ui_static_data(crafter)["crafting_recipes"]
	for(var/category in pages)
		var/list/page = pages[category]
		var/list/entries = list()
		if(page["has_subcats"])
			for(var/subcategory in page)
				if(subcategory != "has_subcats")
					entries += page[subcategory]
		else
			entries = page
		for(var/list/entry as anything in entries)
			listed[entry["ref"]] = entry
			if(!entry["station"])
				Fail("[entry["name"]] doesn't say where it's made.")
	var/list/hand_recipes = ms13_hand_recipes()
	if(!(length(hand_recipes)))
		Fail("The book found no recipes made from materials in hand.")
	for(var/datum/crafting_recipe/recipe as anything in GLOB.crafting_recipes)
		var/listed_here = !isnull(listed["[REF(recipe)]"])
		if(!recipe.crafting_interface)
			if(listed_here)
				Fail("[recipe.type] is listed but no bench or hand makes it.")
			continue
		if(!listed_here && recipe.always_available && !recipe.trait && recipe.name != "")
			Fail("[recipe.type] is made at [ms13_crafting_station_text(recipe.crafting_interface)] but isn't in the book.")
	// SS13's own recipes belong to no bench, and stay out.
	var/datum/crafting_recipe/ed209 = locate(/datum/crafting_recipe/ed209) in GLOB.crafting_recipes
	if(!(ed209 && !ed209.crafting_interface))
		Fail("An SS13 recipe still belongs to a bench or the hands menu.")

	// Carrying the materials shows up, and a bench recipe can't be made from the book.
	var/datum/crafting_recipe/lockpick/lockpick = locate() in GLOB.crafting_recipes
	book.cur_category = lockpick.category
	book.cur_subcategory = lockpick.subcategory
	var/ref = "[REF(lockpick)]"
	if(!(!book.ui_data(crafter)["have_materials"][ref]))
		Fail("The book said someone had materials they didn't.")
	allocate(/obj/item/stack/sheet/ms13/scrap, get_turf(crafter), 3)
	var/list/data = book.ui_data(crafter)
	if(!(data["have_materials"][ref]))
		Fail("The book didn't notice the materials beside someone.")
	if(!(!data["craftability"][ref]))
		Fail("The book offered to make a workbench recipe by hand.")
	if(!(istext(book.construct_item(crafter, lockpick))))
		Fail("The book made a workbench recipe by hand.")
#endif

#undef RECIPE_BOOK_HAND_CATEGORY
