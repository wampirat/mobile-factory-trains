-- Development-only test of single rules, each on its own track. Run it through dev/test.ps1.
local D, INV = defines.direction, defines.inventory
local surface
local LENGTH = 40 -- half of a track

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

local function track(x, elevated)
    for y = -LENGTH + 1, LENGTH - 1, 2 do
        if elevated and (y + LENGTH - 1) % 8 == 0 then put("rail-support", x, y) end
        put(elevated and "elevated-straight-rail" or "straight-rail", x, y)
    end
end

-- A track to the south with a bend to the east and back
local function bend(x)
    local rail = put("straight-rail", x, -LENGTH + 1)
    local rail_end = rail.get_rail_end(defines.rail_direction.front)
    if rail_end.location.direction ~= D.south then rail_end = rail.get_rail_end(defines.rail_direction.back) end
    local connection = {[0] = defines.rail_connection_direction.straight, [1] = defines.rail_connection_direction.right, [15] = defines.rail_connection_direction.left}
    for _, turn in ipairs({0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 15, 15, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0}) do
        for _, next_rail in pairs(rail_end.get_rail_extensions("rail")) do
            if (next_rail.goal.direction - rail_end.location.direction) % 16 == turn then
                put(next_rail.name, next_rail.position.x or next_rail.position[1], next_rail.position.y or next_rail.position[2], {direction = next_rail.direction})
                break
            end
        end
        rail_end.move_forward(connection[turn])
    end
end

-- How far the game draws a wagon from where it draws a newly built one at the same position
local function slip(wagon)
    local drawn, position, angle = wagon.draw_data, wagon.position, wagon.draw_data.orientation * 2 * math.pi
    local shift = 51 / 64 * math.cos(angle) -- vertical_selection_shift of cargo and fluid wagons
    return drawn.position.x - position.x + shift * math.sin(angle), drawn.position.y - position.y - shift * math.cos(angle)
end

local function power(x, y)
    local source = put("electric-energy-interface", x + 8, y)
    source.power_production, source.electric_buffer_size, source.energy = 1e7, 1e9, 1e9
    put("substation", x + 6, y)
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

local function ground_count(x, item)
    local count = 0
    for _, entity in pairs(surface.find_entities_filtered{type = "item-entity", area = {{x - 9, -LENGTH}, {x + 9, LENGTH}}}) do
        if entity.stack.name == item then count = count + entity.stack.count end
    end
    return count
end

local function count_hidden(x)
    local names = {"train-power-pole-slave", "train-combinator-slave"}
    for name in pairs(prototypes.entity) do if name:find("%-wagon%-slave") or name == "beacon-wagon-relay" then names[#names + 1] = name end end
    return surface.count_entities_filtered{name = names, area = {{x - 9, -LENGTH}, {x + 9, LENGTH}}}
end

local function cargo(wagon) return wagon.get_inventory(INV.cargo_wagon) end

-- build(x, case) at the start, then check(case, x) after so many ticks. case.each runs every tick
-- The hidden machine of a reactor wagon has another name when it has neighbours
local function reactor_of(wagon)
    return surface.find_entities_filtered{type = "burner-generator", position = wagon.position, radius = 2}[1]
end

local function curve_case(names)
    return {name = "coupled train after a curve: " .. names[1], ticks = 400,
        build = function(x, c)
            bend(x - 4)
            c.wagons = {}
            for i, name in ipairs(names) do c.wagons[i] = put(name, x - 4, -42 + i * 7) end
            check("one train", #c.wagons[1].train.carriages == 3)
        end,
        each = function(c)
            local train = c.wagons[1].train
            for _, wagon in ipairs(c.wagons) do
                local x, y = slip(wagon)
                c.stopped = c.stopped or x * x + y * y > 0.06
            end
            train.manual_mode = true
            train.speed = c.stopped and 0 or train.front_stock == c.wagons[3] and 0.23 or -0.23 -- to the south
        end,
        check = function(c)
            check("the game draws the wagons beside their position", c.stopped)
            for _, wagon in ipairs(c.wagons) do
                local x, y = slip(wagon)
                local p, m = wagon.position, hidden(wagon).position
                check(wagon.name .. ": machine is where the wagon is drawn", math.abs(m.x - p.x - x) < 0.02 and math.abs(m.y - p.y - y) < 0.02, {x, y, m.x - p.x, m.y - p.y})
                local count, wrong = 0, 0
                for _, object in pairs(rendering.get_all_objects("mobile-factory-trains")) do
                    if object.type == "animation" and object.target.entity == wagon and object.orientation_target then
                        local offset = object.target.offset or {0, 0}
                        count = count + 1
                        if math.abs((offset.x or offset[1]) - x) > 0.02 or math.abs((offset.y or offset[2]) - y) > 0.02 then wrong = wrong + 1 end
                    end
                end
                check(wagon.name .. ": and so are its parts", count > 0 and wrong == 0, {count, wrong})
            end
        end}
end

local CASES = {
    {name = "mixed deposit without cargo wagon", ticks = 2400,
        build = function(x, c)
            for dx = -3, 2 do for y = -3, 2 do put((dx + y) % 2 == 0 and "iron-ore" or "copper-ore", x + dx, y, {amount = 10000}) end end
            track(x) power(x, 0)
            c.wagon = put("mining-wagon", x, 0)
        end,
        check = function(c)
            local iron, copper = cargo(c.wagon).get_item_count("iron-ore"), cargo(c.wagon).get_item_count("copper-ore")
            check("mines both ores", iron > 0 and copper > 0 and iron + copper > 12, {iron, copper})
        end},
    {name = "drills only work on level ground", elevated = true, ticks = 700,
        build = function(x, c)
            put("rail-ramp", x, -20) -- up to the north
            for y = -39, -29, 2 do put("elevated-straight-rail", x, y) end
            for y = -11, 39, 2 do put("straight-rail", x, y) end
            put("rail-support", x, -38)
            power(x, -34) power(x, -20) power(x, 0) power(x, 20)
            put("crude-oil", x, 20, {amount = 3000000})
            for _, y in pairs({-34, -20, 0}) do
                for dx = -3, 2 do for dy = -3, 2 do put("iron-ore", x + dx, y + dy, {amount = 10000}) end end
            end
            c.wagons = {up = put("mining-wagon", x, -34), ramp = put("mining-wagon", x, -20), ground = put("mining-wagon", x, 0), pump = put("pumpjack-wagon", x, 20)}
        end,
        each = function(c, tick)
            local ground, pump = c.wagons.ground, c.wagons.pump
            local function ore() return cargo(ground).get_item_count("iron-ore") end
            if tick == 300 then
                c.mined, c.pumped = ore(), hidden(pump).get_fluid_count()
                c.stood = hidden(ground).status == defines.entity_status.working and hidden(pump).status == defines.entity_status.working
            end
            -- The game does not say that a script moves a train in manual mode, so the mod may see it only 15 ticks later
            if tick > 300 and tick < 500 then
                for _, wagon in pairs({ground, pump}) do
                    if tick > 317 and hidden(wagon).status ~= defines.entity_status.disabled_by_script then c.wrong = {tick, wagon.name, hidden(wagon).status} end
                    wagon.train.manual_mode = true
                    wagon.train.speed = tick % 20 < 10 and 0.05 or -0.05 -- back and forth over the deposit
                end
            end
            if tick == 320 then c.start = ore() end
            if tick == 499 then
                c.moving = ore()
                ground.train.speed, pump.train.speed = 0, 0
            end
        end,
        check = function(c)
            local ore, oil = cargo(c.wagons.ground).get_item_count("iron-ore"), hidden(c.wagons.pump).get_fluid_count()
            check("mines and pumps while standing", c.stood and c.mined > 0 and c.pumped > 0, {c.mined, c.pumped})
            check("stops while moving", not c.wrong and c.moving == c.start, {c.wrong or "ok", c.start, c.moving})
            check("goes on after it", ore > c.moving and oil > c.pumped, {c.moving, ore, c.pumped, oil})
            for _, key in pairs({"up", "ramp"}) do
                local wagon = c.wagons[key]
                check("no ore: " .. key, cargo(wagon).is_empty() and hidden(wagon).status == defines.entity_status.disabled_by_script, {wagon.draw_data.height, wagon.draw_data.slope})
            end
        end},
    {name = "icon for missing resources", ticks = 700,
        -- The game shows it over drills with the status no_minable_resources, and not over those that are switched off
        build = function(x, c)
            track(x)
            power(x, 20) power(x, 0) power(x, -20)
            put("iron-ore", x - 1.5, 0.5, {amount = 1})
            put("uranium-ore", x - 1.5, 20.5, {amount = 100})
            c.wagons = {used_up = put("mining-wagon", x, 0), nothing = put("mining-wagon", x, -10), oil = put("pumpjack-wagon", x, -20), fluid = put("mining-wagon", x, 20)}
            c.no_power = put("mining-wagon", x, 35)
        end,
        each = function(c, tick)
            local wagon = c.wagons.used_up
            if tick == 300 then
                c.status = {}
                for key, other in pairs(c.wagons) do c.status[key] = hidden(other).status end
                c.status.no_power = hidden(c.no_power).status
            end
            if tick >= 300 and tick < 340 then
                wagon.train.manual_mode = true
                wagon.train.speed = -0.05
                if tick > 317 and hidden(wagon).status ~= defines.entity_status.disabled_by_script then c.wrong = {tick, hidden(wagon).status} end
            elseif tick == 340 then
                wagon.train.speed = 0
            elseif tick > 341 and hidden(wagon).status == defines.entity_status.no_minable_resources then
                c.wrong = {tick, "after it moved"}
            end
        end,
        check = function(c)
            local S = defines.entity_status
            check("shown where the ore ran out", c.status.used_up == S.no_minable_resources, c.status.used_up)
            check("not shown where there was none", c.status.nothing == S.disabled_by_script and c.status.oil == S.disabled_by_script, c.status)
            check("not shown while moving and after it", not c.wrong and hidden(c.wagons.used_up).status == S.disabled_by_script, c.wrong)
            check("other warnings stay", c.status.fluid == S.missing_required_fluid and c.status.no_power == S.no_power, c.status)
        end},
    {name = "drill looks for ore only at a stop", ticks = 600,
        build = function(x, c)
            track(x) power(x, 0)
            c.wagon = put("mining-wagon", x, 0)
        end,
        each = function(c, tick)
            local wagon = c.wagon
            if tick == 30 then
                local p = wagon.position
                for dx = -1, 1 do for dy = -8, 1 do put("iron-ore", p.x + dx, p.y + dy, {amount = 1000}) end end
            elseif tick == 200 then
                c.before = hidden(wagon).status
            elseif tick > 200 and tick < 240 then
                wagon.train.manual_mode = true
                wagon.train.speed = -0.05
            elseif tick == 240 then
                wagon.train.speed = 0
            end
        end,
        check = function(c)
            check("not while it stands", c.before == defines.entity_status.disabled_by_script, c.before)
            check("at the next stop", cargo(c.wagon).get_item_count("iron-ore") > 0, hidden(c.wagon).status)
        end},
    {name = "wagon mined with a full machine", ticks = 60,
        build = function(x, c)
            track(x)
            c.wagon, c.tender = put("assembler-wagon", x, 0), put("tender-wagon", x, 20)
            local machine = hidden(c.wagon)
            machine.set_recipe("iron-gear-wheel")
            machine.get_inventory(INV.crafter_input).insert{name = "iron-plate", count = 8}
            machine.insert{name = "speed-module", count = 2}
            hidden(c.tender).insert{name = "coal", count = 77}
            c.tender.insert{name = "wood", count = 5}
            put("cargo-wagon", x, 27)
        end,
        check = function(c, x)
            local got = game.create_inventory(50)
            check("wagon can be mined", c.wagon.mine{inventory = got, raise_destroyed = true})
            check("ingredients and modules are kept", got.get_item_count("iron-plate") + ground_count(x, "iron-plate") == 8
                and got.get_item_count("speed-module") + ground_count(x, "speed-module") == 2, got.get_contents())
            c.tender.die()
            check("a destroyed tender drops its fuel", ground_count(x, "coal") == 77 and ground_count(x, "wood") == 5, {ground_count(x, "coal"), ground_count(x, "wood")})
        end},
    {name = "wagon mined by robots", ticks = 1500,
        build = function(x, c)
            track(x) power(x, 0)
            c.wagon = put("tender-wagon", x, 0)
            hidden(c.wagon).insert{name = "coal", count = 77}
            put("roboport", x - 5, 8).insert{name = "construction-robot", count = 5}
            put("substation", x + 6, 8)
            c.chest = put("storage-chest", x - 5, 11)
            c.wagon.order_deconstruction("player")
        end,
        check = function(c, x)
            local coal = c.chest.get_inventory(INV.chest).get_item_count("coal")
            for _, robot in pairs(surface.find_entities_filtered{type = "construction-robot", area = {{x - 9, -LENGTH}, {x + 9, LENGTH}}}) do
                coal = coal + robot.get_inventory(INV.robot_cargo).get_item_count("coal")
            end
            check("wagon is gone", not c.wagon.valid)
            check("coal is kept", coal + ground_count(x, "coal") == 77, {coal, ground_count(x, "coal")})
            check("nothing hidden is left", count_hidden(x) == 0, count_hidden(x))
        end},
    {name = "wagon removed by a script without a word", ticks = 30,
        build = function(x, c)
            track(x)
            c.wagon = put("lab-wagon", x, 0)
            check("hidden entities of one wagon", count_hidden(x) == 3, count_hidden(x))
            c.wagon.destroy()
        end,
        check = function(_, x) check("nothing hidden is left", count_hidden(x) == 0, count_hidden(x)) end},
    {name = "train without wagons of the mod", ticks = 30,
        build = function(x, c)
            track(x)
            c.a, c.b = put("cargo-wagon", x, 0), put("fluid-wagon", x, 7)
            check("nothing hidden", count_hidden(x) == 0, count_hidden(x))
            c.lab = put("lab-wagon", x, 14)
            check("hidden entities after coupling a lab", count_hidden(x) == 7, count_hidden(x))
            c.lab.destroy()
        end,
        check = function(_, x) check("nothing hidden after removing it", count_hidden(x) == 0, count_hidden(x)) end},
    {name = "split train", ticks = 30,
        build = function(x, c)
            track(x)
            c.a, c.middle, c.b = put("lab-wagon", x, 0), put("cargo-wagon", x, 7), put("radar-wagon", x, 14)
            local pole = "train-power-pole-slave"
            check("one power network", hidden(c.a, pole).electric_network_id == hidden(c.b, pole).electric_network_id)
            c.middle.destroy()
        end,
        check = function(c)
            local pole = "train-power-pole-slave"
            check("two power networks after the split", hidden(c.a, pole).electric_network_id ~= hidden(c.b, pole).electric_network_id)
        end},
    {name = "pole next to a train", ticks = 30,
        build = function(x, c)
            track(x)
            c.wagon = put("lab-wagon", x, 0)
            c.pole = put("medium-electric-pole", x + 4, 0)
        end,
        check = function(c)
            check("does not connect to it", c.pole.get_wire_connector(defines.wire_connector_id.pole_copper, true).connection_count == 0)
        end},
    {name = "pumpjack leaves its well", ticks = 400,
        build = function(x, c)
            put("crude-oil", x, 30, {amount = 3000000})
            track(x)
            c.wagon, c.tank = put("pumpjack-wagon", x, 30), put("fluid-wagon", x, 23)
            c.source = put("power-plant-wagon", x, 16)
            hidden(c.source).insert{name = "coal", count = 50}
        end,
        each = function(c, tick)
            if tick == 150 then check("pumps on the well", c.tank.get_fluid_count() > 0, c.tank.get_fluid_count()) end
            if tick > 150 and tick < 250 then c.wagon.train.manual_mode = true c.wagon.train.speed = 0.2 * (c.dir or 1) end
            if tick == 170 and c.wagon.position.y > 30 then c.dir = -1 end
            if tick == 250 then c.wagon.train.speed = 0 end
            if tick == 330 then c.before = c.tank.get_fluid_count() end
        end,
        check = function(c)
            check("train left the well", c.wagon.position.y < 24, c.wagon.position.y)
            check("no oil from a distance", c.tank.get_fluid_count() == c.before, {c.before, c.tank.get_fluid_count()})
        end},
    {name = "coal liquefaction", ticks = 1500,
        build = function(x, c)
            track(x) power(x, 0)
            c.wagon, c.coal = put("refinery-wagon", x, 0), put("cargo-wagon", x, 7)
            c.heavy, c.steam = put("fluid-wagon", x, 14), put("fluid-wagon", x, 21)
            c.tanks = {c.heavy, put("fluid-wagon", x, 28), put("fluid-wagon", x, -7)}
            hidden(c.wagon).set_recipe("coal-liquefaction")
            c.coal.insert{name = "coal", count = 200}
            c.heavy.insert_fluid{name = "heavy-oil", amount = 100}
            c.steam.insert_fluid{name = "steam", amount = 5000, temperature = 500}
        end,
        check = function(c)
            local machine = hidden(c.wagon)
            check("crafts", machine.products_finished > 1, machine.products_finished)
            local heavy = machine.get_fluid_count("heavy-oil")
            for _, tank in pairs(c.tanks) do heavy = heavy + tank.get_fluid_count("heavy-oil") end
            check("more heavy oil than before", heavy > 100, heavy)
            local steam
            for i = 1, machine.fluids_count do
                local fluid = machine.get_fluid(i)
                if fluid and fluid.name == "steam" then steam = fluid.temperature end
            end
            check("steam stays hot", steam == 500, steam)
        end},
    {name = "crafting modules", ticks = 200,
        build = function(x, c)
            track(x) power(x, 0)
            c.wagon, c.cargo = put("assembler-wagon", x, 0), put("cargo-wagon", x, 7)
            hidden(c.wagon).set_recipe("speed-module-2")
            c.cargo.insert{name = "speed-module", count = 50}
        end,
        check = function(c)
            local machine = hidden(c.wagon)
            check("ingredients are not put in the module slots", machine.get_module_inventory().is_empty())
            check("ingredients for four crafts", machine.get_inventory(INV.crafter_input).get_item_count("speed-module") == 16,
                machine.get_inventory(INV.crafter_input).get_contents())
        end},
    {name = "cargo space only where items are used or made", ticks = 1,
        build = function() end,
        check = function()
            local without = {["accumulator-wagon"] = true, ["lightning-wagon"] = true, ["beacon-wagon"] = true, ["defense-wagon"] = true, ["radar-wagon"] = true}
            for name, wagon in pairs(prototypes.get_entity_filtered{{filter = "type", type = "cargo-wagon"}}) do
                if prototypes.entity[name .. "-slave"] then
                    local slots = wagon.get_inventory_size(INV.cargo_wagon) or 0
                    check(name, (slots == 0) == (without[name] == true), slots)
                end
            end
        end},
    {name = "own cargo first", ticks = 60,
        build = function(x, c)
            track(x)
            c.cargo, c.wagon = put("cargo-wagon", x, -7), put("assembler-wagon", x, 0)
            hidden(c.wagon).set_recipe("iron-gear-wheel")
            c.cargo.insert{name = "iron-plate", count = 50}
            c.wagon.insert{name = "iron-plate", count = 50}
        end,
        check = function(c)
            check("takes its own", cargo(c.wagon).get_item_count() == 42 and cargo(c.cargo).get_item_count() == 50, {cargo(c.wagon).get_item_count(), cargo(c.cargo).get_item_count()})
        end},
    {name = "assembler tiers", ticks = 300,
        build = function(x, c)
            track(x)
            c.wagons = {}
            for i, name in ipairs({"assembler-wagon-1", "assembler-wagon-2", "assembler-wagon"}) do
                c.wagons[i] = put(name, x, (i - 2) * 7)
                c.wagons[i].insert{name = "iron-plate", count = 50}
                hidden(c.wagons[i]).set_recipe("iron-gear-wheel")
            end
            c.plant = put("power-plant-wagon", x, 14)
            hidden(c.plant).insert{name = "coal", count = 50}
        end,
        check = function(c)
            for i, tier in ipairs({{0.5, 0, 0}, {0.75, 2, 2}, {1.25, 4, 2}}) do
                local machine = hidden(c.wagons[i])
                local slots = machine.get_module_inventory()
                check("tier " .. i, machine.crafting_speed == tier[1] and (slots and #slots or 0) == tier[2] and #machine.prototype.fluidbox_prototypes == tier[3]
                    and machine.products_finished > 0, {machine.crafting_speed, slots and #slots or 0, #machine.prototype.fluidbox_prototypes, machine.products_finished})
            end
        end},
    {name = "reactor", ticks = 300,
        build = function(x, c)
            track(x)
            c.reactor, c.furnace, c.cargo = put("reactor-wagon", x, -7), put("furnace-wagon", x, 0), put("cargo-wagon", x, 7)
            c.reactor.insert{name = "uranium-fuel-cell", count = 2}
            c.cargo.insert{name = "uranium-fuel-cell", count = 10}
            c.cargo.insert{name = "iron-ore", count = 50}
            hidden(c.furnace).set_recipe("iron-plate")
            hidden(c.reactor).burner.burnt_result_inventory.insert{name = "depleted-uranium-fuel-cell", count = 3}
        end,
        check = function(c)
            local burner = hidden(c.reactor).burner
            check("own cells first, then from cargo wagons", cargo(c.reactor).is_empty() and cargo(c.cargo).get_item_count("uranium-fuel-cell") < 10, cargo(c.cargo).get_contents())
            check("no more cells than needed", burner.inventory.get_item_count() == 5, burner.inventory.get_contents())
            check("spent cells in cargo wagon", cargo(c.cargo).get_item_count("depleted-uranium-fuel-cell") == 3, cargo(c.cargo).get_contents())
            check("powers the train", hidden(c.furnace).products_finished > 0, hidden(c.furnace).products_finished)
        end},
    {name = "reactor without cargo wagon", ticks = 60,
        build = function(x, c)
            track(x)
            c.reactor = put("reactor-wagon", x, 0)
            hidden(c.reactor).burner.burnt_result_inventory.insert{name = "depleted-uranium-fuel-cell", count = 3}
        end,
        check = function(c)
            check("spent cells in its own cargo", cargo(c.reactor).get_item_count("depleted-uranium-fuel-cell") == 3, cargo(c.reactor).get_contents())
        end},
    {name = "reactor bonus", ticks = 200,
        build = function(x, c)
            track(x)
            c.reactors = {}
            for i = 1, 3 do
                c.reactors[i] = put("reactor-wagon", x, (i - 2) * 7)
                c.reactors[i].insert{name = "uranium-fuel-cell", count = 1}
            end
            local load = surface.create_entity{name = "electric-energy-interface", position = {x + 4, 0}, force = "player"}
            load.power_production, load.power_usage, load.electric_buffer_size = 0, 100e6 / 60, 100e6
            c.load = load
        end,
        each = function(c, tick)
            local function made(name)
                local pole = surface.find_entities_filtered{name = "train-power-pole-slave", position = c.reactors[2].position, radius = 2}[1]
                return pole.electric_network_statistics.output_counts[name] or 0
            end
            if tick == 50 then c.before = {made("reactor-wagon-slave-1"), made("reactor-wagon-slave-2")} end
            if tick == 100 then
                c.made = {made("reactor-wagon-slave-1"), made("reactor-wagon-slave-2")}
                for i = 1, 2 do c.made[i] = math.floor((c.made[i] - c.before[i]) / 50 * 60 / 1e6 + 0.5) end -- megawatts
                for _, wagon in ipairs(c.reactors) do c.fuel = (c.fuel or 0) + reactor_of(wagon).burner.remaining_burning_fuel end
                c.reactors[1].disconnect_rolling_stock(defines.rail_direction.front)
                c.reactors[1].disconnect_rolling_stock(defines.rail_direction.back)
            end
        end,
        check = function(c)
            check("100% for each neighbour", c.made[1] == 40 and c.made[2] == 30, c.made) -- both ends together, and the middle
            local names, fuel = {}, 0
            for i, wagon in ipairs(c.reactors) do
                names[i] = reactor_of(wagon).name
                fuel = fuel + reactor_of(wagon).burner.remaining_burning_fuel
            end
            check("less after uncoupling", serpent.line(names) == serpent.line({"reactor-wagon-slave", "reactor-wagon-slave-1", "reactor-wagon-slave-1"}), names)
            check("the burning cells are kept", fuel < c.fuel and fuel > 0.98 * c.fuel, {c.fuel, fuel})
        end},
    {name = "reactor explosion", ticks = 4400,
        build = function(_, c)
            for _, key in ipairs({"hot", "warm", "cold"}) do -- each on its own surface, far from the other cases
                local place = game.create_surface("reactor-" .. key, {width = 128, height = 128, default_enable_all_autoplace_controls = false,
                    autoplace_settings = {entity = {treat_missing_as_default = false}, decorative = {treat_missing_as_default = false}}})
                place.request_to_generate_chunks({0, 0}, 2)
                place.force_generate_chunk_requests()
                local tiles = {}
                for x = -60, 60 do for y = -60, 60 do tiles[#tiles + 1] = {name = "lab-dark-1", position = {x, y}} end end
                place.set_tiles(tiles)
                for _, entity in pairs(place.find_entities()) do entity.destroy() end
                local function add(name, x, y) return place.create_entity{name = name, position = {x, y}, force = "player", raise_built = true} end
                for y = -9, 9, 2 do add("straight-rail", 1, y) end
                local wagon = add("reactor-wagon", 1, 0)
                wagon.insert{name = "uranium-fuel-cell", count = 5}
                if key ~= "cold" then
                    local load = add("electric-energy-interface", 5, 0)
                    load.power_production, load.power_usage, load.electric_buffer_size = 0, (key == "hot" and 100e6 or 4e6) / 60, key == "hot" and 100e6 or 1e5
                end
                c[key] = {wagon = wagon, chest = add("steel-chest", 11, 0)}
            end
        end,
        each = function(c, tick)
            if tick == 4200 then
                c.hot.wagon.die()
                c.warm.wagon.die()
                c.cold.wagon.die()
            end
        end,
        check = function(c)
            check("a hot reactor explodes", not c.hot.chest.valid)
            check("one at 40% of its power does not", c.warm.chest.valid)
            check("a cold one does not", c.cold.chest.valid)
        end},
    {name = "roboport wagon", ticks = 1500,
        build = function(x, c)
            track(x)
            c.wagon, c.cargo, c.source = put("roboport-wagon", x, 0), put("cargo-wagon", x, 7), put("power-plant-wagon", x, 14)
            hidden(c.source).insert{name = "coal", count = 50}
            c.wagon.insert{name = "construction-robot", count = 10}
            c.cargo.insert{name = "wooden-chest", count = 50}
            c.cargo.insert{name = "repair-pack", count = 50}
            for i = 0, 5 do put("entity-ghost", x + 6, i + 8, {inner_name = "wooden-chest"}) end
            -- A network of the player around it, with robots but nothing to build with
            c.port = put("roboport", x - 5, 8)
            c.port.insert{name = "construction-robot", count = 5}
        end,
        check = function(c)
            local own, other = c.wagon.logistic_cell.logistic_network, c.port.logistic_network
            check("network of its own", own.network_id ~= other.network_id and #own.cells == 1 and #other.cells == 1)
            check("robots stay in it", own.all_construction_robots == 10 and other.all_construction_robots == 5, {own.all_construction_robots, other.all_construction_robots})
            check("builds from the cargo wagon", surface.count_entities_filtered{name = "wooden-chest", position = c.wagon.position, radius = 20} == 6)
            check("takes only what it needs", cargo(c.cargo).get_item_count("wooden-chest") == 44 and cargo(c.cargo).get_item_count("repair-pack") == 30, cargo(c.cargo).get_contents())
            check("all robots are back", cargo(c.wagon).get_item_count("construction-robot") == 10, cargo(c.wagon).get_contents())
            check("charged by the train", c.wagon.grid.equipment[1].energy > 5e6, c.wagon.grid.equipment[1].energy)
        end},
    {name = "accumulator wagon", ticks = 900,
        build = function(x, c)
            track(x)
            c.store, c.source, c.furnace, c.cargo = put("accumulator-wagon", x, 0), put("power-plant-wagon", x, 7), put("furnace-wagon", x, 14), put("cargo-wagon", x, 21)
            hidden(c.source).insert{name = "coal", count = 1}
            hidden(c.furnace).set_recipe("iron-plate")
        end,
        each = function(c, tick)
            if tick == 400 then
                c.full = hidden(c.store).energy
                hidden(c.source).burner.inventory.clear()
                hidden(c.source).burner.currently_burning = nil
                c.cargo.insert{name = "iron-ore", count = 50}
            end
        end,
        check = function(c)
            check("charges from the train", c.full > 1e6, c.full)
            check("powers the train", hidden(c.furnace).products_finished > 1 and hidden(c.store).energy < c.full, {hidden(c.furnace).products_finished, hidden(c.store).energy})
        end},
    {name = "robots left behind", ticks = 500,
        build = function(x, c)
            track(x)
            c.wagon = put("roboport-wagon", x, 34)
            c.wagon.insert{name = "construction-robot", count = 8}
            c.wagon.insert{name = "wooden-chest", count = 20}
            c.wagon.grid.equipment[1].energy = 35e6
            for i = 0, 7 do put("entity-ghost", x + 6, 36 - i * 2, {inner_name = "wooden-chest"}) end
        end,
        each = function(c, tick)
            local train = c.wagon.train
            if tick == 60 then c.out = #c.wagon.logistic_cell.logistic_network.construction_robots end
            if tick >= 60 and tick < 400 then
                train.manual_mode = true
                if not c.sign then train.speed = 0.2 c.y = c.wagon.position.y c.sign = 1 return end
                if tick == 62 and c.wagon.position.y > c.y then c.sign = -1 end
                train.speed = c.wagon.position.y > -30 and 0.5 * c.sign or 0
            end
        end,
        check = function(c)
            local network = c.wagon.logistic_cell.logistic_network
            check("robots were out", c.out > 0, c.out)
            check("they are in the wagon again", c.wagon.position.y < -25 and #network.construction_robots == 0 and cargo(c.wagon).get_item_count("construction-robot") == 8,
                {c.wagon.position.y, #network.construction_robots, cargo(c.wagon).get_contents()})
        end},
    {name = "roboport wagon from a blueprint", ticks = 60,
        build = function(x, c)
            track(x)
            local wagon = put("roboport-wagon", x, 20)
            local inventory = game.create_inventory(1)
            inventory.insert("blueprint")
            inventory[1].create_blueprint{surface = surface, force = "player", area = {{x - 2, 14}, {x + 2, 26}}, include_trains = true}
            for _, entity in pairs(inventory[1].get_blueprint_entities() or {}) do
                if entity.name == "roboport-wagon" then c.planned = true end
            end
            wagon.destroy()
            inventory[1].build_blueprint{surface = surface, force = "player", position = {x, -20}, build_mode = defines.build_mode.forced}
            for _, ghost in pairs(surface.find_entities_filtered{ghost_name = "roboport-wagon", area = {{x - 9, -LENGTH}, {x + 9, LENGTH}}}) do
                local _, built, requests = ghost.revive{raise_revive = true}
                c.wagon, c.requests = built, requests
            end
            inventory.destroy()
        end,
        check = function(c)
            check("the wagon is in the blueprint and can be built", c.planned and c.wagon ~= nil, {c.planned, c.wagon ~= nil})
            if not c.wagon then return end
            local grid = c.wagon.grid
            check("it has its roboport", #grid.equipment == 1 and grid.equipment[1].name == "roboport-wagon-equipment", #grid.equipment)
            check("and asks for nothing", not (c.requests and c.requests.valid))
        end},
    {name = "logistic robots", ticks = 3600,
        build = function(x, c)
            track(x)
            c.wagon, c.cargo, c.source = put("roboport-wagon", x, -20), put("cargo-wagon", x, -13), put("power-plant-wagon", x, -6)
            hidden(c.source).insert{name = "coal", count = 50}
            c.wagon.insert{name = "logistic-robot", count = 10}
            c.cargo.insert{name = "iron-plate", count = 100}
            local function ask(chest) chest.get_logistic_sections().add_section().set_slot(1, {value = {type = "item", name = "iron-plate", quality = "normal"}, min = 15}) return chest end
            c.chest, c.giver = ask(put("requester-chest", x + 6, -16)), put("active-provider-chest", x + 6, -20)
            c.giver.insert{name = "copper-plate", count = 20}
            -- A network of the player that covers some chests too. It has what one of them asks for
            c.port = put("roboport", x - 5, 21)
            c.port.insert{name = "logistic-robot", count = 5}
            c.covered, c.shared = ask(put("requester-chest", x + 4, 0)), put("requester-chest", x + 7, 2)
            c.shared.get_logistic_sections().add_section().set_slot(1, {value = {type = "item", name = "iron-gear-wheel", quality = "normal"}, min = 20})
            c.cargo.insert{name = "iron-gear-wheel", count = 100}
            put("passive-provider-chest", x - 4, 10).insert{name = "iron-gear-wheel", count = 100}
        end,
        each = function(c, tick)
            if tick == 200 then
                local port = surface.find_entities_filtered{name = "roboport-wagon-port", position = c.wagon.position, radius = 3}[1]
                c.network = port and port.logistic_network.network_id
                c.cells = port and #port.logistic_network.cells
            end
        end,
        check = function(c)
            local function count(chest, item) return chest.get_inventory(INV.chest).get_item_count(item) end
            check("a network of its own", c.network and c.cells == 1 and c.network ~= c.port.logistic_network.network_id, {c.network or 0, c.port.logistic_network.network_id})
            check("brings what a chest asks for", count(c.chest, "iron-plate") == 15, count(c.chest, "iron-plate"))
            check("takes what a chest gives", count(c.giver, "copper-plate") == 0 and cargo(c.cargo).get_item_count("copper-plate") + cargo(c.wagon).get_item_count("copper-plate") == 20, count(c.giver, "copper-plate"))
            check("nothing is lost", cargo(c.cargo).get_item_count("iron-plate") + cargo(c.wagon).get_item_count("iron-plate") + count(c.covered, "iron-plate") == 85)
            check("nothing is delivered twice", count(c.shared, "iron-gear-wheel") == 20, count(c.shared, "iron-gear-wheel"))
            check("serves a chest of another network too", c.covered.logistic_network ~= nil and count(c.covered, "iron-plate") == 15, {c.covered.logistic_network ~= nil, count(c.covered, "iron-plate")})
            check("logistic robots are back", cargo(c.wagon).get_item_count("logistic-robot") == 10 and c.port.logistic_network.all_logistic_robots == 5, cargo(c.wagon).get_contents())
        end},
    {name = "leaving with logistic robots out", ticks = 400,
        build = function(x, c)
            track(x)
            c.wagon = put("roboport-wagon", x, 20)
            c.wagon.insert{name = "logistic-robot", count = 6}
            c.wagon.insert{name = "iron-plate", count = 100}
            c.chest = put("requester-chest", x + 6, 36)
            c.chest.get_logistic_sections().add_section().set_slot(1, {value = {type = "item", name = "iron-plate", quality = "normal"}, min = 60})
            c.other = put("radar-wagon", x, -25)
            local source = surface.create_entity{name = "electric-energy-interface", position = {x + 5, 20}, force = "player"}
            source.power_production, source.electric_buffer_size, source.energy = 1e6, 1e9, 1e9
            put("substation", x + 6, 23)
        end,
        each = function(c, tick)
            if tick == 150 then
                local port = surface.find_entities_filtered{name = "roboport-wagon-port", position = c.wagon.position, radius = 3}[1]
                c.out = port and #port.logistic_network.logistic_robots or 0
            end
            if tick > 150 and tick < 200 then c.wagon.train.manual_mode = true c.wagon.train.speed = 0.1 end
            if tick == 200 then c.wagon.train.speed = 0 c.left = surface.count_entities_filtered{name = "roboport-wagon-port", position = c.wagon.position, radius = 12} end
            if tick == 210 then c.wagon.die() end
        end,
        check = function(c, x)
            local plates = c.chest.get_inventory(INV.chest).get_item_count("iron-plate")
            check("robots were out", c.out > 0, c.out)
            check("the hidden roboport goes when the train leaves", c.left == 0, c.left)
            check("a destroyed wagon drops its robots and cargo", ground_count(x, "logistic-robot") == 6 and ground_count(x, "iron-plate") + plates == 100, {ground_count(x, "logistic-robot"), ground_count(x, "iron-plate"), plates})
            check("nothing hidden stays", surface.count_entities_filtered{name = {"roboport-wagon-requester-proxy", "roboport-wagon-provider"}, area = {{x - 9, 0}, {x + 9, LENGTH}}} == 0)
        end},
    {name = "centrifuge", ticks = 1000,
        build = function(x, c)
            track(x) power(x, 0)
            c.wagon, c.cargo = put("centrifuge-wagon", x, 0), put("cargo-wagon", x, 7)
            hidden(c.wagon).set_recipe("uranium-processing")
            hidden(c.wagon).insert{name = "speed-module", count = 1}
            c.wagon.insert{name = "uranium-ore", count = 20}
            c.cargo.insert{name = "uranium-ore", count = 100}
        end,
        check = function(c)
            local out = cargo(c.cargo).get_item_count("uranium-238") + cargo(c.cargo).get_item_count("uranium-235")
            check("uranium in the cargo wagon", out > 0 and out == hidden(c.wagon).products_finished, {out, hidden(c.wagon).products_finished})
        end},
    {name = "ore that needs a fluid", ticks = 900,
        build = function(x, c)
            for dx = -3, 2 do for y = -3, 2 do put("uranium-ore", x + dx, y, {amount = 10000}) end end
            track(x) power(x, 0)
            c.wagon, c.water, c.acid, c.cargo = put("mining-wagon", x, 0), put("fluid-wagon", x, 7), put("fluid-wagon", x, 14), put("cargo-wagon", x, 21)
            c.water.insert_fluid{name = "water", amount = 1000}
            c.acid.insert_fluid{name = "sulfuric-acid", amount = 1000}
        end,
        check = function(c)
            local ore, acid = cargo(c.cargo).get_item_count("uranium-ore"), c.acid.get_fluid_count("sulfuric-acid")
            check("mines uranium with acid from the tank", ore >= 3 and acid < 1000, {ore, acid, hidden(c.wagon).status == defines.entity_status.missing_required_fluid})
            check("leaves other fluids alone", c.water.get_fluid_count("water") == 1000)
        end},
    {name = "ore that needs a fluid, without it", ticks = 300,
        build = function(x, c)
            for dx = -3, 2 do for y = -3, 2 do put("uranium-ore", x + dx, y, {amount = 10000}) end end
            track(x) power(x, 0)
            c.wagon, c.water = put("mining-wagon", x, 0), put("fluid-wagon", x, 7)
            c.water.insert_fluid{name = "water", amount = 1000}
        end,
        check = function(c)
            check("waits for the fluid", cargo(c.wagon).is_empty() and hidden(c.wagon).status == defines.entity_status.missing_required_fluid, hidden(c.wagon).status)
            check("and takes no wrong one", c.water.get_fluid_count("water") == 1000)
        end},
    {name = "from one ore to another that needs another fluid", ticks = 1500,
        build = function(x, c)
            for dx = -3, 2 do for y = -3, 2 do
                put("uranium-ore", x + dx, y, {amount = 10000})
                put("test-wet-ore", x + dx, y - 16, {amount = 10000})
            end end
            track(x) power(x, 0) power(x, -16)
            c.wagon, c.water, c.acid, c.cargo = put("mining-wagon", x, 0), put("fluid-wagon", x, 7), put("fluid-wagon", x, 14), put("cargo-wagon", x, 21)
            c.water.insert_fluid{name = "water", amount = 1000}
            c.acid.insert_fluid{name = "sulfuric-acid", amount = 1000}
        end,
        each = function(c, tick)
            local train = c.wagon.train
            if tick < 600 then return end
            if tick == 600 then c.uranium, c.used = cargo(c.cargo).get_item_count("uranium-ore"), 1000 - c.acid.get_fluid_count("sulfuric-acid") end
            train.manual_mode = true
            local there = c.wagon.position.y <= -16
            train.speed = there and 0 or train.front_stock == c.wagon and 0.2 or -0.2 -- to the north
        end,
        check = function(c)
            local stone, water = cargo(c.cargo).get_item_count("stone"), c.water.get_fluid_count("water")
            check("mines both", c.uranium > 0 and stone > 0 and water < 1000, {c.uranium, stone, water})
            local left = hidden(c.wagon).get_fluid_count("sulfuric-acid")
            check("the acid that is left goes back", left == 0 and 1000 - c.acid.get_fluid_count("sulfuric-acid") < c.used, {left, c.used, c.acid.get_fluid_count("sulfuric-acid")})
        end},
    {name = "mining with a beacon", ticks = 900,
        build = function(x, c)
            for dx = -3, 2 do for y = -3, 2 do put("iron-ore", x + dx, y, {amount = 10000}) end end
            track(x) power(x, 0)
            c.wagon, c.cargo = put("mining-wagon", x, 0), put("cargo-wagon", x, 7)
            hidden(put("beacon-wagon", x, -7)).insert{name = "speed-module", count = 2}
        end,
        check = function(c)
            local count = cargo(c.cargo).get_item_count("iron-ore")
            check("faster than without", hidden(c.wagon).speed_bonus > 0.59 and count > 10, {hidden(c.wagon).speed_bonus, count})
        end},
    {name = "beacon", ticks = 400,
        build = function(x, c)
            track(x)
            c.beacon, c.middle, c.lab = put("beacon-wagon", x, -21), put("cargo-wagon", x, -14), put("lab-wagon", x, -7)
            c.burner, c.reactor, c.far = put("burner-wagon", x, 0), put("reactor-wagon", x, 7), put("assembler-wagon", x, 28)
            put("cargo-wagon", x, 14) put("radar-wagon", x, 21)
            c.building = put("assembling-machine-3", x - 3, -21)
            check("one train", #c.beacon.train.carriages == 8)
            c.reactor.insert{name = "uranium-fuel-cell", count = 1}
            hidden(c.beacon).insert{name = "speed-module", count = 2}
        end,
        each = function(c, tick)
            local function bonus(wagon) return math.floor(hidden(wagon).speed_bonus * 100 + 0.5) end
            local function all() return {bonus(c.far), bonus(c.lab), bonus(c.burner)} end
            if tick == 60 then
                c.near = all()
                c.others = c.building.beacons_count
                hidden(c.beacon).get_module_inventory()[1].set_stack({name = "efficiency-module", count = 1})
                c.beacon.train.manual_mode = true
            end
            if tick > 60 and tick < 100 then c.beacon.train.speed = 0.15 * (c.far.position.y < 27 and -1 or 1) * (c.back and -1 or 1) end
            if tick == 80 then c.back = true end
            if tick == 100 then
                c.beacon.train.speed = 0
                c.moved = all()
                c.saving = hidden(c.far).consumption_bonus
                c.second = put("beacon-wagon", c.far.position.x, c.beacon.position.y - 7)
                check("nine wagons", #c.beacon.train.carriages == 9)
                hidden(c.second).insert{name = "speed-module", count = 2}
            end
            if tick == 160 then
                c.two = {bonus(c.far), hidden(c.far).beacons_count}
                c.second.destroy()
                hidden(c.beacon).get_module_inventory().clear()
            end
            if tick == 200 then
                c.none = all()
                hidden(c.beacon).insert{name = "speed-module", count = 2}
            end
            if tick == 260 then
                c.again = bonus(c.far)
                reactor_of(c.reactor).burner.inventory.clear()
                reactor_of(c.reactor).burner.remaining_burning_fuel = 0
            end
            if tick == 320 then c.dark = bonus(c.far) c.middle.destroy() end
        end,
        check = function(c)
            check("every machine of the train", serpent.line(c.near) == "{60, 60, 60}", c.near)
            check("no building beside the track", c.others == 0, c.others)
            check("other modules, while it moves", serpent.line(c.moved) == "{30, 30, 30}", c.moved)
            check("two beacon wagons", c.two[1] == math.floor(90 * 0.7071 + 0.5) and c.two[2] == 2, c.two)
            check("no modules", serpent.line(c.none) == "{0, 0, 0}", c.none)
            check("and back again", c.again == 60, c.again)
            check("not without power", c.dark == 0, c.dark)
            check("not after uncoupling", hidden(c.far).beacons_count == 0, hidden(c.far).beacons_count)
        end},
    {name = "recycler takes its own cargo only", recycler = true, ticks = 600,
        build = function(x, c)
            track(x) power(x, 0)
            c.wagon, c.cargo = put("recycler-wagon", x, 0), put("cargo-wagon", x, 7)
            local recyclable = {}
            for _, recipe in pairs(prototypes.get_recipe_filtered{{filter = "category", category = "recycling"}}) do
                for _, ingredient in pairs(recipe.ingredients) do recyclable[ingredient.name] = true end
            end
            for name, item in pairs(prototypes.item) do
                if item.type == "item" and not recyclable[name] and not item.parameter then c.stays = name break end
            end
            if c.stays then c.wagon.insert{name = c.stays, count = 1} end
            c.wagon.insert{name = "iron-gear-wheel", count = 40}
            c.wagon.insert{name = "electronic-circuit", count = 20}
            c.cargo.insert{name = "iron-gear-wheel", count = 50}
        end,
        check = function(c, x)
            check("its cargo is recycled", c.wagon.get_item_count("iron-gear-wheel") == 0 and c.wagon.get_item_count("electronic-circuit") == 0, cargo(c.wagon).get_contents())
            if c.stays then check("what cannot be recycled stays", c.wagon.get_item_count(c.stays) == 1, c.stays) end
            check("cargo wagons keep theirs", c.cargo.get_item_count("iron-gear-wheel") == 50, c.cargo.get_item_count("iron-gear-wheel"))
            check("products go to cargo wagons", c.cargo.get_item_count("iron-plate") > 5 and c.cargo.get_item_count("copper-cable") > 0, cargo(c.cargo).get_contents())
            check("nothing on the ground", surface.count_entities_filtered{type = "item-entity", area = {{x - 9, -LENGTH}, {x + 9, LENGTH}}} == 0)
        end},
    {name = "recycler with filters", recycler = true, ticks = 600,
        build = function(x, c)
            track(x) power(x, 0)
            c.wagon, c.cargo = put("recycler-wagon", x, 0), put("cargo-wagon", x, 7)
            cargo(c.wagon).set_filter(1, {name = "iron-gear-wheel", quality = "normal", comparator = "="})
            cargo(c.wagon).set_filter(2, {name = "transport-belt"}) -- any quality
            for _, name in ipairs({"iron-gear-wheel", "transport-belt", "copper-cable"}) do c.cargo.insert{name = name, count = 30} end
            if script.active_mods["quality"] then
                c.cargo.insert{name = "iron-gear-wheel", count = 10, quality = "rare"}
                c.cargo.insert{name = "transport-belt", count = 10, quality = "rare"}
            end
        end,
        check = function(c)
            check("takes what the filters name", c.cargo.get_item_count{name = "iron-gear-wheel", quality = "normal"} == 0 and c.cargo.get_item_count("transport-belt") == 0, cargo(c.cargo).get_contents())
            check("and nothing else", c.cargo.get_item_count("copper-cable") == 30)
            if script.active_mods["quality"] then
                check("no other quality of a filter", c.cargo.get_item_count{name = "iron-gear-wheel", quality = "rare"} >= 10, c.cargo.get_item_count{name = "iron-gear-wheel", quality = "rare"})
                check("any quality without one", c.cargo.get_item_count{name = "transport-belt", quality = "rare"} == 0)
            end
        end},
    {name = "upgraded recycler", recycler = true, quality = true, ticks = 120,
        build = function(x, c)
            track(x) power(x, 0)
            c.wagon = put("recycler-wagon", x, 0)
            hidden(c.wagon).get_module_inventory().insert{name = "speed-module", count = 2}
            c.wagon.insert{name = "rocket-silo", count = 2}
        end,
        each = function(c, tick)
            if tick ~= 60 then return end
            check("in the middle of its work", hidden(c.wagon).is_crafting())
            c.wagon.order_upgrade{target = {name = "recycler-wagon", quality = "epic"}, force = "player"}
            c.wagon = c.wagon.apply_upgrade()
            local machine = hidden(c.wagon)
            local count = machine.get_inventory(INV.crafter_input).get_item_count("rocket-silo") + cargo(c.wagon).get_item_count("rocket-silo")
            check("keeps what it was recycling", count == 2, count)
            check("modules", machine.get_module_inventory().get_item_count("speed-module") == 2)
            check("its machine is better", machine.quality.name == "epic")
        end,
        check = function(c) check("goes on", hidden(c.wagon).is_crafting()) end},
    {name = "recycler in the reach of a beacon wagon, mined", recycler = true, ticks = 120,
        build = function(x, c)
            track(x) power(x, 0)
            c.wagon, c.beacon = put("recycler-wagon", x, 0), put("beacon-wagon", x, 7)
            hidden(c.beacon).insert{name = "speed-module", count = 1}
            c.wagon.insert{name = "rocket-silo", count = 5}
        end,
        check = function(c, x)
            check("faster", hidden(c.wagon).speed_bonus > 0, hidden(c.wagon).speed_bonus)
            local inventory = game.create_inventory(100)
            c.wagon.mine{inventory = inventory, raise_destroyed = true}
            c.beacon.mine{inventory = inventory, raise_destroyed = true}
            local count = inventory.get_item_count("rocket-silo") + ground_count(x, "rocket-silo")
            check("contents mined", count == 4, count) -- one was in work
        end},
    curve_case({"mining-wagon", "refinery-wagon", "lab-wagon"}),
    curve_case({"beacon-wagon", "assembler-wagon", "centrifuge-wagon"}),
    curve_case({"lab-wagon", "roboport-wagon", "accumulator-wagon"}),
    {name = "beacon with roboport and accumulator wagons", ticks = 800,
        build = function(x, c)
            track(x)
            c.source, c.beacon, c.port = put("reactor-wagon", x, -21), put("beacon-wagon", x, -14), put("roboport-wagon", x, -7)
            c.store, c.furnace, c.cargo = put("accumulator-wagon", x, 0), put("furnace-wagon", x, 7), put("cargo-wagon", x, 14)
            check("one train", #c.beacon.train.carriages == 6)
            c.source.insert{name = "uranium-fuel-cell", count = 1} -- a power plant is too weak to fill the roboport and the accumulator in this time
            hidden(c.beacon).insert{name = "speed-module", count = 2}
            hidden(c.furnace).set_recipe("iron-plate")
            c.port.insert{name = "construction-robot", count = 5}
            c.cargo.insert{name = "wooden-chest", count = 10}
            for i = 0, 3 do put("entity-ghost", x + 6, i - 4, {inner_name = "wooden-chest"}) end
        end,
        each = function(c, tick)
            if tick == 600 then
                c.with_source = hidden(c.furnace).speed_bonus
                c.full = hidden(c.store).energy
                reactor_of(c.source).burner.inventory.clear()
                reactor_of(c.source).burner.remaining_burning_fuel = 0
                c.cargo.insert{name = "iron-ore", count = 50}
            end
        end,
        check = function(c, x)
            check("affects the machine behind them", c.with_source > 0.59, c.with_source)
            check("also with power of the accumulator wagon", c.full > 1e6 and hidden(c.furnace).speed_bonus > 0.59 and hidden(c.furnace).products_finished > 0,
                {c.full, hidden(c.store).energy, hidden(c.furnace).speed_bonus, hidden(c.furnace).products_finished})
            check("only the furnace has a relay", surface.count_entities_filtered{name = "beacon-wagon-relay", area = {{x - 9, -LENGTH}, {x + 9, LENGTH}}} == 1)
            check("robots build", surface.count_entities_filtered{name = "wooden-chest", area = {{x, -LENGTH}, {x + 9, LENGTH}}} == 4)
        end},
    {name = "moving parts on a ramp", elevated = true, ticks = 400,
        build = function(x, c)
            put("rail-ramp", x, 0) -- up to the north
            for y = 9, 29, 2 do put("straight-rail", x, y) put("elevated-straight-rail", x, -y) end
            for y = 18, 28, 10 do put("rail-support", x, -y) end
            c.wagon = put("mining-wagon", x, 20)
            c.wagon.insert{name = "stone", count = 100}
            c.tilted, c.wrong, c.pictures = 0, 0, {}
        end,
        each = function(c, tick)
            if tick < 120 then return end -- the ore shows after up to 90 ticks
            local wagon, on_ramp, level = c.wagon, 0, 0
            for _, object in pairs(rendering.get_all_objects("mobile-factory-trains")) do
                if object.type == "animation" and object.target.entity == wagon and object.visible then
                    if object.animation:find("-ramp", 1, true) then
                        on_ramp = on_ramp + 1
                        c.pictures[math.floor(object.orientation * 160 + 0.5) % 80] = true
                    else level = level + 1 end
                end
            end
            if math.abs(wagon.draw_data.slope) > 0.02 then
                c.tilted = c.tilted + 1
                if on_ramp < 2 or level > 0 then c.wrong = c.wrong + 1 end -- the ore of both bins
            end
            c.on_ramp, c.level = on_ramp, level
            wagon.train.manual_mode = true
            wagon.train.speed = wagon.position.y > -20 and 0.2 or 0
        end,
        check = function(c)
            check("took the ramp", c.wagon.draw_data.height > 2.9 and c.tilted > 50, {c.wagon.draw_data.height, c.tilted})
            check("the parts have their pictures for ramps there", c.wrong == 0, c.wrong)
            check("one for each slope", table_size(c.pictures) > 15, table_size(c.pictures))
            check("and the usual ones after it", c.on_ramp == 0 and c.level >= 3, {c.on_ramp, c.level})
        end},
    {name = "tender", ticks = 60,
        build = function(x, c)
            track(x)
            c.loco, c.tender, c.burner = put("locomotive", x, 0), put("tender-wagon", x, 7), put("burner-wagon", x, 14)
            c.tender.insert{name = "solid-fuel", count = 200}
            c.tender.insert{name = "wood", count = 100}
            c.tender.insert{name = "iron-plate", count = 10}
        end,
        check = function(c)
            local loco, burner = c.loco.get_fuel_inventory(), hidden(c.burner).get_fuel_inventory()
            check("best fuel first", loco.get_item_count("solid-fuel") == 150, loco.get_contents())
            check("then what is left", burner.get_item_count("solid-fuel") == 50, burner.get_contents())
            check("only fuel", cargo(c.tender).get_item_count("iron-plate") == 10)
        end},
    {name = "cloned train", ticks = 60,
        build = function(x, c)
            track(x)
            c.wagon = put("chemical-wagon", x, 0) put("cargo-wagon", x, 7)
            hidden(c.wagon).set_recipe("plastic-bar")
            surface.clone_area{source_area = {{x - 4, -6}, {x + 4, 12}}, destination_area = {{x - 4, -36}, {x + 4, -18}}, clone_tiles = false}
        end,
        check = function(_, x)
            local copy = surface.find_entities_filtered{name = "chemical-wagon", area = {{x - 4, -36}, {x + 4, -18}}}[1]
            local machine = copy and hidden(copy)
            check("copy has the recipe", machine and machine.get_recipe() and machine.get_recipe().name == "plastic-bar")
            check("hidden entities of both", count_hidden(x) == 10, count_hidden(x))
        end},
    {name = "quality", quality = true, ticks = 100,
        build = function(x, c)
            track(x)
            c.wagon, c.cargo = put("assembler-wagon", x, 0), put("cargo-wagon", x, 7)
            hidden(c.wagon).set_recipe("iron-gear-wheel", "rare")
            c.cargo.insert{name = "iron-plate", count = 20}
            c.cargo.insert{name = "iron-plate", count = 20, quality = "rare"}
        end,
        check = function(c)
            check("takes plates of the quality of the recipe", cargo(c.cargo).get_item_count("iron-plate") == 20
                and cargo(c.cargo).get_item_count{name = "iron-plate", quality = "rare"} == 12, cargo(c.cargo).get_contents())
        end},
    {name = "wagons of a quality", quality = true, ticks = 60,
        build = function(x, c)
            track(x)
            c.wagons = {}
            for i, name in ipairs({"assembler-wagon", "accumulator-wagon", "power-plant-wagon", "tender-wagon", "roboport-wagon", "pumpjack-wagon", "beacon-wagon", "defense-wagon", "lab-wagon"}) do
                c.wagons[i] = put(name, x, -28 + 7 * (i - 1), {quality = "legendary"})
            end
        end,
        check = function(c, x)
            local machine = {}
            for _, wagon in ipairs(c.wagons) do
                machine[wagon.name] = hidden(wagon)
                check(wagon.name .. ": machine has its quality", machine[wagon.name] and machine[wagon.name].quality.name == "legendary")
            end
            check("more cargo space", #cargo(c.wagons[1]) == 75, #cargo(c.wagons[1]))
            check("faster crafting", math.abs(machine["assembler-wagon"].crafting_speed - 3.125) < 0.001, machine["assembler-wagon"].crafting_speed)
            check("larger accumulator", machine["accumulator-wagon"].electric_buffer_size == 6e8, machine["accumulator-wagon"].electric_buffer_size)
            check("roboport equipment has its quality", c.wagons[5].grid.equipment[1].quality.name == "legendary")
            local normal = true
            for _, entity in pairs(surface.find_entities_filtered{name = {"train-power-pole-slave", "train-combinator-slave"}, area = {{x - 3, -LENGTH}, {x + 3, LENGTH}}}) do
                normal = normal and entity.quality.name == "normal"
            end
            check("poles do not reach farther", normal)
        end},
    {name = "effect of a better beacon wagon", quality = true, ticks = 120,
        build = function(x, c)
            track(x) power(x, 0)
            c.speed = {}
            c.wagon, c.beacon = put("assembler-wagon", x, 0), put("beacon-wagon", x, 7)
            hidden(c.beacon).insert{name = "speed-module", count = 1}
        end,
        each = function(c, tick)
            if tick == 50 then
                c.normal = hidden(c.wagon).speed_bonus
                c.beacon.order_upgrade{target = {name = "beacon-wagon", quality = "legendary"}, force = "player"}
                c.beacon = c.beacon.apply_upgrade()
            end
        end,
        check = function(c)
            -- 1.5 at normal quality, and 0.2 more for each of the 5 levels
            local ratio = c.normal > 0 and hidden(c.wagon).speed_bonus / c.normal or 0
            check("the effect grows", math.abs(ratio - 2.5 / 1.5) < 0.07, {c.normal, hidden(c.wagon).speed_bonus})
            check("one relay", count_hidden(c.wagon.position.x) == 7, count_hidden(c.wagon.position.x))
        end},
    {name = "upgraded wagons keep what is in their machines", quality = true, ticks = 200,
        build = function(x, c)
            track(x) power(x, -7)
            c.wagon, c.tender, c.reactor = put("assembler-wagon", x, -7), put("tender-wagon", x, 0), put("reactor-wagon", x, 7)
            c.robots = put("roboport-wagon", x, 14)
            local machine = hidden(c.wagon)
            machine.set_recipe("engine-unit", "rare")
            machine.insert{name = "speed-module", count = 2}
            for name, count in pairs({["steel-plate"] = 3, ["iron-gear-wheel"] = 3, ["pipe"] = 6}) do machine.insert{name = name, count = count, quality = "rare"} end
            cargo(c.wagon).insert{name = "wood", count = 7}
            hidden(c.tender).insert{name = "coal", count = 77}
            hidden(c.reactor).insert{name = "uranium-fuel-cell", count = 3}
            cargo(c.robots).insert{name = "construction-robot", count = 9}
        end,
        each = function(c, tick)
            if tick ~= 100 then return end
            check("in the middle of its work", hidden(c.wagon).is_crafting())
            for _, key in ipairs({"wagon", "tender", "reactor", "robots"}) do
                c[key].order_upgrade{target = {name = c[key].name, quality = "epic"}, force = "player"}
                c[key] = c[key].apply_upgrade()
            end
            local machine = hidden(c.wagon)
            local recipe, quality = machine.get_recipe()
            check("recipe", recipe and recipe.name == "engine-unit" and quality.name == "rare")
            check("ingredients, also of the unfinished product", machine.get_inventory(INV.crafter_input).get_item_count{name = "pipe", quality = "rare"} == 6,
                machine.get_inventory(INV.crafter_input).get_contents())
            check("modules", machine.get_module_inventory().get_item_count("speed-module") == 2)
        end,
        check = function(c, x)
            for _, key in ipairs({"wagon", "tender", "reactor", "robots"}) do
                check(key .. " and its machine are better", c[key].quality.name == "epic" and hidden(c[key]).quality.name == "epic")
            end
            check("one train", #c.wagon.train.carriages == 4)
            check("own cargo", cargo(c.wagon).get_item_count("wood") == 7)
            check("fuel in the tender", hidden(c.tender).get_item_count("coal") + cargo(c.tender).get_item_count("coal") == 77, hidden(c.tender).get_item_count("coal"))
            local burner, cells = hidden(c.reactor).burner, hidden(c.reactor).get_item_count("uranium-fuel-cell") + cargo(c.reactor).get_item_count("uranium-fuel-cell")
            check("fuel cells, one of them burning", cells == 2 and burner.currently_burning ~= nil and burner.remaining_burning_fuel > 7e9, {cells, burner.remaining_burning_fuel})
            local port = c.robots.grid.equipment[1]
            check("one roboport of the new quality", port and port.quality.name == "epic" and #c.robots.grid.equipment == 1)
            check("robots", cargo(c.robots).get_item_count("construction-robot") == 9, cargo(c.robots).get_contents())
            check("nothing on the ground", surface.count_entities_filtered{type = "item-entity", area = {{x - 9, -LENGTH}, {x + 9, LENGTH}}} == 0)
            check("hidden entities", count_hidden(x) == 12, count_hidden(x))
        end},
    {name = "tender built over with a worse one", quality = true, ticks = 40,
        build = function(x, c)
            track(x)
            c.tender = put("tender-wagon", x, 0, {quality = "legendary"})
            c.count = hidden(c.tender).insert{name = "coal", count = 100 * 50}
        end,
        each = function(c, tick)
            if tick == 20 then c.tender = put("tender-wagon", c.tender.position.x, c.tender.position.y, {fast_replace = true}) end
        end,
        check = function(c, x)
            local machine, own, ground = hidden(c.tender).get_item_count("coal"), cargo(c.tender).get_item_count("coal"), ground_count(x, "coal")
            check("filled at first", c.count == 5000, c.count)
            check("what no longer fits goes to its cargo, then to the ground", machine == 48 * 50 and own == 40 * 50 and ground == 600, {machine, own, ground})
        end},
    {name = "temperature of a better reactor", quality = true, ticks = 4000,
        build = function(x, c)
            track(x)
            -- 10 of its 25 MW
            c.wagon = put("reactor-wagon", x, 0, {quality = "legendary"})
            hidden(c.wagon).insert{name = "uranium-fuel-cell", count = 1}
            cargo(c.wagon).insert{name = "uranium-fuel-cell", count = 5}
            local user = put("electric-energy-interface", x + 3, 0)
            user.power_production, user.power_usage, user.electric_buffer_size, user.energy = 0, 1e7 / 60, 1e7 / 60, 0
        end,
        check = function(c)
            local status = hidden(c.wagon).custom_status
            local temperature = tonumber(status and status.label[2]) or 0
            -- On its way to 700 degrees. At full power it would be above 900 by now
            check("goes by the share of its power", temperature >= 600 and temperature <= 700, temperature)
        end},
    {name = "signals only while somebody reads them", ticks = 3000,
        build = function(x, c)
            track(x)
            c.cargo, c.wagons, c.steps = put("cargo-wagon", x, -28), {}, {}
            local function add(name, i, settings)
                c.wagons[name] = put(name, x, -28 + 7 * i)
                for _, setting in ipairs(settings) do c.steps[#c.steps + 1] = {name, setting} end
            end
            add("assembler-wagon", 1, {"circuit_enable_disable", "circuit_set_recipe"})
            add("lab-wagon", 2, {"set_research"})
            add("defense-wagon", 3, {"circuit_enable_disable", "set_priority_list", "set_ignore_unlisted_targets"})
            add("mining-wagon", 4, {"circuit_enable_disable"})
            add("radar-wagon", 5, {"channel", "surface"})
            if script.active_mods["mobile-factory-trains-recycler"] then add("recycler-wagon", 6, {"circuit_enable_disable"}) end
            if script.active_mods["mobile-factory-trains-space-age"] then
                add("agricultural-wagon", 7, {"circuit_enable_disable", "enable_harvesting_condition", "enable_planting_condition"})
            end
        end,
        -- The mod looks for a reader every 60 ticks. In each step the setting is on for the first 70, and the cargo changes then and again after it is off
        each = function(c, tick)
            local step, phase = c.steps[math.floor(tick / 200)], tick % 200
            if not step then return end
            local function set(on)
                local behavior, setting = hidden(c.wagons[step[1]]).get_control_behavior(), step[2]
                if setting == "channel" then behavior.universe_channel = on and {type = "virtual", name = "signal-A"} or nil
                elseif setting == "surface" then behavior.mode = defines.control_behavior.radar.mode[on and "surface" or "universe"]
                else behavior[setting] = on end
            end
            local function sent()
                local section = hidden(c.cargo, "train-combinator-slave").get_or_create_control_behavior().get_section(1)
                return section and section.filters[1] and section.filters[1].min or 0
            end
            if phase == 0 then
                set(true)
                cargo(c.cargo).insert{name = "wood", count = 1}
            elseif phase == 65 then
                check(step[1] .. ", " .. step[2], sent() == cargo(c.cargo).get_item_count("wood"), sent())
                set(false)
            elseif phase == 130 then
                c.before = sent()
                cargo(c.cargo).insert{name = "wood", count = 1}
            elseif phase == 199 then
                check("nothing is sent without it", sent() == c.before, {sent(), c.before})
            end
        end,
        check = function(c) check("enough time for all steps", (#c.steps + 1) * 200 <= 3000, #c.steps) end}
}

-- Every wagon with moving parts, standing on a ramp: how many of them can be seen there, and what they need for it
local ON_RAMP = {
    ["tender-wagon"] = {3, function(wagon) wagon.insert{name = "coal", count = 500} end},
    ["burner-wagon"] = {2, function(_, machine) machine.set_recipe("iron-plate") machine.insert{name = "iron-ore", count = 50} end},
    ["furnace-wagon"] = {3, function(_, machine) machine.set_recipe("iron-plate") machine.insert{name = "iron-ore", count = 50} end},
    ["assembler-wagon-1"] = {1}, ["assembler-wagon-2"] = {3}, ["assembler-wagon"] = {5}, ["power-plant-wagon"] = {1}, ["reactor-wagon"] = {2},
    ["refinery-wagon"] = {2, function(_, machine) machine.set_recipe("basic-oil-processing") end}, ["chemical-wagon"] = {1}, ["radar-wagon"] = {1},
    ["mining-wagon"] = {2, function(wagon) wagon.insert{name = "iron-ore", count = 100} end},
    ["roboport-wagon"] = {5, function(wagon) wagon.insert{name = "construction-robot", count = 4} end}, ["centrifuge-wagon"] = {6},
    ["accumulator-wagon"] = {1, function(_, machine) machine.energy = 5e7 end},
    ["beacon-wagon"] = {4, function(_, machine) machine.insert{name = "speed-module", count = 2} end}
}
if script.active_mods["mobile-factory-trains-recycler"] then
    ON_RAMP["recycler-wagon"] = {3} -- its lights are on only while it works
    CASES[#CASES + 1] = curve_case({"recycler-wagon", "assembler-wagon", "lab-wagon"})
end
if script.active_mods["mobile-factory-trains-space-age"] then
    for name, count in pairs({["foundry-wagon"] = 6, ["electromagnetic-wagon"] = 1, ["biochamber-wagon"] = 4, ["cryogenic-wagon"] = 2, ["biolab-wagon"] = 5,
        ["big-mining-wagon"] = 3, ["agricultural-wagon"] = 2, ["heating-tower-wagon"] = 2, ["fusion-wagon"] = 3, ["lightning-wagon"] = 4}) do ON_RAMP[name] = {count} end
    CASES[#CASES + 1] = curve_case({"foundry-wagon", "electromagnetic-wagon", "biolab-wagon"})
    CASES[#CASES + 1] = curve_case({"fusion-wagon", "lightning-wagon", "cryogenic-wagon"})
    CASES[#CASES + 1] = curve_case({"biochamber-wagon", "heating-tower-wagon", "big-mining-wagon"})
end
for name, wanted in pairs(ON_RAMP) do
    CASES[#CASES + 1] = {name = name .. " on a ramp", elevated = true, ticks = 120, -- what they hold shows after up to 90 ticks
        build = function(x, c)
            put("rail-ramp", x, 0)
            c.wagon = put(name, x, 0)
            if wanted[2] then wanted[2](c.wagon, hidden(c.wagon)) end
        end,
        check = function(c)
            local on_ramp, level = 0, 0
            for _, object in pairs(rendering.get_all_objects("mobile-factory-trains")) do
                if object.type == "animation" and object.target.entity == c.wagon and object.visible then
                    if object.animation:find("-ramp", 1, true) then on_ramp = on_ramp + 1 else level = level + 1 end
                end
            end
            check("has its parts for ramps", on_ramp == wanted[1] and level == 0, {on_ramp, level})
        end}
end

script.on_event(defines.events.on_tick, function()
    storage.tick = (storage.tick or 0) + 1
    local tick = storage.tick
    if tick == 1 then
        surface = game.create_surface("cases", {width = #CASES * 20 + 100, height = 200, default_enable_all_autoplace_controls = false,
            autoplace_settings = {entity = {treat_missing_as_default = false}, decorative = {treat_missing_as_default = false}}})
        storage.surface, storage.cases = surface, {}
        surface.request_to_generate_chunks({0, 0}, math.ceil(#CASES * 10 / 32) + 2)
        surface.force_generate_chunk_requests()
        local tiles = {}
        for x = -#CASES * 10 - 20, #CASES * 10 + 20 do for y = -60, 60 do tiles[#tiles + 1] = {name = "lab-dark-1", position = {x, y}} end end
        surface.set_tiles(tiles)
        for _, entity in pairs(surface.find_entities()) do entity.destroy() end
        for _, recipe in pairs(game.forces.player.recipes) do recipe.enabled = true end
        game.forces.player.mining_with_fluid = true
    end
    surface = storage.surface
    local last = 0
    for i, case in ipairs(CASES) do
        local x = math.floor(i * 20 - #CASES * 10) + 1 - (#CASES * 10) % 2 -- rails are on odd coordinates
        if x % 2 == 0 then x = x + 1 end
        local usable = (not case.elevated or script.active_mods["elevated-rails"]) and (not case.quality or script.active_mods["quality"])
            and (not case.recycler or script.active_mods["mobile-factory-trains-recycler"])
        if usable then
            last = math.max(last, case.ticks)
            if tick == 1 then
                log("SMOKE INFO " .. case.name)
                storage.cases[i] = {}
                case.build(x, storage.cases[i])
            end
            if case.each then case.each(storage.cases[i], tick) end
            if tick == case.ticks then
                log("SMOKE INFO " .. case.name)
                case.check(storage.cases[i], x)
            end
        end
    end
    if tick == last + 1 then log("SMOKE DONE") end
end)
