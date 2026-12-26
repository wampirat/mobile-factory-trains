---
name: test-in-game
description: Test the Mobile Factory Trains mod in the real Factorio without touching the user's own game - run the tests of all wagons and rules and take screenshots on level, diagonal, elevated and ramp tracks. Use after changing the mod's Lua, prototypes or graphics, when a wagon has to be seen in the game, or when asked to test or show it ("przetestuj moda", "sprawdź w grze", "zrób zrzuty"). Not for installing the mod for the user, that is deploy-mod.
---

# Test the mod in the game

The scripts start their own game with their own mods, saves and settings in `.factorio-test\`. Do not write another copy of them: use the parameters, or your own scene.

| Changed | Run |
|---|---|
| Lua or prototypes | `dev/test.ps1` (`-Variant base` and `-Test cases` run less) |
| Graphics, positions, layers, effects | `dev/shoot.ps1` and `dev/shoot.ps1 -Elevated` |
| Work in every tick, or for many wagons | `dev/bench.ps1`, skill `measure-performance` |
| Moving parts, ramps | the ride scene: a working wagon drives up ramps, command in `dev/README.md` |

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File dev/test.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File dev/shoot.ps1 -Wagon lab-wagon,radar-wagon -Zoom 2
```

- `-Mod <folder>` tests another copy of the mod, such as one in a work folder. Copies with different parent folder names can run at the same time; two runs of the same copy and mode cannot.
- The graphics mod is taken from the folder next to the tested copy, or from this repo if there is none there.
- `-Working` gives the machines in the screenshots work to do (`dev/feed.lua`), `-Night` makes it dark, `-SpaceAge` adds Space Age with its wagons, and `-Frozen` shows them with frost on Aquilo.
- `-Extra <folder>` adds an overlay mod to the screenshots.
- Read the last line: `RESULT: OK` or `RESULT: FAILED`. Then open the pictures and look at them. OK only means that they were taken.
- In each picture the tracks go in the order of the `LEVEL` or `ELEVATED` list in `dev/mobile-factory-trains-shots/control.lua`.

## What the standard runs do not show

The tests do not cover the GUI or looks. In the standard screenshots machines have power but no recipe or fuel unless you pass `-Working`, trains stand still, and the Quality mod is off. For anything else, such as an open window (`player.opened` and `show_gui = true` in `take_screenshot`), copy `dev/mobile-factory-trains-shots` to your scratchpad, change it and pass it with `-Scene`, with `-Ticks` when it needs longer than 200. A scene must:

- have the folder name equal to its mod name, and log `SHOT DONE` some ticks after its last screenshot;
- log `SHOT FAIL <why>` for whatever went wrong, for example when `create_entity` returns nil;
- create a mining wagon after the ore under it, because a drill looks for ore only when it is created;
- set the train's speed again every tick, with `manual_mode = true`, to move it without fuel. Switch `manual_mode` off and on once before, or the mod follows the train only from its next round of work;
- refill `energy` of the hidden machines every tick if there is no generator, because their buffer lasts about one;
- find a hidden machine while the train stands. During the ride it is on the parking, far from its wagon.

Traps when checking rules:

- `is_crafting()` stays true while the output is full, only the status `full_output` tells it. Log `products_finished` to prove that a machine works.
- `is_connected_to_electric_network` is false without a power source in the network; `#electric_networks == 0` tells that no pole reaches the machine.
- With the same version number `on_configuration_changed` does not run, so new fields of `storage` are missing in a save made before the change.
- A check that something does not happen needs a control beside it where it must happen.

Useful for looks: `draw_data.slope` is not 0 on a ramp and `draw_data.height` is above 0 on a bridge.

## Rules

- The user may be playing. Never close a Factorio you did not start, and never use `%APPDATA%\Factorio`.
- Other threads may be rendering on this PC. Look at free memory first, and run one game with graphics at a time.
- Each screenshot run leaves about 2 GB, mostly `atlas-cache.dat`. When the work is done delete its folder in `.factorio-test`, but first the links in its `mods` folder: they lead to the real sources.
- When something fails, report the lines from the log. Do not change a check only to make it pass.
