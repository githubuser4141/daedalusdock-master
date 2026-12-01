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

## Crawlspaces

A space too low to stand in, on any map. Paint `/area/ms13/crawlspace` over it and put a
`/obj/structure/ms13_crawl_gap` on its first tile, with walls everywhere else.

- **Getting in:** the gap blocks anyone standing, so you lie down first. It's opaque, so the far side stays
  hidden until you're in it. Small mobs fit without lying down.
- **Inside:** you can't stand up, the map zooms in 1.5 times past fitting the window and darkens at the edges,
  and the area has no sunlight, so you only have a dim glow to feel your way by. Bring a light. Leaving lets you
  get back up, if you didn't choose to stay down.
- **Gear:** gear larger than the gap's `max_gear`, worn or in hand, won't fit, and power armor never does. Set
  `max_gear` to `WEIGHT_CLASS_NORMAL` on a tight gap to keep out backpacks and rifles. Gaps always let you
  out from inside, whatever you've picked up, so nobody can get trapped.
- **Through a wall:** `/obj/structure/ms13_crawl_gap/through_wall` goes straight on a wall tile, with no area to paint. Its `dir` sets the way through: north or south goes north to south, east or west goes east to west, and a diagonal is a corner joining those two sides, so northwest joins north and west. It can't be entered or left any other way. In the map editor its sprite is arrows showing the ways through, and with the encounter tools on, hovering over one and pressing **T** turns it. In game there's only a hole to see where it opens south onto open floor, since that's the wall's only visible face, so a tunnel running along a wall shows nothing to the room. It hides whoever is inside. Sight and air stay blocked, and if the wall comes down it goes too.
- **Tunnels inside walls:** put crawlways on each wall tile along the way, with a corner at each turn. A run of them, or one leading into a crawlspace, zooms and darkens like a crawlspace. One on its own is just a hole to get through, and doesn't. Each end needs open ground beyond it.
- **Sides of a tunnel:** anyone inside a run of crawlways only sees the tiles it opens on, and straight on out of an end. Everything else is black to them, so they can't see into the rooms either side, and nothing can reach through the sides in either direction. Someone inside is hidden from anyone looking at the wall.
- **Inside a tunnel:** the crawler sees a floor down the middle and wall down each side that doesn't open, whatever is really there. The floor comes from each crawlway's `floor_type` var, concrete unless set, and the side walls copy the real wall where there is one, or the crawlway's own wall where there's a room. Only the crawler sees any of this.
- **Small door:** `/obj/machinery/door/airlock/ms13/small` is the mechanical door at half height, opened the same way but in half the time. It sits on one edge of its tile, the side its `dir` points at, and only blocks crossing that edge: open or shut, nobody gets across standing up. The rest of the tile is free to use. Put it on the floor in front of a crawlway, facing the wall, or on the crawlway's own tile on the side you come in from. **T** turns these too.
- **As a pocket entrance:** put a gap on each tile of a mouth and set its `view_depth` to 0. Vehicles can't use it.

A scope used inside still widens the view while it's up, and the close zoom comes back when it's put away.
The zoom crops the edges of the view, which takes HUD pieces anchored to the view's edge with it, like alerts and
action buttons. Resizing the window while inside only takes effect the next time you go in.

**NPCs:** to a route search a gap is a wall, so NPCs only crawl when walking won't get them where they're going:

- **Who:** monsters and animals up to a wolf's size are keen: they crawl for what they're after, on a patrol, and go in after someone they're chasing. Raiders and human NPCs only crawl for what they're after, and don't follow anyone in. Robots and anything big never do, except eyebots. Set `npc_crawl` on a mob to change this.
- **Boring crawlspaces:** with a way round on foot, nobody crawls, however much shorter the tunnel is. Nobody crawls just to be inside one, so a dead end only draws someone hunting whatever is in it. A crawlspace is only worth anything to NPCs if it gets them somewhere they can't otherwise go, or someone runs into it.
- **Doors:** a small door, or a door on or beside a gap, or in the crawlspace, is forced by anything with hands if that's the only way, locked or not. That means raiders, ghouls, human NPCs and hive units. No other door is forced for this. Animals can't, unless they fit under it.
- **Fights:** they won't go in while hurt in the last few seconds or with their enemy in sight, and a gap blocks sight. Once inside they stay to finish a fight, then head for the nearest gap once they've no more business there. Anyone stuck in one is moved out after 30 seconds, unseen.
- **Pocket mouths:** gaps on a mouth are never on an NPC's route.
- **Limits:** only human NPCs drop to their bellies: other mobs go through looking as they always do. Ghouls, wild animals without a den and melee raiders have no route finding of their own, so they only use crawlspaces to go after someone.

## Crawling under things

Lying down, you can crawl under tables and vehicle wrecks. Anyone under one can't stand up until they crawl
out, the map zooms in close like in a crawlspace, and NPCs won't path under. Gear larger than bulky, worn or in hand, won't fit, and neither will power armor: bumping the object says which item is the problem. Someone placed or thrown onto a table stays on
top of it, and so does anyone moving along tables from there. Under a table, the tabletop draws over you and takes 40% of bullets from more than a tile away.

Set `crawl_under` on a type or a placed object to change what can be crawled under. Low walls, counters, bars,
conveyor belts, crafting benches, cable reels and dice tables can't. A flipped table can't, and a table won't
flip with someone under it.

**A hidden way in:** put a pocket mouth on the same tile as a table or a wreck, with `view_depth` at 0. Only
someone crawling reaches it, and the table gives nothing away. Each tile of the mouth needs its own table.

## What happens to a level

BYOND can't remove z-levels, so they're reused, and at most 4 exist at once. When a level has had no
living player on it for 3 minutes, anyone still there with a mind (asleep, disconnected or dead) is sent
back to where the trip started, and everything else on the level is deleted. That includes anything a
player left behind.
