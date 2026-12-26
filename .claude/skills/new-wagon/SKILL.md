---
name: new-wagon
description: Add a new wagon to Mobile Factory Trains from the idea to the finished pull request - rules, prototypes, script, window, texts, tests, animated graphics, versions. Use when the user asks for another wagon or a new kind of machine on a train ("dodaj wagon", "nowy wagon", "wagon z ..."). For changing only the look of a wagon that exists, use wagon-graphics.
---

# Add a wagon

The best guide is the last wagon that was added: find its commit with `git log --oneline --diff-filter=A -- mobile-factory-trains/scripts/effects`, then `git show --stat <commit>` lists every file it touched.

## Order of work

1. **Rules.** Decide what the machine does on a train, and check in `doc-html` and in a small game test that the engine allows it before building on it. Take the closest choice from the wagons that exist, and tell the user only about rules that they could want otherwise.
2. **Where it goes.** A machine of the base game goes into the main mod. A machine of a DLC goes into an add-on: `mobile-factory-trains-space-age`, or a new pair of mods for another one, as `dev/README.md` describes. The main mod knows nothing about add-ons.
3. **Code and tests**, with the files below. `dev/test.ps1` must pass before any final render.
4. **Animated draft of the graphics**, skill `wagon-graphics`. The first picture the user sees already has the moving parts and effects. Wait for their OK.
5. **Final graphics**, with the parts for ramps, then all tests and pictures again.
6. **Versions and changelog** of the changed mods, see `dev/README.md`. Fetch main first: another thread may have taken the number.

## Files

In the main mod. An add-on has its own `prototypes/wagons.lua`, `prototypes/technologies.lua`, locale and one file in `scripts` for each wagon; its rules are tested in `dev/mobile-factory-trains-planets`.

| File | What |
|---|---|
| `prototypes/wagons.lua` | Entry with base wagon, `preview` (what it does in Factoriopedia, see `prototypes/factoriopedia.lua`), `icon` (item of the building whose icon it gets, with a small wagon in the corner), `menu` (row and place in the railway tab), recipe, `hidden.machine(...)` and effects. Machine type not used before: also `strip` in `prototypes/hidden.lua`, or the machine is drawn under the wagon |
| `scripts/wagon-types.lua` | What the script does with it. The fields are described at its top |
| `scripts/effects/<name>.lua` | Moving parts. Pattern: `centrifuge.lua` |
| `prototypes/sprites.lua` | Its animations, and the wagon in `WITH_RAMPS` |
| `scripts/gui.lua` | `WINDOWS`, for a machine type not used before |
| `scripts/readers.lua` | `SETTINGS`, for a machine type not used before: which of its settings read circuit signals |
| `prototypes/technologies.lua` | Technology |
| `prototypes/machine-tooltips.lua` | What the machine does and what quality changes, for a machine type not used before |
| `locale/en`, `locale/pl` | `entity-name`, `entity-description`, `factoriopedia-description` (goes after the description, so it does not repeat it), `item-name`, `technology-name`, `technology-description` |
| `dev/mobile-factory-trains-smoke` | The wagon in `TRAIN` |
| `dev/mobile-factory-trains-cases` | A case for each rule of its own, the wagon in `ON_RAMP`, and in a `curve_case` |
| `dev/feed.lua` | What makes it work in the scenes for pictures |
| `dev/portal` | The wagon in the description, with a picture |

## Rules of the hidden machine

- Create it with `hidden.create_machine`, so it gets the wagon's quality. Place anything on a wagon with `hidden.position_of`, `parts.draw` or `parts.attach_upright`: after a curve the game draws a coupled wagon up to 0.6 tiles from its `position`.
- During the ride most machines wait on a parking at the edge of the map (`scripts/parking.lua`). A machine that works on what is around the train needs `turret`, `by_chunk` or `by_tiles` in `wagon-types.lua` to stay with it.
- Nothing may run in every tick for every wagon. If the wagon adds work, compare with the skill `measure-performance`.
- `slots = 0` unless the machine uses or makes items. A test checks this.
- A machine narrower than 2 x 0.8 tiles is missed by the beacon wagon: give it a collision box 2.4 tiles long.
- Items come first from the wagon's own cargo, then from other cargo or fluid wagons of the train.
- `on_train_created` is the only entry point for new wagons. It also comes for coupling, splitting, cloning and upgrades, and on an upgrade before `on_object_destroyed` of the old wagon.
- A teleported drill keeps its old target; only a new entity looks for resources again.
- A hidden roboport joins the logistic network where it stands, and a hidden pole reaches what stands beside the track. Check what the machine does to the player's things near the track.
- Hidden entities must not stand in the middle of a mining wagon, or they catch the ore.
- Players cannot connect wires to a train, by the user's decision.
- On Aquilo wagons freeze. The effect names its moving parts in `moving(unit)`, and the wagon needs its own frost graphics: see Frost and Freezing in `dev/README.md`.
- Hovering always selects the wagon. Fluid wagons have no window of their own.
- No migration code for saves from older versions.
