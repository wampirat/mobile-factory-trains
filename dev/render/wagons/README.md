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
