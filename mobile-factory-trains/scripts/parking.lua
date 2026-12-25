-- Where the hidden machines of a train stand during the ride while no player looks at it: far away on the same surface, where nothing
-- is around them. So they need not be moved with their wagons. Nobody gets there, and the game does not need chunks for it.
-- Each train has a place of its own, record.slot, so that its poles do not reach the machines of another one.
-- The pollution that the machines make there is brought to the wagons.
local beacon = require("scripts.beacon")
local tower = require("scripts.tower")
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
local LOOK = 1.5        -- tiles between two looks at the riders, at least, for trains that go along the border of a chunk

-- index = number of the wagon in its train
local function place_of(slot, index)
    local before = (index - 1) % IN_CHUNK
    return {
        x = EDGE + math.floor((index - 1) / IN_CHUNK) * CHUNK + (before % IN_LINE + 0.5) * SPACE,
        y = (slot - 1) * ROW + (math.floor(before / IN_LINE) + 0.5) * SPACE
    }
end

-- Whether a unit stays with its wagon: its machine works on what is around the train
function parking.rides(unit)
    local type = unit.machine and wagon_types[unit.name]
    return type and (type.turret or type.by_chunk or type.by_tiles) or false
end

-- Puts the machines and poles of a train on its place
function parking.enter(record)
    local used, slot = {}, 1
    for _, other in pairs(storage.trains) do
        if other.slot then used[other.slot] = true end
    end
    while used[slot] do slot = slot + 1 end
    record.slot, record.lag, record.reach = slot, 0, 0
    record.exact = {table.unpack(record.turrets)} -- until the first look for enemies
    for i, unit in ipairs(record.units) do
        unit.at, unit.seat = unit.wagon.position, i
        if not parking.rides(unit) then
            local place = place_of(slot, i)
            unit.pole.teleport(place)
            if unit.machine then
                unit.machine.teleport(place)
                unit.moved = true
                beacon.move(unit)
                if unit.crane then tower.follow(unit, true) end -- the crane belongs over its tower
            end
        end
    end
end

-- Turrets are parked too, and come back to their wagons before an enemy is in range. ticks = until the next look
function parking.watch(record, ticks)
    local train, exact, stays = record.train, {}, {}
    for _, unit in ipairs(record.exact) do stays[unit.id] = true end
    for _, unit in ipairs(record.turrets) do
        local wagon, machine = unit.wagon, unit.machine
        local distance = machine.prototype.attack_parameters.range * RANGE + READY + math.abs(train.speed) * ticks
        if wagon.surface.find_nearest_enemy{position = wagon.position, max_distance = distance, force = wagon.force} then
            exact[#exact + 1] = unit
            if not stays[unit.id] then record.travelled = math.huge end -- its pole comes along at once
        elseif stays[unit.id] then
            local place = place_of(record.slot, unit.seat)
            unit.pole.teleport(place)
            machine.teleport(place)
            unit.fx.last = nil -- too old when it comes back
        end
    end
    record.exact = exact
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
    for _, unit in ipairs(record.units) do unit.at = nil end
end

return parking
