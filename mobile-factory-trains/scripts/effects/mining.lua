-- Ore in the bins of the mining wagon, chunks on its conveyors and falling into the bins, and the turning drill.
local chute = require("scripts.effects.chute")
local ore_color = require("scripts.effects.ore-color")
local parts = require("scripts.effects.parts")
local mining = {PULSE_TICKS = 5, move = parts.follow}

local points = require("__mobile-factory-trains-graphics__.graphics.entity.mining-wagon.points")
parts.use_ramps("mining-wagon", require("__mobile-factory-trains-graphics__.graphics.entity.mining-wagon.ramp"))
local LEVELS = 8          -- frames of the ore sheets, from a few chunks to a heap
local DRILL_SPIN = 0.25   -- frames per tick
local BELT_SPEED = 0.2
local MIXED = 0.1         -- a second ore is shown from this share on
local RECENT = 150        -- ticks for which chunks of the previous ore are still among the falling ones

local function create(unit)
    local wagon, objects = unit.wagon, {}
    local function draw(key, orientation, reach)
        return parts.draw(wagon, "mining-wagon-" .. key, {
            visible = false, orientation = orientation,
            oriented_offset = reach and {0, (orientation == 0 and -reach or reach) / 64} or nil -- turns with the wagon, but not with orientation
        })
    end
    -- Later ones are drawn over earlier ones. Each sheet shows one end of the wagon, the other end is the same half a turn on
    for i, orientation in ipairs({0, 0.5}) do
        objects["ore" .. i] = draw("ore", orientation, points.bin.middle)
        objects["second" .. i] = draw("ore2", orientation, points.bin.middle)
        objects["belt" .. i] = draw("belt", orientation, points.belt.middle)
        objects["beltmix" .. i] = draw("belt2", orientation, points.belt.middle)
    end
    objects.drill = draw("motion", 0)
    unit.fx.objects = objects
end

-- First item that the drill gets from its ore, and the particle that belongs to it
local function mined(machine)
    local target = machine.mining_target
    if not target then return end
    local properties = target.prototype.mineable_properties
    for _, product in pairs(properties.products or {}) do
        if product.type == "item" then return product.name, properties.mining_particle end
    end
end

-- The ore in some wagons: {amounts by name, stacks, slots}
local function ore_in(wagons)
    local ore = {amounts = {}, stacks = 0, slots = 0}
    for _, wagon in pairs(wagons) do
        local inventory = wagon.get_inventory(defines.inventory.cargo_wagon)
        if inventory then
            ore.slots = ore.slots + #inventory
            for _, item in pairs(inventory.get_contents()) do
                if ore_color.is_ore(item.name) then
                    ore.amounts[item.name] = (ore.amounts[item.name] or 0) + item.count
                    ore.stacks = ore.stacks + item.count / prototypes.item[item.name].stack_size
                end
            end
        end
    end
    return ore
end

local function share(ore) return ore.slots > 0 and ore.stacks / ore.slots or 0 end

-- How full the bins look and with which ores. The wagon's own slot is emptied into the train's cargo wagons at once,
-- so with such wagons the bins show how much of their space the ore takes. cargo = the ore in them
local function filling(own_wagon, cargo)
    local own, amounts = ore_in({own_wagon}), {}
    for _, ore in ipairs({own, cargo}) do
        for name, amount in pairs(ore.amounts) do amounts[name] = (amounts[name] or 0) + amount end
    end

    local first, second, total = nil, nil, 0
    for name, amount in pairs(amounts) do
        total = total + amount
        if not first or amount > amounts[first] then first, second = name, first
        elseif not second or amount > amounts[second] then second = name end
    end
    if second and amounts[second] < MIXED * total then second = nil end
    return {level = math.max(share(own), share(cargo)), first = first, second = second}
end

-- All mining wagons of a train share one look at its cargo wagons, kept in train.ore.
-- now = true: a drill has started or stopped, so its bins should be right at once
local function look(unit, train, now)
    local fx, tick = unit.fx, game.tick
    if not train.ore or tick - train.ore.tick >= parts.LOOK_TICKS or now and train.ore.tick ~= tick then
        train.ore = ore_in(train.cargo)
        train.ore.tick = tick
    end
    if fx.looked == train.ore.tick and not now then return end
    fx.looked, fx.filling = train.ore.tick, filling(unit.wagon, train.ore)
end

function mining.update(unit, train)
    local fx, machine = unit.fx, unit.machine
    if not fx.objects then create(unit) end

    local working = parts.is_running(machine)
    if working then
        local item, particle = mined(machine)
        if item then
            -- On a mixed deposit the drill changes its ore every 10 pieces. For a moment both are on the conveyor
            if item ~= fx.ore then fx.ore, fx.particle, fx.ore2, fx.particle2, fx.tick2 = item, particle, fx.ore, fx.particle, fx.tick end
            fx.tick = game.tick
        end
        if fx.ore2 and game.tick - fx.tick2 > RECENT then fx.ore2 = nil end
    end
    fx.pouring = working and fx.ore ~= nil

    look(unit, train, working ~= fx.working)
    fx.working = working
    local first, second = fx.filling.first or fx.ore, fx.filling.second
    local level = math.min(LEVELS, math.ceil(fx.filling.level * LEVELS)) - 1
    if working and level < 0 then level = 0 end
    fx.fill_level = level

    -- Both ores on the conveyor, in a fixed order, so that the chunks keep their colours when the drill changes its ore
    local ore_a, ore_b = fx.ore, fx.ore2
    if ore_a and ore_b and ore_b < ore_a then ore_a, ore_b = ore_b, ore_a end
    local state = table.concat({tostring(working), level, first or "", second or "", ore_a or "", ore_b or ""}, "/")
    if state == fx.look then return end
    fx.look = state
    local objects, shown = fx.objects, {fx.objects.drill}
    local function show(object, wanted)
        if wanted then shown[#shown + 1] = object else object.visible = false end
    end
    objects.drill.animation_speed = working and DRILL_SPIN or 0
    for i = 1, 2 do
        local ore, other, belt, mix = objects["ore" .. i], objects["second" .. i], objects["belt" .. i], objects["beltmix" .. i]
        local ore_shown = level >= 0 and first ~= nil
        local belt_shown = fx.ore ~= nil and (working or level >= 0)
        show(ore, ore_shown)
        show(other, ore_shown and second ~= nil)
        show(belt, belt_shown)
        show(mix, belt_shown and fx.ore2 ~= nil)
        belt.animation_speed = working and BELT_SPEED or 0
        if ore_shown then
            ore.animation_frame, other.animation_frame = level, level
            ore.color = ore_color.get(first)
            if second then other.color = ore_color.get(second) end
        end
        mix.animation_speed = belt.animation_speed
        if fx.ore2 then mix.animation_frame = belt.animation_frame end
        if ore_a then belt.color = ore_color.get(ore_a) end
        if ore_b then mix.color = ore_color.get(ore_b) end
    end
    parts.set(unit, shown)
end

-- Drops a chunk from the end of each conveyor. The particles are copies of the ones the game throws up while mining the same ore
function mining.pulse(unit)
    local fx, wagon = unit.fx, unit.wagon
    if not fx.pouring then return end
    local drawn = wagon.draw_data
    for side = -1, 1, 2 do
        local second = fx.ore2 and math.random() < 0.5
        local particle = "mining-wagon-" .. ((second and fx.particle2 or fx.particle) or "stone-particle")
        if not prototypes.particle[particle] then particle = "mining-wagon-stone-particle" end
        if fx.near then particle = particle .. "-elevated" end
        local x, y, dx, dy, height, speed = chute.fall(drawn.orientation, side, (fx.fill_level + 0.35) / (LEVELS - 0.65), math.random(), math.random(), math.random())
        wagon.surface.create_particle{
            name = particle, position = {drawn.position.x + x, drawn.position.y + y}, movement = {dx, dy},
            height = height, vertical_speed = speed, frame_speed = 1
        }
    end
end

function mining.moving(unit) return {unit.fx.objects.drill} end

function mining.above_frost(unit) local o = unit.fx.objects return {o.ore1, o.ore2, o.second1, o.second2, o.belt1, o.belt2, o.beltmix1, o.beltmix2} end

return mining
