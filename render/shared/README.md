# Wagon renders

- Build: `g++ -O3 -march=native -ffast-math -static -o render.exe render.cpp`
- Level track: `render.exe <wagon> <dir> 3 6 all body` (128 frames and shadows), `... all motion` for a moving part, `... 40 icon` for the icon.
- Ramps: `render.exe <wagon> <dir>/slope 3 6 all slope` (80 frames and shadows, about 1.6 MB when packed). Moving parts are drawn into these pictures.
- Pack: `python pack.py <wagon> <dir> <icon .rgba> <mod dir> <quant.exe> [old-dy]`. It takes `<dir>/slope` along when it exists.

`old-dy`: only for level frames rendered before `View.dy` became 0. Never needed for `slope`.
Shadow light is `{-1, 0, 2}`; older frames need the mode `shadow` again.

In the mod, `wagon-graphics.lua` adds `slope` and `slope_shadow` to `pictures.sloped`. That table exists only with the elevated-rails mod, so info.json has `(?) elevated-rails` to load after it.
Parts drawn by script (LuaRendering): give them to `ramp.set_parts(pair, {...})` from `ramp.lua`. control.lua calls `ramp.follow(pair)` every tick for moving wagons, which hides the parts on ramps and picks their layer on elevated rails.
Slope angles: `draw_data.slope` reaches 0.297 on the ramp, which is 23.5 degrees in the pictures.
