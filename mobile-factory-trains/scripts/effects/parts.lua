-- Parts that the script draws on top of a wagon, in a higher layer on elevated rails. The parts follow the wagon's height by themselves.
-- On ramps they take pictures of their own (parts.use_ramps). Parts without them are hidden there, and the picture of the wagon has them in it, at rest.
-- State in unit.fx: parts, level, near, seen, root, still, unseen, ramps, attached, pose, applied, slope (number of the picture on a ramp),
-- even (ticks in a row in which nothing about the wagon changed) and calm, see parts.ride.
local hidden = require("scripts.hidden")
local parts = {}

-- The game takes the pictures for ramps when the slope is above this (measured)
local FLAT = 0.0076
-- Half the length of a wagon with its overhang, in tiles
local REACH = 3.5
-- A wider search finds all ramps that can come near within so many tiles, so most moving wagons need no search at all
local AHEAD = 8
-- Ramps can be built later, so a search counts for this many ticks
local SEARCH_TICKS = 120
-- Only wagons on the screen of a player are animated.
-- Tiles around the screen of a player that count as seen: the length of a wagon with its smoke, and the way of a fast train until the next look
local MARGIN = 28
local TILE = 32 -- pixels at zoom 1
local PREVIEW = 50 -- the same as half a screen with its margin, for the window of a locomotive
-- After so many even ticks a moving wagon is on straight, level track
local EVEN_TICKS = 5
-- Between two looks at what a wagon holds, for the effects that show it. Reading inventories is slow
parts.LOOK_TICKS = 90

local LAYERS = {ground = "higher-object-under", elevated = "elevated-higher-object"} -- or fx.draw_layers
local K = math.sqrt(0.5) -- the camera looks down at 45 degrees

local SLOPES = 80           -- pictures for ramps: 40 for wagons on a track to the north, then 40 for the east
local STEP = math.rad(1.25) -- between two of them. Each 40 go from 25 degrees up to 25 degrees down, without a level one
local RISE = 0.76           -- on a ramp to the north or south scripts draw higher than the game, by this many tiles times the slope (measured)
local ramp_offsets = {}     -- by the name of the animation: where each picture belongs, from the point where the wagon is drawn

-- Gives the animations "<wagon>-<key>" their pictures for ramps, "<wagon>-<key>-ramp". description = ramp.lua of the wagon
function parts.use_ramps(wagon, description)
    for key, sheet in pairs(description) do ramp_offsets[wagon .. "-" .. key] = sheet.offsets end
end

-- The frost of a carriage, "<name>-frost" and "<name>-frost-ramp". sheet = {slopes, shift}: 160 slopes are those to the north, east, south
-- and west, because the two ends are not alike. shift = tiles that its point is further down than its picture, for the order of drawing on ramps.
-- Its pictures belong where the game draws the carriage, like those of the carriage itself, and not where the parts do
function parts.use_frost(name, sheet)
    local offsets = {full = sheet.slopes > SLOPES, body = true}
    for i = 1, sheet.slopes do offsets[i] = {0, sheet.shift} end
    ramp_offsets[name .. "-frost"] = offsets
end

-- The game puts the parts by wagon.position and wagon.orientation, but the wagon itself by draw_data, so what is between them has
-- to be added: x and y for the parts that turn with the wagon, which leave out the usual shift of the picture by themselves,
-- drawn_x and drawn_y for the upright ones, which do not, and turn, up to 4 degrees in a curve.
local function pose_of(wagon, drawn, position)
    drawn, position = drawn or wagon.draw_data, position or wagon.position
    local x, y = hidden.slip_of(wagon, drawn, position)
    return {
        x = x, y = y, drawn_x = drawn.position.x - position.x,
        drawn_y = drawn.position.y + drawn.height - position.y + RISE * drawn.slope * math.cos(drawn.orientation * 2 * math.pi),
        turn = (drawn.orientation - wagon.orientation + 0.5) % 1 - 0.5
    }
end

local function apply(part, wagon, pose)
    local offset = part.ramp or part.offset
    if offset then
        part.object.target = {entity = wagon, offset = {pose.drawn_x + offset[1], pose.drawn_y + offset[2]}}
        return
    end
    part.object.target = {entity = wagon, offset = part.body and {pose.drawn_x, pose.drawn_y} or {pose.x, pose.y}}
    part.object.orientation = (part.orientation + pose.turn) % 1
    local reach = part.reach
    if reach then
        local s, c = math.sin(pose.turn * 2 * math.pi), math.cos(pose.turn * 2 * math.pi)
        part.object.oriented_offset = {reach[1] * c - reach[2] * s, reach[1] * s + reach[2] * c}
    end
end

-- fx = nil for that of the wagon's unit
local function attach(wagon, part, fx)
    fx = fx or storage.units[wagon.unit_number].fx
    local attached = {}
    for _, other in pairs(fx.attached or {}) do
        if other.object.valid then attached[#attached + 1] = other end
    end
    attached[#attached + 1] = part
    fx.attached = attached
    apply(part, wagon, fx.applied or pose_of(wagon))
    return part.object
end

-- Where a point of the 3D model is on a ramp, in tiles from the point where the wagon is drawn. along = its distance from the middle
-- of the wagon towards the north or east, height = above the ground, both in units of the model. The same as offset() in dev/render/pack_ramp.py
local function on_slope(picture, along, height)
    local k, north = picture % 40, picture < 40
    local angle = k < 20 and 20 * STEP - k * STEP or (19 - k) * STEP
    local s, c = math.sin(angle), math.cos(angle)
    if north then along = along * 1.245 end
    local forward, up = along * c - (height - 3) * s, 3 + along * s + (height - 3) * c
    if north then return {0, -K * (forward + up) / 64} end
    return {forward / 64, -K * up / 64}
end

-- Keeps an object that does not turn with the wagon, such as smoke or a light, at this offset from where the wagon is drawn.
-- For ramps, those that are given to parts.set also need one of these:
--   height     of the point in the middle of the wagon where the object is, above the ground in units of the model
--   animation  its name, when it has pictures for ramps. slower = how many times fewer frames a cycle has there
function parts.attach_upright(wagon, object, offset, ramp)
    ramp = ramp or {}
    return attach(wagon, {object = object, offset = offset or {0, 0}, height = ramp.height, animation = ramp.animation, slower = ramp.slower})
end

local function is_same(a, b)
    return math.abs(a.x - b.x) < 0.01 and math.abs(a.y - b.y) < 0.01 and math.abs(a.turn - b.turn) < 0.0005
        and math.abs(a.drawn_x - b.drawn_x) < 0.01 and math.abs(a.drawn_y - b.drawn_y) < 0.01
end

-- Puts all objects of the wagon where it is drawn. Runs every tick while the wagon moves, and once when it has stopped.
-- Trains move after the scripts, so for a moving one it goes by the last step. drawn, position = of the wagon, when they are known
function parts.align(unit, moving, drawn, position)
    local fx, wagon = unit.fx, unit.wagon
    fx.calm = nil
    if not fx.attached then return end
    local pose, last = pose_of(wagon, drawn, position), fx.pose
    fx.even = moving and last and is_same(pose, last) and (fx.even or 0) + 1 or 0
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
-- fx = where to keep it, if not in the unit of the wagon
function parts.draw(wagon, animation, properties, fx)
    local result = {
        animation = animation, animation_speed = 0, render_layer = LAYERS.ground, target = wagon, surface = wagon.surface,
        orientation_target = wagon, use_target_orientation = true
    }
    for key, value in pairs(properties or {}) do result[key] = value end
    return attach(wagon, {
        object = rendering.draw_animation(result), animation = animation, orientation = result.orientation or 0, reach = result.oriented_offset,
        start = result.animation_offset, body = ramp_offsets[animation] and ramp_offsets[animation].body
    }, fx)
end

-- The picture that the game takes for a wagon on a ramp, 0 to 79, and whether the wagon points south or west: then its rear end is
-- the one that points north or east
local function slope_picture(orientation, slope)
    local turned = orientation > 0.4 and orientation < 0.9
    local east = math.abs(orientation % 0.5 - 0.25) < 0.125
    if turned then slope = -slope end
    local steps = math.max(1, math.min(20, math.floor(math.atan(math.abs(slope) / K) / STEP + 0.5)))
    return (slope > 0 and 20 - steps or 19 + steps) + (east and 40 or 0), turned
end

-- Gives a part its picture for this slope, or with picture = nil the one for level track. Returns whether it can be seen now
local function tilt(unit, part, picture, turned)
    local object = part.object
    if part.height then
        part.ramp = picture and on_slope(picture, 0, part.height)
        apply(part, unit.wagon, unit.fx.applied or pose_of(unit.wagon))
        return true
    end
    if picture then
        local offsets = ramp_offsets[part.animation]
        if not offsets then return false end
        if not part.ramp then
            local frame, speed = object.animation_frame, object.animation_speed
            object.animation = part.animation .. "-ramp"
            if part.slower then object.animation_speed, object.animation_frame = speed / part.slower, frame / part.slower end
            if not part.offset then
                object.use_target_orientation = false
                object.orientation_target = nil
                object.oriented_offset = {0, 0}
            end
        end
        if offsets.full then
            -- Up to the south is a picture of its own, not down to the north
            if turned then picture = SLOPES + picture - picture % 40 + 39 - picture % 40 end
        -- Sheets of one end of the wagon have the other end after it
        elseif #offsets > SLOPES and (part.orientation == 0.5) ~= turned then picture = picture + SLOPES end
        object.orientation = picture / #offsets
        part.ramp = offsets[picture + 1]
    elseif part.ramp then
        part.ramp = nil
        local frame, speed = object.animation_frame, object.animation_speed
        object.animation = part.animation
        if part.slower then object.animation_speed, object.animation_frame = speed * part.slower, frame * part.slower end
        if part.offset then
            object.orientation = 0
        else
            object.orientation_target = unit.wagon
            object.use_target_orientation = true
        end
    else
        return true
    end
    apply(part, unit.wagon, unit.fx.applied or pose_of(unit.wagon))
    return true
end

-- The parts of a frozen wagon stop in the picture in which they were made, because the frost was rendered on them like this
function parts.rest(unit, objects)
    local start = {}
    for _, part in pairs(unit.fx.attached or {}) do
        if part.object.valid then start[part.object.id] = part.start end
    end
    for _, object in ipairs(objects) do
        if object.valid then object.animation_speed, object.animation_frame = 0, start[object.id] or 0 end
    end
end

-- Whether a level wagon reaches over a ramp. fx.ramps = the last search: where and when it was, and the boxes of the ramps it found
function parts.is_near_ramp(unit, position)
    local p, ramps = position or unit.wagon.position, unit.fx.ramps
    if not (ramps and math.abs(p.x - ramps.x) < AHEAD and math.abs(p.y - ramps.y) < AHEAD and game.tick < ramps.tick + SEARCH_TICKS) then
        ramps = {x = p.x, y = p.y, tick = game.tick, boxes = {}}
        unit.fx.ramps = ramps
        local reach = REACH + AHEAD
        for i, ramp in ipairs(unit.wagon.surface.find_entities_filtered{type = "rail-ramp", area = {{p.x - reach, p.y - reach}, {p.x + reach, p.y + reach}}}) do
            local box = ramp.bounding_box
            ramps.boxes[i] = {box.left_top.x - REACH, box.left_top.y - REACH, box.right_bottom.x + REACH, box.right_bottom.y + REACH}
        end
    end
    for _, box in ipairs(ramps.boxes) do
        if p.x > box[1] and p.y > box[2] and p.x < box[3] and p.y < box[4] then return true end
    end
    return false
end

-- What is on the screens of the players, in the game or in remote view: the middle, and how far it reaches to the sides, up and down.
-- The map without buildings shows no wagons. Read once per tick, so it need not be saved
local views, views_tick
local function views_now()
    if views_tick == game.tick then return views end
    views, views_tick = {}, game.tick
    for _, player in ipairs(game.connected_players) do
        if player.render_mode ~= defines.render_mode.chart then
            local position, screen, pixels = player.position, player.display_resolution, 2 * TILE * player.zoom
            views[#views + 1] = {
                surface = player.surface_index, x = position.x, y = position.y,
                width = screen.width / pixels + MARGIN, height = screen.height / pixels + MARGIN
            }
        end
        -- The window of a locomotive shows what is around it. Other small pictures, such as that of an alert, are not known to scripts
        local opened = player.opened_gui_type == defines.gui_type.entity and player.opened
        if opened and opened.type == "locomotive" then
            local position = opened.position
            views[#views + 1] = {surface = opened.surface_index, x = position.x, y = position.y, width = PREVIEW, height = PREVIEW}
        end
    end
    return views
end

-- Whether a player looks at this place. Without players everything counts as seen
local function is_seen(surface, position)
    local all = views_now()
    if #all == 0 then return #game.connected_players == 0 end
    for _, view in ipairs(all) do
        if view.surface == surface and math.abs(view.x - position.x) < view.width and math.abs(view.y - position.y) < view.height then return true end
    end
    return false
end

-- Whether no player can see any part of a train that has one of its ends here and is so many tiles long
function parts.is_away(surface, position, length)
    local all = views_now()
    if #all == 0 then return #game.connected_players > 0 end
    for _, view in ipairs(all) do
        if view.surface == surface and math.abs(view.x - position.x) < view.width + length and math.abs(view.y - position.y) < view.height + length then return false end
    end
    return true
end

-- Sets fx.unseen, which is true while nobody looks at the wagon. Its parts are left as they are then.
-- surface = the index of its surface. Returns whether it is seen, and whether it was not until now, so that its parts have to be brought up to date
function parts.look(unit, surface, position)
    local fx = unit.fx
    if is_seen(surface, position) then
        local new = fx.unseen
        fx.unseen = nil
        return true, new
    end
    -- What was known of its last step is of no use when it is seen again
    fx.unseen, fx.pose, fx.still, fx.calm = true, nil, nil, nil
    return false
end

-- Takes the drawn objects of this wagon in place of the ones it had. Only those that are switched on, because all of them become visible
function parts.set(unit, objects)
    local fx = unit.fx
    fx.parts, fx.level, fx.seen, fx.slope, fx.calm = objects, nil, nil, nil, nil
    parts.follow(unit)
end

-- Sets fx.level: 0 on the ground, 1 on elevated rails, -1 on a ramp.
-- Has to run every tick while the wagon moves, or the parts are missing, doubled or tilted differently than the wagon.
-- moving = true when the wagon is known to move, which saves reading its speed. drawn, position = of the wagon, when they are known
function parts.follow(unit, moving, drawn, position)
    local fx = unit.fx
    if not fx.parts or fx.seen == game.tick then return end
    -- A wagon that stands stays on the ground, the elevated rails or the ramp where it is. fx.still = the tick of the last look at that
    local stands = not moving and unit.wagon.speed == 0
    if stands and fx.level and fx.still and game.tick < fx.still + SEARCH_TICKS then return end
    drawn = drawn or unit.wagon.draw_data
    -- Scripts run before the trains move, so the picture shows the next slope. Its square root changes evenly at the ends of a ramp
    local root = math.sqrt(math.abs(drawn.slope))
    local before = fx.seen == game.tick - 1 and fx.root or root
    fx.seen, fx.root = game.tick, root
    fx.still = stands and before == root and game.tick or nil -- before ~= root: it has just stopped and is not yet drawn as it stays
    local ahead = math.max(0, 2 * root - before)
    local level = ahead * ahead < FLAT and (drawn.height > 0.5 and 1 or 0) or -1
    -- The game draws the part of a level wagon that reaches over the foot of a ramp once more, above the normal layers
    local near = level == 0 and parts.is_near_ramp(unit, position)
    local slope, turned
    if level < 0 then slope, turned = slope_picture(drawn.orientation, drawn.slope < 0 and -ahead * ahead or ahead * ahead) end
    if level == fx.level and near == fx.near and slope == fx.slope then return end
    fx.level, fx.near, fx.slope = level, near, slope
    local drawn_parts, layers = {}, fx.draw_layers or LAYERS
    for _, part in pairs(fx.attached or {}) do
        if (part.animation or part.height) and part.object.valid then drawn_parts[part.object.id] = part end
    end
    for _, object in pairs(fx.parts) do
        if object.valid then
            local part = drawn_parts[object.id]
            if part then object.visible = tilt(unit, part, slope, turned) else object.visible = level >= 0 end
            object.render_layer = (level ~= 0 or near) and layers.elevated or layers.ground
        end
    end
end

-- parts.align and parts.follow for a wagon that moves by so many tiles per tick, with less work on straight, level track: there
-- nothing has to be moved, because the parts follow their wagon by themselves. fx.calm = {orientation, height, x, y, left, tick} while it is there.
-- x, y = from its position to where it is drawn. That changes on straight track too, when another wagon of the train comes to a curve or a ramp.
-- left = tiles that it can go until it may be near a ramp, and tick = until when nobody can have built one there
function parts.ride(unit, step, with_ramps)
    local fx, wagon = unit.fx, unit.wagon
    if not fx.attached and not fx.parts then return end
    local drawn, position, calm, tick = wagon.draw_data, wagon.position, fx.calm, game.tick
    local x, y = drawn.position.x - position.x, drawn.position.y - position.y
    if calm then
        calm.left = calm.left - step
        if calm.left > 0 and tick < calm.tick and drawn.slope == 0 and drawn.orientation == calm.orientation and drawn.height == calm.height
            and math.abs(x - calm.x) < 0.01 and math.abs(y - calm.y) < 0.01 then return end
        fx.seen, fx.root = tick - 1, 0
    end
    parts.align(unit, true, drawn, position)
    if with_ramps then parts.follow(unit, true, drawn, position) end
    local ramps = fx.ramps
    if (fx.even or 0) < EVEN_TICKS or drawn.slope ~= 0 or with_ramps and fx.parts and fx.level < 0 then return end
    local left, until_tick = AHEAD, tick + SEARCH_TICKS
    if with_ramps and fx.parts and fx.level == 0 then
        if not ramps or #ramps.boxes > 0 then return end
        left = AHEAD - math.max(math.abs(position.x - ramps.x), math.abs(position.y - ramps.y))
        until_tick = ramps.tick + SEARCH_TICKS
    end
    fx.calm = {orientation = drawn.orientation, height = drawn.height, x = x, y = y, left = left, tick = until_tick}
end

-- How far a ramp moves a point above the middle of the wagon, in x and y, for hidden entities that draw themselves on top of it.
-- height as in parts.attach_upright. Needs parts.follow first
function parts.lean(unit, height)
    if not unit.fx.slope then return 0, 0 end
    local offset = on_slope(unit.fx.slope, 0, height)
    return offset[1], offset[2] + K * height / 64
end

-- One puff from one of the two chimneys, in turns. chimney = its distance from the middle of the wagon and its height in the 3D model, 64 units per tile
function parts.puff(unit, smoke, chimney)
    local fx = unit.fx
    fx.chimney = -(fx.chimney or 1)
    local drawn = unit.wagon.draw_data
    if fx.slope then
        local offset = on_slope(fx.slope, fx.chimney * chimney.distance, chimney.height)
        unit.wagon.surface.create_trivial_smoke{name = smoke, position = {drawn.position.x + offset[1], drawn.position.y + offset[2]}}
        return
    end
    -- Angle of the model in the picture that the game takes for this direction (see drawn_shift in dev/render/pack.py)
    local angle = drawn.orientation * 2 * math.pi
    angle = math.atan2(math.sin(angle) * K, math.cos(angle))
    local s, c = math.sin(angle), math.cos(angle)
    local along = fx.chimney * chimney.distance * (1 + 0.245 * c * c)
    unit.wagon.surface.create_trivial_smoke{name = smoke, position = {
        drawn.position.x + along * s / 64, drawn.position.y - K * (along * c + chimney.height) / 64
    }}
end

-- Whether it is time to look again at what the wagon holds
function parts.is_look_due(unit)
    if game.tick < (unit.fx.next_look or 0) then return false end
    unit.fx.next_look = game.tick + parts.LOOK_TICKS
    return true
end

function parts.is_running(machine)
    local status = machine.status
    return status == defines.entity_status.working or status == defines.entity_status.low_power
end

return parts
