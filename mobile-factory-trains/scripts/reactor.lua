-- Rules of the reactor wagon: its temperature, the nuclear explosion and the bonus for neighbours.
local hidden = require("scripts.hidden")

local reactor = {}

-- Degrees, like the reactor of the game. It gets hot enough to explode only after about a minute at more than 80% of its power
reactor.COLD, reactor.WORKING, reactor.EXPLOSIVE, reactor.HOTTEST = 15, 500, 900, 1000
reactor.MAX_NEIGHBOURS = 2
local INERTIA = 0.0035 -- how much of the difference goes away per call, every 6 ticks: about half in 20 seconds

-- load = 0 when nobody uses the power, 1 at full power
function reactor.heat(unit, load)
    local target = load > 0 and reactor.WORKING + (reactor.HOTTEST - reactor.WORKING) * load or reactor.COLD
    local temperature = unit.temperature or reactor.COLD
    unit.temperature = temperature + (target - temperature) * INERTIA
    return unit.temperature
end

-- Destroyed when it is too hot it explodes like an atomic bomb. Otherwise it just breaks
function reactor.on_died(unit)
    if (unit.temperature or reactor.COLD) <= reactor.EXPLOSIVE then return end
    local wagon = unit.wagon
    unit.temperature = nil
    wagon.surface.create_entity{name = "atomic-rocket", position = wagon.position, target = wagon.position, speed = 1, force = "neutral"}
end

-- Every reactor wagon coupled directly to this one adds its full power once more, from the same fuel.
-- The power of a generator is fixed in its prototype, so there is one for each number of neighbours
function reactor.set_neighbours(unit, count)
    local name = unit.name .. "-slave" .. (count > 0 and "-" .. count or "")
    if unit.machine.name ~= name then hidden.replace_machine(unit, name).destroy() end
end

return reactor
