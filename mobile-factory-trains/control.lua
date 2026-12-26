local freezing = require("scripts.freezing")
local gui = require("scripts.gui")
local parking = require("scripts.parking")
local reactor = require("scripts.reactor")
local setup = require("scripts.setup")
local trains = require("scripts.trains")
local units = require("scripts.units")
local wagon_types = require("scripts.wagon-types")

local events = defines.events
local wagons_only = {{filter = "type", type = "cargo-wagon"}, {filter = "type", type = "fluid-wagon"}}

script.on_init(setup.rebuild)
script.on_configuration_changed(setup.rebuild)

-- Raised for every new wagon, however it was built, and whenever wagons are coupled, uncoupled or removed
script.on_event(events.on_train_created, function(event)
    trains.register(event.train, event.old_train_id_1, event.old_train_id_2)
    freezing.register(event.train, event.old_train_id_1, event.old_train_id_2)
end)

-- The contents of the hidden machine go the way of the wagon's own cargo
local function on_mined(event) units.empty_into(event.entity, event.buffer) end
-- The game also mines a wagon that a player builds over, or that robots upgrade. Its machine then keeps the contents for the new wagon
local built = {} -- the tick in which each player last built something. Compared only within a tick, so it need not be saved
script.on_event(events.on_pre_build, function(event) built[event.player_index] = event.tick end)
script.on_event(events.on_player_mined_entity, function(event)
    if built[event.player_index] == event.tick then units.spare(event.entity) else on_mined(event) end
end, wagons_only)
script.on_event(events.on_robot_mined_entity, function(event)
    if event.entity.to_be_upgraded() then units.spare(event.entity) else on_mined(event) end
end, wagons_only)
script.on_event(events.on_entity_died, function(event)
    local unit = units.of(event.entity)
    units.spill(event.entity, true)
    if unit and unit.machine and wagon_types[unit.name].reactor then reactor.on_died(unit) end
end, wagons_only)
script.on_event(events.script_raised_destroy, function(event)
    if event.entity.to_be_upgraded() then units.spare(event.entity) else units.spill(event.entity, false) end
end, wagons_only)
script.on_event(events.on_object_destroyed, function(event)
    if event.type ~= defines.target_type.entity then return end
    freezing.remove(event.useful_id)
    units.remove(event.useful_id)
end)
script.on_event(events.on_entity_cloned, units.on_cloned)
script.on_event(events.on_train_changed_state, trains.on_changed_state)
script.on_event(events.on_entity_settings_pasted, function(event) trains.on_settings(event.destination) end)
script.on_event(events.on_marked_for_upgrade, trains.on_upgrade, wagons_only)
script.on_event(events.on_cancelled_upgrade, trains.on_upgrade, wagons_only)

script.on_event("mobile-factory-trains-open", gui.on_open_control)
script.on_event(events.on_gui_opened, gui.on_opened)
script.on_event(events.on_gui_closed, gui.on_closed)
script.on_event(events.on_gui_click, gui.on_click)
script.on_event(events.on_gui_elem_changed, gui.on_elem_changed)

script.on_event(events.on_selected_entity_changed, parking.on_selected)
script.on_event(events.on_tick, function(event)
    trains.on_tick(event)
    freezing.on_tick(event)
end)
script.on_event(events.on_runtime_mod_setting_changed, freezing.on_setting)

local intervals = {}
for _, type in pairs(wagon_types) do
    if type.effect and type.effect.pulse then intervals[type.effect.PULSE_TICKS] = true end
end
for interval in pairs(intervals) do
    script.on_nth_tick(interval, function() trains.pulse(interval) end)
end
