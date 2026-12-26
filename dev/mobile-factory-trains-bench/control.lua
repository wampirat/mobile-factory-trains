-- Development-only scene for measuring time. Run it through dev/bench.ps1, which writes options.lua and adds timer.lua to a copy of the mod.
-- Trains of six wagons, each on a track of its own. mode:
--   busy   standing, four machines of each work
--   idle   standing, with nothing to do
--   ride   like busy, but every third train moves
-- No player is there, so what the mod does only for a player who looks on is not in the result.
local options = require("options")
local START, STOP = options.warm, options.warm + options.ticks
local GAP, SPEED = 6, 0.3
local WAGONS = {"cargo-wagon", "assembler-wagon", "assembler-wagon", "furnace-wagon", "furnace-wagon", "cargo-wagon"}
local RECIPES = {[2] = "iron-gear-wheel", [3] = "copper-cable", [4] = "iron-plate", [5] = "copper-plate"}
local CARGO = {["iron-plate"] = 1500, ["copper-plate"] = 1000, ["iron-ore"] = 1000, ["copper-ore"] = 1000}
local LENGTH = #WAGONS * 7
local surface

local function rides(n) return options.mode == "ride" and n % 3 == 0 end

script.on_init(function()
    local way = options.mode == "ride" and math.ceil(STOP * SPEED) + 20 or 0
    surface = game.create_surface("bench")
    surface.generate_with_lab_tiles = true
    game.forces.player.research_all_technologies()
    for x = 0, options.trains * GAP + 32, 32 do
        for y = -way - 32, LENGTH + 32, 32 do surface.request_to_generate_chunks({x, y}, 0) end
    end
    surface.force_generate_chunk_requests()
    storage.trains = {}
    for n = 1, options.trains do
        local x = n * GAP + 1
        for y = rides(n) and -math.floor(way / 2) * 2 + 1 or -5, LENGTH + 9, 2 do
            surface.create_entity{name = "straight-rail", position = {x, y}, force = "player"}
        end
        local wagons = {}
        for i, name in ipairs(WAGONS) do
            wagons[i] = surface.create_entity{name = name, position = {x, i * 7}, force = "player", raise_built = true}
            if not wagons[i] then log("BENCH FAIL " .. name .. " was not placed") end
        end
        if options.mode ~= "idle" then
            for name, count in pairs(CARGO) do
                wagons[1].insert{name = name, count = count}
            end
        end
        storage.trains[n] = {wagons = wagons, y = wagons[1].position.y}
    end
end)

-- The machines are looked for once, while they still stand at their wagons
local function find_machines()
    for _, train in pairs(storage.trains) do
        train.machines = {}
        for i, recipe in pairs(RECIPES) do
            local wagon = train.wagons[i]
            local machine = wagon.surface.find_entities_filtered{name = wagon.name .. "-slave", position = wagon.position, radius = 2}[1]
            if machine then
                machine.set_recipe(recipe)
                train.machines[#train.machines + 1] = machine
            else log("BENCH FAIL no machine in " .. wagon.name) end
        end
    end
end

local function made()
    local sum = 0
    for _, train in pairs(storage.trains) do
        for _, machine in ipairs(train.machines) do sum = sum + (machine.valid and machine.products_finished or 0) end
    end
    return sum
end

script.on_event(defines.events.on_tick, function(event)
    local tick = event.tick
    if tick == 5 then find_machines() end
    if tick < 5 then return end
    for n, train in pairs(storage.trains) do
        -- Their buffer lasts about one tick
        for _, machine in ipairs(train.machines) do if machine.valid then machine.energy = machine.electric_buffer_size end end
        if rides(n) and tick >= 10 then
            local own = train.wagons[1].train
            if tick == 10 then own.manual_mode = false end -- wakes the train, or it is followed only from its next round of work
            own.manual_mode = true
            own.speed = train.back and -SPEED or SPEED
            if tick == 20 and train.wagons[1].position.y > train.y then train.back = not train.back end
        end
    end
    if tick == START then
        storage.made = made()
        remote.call("mobile-factory-trains-timer", "start")
    elseif tick == STOP then
        remote.call("mobile-factory-trains-timer", "stop", options.ticks)
        local moved = 0
        for _, train in pairs(storage.trains) do if math.abs(train.wagons[1].position.y - train.y) > 100 then moved = moved + 1 end end
        log("BENCH INFO products " .. made() - storage.made .. ", trains that moved " .. moved)
        log("BENCH DONE")
    end
end)
