-- Flywheels, sparks and smoke of the power plant wagon.
local parts = require("scripts.effects.parts")
local power_plant = {PULSE_TICKS = 6, move = parts.follow}

-- Animation frames per tick. The spokes repeat every 8 frames = 60 degrees, so 0.5 is one turn in 1.6 seconds
local WHEEL_SPEED, SPARK_SPEED = 0.5, 0.4
local CHIMNEY = require("__mobile-factory-trains-graphics__.graphics.entity.power-plant-wagon.points").chimney

function power_plant.update(unit)
    local fx = unit.fx
    if fx.wheels then return end
    fx.wheels = parts.draw(unit.wagon, "power-plant-wagon-motion")
    -- The sparks are not one of the parts, because they show only under load
    fx.sparks = parts.draw(unit.wagon, "power-plant-wagon-sparks", {animation_speed = SPARK_SPEED, animation_offset = unit.id * 7 % 40, visible = false})
    fx.running, fx.sparks_elevated = false, false
    parts.set(unit, {fx.wheels})
end

function power_plant.pulse(unit)
    local fx, machine = unit.fx, unit.machine
    -- The status is "working" also when nobody uses the power, so look at the fuel: it burns only under load
    local fuel = machine.burner.remaining_burning_fuel
    local running = machine.status == defines.entity_status.working and fx.fuel ~= nil and fuel ~= fx.fuel
    fx.fuel = fuel
    if running ~= fx.running then
        fx.running = running
        fx.wheels.animation_speed = running and WHEEL_SPEED or 0
    end
    parts.follow(unit)
    local elevated = fx.level > 0 or fx.near
    if elevated ~= fx.sparks_elevated then
        fx.sparks_elevated = elevated
        parts.set_elevated(fx.sparks, elevated)
    end
    local visible = running and fx.level >= 0
    fx.sparks.visible = visible
    if visible then parts.puff(unit, "power-plant-wagon-smoke", CHIMNEY) end
end

return power_plant
