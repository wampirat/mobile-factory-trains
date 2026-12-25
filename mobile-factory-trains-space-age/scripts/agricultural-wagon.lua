-- What the script of the main mod does with this wagon, see its scripts/wagon-types.lua. shared = modules of the main mod.
return function(shared)
    return {tower = true, inputs = shared.items.for_planting, products = true}
end
