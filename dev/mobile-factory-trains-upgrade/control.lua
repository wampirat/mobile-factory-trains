-- Development-only test of saves from older versions. Run it through dev/test-upgrade.ps1.
-- The older version plays the first SAVE_TICK ticks and saves, the present one goes on from there.
local D, INV = defines.direction, defines.inventory
local SAVE_TICK, END_TICK = 400, 1100
local WAGONS = {"tender-wagon", "power-plant-wagon", "power-plant-wagon", "power-plant-wagon", "burner-wagon", "furnace-wagon", "assembler-wagon", "lab-wagon", "refinery-wagon",
    "chemical-wagon", "radar-wagon", "defense-wagon", "mining-wagon", "pumpjack-wagon", "cargo-wagon", "fluid-wagon"}
local RECIPES = {["burner-wagon"] = "iron-plate", ["furnace-wagon"] = "copper-plate", ["assembler-wagon"] = "iron-gear-wheel", ["refinery-wagon"] = "basic-oil-processing", ["chemical-wagon"] = "plastic-bar"}

local function check(name, ok, detail)
    log("SMOKE " .. (ok and "PASS " or "FAIL ") .. name .. (detail ~= nil and (" [" .. (type(detail) == "table" and serpent.line(detail) or tostring(detail)) .. "]") or ""))
end

local function machine_of(wagon)
    if not prototypes.entity[wagon.name .. "-slave"] then return end
    return wagon.surface.find_entities_filtered{name = wagon.name .. "-slave", position = wagon.position, radius = 3}[1]
end

local function hidden_names()
    local names = {"train-power-pole-slave", "train-combinator-slave"}
    for name in pairs(prototypes.entity) do if name:find("%-wagon%-slave") or name == "mining-wagon-box" then names[#names + 1] = name end end
    return names
end

local function setup()
    local surface = game.create_surface("upgrade", {width = 200, height = 300, default_enable_all_autoplace_controls = false,
        autoplace_settings = {entity = {treat_missing_as_default = false}, decorative = {treat_missing_as_default = false}}})
    surface.request_to_generate_chunks({0, 0}, 5)
    surface.force_generate_chunk_requests()
    local tiles = {}
    for x = -30, 30 do for y = -130, 130 do tiles[#tiles + 1] = {name = "lab-dark-1", position = {x, y}} end end
    surface.set_tiles(tiles)
    for _, entity in pairs(surface.find_entities()) do entity.destroy() end
    for _, recipe in pairs(game.forces.player.recipes) do recipe.enabled = true end
    for x = 1, 21, 20 do
        for y = -119, 119, 2 do surface.create_entity{name = "straight-rail", position = {x, y}, direction = D.north, force = "player"} end
    end
    local top = -56
    for y = -4, 4 do surface.create_entity{name = "iron-ore", position = {1, top + 12 * 7 + y}, amount = 10000} end
    surface.create_entity{name = "crude-oil", position = {1, top + 13 * 7}, amount = 3000000}
    storage.wagons = {}
    for i, name in ipairs(WAGONS) do
        storage.wagons[i] = surface.create_entity{name = name, position = {1, top + (i - 1) * 7}, direction = D.north, force = "player", raise_built = true}
        local machine = machine_of(storage.wagons[i])
        if RECIPES[name] then machine.set_recipe(RECIPES[name]) end
    end
    storage.plain = surface.create_entity{name = "cargo-wagon", position = {21, 0}, direction = D.north, force = "player", raise_built = true}
    local tender, assembler, cargo, tank = storage.wagons[1], storage.wagons[7], storage.wagons[15], storage.wagons[16]
    machine_of(tender).insert{name = "coal", count = 500}
    machine_of(assembler).insert{name = "speed-module", count = 3}
    assembler.insert{name = "wood", count = 7}
    for item, count in pairs({["iron-ore"] = 200, ["copper-ore"] = 200, ["iron-plate"] = 50, ["coal"] = 100, ["automation-science-pack"] = 30}) do cargo.insert{name = item, count = count} end
    tank.insert_fluid{name = "crude-oil", amount = 5000}
    game.forces.player.add_research("automation")
end

local function before()
    for i in ipairs(WAGONS) do
        local machine = machine_of(storage.wagons[i])
        storage.finished = storage.finished or {}
        if machine and machine.type == "assembling-machine" then storage.finished[i] = machine.products_finished end
    end
    storage.old_version = script.active_mods["mobile-factory-trains"]
    game.auto_save("upgrade")
end

local function after()
    log("SMOKE INFO from version " .. storage.old_version .. " to " .. script.active_mods["mobile-factory-trains"])
    local surface = storage.wagons[1].surface
    check("version changed or same mod reloaded", storage.old_version ~= nil)
    for i, name in ipairs(WAGONS) do
        local wagon, machine = storage.wagons[i], machine_of(storage.wagons[i])
        if name ~= "cargo-wagon" and name ~= "fluid-wagon" then check("machine of " .. name, machine ~= nil) end
        if RECIPES[name] and machine then
            check(name .. " keeps its recipe", machine.get_recipe() and machine.get_recipe().name == RECIPES[name])
            if name ~= "chemical-wagon" then check(name .. " goes on", machine.products_finished > storage.finished[i], {storage.finished[i], machine.products_finished}) end
        end
        check("wagon " .. name .. " is valid", wagon.valid)
    end
    local assembler = storage.wagons[7]
    check("modules", machine_of(assembler).get_module_inventory().get_item_count("speed-module") == 3)
    check("own cargo", assembler.get_item_count("wood") == 7)
    local fuel = machine_of(storage.wagons[1]).get_inventory(INV.chest).get_item_count("coal")
    check("fuel in the tender", fuel > 0, fuel)
    local found = surface.count_entities_filtered{name = hidden_names()}
    check("hidden entities: 14 machines, 16 poles, 16 combinators", found == 46, found)
    local plain = surface.count_entities_filtered{name = hidden_names(), position = storage.plain.position, radius = 3}
    check("none at the train without wagons of the mod", plain == 0, plain)
    local drawn = {}
    for _, object in pairs(rendering.get_all_objects("mobile-factory-trains")) do
        local entity = object.target.entity
        if entity then drawn[entity.name] = (drawn[entity.name] or 0) + 1 end
    end
    check("drawn parts", drawn["mining-wagon"] == 9 and drawn["lab-wagon"] == 7 and drawn["radar-wagon-slave"] == 1 and drawn["pumpjack-wagon"] == 2, drawn)
end

script.on_event(defines.events.on_tick, function()
    storage.tick = (storage.tick or 0) + 1
    if storage.tick == 1 then setup()
    elseif storage.tick == SAVE_TICK then before()
    elseif storage.tick == END_TICK then
        after()
        log("SMOKE DONE")
    end
end)
