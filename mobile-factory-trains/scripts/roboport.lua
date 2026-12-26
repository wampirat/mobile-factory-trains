-- Rules of the roboport wagon. The robots belong to a personal roboport in a locked equipment grid of the wagon, so the game itself
-- keeps them apart from other networks and sends them out only while the train stands. They live in the wagon's own cargo, and the
-- game gives them only what is there. The script brings power and materials, and takes back robots that the train has left behind.
local items = require("scripts.items")
local logistics = require("scripts.logistics")

local roboport = {}

local EQUIPMENT = "roboport-wagon-equipment"
local RADIUS = 25              -- of the equipment, see prototypes/roboport.lua
local LEFT_BEHIND = RADIUS + 15 -- robots farther away than this come back at once
local FETCH_TICKS = 60         -- between two looks for something to build
local MOST_GHOSTS = 200        -- that are looked at
local STOCK = 50               -- no more of one item than this at a time, unless a stack is larger
local ROBOTS, REPAIR_PACKS = 50, 20
local FREE_SLOTS = 4           -- with fewer than this, what is not needed goes to cargo wagons

-- Items that are always kept in the wagon, with how many of them
local kept
local function kept_items()
    if kept then return kept end
    kept = {}
    for name, item in pairs(prototypes.item) do
        if item.place_result and item.place_result.type == "construction-robot" then kept[name] = ROBOTS
        elseif item.place_result and item.place_result.type == "logistic-robot" then kept[name] = 0
        elseif item.type == "repair-tool" then kept[name] = REPAIR_PACKS end
    end
    return kept
end

-- The roboport has the quality of its wagon
function roboport.equip(wagon)
    local grid = wagon.grid
    if grid.find({name = EQUIPMENT, quality = wagon.quality}) then return end
    grid.clear() -- a wagon from a blueprint has a ghost of it, and an upgraded one that of the old wagon
    grid.put{name = EQUIPMENT, quality = wagon.quality}
end

-- A wagon from a blueprint also asks robots for the equipment, which nobody has. Other requests stay
local function cancel_request(wagon)
    local proxy = wagon.item_request_proxy
    if not proxy then return end
    local plan, found = {}, false
    for _, entry in pairs(proxy.insert_plan) do
        local id = entry.id.name
        if (type(id) == "string" and id or id.name) == EQUIPMENT then found = true else plan[#plan + 1] = entry end
    end
    if not found then return end
    if #plan > 0 then proxy.insert_plan = plan else proxy.destroy() end
end

function roboport.network(wagon)
    local cell = wagon.logistic_cell
    return cell and cell.logistic_network
end

local function charge(unit)
    local machine, port = unit.machine, unit.wagon.grid.equipment[1]
    local energy = port and math.min(machine.energy, port.max_energy - port.energy) or 0
    if energy > 0 then
        port.energy = port.energy + energy
        machine.energy = machine.energy - energy
    end
end

-- distance = nil for all of them
local function call_back(wagon, network, distance)
    local here, cargo = wagon.position, wagon.get_inventory(defines.inventory.cargo_wagon)
    local function keep(stack)
        local inserted = cargo.insert(stack)
        if inserted < stack.count then
            stack.count = stack.count - inserted
            wagon.surface.spill_item_stack{position = here, stack = stack}
        end
    end
    for _, robot in pairs(network.construction_robots) do
        local x, y = robot.position.x - here.x, robot.position.y - here.y
        if not distance or x * x + y * y > distance * distance then
            local carried = robot.get_inventory(defines.inventory.robot_cargo)
            for i = 1, carried and #carried or 0 do
                if carried[i].valid_for_read then keep(carried[i]) end
            end
            carried = {name = robot.prototype.items_to_place_this[1].name, count = 1, quality = robot.quality.name}
            robot.destroy()
            if cargo.insert(carried) == 0 then wagon.surface.spill_item_stack{position = here, stack = carried} end
        end
    end
end

-- What the robots need to build everything in range: a list for items.supply
local function needed_items(wagon)
    local p, counts, list = wagon.position, {}, {}
    local function add(name, quality, count)
        local key = name .. "/" .. quality
        if not counts[key] then
            counts[key] = {name = name, quality = quality, count = 0}
            list[#list + 1] = counts[key]
        end
        counts[key].count = counts[key].count + count
    end
    local function add_entity(prototype, quality)
        local item = prototype.items_to_place_this and prototype.items_to_place_this[1]
        if item then add(item.name, quality, item.count or 1) end
    end
    local search = {area = {{p.x - RADIUS, p.y - RADIUS}, {p.x + RADIUS, p.y + RADIUS}}, force = wagon.force, limit = MOST_GHOSTS}
    search.type = {"entity-ghost", "tile-ghost", "item-request-proxy"}
    for _, ghost in pairs(wagon.surface.find_entities_filtered(search)) do
        if ghost.type ~= "item-request-proxy" then add_entity(ghost.ghost_prototype, ghost.type == "entity-ghost" and ghost.quality.name or "normal") end
        if ghost.type ~= "tile-ghost" then
            for _, item in pairs(ghost.item_requests) do add(item.name, item.quality, item.count) end
        end
    end
    search.type, search.to_be_upgraded = nil, true
    for _, entity in pairs(wagon.surface.find_entities_filtered(search)) do
        local target, quality = entity.get_upgrade_target()
        if target then add_entity(target, (quality or entity.quality).name) end
    end
    return list, counts
end

-- What robots in the air carry, by the same keys. It is on its way to a ghost that still counts as needed
local function carried_items(network)
    local counts = {}
    for _, robot in pairs(network and network.construction_robots or {}) do
        for _, item in pairs(robot.get_inventory(defines.inventory.robot_cargo).get_contents()) do
            local key = item.name .. "/" .. item.quality
            counts[key] = (counts[key] or 0) + item.count
        end
    end
    return counts
end

local function fetch(wagon, stocks, network)
    local cargo = wagon.get_inventory(defines.inventory.cargo_wagon)
    local wanted, needed = needed_items(wagon)
    local always, carried = kept_items(), carried_items(network)

    if cargo.count_empty_stacks() < FREE_SLOTS then
        for _, item in pairs(cargo.get_contents()) do
            if not needed[item.name .. "/" .. item.quality] and not always[item.name] then
                local left = item.count
                for _, stock in ipairs(stocks) do
                    left = left - items.move(cargo, stock.inventory, item.name, item.quality, left)
                    if left <= 0 then break end
                end
            end
        end
    end

    for _, want in ipairs(wanted) do
        want.count = math.min(want.count, math.max(STOCK, prototypes.item[want.name].stack_size))
            - cargo.get_item_count{name = want.name, quality = want.quality} - (carried[want.name .. "/" .. want.quality] or 0)
    end
    local out = network and #network.construction_robots or 0
    for name, count in pairs(always) do
        if count == ROBOTS then count = count - out end
        count = count - cargo.get_item_count(name)
        if count > 0 then wanted[#wanted + 1] = {name = name, count = count} end
    end
    items.supply(cargo, wanted, stocks)
end

-- When the wagon freezes all robots come back. Without the roboport in its grid they cannot leave
function roboport.close(unit)
    local wagon = unit.wagon
    local port = wagon.grid.equipment[1]
    if not port then return end
    logistics.close(unit, {wagon.get_inventory(defines.inventory.cargo_wagon)})
    local network = roboport.network(wagon)
    if network then call_back(wagon, network) end
    unit.machine.energy = unit.machine.energy + port.energy
    wagon.grid.clear()
end

-- One round of work. stocks = the cargo wagons of the train
function roboport.work(unit, stocks, moving)
    cancel_request(unit.wagon)
    roboport.equip(unit.wagon)
    local network = roboport.network(unit.wagon)
    if network then call_back(unit.wagon, network, LEFT_BEHIND) end
    logistics.work(unit, stocks, moving)
    charge(unit)
    if not moving and #stocks > 0 and game.tick >= (unit.next_fetch or 0) then
        unit.next_fetch = game.tick + FETCH_TICKS
        fetch(unit.wagon, stocks, network)
    end
end

return roboport
