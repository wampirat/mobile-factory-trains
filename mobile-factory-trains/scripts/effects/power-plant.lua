-- Flywheels, sparks and smoke of the power plant wagon.
local parts = require("scripts.effects.parts")
local power_plant = {PULSE_TICKS = 6, move = parts.follow}

-- Animation frames per tick. The spokes repeat every 8 frames = 60 degrees, so 0.5 is one turn in 1.6 seconds
local WHEEL_SPEED, SPARK_SPEED = 0.5, 0.4
local CHIMNEY = require("__mobile-factory-trains-graphics__.graphics.entity.power-plant-wagon.points").chimney
parts.use_ramps("power-plant-wagon", require("__mobile-factory-trains-graphics__.graphics.entity.power-plant-wagon.ramp"))

function power_plant.update(unit)
    local fx = unit.fx
    if fx.wheels then return end
    fx.wheels = parts.draw(unit.wagon, "power-plant-wagon-motion")
    fx.sparks = parts.draw(unit.wagon, "power-plant-wagon-sparks", {animation_speed = SPARK_SPEED, animation_offset = unit.id * 7 % 40, visible = false})
    fx.running = false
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
        fx.sparks.visible = running
        parts.set(unit, running and {fx.wheels, fx.sparks} or {fx.wheels})
    end
    parts.follow(unit)
    if running then parts.puff(unit, "power-plant-wagon-smoke", CHIMNEY) end
end

function power_plant.moving(unit) return {unit.fx.wheels} end

return power_plant
