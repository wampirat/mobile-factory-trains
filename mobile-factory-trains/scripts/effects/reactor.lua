-- Turbine fans, glowing windows, light and steam of the reactor wagon, only while somebody uses the power,
-- and its temperature: heat pipes that glow, and the gauge on the control panel.
local parts = require("scripts.effects.parts")
local rules = require("scripts.reactor")
local reactor = {PULSE_TICKS = 6, move = parts.follow, always = true}

local points = require("__mobile-factory-trains-graphics__.graphics.entity.reactor-wagon.points")
parts.use_ramps("reactor-wagon", require("__mobile-factory-trains-graphics__.graphics.entity.reactor-wagon.ramp"))
local FAN_SPEED = 1.5         -- frames per tick at full speed: 8 frames are one blade of 12
local SPIN_UP, SPIN_DOWN = 0.1, 0.04 -- change of the speed per pulse, 1 = full speed
local LEVELS = 10             -- lamps of the gauge. 5 green, 3 yellow, and 2 red near the temperature at which it can explode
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
    fx.heat = parts.draw(wagon, "reactor-wagon-heat", {visible = false})
    fx.gauge = parts.draw(wagon, "reactor-wagon-gauge", {visible = false})
    fx.light = parts.attach_upright(wagon, rendering.draw_light{
        sprite = "utility/light_medium", color = LIGHT, intensity = 0, scale = 1.2, target = wagon, surface = wagon.surface, visible = false
    })
    fx.power, fx.lamps, fx.red = 0, 0, 0
    -- Joules of fuel that it burns per pulse at full power, whatever its bonus. More at a higher quality
    fx.full_burn = prototypes.entity["reactor-wagon-slave"].get_max_power_output(wagon.quality) * reactor.PULSE_TICKS
    parts.set(unit, fx.fans)
end

-- Gives the parts that are switched on to parts.lua, which shows them
local function show(unit)
    local fx, shown = unit.fx, {}
    for _, fan in ipairs(fx.fans) do shown[#shown + 1] = fan end
    for _, part in ipairs({{fx.glow, fx.power > 0}, {fx.heat, fx.red > 0}, {fx.gauge, fx.lamps > 0}}) do
        if part[2] then shown[#shown + 1] = part[1] else part[1].visible = false end
    end
    parts.set(unit, shown)
end

local function set_power(unit, power)
    local fx = unit.fx
    local switched = (power > 0) ~= (fx.power > 0)
    fx.power = power
    for _, fan in pairs(fx.fans) do fan.animation_speed = FAN_SPEED * power end
    fx.glow.color = {power, power, power}
    fx.light.intensity = 0.5 * power
    if switched then
        fx.light.visible = power > 0
        show(unit)
    end
end

-- The lamps, and the text in the window of the machine
local function set_temperature(unit, temperature, running)
    local fx, machine = unit.fx, unit.machine
    local lamps = math.min(LEVELS, math.floor((temperature - rules.COLD) / (rules.HOTTEST - rules.COLD) * LEVELS + 0.5))
    if lamps ~= fx.lamps then
        local switched = (lamps > 0) ~= (fx.lamps > 0)
        fx.lamps = lamps
        if lamps > 0 then fx.gauge.animation_frame = lamps - 1 end
        if switched then show(unit) end
    end
    -- The heat pipes begin to glow at 300 degrees, first red and then yellow
    local red = math.max(0, math.floor((temperature - 300) / (rules.HOTTEST - 300) * 50) / 50)
    if red ~= fx.red then
        local switched = (red > 0) ~= (fx.red > 0)
        fx.red = red
        fx.heat.color = {red, red ^ 1.5, red ^ 2}
        if switched then show(unit) end
    end
    if unit.frozen then
        fx.labelled = nil
        return
    end
    -- Only while it works, or it would hide why it does not, for example that it has no fuel
    local text = running and math.floor(temperature / 10) * 10 or false
    if text ~= fx.text or machine ~= fx.labelled then
        fx.text, fx.labelled = text, machine
        local diode = defines.entity_status_diode
        machine.custom_status = text and {
            diode = temperature > rules.EXPLOSIVE and diode.red or diode.green, label = {"mobile-factory-trains.temperature", text}
        } or nil
    end
end

function reactor.pulse(unit)
    local fx, machine = unit.fx, unit.machine
    -- As in the power plant wagon: the fuel burns only under load, while the status is "working" also without it
    local fuel = machine.burner.remaining_burning_fuel
    local running = machine.status == defines.entity_status.working and fx.fuel ~= nil and fuel ~= fx.fuel
    if not running then fx.load = 0
    elseif fuel < fx.fuel then fx.load = math.min(1, (fx.fuel - fuel) / fx.full_burn) end -- else a new fuel cell: the load is as before
    fx.fuel = fuel
    if unit.heating then running, fx.load = true, math.min(1, fx.load + unit.heating) end
    local temperature = rules.heat(unit, fx.load)
    if fx.unseen then return end
    local power = running and math.min(1, fx.power + SPIN_UP) or math.max(0, fx.power - SPIN_DOWN)
    if power ~= fx.power then set_power(unit, power) end
    set_temperature(unit, temperature, running)
    parts.follow(unit)
    fx.puff = ((fx.puff or 0) + 1) % 4
    if running and power == 1 and fx.puff == 0 then parts.puff(unit, "reactor-wagon-steam", points.fan) end
end

function reactor.moving(unit) return unit.fx.fans end

return reactor
