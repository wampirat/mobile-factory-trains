-- A unit is a wagon with its hidden entities:
--   id, name       unit number and prototype name of the wagon
--   wagon          the wagon
--   machine        the hidden machine. Cargo and fluid wagons of the game have none
--   pole           carries power and circuit signals from wagon to wagon
--   combinator     sends the contents of the wagon as signals
--   box            of a mining wagon on elevated rails, see drill.lua
--   relays         of a machine in a train with beacon wagons, see beacon.lua
--   temperature    of a reactor, see reactor.lua
--   fx             state of the effect module
-- Only trains with a wagon of this mod have units.
local hidden = require("scripts.hidden")
local logistics = require("scripts.logistics")
local reactor = require("scripts.reactor")
local roboport = require("scripts.roboport")
local wagon_types = require("scripts.wagon-types")

local units = {}

local PARTS = {"machine", "pole", "combinator", "box"}

-- The unit of a wagon, a new one if it has none. adopted = its unit from before an update, whose hidden entities it takes over
function units.get_or_create(wagon, adopted)
    local id = wagon.unit_number
    local unit = storage.units[id]
    if unit then return unit end

    adopted = adopted or {}
    local function part(key, name)
        local entity = adopted[key]
        return entity and entity.valid and entity or hidden.create(name, wagon)
    end
    unit = {id = id, name = wagon.name, wagon = wagon, fx = {}}
    unit.pole = part("pole", "train-power-pole-slave")
    unit.combinator = part("combinator", "train-combinator-slave")
    unit.combinator.operable = false
    if wagon_types[wagon.name] then
        unit.machine = part("machine", wagon.name .. "-slave")
        unit.machine.direction = hidden.direction_of(wagon)
        storage.owners[unit.machine.unit_number] = id
        if wagon_types[wagon.name].robots then roboport.equip(wagon) end
    end
    unit.box = adopted.box and adopted.box.valid and adopted.box or nil
    storage.units[id] = unit
    script.register_on_object_destroyed(wagon)
    return unit
end

function units.remove(id)
    local unit = storage.units[id]
    if not unit then return end
    logistics.close(unit, {})
    if unit.machine and unit.machine.valid then storage.owners[unit.machine.unit_number] = nil end
    for _, part in pairs(PARTS) do
        if unit[part] and unit[part].valid then unit[part].destroy() end
    end
    for _, relay in pairs(unit.relays or {}) do relay.destroy() end
    storage.units[id] = nil
end

-- Unit that a wagon or a hidden machine belongs to
function units.of(entity)
    local id = entity.unit_number
    return id and storage.units[storage.owners[id] or id]
end

local function each_stack(unit, action)
    for _, entity in pairs({unit.machine, unit.box}) do
        if entity.valid then
            for index = 1, entity.get_max_inventory_index() do
                local inventory = entity.get_inventory(index)
                if inventory and not inventory.is_empty() then
                    for i = 1, #inventory do
                        if inventory[i].valid_for_read then action(inventory[i]) end
                    end
                    inventory.clear()
                end
            end
        end
    end
end

-- Moves what is in the machine of a wagon to an inventory
function units.empty_into(wagon, target)
    local unit = storage.units[wagon.unit_number]
    if not unit then return end
    logistics.close(unit, {target})
    each_stack(unit, function(stack)
        local inserted = target.insert(stack)
        if inserted < stack.count then
            stack.count = stack.count - inserted
            wagon.surface.spill_item_stack{position = wagon.position, stack = stack}
        end
    end)
end

-- Drops what is in the machine, and with own_cargo also what is in the wagon
function units.spill(wagon, own_cargo)
    local unit = storage.units[wagon.unit_number]
    if not (unit and unit.machine) then return end
    local surface, position = wagon.surface, wagon.position
    local function drop(stack) surface.spill_item_stack{position = position, stack = stack} end
    logistics.close(unit, {})
    each_stack(unit, drop)
    local cargo = own_cargo and wagon.get_inventory(defines.inventory.cargo_wagon)
    if cargo then
        for i = 1, #cargo do
            if cargo[i].valid_for_read then drop(cargo[i]) end
        end
        cargo.clear()
    end
end

-- The copy of a wagon gets its own hidden entities when its train is created, so the copies of the hidden ones go
function units.on_cloned(event)
    local source, copy = event.source, event.destination
    if not (source.valid and copy.valid) then return end
    if units.HIDDEN[copy.name] then
        if not storage.owners[copy.unit_number] then copy.destroy() end
        return
    end
    local from, to = units.of(source), units.of(copy)
    if from and to and from.machine and to.machine and from.wagon == source then to.machine.copy_settings(from.machine) end
end

-- Names of all hidden entities
units.HIDDEN = {["train-power-pole-slave"] = true, ["train-combinator-slave"] = true, ["mining-wagon-box"] = true, ["beacon-wagon-relay"] = true, ["defense-wagon-slave-elevated"] = true}
for _, name in pairs(logistics.HIDDEN) do units.HIDDEN[name] = true end
for name, type in pairs(wagon_types) do
    units.HIDDEN[name .. "-slave"] = true
    if type.reactor then
        for count = 1, reactor.MAX_NEIGHBOURS do units.HIDDEN[name .. "-slave-" .. count] = true end
    end
end

return units
