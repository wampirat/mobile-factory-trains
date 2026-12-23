-- Ore, glowing windows, fans and smoke of the two smelting wagons. The mod calls fx.update(pair), fx.smoke(pair)
-- and, every tick while the wagon moves, ramp.follow(pair) from ramp.lua.
-- pair = {master = the wagon, slave = its hidden machine}; the module keeps its own state in the same table.
local ore_color = require("ore-color")
local ramp = require("ramp")

local fx = {}

-- Chimneys of the 3D model of the burner wagon, 64 units per tile: distance from the middle of the wagon and height
local chimney = require("__mobile-factory-trains-graphics__.graphics.entity.burner-wagon.points").chimney
local CHIMNEY_U, CHIMNEY_Z = chimney.distance, chimney.height
local K = math.sqrt(0.5)

local POUR_SPEED = 0.15 -- frames per tick, 6 frames move the ore by a quarter of a tile

-- speed = frames per tick while working, always = also shown, but still, while not working
-- The ore comes first, so the glow is drawn over it
local LAYERS = {
    ["furnace-wagon"] = {
        {animation = "furnace-wagon-light", speed = 0},
        {animation = "furnace-wagon-fire", speed = 0.2},
        {animation = "furnace-wagon-motion", speed = 0.8, always = true}
    },
    ["burner-wagon"] = {
        {animation = "burner-wagon-light", speed = 0},
        {animation = "burner-wagon-fire", speed = 0.2}
    }
}

local function create(pair)
    local master, objects = pair.master, {}
    -- The ore in the bins, and the ore on the chutes, which slides into the furnace while it works
    pair.ore_objects = {}
    for i, part in ipairs({"ore", "pour"}) do
        pair.ore_objects[i] = rendering.draw_animation{
            animation = master.name .. "-" .. part, target = master, surface = master.surface, animation_speed = 0, animation_offset = 0, visible = false,
            orientation_target = master, use_target_orientation = true, render_layer = "higher-object-under"
        }
    end
    for i, layer in ipairs(LAYERS[master.name]) do
        objects[i] = rendering.draw_animation{
            animation = layer.animation, target = master, surface = master.surface, animation_speed = 0, visible = false,
            animation_offset = layer.always and 0 or master.unit_number * 5 % 16,
            orientation_target = master, use_target_orientation = true, render_layer = "higher-object-under"
        }
    end
    pair.objects, pair.running, pair.ore = objects, nil, nil
end

-- Name of the item that is being smelted, or false when there is none in the machine
local function smelted(slave, running)
    local recipe = slave.get_recipe()
    if not recipe or not (running or slave.is_crafting()) and slave.get_inventory(defines.inventory.crafter_input).is_empty() then return false end
    for _, ingredient in pairs(recipe.ingredients) do
        if ingredient.type == "item" then return ingredient.name end
    end
    return false
end

-- Call every 15 ticks or so: starts and stops the effects
function fx.update(pair)
    local master, slave = pair.master, pair.slave
    if not (master and master.valid and slave and slave.valid) then return end
    if not (pair.objects and pair.objects[1].valid and pair.ore_objects and pair.ore_objects[1].valid) then create(pair) end

    local running = slave.status == defines.entity_status.working or slave.status == defines.entity_status.low_power
    local ore = smelted(slave, running)
    if running == pair.running and ore == pair.ore then return end

    -- ramp.lua shows its parts whenever the wagon is not on a ramp, so it only gets those that are switched on
    local shown = {}
    local function switch(object, on)
        if on then shown[#shown + 1] = object else object.visible = false end
    end
    for i, layer in ipairs(LAYERS[master.name]) do
        pair.objects[i].animation_speed = running and layer.speed or 0
        switch(pair.objects[i], running or layer.always)
    end
    for i, object in ipairs(pair.ore_objects) do
        if ore then object.color = ore_color.get(ore) end
        if i == 2 then object.animation_speed = running and POUR_SPEED or 0 end
        switch(object, ore)
    end
    ramp.set_parts(pair, shown)
    pair.running, pair.ore = running, ore
end

-- Call every few ticks: one puff from one of the two chimneys, in turns
function fx.smoke(pair)
    local master = pair.master
    if not (pair.running and pair.level >= 0 and master.valid and master.name == "burner-wagon") then return end
    pair.chimney = -(pair.chimney or 1)
    local drawn = master.draw_data
    -- Angle of the model in the sprite that the game picks for this direction (see drawn_shift in pack.py)
    local angle = drawn.orientation * 2 * math.pi
    angle = math.atan2(math.sin(angle) * K, math.cos(angle))
    local s, c = math.sin(angle), math.cos(angle)
    local u = pair.chimney * CHIMNEY_U * (1 + 0.245 * c * c)
    master.surface.create_trivial_smoke{name = "burner-wagon-smoke", position = {
        drawn.position.x + u * s / 64, drawn.position.y - K * (u * c + CHIMNEY_Z) / 64
    }}
end

return fx
