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

-- The game counts a resource as in range by its centre, in a square
local function in_range(unit, position)
    local center, range = hidden.position_of(unit.wagon), unit.machine.prototype.get_mining_drill_radius(unit.machine.quality)
    return math.abs(position.x - center.x) <= range and math.abs(position.y - center.y) <= range
end

local function has_resources(unit)
    local names = resources_for(unit.machine)
    if #names == 0 then return false end
    local center, range = hidden.position_of(unit.wagon), unit.machine.prototype.get_mining_drill_radius(unit.machine.quality)
    local area = {{center.x - range, center.y - range}, {center.x + range, center.y + range}}
    for _, resource in pairs(unit.wagon.surface.find_entities_filtered{name = names, area = area}) do
        if in_range(unit, resource.position) then return true end -- the search also finds what only touches the area
    end
    return false
end

-- A drill that stops where there is nothing to mine is switched off, or the game would flash the icon for missing resources
-- over it. Only a drill that used up the resources at this stop shows the icon, until the train leaves.
-- Without a power network it stays on for the warning about that.
-- The search is slow, so there is one when the wagon is new and one at each stop. unit.looked = it is done
local function look_at_ground(unit)
    if not unit.looked then
        unit.looked, unit.mined = true, has_resources(unit)
        if unit.mined and unit.nothing then unit.moved = true end -- a new drill has to look for them
    end
    unit.nothing = not unit.mined and unit.machine.is_connected_to_electric_network() or nil
end

-- A drill that is moved keeps mining what it found at its old position, however far away.
-- Only a new drill looks for resources again, so replace it once its target is out of range.
local function look_for_resources(unit)
    local machine = unit.machine
    local target = machine.mining_target
    -- A new drill finds its target a few ticks later and starts from zero then, so it gets the progress of the old one here
    if unit.mining_progress and target then
        machine.mining_progress = machine.mining_progress + unit.mining_progress
        machine.bonus_mining_progress = machine.bonus_mining_progress + (unit.bonus_progress or 0)
        unit.mining_progress, unit.bonus_progress = nil, nil
    end

    if not unit.moved then return end
    -- Ore that was finished when the train left is still in the drill, and would be lost with it. So that drill first puts it into the wagon
    if target and unit.wagon.type == "cargo-wagon" and machine.status == defines.entity_status.waiting_for_space_in_destination then return end
    unit.moved = nil
    if target then
        if in_range(unit, target.position) then return end
        unit.mining_progress, unit.bonus_progress = machine.mining_progress, machine.bonus_mining_progress -- the bonus is that of mining productivity
    elseif not unit.mined then
        return
    end
    hidden.replace_machine(unit, machine.name).destroy()
end

-- Drills and agricultural towers work only in wagons that stand on level track on the ground
function drill.may_work(wagon)
    local drawn = wagon.draw_data
    return wagon.speed == 0 and drawn.slope == 0 and drawn.height == 0
end

-- Switches the drill on or off. Returns whether that changed anything
function drill.switch(unit)
    local machine, may_work = unit.machine, drill.may_work(unit.wagon)
    if may_work and not unit.frozen then look_at_ground(unit) else unit.looked = nil end
    local label = unit.frozen and "entity-status.frozen" or not may_work and "mobile-factory-trains.drill-stopped" or unit.nothing and "entity-status.no-minable-resources" or nil
    if machine.disabled_by_script == (label ~= nil) and unit.stopped == label then return false end
    machine.disabled_by_script = label ~= nil
    unit.stopped = label
    machine.custom_status = label and {diode = defines.entity_status_diode[unit.frozen and "red" or "yellow"], label = {label}} or nil
    return true
end

function drill.update(unit)
    drill.switch(unit)
    if unit.machine.disabled_by_script then return end
    look_for_resources(unit)
    if unit.wagon.type == "cargo-wagon" then unit.machine.drop_target = unit.wagon end -- pumpjacks have pipes
end

return drill
