-- What the script of the main mod does with this wagon, see its scripts/wagon-types.lua. shared = modules of the main mod.
local effect = require("__mobile-factory-trains-space-age__.scripts.effect")

local EFFECT = {draw = {
    {"pump", speed = 0.2, shift = 4}, {"swirl", speed = 0.12}, {"glow"}, {"panel", speed = 0.08}
}, smoke = {name = "cryogenic-wagon-mist", chimney = {distance = 150, height = 122}, every = 3}}

return function(shared)
    return {inputs = shared.items.for_recipe, products = true, fluids = true, icons = {y = 0.95, columns = 4}, effect = effect.new(shared, "cryogenic-wagon", EFFECT)}
end
