-- Machinery and robot arms of the three assembler wagons. They move as fast as the machine works, also with modules.
local parts = require("scripts.effects.parts")
local assembler = {move = parts.follow}

local ARM = require("__mobile-factory-trains-graphics__.graphics.entity.assembler-wagon.points").arm
local SPEED, MAX_SPEED = 0.3, 1 -- frames per tick at a crafting speed of 1. 16 frames are one plate moved by the arm
local WITHOUT_ARMS = {["assembler-wagon-1"] = true}

local function create(unit)
    local objects = {parts.draw(unit.wagon, "assembler-wagon-works")}
    if not WITHOUT_ARMS[unit.name] then
        -- The sheet shows the arm at the front end, the other one is the same half a turn on
        for _, side in ipairs({-1, 1}) do
            objects[#objects + 1] = parts.draw(unit.wagon, "assembler-wagon-arm", {
                orientation = side == -1 and 0 or 0.5, oriented_offset = {0, side * ARM.distance / 64}
            })
        end
    end
    parts.set(unit, objects)
end

function assembler.update(unit)
    local fx, machine = unit.fx, unit.machine
    if not fx.parts then create(unit) end
    local speed = parts.is_running(machine) and math.min(MAX_SPEED, SPEED * machine.crafting_speed) or 0
    if speed == fx.speed then return end
    fx.speed = speed
    for _, object in pairs(fx.parts) do object.animation_speed = speed end
end

return assembler
