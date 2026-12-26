# Final models of the wagons with effects

Each folder has the exact renderer and packers that made the sheets in the mod, because their effects needed changes in the renderer. In each `scenes.h` only the wagon of the folder counts; the others there are old versions.

Build, and render with 3 samples per axis and 6 threads (`quant.exe` comes from `dev/render/quant.cpp`):

    g++ -O3 -march=native -ffast-math -static -o render.exe render.cpp
    render.exe <wagon> <frames dir> 3 6 all <mode>

`slope` always goes into `<frames dir>/slope`, and so does `ramp-body`, and `icon` is rendered with a single frame number instead of `all`. Create the folders first.

For ramps there are the modes `ramp-<mode>`, for all modes of the table that draw moving parts, and `ramp-body`, the wagon without them. Pack them with `../pack_ramp.py`, after the usual packing. `ramp-body` takes the place of `slope` on the wagons that always show their moving parts: both fluid machine wagons, furnace, power plant, reactor, all assemblers, radar, roboport, centrifuge and beacon. The lights of the lab are `ramp-whole`.

| Folder | Wagons | Modes | Packing |
|---|---|---|---|
| `assembler-wagons` | `assembler-wagon-1`, `assembler-wagon-2`, `assembler-wagon` | `body`, `slope`, `icon`; `works`, `arm` (used by all three), `pistons` and `gauge` only for `assembler-wagon` | `pack.py` |
| `centrifuge-and-beacon-wagons` | `centrifuge-wagon`, `beacon-wagon` | `body`, `slope`, `icon` and the names in `PARTS`; `render.sh` does all, also a draft of a few directions | `pack.py` |
| `defense-wagon` | `defense-wagon` | `body`, `slope`, `icon`; `head` and `lens` in own folders | `pack_body.py`, `pack_turret.py` |
| `fluid-machine-wagons` | `refinery-wagon`, `chemical-wagon` | `body`, `fluid`, `motion`, `slope`, `icon` | `pack.py` |
| `lab-wagon` | `lab-wagon` | `whole` (also writes the lights), `slope`, `icon` | `pack.py` |
| `mining-wagon` | `mining-wagon` | `body`, `motion`, `load`, `belt`, `slope`, `icon`; `mask` for `check_pour.py` | `pack.py` |
| `power-plant-wagon` | `power-plant-wagon` | `body`, `motion`, `slope`, `icon` | `pack.py`, which adds the sparks |
| `pumpjack-wagon` | named `pumpjack-in` here | `body`, `motion`, `slope`, `icon`, all with `PHASES=12` set | `pack_pumpjack.py` (expects `quant.exe` beside it), `pack_icon.py` |
| `radar-wagon` | `radar-wagon` | `body`, `slope`, `icon`; `dish` in its own folder | `pack.py`, `pack_dish.py` |
| `reactor-wagon` | `reactor-wagon` | `body`, `fan`, `glow` (windows), `heat` (heat pipes), `gauge`, `slope`, `icon` | `pack.py` |
| `recycler-wagon` | `recycler-wagon` | `body`, `slope`, `icon` and the names in `PARTS`; `render.sh` does all, also the ramps, into `mobile-factory-trains-recycler-graphics` | `pack.py` |
| `robot-and-accumulator-wagons` | `roboport-wagon`, `accumulator-wagon` | `body`, `slope`, `icon`; `door`, `antenna`, `robots` for the roboport; `glow`, `gauge` for the accumulators; `render.sh` renders and packs all | `pack.py`, which draws the lightning |
| `smelting-wagons` | `furnace-wagon`, `burner-wagon` | `body`, `fire`, `ore`, `pour`, `slope`, `icon`; `motion` for the furnace | `pack.py` |
| `space-age-wagons` | the ten wagons of `mobile-factory-trains-space-age` | `body`, `icon`, `ramp-body` and the parts that `render.exe <wagon> parts` lists, with `ramp-` too; one model in each file of `models`, their parts in `WAGONS` in `scenes.h`; `render.sh` does all, also a draft of a few directions, into `mobile-factory-trains-space-age-graphics` | `pack.py` |
| `tender-wagon` | `tender-wagon` | `body`, `slope`, `icon`; `side-KIND` and `mid-KIND` for the fuel, KIND = `chunks`, `cubes`, `logs`, `cans`; `full.sh` renders all | `pack.py` |

The usage of each packer is in its first lines. The mod folder they ask for is `mobile-factory-trains-graphics`. Checked on 2026-12-23: sample frames of every folder match the final frames. The level body of the defense wagon was rendered before a camera fix and moved while packing, so a new render differs slightly.

The pumpjack's `motion` uses 2 samples per axis.

## Frost

Frost is one layer over the whole wagon with the vanilla one under it, for a wagon that is frozen. All sheets are in the mod `mobile-factory-trains-frost-graphics`, only those of the recycler wagon are in `mobile-factory-trains-recycler-graphics`.

- **Render:** modes `frost` and `ramp-frost`, shared code in `../frost.h`. Each direction gives two frames: `.frost` on the machine and `.under` on the vanilla wagon. `vanilla-wagons` does the locomotive and the cargo, fluid and artillery wagons, only `.under`.
- **Pack:** `python pack_frost.py <wagon> <vehicle under it> <frames dir> <graphics mod> <quant.exe>`. It needs the game's own pictures, because the frost on the vanilla wagon follows them. 32 colours: nobody sees the difference, and with 256 all wagons would be about 300 MB, more than the mod portal takes.
- **Files:** `graphics/entity/<wagon>/<wagon>-frost-N.png`, `<wagon>-frost-slope-N.png` and `frost.lua`, which returns `body` and `slope` with the fields of `sprite.lua` and `directions`. Wagons have 128 pictures for half a turn and 80 slopes. The locomotive and the artillery wagon have 256 for a full turn and 160 slopes (north, east, south, west).
- **Load:** `dev/mobile-factory-trains-frost-look` does it as layers of the wagon, for screenshots: `dev/shoot.ps1 -SpaceAge -Extra mobile-factory-trains-frost-graphics,dev/mobile-factory-trains-frost-look`. To show it only while a wagon is frozen, draw it by script like other parts (`sprites.part`, `parts.draw`). `shift` is the same for all pictures of a sheet, also on ramps.
- **A frozen wagon** has its parts stopped at their first picture and its lights, fire, melt and smoke hidden, because the frost was made for the wagon at rest. The frost goes above the parts, but under the ore of the mining wagon and the fuel of the tender, whose bins are frosted empty. The artillery wagon is frosted with its cannon parked: pointing forward, barrel pulled in, as the game shows it when it does not fire. The game draws the cannon above `higher-object-under` and `elevated-higher-object`, so that frost needs `wires` and `wires-above`; `control.lua` of `frost-look` shows how. The turret of the defense wagon and the crane of the agricultural wagon are drawn by the game and have no frost.
