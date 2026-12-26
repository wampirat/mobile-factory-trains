-- Development-only test. Run it through dev/test.ps1.
local TRAIN = {
    "locomotive", "tender-wagon", "power-plant-wagon", "power-plant-wagon", "power-plant-wagon",
    "burner-wagon", "furnace-wagon", "assembler-wagon", "lab-wagon", "refinery-wagon", "chemical-wagon",
    "radar-wagon", "defense-wagon", "mining-wagon", "pumpjack-wagon",
    "cargo-wagon", "cargo-wagon", "fluid-wagon", "fluid-wagon", "assembler-wagon-1", "assembler-wagon-2", "reactor-wagon",
    "centrifuge-wagon", "beacon-wagon", "accumulator-wagon", "roboport-wagon"
}
local CRUDE = 10000
local X, TOP = 1, -60

local function check(name, ok, detail)
    log("SMOKE " .. (ok and "PASS " or "FAIL ") .. name .. (detail ~= nil and (" [" .. tostring(detail) .. "]") or ""))
end

local function slave_of(master)
    if not prototypes.entity[master.name .. "-slave"] then return end
    return master.surface.find_entities_filtered{name = master.name .. "-slave", position = master.position, radius = 2}[1]
end

local function wagon(name) return storage.wagons[name][1] end

local function cargo_count(item)
    local n = 0
    for _, w in pairs(storage.wagons["cargo-wagon"]) do n = n + w.get_inventory(defines.inventory.cargo_wagon).get_item_count(item) end
    return n
end

local function fluid_count(fluid)
    local n = 0
    for _, w in pairs(storage.wagons["fluid-wagon"]) do n = n + w.get_fluid_count(fluid) end
    return n
end

local function build(surface, name, position, direction)
    local e = surface.create_entity{name = name, position = position, direction = direction, force = "player", raise_built = true}
    if not e then check("place " .. name, false) return end
    storage.wagons[name] = storage.wagons[name] or {}
    table.insert(storage.wagons[name], e)
    return e
end

local function setup()
    local force = game.forces.player
    local surface = game.create_surface("smoke", {width = 400, height = 400, default_enable_all_autoplace_controls = false,
        autoplace_settings = {entity = {treat_missing_as_default = false}, decorative = {treat_missing_as_default = false}}})
    surface.request_to_generate_chunks({0, 0}, 7)
    surface.force_generate_chunk_requests()
    local tiles = {}
    for x = -60, 60 do for y = -190, 190 do tiles[#tiles + 1] = {name = "lab-dark-1", position = {x, y}} end end
    surface.set_tiles(tiles)
    for _, e in pairs(surface.find_entities_filtered{area = {{-60, -190}, {60, 190}}}) do e.destroy() end
    for y = -179, 179, 2 do surface.create_entity{name = "straight-rail", position = {X, y}, direction = defines.direction.north, force = force} end
    for x = 11, 59, 2 do surface.create_entity{name = "straight-rail", position = {x, 1}, direction = defines.direction.east, force = force} end

    -- Ore along the whole move (about 40 tiles north), oil at both ends of it
    local function resource(name, y, amount) surface.create_entity{name = name, position = {X, y}, amount = amount} end
    local mine_y, pump_y = TOP + 13 * 7, TOP + 14 * 7
    for dy = -45, 5 do resource("stone", mine_y + dy, 10000) end
    resource("crude-oil", pump_y, 3000000)
    resource("crude-oil", pump_y - 40, 3000000)

    storage.wagons = {}
    storage.long = {}
    for i, name in ipairs(TRAIN) do
        storage.long[i] = build(surface, name, {X, TOP + (i - 1) * 7}, defines.direction.north)
    end
    check("one train", #storage.long[1].train.carriages == #TRAIN, #storage.long[1].train.carriages)

    -- Second, east-facing train on its own line. Kept out of storage.wagons lookups by using the last index.
    storage.side_loco = surface.create_entity{name = "locomotive", position = {28, 1}, direction = defines.direction.east, force = force, raise_built = true}
    storage.side_wagon = surface.create_entity{name = "chemical-wagon", position = {21, 1}, direction = defines.direction.east, force = force, raise_built = true}

    for name in pairs(storage.wagons) do
        if name ~= "locomotive" and name ~= "cargo-wagon" and name ~= "fluid-wagon" then
            check("slave of " .. name, slave_of(wagon(name)) ~= nil)
        end
    end
    for name, item in pairs(prototypes.item) do
        if name == "rail" or prototypes.entity[name .. "-slave"] then
            check(name .. " in the railway tab", item.group.name == "mobile-factory-trains-railway" and not item.order:find("^z"), item.group.name .. " " .. item.order)
        end
    end

    wagon("tender-wagon").insert{name = "coal", count = 1000}
    local cargo = wagon("cargo-wagon")
    for item, count in pairs{["copper-ore"] = 200, ["iron-ore"] = 200, ["iron-plate"] = 100, ["coal"] = 100, ["automation-science-pack"] = 50} do
        cargo.insert{name = item, count = count}
    end
    wagon("fluid-wagon").insert_fluid{name = "crude-oil", amount = CRUDE}

    for _, t in pairs{"oil-processing", "plastics", "automation-science-pack"} do force.technologies[t].researched = true end
    for _, r in pairs{"basic-oil-processing", "plastic-bar"} do force.recipes[r].enabled = true end
    slave_of(wagon("mining-wagon")).insert{name = "speed-module", count = 2}
    slave_of(wagon("burner-wagon")).set_recipe("copper-plate")
    slave_of(wagon("furnace-wagon")).set_recipe("iron-plate")
    slave_of(wagon("assembler-wagon")).set_recipe("iron-gear-wheel")
    slave_of(wagon("radar-wagon")).get_control_behavior().universe_channel = {type = "virtual", name = "signal-A"} -- so that somebody reads the signals

    for name, t in pairs(force.technologies) do
        local ing = t.research_unit_ingredients
        local ready = t.enabled and not t.researched and #ing == 1 and ing[1].name == "automation-science-pack"
        for _, pre in pairs(t.prerequisites) do ready = ready and pre.researched end
        if ready and force.add_research(name) then storage.tech = name break end
    end

    local d = wagon("defense-wagon").position
    storage.biter = surface.create_entity{name = "small-biter", position = {d.x + 10, d.y}, force = "enemy"}
end

local function report_status()
    for i, name in ipairs(TRAIN) do
        local s = slave_of(storage.long[i])
        if s then
            local status
            for k, v in pairs(defines.entity_status) do if v == s.status then status = k end end
            local t = s.type == "mining-drill" and s.mining_target
            log("SMOKE INFO " .. name .. " at y=" .. s.position.y .. ": " .. tostring(status) .. (t and (", mining " .. t.name .. " at y=" .. t.position.y) or ""))
        end
    end
end

local steps = {
    [1] = setup,
    [300] = function()
        check("pumpjack fills fluid wagon", fluid_count("crude-oil") > CRUDE, fluid_count("crude-oil"))
        slave_of(wagon("refinery-wagon")).set_recipe("basic-oil-processing")
        slave_of(wagon("chemical-wagon")).set_recipe("plastic-bar")
    end,
    [1500] = function()
        report_status()
        for label, item in pairs{["burner smelting"] = "copper-plate", ["assembler"] = "iron-gear-wheel", ["mining"] = "stone", ["chemical plant"] = "plastic-bar"} do
            check(label .. " output in cargo wagon", cargo_count(item) > 0, cargo_count(item))
        end
        local f = slave_of(wagon("furnace-wagon"))
        check("electric smelting", f.products_finished > 0, f.products_finished)
        local refinery = slave_of(wagon("refinery-wagon"))
        check("refinery", refinery.products_finished > 0, refinery.products_finished)
        check("locomotive refuelled", not storage.long[1].get_fuel_inventory().is_empty())
        check("power plant refuelled", not slave_of(wagon("power-plant-wagon")).get_fuel_inventory().is_empty())
        local force = game.forces.player
        check("lab research", storage.tech and (force.technologies[storage.tech].researched or force.research_progress > 0), storage.tech)
        check("laser killed biter", not storage.biter.valid)
        local radar = slave_of(wagon("radar-wagon"))
        check("radar powered", radar.energy > 0, radar.energy)
        local cb = wagon("cargo-wagon").surface.find_entities_filtered{name = "train-combinator-slave", position = wagon("cargo-wagon").position, radius = 2}[1]
        check("combinator reports cargo", cb and #cb.get_control_behavior().get_section(1).filters > 0)
        check("burner wagon has no module slots", #(slave_of(wagon("burner-wagon")).get_module_inventory() or {}) == 0)
    end,
    [1701] = function()
        check("train moved", storage.long[1].position.y < TOP - 20, storage.long[1].position.y)
        -- On the way the machines are on the parking
        check("machines parked", not slave_of(wagon("refinery-wagon")))
        storage.long[1].train.speed = 0
    end,
    [1703] = function()
        local worst, missing = 0, 0
        for i = 2, #storage.long do
            local w = storage.long[i]
            if TRAIN[i] ~= "cargo-wagon" and TRAIN[i] ~= "fluid-wagon" then
                local s = slave_of(w)
                if s then worst = math.max(worst, math.abs(s.position.y - w.position.y)) else missing = missing + 1 end
            end
        end
        check("slaves follow train", missing == 0 and worst < 1.5, "missing " .. missing .. ", max offset " .. worst)
        local side = slave_of(storage.side_wagon)
        check("slave faces east", side and side.direction == defines.direction.east, side and side.direction)
        slave_of(wagon("refinery-wagon")).set_recipe(nil)
        storage.before = {stone = cargo_count("stone"), crude = fluid_count("crude-oil")}
        storage.gone = {surface = storage.side_wagon.surface, position = storage.side_wagon.position}
        storage.side_wagon.destroy{raise_destroy = true}
    end,
    [1707] = function()
        local left = storage.gone.surface.count_entities_filtered{
            name = {"chemical-wagon-slave", "train-power-pole-slave", "train-combinator-slave"}, position = storage.gone.position, radius = 3}
        check("slaves removed with wagon", left == 0, left)
    end,
    [2300] = function()
        report_status()
        local target = slave_of(wagon("mining-wagon")).mining_target
        check("drill mines ore at its new position", target and math.abs(target.position.y - wagon("mining-wagon").position.y) <= 3)
        local modules = slave_of(wagon("mining-wagon")).get_module_inventory().get_item_count("speed-module")
        check("drill keeps its modules", modules == 2, modules)
        check("mining after move", cargo_count("stone") > storage.before.stone, storage.before.stone .. " -> " .. cargo_count("stone"))
        check("pumpjack after move", fluid_count("crude-oil") > storage.before.crude, storage.before.crude .. " -> " .. fluid_count("crude-oil"))
        log("SMOKE DONE")
    end
}

script.on_event(defines.events.on_tick, function()
    storage.t = (storage.t or 0) + 1
    if storage.t > 1500 and storage.t <= 1700 then
        for _, loco in pairs{storage.long[1], storage.side_loco} do
            if storage.t <= 1560 or loco ~= storage.side_loco then
                loco.train.manual_mode = true
                loco.train.speed = 0.2
            end
        end
    end
    if steps[storage.t] then steps[storage.t]() end
end)
