-- The nodding pumpjacks of the pumpjack wagon. Two drawn animations per wagon, touched only when the pump starts or stops
-- or the wagon goes up or down a ramp. One sheet serves both: the rear pumpjack is the front one turned around.
-- Call update(pair) when the wagon is built and every few ticks. pair = {master = wagon, slave = hidden pumpjack}
local ramp = require("ramp")
local pumpjack = {}

local FRAMES = require("__mobile-factory-trains-graphics__.graphics.entity.pumpjack-wagon.sprite").motion.frame_count
local REACH = require("__mobile-factory-trains-graphics__.graphics.entity.pumpjack-wagon.points").jack.distance / 64
local SPEED = FRAMES / 60 -- one stroke per second

local function draw(master, orientation, offset)
    return rendering.draw_animation{
        animation = "pumpjack-wagon-motion", animation_speed = 0, render_layer = "higher-object-under",
        target = master, surface = master.surface,
        orientation = orientation, orientation_target = master, use_target_orientation = true, oriented_offset = offset
    }
end

function pumpjack.update(pair)
    local master, slave = pair.master, pair.slave
    if not (master and master.valid and slave and slave.valid) then return end

    local jacks = pair.jacks
    if not (jacks and jacks[1].valid and jacks[2].valid) then
        if jacks then for _, jack in pairs(jacks) do if jack.valid then jack.destroy() end end end
        jacks = {draw(master, 0, {0, -REACH}), draw(master, 0.5, {0, REACH})}
        pair.jacks, pair.pumping = jacks, false
        ramp.set_parts(pair, jacks)
        pair.frame = master.unit_number * 5 % FRAMES -- so that the wagons of a train do not nod in step
        for _, jack in pairs(jacks) do jack.animation_offset = pair.frame end
    end

    local pumping = slave.status == defines.entity_status.working
    if pumping ~= pair.pumping then
        pair.pumping = pumping
        -- The game counts frames from tick 0, so without this the beam would jump when the speed changes
        local passed = SPEED * game.tick
        pair.frame = (pair.frame + (pumping and -passed or passed)) % FRAMES
        for _, jack in pairs(jacks) do
            jack.animation_speed = pumping and SPEED or 0
            jack.animation_offset = pair.frame
        end
    end
    ramp.follow(pair)
end

return pumpjack
