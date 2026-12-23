-- Tenders fuel the locomotives and all burning machines of their train.
local items = require("scripts.items")

local fuel = {}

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

-- sources = inventories with fuel, burners = entities with a burner
function fuel.distribute(sources, burners)
    for _, source in ipairs(sources) do
        local fuels = not source.is_empty() and fuels_in(source) or {}
        for _, entity in ipairs(burners) do
            local burner = entity.burner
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
