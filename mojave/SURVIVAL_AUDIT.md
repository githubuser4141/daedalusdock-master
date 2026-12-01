# Survival systems audit (November 2026)

Found by reading the code and recent round logs, not by playing. Nothing here has been changed yet. The ordering is a judgement of value against cost.

## 1. Water

- Thirst is switched off: `mojave/code/datums/components/thirst.dm` says so in its first line. The only thing that refers to it is the well, and Drought has no wells.
- Even switched on it would do nothing for MS13 drinks: it only counts SS13's `/datum/reagent/water`, while every MS13 drink, sink and water tile uses `/datum/reagent/consumable/ms13/water`.
- `/datum/reagent/consumable/ms13/water/unfiltered` has a name and description but no effects, so tap and river water are as safe as purified. Only `dirty` water does harm.

Fix: thirst for humans that reads MS13 water, with unfiltered water carrying a small risk, so water is a resource and purifying it is worth doing.

## 2. Radiation

- The radiation storm (`weather_datum_types.dm`, `radiation_storm/weather_act`) randomly mutates DNA, identity and appearance, and can hand out SS13 powers.
- There's no dose: nothing builds up from food, water, ground or storms, and no sickness worsens with it. Rad-X only suppresses the effects.

Fix: a dose that builds up from all of those, sickness stages that lower max health, RadAway to clear it, and a Geiger counter to read it.

## 3. Temperature

- Weather and night never change body heat. The cold code for deep water is commented out (`mojave/turfs/plating.dm`), and only two clothing items set any cold protection.
- Rain and snow only blur gas masks.

Fix: desert heat by day, cold at night and in snow, and clothing that insulates. Every outfit needs values, so this is a medium-large job. Rain could also soak you, put out fires and fill containers.

## 4. Resources don't come back

- Loot spawners only fill at map load.
- The scavengeable trash piles are commented out entirely (`mojave/items/trash_stack.dm`).
- Of the ores, only sulfur regrows.
- Plants do regrow (`mojave/flora/ecology.dm`), and that's the pattern to copy for salvage and loot containers.

## 5. Food never spoils

There's a "rotten mess" item, but nothing ever rots into it. Slow spoilage for raw meat and produce would give the drying rack, smoking and canned food a purpose.

## 6. Smaller gaps

- Charisma does nothing: it only appears as a letter in perk classes.
- Crafting only uses Intelligence for speed, never for how well something comes out.

## Already in good shape

Gun handling (jams, heat, mods, recoil, stat effects), armor and bullet maths, pain and organ-level injury, hunger, farming and ranching, regrowing plants, and the SPECIAL stats themselves.
