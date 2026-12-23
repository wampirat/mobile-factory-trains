-- Turbine fans, glowing windows, light and steam of the reactor wagon. All of it only while somebody uses the power.
local parts = require("scripts.effects.parts")
local reactor = {PULSE_TICKS = 6, move = parts.follow}

local points = require("__mobile-factory-trains-graphics__.graphics.entity.reactor-wagon.points")
local FAN_SPEED = 1.5         -- frames per tick at full speed: 8 frames are one blade of 12
local SPIN_UP, SPIN_DOWN = 0.1, 0.04 -- change of the speed per pulse, 1 = full speed
local LIGHT = {0.25, 1, 0.2}

function reactor.update(unit)
    local fx, wagon = unit.fx, unit.wagon
    if fx.fans then return end
    fx.fans = {}
    -- The sheet shows the fan at the front end, the other one is the same half a turn on
    for i, orientation in ipairs({0, 0.5}) do
        fx.fans[i] = parts.draw(wagon, "reactor-wagon-fan", {
            orientation = orientation, oriented_offset = {0, (orientation == 0 and -1 or 1) * points.fan.distance / 64}
        })
    end
    fx.glow = parts.draw(wagon, "reactor-wagon-glow", {visible = false})
    fx.light = rendering.draw_light{sprite = "utility/light_medium", color = LIGHT, intensity = 0, scale = 1.2, target = wagon, surface = wagon.surface, visible = false}
    fx.power = 0
    parts.set(unit, fx.fans)
end

local function set_power(unit, power)
    local fx = unit.fx
    local lit = power > 0
    if lit ~= (fx.power > 0) then
        fx.light.visible = lit
        if not lit then fx.glow.visible = false end
        parts.set(unit, {fx.fans[1], fx.fans[2], lit and fx.glow or nil})
    end
    fx.power = power
    for _, fan in pairs(fx.fans) do fan.animation_speed = FAN_SPEED * power end
    fx.glow.color = {power, power, power}
    fx.light.intensity = 0.5 * power
end

function reactor.pulse(unit)
    local fx, machine = unit.fx, unit.machine
    -- As in the power plant wagon: the fuel burns only under load, while the status is "working" also without it
    local fuel = machine.burner.remaining_burning_fuel
    local running = machine.status == defines.entity_status.working and fx.fuel ~= nil and fuel ~= fx.fuel
    fx.fuel = fuel
    local power = running and math.min(1, fx.power + SPIN_UP) or math.max(0, fx.power - SPIN_DOWN)
    if power ~= fx.power then set_power(unit, power) end
    parts.follow(unit)
    fx.puff = ((fx.puff or 0) + 1) % 4
    if running and power == 1 and fx.puff == 0 and fx.level >= 0 then parts.puff(unit, "reactor-wagon-steam", points.fan) end
end

return reactor
