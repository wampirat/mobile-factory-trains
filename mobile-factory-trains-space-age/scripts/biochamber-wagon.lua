-- What the script of the main mod does with this wagon, see its scripts/wagon-types.lua. shared = modules of the main mod.
local effect = require("__mobile-factory-trains-space-age__.scripts.effect")

local EFFECT = {draw = {
    {"stirrer", speed = 0.15, shift = 5}, {"fan", speed = 0.6}, {"brew", speed = 0.12}
}}

return function(shared)
    -- It burns nutrients. Those that spoil in it count as spent fuel
    return {inputs = shared.items.for_recipe, fuel_inputs = shared.items.for_burner, products = true, spent_fuel = true, fluids = true, effect = effect.new(shared, "biochamber-wagon", EFFECT)}
end
