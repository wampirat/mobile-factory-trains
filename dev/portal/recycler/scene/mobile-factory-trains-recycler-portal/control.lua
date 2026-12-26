-- Development only: pictures of the recycler wagon at work for its page on the mod portal and for the thumbnails.
-- dev/shoot.ps1 -Scene dev/portal/recycler/scene/mobile-factory-trains-recycler-portal -Ticks 420 -Zoom 2
local options = require("options")
local D = defines.direction
-- Trains from the front to the back; every one makes its own power. {at, direction, step between rails, carriages}
local TRAINS = {
    train = {at = {1, 1}, direction = D.east, step = {2, 0}, names = {"locomotive", "tender-wagon", "power-plant-wagon", "recycler-wagon", "cargo-wagon"}},
    diagonal = {at = {1, 41}, direction = D.southeast, step = {2, 2}, names = {"locomotive", "power-plant-wagon", "recycler-wagon", "cargo-wagon"}}
}
local SHOTS = {} -- pictures of several moments, to pick from
for tick = 300, 380, 10 do SHOTS[tick] = true end

script.on_init(function()
    local surface = game.create_surface("portal", {width = 200, height = 200, seed = 7})
    surface.request_to_generate_chunks({0, 20}, 4)
    surface.force_generate_chunk_requests()
    surface.always_day = true
    for _, entity in pairs(surface.find_entities()) do if entity.valid then entity.destroy() end end
    local tiles = {}
    for x = -100, 99 do for y = -100, 99 do tiles[#tiles + 1] = {name = "sand-1", position = {x, y}} end end
    surface.set_tiles(tiles)
    surface.destroy_decoratives{}
    surface.regenerate_decorative()
    surface.destroy_decoratives{area = {{-30, -10}, {30, 10}}}
    game.forces.player.enable_all_recipes()

    storage.surface, storage.wagons = surface, {}
    for view, train in pairs(TRAINS) do
        local at, step, last = train.at, train.step, nil
        for k = -14, 14 do
            surface.create_entity{name = "straight-rail", position = {at[1] + step[1] * k, at[2] + step[2] * k}, direction = train.direction, force = "player"}
        end
        local length = math.sqrt(step[1] ^ 2 + step[2] ^ 2)
        for i, name in ipairs(train.names) do
            local along = ((#train.names + 1) / 2 - i) * 7 / length
            last = surface.create_entity{name = name, position = {at[1] + step[1] * along, at[2] + step[2] * along}, direction = train.direction, force = "player", raise_built = true}
            if not last then log("SHOT FAIL no " .. name) return end
            if name == "tender-wagon" then last.insert{name = "coal", count = 1000} end
            if name == "recycler-wagon" then
                last.insert{name = "rocket-silo", count = 30}
                storage.wagons[view] = last
            end
        end
        if #last.train.carriages ~= #train.names then log("SHOT FAIL " .. view .. " has " .. #last.train.carriages .. " carriages") end
    end
end)

script.on_event(defines.events.on_tick, function(event)
    local tick, surface = event.tick, storage.surface
    if tick % 60 == 0 then
        for _, machine in pairs(surface.find_entities_filtered{name = "power-plant-wagon-slave"}) do machine.get_fuel_inventory().insert{name = "coal", count = 5} end
    end
    if SHOTS[tick] then
        local function shot(name, position, size, daytime)
            game.take_screenshot{surface = surface, position = position, zoom = options.zoom, path = name .. "-" .. tick .. ".png", daytime = daytime or 0,
                resolution = {size[1] * 32 * options.zoom, size[2] * 32 * options.zoom}, show_entity_info = false, force_render = true}
        end
        local wagon, diagonal = storage.wagons.train.position, storage.wagons.diagonal.position
        shot("train", {1, 0.5}, {38, 12})
        shot("wagon", {wagon.x, wagon.y - 0.7}, {9, 5.5})
        shot("night", {wagon.x, wagon.y - 0.7}, {9, 5.5}, 0.5)
        shot("diagonal", {diagonal.x, diagonal.y - 0.7}, {9, 5.5})
        shot("thumb", {wagon.x, wagon.y - 0.66}, {9.4, 9.4})
        -- The middle of the picture of a wagon that points southeast is 0.82 tiles above its position
        local drawn = storage.wagons.diagonal.draw_data.position
        shot("thumb-diagonal", {drawn.x, drawn.y - 0.82}, {9, 9})
    end
    if tick == 390 then game.set_wait_for_screenshots_to_finish() end
    if tick == 400 then
        for view, wagon in pairs(storage.wagons) do
            local machine = surface.find_entities_filtered{name = "recycler-wagon-slave", position = wagon.position, radius = 3}[1]
            log((machine.status == defines.entity_status.working and "SHOT INFO works " or "SHOT FAIL does not work ") .. view)
        end
        log("SHOT DONE")
    end
end)
