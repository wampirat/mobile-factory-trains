# Development

Needs Factorio 2.1.28 or newer and VS Code with the extensions from `.vscode/extensions.json`.

- **First time:** open this folder in VS Code and pick the "Steam" Factorio version in the status bar. That generates the API completion files.
- **Play and debug (F5):** starts Factorio with only the two mods of this repo, from `.factorio-dev/mods`. Normal saves are visible, the normal mods folder is not used.
- **Smoke test:** `.\dev\test.ps1`, or the VS Code test task. It builds a train with every wagon in a headless game, on base and on Space Age, and takes about two minutes. `-Variant base` is faster. It does not cover the GUI. It starts with `check-graphics.ps1`, which compares the PNG files of the graphics mod with their descriptions.
- **Screenshots:** `.\dev\shoot.ps1` puts every wagon on tracks in 8 directions in the real game, in a minimized window; `-Elevated` uses bridges and ramps. Pictures land in `.factorio-test`. `-Wagon lab-wagon` takes one wagon only.
- **Another copy of the mod:** both scripts take `-Mod <folder>`. The graphics come from `mobile-factory-trains-graphics` next to that folder, or from this repo if there is none.
- **Factorio in another folder:** set `FACTORIO_EXE` for the test, and `factorio.versions` in `.vscode/settings.json`.
- **Two mods:** `mobile-factory-trains` has the prototypes, scripts and texts. `mobile-factory-trains-graphics` has only PNG files and their descriptions: `sprite.lua` (written by the packing scripts) and `points.lua` (points of the 3D model). The folders have no version in their names, so a new version is a change of `info.json` and `changelog.txt`.
- **Changing the graphics:** published file names and fields of the descriptions stay, only new ones are added, because players can have newer graphics with older code. Same names: raise the last number of the graphics version. New files: raise the middle one, and the minimum in the main mod's `info.json` when its code needs them.
- **After publishing the graphics** tag the commit `graphics-v<version>`. `deploy-mod` then refuses changed graphics with that same version.
