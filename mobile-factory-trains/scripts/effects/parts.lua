-- Parts that the script draws on top of a wagon: hidden on ramps, where the pictures of the wagon have them in them,
-- and in a higher layer on elevated rails. The parts follow the wagon's height by themselves.
-- State in unit.fx: parts, level, near, seen, root, clear, attached, pose, applied.
local hidden = require("scripts.hidden")
local parts = {}

-- The game takes the pictures for ramps when the slope is above this (measured)
local FLAT = 0.0076
-- Half the length of a wagon with its overhang, in tiles
local REACH = 3.5
-- A wider search says for how many tiles no ramp can come near, so most moving wagons need no search at all
local AHEAD = 8
-- Ramps can be built later, so a search counts for this many ticks
local SEARCH_TICKS = 120

local ON_GROUND, ELEVATED = "higher-object-under", "elevated-higher-object"
local K = math.sqrt(0.5) -- the camera looks down at 45 degrees

-- The game puts the parts by wagon.position and wagon.orientation, but the wagon itself by draw_data, so what is between them has
-- to be added: x and y for the parts that turn with the wagon, which leave out the usual shift of the picture by themselves,
-- drawn_x and drawn_y for the upright ones, which do not, and turn, up to 4 degrees in a curve.
local function pose_of(wagon)
    local drawn, position = wagon.draw_data, wagon.position
    local x, y = hidden.slip_of(wagon)
    return {
        x = x, y = y, drawn_x = drawn.position.x - position.x, drawn_y = drawn.position.y + drawn.height - position.y,
        turn = (drawn.orientation - wagon.orientation + 0.5) % 1 - 0.5
    }
end

local function apply(part, wagon, pose)
    local offset = part.offset
    if offset then
        part.object.target = {entity = wagon, offset = {pose.drawn_x + offset[1], pose.drawn_y + offset[2]}}
        return
    end
    part.object.target = {entity = wagon, offset = {pose.x, pose.y}}
    part.object.orientation = (part.orientation + pose.turn) % 1
    local reach = part.reach
    if reach then
        local s, c = math.sin(pose.turn * 2 * math.pi), math.cos(pose.turn * 2 * math.pi)
        part.object.oriented_offset = {reach[1] * c - reach[2] * s, reach[1] * s + reach[2] * c}
    end
end

local function attach(wagon, part)
    local fx, attached = storage.units[wagon.unit_number].fx, {}
    for _, other in pairs(fx.attached or {}) do
        if other.object.valid then attached[#attached + 1] = other end
    end
    attached[#attached + 1] = part
    fx.attached = attached
    apply(part, wagon, fx.applied or pose_of(wagon))
    return part.object
end

-- Keeps an object that does not turn with the wagon, such as smoke or a light, at this offset from where the wagon is drawn
function parts.attach_upright(wagon, object, offset)
    return attach(wagon, {object = object, offset = offset or {0, 0}})
end

local function is_same(a, b)
    return math.abs(a.x - b.x) < 0.01 and math.abs(a.y - b.y) < 0.01 and math.abs(a.turn - b.turn) < 0.0005
        and math.abs(a.drawn_x - b.drawn_x) < 0.01 and math.abs(a.drawn_y - b.drawn_y) < 0.01
end

-- Puts all objects of the wagon where it is drawn. Runs every tick while the wagon moves, and once when it has stopped.
-- Trains move after the scripts, so for a moving one it goes by the last step.
function parts.align(unit, moving)
    local fx, wagon = unit.fx, unit.wagon
    if not fx.attached then return end
    local pose, last = pose_of(wagon), fx.pose
    fx.pose = moving and pose or nil
    if moving and last then
        local next_pose = {}
        for key, value in pairs(pose) do next_pose[key] = 2 * value - last[key] end
        pose = next_pose
    end
    if fx.applied and is_same(pose, fx.applied) then return end
    fx.applied = pose
    for _, part in pairs(fx.attached) do
        if part.object.valid then apply(part, wagon, pose) end
    end
end

-- Draws an animation on the wagon, turned with it, standing still at first. properties = more fields of rendering.draw_animation.
function parts.draw(wagon, animation, properties)
    local result = {
        animation = animation, animation_speed = 0, render_layer = ON_GROUND, target = wagon, surface = wagon.surface,
        orientation_target = wagon, use_target_orientation = true
    }
    for key, value in pairs(properties or {}) do result[key] = value end
    return attach(wagon, {
        object = rendering.draw_animation(result), orientation = result.orientation or 0, reach = result.oriented_offset
    })
end

function parts.set_elevated(object, elevated)
    object.render_layer = elevated and ELEVATED or ON_GROUND
end

local function has_ramp(wagon, reach)
    local p = wagon.position
    return wagon.surface.count_entities_filtered{type = "rail-ramp", area = {{p.x - reach, p.y - reach}, {p.x + reach, p.y + reach}}, limit = 1} > 0
end

-- Whether a level wagon reaches over a ramp
function parts.is_near_ramp(unit)
    local p, clear = unit.wagon.position, unit.fx.clear
    if clear and math.abs(p.x - clear.x) < AHEAD and math.abs(p.y - clear.y) < AHEAD and game.tick < clear.tick + SEARCH_TICKS then return false end
    if has_ramp(unit.wagon, REACH + AHEAD) then
        unit.fx.clear = nil
        return has_ramp(unit.wagon, REACH)
    end
    unit.fx.clear = {x = p.x, y = p.y, tick = game.tick}
    return false
end

-- Takes the drawn objects of this wagon in place of the ones it had. Only those that are switched on, because all of them become visible
function parts.set(unit, objects)
    local fx = unit.fx
    fx.parts, fx.level, fx.seen = objects, nil, nil
    parts.follow(unit)
end

-- Sets fx.level: 0 on the ground, 1 on elevated rails, -1 on a ramp.
-- Has to run every tick while the wagon moves, or the parts are missing or doubled for a moment at both ends of a ramp.
function parts.follow(unit)
    local fx = unit.fx
    if not fx.parts or fx.seen == game.tick then return end
    local drawn = unit.wagon.draw_data
    -- Scripts run before the trains move, so the picture shows the next slope. Its square root changes evenly at the ends of a ramp
    local root = math.sqrt(math.abs(drawn.slope))
    local before = fx.seen == game.tick - 1 and fx.root or root
    fx.seen, fx.root = game.tick, root
    local ahead = math.max(0, 2 * root - before)
    local level = ahead * ahead < FLAT and (drawn.height > 0.5 and 1 or 0) or -1
    -- The game draws the part of a level wagon that reaches over the foot of a ramp once more, above the normal layers
    local near = level == 0 and parts.is_near_ramp(unit)
    if level == fx.level and near == fx.near then return end
    fx.level, fx.near = level, near
    for _, object in pairs(fx.parts) do
        if object.valid then
            object.visible = level >= 0
            parts.set_elevated(object, level > 0 or near)
        end
    end
end

-- One puff from one of the two chimneys, in turns. chimney = its distance from the middle of the wagon and its height in the 3D model, 64 units per tile
function parts.puff(unit, smoke, chimney)
    local fx = unit.fx
    fx.chimney = -(fx.chimney or 1)
    local drawn = unit.wagon.draw_data
    -- Angle of the model in the picture that the game takes for this direction (see drawn_shift in dev/render/pack.py)
    local angle = drawn.orientation * 2 * math.pi
    angle = math.atan2(math.sin(angle) * K, math.cos(angle))
    local s, c = math.sin(angle), math.cos(angle)
    local along = fx.chimney * chimney.distance * (1 + 0.245 * c * c)
    unit.wagon.surface.create_trivial_smoke{name = smoke, position = {
        drawn.position.x + along * s / 64, drawn.position.y - K * (along * c + chimney.height) / 64
    }}
end

function parts.is_running(machine)
    local status = machine.status
    return status == defines.entity_status.working or status == defines.entity_status.low_power
end

return parts
