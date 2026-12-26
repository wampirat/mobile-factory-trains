-- What the script of the main mod does with this wagon, see its scripts/wagon-types.lua. shared = modules of the main mod.
local effect = require("__mobile-factory-trains-space-age__.scripts.effect")

local EFFECT = {draw = {
    {"ladle", speed = 0.35, shift = 26, rest = 6, cold = {0.45, 0.5, 0.58}}, {"metal", speed = 0.35, shift = 26, rest = 6}, {"wheel", speed = 0.5},
    {"melt", speed = 0.15}, {"glow"}
}, smoke = {name = "foundry-wagon-smoke", chimney = {distance = 121, height = 186}, every = 2}}

return function(shared)
    return {inputs = shared.items.for_recipe, products = true, fluids = true, icons = {y = 1.25}, effect = effect.new(shared, "foundry-wagon", EFFECT)}
end
