-- Windows. A click on a wagon of this mod opens its machine. The machine's window gets a button for the wagon itself:
-- one that opens its cargo, or on the pumpjack wagon, which has none, one that empties it.
local units = require("scripts.units")
local wagon_types = require("scripts.wagon-types")

local gui = {}

local PANEL = "mobile-factory-trains-panel"
local CARGO, FLUSH = "mobile-factory-trains-cargo", "mobile-factory-trains-flush"

-- Windows of a machine, by its type. An assembling machine without a recipe has another one
local windows = defines.relative_gui_type
local WINDOWS = {
    ["accumulator"] = {windows.accumulator_gui},
    ["assembling-machine"] = {windows.assembling_machine_gui, windows.assembling_machine_select_recipe_gui},
    ["beacon"] = {windows.beacon_gui},
    ["burner-generator"] = {windows.entity_with_energy_source_gui},
    ["container"] = {windows.container_gui},
    ["electric-turret"] = {windows.turret_gui},
    ["furnace"] = {windows.furnace_gui},
    ["lab"] = {windows.lab_gui},
    ["mining-drill"] = {windows.mining_drill_gui},
    ["radar"] = {windows.radar_gui}
}

-- True while the cargo button opens a wagon. The event for it comes at once, so this needs no place in storage
local opening_cargo = false

local function has_cargo(wagon)
    return wagon.type == "cargo-wagon" and wagon.prototype.get_inventory_size(defines.inventory.cargo_wagon) > 0
end

local function close_panels(player)
    for _, element in pairs(player.gui.relative.children) do
        if element.get_mod() == script.mod_name then element.destroy() end
    end
end

local function add_panels(player, unit)
    local cargo = has_cargo(unit.wagon)
    if not cargo and unit.wagon.type ~= "fluid-wagon" then return end -- the accumulator wagon has nothing inside
    for i, window in ipairs(WINDOWS[unit.machine.type] or {}) do
        local panel = player.gui.relative.add{
            type = "frame", name = PANEL .. "-" .. i,
            anchor = {gui = window, position = defines.relative_gui_position.bottom, name = unit.machine.name}
        }
        local text = cargo and "cargo" or "flush"
        panel.add{
            type = "button", name = cargo and CARGO or FLUSH, tags = {unit = unit.id},
            caption = {"mobile-factory-trains." .. text}, tooltip = {"mobile-factory-trains." .. text .. "-tooltip"}
        }
    end
end

function gui.on_open_control(event)
    local player = game.get_player(event.player_index)
    local wagon = player.selected
    if not (wagon and (wagon.type == "fluid-wagon" or wagon.type == "cargo-wagon") and not has_cargo(wagon) and player.is_cursor_empty() and player.can_reach_entity(wagon)) then return end
    local unit = units.of(wagon)
    if unit and unit.machine then player.opened = unit.machine end
end

function gui.on_opened(event)
    local entity = event.entity
    if opening_cargo or not (entity and entity.valid) then return end
    local unit = units.of(entity)
    if not (unit and unit.machine) or wagon_types[unit.name].own_window then return end
    local player = game.get_player(event.player_index)

    if entity ~= unit.machine then
        player.opened = unit.machine -- raises this event again
    else
        close_panels(player)
        add_panels(player, unit)
    end
end

function gui.on_closed(event)
    if event.entity then close_panels(game.get_player(event.player_index)) end
end

function gui.on_click(event)
    local name = event.element.name
    if name ~= CARGO and name ~= FLUSH then return end
    local unit = storage.units[event.element.tags.unit]
    if not unit then return end
    local player = game.get_player(event.player_index)
    if name == CARGO then
        opening_cargo = true
        player.opened = unit.wagon
        opening_cargo = false
    else
        unit.wagon.clear_fluid_inside()
        unit.machine.clear_fluid_inside()
        player.create_local_flying_text{text = {"mobile-factory-trains.flushed"}, create_at_cursor = true}
    end
end

return gui
