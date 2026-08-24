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
    ["radar-wagon"]       = "radar-wagon-slave"
}

local REVERSE_SLAVE_MAP = {}
for k, v in pairs(SLAVE_MAP) do REVERSE_SLAVE_MAP[v] = k end

local FUEL_VALUES = {
    ["nuclear-fuel"] = 1210,
    ["rocket-fuel"]  = 100,
    ["solid-fuel"]   = 15,
    ["coal"]         = 4,
    ["wood"]         = 2
}

local function init_storage()
    storage.paired_wagons = storage.paired_wagons or {}
end

script.on_init(init_storage)
script.on_configuration_changed(init_storage)

-- -------------------------------------------------------------------
-- Item & Fluid Helper
-- -------------------------------------------------------------------
local function extract_item_info(k, v)
    local name, count, quality
    if type(k) == "string" then
        name = k
        count = v
        quality = "normal"
    elseif type(v) == "table" then
        name = v.name
        count = v.count or 1
        quality = v.quality or "normal"
    end
    return name, count, quality
end

-- -------------------------------------------------------------------
-- Circuit Network & Power Management
-- -------------------------------------------------------------------
local function disconnect_all_wires(entity)
    if not (entity and entity.valid) then return end
    for _, conn_id in pairs({
        defines.wire_connector_id.pole_copper,
        defines.wire_connector_id.circuit_red,
        defines.wire_connector_id.circuit_green
    }) do
        pcall(function()
            local connector = entity.get_wire_connector(conn_id, false)
            if connector then connector.disconnect_all() end
        end)
    end
end

local function connect_wire(e1, e2, connector_id)
    if not (e1 and e1.valid and e2 and e2.valid) then return end
    local ok1, c1 = pcall(function() return e1.get_wire_connector(connector_id, true) end)
    local ok2, c2 = pcall(function() return e2.get_wire_connector(connector_id, true) end)
    if ok1 and c1 and ok2 and c2 then
        pcall(function() c1.connect_to(c2, false, defines.wire_origin.script) end)
    end
end

local function connect_circuit_signals(e1, e2)
    connect_wire(e1, e2, defines.wire_connector_id.circuit_red)
    connect_wire(e1, e2, defines.wire_connector_id.circuit_green)
end

local function connect_train_power(train)
    if not (train and train.valid) then return end

    -- Step 1: Disconnect existing wires
    for _, carriage in ipairs(train.carriages) do
        disconnect_all_wires(carriage)
        local pair = storage.paired_wagons[carriage.unit_number]
        if pair then
            if pair.pole then disconnect_all_wires(pair.pole) end
            if pair.slave then disconnect_all_wires(pair.slave) end
            if pair.combinator then disconnect_all_wires(pair.combinator) end
        end
    end

    local last_pole = nil

    -- Step 2: Connect poles sequentially and connect local entities to the local pole
    for _, carriage in ipairs(train.carriages) do
        local pair = storage.paired_wagons[carriage.unit_number]

        if pair and pair.pole and pair.pole.valid then
            local current_pole = pair.pole

            if last_pole and last_pole.valid then
                connect_wire(last_pole, current_pole, defines.wire_connector_id.pole_copper)
                connect_circuit_signals(last_pole, current_pole)
            end

            if pair.master and pair.master.valid then
                connect_circuit_signals(current_pole, pair.master)
            end

            if pair.slave and pair.slave.valid then
                connect_circuit_signals(current_pole, pair.slave)
            end

            if pair.combinator and pair.combinator.valid then
                connect_circuit_signals(current_pole, pair.combinator)
            end

            last_pole = current_pole
        end
    end
end

local function update_combinator_signals(combinator, item_totals, fluid_totals)
    if not (combinator and combinator.valid) then return end
    local cb = combinator.get_control_behavior()
    if not cb then return end

    if cb.get_section then
        local section = cb.get_section(1) or cb.add_section()
        if section then
            section.filters = {}

            local slot = 1
            for _, data in pairs(item_totals) do
                section.set_slot(slot, {
                    value = {type = "item", name = data.name, quality = data.quality or "normal"},
                    min = data.count
                })
                slot = slot + 1
            end
            for name, amount in pairs(fluid_totals) do
                section.set_slot(slot, {
                    value = {type = "fluid", name = name, quality = "normal"},
                    min = math.floor(amount)
                })
                slot = slot + 1
            end
        end
    elseif cb.parameters then
        local params = {}
        local idx = 1
        for _, data in pairs(item_totals) do
            table.insert(params, {
                signal = {type = "item", name = data.name, quality = data.quality or "normal"},
                count = data.count,
                index = idx
            })
            idx = idx + 1
        end
        for name, amount in pairs(fluid_totals) do
            table.insert(params, {
                signal = {type = "fluid", name = name, quality = "normal"},
                count = math.floor(amount),
                index = idx
            })
            idx = idx + 1
        end
        cb.parameters = params
    end
end

local function update_pair_circuit_signals(pair)
    if not (pair and pair.combinator and pair.combinator.valid) then return end
    local master = pair.master
    if not (master and master.valid) then return end

    local item_totals = {}
    local fluid_totals = {}

    local inv = master.get_inventory(defines.inventory.cargo_wagon)
    if inv and inv.valid and not inv.is_empty() then
        local contents = inv.get_contents()
        for k, v in pairs(contents) do
            local name, count, quality = extract_item_info(k, v)
            if name and count > 0 then
                local key = name .. "_" .. (quality or "normal")
                if not item_totals[key] then
                    item_totals[key] = {name = name, count = count, quality = quality or "normal"}
                else
                    item_totals[key].count = item_totals[key].count + count
                end
            end
        end
    end

    if master.type == "fluid-wagon" then
        local fluids = master.get_fluid_contents()
        for fname, famount in pairs(fluids) do
            if famount > 0 then
                fluid_totals[fname] = (fluid_totals[fname] or 0) + famount
            end
        end
    end

    update_combinator_signals(pair.combinator, item_totals, fluid_totals)
end

-- -------------------------------------------------------------------
-- Item & Fluid Automation Transfers
-- -------------------------------------------------------------------
local function pull_recipe_inputs_from_cargo_wagons(slave, cargo_wagons)
    if not (slave and slave.valid and #cargo_wagons > 0) then return end
    local required_items = {}

    if slave.type == "assembling-machine" or slave.type == "furnace" then
        local recipe_res = slave.get_recipe()
        if recipe_res then
            for _, ingredient in ipairs(recipe_res.ingredients) do
                if ingredient.type == "item" then
                    required_items[ingredient.name] = (required_items[ingredient.name] or 0) + ingredient.amount
                end
            end
        end
    elseif slave.type == "lab" then
        for _, cargo_wagon in ipairs(cargo_wagons) do
            if cargo_wagon.valid then
                local src_inv = cargo_wagon.get_inventory(defines.inventory.cargo_wagon)
                if src_inv and src_inv.valid and not src_inv.is_empty() then
                    local contents = src_inv.get_contents()
                    for k, v in pairs(contents) do
                        local item_name, item_count, item_quality = extract_item_info(k, v)
                        if item_name and slave.can_insert({name = item_name, count = 1}) then
                            local to_transfer = math.min(item_count, 10)
                            local insert_query = {name = item_name, count = to_transfer}
                            if item_quality and item_quality ~= "normal" then insert_query.quality = item_quality end
                            
                            local inserted = slave.insert(insert_query)
                            if inserted > 0 then
                                local remove_query = {name = item_name, count = inserted}
                                if item_quality and item_quality ~= "normal" then remove_query.quality = item_quality end
                                src_inv.remove(remove_query)
                            end
                        end
                    end
                end
            end
        end
        return
    end

    if next(required_items) == nil then return end

    for _, cargo_wagon in ipairs(cargo_wagons) do
        if cargo_wagon.valid then
            local src_inv = cargo_wagon.get_inventory(defines.inventory.cargo_wagon)
            if src_inv and src_inv.valid and not src_inv.is_empty() then
                local contents = src_inv.get_contents()
                for k, v in pairs(contents) do
                    local item_name, item_count, item_quality = extract_item_info(k, v)

                    if item_name and required_items[item_name] then
                        local current_amount = slave.get_item_count(item_name)
                        local cap = required_items[item_name] * 4

                        if current_amount < cap then
                            local to_transfer = math.min(item_count, cap - current_amount, 10)
                            if to_transfer > 0 then
                                local insert_query = {name = item_name, count = to_transfer}
                                if item_quality and item_quality ~= "normal" then insert_query.quality = item_quality end

                                local inserted = slave.insert(insert_query)
                                if inserted > 0 then
                                    local remove_query = {name = item_name, count = inserted}
                                    if item_quality and item_quality ~= "normal" then remove_query.quality = item_quality end
                                    src_inv.remove(remove_query)
                                end
                            end
                        end
                    end
                end
            end
        end
    end
end

local function push_outputs_to_cargo_wagons(slave, cargo_wagons)
    if not (slave and slave.valid and #cargo_wagons > 0) then return end

    local s_out = slave.get_output_inventory()
    if not (s_out and s_out.valid and not s_out.is_empty()) then return end

    local contents = s_out.get_contents()
    for k, v in pairs(contents) do
        local item_name, item_count, item_quality = extract_item_info(k, v)

        if item_name and item_count > 0 then
            local remaining = item_count
            for _, cargo_wagon in ipairs(cargo_wagons) do
                if remaining <= 0 then break end
                if cargo_wagon.valid then
                    local dest_inv = cargo_wagon.get_inventory(defines.inventory.cargo_wagon)
                    if dest_inv and dest_inv.valid then
                        local insert_query = {name = item_name, count = remaining}
                        if item_quality and item_quality ~= "normal" then insert_query.quality = item_quality end

                        local inserted = dest_inv.insert(insert_query)
                        if inserted > 0 then
                            remaining = remaining - inserted
                            local remove_query = {name = item_name, count = inserted}
                            if item_quality and item_quality ~= "normal" then remove_query.quality = item_quality end
                            s_out.remove(remove_query)
                        end
                    end
                end
            end
        end
    end
end

local function sync_fluids(slave, fluid_wagons)
    if not (slave and slave.valid and #fluid_wagons > 0) then return end

    local recipe = slave.get_recipe()
    if not recipe then return end

    for _, ingredient in ipairs(recipe.ingredients) do
        if ingredient.type == "fluid" then
            local fluid_name = ingredient.name
            local required_amount = ingredient.amount

            local current_amount = slave.get_fluid_count(fluid_name)
            local target_amount = required_amount * 4
            local needed = target_amount - current_amount

            if needed > 0 then
                for _, fluid_wagon in ipairs(fluid_wagons) do
                    if needed <= 0 then break end

                    if fluid_wagon and fluid_wagon.valid then
                        local wagon_contents = fluid_wagon.get_fluid_contents()
                        local available = wagon_contents[fluid_name] or 0

                        if available > 0 then
                            local wanted = math.min(available, needed, 100)
                            local inserted = slave.insert_fluid({
                                name = fluid_name,
                                amount = wanted
                            })

                            if inserted > 0 then
                                fluid_wagon.extract_fluid({
                                    name = fluid_name,
                                    amount = inserted
                                })
                                needed = needed - inserted
                            end
                        end
                    end
                end
            end
        end
    end

    local output_fluids = {}
    for _, product in ipairs(recipe.products) do
        if product.type == "fluid" then
            output_fluids[product.name] = true
        end
    end

    for fluid_name, _ in pairs(output_fluids) do
        local available = slave.get_fluid_count(fluid_name)
        if available > 0 then
            local remaining = available
            for _, fluid_wagon in ipairs(fluid_wagons) do
                if remaining <= 0 then break end

                if fluid_wagon and fluid_wagon.valid then
                    local wagon_contents = fluid_wagon.get_fluid_contents()
                    local is_empty = (next(wagon_contents) == nil)
                    local has_matching_fluid = (wagon_contents[fluid_name] ~= nil)

                    if is_empty or has_matching_fluid then
                        local to_insert = math.min(remaining, 100)
                        local inserted = fluid_wagon.insert_fluid({
                            name = fluid_name,
                            amount = to_insert
                        })

                        if inserted > 0 then
                            local extracted = slave.extract_fluid({
                                name = fluid_name,
                                amount = inserted
                            })
                            remaining = remaining - extracted
                        end
                    end
                end
            end
        end
    end
end

-- -------------------------------------------------------------------
-- Creation & Destruction Handlers
-- -------------------------------------------------------------------
local function on_created(event)
    local master = event.entity or event.created_entity
    if not (master and master.valid) then return end

    local slave_prototype = SLAVE_MAP[master.name]
    local slave = nil

    if slave_prototype then
        slave = master.surface.create_entity{
            name = slave_prototype,
            position = master.position,
            force = master.force,
            create_build_effect_smoke = false
        }
        if slave and slave.valid then slave.destructible = false end
    end
    
    local pole = master.surface.create_entity{
        name = "train-power-pole-slave",
        position = master.position,
        force = master.force,
        create_build_effect_smoke = false,
        auto_connect = false
    }

    local combinator = master.surface.create_entity{
        name = "train-combinator-slave",
        position = master.position,
        force = master.force,
        create_build_effect_smoke = false
    }

    if pole and pole.valid and combinator and combinator.valid then
        pole.destructible = false
        combinator.destructible = false
        combinator.operable = false
        
        storage.paired_wagons[master.unit_number] = {
            master = master,
            slave = slave,
            pole = pole,
            combinator = combinator,
            type = master.name
        }

        if master.train then connect_train_power(master.train) end
    end
end

local wagon_filters = {
    {filter = "type", type = "cargo-wagon"},
    {filter = "type", type = "fluid-wagon"}
}
script.on_event(defines.events.on_built_entity, on_created, wagon_filters)
script.on_event(defines.events.on_robot_built_entity, on_created, wagon_filters)
script.on_event(defines.events.script_raised_revive, on_created, wagon_filters)
script.on_event(defines.events.script_raised_built, on_created, wagon_filters)

local function cleanup_pair(unit_number, pair, mined_player_index)
    if pair.master and pair.master.valid then
        local inv = pair.master.get_inventory(defines.inventory.cargo_wagon)
        if inv and not inv.is_empty() and SLAVE_MAP[pair.master.name] then
            if mined_player_index then
                local player = game.get_player(mined_player_index)
                for i = 1, #inv do
                    if inv[i].valid_for_read then player.insert(inv[i]) end
                end
            else
                for i = 1, #inv do
                    if inv[i].valid_for_read then
                        pair.master.surface.spill_item_stack{
                            position = pair.master.position,
                            stack = inv[i]
                        }
                    end
                end
            end
            pair.master.destroy()
        end
    end

    if pair.slave and pair.slave.valid then pair.slave.destroy() end
    if pair.pole and pair.pole.valid then pair.pole.destroy() end
    if pair.combinator and pair.combinator.valid then pair.combinator.destroy() end
    storage.paired_wagons[unit_number] = nil
end

local function on_mined(event)
    local entity = event.entity
    if not (entity and entity.valid) then return end

    if storage.paired_wagons[entity.unit_number] then
        cleanup_pair(entity.unit_number, storage.paired_wagons[entity.unit_number], event.player_index)
        return
    end

    for unit_number, pair in pairs(storage.paired_wagons) do
        if pair.slave == entity or pair.master == entity then
            cleanup_pair(unit_number, pair, event.player_index)
            return
        end
    end
end

script.on_event({
    defines.events.on_player_mined_entity,
    defines.events.on_robot_mined_entity,
    defines.events.on_entity_died,
    defines.events.script_raised_destroy
}, on_mined)

script.on_event(defines.events.on_gui_opened, function(event)
    local entity = event.entity
    if entity and entity.valid then
        local pair = storage.paired_wagons[entity.unit_number]
        if pair and pair.slave and pair.slave.valid then
            local player = game.get_player(event.player_index)
            if player then player.opened = pair.slave end
        end
    end
end)

-- -------------------------------------------------------------------
-- Movement Sync & Production Loop
-- -------------------------------------------------------------------
script.on_event(defines.events.on_tick, function()
    if not storage.paired_wagons then return end

    for unit_number, pair in pairs(storage.paired_wagons) do
        local master = pair.master
        local slave = pair.slave
        local pole = pair.pole
        local combinator = pair.combinator

        if not (master and master.valid) then
            if slave and slave.valid then slave.destroy() end
            if pole and pole.valid then pole.destroy() end
            if combinator and combinator.valid then combinator.destroy() end
            storage.paired_wagons[unit_number] = nil
        else
            if master.train then
                if master.train.speed ~= 0 then
                    if slave and slave.valid then slave.teleport(master.position) end
                    if pole and pole.valid then pole.teleport(master.position) end
                    if combinator and combinator.valid then combinator.teleport(master.position) end
                end

                if slave and slave.valid then
                    local p_type = pair.type
                    if p_type == "assembler-wagon" or p_type == "furnace-wagon" or p_type == "burner-wagon" or 
                       p_type == "refinery-wagon" or p_type == "chemical-wagon" then
                        
                        pcall(function()
                            if slave.effect_receiver then
                                local speed_kmh = math.abs(master.train.speed) * 216
                                local speed_mult = speed_kmh / 100
                                slave.effect_receiver.base_effect = {speed = speed_mult - 1}
                            end
                        end)
                    end
                end
            end
        end
    end
end)

script.on_nth_tick(15, function()
    if not storage.paired_wagons then return end

    local train_groups = {}
    for _, pair in pairs(storage.paired_wagons) do
        update_pair_circuit_signals(pair)

        local master = pair.master
        if master and master.valid and master.train and master.train.valid then
            local train = master.train
            local t_id = train.id
            if not train_groups[t_id] then
                train_groups[t_id] = {
                    train = train,
                    burners = {},
                    tenders = {},
                    cargo_wagons = {},
                    fluid_wagons = {},
                    production_pairs = {}
                }
                for _, carriage in ipairs(train.carriages) do
                    if carriage.valid then
                        if carriage.type == "cargo-wagon" and not SLAVE_MAP[carriage.name] then
                            table.insert(train_groups[t_id].cargo_wagons, carriage)
                        elseif carriage.type == "fluid-wagon" then
                            table.insert(train_groups[t_id].fluid_wagons, carriage)
                        end

                        if carriage.type == "locomotive" then
                            local l_inv = carriage.get_fuel_inventory()
                            if l_inv and l_inv.valid then
                                table.insert(train_groups[t_id].burners, l_inv)
                            end
                        elseif carriage.name == "tender-wagon" then
                            table.insert(train_groups[t_id].tenders, carriage)
                        end

                        local c_pair = storage.paired_wagons[carriage.unit_number]
                        if c_pair and c_pair.slave and c_pair.slave.valid then
                            local s_fuel = c_pair.slave.get_fuel_inventory() or (c_pair.slave.burner and c_pair.slave.burner.inventory)
                            if s_fuel and s_fuel.valid then
                                table.insert(train_groups[t_id].burners, s_fuel)
                            end

                            if c_pair.type ~= "tender-wagon" then
                                table.insert(train_groups[t_id].production_pairs, c_pair)
                            end
                        end
                    end
                end
            end
        end
    end

    for _, group in pairs(train_groups) do
        connect_train_power(group.train)

        for _, tender in ipairs(group.tenders) do
            local master_inv = tender.get_inventory(defines.inventory.cargo_wagon)
            local pair = storage.paired_wagons[tender.unit_number]
            local slave_inv = pair and pair.slave and pair.slave.valid and pair.slave.get_inventory(defines.inventory.chest)

            local sources = {}
            if master_inv and master_inv.valid and not master_inv.is_empty() then table.insert(sources, master_inv) end
            if slave_inv and slave_inv.valid and not slave_inv.is_empty() then table.insert(sources, slave_inv) end

            for _, t_inv in ipairs(sources) do
                for _, b_inv in ipairs(group.burners) do
                    if b_inv and b_inv.valid then
                        for item_name, _ in pairs(FUEL_VALUES) do
                            if t_inv.get_item_count(item_name) > 0 and b_inv.can_insert({name = item_name, count = 1}) then
                                local inserted = b_inv.insert({name = item_name, count = t_inv.get_item_count(item_name)})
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

        for _, pair in ipairs(group.production_pairs) do
            local slave = pair.slave
            local p_type = pair.type

            if slave and slave.valid then
                if p_type == "refinery-wagon" or p_type == "chemical-wagon" or p_type == "assembler-wagon" then
                    sync_fluids(slave, group.fluid_wagons)
                end

                pull_recipe_inputs_from_cargo_wagons(slave, group.cargo_wagons)
                push_outputs_to_cargo_wagons(slave, group.cargo_wagons)
            end
        end
    end
end)