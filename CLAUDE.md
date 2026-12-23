# Mobile Factory Trains

Factorio mod with wagons that work as machines. Each wagon is a cargo or fluid wagon plus a hidden machine, `<wagon>-slave`, which the script keeps under it.

- Two mods: `mobile-factory-trains` (prototypes, scripts, texts) needs `mobile-factory-trains-graphics` (only PNG files and Lua files that describe them). The folder names have no version.
- The recycler wagon is an add-on in two more mods, `mobile-factory-trains-recycler` and `mobile-factory-trains-recycler-graphics`. It needs the main mod and the game's `recycler`, and the main mod knows nothing about it.
- Never rename or remove published graphics files or fields of their descriptions. The version rules are in `dev/README.md`.
- Target: Factorio 2.1.28 and newer. Check every API use in the docs of the installed game, `doc-html\*.json` in the Factorio folder, not from memory.
- After changing the mod, test it with the `test-in-game` skill. `dev/README.md` describes the development setup.
- Player-visible changes go into `changelog.txt`, and new texts into both `locale/en` and `locale/pl`.
- `deploy-mod` copies the mod into the user's game. Only the user publishes on the mod portal.
