-- What the script of the main mod does with this wagon, see its scripts/wagon-types.lua. shared = modules of the main mod.
local effect = require("__mobile-factory-trains-space-age__.scripts.effect")

local EFFECT = {draw = {
    {"turbine", speed = 0.7}, {"collar", speed = 0.15}, {"collar-shine", speed = 0.15, with = true}, {"plasma", speed = 0.25}, {"glow"}, {"panel", speed = 0.12}
}, running = effect.burns}

return function(shared)
    return {inputs = shared.items.for_burner, effect = effect.new(shared, "fusion-wagon", EFFECT)}
end
