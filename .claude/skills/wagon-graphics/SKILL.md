---
name: wagon-graphics
description: Make or change the graphics of a wagon in Mobile Factory Trains - model, render of all directions, shadows and ramps, packing, and effects drawn at runtime such as turning parts, smoke, glow, fluid or ore. Use for the graphics of a new wagon (its code is in new-wagon), for changing how a wagon looks, or when parts sit beside the wagon, vanish on ramps or are hidden on elevated rails ("grafika wagonu", "wygląd wagonu", "animacja", "render").
---

# Wagon graphics

Only the machine is rendered. The game draws it over the vanilla cargo or fluid wagon, so never copy the game's art into the mod. The sheets go into `mobile-factory-trains-graphics`, everything that uses them into `mobile-factory-trains`.

## Order of work

1. **Model.** Every wagon has its own renderer in `dev/render/wagons/`, listed in its README. Change an existing wagon there. For a new one copy the folder of the most similar recent wagon, for example `centrifuge-and-beacon-wagons`, whose `render.sh` does drafts, finals and packing. Look at the standalone building in the game first. What the user wants:
   - recognisable as that building, in the style of the game, not like AI art;
   - standing on the visible vanilla wagon like the others, not a whole wagon of its own;
   - used: dirt, rust, and panels in the colours of the wagon's body;
   - animated from the first draft. Parts move only while the wagon works, and stay visible when still.

   Front must equal back: the sheets cover half a turn.
2. **Draft.** Render into a copy of the graphics mod, not into the one the user or another thread is using. Put a copy of the main mod next to it, both with their normal folder names. With the `render.sh` of the wagon's folder:

   ```sh
   sh dev/render/wagons/<folder>/render.sh <wagon> <work dir> draft <graphics mod copy>
   ```

   Folders without one are rendered as `dev/render/wagons/README.md` says. `dev/render/render.sh` does only a machine without effects.
3. **See it in the game** with the `test-in-game` skill (`-Mod <main mod copy> -Wagon <wagon>`, also `-Elevated`); it takes the graphics from the folder next to it. `preview.py` is only a quick look.
4. **Show the user a picture from the game and wait for their OK.** Looks usually take a few rounds, and drafts are cheap.
5. **Final** render with a new work dir, then step 3 again. Check first that no other render is running, and that there is disk space. All 17 rendered wagons took about 6 hours, so run it in the background; it can be stopped and started again.
6. **Clean up** when the branch is merged: delete raw frames, mod copies and test output. The renderer in the repository can make the frames again.

Run `dev/check-graphics.ps1` and raise the version of the graphics mod as `dev/README.md` says. Commit the changed `scenes.h` and `render.cpp` together with the sheets, or the wagon cannot be rendered again.

## Settled values, do not fit them again

- 64 units are one tile. u is along the wagon, v across, z up. The roof is at z = 109.
- The camera (`View`) is shared. `dy` is 0 on a cargo wagon; the fluid wagon has its own curve, so set `fluid` in `main` to true for a wagon on tanks.
- Shadow light is `{-1, 0, 2}`, which matches the vanilla wagon's shadow.
- The ramp pictures need the elevated-rails mod loaded first: `(?) elevated-rails` in info.json.

## Connecting it in the mod

- `prototypes/wagons.lua`: the wagon's entry names the vanilla wagon under it. `prototypes/sprites.lua` adds body, shadow, ramps and `motion`, and removes the doors, which would be drawn over the machine.
- Points of the model that scripts need, such as the top of a chimney, go into `points.lua` next to the wagon's `sprite.lua`. Code reads both with `require("__mobile-factory-trains-graphics__.graphics.entity.<wagon>.points")`.
- Effects get a module of their own in `scripts/effects/`, named as `effect` in `scripts/wagon-types.lua`, where the functions it can have are described. Copy the pattern of `smelting.lua` (glow, tint, parts that switch on and off) or `power-plant.lua` (smoke, sparks, running only under load).

## Parts drawn at runtime

Drawn with `rendering.draw_animation`, with the wagon as target and orientation target, and `use_target_orientation = true`.

- **Two angles.** `oriented_offset` is turned by the map orientation `o`, but the picture is chosen for the view angle `t`, where `tan t = tan o * sqrt(0.5)`. Treating them as equal puts parts beside the wagon on curves and diagonals. A draft in only 8 directions can hide it, so also look at `half-diagonal-rail` tracks.
- **Dirt moves with the part.** The noise in `shade` is taken from the point on the wagon. For a moving part, first turn or shift that point back to where it was at rest, or the dirt stands still while the part slides under it and the part shimmers. Every part needs its own motion undone, also rods and pistons. If the animation loops after a part of a turn, repeat the texture with the same step (one blade, spoke or tooth), or the dirt jumps at the end of the loop. Example: the fan in `dev/render/wagons/reactor-wagon/render.cpp`. A still picture does not show it, so compare several frames of the animation.
- **Drawn position.** The game draws a wagon away from its `position`, and after a curve up to 0.6 tiles more when it is coupled. Never use `position` or `draw_data.position` directly: `parts.draw` places animations, `parts.attach_upright` lights and smoke, `hidden.position_of` hidden entities. A single wagon never shows the slip, so look at a coupled train after a curve (`curve_case` in `dev/mobile-factory-trains-cases`).
- **Layers.** `higher-object-under` on the ground, `elevated-higher-object` on elevated rails. The game lifts the parts by itself, so add no height.
- **Ramps.** The game switches to the sloped pictures at `|slope| > 0.0076`, not at 0, and scripts run before trains move. `scripts/effects/parts.lua` handles this: draw with `parts.draw`, pass the parts to `parts.set` and call `parts.follow` from the effect's `move`. Pass only parts that are switched on, because it makes all of them visible after a ramp. The sloped picture of the wagon cannot be animated, so parts either have own pictures for ramps (next point) or are hidden there and the sloped picture shows them at rest.
- **Parts moving on ramps.** Every part needs its own pictures for the 80 slopes: render modes `ramp-<mode>`, packed by `dev/render/pack_ramp.py` (table `PARTS`) into `ramp.lua`. Connect them with `WITH_RAMPS` in `prototypes/sprites.lua` and `parts.use_ramps` in the effect module; `parts.lua` then changes the pictures by itself. A wagon with parts that are always drawn also needs `ramp-body`, slope sheets without them. Smoke needs the height of its chimney: `parts.attach_upright` or `parts.puff`. The mining and pumpjack wagons never work on ramps, so there the drill and the pumpjacks are only in the slope sheets, at rest. Measured: the game takes picture `round(atan(|slope| * sqrt(2)) / 1.25°)`, at least 1, counted from the middle of the 40; ramps never get steeper than picture 18. The sheets need `apply_projection = false`. Within a layer the game draws the object whose point is lower on the screen later, whatever the order in which they were made (measured), so on ramps a high part goes behind a lower one that it should cover: list such parts in `LOWER` in `pack_ramp.py`. On ramps to the north or south scripts draw higher than the game does, by `RISE` in `parts.lua` times the slope. Check with the scene `dev/mobile-factory-trains-ride`.
- **Turrets and other hidden entities that draw themselves** keep one render layer for life, so elevated rails need a second prototype. See `prototypes/turret.lua`, and `scripts/effects/turret.lua`, which also follows the tilt of a ramp.
- **Colours.** Render fluid or ore in light grey and tint it at runtime, so one sheet serves every recipe. Ore colours are in `scripts/effects/ore-color.lua`. Scripts read black for recipe tints that the recipe leaves out, while the game draws white.
- **When it runs.** A generator reports `working` also without load, so compare its fuel instead. Change `animation_speed` only when the state changes, and hide what an idle machine would not show.
