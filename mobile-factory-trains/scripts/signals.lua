-- The contents of each wagon as circuit signals, sent by its hidden combinator.
local signals = {}

-- Returns whether they have changed
function signals.update(unit)
    local wagon, contents, type, key = unit.wagon, nil, "item", ""
    if wagon.type == "fluid-wagon" then
        contents, type = {}, "fluid"
        for name, amount in pairs(wagon.get_fluid_contents()) do
            if amount >= 1 then contents[#contents + 1] = {name = name, quality = "normal", count = math.floor(amount)} end
        end
    else
        contents = wagon.get_inventory(defines.inventory.cargo_wagon).get_contents()
    end
    for _, item in ipairs(contents) do key = key .. item.name .. "/" .. item.quality .. "=" .. item.count .. "," end

    -- Writing the filters is slow, and most wagons have not changed since the last time
    if key == unit.signals then return false end
    unit.signals = key
    local filters = {}
    for i, item in ipairs(contents) do filters[i] = {value = {type = type, name = item.name, quality = item.quality}, min = item.count} end
    local behavior = unit.combinator.get_or_create_control_behavior()
    local section = behavior.get_section(1) or behavior.add_section()
    section.filters = filters
    return true
end

return signals
