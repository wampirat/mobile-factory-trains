-- Whether anybody reads the signals of a train. Without a reader nobody writes them, which saves time in every round of work.
-- Only the machines of the train itself can read them, because nobody can connect a wire to a train, and a radar passes them on.
-- Signals that are sent for nothing only cost time, so whatever is unknown here counts as a reader.
local readers = {}

local CHANNELS = defines.control_behavior.radar.mode.universe

-- Settings with which a machine does what the signals say, by its type. {} = it can only send signals
local SETTINGS = {
    ["accumulator"] = {},
    ["agricultural-tower"] = {"circuit_enable_disable", "enable_harvesting_condition", "enable_planting_condition"},
    ["assembling-machine"] = {"circuit_enable_disable", "circuit_set_recipe"},
    ["container"] = {},
    ["electric-turret"] = {"circuit_enable_disable", "set_priority_list", "set_ignore_unlisted_targets"},
    ["furnace"] = {"circuit_enable_disable"},
    ["lab"] = {"set_research"},
    ["mining-drill"] = {"circuit_enable_disable"}
}

local function reads(machine)
    local behavior = machine.get_control_behavior()
    if not behavior then return false end
    -- A radar with a channel, or one that is linked to all others, passes the signals on
    if machine.type == "radar" then return behavior.mode ~= CHANNELS or behavior.universe_channel ~= nil end
    local settings = SETTINGS[machine.type]
    if not settings then return true end
    for _, setting in ipairs(settings) do
        if behavior[setting] then return true end
    end
    return false
end

-- units = those of one train. In the window of a machine the player sees the signals, too
function readers.any(units)
    for _, unit in ipairs(units) do
        if unit.watched or unit.machine and reads(unit.machine) then return true end
    end
    return false
end

return readers
