-- Parts that the script draws on top of a wagon, in a higher layer on elevated rails. The parts follow the wagon's height by themselves.
-- On ramps they take pictures of their own (parts.use_ramps). Parts without such pictures are hidden there, and the pictures of the wagon have them in them.
-- State in unit.fx: parts, level, near, seen, root, clear, slope (number of the picture on the ramp),
-- flat (what the parts on ramp pictures go back to on level track, by the id of the object).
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

local SLOPES = 80                      -- pictures for ramps: 40 for wagons on a track to the north, then 40 for the east
local STEP = math.rad(1.25)            -- between two of them. Each 40 go from 25 degrees up to 25 degrees down, without a level one
local ramp_offsets = {}                -- by the name of the animation: where each picture belongs

-- Gives the animations "<wagon>-<key>" their pictures for ramps, "<wagon>-<key>-ramp". description = ramp.lua of the wagon
function parts.use_ramps(wagon, description)
    for key, sheet in pairs(description) do ramp_offsets[wagon .. "-" .. key] = sheet.offsets end
end

-- Draws an animation on the wagon, turned with it, standing still at first. properties = more fields of rendering.draw_animation.
function parts.draw(wagon, animation, properties)
    local result = {
        animation = animation, animation_speed = 0, render_layer = ON_GROUND, target = wagon, surface = wagon.surface,
        orientation_target = wagon, use_target_orientation = true
    }
    for key, value in pairs(properties or {}) do result[key] = value end
    return rendering.draw_animation(result)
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

-- The picture that the game takes for a wagon on a ramp, 0 to 79, and whether the wagon points south or west, so that its rear end is the one in front there
local function slope_picture(orientation, slope)
    local turned = orientation > 0.4 and orientation < 0.9
    local east = math.abs(orientation % 0.5 - 0.25) < 0.125
    if turned then slope = -slope end
    local steps = math.max(1, math.min(20, math.floor(math.atan(math.abs(slope) / K) / STEP + 0.5)))
    return (slope > 0 and 20 - steps or 19 + steps) + (east and 40 or 0), turned
end

local function tilt(unit, object, picture, turned)
    local flat = unit.fx.flat
    local before = flat[object.id]
    if not before then
        before = {animation = object.animation, orientation = object.orientation, offset = object.oriented_offset}
        flat[object.id] = before
        object.animation = before.animation .. "-ramp"
        object.use_target_orientation = false
        object.orientation_target = nil
        object.oriented_offset = {0, 0}
    end
    local offsets = ramp_offsets[before.animation]
    -- Sheets of one end of the wagon have the other end after it
    local rear = #offsets > SLOPES and (before.orientation == 0.5) ~= turned
    if rear then picture = picture + SLOPES end
    object.orientation = picture / #offsets
    object.target = {entity = unit.wagon, offset = offsets[picture + 1]}
end

local function level_out(unit, object)
    local flat = unit.fx.flat
    local before = flat and flat[object.id]
    if not before then return end
    flat[object.id] = nil
    object.animation = before.animation
    object.target = unit.wagon
    object.orientation_target = unit.wagon
    object.use_target_orientation = true
    object.orientation = before.orientation
    object.oriented_offset = before.offset
end

local function has_ramp_pictures(unit, object)
    return ramp_offsets[object.animation] or unit.fx.flat[object.id]
end

-- Takes the drawn objects of this wagon in place of the ones it had. Only those that are switched on, because all of them become visible
function parts.set(unit, objects)
    local fx = unit.fx
    fx.parts, fx.level, fx.seen, fx.slope = objects, nil, nil, nil
    parts.follow(unit)
end

-- Sets fx.level: 0 on the ground, 1 on elevated rails, -1 on a ramp.
-- Has to run every tick while the wagon moves, or the parts are missing, doubled or tilted differently than the wagon.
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
    local slope, turned
    if level < 0 then slope, turned = slope_picture(drawn.orientation, drawn.slope < 0 and -ahead * ahead or ahead * ahead) end
    if level == fx.level and near == fx.near and slope == fx.slope then return end
    fx.level, fx.near, fx.slope = level, near, slope
    fx.flat = fx.flat or {}
    for _, object in pairs(fx.parts) do
        if object.valid then
            local tilted = slope and has_ramp_pictures(unit, object)
            if tilted then tilt(unit, object, slope, turned) else level_out(unit, object) end
            object.visible = level >= 0 or tilted ~= nil
            parts.set_elevated(object, level ~= 0 or near)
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
