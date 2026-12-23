-- Fluid behind the windows, pumps and smoke of the refinery and chemical wagons.
-- Everything the mod needs at runtime is fx.update(pair) and fx.follow(pair).
-- pair = {master = the wagon, slave = its hidden machine}; the module keeps its own state in the same table.
local ramp = require("ramp") -- shared by all wagons: hides the parts on ramps, picks their layer on elevated rails
local fx = {}

-- Top of the chimney of each 3D model, 64 units per tile. The chimney stands in the middle of the wagon
local CHIMNEY = {
    ["refinery-wagon"] = require("__mobile-factory-trains-graphics__.graphics.entity.refinery-wagon.points").chimney.height * math.sqrt(0.5),
    ["chemical-wagon"] = require("__mobile-factory-trains-graphics__.graphics.entity.chemical-wagon.points").chimney.height * math.sqrt(0.5)
}
local WHITE = {1, 1, 1}

-- speed = frames per tick while working, tint = which recipe tint it takes, idle = also shown, but still, while not working.
-- Colours and speeds as on the standalone buildings: the refinery always shows its fluid, the chemical plant only while working.
local LAYERS = {
    ["refinery-wagon"] = {
        {animation = "refinery-wagon-fluid", speed = 0.2, tint = 1, idle = true},
        {animation = "refinery-wagon-motion", speed = 0.25, idle = true, always = true},
        {animation = "refinery-wagon-smoke", speed = 0.75, smoke = true},
        {animation = "refinery-wagon-flame", speed = 0.75, smoke = true}
    },
    ["chemical-wagon"] = {
        {animation = "chemical-wagon-vat", speed = 0, tint = 1},
        {animation = "chemical-wagon-fluid", speed = 0.2, tint = 1},
        {animation = "chemical-wagon-foam", speed = 0.2, tint = 2},
        {animation = "chemical-wagon-motion", speed = 0.25, idle = true, always = true},
        {animation = "chemical-wagon-smoke-outer", speed = 0.5, tint = 3, smoke = true},
        {animation = "chemical-wagon-smoke-inner", speed = 0.5, tint = 4, smoke = true}
    }
}

local function create(pair)
    local master, objects = pair.master, {}
    for i, layer in ipairs(LAYERS[master.name]) do
        objects[i] = rendering.draw_animation{
            animation = layer.animation, target = master, surface = master.surface, animation_speed = 0, visible = false,
            orientation_target = not layer.smoke and master or nil, use_target_orientation = not layer.smoke or nil,
            render_layer = "higher-object-under"
        }
    end
    pair.objects = objects
    pair.running, pair.recipe, pair.smoke_orientation = nil, nil, nil
end

-- Keeps the smoke on the chimney. draw_data.position is already raised on elevated rails, and so is the target, hence + height.
-- Call every few ticks; it does something only in curves and on ramps
function fx.follow(pair)
    local master = pair.master
    if not (pair.running and master.valid) then return end
    local drawn = master.draw_data
    if drawn.orientation == pair.smoke_orientation and drawn.height == pair.smoke_height then return end
    pair.smoke_orientation, pair.smoke_height = drawn.orientation, drawn.height
    local offset = {drawn.position.x - master.position.x, drawn.position.y - master.position.y + drawn.height - CHIMNEY[master.name] / 64}
    for i, layer in ipairs(LAYERS[master.name]) do
        if layer.smoke then pair.objects[i].target = {entity = master, offset = offset} end
    end
end

-- Call every 15 ticks or so: starts and stops the effects and picks the colours of the recipe
function fx.update(pair)
    local master, slave = pair.master, pair.slave
    if not (master and master.valid and slave and slave.valid) then return end
    if not (pair.objects and pair.objects[1].valid) then create(pair) end

    local running = slave.status == defines.entity_status.working or slave.status == defines.entity_status.low_power
    local recipe = slave.get_recipe()
    local recipe_name = recipe and recipe.name or ""
    if running == pair.running and recipe_name == pair.recipe then return end

    local tints = recipe and recipe_name ~= pair.recipe and recipe.prototype.crafting_machine_tints
    local missing = tints and prototypes.mod_data["fluid-wagon-missing-tints"].data[recipe_name] or {}
    local shown = {}
    for i, layer in ipairs(LAYERS[master.name]) do
        local object = pair.objects[i]
        if tints and layer.tint then object.color = missing[tostring(layer.tint)] and WHITE or tints[layer.tint] end
        object.animation_speed = running and layer.speed or 0
        if running or layer.always or (layer.idle and recipe) then shown[#shown + 1] = object else object.visible = false end
    end
    pair.running, pair.recipe, pair.smoke_orientation = running, recipe_name, nil
    fx.follow(pair)
    ramp.set_parts(pair, shown) -- shows them, unless the wagon is on a ramp. ramp.follow(pair) has to run every tick while it moves
end

return fx
