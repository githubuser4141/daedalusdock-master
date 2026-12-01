# Crafting

## Where things are made

There are three ways to make something, and every one of them shows up in the **recipe book**: the craft button on the HUD.

| How | Where the recipes live | What the player does |
|---|---|---|
| At a bench | `mojave/modules/crafting/recipes/*.dm`, split by kind, and vehicle kits in `mojave/code/modules/vehicles_ground/vehicle_kits.dm` | Ctrl-click the bench, or work it from a terminal beside it |
| From materials in hand | The stack recipe lists in `mojave/items/crafting/materials.dm` and `metal_materials.dm` | Use the stack in hand |
| One item on another | `AddElement(/datum/element/craftable, ...)` on the item, in `mojave/elements/craftable.dm` | Hit the item with the tool |

The recipe book lists bench recipes and material recipes, with where each is made, and marks the ones you're carrying or standing next to the materials for. It doesn't make anything itself: you still need the bench. The three item-on-item recipes (paper into rolling papers, ruined books into paper) aren't in it, since they're attached to items as they're made and there's no list of them to read. Examining the item tells you.

The benches are the `/obj/structure/table/ms13/crafting` types in `mojave/structures/table.dm`, plus the smelter and chemistry set in `mojave/structures/crafting.dm` and the campfire in `mojave/structures/fires.dm`. Each has a `crafting_interface` flag, and shows the recipes carrying that flag.

## Adding a recipe

1. Put it in the file for its kind under `recipes/`.
2. Set `crafting_interface` to the bench or benches that make it. A recipe without one appears nowhere: that's how SS13's own recipes, which have none, are kept out.
3. That's all: what it gives back when taken apart comes from the recipe itself.

## Taking things apart

One rule covers everything, in `salvage.dm`. Whatever has a recipe is made of that recipe's ingredients, from its cheapest recipe. Whatever doesn't, like a battery found in a ruin, is made of what its `ms13_breakdown_result` lists. You never get all of it back:

| How | What you keep |
|---|---|
| Taken apart, at baseline Intelligence | Half |
| Each point of Intelligence either side | 5% more or less, from a quarter up to three quarters |
| Destroyed | A quarter |

Materials come back in proportion, rounded down. A whole part, like a bulb or a battery, has that chance of surviving. A destroyed item that would leave nothing still leaves one piece of debris.

- **At a workbench:** anything with something to give back can be broken down there, alone or, in combat mode, everything nearby.
- **Structures:** built furniture and fixtures go back to their recipe wherever they were placed, mapped or built. A structure with no recipe keeps its own drops.
- **Food, medicine and materials** aren't taken apart.
- **Sounds:** something hit that has no hit sound of its own sounds like wood or metal, whichever most of its salvage is.

`deconstruct()` isn't told who took something apart, so structures ask `usr`, whoever's click led there, for their Intelligence.

## Still from SS13

DD's slapcrafting (`code/modules/slapcrafting`) is still live. Its recipes are SS13 items like stun prods and pneumatic cannons, and most need SS13 materials that the wasteland doesn't have, but a few (the paper sack and cup, the glass shiv, the molotov) can be made from MS13 items.
