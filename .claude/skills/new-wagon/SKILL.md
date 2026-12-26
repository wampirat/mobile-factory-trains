---
name: new-wagon
description: Add a new wagon to Mobile Factory Trains from the idea to the finished pull request - rules, prototypes, script, window, texts, tests, animated graphics, versions. Use when the user asks for another wagon or a new kind of machine on a train ("dodaj wagon", "nowy wagon", "wagon z ..."). For changing only the look of a wagon that exists, use wagon-graphics.
---

# Add a wagon

The best guide is the last wagon that was added: find its commit with `git log --oneline --diff-filter=A -- mobile-factory-trains/scripts/effects`, then `git show --stat <commit>` lists every file it touched.

## Order of work

1. **Rules.** Decide what the machine does on a train, and check in `doc-html` and in a small game test that the engine allows it before building on it. Take the closest choice from the wagons that exist, and tell the user only about rules that they could want otherwise.
2. **Code and tests**, with the files below. `dev/test.ps1` must pass before any final render.
3. **Animated draft of the graphics**, skill `wagon-graphics`. The first picture the user sees already has the moving parts and effects. Wait for their OK.
4. **Final graphics**, with the parts for ramps, then all tests and pictures again.
5. **Versions and changelog** of both mods, see `dev/README.md`. Fetch main first: another thread may have taken the number.

## Files

| File | What |
|---|---|
| `prototypes/wagons.lua` | Entry with base wagon, `preview` (what it does in Factoriopedia, see `prototypes/factoriopedia.lua`), `icon` (item of the building whose icon it gets, with a small wagon in the corner), `menu` (row and place in the railway tab), recipe, `hidden.machine(...)` and effects. Machine type not used before: also `strip` in `prototypes/hidden.lua`, or the machine is drawn under the wagon |
| `scripts/wagon-types.lua` | What the script does with it. The fields are described at its top |
| `scripts/effects/<name>.lua` | Moving parts. Pattern: `centrifuge.lua` |
| `prototypes/sprites.lua` | Its animations, and the wagon in `WITH_RAMPS` |
| `scripts/gui.lua` | `WINDOWS`, for a machine type not used before |
| `prototypes/technologies.lua` | Technology |
| `prototypes/machine-tooltips.lua` | What the machine does and what quality changes, for a machine type not used before |
| `locale/en`, `locale/pl` | `entity-name`, `entity-description`, `factoriopedia-description` (goes after the description, so it does not repeat it), `item-name`, `technology-name`, `technology-description` |
| `dev/mobile-factory-trains-smoke` | The wagon in `TRAIN` |
| `dev/mobile-factory-trains-cases` | A case for each rule of its own, the wagon in `ON_RAMP`, and in a `curve_case` |
| `dev/mobile-factory-trains-ride` | In `feed`, what makes it work |
| `dev/portal` | The wagon in the description, with a picture |

A wagon from the machine of another mod or DLC needs an optional dependency, and everything about it must be left out when that mod is off. Test both ways: `dev/test.ps1` runs the base game and Space Age.

## Rules of the hidden machine

- Create it with `hidden.create_machine`, so it gets the wagon's quality. Place anything on a wagon with `hidden.position_of`, `parts.draw` or `parts.attach_upright`: after a curve the game draws a coupled wagon up to 0.6 tiles from its `position`.
- Items come first from the wagon's own cargo, then from other cargo or fluid wagons of the train.
- `on_train_created` is the only entry point for new wagons. It also comes for coupling, splitting, cloning and upgrades, and on an upgrade before `on_object_destroyed` of the old wagon.
- A teleported drill keeps its old target; only a new entity looks for resources again.
- A hidden roboport joins the logistic network where it stands, and a hidden pole reaches what stands beside the track. Check what the machine does to the player's things near the track.
- Hidden entities must not stand in the middle of a mining wagon, or they catch the ore.
- Hovering always selects the wagon. Fluid wagons have no window of their own.
- No migration code for saves from older versions.
