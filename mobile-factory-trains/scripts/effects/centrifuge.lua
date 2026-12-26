-- The centrifuge wagon: its drums turn, glow green, and the arms pump the cores up and down while it works
local parts = require("scripts.effects.parts")
local centrifuge = {PULSE_TICKS = 5, move = parts.follow}

parts.use_ramps("centrifuge-wagon", require("__mobile-factory-trains-graphics__.graphics.entity.centrifuge-wagon.ramp"))
local points = require("__mobile-factory-trains-graphics__.graphics.entity.centrifuge-wagon.points")
local DRUM_SPEED = 0.9                -- pictures per tick at full speed: 8 are one hole of 12
local SPIN_UP, SPIN_DOWN = 0.08, 0.03 -- change of the speed per pulse, 1 = full speed
local LIFT = {0, 1, 2, 3, 4, 3, 2, 1} -- pictures of the core, from its lowest place up and down again
local GLOW = 0.75                     -- strength of the green light
local LIGHT = {0.25, 1, 0.2}

function centrifuge.update(unit)
    local fx, wagon = unit.fx, unit.wagon
    if fx.drums then return end
    fx.drums, fx.glows, fx.cores = {}, {}, {}
    for i, place in ipairs({{"", 0, 0}, {"end-", 0, -1}, {"end-", 0.5, 1}}) do
        local function draw(name, visible)
            return parts.draw(wagon, "centrifuge-wagon-" .. place[1] .. name, {
                orientation = place[2], oriented_offset = {0, place[3] * points.ends.distance / 64}, visible = visible
            })
        end
        fx.drums[i], fx.glows[i], fx.cores[i] = draw("drum"), draw("glow", false), draw("core") -- drawn in this order
    end
    fx.light = parts.attach_upright(wagon, rendering.draw_light{sprite = "utility/light_medium", color = LIGHT, intensity = 0, scale = 1.2, target = wagon, surface = wagon.surface, visible = false})
    fx.power, fx.step = 0, 0
    parts.set(unit, {fx.drums[1], fx.drums[2], fx.drums[3], fx.cores[1], fx.cores[2], fx.cores[3]})
end

local function set_power(unit, power)
    local fx = unit.fx
    local switched = (power > 0) ~= (fx.power > 0)
    fx.power = power
    for i = 1, 3 do
        fx.drums[i].animation_speed, fx.glows[i].animation_speed = DRUM_SPEED * power, DRUM_SPEED * power
        fx.glows[i].animation_frame = fx.drums[i].animation_frame
        fx.glows[i].color = {GLOW * power, GLOW * power, GLOW * power}
    end
    fx.light.intensity = 0.45 * power
    if switched then
        fx.light.visible = power > 0
        local shown = {}
        for i = 1, 3 do
            shown[#shown + 1], shown[#shown + 2] = fx.drums[i], fx.cores[i]
            if power > 0 then shown[#shown + 1] = fx.glows[i] else fx.glows[i].visible = false end
        end
        parts.set(unit, shown)
    end
end

function centrifuge.pulse(unit)
    local fx = unit.fx
    if not fx.drums then return end
    local running = parts.is_running(unit.machine)
    local power = running and math.min(1, fx.power + SPIN_UP) or math.max(0, fx.power - SPIN_DOWN)
    if power ~= fx.power then set_power(unit, power) end
    -- One core after the other. They stop only at the lowest place
    if running or fx.step % #LIFT ~= 0 then
        fx.step = fx.step + 1
        if fx.step == 3 * #LIFT then fx.step = 0 end
        fx.cores[1].animation_offset = LIFT[fx.step % #LIFT + 1]
        for i = 2, 3 do fx.cores[i].animation_offset = LIFT[(running and fx.step + (i == 2 and 3 or 6) or fx.step) % #LIFT + 1] end
    end
    parts.follow(unit)
end

function centrifuge.moving(unit) return unit.fx.drums end

return centrifuge
