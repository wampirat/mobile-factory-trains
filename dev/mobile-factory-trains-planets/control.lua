-- Development-only test of the Space Age wagons, each rule on its own track, on the planet where it matters. Run it through dev/test.ps1.
local D, INV = defines.direction, defines.inventory
local LENGTH = 40 -- half of a track
local WAGONS = {
    "foundry-wagon", "electromagnetic-wagon", "biochamber-wagon", "cryogenic-wagon", "biolab-wagon", "big-mining-wagon", "agricultural-wagon",
    "heating-tower-wagon", "fusion-wagon", "lightning-wagon"
}

-- All that can freeze
local FREEZING = {
    "locomotive", "cargo-wagon", "fluid-wagon", "artillery-wagon", "tender-wagon", "burner-wagon", "furnace-wagon", "assembler-wagon-1",
    "assembler-wagon-2", "assembler-wagon", "centrifuge-wagon", "beacon-wagon", "power-plant-wagon", "reactor-wagon", "accumulator-wagon",
    "roboport-wagon", "defense-wagon", "lab-wagon", "refinery-wagon", "chemical-wagon", "radar-wagon", "mining-wagon", "pumpjack-wagon",
    "recycler-wagon", "foundry-wagon", "electromagnetic-wagon", "biochamber-wagon", "cryogenic-wagon", "big-mining-wagon",
    "heating-tower-wagon", "fusion-wagon", "lightning-wagon"
}

local surface

local function check(name, ok, detail)
    log("SMOKE " .. (ok and "PASS " or "FAIL ") .. name .. (detail ~= nil and (" [" .. (type(detail) == "table" and serpent.line(detail) or tostring(detail)) .. "]") or ""))
end

local function put(name, x, y, extra)
    local options = {name = name, position = {x, y}, force = "player", direction = D.north, raise_built = true}
    for key, value in pairs(extra or {}) do options[key] = value end
    local entity = surface.create_entity(options)
    if not entity then check("place " .. name .. " at " .. x .. ", " .. y, false) end
    return entity
end

local function track(x)
    for y = -LENGTH + 1, LENGTH - 1, 2 do put("straight-rail", x, y) end
end

local function power(x, y)
    local source = put("electric-energy-interface", x + 8, y)
    source.power_production, source.electric_buffer_size, source.energy = 1e7, 1e9, 1e9
    put("substation", x + 6, y)
end

-- Something that uses so many watts
local function load_of(x, y, watts)
    local user = put("electric-energy-interface", x + 3, y)
    user.power_production, user.power_usage, user.electric_buffer_size, user.energy = 0, watts / 60, watts / 60, 0
    return user
end

-- The machine of a wagon. While the train moves it is on the parking, so then it is the one that was found before
local known = {}
local function hidden(wagon, name)
    name = name or wagon.name .. "-slave"
    local key = wagon.unit_number .. name
    local found = wagon.surface.find_entities_filtered{name = name, position = wagon.position, radius = 3}[1]
    if found then known[key] = found end
    return found or known[key] and known[key].valid and known[key] or nil
end
local function cargo(wagon) return wagon.get_inventory(INV.cargo_wagon) end
local function status_of(machine)
    for name, value in pairs(defines.entity_status) do if value == machine.status then return name end end
end
local function plants(x) return surface.find_entities_filtered{name = "yumako-tree", area = {{x - 15, -LENGTH}, {x + 15, LENGTH}}} end
local function drive(wagon, speed)
    wagon.train.manual_mode = true
    wagon.train.speed = speed
end

-- Whether these are frozen: their machines are switched off and there is frost on them
local function check_frozen(wagons, wanted)
    local frost = {}
    for _, object in pairs(rendering.get_all_objects("mobile-factory-trains")) do
        local target = object.target and object.target.entity
        if target and object.type == "animation" and object.animation == target.name .. "-frost" then frost[target.unit_number] = true end
    end
    for _, wagon in ipairs(wagons) do
        local machine = prototypes.entity[wagon.name .. "-slave"] and hidden(wagon)
        -- Chests, accumulators and lightning collectors do not freeze as buildings
        local off = machine and machine.disabled_by_script
        local ok = (frost[wagon.unit_number] or false) == wanted and (not machine or not machine.is_updatable or off == wanted)
        check(wagon.name .. (wanted and " is frozen" or " is not frozen"), ok, {frost = frost[wagon.unit_number] or false, off = off, status = machine and status_of(machine)})
    end
end

local CASES = {
    {name = "all wagons in one train", ticks = 60,
        build = function(x, c)
            track(x)
            c.wagons = {}
            for i, name in ipairs(WAGONS) do
                c.wagons[i] = put(name, x, -38 + i * 7)
                check(name .. " has its machine", hidden(c.wagons[i]) ~= nil)
                local slots = c.wagons[i].prototype.get_inventory_size(INV.cargo_wagon) or 0
                check(name .. ": cargo space only where items are used or made", (slots == 0) == (name == "lightning-wagon"), slots)
            end
            check("one train", #c.wagons[1].train.carriages == #WAGONS)
        end,
        check = function(c, x)
            for _, wagon in ipairs(c.wagons) do wagon.destroy{raise_destroy = true} end
            c.x = x
            local names = {"train-power-pole-slave", "train-combinator-slave"}
            for _, name in ipairs(WAGONS) do names[#names + 1] = name .. "-slave" end
            -- They go when the game says that the wagons are gone, later in this tick
            c.names = names
        end,
        after = function(c)
            local left = surface.count_entities_filtered{name = c.names, area = {{c.x - 9, -LENGTH}, {c.x + 9, LENGTH}}}
            check("nothing hidden is left", left == 0, left)
        end},
    {name = "foundry", ticks = 1500,
        build = function(x, c)
            track(x) power(x, 0) power(x, -14)
            c.melt, c.cast, c.cargo, c.tank = put("foundry-wagon", x, -14), put("foundry-wagon", x, 0), put("cargo-wagon", x, 7), put("fluid-wagon", x, 14)
            hidden(c.melt).set_recipe("iron-ore-melting")
            hidden(c.cast).set_recipe("casting-iron")
            put("cargo-wagon", x, -7)
            c.cargo.insert{name = "iron-ore", count = 200}
            c.cargo.insert{name = "calcite", count = 10}
        end,
        check = function(c)
            check("melts", hidden(c.melt).products_finished > 0, {status_of(hidden(c.melt)), hidden(c.melt).products_finished})
            check("metal goes to the fluid wagon", c.tank.get_fluid_count("molten-iron") > 0, c.tank.get_fluid_count("molten-iron"))
            local plates = 0
            for _, wagon in pairs(c.cast.train.cargo_wagons) do if wagon.name == "cargo-wagon" then plates = plates + wagon.get_item_count("iron-plate") end end
            check("casts from it", plates > 0, plates)
            check("50% more", hidden(c.cast).productivity_bonus == 0.5, hidden(c.cast).productivity_bonus)
        end},
    {name = "electromagnetic plant", ticks = 900,
        build = function(x, c)
            track(x) power(x, 0)
            c.wagon, c.cargo, c.tank = put("electromagnetic-wagon", x, 0), put("cargo-wagon", x, 7), put("fluid-wagon", x, 14)
            hidden(c.wagon).set_recipe("processing-unit")
            c.cargo.insert{name = "electronic-circuit", count = 100}
            c.cargo.insert{name = "advanced-circuit", count = 20}
            c.tank.insert_fluid{name = "sulfuric-acid", amount = 500}
        end,
        check = function(c)
            check("makes processing units", c.cargo.get_item_count("processing-unit") > 0, {status_of(hidden(c.wagon)), c.cargo.get_item_count("processing-unit")})
            check("5 module slots", #hidden(c.wagon).get_module_inventory() == 5)
        end},
    {name = "biochamber", ticks = 900,
        build = function(x, c)
            track(x)
            c.wagon, c.cargo = put("biochamber-wagon", x, 0), put("cargo-wagon", x, 7)
            hidden(c.wagon).set_recipe("bioflux")
            c.cargo.insert{name = "nutrients", count = 50}
            c.cargo.insert{name = "yumako-mash", count = 90}
            c.cargo.insert{name = "jelly", count = 72}
        end,
        check = function(c)
            local machine = hidden(c.wagon)
            check("works without electricity", c.cargo.get_item_count("bioflux") > 0, {status_of(machine), c.cargo.get_item_count("bioflux")})
            check("nutrients from the cargo wagon", c.cargo.get_item_count("nutrients") < 50 and machine.burner.inventory.get_item_count("nutrients") <= 5,
                {c.cargo.get_item_count("nutrients"), machine.burner.inventory.get_contents()})
        end},
    {name = "spoiled ingredients and fuel", ticks = 400,
        build = function(x, c)
            track(x)
            c.wagon, c.cargo = put("biochamber-wagon", x, 0), put("cargo-wagon", x, 7)
            local machine = hidden(c.wagon)
            machine.set_recipe("bioflux")
            machine.get_inventory(INV.crafter_input).insert{name = "yumako-mash", count = 10, spoil_percent = 0.999}
            machine.burner.inventory.insert{name = "nutrients", count = 5, spoil_percent = 0.999}
        end,
        check = function(c)
            local machine = hidden(c.wagon)
            check("spoilage goes to the cargo wagon", c.cargo.get_item_count("spoilage") >= 5 and machine.get_item_count("spoilage") == 0,
                {c.cargo.get_item_count("spoilage"), machine.get_item_count("spoilage")})
        end},
    {name = "cryogenic plant", ticks = 900,
        build = function(x, c)
            track(x) power(x, 0)
            c.wagon = put("cryogenic-wagon", x, 0)
            c.hot, c.cold = put("fluid-wagon", x, 7), put("fluid-wagon", x, 14)
            hidden(c.wagon).set_recipe("fluoroketone-cooling")
            c.hot.insert_fluid{name = "fluoroketone-hot", amount = 200}
        end,
        check = function(c)
            check("cools", c.cold.get_fluid_count("fluoroketone-cold") > 0, {status_of(hidden(c.wagon)), c.cold.get_fluid_contents()})
            check("8 module slots", #hidden(c.wagon).get_module_inventory() == 8)
        end},
    {name = "biolab", ticks = 600,
        build = function(x, c)
            track(x) power(x, 0)
            c.wagon, c.cargo = put("biolab-wagon", x, 0), put("cargo-wagon", x, 7)
            c.cargo.insert{name = "automation-science-pack", count = 50}
            local force = game.forces.player
            for _, other in pairs(force.technologies["automation"].prerequisites) do other.researched = true end
            c.technology = force.add_research("automation") and "automation"
        end,
        check = function(c)
            local force = game.forces.player
            check("researches", c.technology and (force.technologies[c.technology].researched or force.research_progress > 0), {c.technology or "none", status_of(hidden(c.wagon))})
        end},
    {name = "big mining drill", ticks = 1500, planet = "vulcanus",
        build = function(x, c)
            for dx = 4, 6 do for y = -6, 6 do put("tungsten-ore", x + dx, y, {amount = 10000}) end end -- beside the track, out of reach of the mining wagon
            track(x) power(x - 14, 0) power(x - 14, 14)
            put("substation", x - 4, 0)
            c.wagon, c.cargo = put("big-mining-wagon", x, 0), put("cargo-wagon", x, 7)
        end,
        each = function(c, tick)
            if tick == 600 then
                c.mined = c.cargo.get_item_count("tungsten-ore")
                c.progress = status_of(hidden(c.wagon))
            end
            if tick >= 600 and tick < 660 then
                drive(c.wagon, 0.2)
                if tick == 620 then c.stopped = status_of(hidden(c.wagon)) end
            end
            if tick == 660 then drive(c.wagon, 0) end
        end,
        check = function(c)
            check("mines tungsten 6 tiles away", c.mined > 0, {c.progress, c.mined})
            check("not while moving", c.stopped == "disabled_by_script", c.stopped)
            check("nothing left behind works", c.cargo.get_item_count("tungsten-ore") - c.mined < 20, {c.mined, c.cargo.get_item_count("tungsten-ore"), c.wagon.position.y})
        end},
    {name = "agricultural tower", ticks = 3000, planet = "gleba", soil = "natural-yumako-soil",
        build = function(x, c)
            track(x) power(x, 0)
            c.wagon, c.cargo = put("agricultural-wagon", x, 0), put("cargo-wagon", x, 7)
            c.cargo.insert{name = "yumako-seed", count = 4}
            c.x = x
        end,
        each = function(c, tick)
            if tick == 1200 then
                c.planted, c.own = #plants(c.x), #hidden(c.wagon).owned_plants
                c.y = c.wagon.position.y
            end
            -- Away and back again, with the crane folded along the wagon
            if tick >= 1200 and tick < 1280 then drive(c.wagon, 0.1) end
            if tick == 1279 then
                local machine = hidden(c.wagon, "agricultural-wagon-slave-travelling")
                local tip = machine and machine.crane_end_position_3d
                c.folded = {working = hidden(c.wagon) ~= nil, aside = tip and tip.x - machine.position.x, plants = #plants(c.x)}
            end
            if tick == 1280 then drive(c.wagon, 0) end
            if tick >= 1370 and tick < 1450 then drive(c.wagon, -0.1) end
            if tick == 1450 then drive(c.wagon, 0) end
            if tick == 1535 then c.again = hidden(c.wagon) and #hidden(c.wagon).owned_plants or -1 end
            -- Not earlier, or it harvests some of them before they are counted
            if tick == 1536 then for _, plant in pairs(plants(c.x)) do plant.tick_grown = game.tick end end
        end,
        check = function(c)
            check("plants", c.planted == 4 and c.own == c.planted, {c.planted, c.own})
            check("folds its crane while moving", not c.folded.working and c.folded.aside and math.abs(c.folded.aside) < 0.2, c.folded)
            check("finds its plants again", c.again >= c.own, {c.own, c.again})
            check("harvests into the cargo wagon", c.cargo.get_item_count("yumako") > 0, {status_of(hidden(c.wagon)), c.cargo.get_item_count("yumako")})
            local seeds = c.cargo.get_item_count("yumako-seed") + hidden(c.wagon).get_item_count("yumako-seed")
            check("all are planted", seeds == 0, seeds)
        end},
    {name = "trains wait for the crane", ticks = 400,
        build = function(x, c)
            track(x) track(x + 6)
            c.trains = {}
            for i, key in ipairs({"automatic", "driver"}) do
                local at = x + (i - 1) * 6
                local loco = put("locomotive", at, 20)
                loco.insert{name = "coal", count = 50}
                c.trains[i] = {key = key, loco = loco, wagon = put("agricultural-wagon", at, 27)}
            end
            put("train-stop", x + 2, -LENGTH + 2).backer_name = "crane test"
            c.driver = surface.create_entity{name = "character", position = {x + 9, 20}, force = "player"}
            c.trains[2].loco.set_driver(c.driver)
        end,
        each = function(c, tick)
            local first = c.trains[1].loco.train
            if tick == 60 then
                first.schedule = {current = 1, records = {{station = "crane test"}}}
                first.manual_mode = false
                for _, t in pairs(c.trains) do t.y = t.loco.position.y end
            end
            if tick >= 60 then c.driver.riding_state = {acceleration = tick < 180 and defines.riding.acceleration.accelerating or defines.riding.acceleration.braking, direction = defines.riding.direction.straight} end
            for _, t in pairs(c.trains) do
                if tick == 100 then t.waited, t.folding = math.abs(t.loco.position.y - t.y), hidden(t.wagon, "agricultural-wagon-slave-travelling") ~= nil end
                if tick == 180 then
                    local machine = hidden(t.wagon, "agricultural-wagon-slave-travelling")
                    t.went, t.aside = math.abs(t.loco.position.y - t.y), machine and math.abs(machine.crane_end_position_3d.x - machine.position.x)
                end
            end
        end,
        check = function(c)
            for i, t in pairs(c.trains) do
                check(t.key .. ": waits while the crane folds", t.folding and t.waited < (i == 1 and 0.5 or 0.05), {t.folding, t.waited})
                check(t.key .. ": goes when it is folded", t.went > 1 and t.aside and t.aside < 0.2, {t.went, t.aside})
            end
        end},
    {name = "heating tower", ticks = 600,
        build = function(x, c)
            track(x)
            c.wagon, c.cargo = put("heating-tower-wagon", x, 0), put("cargo-wagon", x, 7)
            c.wagon.insert{name = "spoilage", count = 2000}
            c.cargo.insert{name = "coal", count = 50}
            c.user = load_of(x, 0, 10e6)
            c.empty = 0
        end,
        each = function(c, tick)
            if tick > 60 and c.user.energy < 0.95 * 10e6 / 60 then c.empty = c.empty + 1 end
        end,
        check = function(c)
            local burnt = 2000 - c.wagon.get_item_count("spoilage")
            check("10 MW without a break, from spoilage", c.empty == 0 and burnt > 0, {c.empty, burnt, status_of(hidden(c.wagon))})
            check("leaves the coal in the cargo wagon", c.cargo.get_item_count("coal") == 50)
        end},
    {name = "fusion reactor", ticks = 300,
        build = function(x, c)
            track(x)
            c.wagon, c.cargo = put("fusion-wagon", x, 0), put("cargo-wagon", x, 7)
            c.cargo.insert{name = "fusion-power-cell", count = 10}
            c.user = load_of(x, 0, 50e6)
        end,
        check = function(c)
            check("50 MW", c.user.energy > 0.95 * 50e6 / 60, c.user.energy * 60)
            check("takes cells from the cargo wagon", c.cargo.get_item_count("fusion-power-cell") == 4, c.cargo.get_item_count("fusion-power-cell")) -- 5 in store and one burning
        end},
    {name = "lightning collector", ticks = 400, planet = "fulgora",
        build = function(x, c)
            track(x)
            c.wagon, c.store = put("lightning-wagon", x, 0), put("accumulator-wagon", x, 7)
            c.x = x
        end,
        each = function(c, tick)
            if tick == 20 then surface.execute_lightning{name = "lightning", position = {c.x + 5, 3}} end
            if tick == 100 then c.stored = hidden(c.store).energy end
            if tick >= 100 and tick < 200 then drive(c.wagon, 0.2) end
            if tick == 180 then
                hidden(c.wagon).energy = 0
                surface.execute_lightning{name = "lightning", position = {c.x + 4, c.wagon.position.y}}
            end
            if tick == 199 then c.moving = hidden(c.wagon).energy end
            if tick == 200 then drive(c.wagon, 0) end
        end,
        check = function(c)
            check("lightning charges the accumulator wagon", c.stored > 1e6, c.stored)
            check("also while moving", c.moving > 0, c.moving)
        end},
    {name = "Aquilo: everything freezes without heat", ticks = 420, planet = "aquilo",
        build = function(x, c)
            track(x) power(x, 0)
            c.wagons = {}
            local y = -38
            for _, name in ipairs(FREEZING) do
                if y > 34 then break end
                c.wagons[#c.wagons + 1] = put(name, x, y)
                y = y + 7
            end
            c.building = put("foundry", x - 8, 0)
        end,
        check = function(c)
            check("a building freezes", c.building.frozen)
            check_frozen(c.wagons, true)
        end},
    {name = "Aquilo: the other wagons freeze", ticks = 420, planet = "aquilo",
        build = function(x, c)
            track(x) power(x, 0)
            c.wagons = {}
            for i = 12, #FREEZING do c.wagons[#c.wagons + 1] = i <= 22 and put(FREEZING[i], x, -38 + (i - 12) * 7) or nil end
        end,
        check = function(c) check_frozen(c.wagons, true) end},
    {name = "Aquilo: the rest of the wagons freeze", ticks = 420, planet = "aquilo",
        build = function(x, c)
            track(x) power(x, 0)
            c.wagons = {}
            for i = 23, #FREEZING do c.wagons[#c.wagons + 1] = put(FREEZING[i], x, -38 + (i - 23) * 7) end
        end,
        check = function(c) check_frozen(c.wagons, true) end},
    {name = "Aquilo: a frozen machine does nothing", ticks = 600, planet = "aquilo",
        build = function(x, c)
            track(x)
            c.wagons = {}
            for i, name in ipairs({"power-plant-wagon", "assembler-wagon", "accumulator-wagon", "beacon-wagon", "roboport-wagon", "defense-wagon", "lab-wagon"}) do
                c.wagons[name] = put(name, x, -38 + i * 7)
            end
            c.load = load_of(x, -31, 1e6)
            put("medium-electric-pole", x + 2, -29)
            hidden(c.wagons["power-plant-wagon"]).insert{name = "coal", count = 5}
            hidden(c.wagons["assembler-wagon"]).set_recipe("iron-gear-wheel")
            hidden(c.wagons["assembler-wagon"]).insert{name = "iron-plate", count = 50}
            cargo(c.wagons["roboport-wagon"]).insert{name = "construction-robot", count = 10}
        end,
        check = function(c)
            local plant = hidden(c.wagons["power-plant-wagon"])
            check("the generator burns nothing", plant.get_item_count("coal") == 5, plant.get_item_count("coal"))
            check("and gives no power", c.load.energy == 0, c.load.energy)
            check("the assembler makes nothing", hidden(c.wagons["assembler-wagon"]).products_finished == 0)
            check("the roboport is closed", c.wagons["roboport-wagon"].logistic_cell == nil)
            check("the robots are in the wagon", cargo(c.wagons["roboport-wagon"]).get_item_count("construction-robot") == 10)
            for name, wagon in pairs(c.wagons) do log("SMOKE INFO status of " .. name .. ": " .. tostring(status_of(hidden(wagon)))) end
        end},
    {name = "Aquilo: a locomotive heats its train", ticks = 3000, planet = "aquilo",
        build = function(x, c)
            track(x) power(x, 0)
            c.locomotive, c.wagon, c.guns = put("locomotive", x, -20), put("assembler-wagon", x, -13), put("artillery-wagon", x, -6)
            c.roboport = put("roboport-wagon", x, 1)
            c.train = {c.locomotive, c.wagon, c.guns, c.roboport}
        end,
        each = function(c, tick)
            if tick == 300 then
                check_frozen(c.train, true)
                check("artillery does not aim", not c.guns.artillery_auto_targeting)
                c.locomotive.burner.inventory.insert{name = "coal", count = 5} -- 20 MJ: 4 carriages to about 60 degrees
            end
            if tick == 900 then
                check_frozen(c.train, false)
                check("artillery aims again", c.guns.artillery_auto_targeting)
                check("the roboport is open", c.roboport.logistic_cell ~= nil)
                check("the coal is burnt", c.locomotive.burner.inventory.is_empty())
            end
        end,
        check = function(c)
            check_frozen({c.wagon, c.guns, c.roboport}, true)
        end},
    {name = "Aquilo: a train of the game", ticks = 900, planet = "aquilo",
        build = function(x, c)
            track(x)
            c.locomotive, c.wagon = put("locomotive", x, -10), put("cargo-wagon", x, -3)
            c.locomotive.burner.inventory.insert{name = "coal", count = 50}
        end,
        check = function(c)
            local left = c.locomotive.burner.inventory.get_item_count("coal")
            -- 2 carriages: 17 MJ to 100 degrees, then 100 kW for the rest of 15 seconds
            check("burns fuel for heat while it stands", left >= 43 and left <= 46, left)
            check_frozen({c.locomotive, c.wagon}, false)
        end},
    {name = "Aquilo: a frozen train stops, frozen wagons roll", ticks = 700, planet = "aquilo",
        build = function(x, c)
            track(x)
            c.locomotive, c.wagon = put("locomotive", x, -30), put("cargo-wagon", x, -23)
        end,
        each = function(c, tick)
            if tick == 300 then
                c.from = c.wagon.position.y
                drive(c.wagon, c.wagon.train.front_stock == c.locomotive and -0.25 or 0.25)
            end
            if tick == 330 then c.speed = math.abs(c.wagon.train.speed) end
        end,
        check = function(c)
            local way = math.abs(c.wagon.position.y - c.from)
            check("slows down", c.speed and c.speed < 0.22 and c.speed > 0.1, c.speed)
            check("and stands", c.wagon.train.speed == 0 and way > 5 and way < 25, way)
        end},
    {name = "Aquilo: heat pipes beside a train", ticks = 900, planet = "aquilo",
        build = function(x, c)
            track(x)
            c.near, c.far = put("assembler-wagon", x, -20), put("assembler-wagon", x, 20)
            c.pipes = {}
            for y = -22, -18 do
                c.pipes[#c.pipes + 1] = put("heat-pipe", x + 1.5, y + 0.5)
                c.pipes[#c.pipes].temperature = 500
            end
        end,
        each = function(c, tick)
            if tick == 899 then c.temperature = c.pipes[3].temperature end
        end,
        check = function(c)
            check_frozen({c.near}, false)
            check_frozen({c.far}, true)
            check("the pipes give their heat", c.temperature < 499 and c.temperature > 400, c.temperature)
        end},
    {name = "Aquilo: wagons that heat", ticks = 900, planet = "aquilo",
        build = function(x, c)
            track(x)
            c.trains = {}
            for i, entry in ipairs({{"reactor-wagon", "uranium-fuel-cell"}, {"heating-tower-wagon", "coal"}}) do
                local y = -35 + (i - 1) * 40
                local locomotive, heater = put("locomotive", x, y), put(entry[1], x, y + 7)
                locomotive.burner.inventory.insert{name = "coal", count = 50}
                cargo(heater).insert{name = entry[2], count = 10} -- on its way through the frozen wagon
                c.trains[i] = {locomotive = locomotive, heater = heater, fuel = entry[2], all = {locomotive, heater, put("foundry-wagon", x, y + 14)}}
            end
        end,
        each = function(c, tick)
            if tick == 300 then
                for _, train in ipairs(c.trains) do train.coal = train.locomotive.burner.inventory.get_item_count("coal") end
            end
        end,
        check = function(c)
            for _, train in ipairs(c.trains) do
                check_frozen(train.all, false)
                local coal = train.locomotive.burner.inventory.get_item_count("coal")
                check(train.heater.name .. " heats in place of the locomotive", coal == train.coal, {train.coal, coal})
            end
        end},
    {name = "where wagons can be built", ticks = 1,
        build = function(_, c)
            local function can(planet, name)
                local place = game.surfaces["test-" .. planet]
                return place.can_place_entity{name = name, position = {c.free, 0}, direction = D.north, force = "player", build_check_type = defines.build_check_type.manual}
            end
            c.can = can
        end,
        check = function(c)
            for planet, wanted in pairs({nauvis = {true, true, true}, gleba = {false, true, true}, vulcanus = {false, false, true}}) do
                surface = game.surfaces["test-" .. planet]
                c.free = planet == "nauvis" and -130 or -40
                for y = -9, 9, 2 do put("straight-rail", c.free + 1, y) end
                c.free = c.free + 1
                local got = {c.can(planet, "biolab-wagon"), c.can(planet, "agricultural-wagon"), c.can(planet, "foundry-wagon")}
                check("biolab, agricultural and foundry wagon on " .. planet, serpent.line(got) == serpent.line(wanted), got)
            end
        end},
    {name = "quality and upgrade", ticks = 120,
        build = function(x, c)
            track(x) power(x, 0)
            c.foundry, c.tower, c.collector = put("foundry-wagon", x, 0), put("agricultural-wagon", x, 7), put("lightning-wagon", x, 14)
            hidden(c.foundry).set_recipe("casting-iron")
            hidden(c.foundry).insert{name = "speed-module", count = 3}
            hidden(c.tower).insert{name = "tree-seed", count = 9}
        end,
        each = function(c, tick)
            if tick ~= 60 then return end
            c.seeds = hidden(c.tower).get_item_count("tree-seed")
            for _, key in pairs({"foundry", "tower", "collector"}) do
                c[key].order_upgrade{target = {name = c[key].name, quality = "legendary"}, force = "player"}
                c[key] = c[key].apply_upgrade()
            end
            check("seeds stay", hidden(c.tower).get_item_count("tree-seed") == c.seeds, {c.seeds, hidden(c.tower).get_item_count("tree-seed")})
        end,
        check = function(c)
            local machine = hidden(c.foundry)
            check("legendary foundry", math.abs(machine.prototype.get_crafting_speed("legendary") - 10) < 0.01 and machine.quality.name == "legendary", machine.crafting_speed)
            check("keeps recipe and modules", machine.get_recipe() and machine.get_recipe().name == "casting-iron" and machine.get_module_inventory().get_item_count("speed-module") == 3)
        end}
}

local GROUND = {nauvis = "lab-dark-1", vulcanus = "volcanic-ash-flats", gleba = "natural-yumako-soil", fulgora = "fulgoran-dust", aquilo = "refined-concrete"}

local function prepare(planet, width)
    surface = planet == "nauvis" and game.create_surface("test-nauvis") or game.planets[planet].create_surface()
    if planet ~= "nauvis" then surface.name = "test-" .. planet end
    surface.request_to_generate_chunks({0, 0}, math.ceil(width / 32) + 1)
    surface.force_generate_chunk_requests()
    for _, entity in pairs(surface.find_entities()) do if entity.valid then entity.destroy() end end
    local tiles = {}
    for x = -width, width do for y = -50, 50 do tiles[#tiles + 1] = {name = GROUND[planet], position = {x, y}} end end
    surface.set_tiles(tiles)
    for _, entity in pairs(surface.find_entities()) do if entity.valid then entity.destroy() end end
    surface.always_day = true
end

script.on_event(defines.events.on_tick, function()
    storage.tick = (storage.tick or 0) + 1
    local tick = storage.tick
    if tick == 1 then
        storage.cases, storage.x = {}, {}
        local next_x = {}
        local count = {}
        for _, case in ipairs(CASES) do count[case.planet or "nauvis"] = (count[case.planet or "nauvis"] or 0) + 1 end
        for planet in pairs(GROUND) do
            prepare(planet, count[planet] * 10 + 40)
            next_x[planet] = -count[planet] * 10 + 1
        end
        for _, recipe in pairs(game.forces.player.recipes) do recipe.enabled = true end
        for i, case in ipairs(CASES) do
            local planet = case.planet or "nauvis"
            storage.x[i] = next_x[planet]
            next_x[planet] = next_x[planet] + 20
        end
    end
    local last = 0
    for i, case in ipairs(CASES) do
        surface = game.surfaces["test-" .. (case.planet or "nauvis")]
        last = math.max(last, case.ticks)
        if tick == 1 then
            log("SMOKE INFO " .. case.name)
            storage.cases[i] = {}
            case.build(storage.x[i], storage.cases[i])
        end
        if case.each then case.each(storage.cases[i], tick) end
        if tick == case.ticks then
            log("SMOKE INFO " .. case.name)
            case.check(storage.cases[i], storage.x[i])
        end
        if case.after and tick == case.ticks + 5 then case.after(storage.cases[i]) end
    end
    if tick == last + 10 then log("SMOKE DONE") end
end)
