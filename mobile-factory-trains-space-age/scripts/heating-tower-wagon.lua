-- What the script of the main mod does with this wagon, see its scripts/wagon-types.lua. shared = modules of the main mod.
local effect = require("__mobile-factory-trains-space-age__.scripts.effect")

local FUEL = 20 -- pieces to keep in it: spoilage burns quickly

local EFFECT = {draw = {
    {"wheel", speed = 0.5, shift = 5}, {"fire", speed = 0.15}, {"glow"}, {"flame", speed = 0.3, shift = 5}
}, smoke = {name = "heating-tower-wagon-smoke", chimney = {distance = 0, height = 192}, every = 2}, running = effect.burns}

return function(shared)
    -- Only from its own cargo: the coal and wood in the cargo wagons can be meant for something else. Tenders fuel it too
    local function inputs(machine, wagon)
        local input, wanted = shared.items.for_burner(machine, wagon, FUEL)
        for _, want in ipairs(wanted) do want.own = true end
        return input, wanted
    end
    return {inputs = inputs, heats = true, effect = effect.new(shared, "heating-tower-wagon", EFFECT)}
end
