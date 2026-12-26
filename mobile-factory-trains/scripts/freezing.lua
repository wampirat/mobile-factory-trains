-- Trains on planets where buildings freeze, by the rules of the game: what gets no heat cools down and freezes below 30 degrees.
-- The game never freezes trains, and a hidden heat pipe would have to move with every wagon, so the script keeps the temperatures.
-- Every train there takes part, also one without a wagon of this mod. Elsewhere, and with the setting off, there is nothing to do.
--
-- The carriages of a train share their heat, as if a heat pipe ran through it. Each needs as much as the building that it stands for.
-- The heat comes from heat pipes, reactors and heating towers beside a train that stands, then from the fuel in reactor and heating
-- tower wagons, and what is still missing from the fuel in the locomotives.
-- A frozen wagon does nothing, but can be pulled. Only accumulators and lightning collectors go on under the frost, as on Aquilo itself. When all locomotives of a train are frozen, it slows down until it stands.
--
-- storage.cold[id]       trains: train, carriages, heaters = units, locomotives = entities, stood = it stood in the last round,
--                        brake = true while all its locomotives are frozen, frosted = carriages with frost, or nil, moving,
--                        fading = true while frost comes or goes
--                        at = the tick of its next round
-- storage.cold_rounds[tick][id]  the same, by that tick. How long a train can wait follows from its temperatures, see plan()
-- storage.cold_busy[id]  those that need every tick, because of brake or frosted
-- storage.carriages[unit number]:
--   id, wagon, temperature, checked = the tick up to which its heat is counted
--   frozen     the tick in which it froze, or nil
--   sources    what gives heat beside it, looked = the tick of the last search
--   targeting  whether an artillery wagon that is frozen now was allowed to pick targets
--   frost      what is drawn on it, like a unit for effects/parts.lua: id, wagon, fx, object, icon, alpha
-- unit.frozen = true for the wagons that have a unit, and unit.heating = part of its power that a heater gives as heat.
local drill = require("scripts.drill")
local hidden = require("scripts.hidden")
local parts = require("scripts.effects.parts")
local trains = require("scripts.trains")
local wagon_types = require("scripts.wagon-types")

local freezing = {}

local SETTING = "mobile-factory-trains-freezing"
local SECOND = 60                    -- ticks
local ROUND, LONGEST = 1, 10         -- seconds between two rounds of a train: with frozen carriages, and at most
local OUTSIDE, FREEZES, WARM = 15, 30, 100 -- degrees: of a new carriage, where it freezes, and up to which it is heated
local THAWS = 40                     -- more than FREEZES, or it would switch all the time with too little heat
local CAPACITY = 1e5                 -- joules for one degree
local WARMING = 1e6                  -- watts for warming up a carriage, on top of what it loses
local BRAKE = 0.002                  -- tiles per tick that a frozen train gets slower in each tick
local SEARCH_TICKS = 600             -- between two looks for heat pipes beside a train that stands
local RADIUS = 1                     -- tiles that heat pipes reach
local SETTLE_TICKS = 180             -- until the parts of a frozen wagon have stopped and the frost comes
local FADE_TICKS, FADE = 3, 0.05     -- the frost comes and goes in a second
local LOOK_TICKS = 15
local HEAT_SOURCES = {"heat-pipe", "reactor", "heat-interface"}
-- The game draws the cannon of the artillery wagon above the other layers
local ARTILLERY_LAYERS = {ground = "wires", elevated = "wires-above"}

-- From data-final-fixes.lua: heating = watts by the name of the carriage, frost = {turn, slopes, under}. Without the frost graphics there is none
local prototype = prototypes.mod_data["mobile-factory-trains-freezing"]
local data = prototype and prototype.data
if data then
    for name, sheet in pairs(data.frost) do parts.use_frost(name, sheet) end
end

local function is_cold(surface)
    if not (data and settings.global[SETTING].value) then return false end
    local planet = surface.planet
    return planet ~= nil and planet.prototype.entities_require_heating
end

function freezing.prepare()
    storage.cold, storage.cold_rounds, storage.cold_busy, storage.carriages = {}, {}, {}, {}
end

local function forget(id)
    local record = storage.cold[id]
    local round = record and storage.cold_rounds[record.at]
    if round then
        round[id] = nil
        if not next(round) then storage.cold_rounds[record.at] = nil end
    end
    storage.cold[id], storage.cold_busy[id] = nil, nil
end

local function put_round(id, record, tick)
    record.at = tick
    local round = storage.cold_rounds[tick]
    if not round then
        round = {}
        storage.cold_rounds[tick] = round
    end
    round[id] = record
end

-- Frost

local function clear_frost(carriage)
    local frost = carriage.frost
    if not frost then return end
    for _, object in pairs({frost.object, frost.icon}) do
        if object.valid then object.destroy() end
    end
    carriage.frost = nil
end

local function draw_frost(carriage)
    local wagon, frost = carriage.wagon, {id = carriage.id, wagon = carriage.wagon, fx = {}, alpha = 0}
    carriage.frost = frost
    local unit = storage.units[carriage.id]
    if wagon.type == "artillery-wagon" then frost.fx.draw_layers = ARTILLERY_LAYERS end
    if data.frost[wagon.name] then
        frost.object = parts.draw(wagon, wagon.name .. "-frost", {tint = {0, 0, 0, 0}}, frost.fx)
        parts.set(frost, {frost.object})
        parts.align(frost, false)
        local effect = unit and unit.machine and wagon_types[unit.name].effect
        for _, object in ipairs(effect and effect.above_frost and effect.above_frost(unit) or {}) do object.bring_to_front() end
    end
    -- Not on wagons that only carry something or go on
    if unit and unit.machine and unit.machine.is_updatable or wagon.type == "locomotive" or wagon.type == "artillery-wagon" then
        frost.icon = rendering.draw_sprite{
            sprite = "utility/frozen_icon", x_scale = 0.5, y_scale = 0.5, render_layer = "entity-info-icon-above", blink_interval = 30,
            target = wagon, surface = wagon.surface
        }
    end
end

-- The parts stop where the frost was rendered on them
local function rest(carriage)
    local unit = storage.units[carriage.id]
    local effect = unit and unit.machine and wagon_types[unit.name].effect
    if effect and effect.moving and next(unit.fx) then parts.rest(unit, effect.moving(unit)) end
end

local function fade(record)
    record.fading = nil
    for i = #record.frosted, 1, -1 do
        local carriage = record.frosted[i]
        local frost = carriage.frost
        local goal = carriage.frozen and 1 or 0
        if frost and frost.alpha ~= goal then
            frost.alpha = goal == 1 and math.min(1, frost.alpha + FADE) or math.max(0, frost.alpha - FADE)
            if frost.object then frost.object.color = {frost.alpha, frost.alpha, frost.alpha, frost.alpha} end
            if frost.alpha == 0 then clear_frost(carriage) end
            record.fading = true
        end
        if not carriage.frost then table.remove(record.frosted, i) end
    end
    if #record.frosted == 0 then record.frosted = nil end
end

-- Keeps the frost on its wagons, in the same way as trains.lua does it with the parts
local function follow(record, speed, look)
    local moving = speed ~= 0
    for _, carriage in ipairs(record.frosted) do
        local frost, new = carriage.frost, false
        if frost.object and frost.wagon.valid then
            if look then
                local _
                _, new = parts.look(frost, frost.wagon.surface_index, frost.wagon.position)
            end
            if not frost.fx.unseen then
                if moving and not new then
                    parts.ride(frost, math.abs(speed), true)
                elseif new or record.moving then
                    parts.align(frost, moving)
                    parts.follow(frost)
                elseif look then
                    parts.follow(frost)
                end
            end
        end
    end
    record.moving = moving
end

-- Freezing and thawing

-- For a wagon that has hidden entities
local function freeze_unit(carriage)
    local unit = storage.units[carriage.id]
    local frozen = carriage.frozen ~= nil or nil
    if not unit or unit.frozen == frozen then return end
    unit.frozen, unit.next_exchange = frozen, nil
    if unit.machine then
        if wagon_types[unit.name].drill then drill.switch(unit) else hidden.set_frozen(unit.machine, frozen) end
    end
    trains.end_idle(unit)
end

local function set_frozen(carriage, frozen)
    local wagon = carriage.wagon
    carriage.frozen = frozen and game.tick or nil
    freeze_unit(carriage)
    if wagon.type == "artillery-wagon" then
        if frozen then
            carriage.targeting = wagon.artillery_auto_targeting
            wagon.artillery_auto_targeting = false
        elseif carriage.targeting ~= nil then
            wagon.artillery_auto_targeting, carriage.targeting = carriage.targeting, nil
        end
    end
end

-- What has to be looked at in every tick
local function look_at_all(id, record)
    local frozen, locomotives = 0, 0
    record.frosted = nil
    for _, carriage in ipairs(record.carriages) do
        if carriage.wagon.type == "locomotive" then
            locomotives = locomotives + 1
            if carriage.frozen then frozen = frozen + 1 end
        end
        if carriage.frozen and not carriage.frost and game.tick >= carriage.frozen + SETTLE_TICKS then
            rest(carriage)
            draw_frost(carriage)
        end
        if carriage.frost then
            record.frosted = record.frosted or {}
            if carriage.frost.alpha ~= (carriage.frozen and 1 or 0) then record.fading = true end
            table.insert(record.frosted, carriage)
        end
    end
    record.brake = locomotives > 0 and frozen == locomotives or nil
    storage.cold_busy[id] = (record.brake or record.frosted) and record or nil
end

-- Heat

-- Begins with the next piece of fuel. Returns whether there was one
local function light(burner)
    local present = burner.currently_burning
    local ash = present and present.name.burnt_result
    local place = burner.burnt_result_inventory
    for slot = 1, #burner.inventory do
        local stack = burner.inventory[slot]
        if stack.valid_for_read and stack.prototype.fuel_value > 0 then
            if ash and place and #place > 0 then
                local result = {name = ash.name, count = 1, quality = present.quality.name}
                if not place.can_insert(result) then return false end -- as in the game, it goes out until that is taken away
                place.insert(result)
            end
            burner.currently_burning = {name = stack.name, quality = stack.quality.name}
            burner.remaining_burning_fuel = stack.prototype.fuel_value
            stack.count = stack.count - 1
            return true
        end
    end
    return false
end

-- Takes heat from the fuel of a locomotive or machine. Returns how many joules there were.
-- One joule always stays, so that the game or light() ends the piece properly
local function burn(entity, joules)
    local burner = entity.burner
    local effectivity = entity.prototype.burner_prototype.effectivity
    local missing = joules / effectivity
    while missing > 0 do
        local left = burner.remaining_burning_fuel - 1
        if left > 0 then
            local taken = math.min(left, missing)
            burner.remaining_burning_fuel = left - taken + 1
            missing = missing - taken
        elseif not light(burner) then
            break
        end
    end
    return joules - missing * effectivity
end

-- Equal parts from all of them, and more from the others when one has no fuel
local function burn_in(entities, joules, after)
    local left = joules
    for i, entity in ipairs(entities) do
        local wanted = left / (#entities - i + 1)
        local got = wanted > 0 and entity.valid and burn(entity, wanted) or 0
        left = left - got
        if after then after(i, got) end
    end
    return joules - left
end

local function find_sources(carriage)
    local box = carriage.wagon.bounding_box
    local from, to = box.left_top, box.right_bottom
    carriage.looked = game.tick
    carriage.sources = carriage.wagon.surface.find_entities_filtered{type = HEAT_SOURCES, area = {
        left_top = {from.x - RADIUS, from.y - RADIUS}, right_bottom = {to.x + RADIUS, to.y + RADIUS}, orientation = box.orientation
    }}
end

-- From what stands beside the wagon. Like a building it takes only what is warmer than FREEZES
local function take(carriage, joules)
    local left = joules
    for _, source in ipairs(carriage.sources) do
        if left <= 0 then break end
        if source.valid then
            local heat = source.prototype.heat_buffer_prototype.specific_heat
            local taken = math.min(left, (source.temperature - FREEZES) * heat)
            if taken > 0 then
                source.temperature = source.temperature - taken / heat
                left = left - taken
            end
        end
    end
    return joules - left
end

local function heat(record)
    -- All heat since the last round is counted at once
    local stands, missing, needs, gains, losses, seconds = record.train.speed == 0, 0, {}, {}, {}, 0
    for i, carriage in ipairs(record.carriages) do
        local time = (game.tick - carriage.checked) / SECOND
        carriage.checked = game.tick
        seconds = math.max(seconds, time)
        losses[i] = carriage.loss * time
        local need = losses[i] + math.min(WARMING * time, CAPACITY * (WARM - carriage.temperature))
        local gain = 0
        if carriage.electric then
            gain = need
        elseif stands then
            if not record.stood or not carriage.sources or game.tick >= carriage.looked + SEARCH_TICKS then find_sources(carriage) end
            gain = take(carriage, need)
        end
        needs[i], gains[i] = need, gain
        missing = missing + need - gain
    end
    record.stood = stands

    local machines = {}
    for i, unit in ipairs(record.heaters) do machines[i] = unit.machine end
    local got = burn_in(machines, missing, function(i, joules)
        local unit = record.heaters[i]
        local power = machines[i].prototype.get_max_power_output(machines[i].quality) * SECOND * seconds
        unit.heating = joules > 0 and math.min(1, joules / power) or nil
        unit.fx.fuel = machines[i].burner.remaining_burning_fuel -- so that its effect sees only what the game burns
    end)
    got = got + burn_in(record.locomotives, missing - got)

    local share = missing > 0 and math.min(1, got / missing) or 0
    for i, carriage in ipairs(record.carriages) do
        local gain = gains[i] + (needs[i] - gains[i]) * share
        carriage.temperature = math.max(OUTSIDE, math.min(WARM, carriage.temperature + (gain - losses[i]) / CAPACITY))
        if carriage.frozen then
            if carriage.temperature >= THAWS then set_frozen(carriage, false) end
        elseif carriage.temperature < FREEZES then
            set_frozen(carriage, true)
        end
    end
end

-- A carriage that gets no more heat freezes at a time that can be calculated, so until then nobody has to look.
-- Fuel put into a train that is only cooling down is counted in time, too. A frozen train has to notice its fuel at once
local function plan(id, record)
    local wait = LONGEST
    for _, carriage in ipairs(record.carriages) do
        if carriage.frozen then
            wait = ROUND
            break
        end
        wait = math.min(wait, math.floor((carriage.temperature - FREEZES) * CAPACITY / carriage.loss))
    end
    put_round(id, record, game.tick + math.max(ROUND, wait) * SECOND)
end

-- Trains

local function release(id)
    local carriage = storage.carriages[id]
    if not carriage then return end
    clear_frost(carriage)
    if carriage.wagon.valid and carriage.frozen then set_frozen(carriage, false) end
    storage.carriages[id] = nil
end

-- After trains.register, which makes the units
function freezing.register(train, old_id_1, old_id_2)
    if old_id_1 then forget(old_id_1) end
    if old_id_2 then forget(old_id_2) end
    local list = train.carriages
    if #list == 0 then return end
    if not is_cold(list[1].surface) then
        if next(storage.carriages) then
            for _, wagon in ipairs(list) do release(wagon.unit_number) end
        end
        return
    end

    local record = {train = train, carriages = {}, heaters = {}, locomotives = {}, moving = true} -- moving: its frost is put in place once
    for i, wagon in ipairs(list) do
        local id = wagon.unit_number
        local carriage = storage.carriages[id]
        if not carriage then
            carriage = {id = id, wagon = wagon, temperature = OUTSIDE, checked = game.tick, loss = data.heating[wagon.name] or 0}
            carriage.electric = wagon.type == "locomotive" and not wagon.burner or nil -- it heats itself with whatever drives it
            storage.carriages[id] = carriage
            script.register_on_object_destroyed(wagon)
            set_frozen(carriage, true)
        end
        freeze_unit(carriage)
        record.carriages[i] = carriage
        local unit = storage.units[id]
        if unit and unit.machine and wagon_types[unit.name].heats then
            unit.heating = nil
            table.insert(record.heaters, unit)
        elseif wagon.type == "locomotive" and wagon.burner then
            table.insert(record.locomotives, wagon)
        end
    end
    forget(train.id)
    storage.cold[train.id] = record
    put_round(train.id, record, game.tick + 1 + train.id % SECOND) -- not all trains in the same tick
    look_at_all(train.id, record)
end

function freezing.remove(id) release(id) end

-- For a new game, after an update and when the setting is changed
function freezing.start()
    freezing.prepare()
    if not data then return end
    for _, train in pairs(game.train_manager.get_trains({})) do freezing.register(train) end
end

-- Undoes everything, before the state is lost
function freezing.stop()
    for id in pairs(storage.carriages or {}) do release(id) end
    for _, record in pairs(storage.cold or {}) do
        for _, unit in ipairs(record.heaters) do unit.heating = nil end
    end
end

function freezing.on_setting(event)
    if event.setting ~= SETTING then return end
    freezing.stop()
    freezing.start()
end

function freezing.on_tick(event)
    if not next(storage.cold) then return end
    local tick = event.tick
    local round = storage.cold_rounds[tick]
    storage.cold_rounds[tick] = nil
    for id, record in pairs(round or {}) do
        if record.train.valid then
            heat(record)
            look_at_all(id, record)
            plan(id, record)
        else
            forget(id)
        end
    end
    for id, record in pairs(storage.cold_busy) do
        local train = record.train
        if not train.valid then
            forget(id)
        else
            local speed = train.speed
            if record.brake and speed ~= 0 then
                speed = speed > 0 and math.max(0, speed - BRAKE) or math.min(0, speed + BRAKE)
                train.speed = speed
            end
            if record.frosted then
                -- A train that stands needs only a look now and then
                local look = (tick + id) % LOOK_TICKS == 0
                if look or speed ~= 0 or record.moving then follow(record, speed, look) end
                if record.fading and tick % FADE_TICKS == 0 then fade(record) end
            end
        end
    end
end

return freezing
