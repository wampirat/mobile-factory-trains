-- The beacon wagon: its modules in the sockets on the roof, in their colours, and pulses of light from them through the wires and up the mast
local parts = require("scripts.effects.parts")
local beacon = {move = parts.follow}

parts.use_ramps("beacon-wagon", require("__mobile-factory-trains-graphics__.graphics.entity.beacon-wagon.ramp"))
local points = require("__mobile-factory-trains-graphics__.graphics.entity.beacon-wagon.points")
local PULSE_SPEED = 0.25 -- pictures per tick, 8 for one pulse to the next
local LAMPS = 3
local WHITE = {1, 1, 1}

-- Colours that the module gives to beacons: of the module itself and of its lamps
local function tints(name)
    local tint = prototypes.item[name].beacon_tint or {}
    return tint[1] or tint.primary or WHITE, tint[2] or tint.secondary or WHITE
end

local function draw(unit)
    local fx, wagon = unit.fx, unit.wagon
    fx.ends = {}
    for i, side in ipairs({-1, 1}) do
        local function at(name, distance)
            return parts.draw(wagon, "beacon-wagon-" .. name, {
                orientation = side < 0 and 0 or 0.5, oriented_offset = {0, side * distance / 64}, visible = false
            })
        end
        fx.ends[i] = {
            wires = at("wires", points.wires.distance), module = at("module", points.module.distance),
            stripe = at("stripe", points.module.distance), lamps = at("lamps", points.module.distance)
        }
        fx.ends[i].wires.animation_speed = PULSE_SPEED
    end
    fx.mast = parts.draw(wagon, "beacon-wagon-mast", {visible = false, animation_speed = PULSE_SPEED})
end

function beacon.update(unit)
    local fx = unit.fx
    if not fx.ends then draw(unit) end
    local modules, on = unit.machine.get_inventory(defines.inventory.beacon_modules), parts.is_running(unit.machine)
    local names = {}
    for i = 1, 2 do names[i] = modules[i] and modules[i].valid_for_read and modules[i].name or "" end
    local state = names[1] .. "/" .. names[2] .. (on and "+" or "-")
    if state == fx.state then return end
    fx.state = state

    local shown, colours = {}, {}
    for i, name in ipairs(names) do
        local set = fx.ends[i]
        local lit = on and name ~= ""
        for key, object in pairs(set) do
            object.visible = false
            if name ~= "" and (lit or key == "module" or key == "stripe") then shown[#shown + 1] = object end
        end
        if name ~= "" then
            local primary, secondary = tints(name)
            set.stripe.color, set.lamps.color, set.wires.color = primary, secondary, secondary
            set.lamps.animation_offset = math.min(LAMPS, math.max(1, prototypes.item[name].tier)) - 1
            if lit then colours[#colours + 1] = secondary end
        end
    end
    fx.mast.visible = false
    if #colours > 0 then
        local a, b = colours[1], colours[#colours]
        local mixed = {}
        for i, key in ipairs({"r", "g", "b"}) do mixed[i] = ((a[key] or a[i]) + (b[key] or b[i])) / 2 end
        fx.mast.color = mixed
        shown[#shown + 1] = fx.mast
    end
    parts.set(unit, shown)
end

return beacon
