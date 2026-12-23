-- Ore in the bins of the mining wagon, chunks on its conveyors and falling into the bins, and the turning drill.
-- Everything the mod needs at runtime is fx.update(pair, cargo_wagons) every 15 ticks and fx.pour(pair) every 5.
-- pair = {master = the wagon, slave = its hidden drill}; the module keeps its own state in the same table.
local ore_color = require("ore-color")
local chute = require("mining-chute")
local ramp = require("ramp") -- shared by all wagons: hides the parts on ramps and picks their layer. Needs ramp.follow(pair) every tick while the wagon moves
local fx = {}

local points = require("__mobile-factory-trains-graphics__.graphics.entity.mining-wagon.points")
local LEVELS = 8          -- frames of the ore sheets, from a few chunks to a heap
local DRILL_SPIN = 0.25   -- frames per tick
local BELT_SPEED = 0.2
local MIXED = 0.1         -- a second ore is shown from this share on
local RECENT = 150        -- ticks for which chunks of the previous ore are still among the falling ones

local function create(pair)
    local master, objects = pair.master, {}
    local function draw(key, orientation, reach)
        return rendering.draw_animation{
            animation = "mining-wagon-" .. key, target = master, surface = master.surface, animation_speed = 0, visible = false,
            orientation = orientation, orientation_target = master, use_target_orientation = true,
            oriented_offset = reach and {0, (orientation == 0 and -reach or reach) / 64} or nil, -- turns with the wagon, but not with orientation
            render_layer = "higher-object-under"
        }
    end
    -- Later ones are drawn over earlier ones. Each sheet shows one end of the wagon, the other end is the same half a turn on
    for i, orientation in ipairs({0, 0.5}) do
        objects["ore" .. i] = draw("ore", orientation, points.bin.middle)
        objects["second" .. i] = draw("ore2", orientation, points.bin.middle)
        objects["belt" .. i] = draw("belt", orientation, points.belt.middle)
        objects["beltmix" .. i] = draw("belt2", orientation, points.belt.middle)
    end
    objects.drill = draw("motion", 0)
    pair.objects, pair.look = objects, nil
end

-- First item that the drill gets from its ore, and the particle that belongs to it
local function mined(slave)
    local target = slave.mining_target
    if not target then return end
    local properties = target.prototype.mineable_properties
    for _, product in pairs(properties.products or {}) do
        if product.type == "item" then return product.name, properties.mining_particle end
    end
end

-- How full the bins look and with which ores. The wagon's own slot is emptied into the train's cargo wagons at once,
-- so with such wagons the bins show how much of their space the ore takes
local function load(pair, cargo_wagons)
    local amounts, stacks, slots = {}, 0, 0
    local function add(wagon)
        local inventory = wagon.get_inventory(defines.inventory.cargo_wagon)
        if not inventory then return end
        slots = slots + #inventory
        for _, item in pairs(inventory.get_contents()) do
            if ore_color.is_ore(item.name) then
                amounts[item.name] = (amounts[item.name] or 0) + item.count
                stacks = stacks + item.count / prototypes.item[item.name].stack_size
            end
        end
    end
    add(pair.master)
    local own = slots > 0 and stacks / slots or 0
    if #cargo_wagons > 0 then
        slots, stacks = 0, 0
        for _, wagon in pairs(cargo_wagons) do if wagon.valid then add(wagon) end end
    end
    local fill = math.max(own, slots > 0 and stacks / slots or 0)

    local first, second, total = nil, nil, 0
    for name, amount in pairs(amounts) do
        total = total + amount
        if not first or amount > amounts[first] then first, second = name, first
        elseif not second or amount > amounts[second] then second = name end
    end
    if second and amounts[second] < MIXED * total then second = nil end
    return fill, first, second
end

-- cargo_wagons = the ordinary cargo wagons of the train, which take the ore
function fx.update(pair, cargo_wagons)
    local master, slave = pair.master, pair.slave
    if not (master and master.valid and slave and slave.valid) then return end
    if not (pair.objects and pair.objects.drill.valid) then create(pair) end

    local working = slave.status == defines.entity_status.working or slave.status == defines.entity_status.low_power
    if working then
        local item, particle = mined(slave)
        if item then
            -- On a mixed deposit the drill changes its ore every 10 pieces. For a moment both are on the conveyor
            if item ~= pair.ore then pair.ore, pair.particle, pair.ore2, pair.particle2, pair.tick2 = item, particle, pair.ore, pair.particle, pair.tick end
            pair.tick = game.tick
        end
        if pair.ore2 and game.tick - pair.tick2 > RECENT then pair.ore2 = nil end
    end
    pair.pouring = working and pair.ore ~= nil

    local fill, first, second = load(pair, cargo_wagons)
    first = first or pair.ore
    local level = math.min(LEVELS, math.ceil(fill * LEVELS)) - 1
    if working and level < 0 then level = 0 end
    pair.fill_level = level

    local look = table.concat({tostring(working), level, first or "", second or "", pair.ore and pair.ore2 and (pair.ore < pair.ore2 and pair.ore .. pair.ore2 or pair.ore2 .. pair.ore) or pair.ore or ""}, "/")
    if look == pair.look then return end
    pair.look = look
    local objects, parts = pair.objects, {pair.objects.drill}
    -- ramp shows all the parts it is given, so it gets only those that this look needs
    local function show(object, wanted)
        if wanted then parts[#parts + 1] = object else object.visible = false end
    end
    objects.drill.animation_speed = working and DRILL_SPIN or 0
    for i = 1, 2 do
        local ore, other, belt, mix = objects["ore" .. i], objects["second" .. i], objects["belt" .. i], objects["beltmix" .. i]
        local ore_shown = level >= 0 and first ~= nil
        local belt_shown = pair.ore ~= nil and (working or level >= 0)
        show(ore, ore_shown)
        show(other, ore_shown and second ~= nil)
        show(belt, belt_shown)
        show(mix, belt_shown and pair.ore2 ~= nil)
        belt.animation_speed = working and BELT_SPEED or 0
        if ore_shown then
            ore.animation_frame, other.animation_frame = level, level
            ore.color = ore_color.get(first)
            if second then other.color = ore_color.get(second) end
        end
        mix.animation_speed = belt.animation_speed
        if pair.ore2 then mix.animation_frame = belt.animation_frame end
        -- In a fixed order, so that the chunks keep their colours when the drill changes its ore
        local a, b = pair.ore, pair.ore2
        if a and b and b < a then a, b = b, a end
        if a then belt.color = ore_color.get(a) end
        if b then mix.color = ore_color.get(b) end
    end
    ramp.set_parts(pair, parts)
end

-- Drops a chunk from the end of each conveyor. The particles are copies of the ones the game throws up while mining the same ore.
-- Not while the wagon moves: chunks that have landed stay where they are
function fx.pour(pair)
    if not (pair.pouring and pair.master.valid and pair.level >= 0) then return end
    local master = pair.master
    if master.speed ~= 0 then return end
    local drawn = master.draw_data
    for side = -1, 1, 2 do
        local second = pair.ore2 and math.random() < 0.5
        local particle = "mining-wagon-" .. ((second and pair.particle2 or pair.particle) or "stone-particle")
        if not prototypes.particle[particle] then particle = "mining-wagon-stone-particle" end
        if pair.level > 0 or pair.near then particle = particle .. "-elevated" end
        local x, y, dx, dy, height, speed = chute.fall(master.orientation, side, (pair.fill_level + 0.35) / (LEVELS - 0.65), math.random(), math.random(), math.random())
        master.surface.create_particle{
            name = particle, position = {drawn.position.x + x, drawn.position.y + y}, movement = {dx, dy},
            height = height, vertical_speed = speed, frame_speed = 1
        }
    end
end

return fx
