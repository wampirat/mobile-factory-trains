-- Beacon wagons. The effect of a beacon has a square area, but the wagon should affect its whole train and nothing beside the track.
-- So every machine that beacons can affect has a small hidden beacon of its own for each beacon wagon, a relay, with copies of its modules:
-- unit.relays[i] belongs to record.beacons[i]. The game counts them like beacons in range, so more beacon wagons add less and less.
local hidden = require("scripts.hidden")
local parts = require("scripts.effects.parts")

local beacon = {}

-- Beside the middle of the machine, because there a drill would drop its ore into the relay and stop
local ASIDE = 0.8

local function modules_of(unit) return unit.machine.get_inventory(defines.inventory.beacon_modules) end

local function is_receiver(machine)
    local receiver = machine and machine.prototype.effect_receiver
    return receiver and receiver.uses_beacon_effects
end

-- Gives the modules to all relays of a beacon wagon if they, or its power, have changed
local function send(record, i, forced)
    local unit = record.beacons[i]
    local modules, on = modules_of(unit), parts.is_running(unit.machine)
    local state = {on and "on" or "off"}
    for slot = 1, #modules do
        local stack = modules[slot]
        state[slot + 1] = stack.valid_for_read and stack.name .. "/" .. stack.quality.name or ""
    end
    state = table.concat(state, " ")
    if state == unit.sent and not forced then return end
    unit.sent = state
    for _, receiver in ipairs(record.units) do
        local relay = receiver.relays and receiver.relays[i]
        if relay then
            local copies = relay.get_inventory(defines.inventory.beacon_modules)
            for slot = 1, #modules do copies[slot].set_stack(modules[slot]) end
            relay.disabled_by_script = not on
        end
    end
end

-- Keeps the relays of a machine with it
function beacon.move(unit)
    if not unit.relays then return end
    local position = unit.machine.position
    for _, relay in pairs(unit.relays) do relay.teleport({position.x + ASIDE, position.y + ASIDE}) end
end

-- For a new train
function beacon.connect(record)
    for _, unit in ipairs(record.units) do
        local relays = unit.relays or {}
        local count = is_receiver(unit.machine) and #record.beacons or 0
        for i = #relays, count + 1, -1 do table.remove(relays).destroy() end
        for i = 1, count do
            -- A better beacon has a stronger effect
            local quality = record.beacons[i].wagon.quality
            if relays[i] and relays[i].quality ~= quality then relays[i].destroy() relays[i] = nil end
            relays[i] = relays[i] or hidden.create("beacon-wagon-relay", unit.wagon, nil, quality)
        end
        unit.relays = count > 0 and relays or nil
        beacon.move(unit)
    end
    for i in ipairs(record.beacons) do send(record, i, true) end
end

function beacon.update(record)
    for i in ipairs(record.beacons) do send(record, i) end
end

return beacon
