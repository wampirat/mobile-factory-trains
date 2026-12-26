---
name: deploy-mod
description: Package the current versions of the Mobile Factory Trains mod, the recycler and Space Age add-ons and their graphics mods and copy them into Factorio's mods folder, so the user can try it in the game. Use when the user asks to deploy, install, copy or upload the mod to their local game ("wgraj moda do gry", "skopiuj moda", "chcę przetestować w Factorio"). Not for publishing on the mod portal, that is release-mod.
---

# Deploy the mod to the local game

1. If the Lua files or the graphics changed since the last smoke test, run `dev/test.ps1` first. Do not deploy a failing build unless the user asks for it.
2. Run from the project root:

   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File .claude/skills/deploy-mod/deploy.ps1
   ```

   It builds `<name>_<version>.zip` of all seven mods, copies them to `%APPDATA%\Factorio\mods`, each graphics mod before the mod that needs it, and compares the hashes. The graphics are packed and copied only when their files changed since the last time. It leaves other versions alone.
3. If it says Factorio is running, ask the user to close the game. Never close it yourself.
4. If it says that the graphics changed since a released version, raise the version in the graphics mod's `info.json` and `changelog.txt` as described in `dev/README.md`, then run it again.
5. Tell the user which versions were copied, and pass on what the script says about the mod being disabled or pinned to another version. They change that in the game's Mods menu. Do not edit `mod-list.json`.

Do not start the game unless the user asks.
