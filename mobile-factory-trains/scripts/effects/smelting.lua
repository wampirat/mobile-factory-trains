-- Ore, glowing windows, fans and smoke of the two smelting wagons.
local ore_color = require("scripts.effects.ore-color")
local parts = require("scripts.effects.parts")
local smelting = {PULSE_TICKS = 6, move = parts.follow}

local CHIMNEY = require("__mobile-factory-trains-graphics__.graphics.entity.burner-wagon.points").chimney
for _, wagon in pairs({"burner-wagon", "furnace-wagon"}) do
    parts.use_ramps(wagon, require("__mobile-factory-trains-graphics__.graphics.entity." .. wagon .. ".ramp"))
end
local POUR_SPEED = 0.15 -- frames per tick, 6 frames move the ore by a quarter of a tile

-- speed = frames per tick while working, always = also shown, but still, while not working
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

local function create(unit)
    local fx, wagon = unit.fx, unit.wagon
    -- The ore comes first, so the glow is drawn over it: in the bins, and on the chutes, where it slides into the furnace
    fx.ore_layers = {
        parts.draw(wagon, unit.name .. "-ore", {animation_offset = 0, visible = false}),
        parts.draw(wagon, unit.name .. "-pour", {animation_offset = 0, visible = false})
    }
    fx.layers = {}
    for i, layer in ipairs(LAYERS[unit.name]) do
        fx.layers[i] = parts.draw(wagon, layer.animation, {animation_offset = layer.always and 0 or unit.id * 5 % 16, visible = false})
    end
end

-- First item that each recipe takes, or false. Depends only on the prototypes, so it need not be saved
local ores = {}
local function ore_of(recipe)
    if ores[recipe.name] == nil then
        ores[recipe.name] = false
        for _, ingredient in pairs(recipe.ingredients) do
            if ingredient.type == "item" then ores[recipe.name] = ingredient.name break end
        end
    end
    return ores[recipe.name]
end

-- Name of the item that is being smelted, or false when there is none in the machine
local function smelted(machine, running)
    local recipe = machine.get_recipe()
    if not recipe then return false end
    if not running and not machine.is_crafting() and machine.get_inventory(defines.inventory.crafter_input).is_empty() then return false end
    return ore_of(recipe)
end

function smelting.update(unit)
    local fx = unit.fx
    if not fx.layers then create(unit) end

    local running = parts.is_running(unit.machine)
    if not parts.is_look_due(unit) and running == fx.running then return end
    local ore = smelted(unit.machine, running)
    if running == fx.running and ore == fx.ore then return end
    fx.running, fx.ore = running, ore

    local shown = {}
    local function switch(object, on)
        if on then shown[#shown + 1] = object else object.visible = false end
    end
    for i, layer in ipairs(LAYERS[unit.name]) do
        fx.layers[i].animation_speed = running and layer.speed or 0
        switch(fx.layers[i], running or layer.always)
    end
    fx.ore_layers[2].animation_speed = running and POUR_SPEED or 0
    for _, object in ipairs(fx.ore_layers) do
        if ore then object.color = ore_color.get(ore) end
        switch(object, ore)
    end
    parts.set(unit, shown)
end

function smelting.pulse(unit)
    local fx = unit.fx
    if unit.name == "burner-wagon" and fx.running then parts.puff(unit, "burner-wagon-smoke", CHIMNEY) end
end

function smelting.moving(unit) return {unit.fx.layers[3]} end -- the fans of the furnace wagon

return smelting
