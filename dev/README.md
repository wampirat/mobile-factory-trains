# Development

Needs Factorio 2.1.28 or newer and VS Code with the extensions from `.vscode/extensions.json`.

- **First time:** open this folder in VS Code and pick the "Steam" Factorio version in the status bar. That generates the API completion files.
- **Play and debug (F5):** starts Factorio with only the two mods of this repo, from `.factorio-dev/mods`. Normal saves are visible, the normal mods folder is not used.
- **Tests:** `.\dev\test.ps1`, or the VS Code test task. In headless games, on base and on Space Age, `smoke` drives a train with every wagon and `cases` checks single rules, each on its own track. A new rule or a fixed bug gets a check in `dev/mobile-factory-trains-cases`. `-Variant base` and `-Test smoke` run less. They do not cover the GUI. The script starts with `check-graphics.ps1`, which compares the PNG files of the graphics mod with their descriptions.
- **Old saves:** `.\dev\test-upgrade.ps1 -From <old copy of the mod>` saves a game with the old version and goes on with this one. Run it after changing `storage`, `scripts/setup.lua` or the names of prototypes.
- **Screenshots:** `.\dev\shoot.ps1` puts every wagon on tracks in 8 directions in the real game, in a minimized window; `-Elevated` uses bridges and ramps. Pictures land in `.factorio-test`. `-Wagon lab-wagon` takes one wagon only.
- **Another copy of the mod:** both scripts take `-Mod <folder>`. The graphics come from `mobile-factory-trains-graphics` next to that folder, or from this repo if there is none.
- **Factorio in another folder:** set `FACTORIO_EXE` for the test, and `factorio.versions` in `.vscode/settings.json`.
- **Two mods:** `mobile-factory-trains` has the prototypes, scripts and texts. `mobile-factory-trains-graphics` has only PNG files and their descriptions: `sprite.lua` (written by the packing scripts) and `points.lua` (points of the 3D model). The folders have no version in their names, so a new version is a change of `info.json` and `changelog.txt`.
- **Code of the main mod:** `prototypes/wagons.lua` lists the wagons for the data stage and `scripts/wagon-types.lua` says what the script does for each. `control.lua` only connects events. `scripts/units.lua` keeps the wagon and its hidden entities together, `scripts/trains.lua` runs the work of a train, and the drawn parts are in `scripts/effects/`.
- **Adding a wagon:** an entry in both lists, a technology in `prototypes/technologies.lua`, texts in both languages, graphics (skill `wagon-graphics`), and the wagon in the list of the smoke test.
- **Changing the graphics:** published file names and fields of the descriptions stay, only new ones are added, because players can have newer graphics with older code. Same names: raise the last number of the graphics version. New files: raise the middle one, and the minimum in the main mod's `info.json` when its code needs them.
- **After publishing the graphics** tag the commit `graphics-v<version>`. `deploy-mod` then refuses changed graphics with that same version.
