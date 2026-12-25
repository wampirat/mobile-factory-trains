-- What the script of the main mod does with this wagon, see its scripts/wagon-types.lua. shared = modules of the main mod.
local effect = require("__mobile-factory-trains-space-age__.scripts.effect")

local EFFECT = {draw = {
    {"ladle", speed = 0.35, shift = 26, rest = 6}, {"metal", speed = 0.35, shift = 26, rest = 6}, {"melt", speed = 0.15}, {"glow"}
}, smoke = {name = "foundry-wagon-smoke", chimney = {distance = 130, height = 186}, every = 2}}

return function(shared)
    return {inputs = shared.items.for_recipe, products = true, fluids = true, effect = effect.new(shared, "foundry-wagon", EFFECT)}
end
