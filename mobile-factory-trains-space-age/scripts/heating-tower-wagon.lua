-- What the script of the main mod does with this wagon, see its scripts/wagon-types.lua. shared = modules of the main mod.
local FUEL = 20 -- pieces to keep in it: spoilage burns quickly

return function(shared)
    -- Only from its own cargo: the coal and wood in the cargo wagons can be meant for something else. Tenders fuel it too
    local function inputs(machine, wagon)
        local input, wanted = shared.items.for_burner(machine, wagon, FUEL)
        for _, want in ipairs(wanted) do want.own = true end
        return input, wanted
    end
    return {inputs = inputs}
end
