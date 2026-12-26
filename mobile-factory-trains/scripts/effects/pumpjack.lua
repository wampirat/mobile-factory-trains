-- The nodding pumpjacks of the pumpjack wagon: two animations, touched only when the pump starts or stops
-- or the wagon goes up or down a ramp. One sheet serves both: the rear pumpjack is the front one turned around.
local parts = require("scripts.effects.parts")
local pumpjack = {move = parts.follow}

local FRAMES = require("__mobile-factory-trains-graphics__.graphics.entity.pumpjack-wagon.sprite").motion.frame_count
local REACH = require("__mobile-factory-trains-graphics__.graphics.entity.pumpjack-wagon.points").jack.distance / 64
local SPEED = FRAMES / 60 -- one stroke per second

local function create(unit)
    local fx = unit.fx
    fx.pumping = false
    fx.frame = unit.id * 5 % FRAMES -- so that the wagons of a train do not nod in step
    fx.jacks = {
        parts.draw(unit.wagon, "pumpjack-wagon-motion", {orientation = 0, oriented_offset = {0, -REACH}, animation_offset = fx.frame}),
        parts.draw(unit.wagon, "pumpjack-wagon-motion", {orientation = 0.5, oriented_offset = {0, REACH}, animation_offset = fx.frame})
    }
    parts.set(unit, fx.jacks)
end

function pumpjack.update(unit)
    local fx = unit.fx
    if not fx.jacks then create(unit) end

    local pumping = unit.machine.status == defines.entity_status.working
    if pumping ~= fx.pumping then
        fx.pumping = pumping
        -- The game counts frames from tick 0, so without this the beam would jump when the speed changes
        local passed = SPEED * game.tick
        fx.frame = (fx.frame + (pumping and -passed or passed)) % FRAMES
        for _, jack in pairs(fx.jacks) do
            jack.animation_speed = pumping and SPEED or 0
            jack.animation_offset = fx.frame
        end
    end
    parts.follow(unit)
end

function pumpjack.moving(unit)
    unit.fx.frame = 0
    return unit.fx.jacks
end

return pumpjack
