-- Tenders fuel the locomotives and all burning machines of their train.
local items = require("scripts.items")

local fuel = {}

local LOW = 0.5 -- a burner gets fuel when less than this part of its slots is full

-- All fuels in an inventory, the strongest first
local function fuels_in(inventory)
    local result = {}
    for _, item in pairs(inventory.get_contents()) do
        local prototype = prototypes.item[item.name]
        if prototype.fuel_categories then
            result[#result + 1] = {name = item.name, quality = item.quality, count = item.count, categories = prototype.fuel_categories, value = prototype.fuel_value}
        end
    end
    table.sort(result, function(a, b)
        if a.value ~= b.value then return a.value > b.value end
        if a.name ~= b.name then return a.name < b.name end
        return a.quality < b.quality
    end)
    return result
end

local function burns(burner, item)
    for _, category in pairs(item.categories) do
        if burner.fuel_categories[category] then return true end
    end
    return false
end

-- Whether the fuel in a burner takes less than half of its slots. What burns now does not count
local function is_low(inventory)
    local stacks = 0
    for _, item in pairs(inventory.get_contents()) do stacks = stacks + item.count / prototypes.item[item.name].stack_size end
    return stacks < LOW * #inventory
end

-- Fills up the burners that are low. Nobody looks into the tenders while there are none.
-- sources = inventories with fuel, burners = entities with a burner
function fuel.distribute(sources, burners)
    local low = {}
    for _, entity in ipairs(burners) do
        local burner = entity.burner
        if is_low(burner.inventory) then low[#low + 1] = burner end
    end
    if #low == 0 then return end
    for _, source in ipairs(sources) do
        local fuels = not source.is_empty() and fuels_in(source) or {}
        for _, burner in ipairs(low) do
            for _, item in ipairs(fuels) do
                if item.count > 0 and burns(burner, item) then
                    local moved = items.move(source, burner.inventory, item.name, item.quality, item.count)
                    item.count = item.count - moved
                    if moved > 0 then break end
                end
            end
        end
    end
end

return fuel
