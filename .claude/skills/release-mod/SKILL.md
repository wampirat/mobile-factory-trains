---
name: release-mod
description: Prepare a release of Mobile Factory Trains for the mod portal - check versions, changelogs and tests of both mods, build the zips, bring the portal description up to date, and tag the graphics after publishing. Use when the user wants to publish or release the mod or asks what is missing for it ("wydaj moda", "przygotuj wydanie", "opublikuj", "strona moda", "opis na portal"). Only the user uploads. To try the mod in the local game, use deploy-mod.
---

# Prepare a release

Only the user publishes, on mods.factorio.com. Claude prepares everything and gives a short list of clicks.

The recycler add-on is two more mods, `mobile-factory-trains-recycler` and `mobile-factory-trains-recycler-graphics`, with the same steps and their own versions; the deploy script builds all zips. They go out after the main mod, graphics first, and their tag is `recycler-graphics-v<version>`. The same goes for `mobile-factory-trains-space-age` and `mobile-factory-trains-space-age-graphics`, with the tag `space-age-graphics-v<version>`; it needs the recycler add-on, so it goes out after that one. `mobile-factory-trains-frost-graphics` is used by the main mod and needed by the Space Age add-on, so when it changed it goes out first, with the tag `frost-graphics-v<version>`.

1. **What is live.** The versions on the portal, without a login:

   ```sh
   curl -s https://mods.factorio.com/api/mods/mobile-factory-trains/full
   curl -s https://mods.factorio.com/api/mods/mobile-factory-trains-graphics/full
   ```

   "Mod not found" means that it was never published. The answer can be old for more than five minutes after a release, so before you say that something is missing ask the user to look at the page.
2. **State of main.** Release only what is merged. Ask about open branches that the changelog or the description already counts on.
3. **Versions**, by the rules in `dev/README.md`. Both `info.json` files are newer than the portal, each has its entry in `changelog.txt`, and the main mod asks for the graphics version that its code needs. If the graphics did not change since their last release, only the main mod is released. Several unpublished versions can go out as the last one; keep all their entries.
4. **Tests:** all of `dev/test.ps1`, and pictures with `dev/shoot.ps1`, level and `-Elevated`.
5. **Zips.** This builds both into the repository folder without touching the user's game:

   ```powershell
   New-Item -ItemType Directory -Force .factorio-test\release | Out-Null
   powershell -NoProfile -ExecutionPolicy Bypass -File .claude/skills/deploy-mod/deploy.ps1 -ModsDir .factorio-test\release
   ```

   It refuses graphics that changed under a published version. Copy what goes out to `publish` in the main folder for the user, and delete `.factorio-test\release` afterwards. No file and no zip may contain the user's email address or a path from their PC.
6. **Portal page.** The description, summary and pictures are in `dev/portal`. Those of the other mods are in its folders `graphics`, `recycler`, `recycler-graphics`, `space-age`, `space-age-graphics` and `frost-graphics`. The text must describe exactly the released version: compare it with the changelog since the live one. Its pictures are links to a fixed commit on GitHub. Never delete or rewrite that commit, and after new pictures push first, then change the links.
7. **Give the user** the zip paths and the order: graphics mod first, then the main mod, because it cannot be installed without the graphics; then the description, summary and gallery picture.
8. **After they say it is published,** check step 1 again, then tag the commit of the graphics and push the tag: `graphics-v<version>`.

Do not write to players or answer in the portal's discussion. Offer the user a draft instead.
