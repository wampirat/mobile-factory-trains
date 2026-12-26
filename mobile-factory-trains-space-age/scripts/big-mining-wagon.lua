-- What the script of the main mod does with this wagon, see its scripts/wagon-types.lua. shared = modules of the main mod.
local effect = require("__mobile-factory-trains-space-age__.scripts.effect")

local function drilling(unit) return unit.machine.status == defines.entity_status.working end
local EFFECT = {draw = {
    {"cutter", speed = 0.45, shift = 4}, {"hub", speed = 0.45}, {"glow"}
}, smoke = {name = "big-mining-wagon-dust", chimney = {distance = 116, height = 120}, every = 2}, running = drilling}

return function(shared)
    return {drill = true, fluids = true, effect = effect.new(shared, "big-mining-wagon", EFFECT)}
end
