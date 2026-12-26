-- Where the hidden machines of a train stand during the ride: far away on the same surface, where nothing is around them.
-- So they need not be moved with their wagons. Nobody gets there, and the game does not need chunks for it.
-- With its wagon stays what draws itself while a player looks at it, a turret with an enemy near, and a machine that a player
-- points at, has a window of or follows with the camera, because the game knows it only where it is. unit.exact = true for these. They are moved every tick.
-- Each train has a place of its own, record.slot, so that its poles do not reach the machines of another one.
-- The pollution that the machines make there is brought to the wagons.
local beacon = require("scripts.beacon")
local hidden = require("scripts.hidden")
local overlay = require("scripts.overlay")
local tower = require("scripts.tower")
local units = require("scripts.units")
local wagon_types = require("scripts.wagon-types")

local parking = {}

local EDGE = 900000     -- x of the first chunk. The map ends at 1000000
local CHUNK = 32
local ROW = 2 * CHUNK   -- between two trains. Poles reach machines up to 6.3 tiles away
local SPACE = 8         -- between two wagons, more than a hidden beacon reaches
local IN_LINE = CHUNK / SPACE
local IN_CHUNK = IN_LINE * IN_LINE
local RANGE = 1.5       -- times the range of a turret: with the best quality it reaches this much further
local READY = 10        -- and tiles for getting ready to shoot
local WORK_TICKS = 15   -- between two rounds of work, see trains.lua
local LOOK = 1.5        -- tiles between two looks at the riders, at least, for trains that go along the border of a chunk

-- index = number of the wagon in its train
local function place_of(slot, index)
    local before = (index - 1) % IN_CHUNK
    return {
        x = EDGE + math.floor((index - 1) / IN_CHUNK) * CHUNK + (before % IN_LINE + 0.5) * SPACE,
        y = (slot - 1) * ROW + (math.floor(before / IN_LINE) + 0.5) * SPACE
    }
end

-- Whether a unit stays near its wagon: its machine works on what is around the train
function parking.rides(unit)
    local type = unit.machine and wagon_types[unit.name]
    return type and (type.turret or type.by_chunk or type.by_tiles) or false
end

local function park(record, unit)
    local place = place_of(record.slot, unit.seat)
    unit.pole.teleport(place)
    if not unit.machine then return end
    unit.machine.teleport(place)
    unit.moved = true
    unit.fx.last = nil -- too old when it comes back
    beacon.move(unit)
    if not unit.fx.unseen then overlay.show(unit, true) end
    if unit.crane then tower.follow(unit, true) end -- the crane belongs over its tower
end

-- A pin that a player sets on a wagon may be on its hidden machine, and would lead to the parking. It is put on the wagon before
-- machines go there. A player can only pin a machine that is with its wagon, so nobody has to look for pins at other times
local function move_pins()
    for _, player in ipairs(game.connected_players) do
        for _, pin in pairs(player.get_pins()) do
            local targets, changed = pin.targets, false
            for i, entity in pairs(targets) do
                local unit = entity.valid and units.of(entity)
                if unit and unit.wagon.valid and entity ~= unit.wagon then targets[i], changed = unit.wagon, true end
            end
            if changed then pin.targets = targets end
        end
    end
end

-- How far from a turret an enemy may be until the next look
local function guarded(unit, speed)
    return unit.machine.prototype.attack_parameters.range * RANGE + READY + math.abs(speed) * WORK_TICKS
end

local function is_enemy_near(wagon, distance)
    return wagon.surface.find_nearest_enemy{position = wagon.position, max_distance = distance, force = wagon.force} ~= nil
end

-- What a player points at, what is in their window, and what the camera follows in remote view
local function used_by(player)
    return player.selected, player.opened_gui_type == defines.gui_type.entity and player.opened or nil,
        player.controller_type == defines.controllers.remote and player.centered_on or nil
end

-- Decides anew which machines stay with their wagons, and puts them there or on the parking. Runs in every round of work
function parking.choose(record)
    local speed, used, exact, looked, enemies = record.train.speed, {}, {}, false, nil
    for _, player in ipairs(game.connected_players) do
        for _, entity in pairs({used_by(player)}) do
            local unit = entity.valid and units.of(entity)
            if unit then used[unit.id] = true end
        end
    end
    for _, unit in ipairs(record.units) do
        local type = unit.machine and wagon_types[unit.name]
        if type then
            -- A radar or a lightning collector is not far behind, so on the screen the mouse could find it on another wagon
            local shown = not unit.fx.unseen and (type.turret or type.tower or type.by_chunk or type.by_tiles)
            local stays = used[unit.id] or shown
            if type.turret and not stays then
                local distance = guarded(unit, speed)
                -- One look around the whole train, from its middle, saves those around each turret when there are no enemies
                if enemies == nil then
                    enemies = record.turrets < 2 or is_enemy_near(record.units[math.ceil(#record.units / 2)].wagon, distance + record.length)
                end
                stays = enemies and is_enemy_near(unit.wagon, distance)
            end
            if stays then
                exact[#exact + 1] = unit
                if not unit.exact then
                    record.travelled = math.huge -- its pole comes along at once
                    overlay.hide(unit)
                end
            elseif unit.exact and not (type.by_chunk or type.by_tiles) then
                if not looked then
                    move_pins()
                    looked = true
                end
                park(record, unit)
            end
            unit.exact = stays and true or nil
        end
    end
    record.exact = exact
end

-- A player points at a wagon: its machine comes at once, so that a click finds it
function parking.on_selected(event)
    local entity = game.get_player(event.player_index).selected
    local unit = entity and units.of(entity)
    if not (unit and unit.machine and unit.wagon.valid) or unit.exact then return end
    local record = storage.trains[unit.wagon.train.id]
    if not (record and record.slot) then return end
    local position = hidden.position_of(unit.wagon)
    unit.pole.teleport(position)
    unit.machine.teleport(position)
    beacon.move(unit)
    overlay.hide(unit)
    unit.exact = true
    record.exact[#record.exact + 1] = unit
end

-- Puts the machines and poles of a train on its place
function parking.enter(record)
    local used, slot = {}, 1
    for _, other in pairs(storage.trains) do
        if other.slot then used[other.slot] = true end
    end
    while used[slot] do slot = slot + 1 end
    record.slot, record.lag, record.reach = slot, 0, 0
    for i, unit in ipairs(record.units) do
        unit.at, unit.seat = unit.wagon.position, i
        local type = unit.machine and wagon_types[unit.name]
        -- Every machine is with its wagon now, so parking.choose puts the others away
        if type and not (type.by_chunk or type.by_tiles) then unit.exact = true elseif not type then park(record, unit) end
    end
    parking.choose(record)
end

-- A radar covers whole chunks around its own, so it shows the same wherever it is in this chunk. It is moved, with its pole, when
-- its wagon is in another one. A lightning collector has a round area, so it is moved after type.by_tiles.
-- Nobody has to look at them until the train has gone as far as the first of them can wait
function parking.move_riders(record)
    local reach = CHUNK
    for _, unit in ipairs(record.riders) do
        local wanted, present, tiles = unit.wagon.draw_data.position, unit.machine.position, wagon_types[unit.name].by_tiles
        local behind = math.max(math.abs(wanted.x - present.x), math.abs(wanted.y - present.y))
        if tiles and behind >= tiles - 0.01 or not tiles and (math.floor(wanted.x / CHUNK) ~= math.floor(present.x / CHUNK) or math.floor(wanted.y / CHUNK) ~= math.floor(present.y / CHUNK)) then
            unit.pole.teleport(wanted)
            unit.machine.teleport(wanted)
            beacon.move(unit)
            behind = 0
        end
        if tiles then
            reach = math.min(reach, tiles - behind)
        else
            local x, y = wanted.x % CHUNK, wanted.y % CHUNK
            reach = math.min(reach, x, y, CHUNK - x, CHUNK - y)
        end
    end
    record.lag, record.reach = 0, math.max(LOOK, reach)
end

-- Brings the pollution to the chunks where the wagons are now, and notes where they are, for units.lua
function parking.update(record)
    local surface, total, wagons = record.units[1].wagon.surface, 0, {}
    for i = 1, #record.units, IN_CHUNK do
        local place = place_of(record.slot, i)
        local amount = surface.get_pollution(place)
        if amount > 0 then
            surface.set_pollution(place, 0)
            total = total + amount
        end
    end
    for _, unit in ipairs(record.units) do
        unit.at = unit.wagon.position
        if unit.machine and not parking.rides(unit) then wagons[#wagons + 1] = unit end
    end
    if total == 0 then return end
    for _, unit in ipairs(wagons) do
        surface.set_pollution(unit.at, surface.get_pollution(unit.at) + total / #wagons)
    end
end

-- Before the machines go back to their wagons
function parking.leave(record)
    parking.update(record)
    record.slot = nil
    for _, unit in ipairs(record.units) do
        unit.at, unit.exact = nil, nil
        overlay.hide(unit)
    end
end

return parking
