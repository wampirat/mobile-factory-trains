-- A unit is a wagon with its hidden entities:
--   id, name       unit number and prototype name of the wagon
--   wagon          the wagon
--   machine        the hidden machine. Cargo and fluid wagons of the game have none
--   pole           carries power and circuit signals from wagon to wagon
--   combinator     sends the contents of the wagon as signals
--   relays         of a machine in a train with beacon wagons, see beacon.lua
--   at             where the wagon was at the last look, while its machine is parked, see parking.lua. seat = its number in the train
--   watched        true while a player has the window of its machine open
--   spared         true: its wagon is being replaced, so its machine is not emptied
--   gone           true: its wagon was destroyed or mined, so no new one takes its place
--   temperature    of a reactor, see reactor.lua
--   crane          of a tower that is not at work, see tower.lua
--   overlay        icons and light in place of those of its parked machine, see overlay.lua
--   frozen, heating  see freezing.lua
--   fx             state of the effect module
-- Only trains with a wagon of this mod have units.
local hidden = require("scripts.hidden")
local logistics = require("scripts.logistics")
local reactor = require("scripts.reactor")
local roboport = require("scripts.roboport")
local wagon_types = require("scripts.wagon-types")

local units = {}

local PARTS = {"machine", "pole", "combinator"}
local REPLACED = 3 -- tiles between a wagon and the one that takes its place, at most
local PASSED = 100 -- tiles that a train goes between two looks at where its wagons are while their machines are parked, at most

local function each_stack(unit, action)
    local machine = unit.machine
    if not (machine and machine.valid) then return end
    for index = 1, machine.get_max_inventory_index() do
        local inventory = machine.get_inventory(index)
        if inventory and not inventory.is_empty() then
            for i = 1, #inventory do
                if inventory[i].valid_for_read then action(inventory[i]) end
            end
            inventory.clear()
        end
    end
end

-- The game links the signals of all radars on a surface, which would mix those of all trains with a radar. Without a channel a radar is linked
-- to nothing, and the player can pick a channel in its window
local function set_apart(radar)
    radar.get_or_create_control_behavior().mode = defines.control_behavior.radar.mode.universe
end

-- Gives a new machine the settings and contents of the old one. What does not fit stays in the old one
local function carry_over(old, new)
    if old.type ~= new.type then return end
    new.copy_settings(old)
    if old.type == "assembling-machine" or old.type == "furnace" then
        -- The ingredients of what it is making come back
        local recipe, quality = old.get_recipe()
        for _, ingredient in pairs(recipe and old.is_crafting() and recipe.ingredients or {}) do
            if ingredient.type == "item" then
                new.get_inventory(defines.inventory.crafter_input).insert{name = ingredient.name, count = ingredient.amount, quality = quality}
            end
        end
        if new.get_recipe() == recipe then new.bonus_progress = old.bonus_progress end
        new.products_finished = old.products_finished
    end
    for index = 1, old.get_max_inventory_index() do
        local from, to = old.get_inventory(index), new.get_inventory(index)
        for i = 1, from and to and #from or 0 do
            local stack = from[i]
            if stack.valid_for_read then
                local inserted = to.insert(stack)
                if inserted > 0 then stack.count = stack.count - inserted end
            end
        end
    end
    if old.burner and new.burner and old.burner.currently_burning then
        new.burner.currently_burning = old.burner.currently_burning
        new.burner.remaining_burning_fuel = old.burner.remaining_burning_fuel
    end
    for i = 1, old.fluids_count do
        local fluid = old.get_fluid(i)
        if fluid then new.insert_fluid(fluid) end
    end
    if old.type == "accumulator" or old.type == "lightning-attractor" or old.type == "electric-energy-interface" then new.energy = old.energy end
end

-- When a wagon is upgraded, or another one is built over it, the game puts a new wagon in its place and the old one is already gone.
-- Its unit is still here then, until on_object_destroyed. If its machine is parked, it is only known about where the wagon was
local function find_replaced(wagon)
    local position, parked, count = wagon.position, nil, 0
    for _, unit in pairs(storage.units) do
        if unit.machine and not unit.gone and not unit.wagon.valid and unit.machine.valid and unit.pole.valid and unit.pole.surface == wagon.surface then
            local at = unit.at or unit.pole.position
            local x, y = at.x - position.x, at.y - position.y
            local distance = x * x + y * y
            if distance < REPLACED * REPLACED then return unit end
            if unit.at and distance < PASSED * PASSED then parked, count = unit, count + 1 end
        end
    end
    if count == 1 then return parked end
end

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
        local present = adopted.machine
        if present and present.valid and present.quality == wagon.quality then
            unit.machine, unit.crane = present, adopted.crane
            present.direction = hidden.direction_of(wagon)
            hidden.set_frozen(present, false)
        else
            unit.machine = hidden.create_machine(wagon.name .. "-slave", wagon)
            if unit.machine.type == "radar" then set_apart(unit.machine) end
            if present and present.valid then carry_over(present, unit.machine) end
        end
        storage.owners[unit.machine.unit_number] = id
        if wagon_types[wagon.name].robots then roboport.equip(wagon) end
    end
    local replaced = find_replaced(wagon)
    storage.units[id] = unit
    if replaced then units.replace(replaced, unit) end
    script.register_on_object_destroyed(wagon)
    return unit
end

function units.remove(id)
    local unit = storage.units[id]
    if not unit then return end
    if unit.spared and unit.pole.valid then
        -- Nothing has taken its place after all
        local surface, position = unit.pole.surface, unit.at or unit.pole.position
        each_stack(unit, function(stack) surface.spill_item_stack{position = position, stack = stack} end)
    end
    logistics.close(unit, {})
    if unit.machine and unit.machine.valid then storage.owners[unit.machine.unit_number] = nil end
    for _, part in pairs(PARTS) do
        if unit[part] and unit[part].valid then unit[part].destroy() end
    end
    for _, relay in pairs(unit.relays or {}) do relay.destroy() end
    storage.units[id] = nil
end

-- Moves the contents of an old unit to the one that takes its place, and removes it
function units.replace(old, new)
    local wagon = new.wagon
    local cargo = wagon.get_inventory(defines.inventory.cargo_wagon)
    if new.machine then
        carry_over(old.machine, new.machine)
        if new.name == old.name then new.temperature = old.temperature end
    end
    logistics.close(old, {cargo})
    each_stack(old, function(stack)
        local inserted = cargo and cargo.insert(stack) or 0
        if inserted < stack.count then
            stack.count = stack.count - inserted
            wagon.surface.spill_item_stack{position = wagon.position, stack = stack}
        end
    end)
    units.remove(old.id)
end

-- For a wagon that is about to be replaced: the contents of its machine stay there for the new one
function units.spare(wagon)
    local unit = storage.units[wagon.unit_number]
    if unit then
        unit.spared = true
        if unit.at then unit.at = wagon.position end
    end
end

-- Unit that a wagon or a hidden machine belongs to
function units.of(entity)
    local id = entity.unit_number
    return id and storage.units[storage.owners[id] or id]
end

-- Moves what is in the machine of a wagon to an inventory
function units.empty_into(wagon, target)
    local unit = storage.units[wagon.unit_number]
    if not unit then return end
    unit.gone = true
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
    unit.gone = true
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
units.HIDDEN = {["train-power-pole-slave"] = true, ["train-combinator-slave"] = true, ["beacon-wagon-relay"] = true, ["defense-wagon-slave-elevated"] = true}
for _, name in pairs(logistics.HIDDEN) do units.HIDDEN[name] = true end
for name, type in pairs(wagon_types) do
    units.HIDDEN[name .. "-slave"] = true
    if type.tower then units.HIDDEN[name .. "-slave-travelling"] = true end
    if type.reactor then
        for count = 1, reactor.MAX_NEIGHBOURS do units.HIDDEN[name .. "-slave-" .. count] = true end
    end
end

return units
