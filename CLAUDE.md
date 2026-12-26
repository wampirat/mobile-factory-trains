# Mobile Factory Trains

Factorio mod with wagons that work as machines. Each wagon is a cargo or fluid wagon plus a hidden machine, `<wagon>-slave`, which the script keeps under it.

- Two mods: `mobile-factory-trains` (prototypes, scripts, texts) needs `mobile-factory-trains-graphics` (only PNG files and Lua files that describe them). The folder names have no version.
- The recycler wagon is an add-on in two more mods, `mobile-factory-trains-recycler` and `mobile-factory-trains-recycler-graphics`. It needs the main mod and the game's `recycler`, and the main mod knows nothing about it.
- The ten wagons with Space Age buildings are an add-on too, `mobile-factory-trains-space-age` and `mobile-factory-trains-space-age-graphics`. It needs the main mod, the recycler add-on, `mobile-factory-trains-frost-graphics` and the game's `space-age`.
- `mobile-factory-trains-frost-graphics` has the frost of trains on Aquilo. For the main mod it is optional.
- Never rename or remove published graphics files or fields of their descriptions. The version rules are in `dev/README.md`.
- Target: Factorio 2.1.28 and newer. Check every API use in the docs of the installed game, `doc-html\*.json` in the Factorio folder, not from memory.
- After changing the mod, test it with the `test-in-game` skill. `dev/README.md` describes the development setup.
- Player-visible changes go into `changelog.txt`, and new texts into both `locale/en` and `locale/pl`.
- Skills: `new-wagon` for a wagon from idea to pull request, `wagon-graphics` for looks and animation, `test-in-game`, `measure-performance` for the time that the scripts take, `deploy-mod` to copy the mod into the user's game, `release-mod` for the mod portal. Only the user publishes.
- Several threads work here at once, each in its own worktree in `.claude/worktrees`. Do not switch the branch of the main folder. Before a merge fetch main and check that the version number is still free.
- Saves from older versions of the mod need no migration code.
- The user is `wampir` everywhere. Commit with the name and address in the git config of this repository, and put no other personal data into files, commits or zips.
- Keep the disk tidy: delete drafts, raw frames and test output when the work is merged.
