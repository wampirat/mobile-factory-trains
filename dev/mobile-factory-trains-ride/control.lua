-- Development-only scene: a working wagon drives up a ramp to the north, east, south and west. Run it with
-- dev/shoot.ps1 -Elevated -Wagon <wagon> -Scene dev/mobile-factory-trains-ride -Ticks 330
-- Pictures: <n|e|s|w>-<tick>.png, one every EVERY ticks. Every second track has the wagon the other way round.
local options = require("options")
local D = defines.direction
local TRACKS = {{"n", D.north, 0, -1}, {"e", D.east, 1, 0}, {"s", D.south, 0, 1}, {"w", D.west, -1, 0}}
local CELL, START, FIRST, LAST, EVERY, SPEED = 48, 14, 120, 280, 2, 0.18

local function feed(wagon, machine)
    local name = wagon.name
    if name == "mining-wagon" then wagon.insert{name = "iron-ore", count = 170}
    elseif name == "refinery-wagon" then machine.set_recipe("basic-oil-processing") machine.insert_fluid{name = "crude-oil", amount = 1000}
    elseif name == "chemical-wagon" then
        machine.set_recipe("plastic-bar") machine.insert{name = "coal", count = 50} machine.insert_fluid{name = "petroleum-gas", amount = 1000}
    elseif name == "furnace-wagon" then machine.set_recipe("iron-plate") machine.insert{name = "iron-ore", count = 100}
    elseif name == "burner-wagon" then machine.set_recipe("copper-plate") machine.insert{name = "coal", count = 20} machine.insert{name = "copper-ore", count = 100}
    elseif name:find("assembler", 1, true) then machine.set_recipe("iron-gear-wheel") machine.insert{name = "iron-plate", count = 200}
    elseif name == "power-plant-wagon" then machine.insert{name = "coal", count = 50}
    elseif name == "reactor-wagon" then machine.insert{name = "uranium-fuel-cell", count = 5}
    elseif name == "centrifuge-wagon" then machine.set_recipe("uranium-processing") machine.insert{name = "uranium-ore", count = 100}
    elseif name == "beacon-wagon" then machine.insert{name = "speed-module-3", count = 1} machine.insert{name = "efficiency-module-2", count = 1}
    elseif name == "recycler-wagon" then wagon.insert{name = "rocket-silo", count = 10}
    elseif name == "roboport-wagon" then wagon.insert{name = "construction-robot", count = 10}
    elseif name == "accumulator-wagon" then machine.energy = 6e7
    elseif name == "tender-wagon" then -- three kinds, one in each bin
        for item, count in pairs({["coal"] = 700, ["solid-fuel"] = 500, ["rocket-fuel"] = 100}) do wagon.insert{name = item, count = count} end
    elseif name == "lab-wagon" then
        local force = wagon.force
        if not force.current_research then
            force.technologies["utility-science-pack"].researched = false
            force.add_research("utility-science-pack")
        end
        for _, pack in pairs(force.current_research.research_unit_ingredients) do machine.insert{name = pack.name, count = 50} end
    end
end

script.on_init(function()
    local name = next(options.wagons)
    local surface = game.create_surface("ride", {width = 4 * CELL + 64, height = CELL + 64, default_enable_all_autoplace_controls = false,
        autoplace_settings = {entity = {treat_missing_as_default = false}, decorative = {treat_missing_as_default = false}}})
    surface.request_to_generate_chunks({0, 0}, 5) surface.force_generate_chunk_requests()
    surface.always_day = true
    local tiles = {}
    for x = -2 * CELL - 20, 2 * CELL + 20 do for y = -CELL, CELL do tiles[#tiles + 1] = {name = "dirt-4", position = {x, y}} end end
    surface.set_tiles(tiles)
    for _, e in pairs(surface.find_entities()) do e.destroy() end
    for _, technology in pairs(game.forces.player.technologies) do technology.researched = true end
    storage.surface, storage.rides = surface, {}
    for i, track in ipairs(TRACKS) do
        local key, direction, vx, vy = table.unpack(track)
        local cx, cy = (i - 2.5) * CELL + math.abs(vy), math.abs(vx)
        local function put(entity, along, side, dir)
            local e = surface.create_entity{name = entity, position = {cx + vx * along + vy * side, cy + vy * along + vx * side}, direction = dir or 0, force = "player"}
            if not e then log("SHOT FAIL " .. entity .. " on track " .. key) end
            return e
        end
        put("rail-ramp", 0, 0, direction)
        for k = 9, 21, 2 do put("straight-rail", -k, 0, direction % 8) put("elevated-straight-rail", k, 0, direction % 8) end
        put("rail-support", 18, 0, direction % 8)
        local resource = name == "mining-wagon" and "iron-ore" or name == "pumpjack-wagon" and "crude-oil"
        for k = -20, 20 do for side = -1, 1 do
            if resource then surface.create_entity{name = resource, position = {cx + vx * k + vy * side, cy + vy * k + vx * side}, amount = 1000000} end
        end end
        for k = -16, 16, 16 do put("substation", k, 6) end
        local power = put("electric-energy-interface", 8, 6)
        power.electric_buffer_size = 1e8
        if name == "power-plant-wagon" or name == "reactor-wagon" then power.power_production, power.power_usage, power.energy = 0, 1e6, 0
        else power.power_production, power.energy = 1e6, 1e8 end
        local wagon = surface.create_entity{name = name, position = {cx - vx * START, cy - vy * START}, direction = (direction + i % 2 * 8) % 16, force = "player", raise_built = true}
        if wagon then storage.rides[#storage.rides + 1] = {key = key, wagon = wagon, up = i % 2 == 0 and 1 or -1, x = cx, y = cy} else log("SHOT FAIL no wagon on track " .. key) end
    end
end)

script.on_event(defines.events.on_tick, function(event)
    local tick = event.tick
    -- The lab wagon shines only near a player
    if tick == 10 then for _, player in pairs(game.connected_players) do
        player.set_controller{type = defines.controllers.god}
        if not player.teleport({0, 30}, storage.surface) then log("SHOT FAIL the player stays away") end
    end end
    for _, ride in pairs(storage.rides) do
        local wagon = ride.wagon
        if tick == 30 then
            local machine = wagon.surface.find_entities_filtered{name = wagon.name .. "-slave", position = wagon.position, radius = 3}[1]
            if machine then feed(wagon, machine) else log("SHOT FAIL no machine on track " .. ride.key) end
        end
        if tick > 30 and wagon.name == "accumulator-wagon" then -- charges on two tracks and gives power on the others
            local machine = wagon.surface.find_entities_filtered{name = "accumulator-wagon-slave", position = wagon.position, radius = 3}[1]
            machine.energy = machine.energy + ((ride.key == "n" or ride.key == "e") and 5e4 or -5e4)
        end
        if tick >= FIRST and tick <= LAST then
            wagon.train.manual_mode = true
            wagon.train.speed = SPEED * ride.up
            if tick % EVERY == 0 then
                game.take_screenshot{surface = wagon.surface, position = {ride.x, ride.y - 1.5}, zoom = options.zoom, path = string.format("%s-%03d.png", ride.key, tick),
                    resolution = (ride.key == "n" or ride.key == "s") and {320 * options.zoom, 1100 * options.zoom} or {1100 * options.zoom, 400 * options.zoom},
                    show_entity_info = false, force_render = true, daytime = 0}
            end
            if tick % 40 == 0 then
                local machine = wagon.surface.find_entities_filtered{type = {"mining-drill", "assembling-machine", "furnace", "lab", "generator", "burner-generator", "radar", "reactor", "boiler"}, position = wagon.draw_data.position, radius = 3}[1]
                local status = "?"
                for key, value in pairs(defines.entity_status) do if machine and machine.status == value then status = key end end
                log(string.format("SHOT INFO %s tick %d slope %.3f height %.2f %s", ride.key, tick, wagon.draw_data.slope, wagon.draw_data.height, status))
            end
        end
    end
    if tick == LAST + 5 then game.set_wait_for_screenshots_to_finish() elseif tick == LAST + 30 then log("SHOT DONE") end
end)
