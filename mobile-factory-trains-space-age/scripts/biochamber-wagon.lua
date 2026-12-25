-- What the script of the main mod does with this wagon, see its scripts/wagon-types.lua. shared = modules of the main mod.
return function(shared)
    -- It burns nutrients. Those that spoil in it count as spent fuel
    return {inputs = shared.items.for_recipe, fuel_inputs = shared.items.for_burner, products = true, spent_fuel = true, fluids = true}
end
