---
name: deploy-mod
description: Package the current version of the Mobile Factory Trains mod and copy it into Factorio's mods folder, so the user can try it in the game. Use when the user asks to deploy, install, copy or upload the mod to their local game ("wgraj moda do gry", "skopiuj moda", "chcę przetestować w Factorio"). Not for publishing to the mod portal.
---

# Deploy the mod to the local game

1. If the mod's Lua files changed since the last smoke test, run `dev/test.ps1` first. Do not deploy a failing build unless the user asks for it.
2. Run from the project root:

   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File .claude/skills/deploy-mod/deploy.ps1
   ```

   It builds `<name>_<version>.zip`, copies it to `%APPDATA%\Factorio\mods` and compares the hashes. It leaves other versions alone.
3. If it says Factorio is running, ask the user to close the game. Never close it yourself.
4. Tell the user which version was copied, and pass on what the script says about the mod being disabled or pinned to another version. They change that in the game's Mods menu. Do not edit `mod-list.json`.

Do not start the game unless the user asks.
