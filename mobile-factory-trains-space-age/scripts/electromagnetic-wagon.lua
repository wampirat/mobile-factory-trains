-- What the script of the main mod does with this wagon, see its scripts/wagon-types.lua. shared = modules of the main mod.
local effect = require("__mobile-factory-trains-space-age__.scripts.effect")

local EFFECT = {draw = {
    {"rotor", speed = 0.6}, {"glow"}, {"arcs", speed = 0.3}
}}

return function(shared)
    return {inputs = shared.items.for_recipe, products = true, fluids = true, effect = effect.new(shared, "electromagnetic-wagon", EFFECT)}
end
