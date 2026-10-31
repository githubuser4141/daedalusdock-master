# Encounters

A trip off the main map: the party steps onto a fresh z-level, fights through it, and leaves
back the way they came or onward to another place. Levels are never loaded at round start.

## How a level is put together

Each trip builds the level in three layers, in this order:

1. **Base level**: a `.dmm` you make by hand. Terrain, buildings, the fixed story. Picked at random
   from a folder.
2. **Sections**: smaller `.dmm` files stamped onto the base at **slot** markers. Each slot picks a
   random file from its folder. Sections can hold slots too.
3. **Spawns**: **spawn markers** in the base and the sections. Each kind of marker fills only a share
   of its points, so the same map has different enemies, loot and secrets each time.

Nothing is registered in code. Save a `.dmm` in the right folder and the game finds it; there's no
need to recompile.

```
_maps/ms13_encounters/
  levels/<folder>/*.dmm      base levels. A trail sign's "folder" var picks the folder.
  sections/<folder>/*.dmm    sections. A slot's "folder" var picks the folder.
```

## Making maps in StrongDMM

Open any map and tick **MS13 encounter tools** in the map's toolbar. The panel shows:

- **Problems**: anything that would stop the map working in game.
- **Paint markers**: click one, then paint it on the map. Markers are outlined on the map, by kind.
- **Section slots**: choose a folder and paint a slot, then click a slot in the list to change its
  folder or chance. **Show** previews a section in place, **Edit** opens it. **Roll preview** rolls every
  slot like the game does. Previews never change the map.
- **New maps**: **New level** and **New section** make blank files in the right folder. To cut a section
  from something you've built, select it with Grab (3) and **Save selection as section**.

Rules, which the panel checks for you:

- A level needs at least one arrival and one exit, and one z-level. It can be up to 200x200.
- Every section in a folder has to be the same size: they share one slot, and its bottom left corner
  is the section's bottom left corner.
- Sections leave terrain out with `/turf/template_noop` and `/area/template_noop`. Leave it out wherever
  the section shouldn't change the ground. New sections start out this way.
- Use `/area/ms13/wayside` outdoors and `/area/ms13/wayside/interior` under a roof.

You don't need to wall the map in: rock is added around its edge when it loads. Walls and doors of a building that face open ground also join the outdoor area when it loads, so sunlight shows on them. That lights both of their faces, so a room's outer walls look bright from inside it too.

## Markers

| Marker | Does |
| --- | --- |
| `arrival` | Where the party appears. |
| `slot` | Stamps a section. Vars: `folder`, `chance`. |
| `spawn_point/raider`, `raider_boss`, `ghoul`, `critter` | Enemies. |
| `spawn_point/loot_junk`, `loot_supplies`, `loot_gear` | Loot, using the normal loot spawners. On a closet or crate, it goes inside. |
| `spawn_point/secret_cache` | Good loot on about one marker in three. Put several in hidden spots. |
| `spawn_point/remains` | Bodies and bones. |
| `/obj/structure/ms13_trail/exit` | The way back. |
| `/obj/structure/ms13_trail/exit/onward` | The way onward. On a trip with nowhere onward, it also leads back. |

To add a new table, add a subtype of `/obj/effect/ms13_encounter/spawn_point` in `encounters.dm`, with a
`spawn_table` and a `fill`. It shows up in the editor by itself. Var-edit `fill` on one marker type's
markers if a map needs more or fewer of them; the first one rolled decides for the whole map.

## Getting there in game

- **Trail sign**: place `/obj/structure/ms13_trail/sign` on a main map. Everyone using one sign shares
  one trip until it's wiped. The `folder` var picks the levels.
- **A road between two places**: give two signs `route_id`s and point their `route_to`s at each other. The
  way onward then comes out at the other sign. Block any other way between the two places on the map,
  and the encounter is the boundary the party has to pass through.
- **Hand-drawn map**: `/obj/item/ms13/fluff/trail_map` works from anywhere and is used up. Good as loot.
- **Admins**: Debug > Start Encounter picks any level.

## Pockets

A pocket is a small permanent space that you walk or drive into through a gap on a map, using the same
kind of crossing as the region edges: no prompt, and the far side is visible before you reach it. Use
them for spaces that can't fit on the main map, like a storm drain that opens into far too much cave,
or a crack in a wall. A pocket loads at round start if a mouth leads to it, and stays for the round.

1. In the panel, click **New pocket**, or save a `.dmm` in `_maps/ms13_encounters/pockets/`.
2. In the pocket, **Paint mouth** in a straight line across its way in, with one open tile beyond it.
3. On the main map, **Paint mouth** across the gap, choosing the pocket and the same dir, as wide as the
   one inside. Put walls or rock either side and one open tile before it.

The dir is the way you travel to go in, and it's the same on both sides, because maps can't be turned. For
a gap in the north wall of a building, that's north on both. A vehicle fits if the gap is as wide as the
hull and the pocket has room for its whole length past the mouth. Slots and spawn markers work in pockets too,
rolled once for the round. `mouth_id` gives a pocket more than one way in, with a matching id on each side.

Stepping along a line doesn't cross it, and a blocked arrival tile refuses you rather than moving you.
`view_depth` sets how far across you can see. The view is the same drawn-on image region edges use, so
bullets and thrown items don't cross, and nothing can be shot through it. Sound and mob chases stop at the
mouth too. Rail lines don't cross pocket mouths.

## What happens to a level

BYOND can't remove z-levels, so they're reused, and at most 4 exist at once. When a level has had no
living player on it for 3 minutes, anyone still there with a mind (asleep, disconnected or dead) is sent
back to where the trip started, and everything else on the level is deleted. That includes anything a
player left behind.
