# Full quality render, pack and in-game tests. Run only when no other wagon is being rendered.
set -e
cd "$(dirname "$0")/.."
rm -rf frames/final; mkdir -p frames/final frames/icon
T=${1:-3}
cmd //c "start /belownormal /b /wait render\\render.exe power-plant-wagon frames/final 3 $T all body"
cmd //c "start /belownormal /b /wait render\\render.exe power-plant-wagon frames/final 3 $T all motion"
cmd //c "start /belownormal /b /wait render\\render.exe power-plant-wagon frames/icon 3 $T 0 icon"
python render/pack.py power-plant-wagon frames/final frames/icon/000.rgba power-plant-wagon-fx_0.0.1 render/quant.exe
cat power-plant-wagon-fx_0.0.1/graphics/entity/power-plant-wagon/sprite.lua
powershell -NoProfile -File shots/shoot.ps1 < /dev/null > frames/shot.log 2>&1
for v in space-age base; do powershell -NoProfile -File shots/shoot.ps1 -Test $v < /dev/null > frames/test-$v.log 2>&1; done
grep '^exit\|DONE\|no wagon\|no slave\|__.*rror\|timeout' frames/shot.log frames/test-*.log
python frames/stop.py
