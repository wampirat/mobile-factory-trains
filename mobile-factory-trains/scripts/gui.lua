-- Windows. A click on a wagon of this mod opens its machine, and the pumpjack wagon gets a button that empties it.
local units = require("scripts.units")

local gui = {}

local PANEL, FLUSH = "mobile-factory-trains-flush-panel", "mobile-factory-trains-flush"

local function close_panel(player)
    local panel = player.gui.relative[PANEL]
    if panel then panel.destroy() end
end

function gui.on_open_control(event)
    local player = game.get_player(event.player_index)
    local wagon = player.selected
    if not (wagon and wagon.type == "fluid-wagon" and player.is_cursor_empty() and player.can_reach_entity(wagon)) then return end
    local unit = units.of(wagon)
    if unit and unit.machine then player.opened = unit.machine end
end

function gui.on_opened(event)
    local entity = event.entity
    if not (entity and entity.valid) then return end
    local unit = units.of(entity)
    if not (unit and unit.machine) then return end
    local player = game.get_player(event.player_index)

    if entity ~= unit.machine then
        player.opened = unit.machine -- raises this event again
    elseif unit.wagon.type == "fluid-wagon" then
        close_panel(player)
        local panel = player.gui.relative.add{
            type = "frame", name = PANEL,
            anchor = {gui = defines.relative_gui_type.mining_drill_gui, position = defines.relative_gui_position.bottom, name = unit.machine.name}
        }
        panel.add{
            type = "button", name = FLUSH, tags = {unit = unit.id},
            caption = {"mobile-factory-trains.flush"}, tooltip = {"mobile-factory-trains.flush-tooltip"}
        }
    end
end

function gui.on_closed(event)
    if event.entity then close_panel(game.get_player(event.player_index)) end
end

function gui.on_click(event)
    if event.element.name ~= FLUSH then return end
    local unit = storage.units[event.element.tags.unit]
    if not unit then return end
    unit.wagon.clear_fluid_inside()
    unit.machine.clear_fluid_inside()
    game.get_player(event.player_index).create_local_flying_text{text = {"mobile-factory-trains.flushed"}, create_at_cursor = true}
end

return gui
