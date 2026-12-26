-- One power line and one circuit network through the whole train: from pole to pole, and from each pole to what is in its wagon.
-- Machines take power from the supply area of the poles.
local wires = {}

local COPPER = defines.wire_connector_id.pole_copper
local CIRCUIT = {defines.wire_connector_id.circuit_red, defines.wire_connector_id.circuit_green}
local BY_SCRIPT = defines.wire_origin.script

local function connect(a, b, id)
    local from, to = a.get_wire_connector(id, true), b.get_wire_connector(id, true)
    if from and to then from.connect_to(to, false, BY_SCRIPT) end
end

local function connect_circuit(a, b)
    for _, id in pairs(CIRCUIT) do connect(a, b, id) end
end

-- Connects the machine and the combinator of a wagon to its pole
function wires.connect_unit(unit)
    connect_circuit(unit.pole, unit.combinator)
    if unit.machine then connect_circuit(unit.pole, unit.machine) end
end

-- Wires that a player connected, in a version in which that was possible
local function drop_foreign(entity)
    for _, connector in pairs(entity.get_wire_connectors(false)) do connector.disconnect_all() end
end

-- units = those of one train, from one end to the other
function wires.connect_train(units)
    for _, unit in ipairs(units) do
        for _, connector in pairs(unit.pole.get_wire_connectors(false)) do
            connector.disconnect_all(BY_SCRIPT)
        end
        drop_foreign(unit.pole)
        if unit.machine then drop_foreign(unit.machine) end
    end
    for i, unit in ipairs(units) do
        wires.connect_unit(unit)
        if i > 1 then
            connect(units[i - 1].pole, unit.pole, COPPER)
            connect_circuit(units[i - 1].pole, unit.pole)
        end
    end
end

return wires
