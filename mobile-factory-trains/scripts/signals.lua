-- The contents of each wagon as circuit signals, sent by its hidden combinator.
local signals = {}

-- Returns whether they have changed
function signals.update(unit)
    local wagon, filters, key = unit.wagon, {}, {}
    local function add(type, name, quality, count)
        if count < 1 then return end
        filters[#filters + 1] = {value = {type = type, name = name, quality = quality}, min = count}
        key[#key + 1] = name .. "/" .. quality .. "=" .. count
    end
    if wagon.type == "fluid-wagon" then
        for name, amount in pairs(wagon.get_fluid_contents()) do add("fluid", name, "normal", math.floor(amount)) end
    else
        for _, item in pairs(wagon.get_inventory(defines.inventory.cargo_wagon).get_contents()) do add("item", item.name, item.quality, item.count) end
    end

    -- Writing the filters is slow, and most wagons have not changed since the last time
    key = table.concat(key, ",")
    if key == unit.signals then return false end
    unit.signals = key
    local behavior = unit.combinator.get_or_create_control_behavior()
    local section = behavior.get_section(1) or behavior.add_section()
    section.filters = filters
    return true
end

return signals
