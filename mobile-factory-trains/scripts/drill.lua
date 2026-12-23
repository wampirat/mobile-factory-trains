-- The hidden drills of the mining and pumpjack wagons.
local hidden = require("scripts.hidden")
local items = require("scripts.items")

local drill = {}

local RANGE = 3 -- resource_searching_radius of both drills

-- Names of the resources that a drill can mine. Depends only on the prototypes, so it need not be saved
local mineable = {}
local function resources_for(machine)
    local names = mineable[machine.name]
    if not names then
        names = {}
        local categories = machine.prototype.resource_categories
        for name, resource in pairs(prototypes.get_entity_filtered{{filter = "type", type = "resource"}}) do
            if categories[resource.resource_category] then names[#names + 1] = name end
        end
        mineable[machine.name] = names
    end
    return names
end

-- A drill that is moved keeps mining what it found at its old position, however far away.
-- Only a new drill looks for resources again, so replace it once its target is out of range.
local function look_for_resources(unit)
    local machine, wagon = unit.machine, unit.wagon
    local target = machine.mining_target
    -- A new drill finds its target a few ticks later and starts from zero then, so it gets the progress of the old one here
    if unit.mining_progress and target then
        machine.mining_progress = machine.mining_progress + unit.mining_progress
        unit.mining_progress = nil
    end

    if not unit.moved then return end
    unit.moved = nil
    local position = hidden.position_of(wagon)
    if target then
        if math.abs(target.position.x - position.x) <= RANGE and math.abs(target.position.y - position.y) <= RANGE then return end
        unit.mining_progress = machine.mining_progress
    else
        local names = resources_for(machine)
        if #names == 0 or wagon.surface.count_entities_filtered{name = names, position = position, radius = RANGE, limit = 1} == 0 then return end
    end
    hidden.replace_machine(unit, machine.name).destroy()
end

-- A drill cannot drop ore into a wagon on elevated rails, but it can into a hidden box on the ground
local function choose_drop_target(unit)
    local machine, wagon = unit.machine, unit.wagon
    local cargo = wagon.get_inventory(defines.inventory.cargo_wagon)
    if not cargo then return end -- pumpjacks have pipes
    if unit.box then
        items.unload(unit.box.get_inventory(defines.inventory.chest), {{inventory = cargo}})
    end
    machine.drop_target = wagon
    if machine.drop_target == wagon then
        if unit.box and unit.box.get_inventory(defines.inventory.chest).is_empty() then
            unit.box.destroy()
            unit.box = nil
        end
        return
    end
    unit.box = unit.box or hidden.create("mining-wagon-box", wagon)
    machine.drop_target = unit.box
end

function drill.update(unit)
    look_for_resources(unit)
    choose_drop_target(unit)
end

return drill
