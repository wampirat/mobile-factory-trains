-- Development only: pictures of frozen trains for the thumbnail and the page on the mod portal. The frost comes from dev/mobile-factory-trains-frost-look:
-- dev/shoot.ps1 -SpaceAge -Scene dev/portal/frost-graphics/scene/mobile-factory-trains-frost-portal -Zoom 2 -Extra mobile-factory-trains-frost-graphics,dev/mobile-factory-trains-frost-look
local options = require("options")
local D = defines.direction
-- Trains from the front to the back: {ground, at, direction, step between rails, carriages, size of the picture}
local TRAINS = {
    train = {tile = "snow-crests", at = {1, 1}, direction = D.east, step = {2, 0}, names = {"locomotive", "accumulator-wagon", "lightning-wagon", "fluid-wagon", "artillery-wagon"}, size = {38, 9}},
    thumb = {tile = "snow-crests", at = {1, 41}, direction = D.southeast, step = {2, 2}, names = {"accumulator-wagon", "big-mining-wagon", "lightning-wagon"}, size = {9, 9}}
}

script.on_init(function()
    local surface = game.create_surface("portal", {width = 140, height = 140, seed = 7, default_enable_all_autoplace_controls = false,
        autoplace_settings = {entity = {treat_missing_as_default = false}}})
    surface.request_to_generate_chunks({0, 20}, 4)
    surface.force_generate_chunk_requests()
    surface.always_day = true
    for _, entity in pairs(surface.find_entities()) do if entity.valid then entity.destroy() end end
    storage.surface = surface
    for view, train in pairs(TRAINS) do
        local at, step, last, tiles = train.at, train.step, nil, {}
        for x = -60, 60 do for y = at[2] - 20, at[2] + 19 do tiles[#tiles + 1] = {name = train.tile, position = {x, y}} end end
        surface.set_tiles(tiles)
        for k = step[2] == 0 and -14 or -9, step[2] == 0 and 14 or 9 do
            surface.create_entity{name = "straight-rail", position = {at[1] + step[1] * k, at[2] + step[2] * k}, direction = train.direction, force = "player"}
        end
        local length = math.sqrt(step[1] ^ 2 + step[2] ^ 2)
        for i, name in ipairs(train.names) do
            local along = ((#train.names + 1) / 2 - i) * 7 / length
            last = surface.create_entity{name = name, position = {at[1] + step[1] * along, at[2] + step[2] * along}, direction = train.direction, force = "player", raise_built = true}
            if not last then log("SHOT FAIL no " .. name) return end
            if view == "thumb" and name == "big-mining-wagon" then storage.middle = last end
        end
        if #last.train.carriages ~= #train.names then log("SHOT FAIL " .. view .. " has " .. #last.train.carriages .. " carriages") end
    end
end)

script.on_event(defines.events.on_tick, function(event)
    if event.tick == 120 then
        for view, train in pairs(TRAINS) do
            -- The middle of the picture of a big mining wagon that points southeast is 0.72 tiles above its position
            local at, middle = {1, train.at[2] - 1}, storage.middle.draw_data.position
            if view == "thumb" then at = {middle.x, middle.y - 0.72} end
            game.take_screenshot{surface = storage.surface, position = at, zoom = options.zoom, path = view .. ".png", daytime = 0,
                resolution = {train.size[1] * 32 * options.zoom, train.size[2] * 32 * options.zoom}, show_entity_info = false, force_render = true}
        end
        game.set_wait_for_screenshots_to_finish()
    elseif event.tick == 150 then
        log("SHOT DONE")
    end
end)
