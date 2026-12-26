-- Development only: pictures of the Space Age wagons at work for their page on the mod portal and for the thumbnails.
-- dev/shoot.ps1 -SpaceAge -Scene dev/portal/space-age/scene/mobile-factory-trains-space-age-portal -Ticks 260 -Zoom 2
local options = require("options")
local feed = require("feed")
local D = defines.direction
-- Trains from the front to the back: {ground, at, direction, step between rails, carriages}
local TRAINS = {
    making = {tile = "volcanic-cracks-warm", at = {1, 1}, direction = D.east, step = {2, 0}, names = {"locomotive", "foundry-wagon", "electromagnetic-wagon", "cryogenic-wagon", "fluid-wagon"}},
    science = {tile = "grass-3", at = {1, 41}, direction = D.east, step = {2, 0}, names = {"locomotive", "biolab-wagon", "biochamber-wagon", "agricultural-wagon", "cargo-wagon"}},
    power = {tile = "fulgoran-dust", at = {1, 81}, direction = D.east, step = {2, 0}, names = {"locomotive", "fusion-wagon", "lightning-wagon", "heating-tower-wagon", "accumulator-wagon"}},
    thumb = {tile = "volcanic-cracks-warm", at = {1, 121}, direction = D.southeast, step = {2, 2}, names = {"foundry-wagon", "fusion-wagon", "electromagnetic-wagon"}},
    mining = {tile = "volcanic-soil-light", at = {1, 161}, direction = D.southeast, step = {2, 2}, names = {"locomotive", "big-mining-wagon", "cargo-wagon"}}
}
local SHOTS = {} -- pictures of several moments, to pick from
for tick = 200, 240, 10 do SHOTS[tick] = true end

script.on_init(function()
    local surface = game.create_surface("portal", {width = 140, height = 460, seed = 7, default_enable_all_autoplace_controls = false,
        autoplace_settings = {entity = {treat_missing_as_default = false}}})
    surface.request_to_generate_chunks({0, 90}, 6)
    surface.force_generate_chunk_requests()
    surface.always_day = true
    for _, entity in pairs(surface.find_entities()) do if entity.valid then entity.destroy() end end
    game.forces.player.research_all_technologies()
    storage.surface, storage.wagons = surface, {}
    for view, train in pairs(TRAINS) do
        local at, step, last = train.at, train.step, nil
        local tiles = {}
        for x = -60, 60 do for y = at[2] - 20, at[2] + 19 do tiles[#tiles + 1] = {name = train.tile, position = {x, y}} end end
        surface.set_tiles(tiles)
        for k = step[2] == 0 and -14 or -9, step[2] == 0 and 14 or 9 do
            surface.create_entity{name = "straight-rail", position = {at[1] + step[1] * k, at[2] + step[2] * k}, direction = train.direction, force = "player"}
        end
        local length = math.sqrt(step[1] ^ 2 + step[2] ^ 2)
        for i, name in ipairs(train.names) do
            local along = ((#train.names + 1) / 2 - i) * 7 / length
            local position = {at[1] + step[1] * along, at[2] + step[2] * along}
            if name == "big-mining-wagon" then
                for dx = -5, 5 do for dy = -5, 5 do surface.create_entity{name = "tungsten-ore", position = {position[1] + dx, position[2] + dy}, amount = 3000 + 137 * ((dx * 7 + dy * 3) % 11)} end end
            end
            last = surface.create_entity{name = name, position = position, direction = train.direction, force = "player", raise_built = true}
            if not last then log("SHOT FAIL no " .. name) return end
            storage.wagons[#storage.wagons + 1] = {view = view, wagon = last}
        end
        if #last.train.carriages ~= #train.names then log("SHOT FAIL " .. view .. " has " .. #last.train.carriages .. " carriages") end
        -- Out of the pictures: power for the machines and work for the generators
        local source = surface.create_entity{name = "electric-energy-interface", position = {40, at[2] + 14}, force = "player"}
        source.electric_buffer_size = 1e9
        if view == "power" then source.power_production, source.power_usage, source.energy = 0, 1e6, 0 else source.power_production, source.energy = 1e7, 1e9 end
        for x = -26, 40, 11 do surface.create_entity{name = "substation", position = {x, at[2] + 9}, force = "player"} end
    end
end)

local function hidden(wagon)
    local name = wagon.name .. "-slave"
    return prototypes.entity[name] and wagon.surface.find_entities_filtered{name = name, position = wagon.position, radius = 3}[1]
end

script.on_event(defines.events.on_tick, function(event)
    local tick, surface = event.tick, storage.surface
    if tick >= 30 then
        for _, w in pairs(storage.wagons) do
            local machine = hidden(w.wagon)
            if machine and tick % 60 == 30 then feed(w.wagon, machine) end
            if machine then feed.keep(w.wagon, machine, 5e4) end
        end
    end
    if SHOTS[tick] then
        local function shot(name, position, size, daytime)
            game.take_screenshot{surface = surface, position = position, zoom = options.zoom, path = name .. "-" .. tick .. ".png", daytime = daytime or 0,
                resolution = {size[1] * 32 * options.zoom, size[2] * 32 * options.zoom}, show_entity_info = false, force_render = true}
        end
        for _, view in pairs({"making", "science", "power"}) do shot(view, {1, TRAINS[view].at[2] - 1}, {38, 9}) end
        shot("night", {1, 80}, {38, 9}, 0.5)
        shot("mining", {1, 160}, {24, 15})
        for _, w in pairs(storage.wagons) do
            -- The middle of the picture of a wagon that points southeast is 0.72 tiles above its position
            local at = w.wagon.draw_data.position
            if w.view == "thumb" and w.wagon.name == "fusion-wagon" then shot("thumb", {at.x, at.y - 0.72}, {9, 9}) end
        end
        game.set_wait_for_screenshots_to_finish()
    elseif tick == 250 then
        for _, w in pairs(storage.wagons) do
            local machine = hidden(w.wagon)
            for name, value in pairs(defines.entity_status) do
                if machine and machine.status == value then log("SHOT INFO " .. w.view .. " " .. w.wagon.name .. " " .. name) end
            end
        end
        log("SHOT DONE")
    end
end)
