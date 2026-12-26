-- Windows. A click on a wagon of this mod opens its machine. The machine's window gets a button for the wagon itself:
-- one that opens its cargo, or on the pumpjack wagon, which has none, one that empties it. The window of the cargo gets one that leads back.
-- A wagon with a picker also shows the filters of its cargo as buttons in the machine's window, see wagon-types.lua.
local trains = require("scripts.trains")
local units = require("scripts.units")
local wagon_types = require("scripts.wagon-types")

local gui = {}

local PANEL = "mobile-factory-trains-panel"
local CARGO, MACHINE, FLUSH = "mobile-factory-trains-cargo", "mobile-factory-trains-machine", "mobile-factory-trains-flush"
local FILTER = "mobile-factory-trains-filter"
local FILTERS_IN_ROW = 10

-- Windows of a machine, by its type. An assembling machine without a recipe has another one
local windows = defines.relative_gui_type
local WINDOWS = {
    ["accumulator"] = {windows.accumulator_gui},
    ["agricultural-tower"] = {windows.agriculture_tower_gui},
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

-- A frame under the window of a wagon or a machine
local function add_frame(player, entity, window, i, caption)
    return player.gui.relative.add{
        type = "frame", name = PANEL .. "-" .. i, direction = "vertical", caption = caption,
        anchor = {gui = window, position = defines.relative_gui_position.bottom, name = entity.name}
    }
end

-- A button named mobile-factory-trains-<text>
local function add_button(frame, unit, text)
    return frame.add{
        type = "button", name = "mobile-factory-trains-" .. text, tags = {unit = unit.id},
        caption = {"mobile-factory-trains." .. text}, tooltip = {"mobile-factory-trains." .. text .. "-tooltip"}
    }
end

-- The different filters of a cargo, each with the slots that have it
local function filters_of(cargo)
    local result, by_key = {}, {}
    for slot = 1, #cargo do
        local filter = cargo.get_filter(slot)
        if filter and filter.name then
            local quality = filter.quality and (type(filter.quality) == "string" and filter.quality or filter.quality.name)
            local key = filter.name .. "/" .. (quality or "") .. "/" .. (filter.comparator or "=")
            if not by_key[key] then
                by_key[key] = {name = filter.name, quality = quality, slots = {}}
                result[#result + 1] = by_key[key]
            end
            table.insert(by_key[key].slots, slot)
        end
    end
    return result
end

-- The slot for a new filter: one that is empty or holds this item already, otherwise any without a filter
local function free_slot(cargo, name)
    local other
    for slot = 1, #cargo do
        if not cargo.get_filter(slot) then
            local stack = cargo[slot]
            if not stack.valid_for_read or stack.name == name then return slot end
            other = other or slot
        end
    end
    return other
end

-- As wide as one half of the machine's window, with the slots in line with those of the inventory above
local function add_picker(frame, unit, picker)
    local cargo = unit.wagon.get_inventory(defines.inventory.cargo_wagon)
    frame.style.horizontally_stretchable = false
    local inside = frame.add{type = "frame", direction = "vertical", style = "inside_shallow_frame_with_padding"}
    local label = inside.add{type = "label", caption = picker.text}
    label.style.single_line = false
    label.style.maximal_width = FILTERS_IN_ROW * 40
    label.style.bottom_margin = 8
    local buttons = inside.add{type = "frame", style = "slot_button_deep_frame"}.add{type = "table", column_count = FILTERS_IN_ROW, style = "filter_slot_table"}
    local function add(filter)
        buttons.add{
            type = "choose-elem-button", style = "slot_button", elem_type = "item-with-quality", elem_filters = {{filter = "name", name = picker.items()}},
            ["item-with-quality"] = filter and {name = filter.name, quality = filter.quality},
            tags = {[FILTER] = true, unit = unit.id, slots = filter and filter.slots or {}}
        }
    end
    for _, filter in ipairs(filters_of(cargo)) do add(filter) end
    if free_slot(cargo) then add() end
end

local function add_panels(player, unit)
    local cargo, picker = has_cargo(unit.wagon), wagon_types[unit.name].picker
    if not cargo and unit.wagon.type ~= "fluid-wagon" then return end -- a wagon without cargo space needs no button
    for i, window in ipairs(WINDOWS[unit.machine.type] or {}) do
        local frame = add_frame(player, unit.machine, window, i, picker and picker.caption)
        if picker then add_picker(frame, unit, picker) end
        local button = add_button(frame, unit, cargo and "cargo" or "flush")
        if picker then
            button.style.horizontally_stretchable = true
            button.style.top_margin = 8
        end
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
    if not (entity and entity.valid) then return end
    local unit = units.of(entity)
    if not (unit and unit.machine) or wagon_types[unit.name].own_window then return end
    local player = game.get_player(event.player_index)

    if opening_cargo then
        close_panels(player)
        add_button(add_frame(player, unit.wagon, windows.container_gui, 1), unit, "machine")
    elseif entity ~= unit.machine then
        player.opened = unit.machine -- raises this event again
    else
        close_panels(player)
        add_panels(player, unit)
        unit.watched, unit.next_exchange = true, nil
        trains.end_idle(unit)
    end
end

function gui.on_closed(event)
    local entity = event.entity
    if not entity then return end
    close_panels(game.get_player(event.player_index))
    local unit = entity.valid and units.of(entity)
    if not unit then return end
    unit.watched, unit.next_exchange = nil, nil
    for _, player in pairs(game.connected_players) do
        if player.index ~= event.player_index and player.opened == unit.machine then unit.watched = true end
    end
    trains.end_idle(unit)
end

function gui.on_click(event)
    local name = event.element.name
    if name ~= CARGO and name ~= MACHINE and name ~= FLUSH then return end
    local unit = storage.units[event.element.tags.unit]
    if not (unit and unit.wagon.valid and unit.machine and unit.machine.valid) then return end
    local player = game.get_player(event.player_index)
    if name == CARGO then
        opening_cargo = true
        player.opened = unit.wagon
        opening_cargo = false
    elseif name == MACHINE then
        player.opened = unit.machine
    else
        unit.wagon.clear_fluid_inside()
        unit.machine.clear_fluid_inside()
        player.create_local_flying_text{text = {"mobile-factory-trains.flushed"}, create_at_cursor = true}
    end
end

-- A filter was picked, changed or removed
function gui.on_elem_changed(event)
    local element = event.element
    local tags = element.tags
    if not tags[FILTER] then return end
    local unit = storage.units[tags.unit]
    if not (unit and unit.wagon.valid and unit.machine and unit.machine.valid) then return end
    local cargo, value, slots = unit.wagon.get_inventory(defines.inventory.cargo_wagon), element.elem_value, tags.slots
    if value and #slots == 0 then slots = {free_slot(cargo, value.name)} end
    for _, slot in ipairs(slots) do
        cargo.set_filter(slot, value and {name = value.name, quality = value.quality, comparator = "="} or nil)
    end
    for _, player in pairs(game.connected_players) do
        if player.opened == unit.machine then
            close_panels(player)
            add_panels(player, unit)
        end
    end
end

return gui
