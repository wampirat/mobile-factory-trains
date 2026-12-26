---
name: measure-performance
description: Measure how much time the scripts of Mobile Factory Trains take, compare versions, find what is slow and prove that a faster version still works the same. Use when the mod is slow or lowers the UPS, before and after a change that should make it faster, when a change adds work in every tick, or when asked about performance ("wydajność", "mod laguje", "ile czasu zajmuje", "zmierz", "przyspiesz").
---

# Measure and speed up the mod

`dev/bench.ps1` runs many trains without a window and reports the time of the main mod's event handlers per tick, without the cost of the scene:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File dev/bench.ps1 -Version origin/main,. -Mode busy,idle,ride
```

`.` is the working copy, anything else a commit. The modes are described at the top of `dev/mobile-factory-trains-bench/control.lua`. With two versions, three modes and three rounds it takes about three minutes.

## Rules for numbers

- Nothing else may work on the PC: no other game, render or test, also of other threads. The script refuses to start beside a game or a render. Ask the coordinator for a quiet time if a thread is busy.
- Compare only versions from the same run. A difference inside the ranges in brackets is noise; more `-Rounds` narrow it.
- The two versions must report the same number of products in the same mode; with much fewer `-Ticks` than the default it can differ a little by the moment of the count. Less time with fewer products is not faster.
- "Whole game" includes the scene and the engine. Watch it when a change moves work from the script to the engine, such as more teleports or entities. `--benchmark-verbose all` splits the engine's time.
- `-View` says where the player looks, because the mod does much less for trains that nobody sees. `away` is the default and what most trains of a large factory are; `screen` has a screen with some of the trains, `all` takes all as seen. A benchmark without any connected player is like `all`: do not measure savings for trains off the screen in one. The player is an imitation in `timer.lua` with only the fields that the mod reads, so add new ones there.
- Windows and drawing are not measured. `dev/shoot.ps1` starts the game with `--benchmark-graphics`, which has a real connected player. The Space Age and recycler wagons and the freezing on Aquilo are not in the scene; extend a copy of it for a question about them.

## Work on it

1. Measure first, and find the part that costs: put a `helpers.create_profiler()` around it in a copy, as `dev/mobile-factory-trains-bench/timer.lua` does. Profilers cannot be kept in `storage`, and scripts cannot read their value, only log it.
2. Change one thing, measure again, and drop what brings less than about 3%.
3. Prove that nothing else changed: `dev/test.ps1`, then compare production with very fast machines (legendary, speed modules, beacons). Only they show that items come too rarely.
4. The game is deterministic. To find where two versions differ, log every wagon in every tick in both and compare the logs.
5. Tell the user before and after in milliseconds per tick for a named number of trains, and what the change costs the player, if anything. At 60 UPS a tick has 16.7 ms for everything.

## What the mod already does

`scripts/trains.lua` and `scripts/parking.lua` explain at their top how standing and idle trains are skipped, how the machines of moving trains wait at the edge of the map, and how rounds of work are spread over ticks. Read them before adding work: nothing new should run in every tick or for every wagon when an event can start it.

Tried without a gain: a smaller supply area of the hidden poles (turrets and radars lose power), and hidden combinators only where needed. A stock for 8 crafts instead of 4 saves 5 to 7%, but leaves three times the ingredients in machines.
