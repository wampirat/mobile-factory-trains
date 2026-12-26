-- The accumulator wagon: lamps that show how full it is, a glow that pulses while it charges, and lightning while it gives power.
local parts = require("scripts.effects.parts")
local accumulator = {PULSE_TICKS = 3, move = parts.follow}

parts.use_ramps("accumulator-wagon", require("__mobile-factory-trains-graphics__.graphics.entity.accumulator-wagon.ramp"))

local LAMPS = 10
local ARC_SPEED = 0.35     -- pictures per tick
local HOLD = 10            -- pulses that a state lasts at least, so that it does not flicker
local LEAST = 1e3          -- joules per pulse
local COLOR = {0.35, 0.85, 1}
local GAUGE_COLOR = {0.55, 0.55, 0.55} -- the lamps at full light outshine the wagon

function accumulator.update(unit)
    local fx, wagon = unit.fx, unit.wagon
    if fx.glow then return end
    fx.glow = parts.draw(wagon, "accumulator-wagon-glow", {visible = false})
    fx.gauge = parts.draw(wagon, "accumulator-wagon-gauge", {visible = false, tint = GAUGE_COLOR})
    fx.arcs = {parts.draw(wagon, "accumulator-wagon-arcs", {visible = false, animation_speed = ARC_SPEED})}
    for i, orientation in ipairs({0, 0.5}) do
        fx.arcs[i + 1] = parts.draw(wagon, "accumulator-wagon-end-arcs", {
            visible = false, animation_speed = ARC_SPEED, animation_offset = i * 3, -- not all three alike
            orientation = orientation, oriented_offset = {0, i == 1 and -2 or 2}
        })
    end
    fx.light = parts.attach_upright(wagon, rendering.draw_light{
        sprite = "utility/light_medium", color = COLOR, intensity = 0.4, scale = 1.2, target = wagon, surface = wagon.surface, visible = false
    })
    fx.state, fx.lamps, fx.held, fx.energy, fx.clock = 0, 0, 0, unit.machine.energy, 0
    parts.set(unit, {})
end

-- state: 1 charges, -1 gives power, 0 neither
local function show(unit)
    local fx, shown = unit.fx, {}
    for _, part in ipairs({{fx.glow, fx.state ~= 0}, {fx.gauge, fx.lamps > 0}, {fx.arcs[1], fx.state < 0}, {fx.arcs[2], fx.state < 0}, {fx.arcs[3], fx.state < 0}}) do
        if part[2] then shown[#shown + 1] = part[1] else part[1].visible = false end
    end
    fx.light.visible = fx.state ~= 0
    parts.set(unit, shown)
end

function accumulator.pulse(unit)
    local fx, machine = unit.fx, unit.machine
    local energy = machine.energy
    local change = energy - fx.energy
    fx.energy = energy
    local state = change > LEAST and 1 or change < -LEAST and -1 or 0
    if state == fx.state then fx.held = HOLD else fx.held = fx.held - 1 end
    local switched = state ~= fx.state and (fx.held <= 0 or fx.state == 0)
    if switched then fx.state, fx.held, fx.clock = state, HOLD, 0 end

    -- The last lamp goes out only when it is empty
    local lamps = unit.frozen and 0 or math.min(LAMPS, math.ceil(energy / machine.electric_buffer_size * LAMPS - 0.001))
    if lamps ~= fx.lamps then
        switched = switched or (lamps > 0) ~= (fx.lamps > 0)
        fx.lamps = lamps
        if lamps > 0 then fx.gauge.animation_offset = lamps - 1 end
    end
    if switched then show(unit) end

    if fx.state ~= 0 then
        fx.clock = fx.clock + 1
        local bright = fx.state > 0 and 0.6 - 0.4 * math.cos(fx.clock * 0.16) or 0.45
        fx.glow.color = {bright, bright, bright}
        fx.light.intensity = 0.5 * bright
    end
    parts.follow(unit)
end

return accumulator
