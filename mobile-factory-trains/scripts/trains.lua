-- Trains that have a wagon of this mod. storage.trains[id] is
--   train     the LuaTrain
--   units     its cargo and fluid wagons, in order
--   cargo     ordinary cargo wagons, which feed the machines and take their products
--   tanks     all fluid wagons
--   beacons   units of the beacon wagons
--   burners   locomotives and machines that burn fuel
--   moving    whether it moved in the last tick
--   travelled how far since the poles were moved
--   far       true while no player looks at any of its wagons
--   upgrade   true while one of its wagons is to be upgraded
--   length    in tiles, at most
--   turrets   how many wagons have one
--   slot      its place on the parking, while most hidden machines are there during the ride, see parking.lua
--   exact     units whose machine stays with the wagon then and is moved every tick
--   riders    units whose machine is moved then only now and then: radars and lightning collectors
--   lag       how far since they were looked at, while the machines are parked
--   reach     how far the train can go until the next look
--   calm      while it goes straight on level track: what its first carriage was like, and how far it has gone since, see is_calm
--   pulses    units whose effect has a pulse, by its interval
--   ore       what the mining wagons last saw in the cargo wagons, see effects/mining.lua
--   always    true if one of its effects also needs its pulse while nobody sees it
--   stopped   the tick of its last stop
--   changed   the tick of the last round of work in which something changed, or nil if the next round has to be a full one
--   counts    how much is in each wagon, once nothing has changed for long, see is_idle
--   read      whether somebody reads its signals, see readers.lua
--   woken     the tick in which the game last said that it starts or stops
-- storage.awake[id] has the records that are looked at in every tick. A train that stands is not among them: the game says when it goes on.
-- storage.rounds[turn][id] has all records, by the tick of their rounds of work.
-- The game makes a new train whenever wagons are coupled or uncoupled, so a record never changes its wagons.
local beacon = require("scripts.beacon")
local drill = require("scripts.drill")
local fluids = require("scripts.fluids")
local fuel = require("scripts.fuel")
local hidden = require("scripts.hidden")
local items = require("scripts.items")
local overlay = require("scripts.overlay")
local parking = require("scripts.parking")
local parts = require("scripts.effects.parts")
local reactor = require("scripts.reactor")
local readers = require("scripts.readers")
local recipes = require("scripts.recipes")
local roboport = require("scripts.roboport")
local signals = require("scripts.signals")
local tower = require("scripts.tower")
local units = require("scripts.units")
local wagon_types = require("scripts.wagon-types")
local wires = require("scripts.wires")

local trains = {}

local WORK_TICKS = 15   -- between two rounds of work for a train
local SLOW_TICKS = 60   -- between two rounds of what can wait: fuel, what has spoiled, and the signals of a moving train
local LONG_TICKS = 300  -- between two exchanges with a machine that needs that long for what it is making and has the ingredients for more
local IDLE_TICKS = 600  -- after so long without a change a train only counts what is in its wagons, until that changes
local PAUSE_TICKS = 30  -- between two exchanges of items with a machine that does not work or that may need them soon
local QUIET_ROUNDS = 4  -- after so many rounds without a change the signals of a wagon can wait, too, but not at a station
local CARRIAGE = 7      -- tiles from one carriage to the next
local POLE_STEP = 1.5   -- tiles between two moves of the poles. Their supply area reaches 4 tiles, and moving them costs time
local HAS_UNIT = {["cargo-wagon"] = true, ["fluid-wagon"] = true}

-- passing = true on the way while no player looks at the train: it gets its direction later
local function place_machine(unit, position, moving, passing)
    local machine, type = unit.machine, wagon_types[unit.name]
    if not type.places_machine then
        if type.drill and not unit.moved then
            local before = not moving and machine.position
            unit.moved = moving or math.abs(before.x - position.x) > 0.01 or math.abs(before.y - position.y) > 0.01 or nil
        end
        machine.teleport(position)
        beacon.move(unit)
    end
    if passing then return end
    local direction = hidden.direction_of(unit.wagon)
    if machine.direction ~= direction then machine.direction = direction end
end

-- The unit of an upgraded wagon is found by where its pole is, so that must not be on the parking then
function trains.look_for_upgrades(record)
    record.upgrade = nil
    for _, unit in ipairs(record.units) do
        if unit.wagon.to_be_upgraded() then record.upgrade = true end
    end
end

-- A player or a script has ordered or cancelled the upgrade of a wagon
function trains.on_upgrade(event)
    local record = storage.trains[event.entity.train.id]
    if record then trains.look_for_upgrades(record) end
end

local function forget(id)
    storage.trains[id], storage.awake[id], storage.rounds[id % WORK_TICKS][id] = nil, nil, nil
end

local function add(id, record)
    storage.trains[id], storage.awake[id], storage.rounds[id % WORK_TICKS][id] = record, record, record
end

-- Before the first train is registered
function trains.prepare()
    storage.trains, storage.awake, storage.rounds = {}, {}, {}
    for turn = 0, WORK_TICKS - 1 do storage.rounds[turn] = {} end
end

-- A train starts, stops or is driven by hand
function trains.on_changed_state(event)
    local record = storage.trains[event.train.id]
    if record then
        record.woken, record.changed = event.tick, nil
        storage.awake[event.train.id] = record
    end
end

-- When somebody starts to read the signals, they are brought up to date at once
local function look_for_readers(record)
    local before = record.read
    record.read = readers.any(record.units)
    if record.read and not before then
        for _, unit in ipairs(record.units) do
            signals.update(unit)
            unit.quiet = nil
        end
    end
end

-- The player may have changed what the machine makes
function trains.on_settings(entity)
    local unit = entity and entity.valid and units.of(entity)
    if unit then
        unit.next_exchange = nil
        trains.end_idle(unit)
    end
end

-- The next round of its train is a full one. A window was opened or closed, or settings were pasted, so somebody may read the signals now
function trains.end_idle(unit)
    local record = unit.wagon.valid and storage.trains[unit.wagon.train.id]
    if record then
        record.changed = nil
        look_for_readers(record)
    end
end

-- adopted = units from before the update, by the unit number of their wagon
function trains.register(train, old_id_1, old_id_2, adopted)
    if old_id_1 then forget(old_id_1) end
    if old_id_2 then forget(old_id_2) end

    local carriages, own = train.carriages, false
    for _, carriage in pairs(carriages) do own = own or wagon_types[carriage.name] ~= nil end
    if not own then
        for _, carriage in pairs(carriages) do units.remove(carriage.unit_number) end
        return
    end

    local record = {train = train, units = {}, cargo = {}, tanks = {}, burners = {}, beacons = {}, pulses = {}, exact = {}, riders = {}, moving = false, travelled = 0,
        length = CARRIAGE * #carriages, turrets = 0}
    for i, carriage in ipairs(carriages) do
        if HAS_UNIT[carriage.type] then
            local unit = units.get_or_create(carriage, adopted and adopted[carriage.unit_number])
            unit.cargo_index = nil
            if unit.machine and wagon_types[unit.name].reactor then
                local count = 0
                for _, other in pairs({carriages[i - 1] or false, carriages[i + 1] or false}) do
                    if other and other.name == carriage.name then count = count + 1 end
                end
                reactor.set_neighbours(unit, count)
            end
            table.insert(record.units, unit)
            if unit.machine and wagon_types[unit.name].beacon then table.insert(record.beacons, unit) end
            if unit.machine and unit.machine.burner then table.insert(record.burners, unit.machine) end
            if carriage.type == "fluid-wagon" then table.insert(record.tanks, carriage)
            elseif not unit.machine then
                table.insert(record.cargo, carriage)
                unit.cargo_index = #record.cargo
            end
        elseif carriage.burner then
            table.insert(record.burners, carriage)
        end
    end
    wires.connect_train(record.units)
    beacon.connect(record)
    add(train.id, record)
    trains.look_for_upgrades(record)

    for _, unit in ipairs(record.units) do
        local position = hidden.position_of(unit.wagon)
        unit.at, unit.exact = nil, nil
        overlay.hide(unit)
        unit.pole.teleport(position)
        unit.combinator.teleport(position)
        if unit.machine then place_machine(unit, position) end
        if unit.machine and wagon_types[unit.name].drill then drill.switch(unit) end
        local type = unit.machine and wagon_types[unit.name]
        if type and type.turret then record.turrets = record.turrets + 1 end
        if type and (type.by_chunk or type.by_tiles) then table.insert(record.riders, unit) end
        local effect = type and type.effect
        if effect then
            effect.update(unit, record)
            parts.align(unit, false)
            if effect.move then effect.move(unit, false) end
            if type.places_machine then beacon.move(unit) end
            if effect.pulse then
                local interval = effect.PULSE_TICKS
                record.pulses[interval] = record.pulses[interval] or {}
                table.insert(record.pulses[interval], unit)
                record.always = record.always or effect.always
            end
            if wagon_types[unit.name].tower then
                record.cranes, record.towers = true, record.towers or {}
                table.insert(record.towers, unit)
            end
        end
    end
end

-- What tells by the first carriage whether the train still goes straight on level track
local function look_ahead(record, speed)
    local train = record.train
    local first = speed > 0 and train.front_stock or train.back_stock
    local drawn, position = first.draw_data, first.position
    return drawn.orientation, drawn.height, drawn.position.x - position.x, drawn.position.y - position.y, drawn.slope
end

-- All parts are at rest on their wagons, see parts.ride. The first carriage comes to every curve and ramp before the others,
-- so it is enough to look at that one. Ends with the next round of work at the latest
local function is_calm(record, speed, step)
    local calm = record.calm
    if not calm then return false end
    calm.gone = calm.gone + step
    if calm.gone < calm.left and game.tick < calm.tick and (speed > 0) == calm.forward then
        local orientation, height, x, y, slope = look_ahead(record, speed)
        if slope == 0 and orientation == calm.orientation and height == calm.height and math.abs(x - calm.x) < 0.01 and math.abs(y - calm.y) < 0.01 then return true end
    end
    calm.gone = calm.gone - step -- parts.ride counts this one
    return false
end

local function end_calm(record)
    local calm = record.calm
    if not calm then return end
    record.calm = nil
    for _, unit in ipairs(record.units) do
        if unit.fx.calm then unit.fx.calm.left = unit.fx.calm.left - calm.gone end
    end
end

-- After all wagons were looked at in this tick
local function start_calm(record, speed)
    local left, tick = math.huge, math.huge
    for _, unit in ipairs(record.units) do
        if not unit.exact and not unit.fx.unseen and unit.machine and unit.fx.attached then
            local own = unit.fx.calm
            if not own then return end
            left, tick = math.min(left, own.left), math.min(tick, own.tick)
        end
    end
    local orientation, height, x, y, slope = look_ahead(record, speed)
    if slope ~= 0 then return end
    record.calm = {gone = 0, left = left, tick = tick, forward = speed > 0, orientation = orientation, height = height, x = x, y = y}
end

-- Draws the parts of a wagon as they are now, when it is seen again. Otherwise only what has changed since the last round of work
-- away = true when no wagon of the train can be seen
local function draw(unit, record, surface, away)
    local type = wagon_types[unit.name]
    if away and unit.fx.unseen then
        if type.places_machine then type.effect.update(unit, record) end
        return
    end
    local seen, new = parts.look(unit, surface, unit.wagon.position)
    if not seen and not type.places_machine then return end
    type.effect.update(unit, record)
    if new then
        parts.align(unit, record.moving)
        parts.follow(unit)
    end
    if seen and record.slot and not unit.exact and not type.by_chunk and not type.by_tiles then overlay.show(unit, new) end
end

-- How many ticks a machine can do without new items and fluids, and whether it is making something. It has the ingredients of at least 2 crafts.
-- The game does not say when a machine has finished something, but how far it is. So one with enough for the next craft is left alone until then,
-- unless a player has its window open and could pick another recipe.
-- moving = whether the train moves, ready = whether it has all that it wants, and moved = whether it has just got or given something. If it stands still then, it is so fast that it waits for every round
local function pause_of(unit, type, moved, moving, ready)
    local machine, crafts = unit.machine, type.fluids and 1 or 2
    if type.drill then return moving and PAUSE_TICKS or 0 end -- the oil of one round can fill it
    if machine.type ~= "assembling-machine" and machine.type ~= "furnace" then return SLOW_TICKS end
    local recipe = machine.get_recipe()
    if not recipe or not machine.is_crafting() then return moved and 0 or PAUSE_TICKS end
    local ticks = recipes.get(recipe).time / machine.crafting_speed * 60
    if ready and ticks > SLOW_TICKS and not type.fuel_inputs and not unit.watched then
        local left = math.ceil((1 - machine.crafting_progress) * ticks) + 1
        if left > SLOW_TICKS then return math.min(left, LONG_TICKS), true end
    end
    local rounds = math.floor(crafts * ticks / WORK_TICKS)
    return math.min(type.fuel_inputs and PAUSE_TICKS or SLOW_TICKS, rounds * WORK_TICKS), true
end

-- How much is in each wagon. Nothing for trains with wagons that take what they need from outside
local function counts_of(record)
    local counts = {}
    for i, unit in ipairs(record.units) do
        local type, wagon = unit.machine and wagon_types[unit.name], unit.wagon
        if type and (type.tower or type.robots or type.drill) or unit.watched then return end
        counts[i] = wagon.type == "fluid-wagon" and wagon.get_fluid_count() or wagon.get_item_count()
    end
    return counts
end

-- Whether nothing has changed for long and the train is on nobody's screen, so that this round of work can be left out.
-- Counting is much cheaper than a full round. One item in place of another is seen in the next slow round
local function is_idle(record, tick)
    if not (record.counts and record.changed and record.far) or tick - record.changed < IDLE_TICKS then return false end
    local front = record.train.front_stock
    if not parts.is_away(front.surface_index, front.position, record.length) then return false end
    local counts = counts_of(record)
    if not counts then return false end
    for i, count in ipairs(counts) do
        if count ~= record.counts[i] then
            record.changed = nil
            return false
        end
    end
    return true
end

-- Nothing flows out of a frozen fluid wagon or into it
local function open_tanks(record)
    local result
    for i, wagon in ipairs(record.tanks) do
        if storage.units[wagon.unit_number].frozen then
            result = result or {table.unpack(record.tanks, 1, i - 1)}
        elseif result then
            result[#result + 1] = wagon
        end
    end
    return result or record.tanks
end

-- Items, fluids, fuel and signals. early = this is not the train's turn, but it has just stopped
local function work(record, early)
    local stocks, slow, tanks = {}, game.tick % SLOW_TICKS < WORK_TICKS, open_tanks(record)
    local changed = record.moving or early ~= nil or not record.changed
    for i, wagon in ipairs(record.cargo) do stocks[i] = items.stock_of(wagon) end

    if slow or record.read == nil then look_for_readers(record) end
    end_calm(record)
    local end_of_train, fuel_sources, far = record.train.front_stock, {}, true
    local surface = end_of_train.surface_index
    local away = parts.is_away(surface, end_of_train.position, record.length)
    -- At a station the signals can decide what is loaded and when the train leaves
    local at_station = not record.moving and record.train.state == defines.train_state.wait_station
    for _, unit in ipairs(record.units) do
        local type, stock = unit.machine and wagon_types[unit.name], unit.cargo_index and stocks[unit.cargo_index]
        if type then
            -- Not early: a drill that starts together with the stop finishes its ore more often just when the train leaves, and that ore is lost
            if type.drill and not record.moving and not early and not unit.frozen then drill.update(unit) end
            -- What heats the train gets its fuel, or it could never thaw
            local due = game.tick >= (unit.next_exchange or 0) and (not unit.frozen or type.heats)
            local own = type.inputs and items.stock_of(unit.wagon) -- also for its signals
            local moved, ready = false, true
            if type.drill and due then
                items.unload(unit.wagon.get_inventory(defines.inventory.cargo_wagon), stocks)
            end
            if type.tower and not unit.frozen then tower.update(unit) end
            if type.fluids and due then moved, ready = fluids.exchange(unit.machine, tanks) end
            for _, inputs in pairs(due and {type.inputs or false, type.fuel_inputs or false} or {}) do
                local input, wanted
                if inputs then input, wanted = inputs(unit.machine, unit.wagon) end
                if input and #wanted > 0 then
                    local any, complete = items.supply(input, wanted, stocks, own)
                    moved, ready = any or moved, ready and complete
                end
            end
            if type.products and due then moved = items.unload(unit.machine.get_output_inventory(), stocks) or moved end
            if due then
                local pause, crafting = pause_of(unit, type, moved, record.moving, ready)
                unit.next_exchange = game.tick + pause
                -- The game says that a machine still makes what does not fit into its output
                changed = changed or moved or crafting and unit.machine.status ~= defines.entity_status.full_output
            end
            -- To cargo wagons, and what does not fit there to its own cargo
            if slow and not unit.frozen then
                own = own or items.stock_of(unit.wagon)
                local places = {table.unpack(stocks)}
                if own.inventory then places[#places + 1] = own end
                items.unload(items.trash_of(unit.machine), places)
                if type.spent_fuel then items.unload(unit.machine.burner.burnt_result_inventory, places) end
            end
            if type.robots and unit.frozen then
                roboport.close(unit)
            elseif type.robots then
                roboport.work(unit, stocks, record.moving)
                own, stocks.places = nil, nil
                for _, stock in ipairs(stocks) do stock.contents = nil end
            end
            if type.fuel and slow then
                table.insert(fuel_sources, unit.wagon.get_inventory(defines.inventory.cargo_wagon))
                table.insert(fuel_sources, unit.machine.get_inventory(defines.inventory.chest))
            end
            if type.effect then draw(unit, record, surface, away) end
            if not unit.fx.unseen then far = false end
            stock = own
        end
        if record.read and (slow or at_station or not record.moving and (unit.quiet or 0) < QUIET_ROUNDS) then
            local new = signals.update(unit, stock or nil)
            changed = changed or new
            unit.quiet = new and 0 or (unit.quiet or 0) + 1
        end
    end
    beacon.update(record)
    if #fuel_sources > 0 then fuel.distribute(fuel_sources, record.burners) end
    record.far = far
    if changed then
        record.changed, record.counts = game.tick, nil
    elseif game.tick - record.changed >= IDLE_TICKS then
        record.counts = counts_of(record)
    end
    if record.slot then
        parking.choose(record)
        if slow then parking.update(record) end
    end
end

-- What is drawn on a moving wagon whose machine is parked
local function follow_parts(unit, step)
    local effect = not unit.fx.unseen and unit.machine and wagon_types[unit.name].effect
    if effect then parts.ride(unit, step, effect.move) end
end

-- Moves what is hidden in a wagon after it. passing = as in place_machine. Returns whether its crane is still on the way
local function follow_machine(unit, record, speed, leaving, passing, move_pole)
    -- While nobody looks it does not matter that the game draws the wagon a little beside its position
    local position = passing and unit.wagon.position or hidden.position_of(unit.wagon)
    if move_pole then unit.pole.teleport(position) end
    -- Its wires reach any distance and it does nothing where it is, so it stays behind until the train stops
    if speed == 0 then unit.combinator.teleport(position) end
    if not unit.machine then return false end
    local type = wagon_types[unit.name]
    place_machine(unit, position, speed ~= 0, passing)
    -- Nothing about a drill changes on the way
    local switched = type.drill and (speed == 0 or not record.moving) and drill.switch(unit)
    if type.effect then
        -- Whether it is seen is checked in each round of work, see draw. Every tick would cost more than it saves near a player
        local seen = not unit.fx.unseen
        -- Drills stop at once when the train starts, and so do their moving parts
        if seen and switched then type.effect.update(unit, record) end
        if seen then parts.align(unit, speed ~= 0) end
        if type.effect.move and (seen or type.places_machine) then type.effect.move(unit, speed ~= 0) end
        if type.places_machine then beacon.move(unit) end
    end
    return type.tower and tower.follow(unit, leaving)
end

-- The game moves only the wagons, so what is hidden in them is moved after them, or parked.
-- A machine and its pole are always moved together, so it keeps its power
local function follow(record, speed, leaving)
    local step, list = math.abs(speed), record.units
    record.travelled = record.travelled + step
    -- Not in the first tick, in which the drills are switched off, and not until all cranes are folded
    local parked, back = record.moving and speed ~= 0 and not record.cranes and not record.upgrade, false
    if parked then
        if not record.slot then parking.enter(record) end
        record.lag = record.lag + step
        if #record.riders > 0 and record.lag > record.reach then parking.move_riders(record) end
        if record.far or is_calm(record, speed, step) then
            list = record.exact
            if #list == 0 then return end
        else
            end_calm(record)
        end
    elseif record.slot then
        end_calm(record)
        parking.leave(record)
        back = true
    end
    local move_poles = record.travelled > POLE_STEP or speed == 0 or back
    if move_poles then record.travelled = 0 end
    if not parked then record.cranes = nil end

    for _, unit in ipairs(list) do
        if parked and not unit.exact then
            follow_parts(unit, step)
        elseif follow_machine(unit, record, speed, leaving, parked and unit.fx.unseen, move_poles) then
            record.cranes = true
        end
    end
    if parked and not record.far and not record.calm then start_calm(record, speed) end
end

-- Cranes that fold or unfold while the train stands
local function follow_cranes(record, leaving)
    record.cranes = nil
    for _, unit in ipairs(record.units) do
        if unit.machine and wagon_types[unit.name].tower and tower.follow(unit, leaving) then record.cranes = true end
    end
end

-- At a stop or a signal nothing waits for its turn: machines exchange and signals follow at once.
-- The speed tells it in the same tick as the event of the game would, and for trains driven by hand, too
local function on_stopped(record, early)
    for _, unit in ipairs(record.units) do unit.next_exchange, unit.quiet = nil, nil end
    work(record, early)
    for _, unit in ipairs(record.units) do unit.next_exchange = nil end -- what is loaded right after the stop is taken in the next round
end

-- A crane has to be folded before the train leaves, and a train on its way can stand for a moment before it moves
local function may_sleep(record, tick)
    local train = record.train
    return train.speed == 0 and not (record.moving or record.towers or record.cranes) and tick - (record.woken or 0) >= WORK_TICKS
        and train.state ~= defines.train_state.on_the_path
end

function trains.on_tick(event)
    local tick, turn = event.tick, event.tick % WORK_TICKS
    for id, record in pairs(storage.awake) do
        local train = record.train
        if train.valid then
            local speed, was_moving = train.speed, record.moving
            local leaving, waits
            if record.towers then leaving, waits = tower.hold(record, speed) end
            if speed ~= 0 or was_moving then
                follow(record, speed, leaving)
                record.moving = speed ~= 0 and not waits
            elseif record.cranes or leaving then
                follow_cranes(record, leaving)
            end
            if speed == 0 and was_moving then
                record.stopped = tick
                on_stopped(record, id % WORK_TICKS ~= turn)
            end
        else
            forget(id)
        end
    end
    for id, record in pairs(storage.rounds[turn]) do
        if not record.train.valid then
            forget(id)
        elseif record.stopped ~= tick then
            if storage.awake[id] then
                if may_sleep(record, tick) then storage.awake[id] = nil end
            elseif record.train.speed ~= 0 then
                storage.awake[id] = record -- another mod moves it, which the game does not say
            end
            if storage.awake[id] or tick % SLOW_TICKS < WORK_TICKS or not is_idle(record, tick) then work(record) end
        end
    end
end

-- Effects that run between two rounds of work
function trains.pulse(interval)
    for _, record in pairs(storage.trains) do
        local list = record.pulses[interval]
        if list and (record.always or not record.far) and record.train.valid then
            for _, unit in ipairs(list) do
                local effect = wagon_types[unit.name].effect
                if not unit.fx.unseen or effect.always then effect.pulse(unit) end
            end
        end
    end
end

return trains
