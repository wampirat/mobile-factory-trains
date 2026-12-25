-- Development-only scene. Run it through dev/shoot.ps1.
-- One picture per wagon: 4 columns and 2 rows of tracks, in the order of the lists below.
local options = require("options")
local D = defines.direction
local CELL_X, CELL_Y, COLUMNS = 20, 22, 4

-- rail, direction, step between two rails, rails on each side of the middle one
local LEVEL = {
    {"straight-rail", D.north, 0, 2, 3}, {"straight-rail", D.east, 2, 0, 3}, {"straight-rail", D.northeast, 2, -2, 2}, {"straight-rail", D.southeast, 2, 2, 2},
    {"half-diagonal-rail", D.north, -2, -4, 1}, {"half-diagonal-rail", D.northeast, 2, -4, 1}, {"half-diagonal-rail", D.east, 4, -2, 1}, {"half-diagonal-rail", D.southeast, 4, 2, 1}
}
local ELEVATED = {
    {"elevated-straight-rail", D.north, 0, 2, 4}, {"elevated-straight-rail", D.east, 2, 0, 4}, {"elevated-straight-rail", D.northeast, 2, -2, 3},
    {"rail-ramp", D.north}, {"rail-ramp", D.east}, {"rail-ramp", D.south}, {"rail-ramp", D.west}
}

local function add(surface, name, x, y, track)
    local rail, direction, dx, dy, n = table.unpack(track)
    local function put(entity, px, py, dir) return surface.create_entity{name = entity, position = {px, py}, direction = dir, force = "player"} end
    local facing = direction
    if rail == "rail-ramp" then
        put(rail, x, y, direction)
        facing = direction % 8 -- a wagon on a ramp to the south or west stands on a north or east track
    else
        if rail == "elevated-straight-rail" then
            for k = -n, n, n do put("rail-support", x + dx * k, y + dy * k, direction) end
        end
        for k = -n, n do put(rail, x + dx * k, y + dy * k, direction) end
    end
    -- A drill and a pumpjack look for something to mine only when they are created
    local resource = (name == "mining-wagon" or name == "big-mining-wagon") and "stone" or name == "pumpjack-wagon" and "crude-oil"
    if resource then surface.create_entity{name = resource, position = {x, y}, amount = 1000000} end
    local wagon = surface.create_entity{name = name, position = {x, y}, direction = facing, force = "player", raise_built = true}
    if not wagon then log("SHOT FAIL no " .. name .. " on " .. rail .. " " .. direction) return end
    put("medium-electric-pole", x + 6, y + 6)
    local power = put("electric-energy-interface", x + 8, y + 7)
    power.power_production, power.electric_buffer_size, power.energy = 1e6, 1e8, 1e8
    if rail == "rail-ramp" then
        local slope = wagon.draw_data.slope
        log((slope ~= 0 and "SHOT INFO " or "SHOT FAIL ") .. name .. " on ramp " .. direction .. ": slope " .. slope)
    end
end

script.on_init(function()
    local names = {}
    for name in pairs(prototypes.get_entity_filtered{{filter = "type", type = {"cargo-wagon", "fluid-wagon"}}}) do
        if options.wagons and options.wagons[name] or not options.wagons and prototypes.entity[name .. "-slave"] then names[#names + 1] = name end
    end
    table.sort(names)
    for name in pairs(options.wagons or {}) do
        if not prototypes.entity[name] then log("SHOT FAIL no such wagon: " .. name) end
    end

    local tracks = options.elevated and ELEVATED or LEVEL
    local width, block = COLUMNS * CELL_X, 2 * CELL_Y
    local height = #names * block
    local surface = game.create_surface("shots", {width = width + 64, height = height + 64, default_enable_all_autoplace_controls = false,
        autoplace_settings = {entity = {treat_missing_as_default = false}, decorative = {treat_missing_as_default = false}}})
    surface.request_to_generate_chunks({0, 0}, math.ceil((math.max(width, height) / 2 + 32) / 32))
    surface.force_generate_chunk_requests()
    surface.always_day = true
    local tiles = {}
    for x = -width / 2 - 20, width / 2 + 20 do
        for y = -height / 2 - 20, height / 2 + 20 do tiles[#tiles + 1] = {name = "dirt-4", position = {x, y}} end
    end
    surface.set_tiles(tiles)
    for _, e in pairs(surface.find_entities()) do e.destroy() end

    storage.surface, storage.views = surface, {}
    for i, name in ipairs(names) do
        local top = -height / 2 + (i - 1) * block
        storage.views[name] = {0, top + block / 2}
        for c, track in ipairs(tracks) do
            -- Rails sit on odd coordinates
            local x = -width / 2 + ((c - 1) % COLUMNS + 0.5) * CELL_X + 1
            local y = top + (math.floor((c - 1) / COLUMNS) + 0.5) * CELL_Y
            if y % 2 == 0 then y = y + 1 end
            add(surface, name, x, y, track)
        end
    end
end)

script.on_event(defines.events.on_tick, function(event)
    if event.tick == 120 then -- time for scripts and animations to start
        for name, position in pairs(storage.views) do
            game.take_screenshot{surface = storage.surface, position = position, zoom = options.zoom, path = name .. ".png",
                resolution = {COLUMNS * CELL_X * 32 * options.zoom, 2 * CELL_Y * 32 * options.zoom}, show_entity_info = false, force_render = true, daytime = 0}
        end
        game.set_wait_for_screenshots_to_finish()
    elseif event.tick == 180 then
        log("SHOT DONE")
    end
end)
