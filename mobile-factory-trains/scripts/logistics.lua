-- Logistic robots of the roboport wagon. The game gives them nothing to do in a personal roboport, so while the train stands they get a
-- hidden roboport. It belongs to a hidden force, which keeps its network apart from those of the player and of other trains.
-- They serve all logistic chests in range, also those of other networks: requester and buffer chests get what the train carries, and
-- the contents of active provider chests go into the train. What robots of another network already bring or fetch is left to them. Each of these chests has a hidden one, its proxy, which the robots fly to.
-- unit.logistics: port, provider, storage, chests[unit number] = {chest, proxy, gives}
local hidden = require("scripts.hidden")
local items = require("scripts.items")

local logistics = {}

local PORT, PROVIDER, STORAGE = "roboport-wagon-port", "roboport-wagon-provider", "roboport-wagon-storage"
local REQUESTER_PROXY, PROVIDER_PROXY = "roboport-wagon-requester-proxy", "roboport-wagon-provider-proxy"
logistics.HIDDEN = {PORT, PROVIDER, STORAGE, REQUESTER_PROXY, PROVIDER_PROXY}

local RADIUS = 25          -- of the port, see prototypes/roboport.lua
local SEARCH_TICKS = 60    -- between two looks for chests
local PORT_ENERGY = 10e6   -- its buffer
local FORCES = 8           -- at most so many hidden forces for each force, one for every train in the same place
local CHEST, CARGO = defines.inventory.chest, defines.inventory.cargo_wagon

local MEMBER = defines.logistic_member_index.logistic_container

local function key_of(item) return item.name .. "/" .. item.quality end

local function is_logistic_robot(name)
    local entity = prototypes.item[name].place_result
    return entity ~= nil and entity.type == "logistic-robot"
end

-- A hidden force without another port close enough to join
local function free_force(wagon)
    local owner = wagon.force
    for i = 1, FORCES do
        local name = "mobile-factory-trains-" .. owner.index .. "-" .. i
        local force = game.forces[name]
        if not force then
            if #game.forces >= 60 then return end -- the game has room for 64
            force = game.create_force(name)
            force.set_friend(owner, true)
            owner.set_friend(force, true)
        end
        if wagon.surface.count_entities_filtered{name = PORT, force = force, position = wagon.position, radius = 4 * RADIUS, limit = 1} == 0 then
            for _, field in pairs({"worker_robots_speed_modifier", "worker_robots_battery_modifier", "worker_robots_storage_bonus"}) do
                force[field] = owner[field]
            end
            return force
        end
    end
end

-- Robots outside. A port without power has no network, but its robots are still there
local function robots_of(state)
    local network = state.port.logistic_network
    if network then return network.logistic_robots end
    return state.port.surface.find_entities_filtered{type = "logistic-robot", force = state.port.force, position = state.port.position, radius = 2 * RADIUS}
end

-- From the power of the train, and when that is not enough, from what the personal roboport has stored
local function charge(unit, port)
    for _, source in ipairs({unit.machine, unit.wagon.grid.equipment[1]}) do
        local energy = math.min(source.energy, PORT_ENERGY - port.energy)
        if energy > 0 then
            port.energy = port.energy + energy
            source.energy = source.energy - energy
        end
    end
end

local function create(wagon, name, position, force, quality)
    local entity = wagon.surface.create_entity{name = name, position = position, force = force, quality = quality, create_build_effect_smoke = false}
    entity.destructible = false
    return entity
end

-- Chests in range that no other train serves
local function find_chests(unit)
    local p, found = hidden.position_of(unit.wagon), {}
    for _, chest in pairs(unit.wagon.surface.find_entities_filtered{
        type = "logistic-container", force = unit.wagon.force, area = {{p.x - RADIUS, p.y - RADIUS}, {p.x + RADIUS, p.y + RADIUS}}
    }) do
        local mode, owner = chest.prototype.logistic_mode, storage.served[chest.unit_number]
        if (mode == "requester" or mode == "buffer" or mode == "active-provider") and (not owner or owner == unit.id) then
            found[chest.unit_number] = chest
        end
    end
    return found
end

-- Moves everything from one inventory into others, and gives the rest to drop, a function that takes a stack
local function empty(from, targets, drop)
    if from.is_empty() then return end
    for i = 1, #from do
        local stack = from[i]
        for _, target in ipairs(targets) do
            if not stack.valid_for_read then break end
            local inserted = target.insert(stack)
            if inserted > 0 then stack.count = stack.count - inserted end
        end
        if drop and stack.valid_for_read then
            drop(stack)
            stack.clear()
        end
    end
end

-- What robots of other networks bring to a chest (key = targeted_items_deliver) or fetch from it (targeted_items_pickup)
local function targeted(chest, key)
    local counts = {}
    local point = chest.get_logistic_point(MEMBER)
    for _, item in pairs(point and point[key] or {}) do
        counts[key_of(item)] = (counts[key_of(item)] or 0) + item.count
    end
    return counts
end

-- What a requester or buffer chest is still missing: a list of {name, quality, count}
local function missing_in(chest)
    local inventory, point, list = chest.get_inventory(CHEST), chest.get_logistic_point(MEMBER), {}
    local coming = targeted(chest, "targeted_items_deliver")
    for _, filter in pairs(point and point.enabled and point.filters or {}) do
        local quality = filter.quality or "normal"
        local count = filter.count - inventory.get_item_count{name = filter.name, quality = quality} - (coming[filter.name .. "/" .. quality] or 0)
        if count > 0 then list[#list + 1] = {name = filter.name, quality = quality, count = count} end
    end
    return list
end

-- Gives a chest what the robots have brought, but no more than it still needs: another network may have been faster
local function deliver(entry)
    local from, to = entry.proxy.get_inventory(CHEST), entry.chest.get_inventory(CHEST)
    if from.is_empty() then return end
    for _, item in ipairs(missing_in(entry.chest)) do
        for i = 1, #from do
            local stack = from[i]
            if item.count > 0 and stack.valid_for_read and stack.name == item.name and stack.quality.name == item.quality then
                local count = to.insert{
                    name = item.name, quality = item.quality, count = math.min(stack.count, item.count),
                    health = stack.health, spoil_percent = stack.spoil_percent
                }
                item.count, stack.count = item.count - count, stack.count - count
            end
        end
    end
end

local function release(entry, id, targets, drop)
    if entry.proxy.valid then
        if entry.chest.valid then
            -- What was not yet fetched from the chest belongs to it
            if entry.gives then empty(entry.proxy.get_inventory(CHEST), {entry.chest.get_inventory(CHEST)}) else deliver(entry) end
        end
        empty(entry.proxy.get_inventory(CHEST), targets, drop)
        entry.proxy.destroy()
    end
    storage.served[id] = nil
end

-- Ends the work of the robots and brings them and all that they carry back. targets = inventories to put it in, what does not fit is dropped
function logistics.close(unit, targets)
    local state = unit.logistics
    if not state then return end
    unit.logistics = nil
    local place = state.port.valid and state.port or unit.wagon.valid and unit.wagon
    local surface, position = place and place.surface, place and place.position
    local function drop(stack)
        if surface then surface.spill_item_stack{position = position, stack = stack} end
    end
    if state.port.valid then
        for _, robot in pairs(robots_of(state)) do
            empty(robot.get_inventory(defines.inventory.robot_cargo), targets, drop)
            local item = {name = robot.prototype.items_to_place_this[1].name, count = 1, quality = robot.quality.name}
            local kept = false
            for _, target in ipairs(targets) do kept = kept or target.insert(item) > 0 end
            if not kept then drop(item) end
            robot.destroy()
        end
        empty(state.port.get_inventory(defines.inventory.roboport_robot), targets, drop)
    end
    for id, entry in pairs(state.chests) do release(entry, id, targets, drop) end
    for _, chest in pairs({state.provider, state.storage}) do
        if chest.valid then
            empty(chest.get_inventory(CHEST), targets, drop)
            chest.destroy()
        end
    end
    if state.port.valid then state.port.destroy() end
end

local function has_room(stack, targets)
    for _, target in ipairs(targets) do
        if target.can_insert(stack) then return true end
    end
    return false
end

-- The first stack of an active provider chest that the train has room for, and how much of it no other robot fetches
local function free_stack(chest, targets)
    local inventory, fetched = chest.get_inventory(CHEST), targeted(chest, "targeted_items_pickup")
    for i = 1, #inventory do
        local stack = inventory[i]
        if stack.valid_for_read then
            local free = inventory.get_item_count{name = stack.name, quality = stack.quality.name} - (fetched[stack.name .. "/" .. stack.quality.name] or 0)
            if free > 0 and has_room(stack, targets) then return stack, math.min(free, stack.count) end
        end
    end
end

-- Whether the train has something for one of the chests or room for what is in them
local function has_work(chests, targets)
    for _, chest in pairs(chests) do
        if chest.prototype.logistic_mode == "active-provider" then
            if free_stack(chest, targets) then return true end
        else
            for _, item in ipairs(missing_in(chest)) do
                for _, target in ipairs(targets) do
                    if target.get_item_count{name = item.name, quality = item.quality} > 0 then return true end
                end
            end
        end
    end
    return false
end

local function open(unit)
    local wagon = unit.wagon
    local force = free_force(wagon)
    if not force then return end
    local p = hidden.position_of(wagon)
    unit.logistics = {
        port = create(wagon, PORT, p, force, wagon.quality), provider = create(wagon, PROVIDER, p, force), storage = create(wagon, STORAGE, p, force), chests = {}
    }
    return unit.logistics
end

local function update_chests(unit, state, found, targets)
    for id, entry in pairs(state.chests) do
        if not found[id] then
            release(entry, id, targets, function(stack) unit.wagon.surface.spill_item_stack{position = unit.wagon.position, stack = stack} end)
            state.chests[id] = nil
        end
    end
    for id, chest in pairs(found) do
        if not state.chests[id] then
            local gives = chest.prototype.logistic_mode == "active-provider"
            state.chests[id] = {chest = chest, gives = gives, proxy = create(unit.wagon, gives and PROVIDER_PROXY or REQUESTER_PROXY, chest.position, state.port.force)}
            storage.served[id] = unit.id
        end
    end
end

-- What a chest still wants, and the same as the request of its proxy
local function request(entry, wanted, targets)
    local filters, key = {}, {}
    deliver(entry)
    empty(entry.proxy.get_inventory(CHEST), targets)
    for i, item in ipairs(missing_in(entry.chest)) do
        filters[i] = {value = {type = "item", name = item.name, quality = item.quality, comparator = "="}, min = item.count}
        key[i] = key_of(item) .. "=" .. item.count
        local want = wanted[key_of(item)]
        if want then want.count = want.count + item.count else wanted[key_of(item)] = item end
    end
    key = table.concat(key, ",")
    if key ~= entry.request then
        entry.request = key
        local own = entry.proxy.get_logistic_point(MEMBER)
        local section = own.get_section(1) or own.add_section()
        section.filters = filters
    end
end

-- Shows the robots one stack of an active provider chest at a time, as long as the train has room for it
local function offer(entry, targets)
    local to = entry.proxy.get_inventory(CHEST)
    if not to.is_empty() then return end
    local stack, count = free_stack(entry.chest, targets)
    if stack then to[1].transfer_stack(stack, count) end
end

-- One round of work. stocks = the cargo wagons of the train
function logistics.work(unit, stocks, moving)
    local cargo, state = unit.wagon.get_inventory(CARGO), unit.logistics
    local targets = {}
    for i, stock in ipairs(stocks) do targets[i] = stock.inventory end
    targets[#targets + 1] = cargo
    if state and not (state.port.valid and state.provider.valid and state.storage.valid) then return logistics.close(unit, {cargo, table.unpack(targets)}) end
    if state then charge(unit, state.port) end
    if moving then return logistics.close(unit, {cargo, table.unpack(targets)}) end

    if game.tick >= (unit.next_search or 0) then
        unit.next_search = game.tick + SEARCH_TICKS
        local robots = {}
        for _, item in pairs(cargo.get_contents()) do
            if is_logistic_robot(item.name) then robots[#robots + 1] = item end
        end
        if not state and #robots == 0 then return end
        local found = find_chests(unit)
        -- Robots at rest are in the cargo of the wagon, where the player can see them
        local busy = state and #robots_of(state) > 0
        if not next(found) or not busy and not has_work(found, targets) then return logistics.close(unit, {cargo, table.unpack(targets)}) end
        if not state then
            state = open(unit)
            if not state then return end
            charge(unit, state.port)
        end
        for _, item in pairs(robots) do
            items.move(cargo, state.port.get_inventory(defines.inventory.roboport_robot), item.name, item.quality, item.count)
        end
        update_chests(unit, state, found, targets)
    end
    if not state then return end

    local wanted = {}
    empty(state.storage.get_inventory(CHEST), targets)
    for _, entry in pairs(state.chests) do
        if entry.chest.valid and entry.proxy.valid then
            if entry.gives then offer(entry, targets) else request(entry, wanted, targets) end
        end
    end

    -- The provider holds what is wanted, less what is already on its way
    local provider = state.provider.get_inventory(CHEST)
    for _, item in pairs(provider.get_contents()) do
        local want = wanted[key_of(item)]
        if want then want.count = want.count - item.count
        else items.move(provider, cargo, item.name, item.quality, item.count) end
    end
    for _, robot in pairs(robots_of(state)) do
        for _, item in pairs(robot.get_inventory(defines.inventory.robot_cargo).get_contents()) do
            local want = wanted[key_of(item)]
            if want then want.count = want.count - item.count end
        end
    end
    local list = {}
    for _, want in pairs(wanted) do list[#list + 1] = want end
    if #list > 0 then items.supply(provider, list, {items.stock_of(unit.wagon), table.unpack(stocks)}) end
end

-- Robots in the wagon and outside
function logistics.count(unit)
    local state = unit.logistics
    if not (state and state.port.valid) then return 0, 0 end
    return state.port.get_inventory(defines.inventory.roboport_robot).get_item_count(), #robots_of(state)
end

return logistics
