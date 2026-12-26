-- Machinery and robot arms of the three assembler wagons. They move as fast as the machine works, also with modules.
-- The third one also has pistons on its walls, and a control panel whose lamps show the progress of the product.
local parts = require("scripts.effects.parts")
local assembler = {PULSE_TICKS = 6, move = parts.follow}

local ARM = require("__mobile-factory-trains-graphics__.graphics.entity.assembler-wagon.points").arm
parts.use_ramps("assembler-wagon", require("__mobile-factory-trains-graphics__.graphics.entity.assembler-wagon.ramp"))
local SPEED, MAX_SPEED = 0.3, 1 -- frames per tick at a crafting speed of 1. 16 frames are one plate moved by the arm
local WITHOUT_ARMS = {["assembler-wagon-1"] = true}

local WITH_PISTONS = {["assembler-wagon"] = true}
local LEVELS = 10 -- lamps of the control panel

local function create(unit)
    local objects = {parts.draw(unit.wagon, "assembler-wagon-works")}
    -- These sheets show the front end, the other one is the same half a turn on
    local function add_ends(name)
        for _, side in ipairs({-1, 1}) do
            objects[#objects + 1] = parts.draw(unit.wagon, name, {
                orientation = side == -1 and 0 or 0.5, oriented_offset = {0, side * ARM.distance / 64}
            })
        end
    end
    if not WITHOUT_ARMS[unit.name] then add_ends("assembler-wagon-arm") end
    local fx = unit.fx
    if WITH_PISTONS[unit.name] then
        add_ends("assembler-wagon-pistons")
        fx.gauge, fx.lamps = parts.draw(unit.wagon, "assembler-wagon-gauge", {visible = false}), 0
    end
    fx.moving = objects
    parts.set(unit, objects)
end

function assembler.update(unit)
    local fx, machine = unit.fx, unit.machine
    if not fx.moving then create(unit) end
    local speed = parts.is_running(machine) and math.min(MAX_SPEED, SPEED * machine.crafting_speed) or 0
    if speed == fx.speed then return end
    fx.speed = speed
    for _, object in pairs(fx.moving) do object.animation_speed = speed end
end

-- The lamps of the control panel. Products that take less than a second light all of them
function assembler.pulse(unit)
    local fx, machine = unit.fx, unit.machine
    if not fx.gauge then return end
    local lamps, recipe = 0, machine.get_recipe()
    if recipe and not unit.frozen then
        local progress = machine.crafting_progress
        if fx.speed > 0 and recipe.energy < machine.crafting_speed then progress = 1 end
        lamps = math.floor(progress * LEVELS + 0.5)
    end
    if lamps == fx.lamps then return end
    local switched = (lamps > 0) ~= (fx.lamps > 0)
    fx.lamps = lamps
    if lamps > 0 then fx.gauge.animation_frame = lamps - 1 end
    if not switched then return end
    fx.gauge.visible = false
    local shown = {table.unpack(fx.moving)}
    if lamps > 0 then shown[#shown + 1] = fx.gauge end
    parts.set(unit, shown)
end

function assembler.moving(unit) return unit.fx.moving end

return assembler
