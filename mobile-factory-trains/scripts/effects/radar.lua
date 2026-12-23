-- The dish of the radar wagon, which turns while its radar has power. It is drawn at the hidden radar,
-- so the radar stands where the wagon is drawn, also on elevated rails.
local parts = require("scripts.effects.parts")
local radar = {}

local SPEED = 0.64 -- frames per tick: 64 frames in 100 ticks, like the radar of the game

function radar.update(unit)
    local fx, machine = unit.fx, unit.machine
    if not fx.dish then
        machine.teleport(unit.wagon.draw_data.position)
        fx.dish = rendering.draw_animation{
            animation = "radar-wagon-dish", animation_speed = 0, render_layer = "higher-object-under", target = machine, surface = machine.surface
        }
        fx.turning = false
        parts.set(unit, {fx.dish})
    end
    local turning = parts.is_running(machine)
    if turning ~= fx.turning then
        -- Changing the speed keeps the current frame, so the dish stops and starts where it is
        fx.dish.animation_speed = turning and SPEED or 0
        fx.turning = turning
    end
    parts.follow(unit)
end

function radar.move(unit)
    unit.machine.teleport(unit.wagon.draw_data.position)
    parts.follow(unit)
end

return radar
