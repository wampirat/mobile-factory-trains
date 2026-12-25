-- The hidden drills of the mining and pumpjack wagons.
local hidden = require("scripts.hidden")

local drill = {}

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
    local position, range = hidden.position_of(wagon), machine.prototype.get_mining_drill_radius(machine.quality)
    if target then
        if math.abs(target.position.x - position.x) <= range and math.abs(target.position.y - position.y) <= range then return end
        unit.mining_progress = machine.mining_progress
    else
        local names = resources_for(machine)
        if #names == 0 or wagon.surface.count_entities_filtered{name = names, position = position, radius = range, limit = 1} == 0 then return end
    end
    hidden.replace_machine(unit, machine.name).destroy()
end

-- Drills and agricultural towers work only in wagons that stand on level track on the ground
local function may_work(wagon)
    local drawn = wagon.draw_data
    return wagon.speed == 0 and drawn.slope == 0 and drawn.height == 0
end

-- Switches the drill or tower on or off. Returns whether that changed anything
function drill.switch(unit)
    local machine, stopped = unit.machine, not may_work(unit.wagon)
    if machine.disabled_by_script == stopped then return false end
    machine.disabled_by_script = stopped
    machine.custom_status = stopped and {diode = defines.entity_status_diode.yellow, label = {"mobile-factory-trains.drill-stopped"}} or nil
    return true
end

function drill.update(unit)
    drill.switch(unit)
    if unit.machine.disabled_by_script then return end
    look_for_resources(unit)
    if unit.wagon.type == "cargo-wagon" then unit.machine.drop_target = unit.wagon end -- pumpjacks have pipes
end

return drill
