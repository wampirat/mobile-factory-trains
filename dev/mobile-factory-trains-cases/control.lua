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

local function hidden(wagon, name)
    return wagon.surface.find_entities_filtered{name = name or wagon.name .. "-slave", position = wagon.position, radius = 3}[1]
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
    for name in pairs(prototypes.entity) do if name:find("%-wagon%-slave") or name == "mining-wagon-box" or name == "beacon-wagon-relay" then names[#names + 1] = name end end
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
    {name = "mining from elevated rails", elevated = true, ticks = 900,
        build = function(x, c)
            for dx = -3, 2 do for y = -3, 2 do put("iron-ore", x + dx, y, {amount = 10000}) end end
            track(x, true) power(x, 0)
            c.wagon, c.cargo = put("mining-wagon", x, 0), put("cargo-wagon", x, 7)
        end,
        check = function(c)
            check("one train", #c.wagon.train.carriages == 2)
            check("ore reaches the cargo wagon", cargo(c.cargo).get_item_count("iron-ore") > 4, cargo(c.cargo).get_contents())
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
    curve_case({"mining-wagon", "refinery-wagon", "lab-wagon"}),
    curve_case({"beacon-wagon", "assembler-wagon", "centrifuge-wagon"}),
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
        end}
}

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
    end
    surface = storage.surface
    local last = 0
    for i, case in ipairs(CASES) do
        local x = math.floor(i * 20 - #CASES * 10) + 1 - (#CASES * 10) % 2 -- rails are on odd coordinates
        if x % 2 == 0 then x = x + 1 end
        local usable = (not case.elevated or script.active_mods["elevated-rails"]) and (not case.quality or script.active_mods["quality"])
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
