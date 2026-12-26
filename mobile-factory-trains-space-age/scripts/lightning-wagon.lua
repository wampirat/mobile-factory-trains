-- What the script of the main mod does with this wagon, see its scripts/wagon-types.lua. shared = modules of the main mod.
local effect = require("__mobile-factory-trains-space-age__.scripts.effect")

local ARCS = 24 -- pulses that the lightning on it lasts after a strike

-- Its windows show how full it is, and lightning plays around it for a while after a strike
local function bright(unit)
    if unit.frozen then return 0 end
    local machine = unit.machine
    local size = machine.electric_buffer_size
    return size and size > 0 and math.min(1, 0.15 + machine.energy / size) or 0.15
end

local function pulse(unit)
    local fx, energy = unit.fx, unit.machine.energy
    if fx.energy and energy > fx.energy then fx.struck = ARCS end
    fx.energy = energy
    local arcs = (fx.struck or 0) > 0
    if arcs then fx.struck = fx.struck - 1 end
    for _, part in ipairs(fx.lights) do
        if part.number == 3 then
            local strength = arcs and 1 or 0
            part.object.color = {strength, strength, strength}
        end
    end
end

local EFFECT = {draw = {{"glow"}, {"end-glow"}, {"arcs", speed = 0.3}}, bright = bright, pulse = pulse, running = function() return false end}

return function(shared)
    return {by_tiles = 4, effect = effect.new(shared, "lightning-wagon", EFFECT)}
end
