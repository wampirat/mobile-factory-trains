# Mobile Factory Trains

Factorio mod with wagons that work as machines. Each wagon is a cargo or fluid wagon plus a hidden machine, `<wagon>-slave`, which the script keeps under it.

- The mod is the `mobile-factory-trains_<version>` folder. The folder name must match `version` in `info.json`.
- Target: Factorio 2.1.28 and newer. Check every API use in the docs of the installed game, `doc-html\*.json` in the Factorio folder, not from memory.
- After changing the mod, test it with the `test-in-game` skill. `dev/README.md` describes the development setup.
- Player-visible changes go into `changelog.txt`, and new texts into both `locale/en` and `locale/pl`.
- `deploy-mod` copies the mod into the user's game. Only the user publishes on the mod portal.
