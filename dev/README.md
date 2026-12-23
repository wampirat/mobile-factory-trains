# Development

Needs Factorio 2.1.28 or newer and VS Code with the extensions from `.vscode/extensions.json`.

- **First time:** open this folder in VS Code and pick the "Steam" Factorio version in the status bar. That generates the API completion files.
- **Play and debug (F5):** starts Factorio with only this mod, from `.factorio-dev/mods`. Normal saves are visible, the normal mods folder is not used.
- **Smoke test:** `.\dev\test.ps1`, or the VS Code test task. It builds a train with every wagon in a headless game, on base and on Space Age, and takes about two minutes. `-Variant base` is faster. It does not cover the GUI.
- **Screenshots:** `.\dev\shoot.ps1` puts every wagon on tracks in 8 directions in the real game, in a minimized window; `-Elevated` uses bridges and ramps. Pictures land in `.factorio-test`. `-Wagon lab-wagon` takes one wagon only.
- **Another copy of the mod:** both scripts take `-Mod <folder>`.
- **Factorio in another folder:** set `FACTORIO_EXE` for the test, and `factorio.versions` in `.vscode/settings.json`.
- **New version:** the folder name has to match `version` in `info.json`.
