# Wagon renders

Draws the machine on top of a vanilla wagon, without any art of the game, and packs it for the mod. Needs `g++`, Python with Pillow and Git Bash.

    sh dev/render/render.sh <wagon> <work dir> <draft|final> <mod folder> [motion]

A draft takes about a minute, a final several times longer. Finished frames are kept, so it can be stopped and started again. After a change of the model use a new work dir.

- `render.cpp`: camera, materials, light, the mining wagon. `scenes.h`: the other models. Units, modes and canvas sizes are in the comments.
- `pack.py`: frames to sheets, `sprite.lua` and the icon. `quant.cpp`: 256 colour palette.
- `preview.py <wagon> <mod folder> <Factorio data folder> <r,g,b tint> <out.png>`: a wagon from the packed sheets on the vanilla sprites, without the game.

Pictures: `body` 128 directions over half a turn, because front equals back; `slope` 80 for ramps, 40 pointing north and 40 east, with moving parts drawn in; `motion` 8 phases of the parts marked `+ MOVING`; `icon`.

The models here are the first version of each wagon. The final ones of the wagons with effects were made in the `*-work` folders.
