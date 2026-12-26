-- Fluid behind the windows, pumps and smoke of the refinery and chemical wagons.
local parts = require("scripts.effects.parts")
local fluid_machine = {move = parts.follow}

for _, wagon in pairs({"refinery-wagon", "chemical-wagon"}) do
    parts.use_ramps(wagon, require("__mobile-factory-trains-graphics__.graphics.entity." .. wagon .. ".ramp"))
end
-- Height of the chimney of each 3D model, 64 units per tile. It stands in the middle of the wagon
local CHIMNEY = {
    ["refinery-wagon"] = require("__mobile-factory-trains-graphics__.graphics.entity.refinery-wagon.points").chimney.height,
    ["chemical-wagon"] = require("__mobile-factory-trains-graphics__.graphics.entity.chemical-wagon.points").chimney.height
}
local WHITE = {1, 1, 1}

-- speed = frames per tick while working, tint = which recipe tint it takes
-- Not while working it is hidden, but always = still shown, idle = still shown when a recipe is set
-- Colours and speeds as on the standalone buildings: the refinery always shows its fluid, the chemical plant only while working.
local LAYERS = {
    ["refinery-wagon"] = {
        {animation = "refinery-wagon-fluid", speed = 0.2, tint = 1, idle = true},
        {animation = "refinery-wagon-motion", speed = 0.25, always = true},
        {animation = "refinery-wagon-smoke", speed = 0.75, smoke = true},
        {animation = "refinery-wagon-flame", speed = 0.75, smoke = true}
    },
    ["chemical-wagon"] = {
        {animation = "chemical-wagon-vat", speed = 0, tint = 1},
        {animation = "chemical-wagon-fluid", speed = 0.2, tint = 1},
        {animation = "chemical-wagon-foam", speed = 0.2, tint = 2},
        {animation = "chemical-wagon-motion", speed = 0.25, always = true},
        {animation = "chemical-wagon-smoke-outer", speed = 0.5, tint = 3, smoke = true},
        {animation = "chemical-wagon-smoke-inner", speed = 0.5, tint = 4, smoke = true}
    }
}

local function create(unit)
    local objects = {}
    for i, layer in ipairs(LAYERS[unit.name]) do
        if layer.smoke then -- stays upright
            objects[i] = parts.attach_upright(unit.wagon, rendering.draw_animation{
                animation = layer.animation, animation_speed = 0, visible = false, render_layer = "higher-object-under",
                target = unit.wagon, surface = unit.wagon.surface
            }, {0, -CHIMNEY[unit.name] * math.sqrt(0.5) / 64}, {height = CHIMNEY[unit.name]})
        else
            objects[i] = parts.draw(unit.wagon, layer.animation, {visible = false})
        end
    end
    unit.fx.layers = objects
end

function fluid_machine.update(unit)
    local fx = unit.fx
    if not fx.layers then create(unit) end

    local running = parts.is_running(unit.machine)
    local recipe = unit.machine.get_recipe()
    local name = recipe and recipe.name or ""
    if running == fx.running and name == fx.recipe then return end

    local tints = recipe and name ~= fx.recipe and recipe.prototype.crafting_machine_tints
    -- Colours that the recipe leaves out are black here, but the game draws them white
    local missing = tints and prototypes.mod_data["fluid-wagon-missing-tints"].data[name] or {}
    local shown = {}
    for i, layer in ipairs(LAYERS[unit.name]) do
        local object = fx.layers[i]
        if tints and layer.tint then object.color = missing[tostring(layer.tint)] and WHITE or tints[layer.tint] end
        object.animation_speed = running and layer.speed or 0
        if running or layer.always or (layer.idle and recipe) then shown[#shown + 1] = object else object.visible = false end
    end
    fx.running, fx.recipe = running, name
    parts.set(unit, shown)
end

function fluid_machine.moving(unit) return {unit.fx.layers[unit.name == "refinery-wagon" and 2 or 4]} end

return fluid_machine
