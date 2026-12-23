local SLAVE_MAP = {
    ["assembler-wagon"]   = "assembler-wagon-slave",
    ["furnace-wagon"]     = "furnace-wagon-slave",
    ["burner-wagon"]      = "burner-wagon-slave",
    ["lab-wagon"]         = "lab-wagon-slave",
    ["defense-wagon"]     = "defense-wagon-slave",
    ["power-plant-wagon"] = "power-plant-wagon-slave",
    ["refinery-wagon"]    = "refinery-wagon-slave",
    ["chemical-wagon"]    = "chemical-wagon-slave",
    ["tender-wagon"]      = "tender-wagon-slave",
    ["radar-wagon"]       = "radar-wagon-slave",
    ["mining-wagon"]      = "mining-wagon-slave",
    ["pumpjack-wagon"]    = "pumpjack-wagon-slave"
}

local FUEL_VALUES = {
    ["nuclear-fuel"] = 1210,
    ["rocket-fuel"]  = 100,
    ["solid-fuel"]   = 15,
    ["coal"]         = 4,
    ["wood"]         = 2
}

-- resource_searching_radius of the mining wagon's drill
local DRILL_RANGE = 3

local lab_lights = require("lab-lights")
local pumpjack_wagon = require("pumpjack-wagon")
local ramp = require("ramp")
local mining_ore_fx = require("mining-ore-fx")
local smelting_fx = require("smelting-fx")
local fluid_machine_fx = require("fluid-machine-fx")
local power_plant_fx = require("power-plant-fx")

-- Animation frames per tick of the turning dish of the radar wagon: 64 frames in 100 ticks, like the radar of the base game
local RADAR_SPIN = 0.64

local WIRE_TYPES = {
    defines.wire_connector_id.pole_copper,
    defines.wire_connector_id.circuit_red,
    defines.wire_connector_id.circuit_green
}

local function init_storage()
    storage.paired_wagons = storage.paired_wagons or {}
    storage.lookup_pair = storage.lookup_pair or {}
end

-- The hidden turret draws the turret of its wagon, so it has to stand where the wagon is drawn, not where the wagon is.
local function turret_position(master)
    local drawn = master.draw_data
    local x, y = drawn.position.x, drawn.position.y
    if drawn.slope ~= 0 then
        -- A ramp tilts the wagon and with it the platform, 1.98 tiles above the point it turns around. Slope 0.297 is drawn as 23.5 degrees.
        -- 0.88: how long a tile along the wagon is on the screen when it points north.
        local tilt, angle = drawn.slope * 1.381, drawn.orientation * 2 * math.pi
        local back = 1.98 * math.sin(tilt)
        x = x - back * math.sin(angle)
        y = y + back * 0.88 * math.cos(angle) + 1.4 * (1 - math.cos(tilt))
    end
    return {x, y}
end

script.on_init(init_storage)
script.on_configuration_changed(function()
    init_storage()
    for _, pair in pairs(storage.paired_wagons) do
        if pair.type == "defense-wagon" and pair.master.valid then pair.turret_last = turret_position(pair.master) end -- update_turret puts it in place, also when it stands
    end
end)

local function get_lookup()
    if not storage.lookup_pair then storage.lookup_pair = {} end
    return storage.lookup_pair
end

--------------------------------------------------------------------
-- Helpers & Circuit Wiring
--------------------------------------------------------------------
local function safe_get_inv(entity, inv_id)
    return (entity and entity.valid and inv_id) and entity.get_inventory(inv_id) or nil
end

local function disconnect_all(entity)
    if not (entity and entity.valid) then return end
    for _, wire_id in ipairs(WIRE_TYPES) do
        local connector = entity.get_wire_connector(wire_id, false)
        if connector then connector.disconnect_all() end
    end
end

local function connect_wire(e1, e2, wire_id)
    if not (e1 and e1.valid and e2 and e2.valid) then return end
    local c1 = e1.get_wire_connector(wire_id, true)
    local c2 = e2.get_wire_connector(wire_id, true)
    if c1 and c2 then c1.connect_to(c2, false, defines.wire_origin.script) end
end

local function connect_circuit(e1, e2)
    connect_wire(e1, e2, defines.wire_connector_id.circuit_red)
    connect_wire(e1, e2, defines.wire_connector_id.circuit_green)
end

local function connect_train_power(train)
    if not (train and train.valid) then return end

    for _, carriage in ipairs(train.carriages) do
        disconnect_all(carriage)
        local pair = storage.paired_wagons and storage.paired_wagons[carriage.unit_number]
        if pair then
            disconnect_all(pair.pole)
            disconnect_all(pair.slave)
            disconnect_all(pair.combinator)
        end
    end

    local last_pole = nil
    for _, carriage in ipairs(train.carriages) do
        local pair = storage.paired_wagons and storage.paired_wagons[carriage.unit_number]
        if pair and pair.pole and pair.pole.valid then
            local pole = pair.pole
            if last_pole and last_pole.valid then
                connect_wire(last_pole, pole, defines.wire_connector_id.pole_copper)
                connect_circuit(last_pole, pole)
            end
            if pair.master and pair.master.valid then connect_circuit(pole, pair.master) end
            if pair.slave and pair.slave.valid then connect_circuit(pole, pair.slave) end
            if pair.combinator and pair.combinator.valid then connect_circuit(pole, pair.combinator) end
            last_pole = pole
        end
    end
end

script.on_event(defines.events.on_train_created, function(e)
    if e.train and e.train.valid then connect_train_power(e.train) end
end)

local function update_pair_circuit_signals(pair)
    local cb_entity = pair.combinator
    if not (cb_entity and cb_entity.valid) then return end
    local master = pair.master
    if not (master and master.valid) then return end

    local cb = cb_entity.get_control_behavior()
    if not cb then return end

    local section = cb.get_section(1) or cb.add_section()
    if not section then return end

    section.filters = {}
    local slot = 1

    local inv = safe_get_inv(master, defines.inventory.cargo_wagon)
    if inv and inv.valid and not inv.is_empty() then
        for k, v in pairs(inv.get_contents()) do
            local name, count, quality = k, v, "normal"
            if type(v) == "table" then name, count, quality = v.name, v.count or 1, v.quality or "normal" end
            if name and count > 0 then
                section.set_slot(slot, { value = {type = "item", name = name, quality = quality}, min = count })
                slot = slot + 1
            end
        end
    end

    if master.type == "fluid-wagon" then
        for fname, famount in pairs(master.get_fluid_contents()) do
            if famount > 0 then
                section.set_slot(slot, { value = {type = "fluid", name = fname, quality = "normal"}, min = math.floor(famount) })
                slot = slot + 1
            end
        end
    end
end

--------------------------------------------------------------------
-- Inventory & Fluid Synchronization
--------------------------------------------------------------------
local function pull_recipe_inputs(pair, cargo_wagons)
    local slave = pair.slave
    if not (slave and slave.valid) then return end

    local sources = {}
    if pair.master and pair.master.valid and pair.master.type == "cargo-wagon" then
        table.insert(sources, pair.master)
    end
    for _, w in ipairs(cargo_wagons) do
        if w ~= pair.master and w.valid then table.insert(sources, w) end
    end
    if #sources == 0 then return end

    if slave.type == "lab" then
        for _, wagon in ipairs(sources) do
            local inv = safe_get_inv(wagon, defines.inventory.cargo_wagon)
            if inv and inv.valid and not inv.is_empty() then
                for i = 1, #inv do
                    local stack = inv[i]
                    if stack.valid_for_read and slave.can_insert(stack) then
                        local inserted = slave.insert({name = stack.name, count = math.min(stack.count, 10), quality = stack.quality})
                        if inserted > 0 then stack.count = stack.count - inserted end
                    end
                end
            end
        end
    elseif slave.type == "assembling-machine" then
        local recipe = slave.get_recipe()
        if not recipe then return end

        local required = {}
        for _, ing in ipairs(recipe.ingredients) do
            if ing.type == "item" then required[ing.name] = (required[ing.name] or 0) + ing.amount end
        end

        for _, wagon in ipairs(sources) do
            local inv = safe_get_inv(wagon, defines.inventory.cargo_wagon)
            if inv and inv.valid and not inv.is_empty() then
                for i = 1, #inv do
                    local stack = inv[i]
                    if stack.valid_for_read and required[stack.name] then
                        local cur = slave.get_item_count(stack.name)
                        local cap = required[stack.name] * 4
                        if cur < cap then
                            local to_transfer = math.min(stack.count, cap - cur, 10)
                            if to_transfer > 0 then
                                local inserted = slave.insert({name = stack.name, count = to_transfer, quality = stack.quality})
                                if inserted > 0 then stack.count = stack.count - inserted end
                            end
                        end
                    end
                end
            end
        end
    end
end

local function transfer_mining_outputs(master, cargo_wagons)
    if not (master and master.valid and #cargo_wagons > 0) then return end
    local src_inv = safe_get_inv(master, defines.inventory.cargo_wagon)
    if not (src_inv and src_inv.valid and not src_inv.is_empty()) then return end

    for i = 1, #src_inv do
        local stack = src_inv[i]
        if stack.valid_for_read and stack.count > 0 then
            local remaining = stack.count
            for _, target_wagon in ipairs(cargo_wagons) do
                if remaining <= 0 then break end
                if target_wagon.valid and target_wagon ~= master then
                    local dest_inv = safe_get_inv(target_wagon, defines.inventory.cargo_wagon)
                    if dest_inv and dest_inv.valid then
                        local inserted = dest_inv.insert({name = stack.name, count = remaining, quality = stack.quality})
                        if inserted > 0 then
                            remaining = remaining - inserted
                        end
                    end
                end
            end

            local transferred = stack.count - remaining
            if transferred > 0 then
                if remaining > 0 then
                    stack.count = remaining
                else
                    stack.clear()
                end
            end
        end
    end
end

local function transfer_outputs(slave, target_wagons)
    if not (slave and slave.valid and #target_wagons > 0) then return end
    -- A lab's output inventory is its science pack input, so emptying it would stop research
    if slave.type == "lab" then return end

    local out_inv = slave.get_output_inventory() or safe_get_inv(slave, defines.inventory.crafter_output)
    if not (out_inv and out_inv.valid and not out_inv.is_empty()) then return end

    for i = 1, #out_inv do
        local stack = out_inv[i]
        if stack.valid_for_read and stack.count > 0 then
            local name = stack.name
            local quality = stack.quality or "normal"
            local remaining = stack.count

            for _, wagon in ipairs(target_wagons) do
                if remaining <= 0 then break end
                if wagon and wagon.valid then
                    local dest_inv = safe_get_inv(wagon, defines.inventory.cargo_wagon)
                    if dest_inv and dest_inv.valid then
                        local inserted = dest_inv.insert({name = name, count = remaining, quality = quality})
                        if inserted > 0 then
                            remaining = remaining - inserted
                        end
                    end
                end
            end

            local transferred = stack.count - remaining
            if transferred > 0 then
                if remaining > 0 then
                    stack.count = remaining
                else
                    stack.clear()
                end
            end
        end
    end
end

local function sync_fluids(slave, fluid_wagons)
    if not (slave and slave.valid and #fluid_wagons > 0) then return end

    if slave.type == "mining-drill" then
        for fname, famount in pairs(slave.get_fluid_contents()) do
            local remaining = famount
            for _, wagon in ipairs(fluid_wagons) do
                if remaining <= 0 then break end
                if wagon.valid then
                    local inserted = wagon.insert_fluid({name = fname, amount = math.min(remaining, 100)})
                    if inserted > 0 then
                        remaining = remaining - inserted
                        slave.extract_fluid({name = fname, amount = inserted})
                    end
                end
            end
        end
        return
    end

    local recipe = slave.get_recipe()
    if not recipe then return end

    for _, ing in ipairs(recipe.ingredients) do
        if ing.type == "fluid" then
            local fname, needed = ing.name, (ing.amount * 4) - slave.get_fluid_count(ing.name)
            if needed > 0 then
                for _, wagon in ipairs(fluid_wagons) do
                    if needed <= 0 then break end
                    if wagon.valid then
                        local avail = (wagon.get_fluid_contents())[fname] or 0
                        if avail > 0 then
                            local inserted = slave.insert_fluid({name = fname, amount = math.min(avail, needed, 100)})
                            if inserted > 0 then
                                wagon.extract_fluid({name = fname, amount = inserted})
                                needed = needed - inserted
                            end
                        end
                    end
                end
            end
        end
    end

    for _, prod in ipairs(recipe.products) do
        if prod.type == "fluid" then
            local avail = slave.get_fluid_count(prod.name)
            if avail > 0 then
                local remaining = avail
                for _, wagon in ipairs(fluid_wagons) do
                    if remaining <= 0 then break end
                    if wagon.valid then
                        local contents = wagon.get_fluid_contents()
                        if next(contents) == nil or contents[prod.name] then
                            local inserted = wagon.insert_fluid({name = prod.name, amount = math.min(remaining, 100)})
                            if inserted > 0 then
                                remaining = remaining - slave.extract_fluid({name = prod.name, amount = inserted})
                            end
                        end
                    end
                end
            end
        end
    end
end

--------------------------------------------------------------------
-- Entity Lifecycle & Events
--------------------------------------------------------------------
local function register_sub_entity(entity, master_num)
    if entity and entity.valid then
        entity.destructible = false
        get_lookup()[entity.unit_number] = master_num
    end
end

-- A teleported drill keeps mining the ore it found at its old position, however far away.
-- Only a newly created drill looks for ore again, so replace it once its target is out of range.
local function refresh_drill(pair)
    local old, master = pair.slave, pair.master
    -- A new drill finds its ore a few ticks later and resets its progress then, so carry the progress over here
    if pair.mining_progress and old.mining_target then
        old.mining_progress = old.mining_progress + pair.mining_progress
        pair.mining_progress = nil
    end

    if not pair.moved then return end
    pair.moved = nil

    local pos, surface = master.position, master.surface
    local target = old.mining_target
    if target then
        local dx, dy = target.position.x - pos.x, target.position.y - pos.y
        if math.abs(dx) <= DRILL_RANGE and math.abs(dy) <= DRILL_RANGE then return end
    elseif surface.count_entities_filtered{type = "resource", position = pos, radius = DRILL_RANGE, limit = 1} == 0 then
        return
    end

    local new = surface.create_entity{
        name = old.name, position = pos, force = old.force, direction = old.direction, quality = old.quality, create_build_effect_smoke = false
    }
    if not new then return end

    local old_modules, new_modules = old.get_module_inventory(), new.get_module_inventory()
    if old_modules and new_modules then
        for i = 1, math.min(#old_modules, #new_modules) do new_modules[i].set_stack(old_modules[i]) end
    end
    if target then pair.mining_progress = old.mining_progress end

    get_lookup()[old.unit_number] = nil
    old.destroy()
    register_sub_entity(new, master.unit_number)
    new.drop_target = master
    pair.slave = new
    connect_circuit(pair.pole, new)
end

-- Turns the dish of the radar wagon while its radar has power. The dish is drawn at the hidden radar,
-- so the radar stands at draw_data.position, where the wagon is drawn, also on elevated rails.
local function update_radar_dish(pair)
    local master, slave = pair.master, pair.slave
    if not (master and master.valid and slave and slave.valid) then return end

    local dish = pair.dish
    if not (dish and dish.valid) then
        slave.teleport(master.draw_data.position) -- also moves the radars of wagons built before the dish existed
        dish = rendering.draw_animation{
            animation = "radar-wagon-dish", animation_speed = 0, render_layer = "higher-object-under",
            target = slave, surface = slave.surface
        }
        pair.dish, pair.spinning = dish, false
        ramp.set_parts(pair, {dish})
    end

    local status = slave.status
    local spinning = status == defines.entity_status.working or status == defines.entity_status.low_power
    if spinning ~= pair.spinning then
        -- Changing the speed keeps the current frame, so the dish stops and starts where it is
        dish.animation_speed = spinning and RADAR_SPIN or 0
        pair.spinning = spinning
    end
    ramp.follow(pair)
end

-- An entity is always drawn in the same layer, and elevated wagons are drawn above it. So on ramps and elevated rails
-- the wagon gets a second turret that differs only in its layer.
local function match_turret_layer(pair)
    local old, master = pair.slave, pair.master
    local name = master.draw_data.height > 0 and "defense-wagon-slave-elevated" or "defense-wagon-slave"
    if old.name == name then return old end

    local new = master.surface.create_entity{
        name = name, position = old.position, force = old.force, direction = old.direction, quality = old.quality, create_build_effect_smoke = false
    }
    if not new then return old end
    new.copy_settings(old)
    new.orientation, new.energy, new.health = old.orientation, old.energy, old.health
    new.kills, new.damage_dealt = old.kills, old.damage_dealt

    get_lookup()[old.unit_number] = nil
    old.destroy()
    register_sub_entity(new, master.unit_number)
    pair.slave = new
    connect_circuit(pair.pole, new)
    return new
end

-- Trains move after on_tick, so a part that is only put where the wagon is now would trail behind it.
-- Puts the turret where the wagon will be drawn, going by its last step, and exactly on the wagon once it stands.
local function update_turret(pair)
    local master, slave = pair.master, pair.slave
    if not (slave and slave.valid) then return end
    local moving = master.train and master.train.speed ~= 0
    if not (moving or pair.turret_last) then return end
    slave = match_turret_layer(pair)
    local pos, last = turret_position(master), pair.turret_last
    if moving and last then
        slave.teleport({2 * pos[1] - last[1], 2 * pos[2] - last[2]})
    else
        slave.teleport(pos)
    end
    pair.turret_last = moving and pos or nil
end

local function on_created(e)
    local master = e.entity or e.created_entity
    if not (master and master.valid) then return end

    if master.name == "mining-wagon" then
        local inv = safe_get_inv(master, defines.inventory.cargo_wagon)
        if inv and inv.valid and #inv > 1 then inv.set_bar(2) end
    end

    local slave_proto = SLAVE_MAP[master.name]
    local surface, pos, force = master.surface, master.position, master.force

    local slave = slave_proto and surface.create_entity{
        name = slave_proto, position = pos, force = force, direction = master.direction, create_build_effect_smoke = false
    } or nil
    if slave and slave.valid and slave.type == "mining-drill" then slave.drop_target = master end

    local pole = surface.create_entity{ name = "train-power-pole-slave", position = pos, force = force, create_build_effect_smoke = false, auto_connect = false }
    local combinator = surface.create_entity{ name = "train-combinator-slave", position = pos, force = force, create_build_effect_smoke = false }

    if pole and pole.valid and combinator and combinator.valid then
        combinator.operable = false
        local m_num = master.unit_number

        register_sub_entity(slave, m_num)
        register_sub_entity(pole, m_num)
        register_sub_entity(combinator, m_num)
        get_lookup()[m_num] = m_num

        storage.paired_wagons = storage.paired_wagons or {}
        storage.paired_wagons[m_num] = {
            master = master, slave = slave, pole = pole, combinator = combinator, type = master.name
        }
        if master.name == "mining-wagon" then mining_ore_fx.update(storage.paired_wagons[m_num], {}) end
        if master.name == "radar-wagon" then update_radar_dish(storage.paired_wagons[m_num]) end
        if master.name == "furnace-wagon" or master.name == "burner-wagon" then smelting_fx.update(storage.paired_wagons[m_num]) end
        if master.name == "refinery-wagon" or master.name == "chemical-wagon" then fluid_machine_fx.update(storage.paired_wagons[m_num]) end
        if master.name == "pumpjack-wagon" then pumpjack_wagon.update(storage.paired_wagons[m_num]) end

        if master.train then connect_train_power(master.train) end
        if master.name == "defense-wagon" and slave and slave.valid then
            match_turret_layer(storage.paired_wagons[m_num]).teleport(turret_position(master))
        end
    end
end

local wagon_filters = { {filter = "type", type = "cargo-wagon"}, {filter = "type", type = "fluid-wagon"} }
script.on_event(defines.events.on_built_entity, on_created, wagon_filters)
script.on_event(defines.events.on_robot_built_entity, on_created, wagon_filters)
script.on_event(defines.events.script_raised_revive, on_created, wagon_filters)
script.on_event(defines.events.script_raised_built, on_created, wagon_filters)

local function cleanup_pair(unit_number, pair, player_idx)
    local train = pair.master and pair.master.valid and pair.master.train

    if pair.master and pair.master.valid then
        local inv = safe_get_inv(pair.master, defines.inventory.cargo_wagon)
        if inv and not inv.is_empty() and SLAVE_MAP[pair.master.name] then
            local player = player_idx and game.get_player(player_idx)
            for i = 1, #inv do
                if inv[i].valid_for_read then
                    if player then player.insert(inv[i])
                    else pair.master.surface.spill_item_stack{ position = pair.master.position, stack = inv[i] } end
                end
            end
            pair.master.destroy()
        end
    end

    local lookup = get_lookup()
    for _, ent in ipairs({pair.slave, pair.pole, pair.combinator}) do
        if ent and ent.valid then
            lookup[ent.unit_number] = nil
            ent.destroy()
        end
    end

    lookup[unit_number] = nil
    if storage.paired_wagons then storage.paired_wagons[unit_number] = nil end

    if train and train.valid then connect_train_power(train) end
end

script.on_event({
    defines.events.on_player_mined_entity,
    defines.events.on_robot_mined_entity,
    defines.events.on_entity_died,
    defines.events.script_raised_destroy
}, function(e)
    local entity = e.entity
    if not (entity and entity.valid) then return end

    local master_num = get_lookup()[entity.unit_number] or entity.unit_number
    local pair = storage.paired_wagons and storage.paired_wagons[master_num]
    if pair then cleanup_pair(master_num, pair, e.player_index) end
end)

--------------------------------------------------------------------
-- GUI Handlers
--------------------------------------------------------------------
script.on_event(defines.events.on_gui_opened, function(e)
    local player = game.get_player(e.player_index)
    local entity = e.entity
    if not (player and entity and entity.valid) then return end

    local master_num = get_lookup()[entity.unit_number] or entity.unit_number
    local pair = storage.paired_wagons and storage.paired_wagons[master_num]
    local is_fluid = entity.type == "fluid-wagon" or (pair and pair.master and pair.master.type == "fluid-wagon")

    if is_fluid then
        if player.gui.screen.custom_fluid_wagon_gui then player.gui.screen.custom_fluid_wagon_gui.destroy() end
        local frame = player.gui.screen.add{ type = "frame", name = "custom_fluid_wagon_gui", caption = "Fluid Wagon Management", direction = "vertical" }
        frame.auto_center = true
        frame.tags = { unit_number = master_num }
        local content = frame.add{ type = "flow", direction = "vertical" }
        content.style.padding = 8
        content.add{ type = "button", name = "flush_fluid_wagon_btn", caption = "Flush Fluids (Void)" }
        player.opened = frame
    elseif pair and pair.slave and pair.slave.valid then
        player.opened = pair.slave
    end
end)

script.on_event(defines.events.on_gui_click, function(e)
    if e.element.name ~= "flush_fluid_wagon_btn" then return end
    local player = game.get_player(e.player_index)
    local frame = e.element.parent
    while frame and frame.type ~= "frame" do frame = frame.parent end

    if frame and frame.tags and frame.tags.unit_number then
        local pair = storage.paired_wagons and storage.paired_wagons[frame.tags.unit_number]
        if pair then
            if pair.master and pair.master.valid then pair.master.clear_fluid_inside() end
            if pair.slave and pair.slave.valid then pair.slave.clear_fluid_inside() end
            player.print("Fluid wagon successfully flushed.")
        end
    end
end)

script.on_event(defines.events.on_gui_closed, function(e)
    local player = game.get_player(e.player_index)
    if e.element and e.element.name == "custom_fluid_wagon_gui" then e.element.destroy()
    elseif player and player.gui.screen.custom_fluid_wagon_gui then player.gui.screen.custom_fluid_wagon_gui.destroy() end
end)

--------------------------------------------------------------------
-- Tick Loops
--------------------------------------------------------------------
script.on_event(defines.events.on_tick, function()
    if not storage.paired_wagons then return end

    for unit_number, pair in pairs(storage.paired_wagons) do
        local master = pair.master
        if not (master and master.valid) then
            cleanup_pair(unit_number, pair)
        elseif pair.type == "defense-wagon" then
            update_turret(pair)
        end
        if master and master.valid and master.train and master.train.speed ~= 0 then
            local pos = master.position
            pair.moved = true
            ramp.follow(pair)
            if pair.type == "refinery-wagon" or pair.type == "chemical-wagon" then fluid_machine_fx.follow(pair) end
            if pair.slave and pair.slave.valid and pair.type ~= "defense-wagon" then
                if pair.type == "radar-wagon" then
                    pair.slave.teleport(master.draw_data.position)
                    update_radar_dish(pair)
                else
                    pair.slave.teleport(pos)
                end
                if master.orientation then
                    pair.slave.direction = math.floor((master.orientation + 0.125) * 4) % 4 * 4 -- 16 directions since 2.0
                end
            end
            if pair.pole and pair.pole.valid then pair.pole.teleport(pos) end
            if pair.combinator and pair.combinator.valid then pair.combinator.teleport(pos) end
        end
    end
end)

script.on_nth_tick(15, function()
    if not storage.paired_wagons then return end

    local train_groups = {}
    for _, pair in pairs(storage.paired_wagons) do
        update_pair_circuit_signals(pair)
        if pair.type == "radar-wagon" then update_radar_dish(pair) end
        if pair.type == "furnace-wagon" or pair.type == "burner-wagon" then smelting_fx.update(pair) end
        if pair.type == "refinery-wagon" or pair.type == "chemical-wagon" then fluid_machine_fx.update(pair) end
        if pair.type == "pumpjack-wagon" then pumpjack_wagon.update(pair) end
        if pair.type == "lab-wagon" then lab_lights.add(pair.master, pair.slave) end

        local master = pair.master
        if master and master.valid and master.train and master.train.valid then
            local train = master.train
            local t_id = train.id

            if not train_groups[t_id] then
                local group = { train = train, burners = {}, tenders = {}, cargo_wagons = {}, fluid_wagons = {}, production_pairs = {} }
                train_groups[t_id] = group

                for _, carriage in ipairs(train.carriages) do
                    if carriage.valid then
                        if carriage.type == "cargo-wagon" then
                            if not SLAVE_MAP[carriage.name] then table.insert(group.cargo_wagons, carriage) end
                        elseif carriage.type == "fluid-wagon" then
                            table.insert(group.fluid_wagons, carriage)
                        end

                        if carriage.type == "locomotive" then
                            local inv = carriage.get_fuel_inventory()
                            if inv and inv.valid then table.insert(group.burners, inv) end
                        elseif carriage.name == "tender-wagon" then
                            table.insert(group.tenders, carriage)
                        end

                        local c_pair = storage.paired_wagons[carriage.unit_number]
                        if c_pair and c_pair.slave and c_pair.slave.valid then
                            local s_fuel = c_pair.slave.get_fuel_inventory() or (c_pair.slave.burner and c_pair.slave.burner.inventory)
                            if s_fuel and s_fuel.valid then table.insert(group.burners, s_fuel) end

                            if not ({["tender-wagon"]=1, ["radar-wagon"]=1, ["defense-wagon"]=1, ["power-plant-wagon"]=1})[c_pair.type] then
                                table.insert(group.production_pairs, c_pair)
                            end
                        end
                    end
                end
            end
        end
    end

    for _, group in pairs(train_groups) do
        -- Refueling Tenders
        for _, tender in ipairs(group.tenders) do
            local pair = storage.paired_wagons[tender.unit_number]
            local sources = {
                safe_get_inv(tender, defines.inventory.cargo_wagon),
                pair and pair.slave and safe_get_inv(pair.slave, defines.inventory.chest)
            }

            for _, t_inv in ipairs(sources) do
                if t_inv and t_inv.valid and not t_inv.is_empty() then
                    for _, b_inv in ipairs(group.burners) do
                        if b_inv and b_inv.valid then
                            for item_name in pairs(FUEL_VALUES) do
                                local cnt = t_inv.get_item_count(item_name)
                                if cnt > 0 and b_inv.can_insert({name = item_name, count = 1}) then
                                    local inserted = b_inv.insert({name = item_name, count = cnt})
                                    if inserted > 0 then
                                        t_inv.remove({name = item_name, count = inserted})
                                        break
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end

        -- Processing & Output
        for _, pair in ipairs(group.production_pairs) do
            local slave, p_type = pair.slave, pair.type
            if slave and slave.valid then
                if slave.type == "mining-drill" then
                    if p_type == "mining-wagon" then
                        refresh_drill(pair)
                        slave = pair.slave
                    end
                    slave.drop_target = pair.master
                    transfer_mining_outputs(pair.master, group.cargo_wagons)
                    if p_type == "mining-wagon" then mining_ore_fx.update(pair, group.cargo_wagons) end
                end

                if p_type == "refinery-wagon" or p_type == "chemical-wagon" or p_type == "assembler-wagon" or p_type == "pumpjack-wagon" then
                    sync_fluids(slave, group.fluid_wagons)
                end

                pull_recipe_inputs(pair, group.cargo_wagons)
                transfer_outputs(slave, group.cargo_wagons)
            end
        end
    end
end)

script.on_nth_tick(5, function()
    for _, pair in pairs(storage.paired_wagons or {}) do
        if pair.type == "mining-wagon" then mining_ore_fx.pour(pair) end
    end
end)

script.on_nth_tick(6, function()
    for _, pair in pairs(storage.paired_wagons or {}) do
        if pair.type == "power-plant-wagon" then
            power_plant_fx.update(pair)
            power_plant_fx.smoke(pair)
        elseif pair.type == "burner-wagon" then
            smelting_fx.smoke(pair)
        end
    end
end)

script.on_nth_tick(1, lab_lights.update)
