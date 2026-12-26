-- The roboport wagon: the door of the tower is open while robots are out, the cradles show the robots that are left inside,
-- and the antennas turn while there is power.
local parts = require("scripts.effects.parts")
local logistics = require("scripts.logistics")
local rules = require("scripts.roboport")
local roboport = {PULSE_TICKS = 4, move = parts.follow}

parts.use_ramps("roboport-wagon", require("__mobile-factory-trains-graphics__.graphics.entity.roboport-wagon.ramp"))
local points = require("__mobile-factory-trains-graphics__.graphics.entity.roboport-wagon.points")
local ENDS = {0, 0.5}
local LAST_DOOR = 7          -- pictures of the door go from 0, closed, to this one
local ANTENNA_SPEED = 0.2    -- pictures per tick, 32 for one turn
local COUNT_PULSES = 4       -- pulses between two counts of the robots

local function show(unit)
    local fx, shown = unit.fx, {}
    if fx.door_at < LAST_DOOR then shown[1] = fx.door else fx.door.visible = false end
    for i = 1, 2 do
        shown[#shown + 1] = fx.antennas[i]
        if fx.nests[i] > 0 then shown[#shown + 1] = fx.robots[i] else fx.robots[i].visible = false end
    end
    parts.set(unit, shown)
end

function roboport.update(unit)
    local fx, wagon = unit.fx, unit.wagon
    if fx.door then return end
    local function at_end(animation, i, distance)
        return parts.draw(wagon, animation, {orientation = ENDS[i], oriented_offset = {0, (i == 1 and -1 or 1) * distance / 64}})
    end
    fx.door, fx.door_at = parts.draw(wagon, "roboport-wagon-door"), 0
    fx.robots, fx.antennas, fx.nests, fx.pulses = {}, {}, {0, 0}, 0
    for i = 1, 2 do
        fx.robots[i] = at_end("roboport-wagon-robots", i, points.robots.distance)
        fx.antennas[i] = at_end("roboport-wagon-antenna", i, points.antenna.distance)
    end
    show(unit)
end

function roboport.pulse(unit)
    local fx = unit.fx
    if fx.pulses % COUNT_PULSES == 0 then
        local network = rules.network(unit.wagon)
        local building = network and #network.construction_robots or 0
        local inside, delivering = logistics.count(unit)
        fx.out = building + delivering > 0
        if network then inside = inside + network.all_construction_robots + network.all_logistic_robots - building end
        -- One end after the other
        local first, second = inside >= 3 and 2 or math.min(inside, 1), inside >= 4 and 2 or inside >= 2 and 1 or 0
        if first ~= fx.nests[1] or second ~= fx.nests[2] then
            fx.nests = {first, second}
            for i, count in ipairs(fx.nests) do
                if count > 0 then fx.robots[i].animation_offset = count - 1 end
            end
            show(unit)
        end
        local speed = unit.machine.energy > 0 and not unit.frozen and ANTENNA_SPEED or 0
        if speed ~= fx.speed then
            fx.speed = speed
            for _, antenna in ipairs(fx.antennas) do antenna.animation_speed = speed end
        end
    end
    fx.pulses = fx.pulses + 1

    local at = math.max(0, math.min(LAST_DOOR, fx.door_at + (fx.out and 1 or -1)))
    if at ~= fx.door_at then
        local switched = (at == LAST_DOOR) ~= (fx.door_at == LAST_DOOR)
        fx.door_at = at
        if at < LAST_DOOR then fx.door.animation_offset = at end
        if switched then show(unit) end
    end
    parts.follow(unit)
end

function roboport.moving(unit) return unit.fx.antennas end

return roboport
