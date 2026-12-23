-- Moving parts of the power plant wagon. Everything the mod needs at runtime is fx.update(pair) and fx.smoke(pair).
-- pair = {master = the wagon, slave = its hidden generator}; the module keeps its own state in the same table.
local ramp = require("ramp")
local fx = {}

-- Animation frames per tick. The spokes repeat every 8 frames = 60 degrees, so 0.5 is one turn in 1.6 seconds
local WHEEL_SPEED, SPARK_SPEED = 0.5, 0.4
-- Chimneys of the 3D model, 64 units per tile: distance from the middle of the wagon and height
local chimney = require("__mobile-factory-trains-graphics__.graphics.entity.power-plant-wagon.points").chimney
local CHIMNEY_U, CHIMNEY_Z = chimney.distance, chimney.height
local K = math.sqrt(0.5)

local function draw(name, pair, properties)
    properties.animation, properties.target, properties.surface = name, pair.master, pair.master.surface
    properties.orientation_target, properties.use_target_orientation = pair.master, true
    properties.render_layer = "higher-object-under"
    return rendering.draw_animation(properties)
end

-- Call every 6 ticks, before fx.smoke: starts and stops the animations. ramp.follow hides the spokes on ramps
function fx.update(pair)
    local master, slave = pair.master, pair.slave
    if not (master and master.valid and slave and slave.valid) then return end

    if not (pair.wheels and pair.wheels.valid) then
        pair.wheels = draw("power-plant-wagon-motion", pair, {animation_speed = 0})
        pair.sparks = draw("power-plant-wagon-sparks", pair, {
            animation_speed = SPARK_SPEED, animation_offset = master.unit_number * 7 % 40, visible = false
        })
        pair.running, pair.sparks_above = false, nil
        ramp.set_parts(pair, {pair.wheels})
    end

    -- The status is "working" also when nobody uses the power, so look at the fuel: it burns only under load
    local fuel = slave.burner.remaining_burning_fuel
    local running = slave.status == defines.entity_status.working and pair.fuel ~= nil and fuel ~= pair.fuel
    pair.fuel = fuel
    if running ~= pair.running then
        pair.running = running
        pair.wheels.animation_speed = running and WHEEL_SPEED or 0
    end
    ramp.follow(pair)
    local level = pair.level
    local above = level > 0 or pair.near
    if above ~= pair.sparks_above then
        pair.sparks_above = above
        pair.sparks.render_layer = above and "elevated-higher-object" or "higher-object-under"
    end
    pair.sparks.visible = running and level >= 0
end

-- Call every few ticks: one puff from one of the two chimneys, in turns
function fx.smoke(pair)
    if not pair.running or pair.level < 0 or not pair.master.valid then return end
    pair.chimney = -(pair.chimney or 1)
    local drawn = pair.master.draw_data
    -- Angle of the model in the sprite that the game picks for this direction on the ground (see drawn_shift in pack.py)
    local angle = drawn.orientation * 2 * math.pi
    angle = math.atan2(math.sin(angle) * K, math.cos(angle))
    local s, c = math.sin(angle), math.cos(angle)
    local u = pair.chimney * CHIMNEY_U * (1 + 0.245 * c * c)
    pair.master.surface.create_trivial_smoke{name = "power-plant-wagon-smoke", position = {
        drawn.position.x + u * s / 64,
        drawn.position.y + K * (-u * c - CHIMNEY_Z) / 64
    }}
end

return fx
