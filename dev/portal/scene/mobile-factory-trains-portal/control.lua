-- Development only: a picture of every wagon at work, for the description on the mod portal, and one of three trains with all of them, for the gallery.
-- dev/shoot.ps1 -Scene dev/portal/scene/mobile-factory-trains-portal -Ticks 1300 -Zoom 2
local options = require("options")
local D = defines.direction
local CELL, COLUMNS = 22, 5 -- farther apart than a substation connects, so every wagon has its own power network
local VIEWS = {east = {D.east, 2, 0, {9, 5.5}}}
local TRAINS_AT, TRAIN_GAP, TRAINS_SIZE = {101, 1}, 8, {60, 30}
local TRAINS = {
    {"locomotive", "tender-wagon", "power-plant-wagon", "burner-wagon", "refinery-wagon", "chemical-wagon", "lab-wagon", "defense-wagon"},
    {"locomotive", "reactor-wagon", "beacon-wagon", "centrifuge-wagon", "assembler-wagon-1", "assembler-wagon-2", "assembler-wagon", "furnace-wagon"},
    {"locomotive", "accumulator-wagon", "roboport-wagon", "radar-wagon", "mining-wagon", "cargo-wagon", "pumpjack-wagon", "fluid-wagon"}
}
local SHOTS = {1200, 1230}
local PACKS = {"automation-science-pack", "logistic-science-pack", "chemical-science-pack"}

local WAGONS = {
    {"tender-wagon", cargo = {coal = 1000}},
    {"power-plant-wagon", fuel = "coal", load = 1e6},
    {"reactor-wagon", fuel = "uranium-fuel-cell", load = 10e6},
    {"accumulator-wagon"},
    {"burner-wagon", fuel = "coal", recipe = "copper-plate", items = {["copper-ore"] = 50}},
    {"furnace-wagon", recipe = "iron-plate", items = {["iron-ore"] = 50}},
    {"assembler-wagon-1", recipe = "iron-gear-wheel", items = {["iron-plate"] = 50}},
    {"assembler-wagon-2", recipe = "iron-gear-wheel", items = {["iron-plate"] = 50}},
    {"assembler-wagon", recipe = "iron-gear-wheel", items = {["iron-plate"] = 50}},
    {"refinery-wagon", recipe = "basic-oil-processing", fluid = "crude-oil"},
    {"chemical-wagon", recipe = "plastic-bar", items = {coal = 20}, fluid = "petroleum-gas"},
    {"centrifuge-wagon", recipe = "uranium-processing", items = {["uranium-ore"] = 50}},
    {"beacon-wagon", modules = "speed-module-3"},
    {"mining-wagon", resource = "iron-ore", cargo = {["iron-ore"] = 150}},
    {"pumpjack-wagon", resource = "crude-oil"},
    {"lab-wagon", science = true},
    {"roboport-wagon", cargo = {["construction-robot"] = 50}},
    {"defense-wagon"},
    {"radar-wagon"}
}

local SETUPS = {}
for i, setup in ipairs(WAGONS) do SETUPS[setup[1]] = i end

local function machine_of(wagon)
    return wagon.surface.find_entities_filtered{name = wagon.name .. "-slave", position = wagon.position, radius = 3}[1]
end

local function add_resource(surface, setup, x, y)
    for dx = -1, 1 do
        if setup.resource and (dx == 0 or setup.resource ~= "crude-oil") then
            surface.create_entity{name = setup.resource, position = {x + dx, y}, amount = 1000000}
        end
    end
end

-- Three trains that live on their own power, one above the other
local function add_trains(surface)
    for i, names in ipairs(TRAINS) do
        local y = TRAINS_AT[2] + (i - 2) * TRAIN_GAP
        for x = -36, 36, 2 do surface.create_entity{name = "straight-rail", position = {TRAINS_AT[1] + x, y}, direction = D.east, force = "player"} end
        local last
        for k, name in ipairs(names) do
            local x = TRAINS_AT[1] + (#names + 1) * 3.5 - 7 * k
            local setup = SETUPS[name] and WAGONS[SETUPS[name]] or {}
            add_resource(surface, setup, x, y)
            local wagon = surface.create_entity{name = name, position = {x, y}, direction = D.east, force = "player", raise_built = true}
            if not wagon then log("SHOT FAIL no " .. name .. " in a train") return end
            for item, count in pairs(setup.cargo or {}) do wagon.insert{name = item, count = count} end
            if setup[1] then storage.wagons[#storage.wagons + 1] = {wagon = wagon, view = "train", setup = SETUPS[name]} end
            last = wagon
        end
        if #last.train.carriages ~= #names then log("SHOT FAIL train " .. i .. " has " .. #last.train.carriages .. " carriages") end
    end
end

local function start_research(force)
    for _, technology in pairs(force.technologies) do
        local needs = technology.research_unit_ingredients
        if technology.enabled and not technology.researched and #needs == 3 and not technology.prototype.research_trigger and needs[3].name == PACKS[3] then
            local function before(t)
                for _, p in pairs(t.prerequisites) do
                    if not p.researched then before(p) p.researched = true end
                end
            end
            before(technology)
            force.research_queue = {technology}
            if force.current_research then return end
        end
    end
    log("SHOT FAIL no research")
end

script.on_init(function()
    local surface = game.create_surface("portal", {width = 320, height = 160, seed = 7})
    surface.request_to_generate_chunks({0, 0}, 6)
    surface.force_generate_chunk_requests()
    surface.always_day = true
    for _, entity in pairs(surface.find_entities()) do if entity.valid then entity.destroy() end end
    local tiles = {}
    for x = -160, 159 do for y = -80, 79 do tiles[#tiles + 1] = {name = "sand-1", position = {x, y}} end end
    surface.set_tiles(tiles)
    surface.destroy_decoratives{}
    surface.regenerate_decorative()
    local force = game.forces.player
    force.enable_all_recipes()
    start_research(force)

    storage.surface, storage.wagons = surface, {}
    local block = 0
    for view, track in pairs(VIEWS) do
        for i, setup in ipairs(WAGONS) do
            local name = setup[1]
            local x = (i - 1) % COLUMNS * CELL - 143 + block * (COLUMNS * CELL + CELL)
            local y = math.floor((i - 1) / COLUMNS) * CELL - 33
            if y % 2 == 0 then y = y + 1 end
            local function put(entity, px, py, direction)
                return surface.create_entity{name = entity, position = {px, py}, direction = direction, force = "player"}
            end
            for k = -4, 4 do put("straight-rail", x + track[2] * k, y + track[3] * k, track[1]) end
            add_resource(surface, setup, x, y)
            local wagon = surface.create_entity{name = name, position = {x, y}, direction = track[1], force = "player", raise_built = true}
            if not wagon then
                log("SHOT FAIL no " .. name)
            else
                for item, count in pairs(setup.cargo or {}) do wagon.insert{name = item, count = count} end
                storage.wagons[#storage.wagons + 1] = {wagon = wagon, view = view, setup = i}
            end
            put("substation", x + 2, y + 8)
            local power = put("electric-energy-interface", x + 6, y + 8)
            if setup.load then
                power.power_production, power.power_usage, power.electric_buffer_size = 0, setup.load / 60, setup.load
            else
                power.power_production, power.electric_buffer_size, power.energy = 1e6, 1e8, 1e8
            end
        end
        block = block + 1
    end
    add_trains(surface)
end)

-- Everything a machine needs, and room for what it makes
local function feed(record)
    local setup, machine = WAGONS[record.setup], machine_of(record.wagon)
    if not machine then log("SHOT FAIL no machine in " .. setup[1]) return end
    if setup.recipe then
        if not machine.get_recipe() then machine.set_recipe(setup.recipe) end
        machine.get_output_inventory().clear()
        if setup.fluid then
            machine.clear_fluid_inside()
            machine.insert_fluid{name = setup.fluid, amount = 1000}
        end
    end
    if setup.resource == "crude-oil" then machine.clear_fluid_inside() end
    if machine.type == "accumulator" then machine.energy = machine.electric_buffer_size * 0.7 end
    for item, count in pairs(setup.items or {}) do machine.insert{name = item, count = count} end
    if setup.fuel then machine.get_fuel_inventory().insert{name = setup.fuel, count = 5} end
    if setup.modules then machine.get_inventory(defines.inventory.beacon_modules).insert{name = setup.modules, count = 2} end
    if setup.science then
        for _, pack in pairs(PACKS) do machine.insert{name = pack, count = 20} end
    end
end

script.on_event(defines.events.on_tick, function(event)
    local tick = event.tick
    if tick % 60 == 0 then
        for _, record in pairs(storage.wagons) do feed(record) end
        -- The lights of the lab shine only near a player
        for _, player in pairs(game.connected_players) do
            if player.surface ~= storage.surface then
                if player.controller_type == defines.controllers.cutscene then player.exit_cutscene() end
                player.set_controller{type = defines.controllers.spectator}
                player.teleport({-11, 60}, storage.surface)
            end
        end
    end
    if tick == SHOTS[1] - 1 then
        for _, record in pairs(storage.wagons) do
            local status = machine_of(record.wagon).status
            for key, value in pairs(defines.entity_status) do
                if value == status then log("SHOT INFO " .. record.wagon.name .. " " .. record.view .. " " .. key) end
            end
        end
    end
    for i, shot in ipairs(SHOTS) do
        if tick == shot then
            game.take_screenshot{surface = storage.surface, position = TRAINS_AT, zoom = options.zoom, path = "trains-" .. i .. ".png",
                resolution = {TRAINS_SIZE[1] * 32 * options.zoom, TRAINS_SIZE[2] * 32 * options.zoom}, show_entity_info = false, force_render = true, daytime = 0}
            for _, record in pairs(storage.wagons) do
                local size, position = VIEWS[record.view] and VIEWS[record.view][4], record.wagon.position
                if size then game.take_screenshot{surface = storage.surface, position = {position.x, position.y - 0.7}, zoom = options.zoom,
                    path = record.view .. "-" .. record.wagon.name .. "-" .. i .. ".png",
                    resolution = {size[1] * 32 * options.zoom, size[2] * 32 * options.zoom}, show_entity_info = false, force_render = true, daytime = 0} end
            end
            game.set_wait_for_screenshots_to_finish()
        end
    end
    if tick == SHOTS[#SHOTS] + 20 then log("SHOT DONE") end
end)
