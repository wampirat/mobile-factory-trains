-- What the script of the main mod does with this wagon, see its scripts/wagon-types.lua. shared = modules of the main mod.
return function(shared)
    return {inputs = shared.items.for_recipe, products = true, fluids = true}
end
