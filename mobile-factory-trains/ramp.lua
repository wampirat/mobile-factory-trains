-- Parts that are drawn by script on top of a wagon: hidden on ramps, where the pictures of the wagon have them in them,
-- and in a higher layer on elevated rails. The parts follow the wagon's height by themselves.
-- Call follow(pair) every tick while the wagon moves, or the parts are missing or doubled for a moment at both ends of a ramp.
local ramp = {}

-- The game takes the pictures for ramps when the slope is above this (measured)
local FLAT = 0.0076

-- Half the length of a wagon with its overhang, in tiles
local REACH = 3.5
-- A wider search says for how many tiles no ramp can come near, so most moving wagons need no search at all
local AHEAD = 8

local function has_ramp(master, reach)
    local p = master.position
    return master.surface.count_entities_filtered{type = "rail-ramp", area = {{p.x - reach, p.y - reach}, {p.x + reach, p.y + reach}}, limit = 1} > 0
end

-- Whether a level wagon reaches over a ramp. pair needs only master, and keeps the last search in pair.clear
function ramp.is_near(pair)
    local p, clear = pair.master.position, pair.clear
    if clear and math.abs(p.x - clear.x) < AHEAD and math.abs(p.y - clear.y) < AHEAD and game.tick < clear.tick + 120 then return false end
    if has_ramp(pair.master, REACH + AHEAD) then
        pair.clear = nil
        return has_ramp(pair.master, REACH)
    end
    pair.clear = {x = p.x, y = p.y, tick = game.tick}
    return false
end

-- parts = the drawn objects of this wagon, in place of the ones it had
function ramp.set_parts(pair, parts)
    pair.parts, pair.level, pair.seen = parts, nil, nil
    ramp.follow(pair)
end

-- Sets pair.level: 0 on the ground, 1 on elevated rails, -1 on a ramp
function ramp.follow(pair)
    if not pair.parts or not pair.master.valid or pair.seen == game.tick then return end
    local drawn = pair.master.draw_data
    -- Scripts run before the trains move, so the picture shows the next slope. Its square root changes evenly at the ends of a ramp
    local root = math.sqrt(math.abs(drawn.slope))
    local before = pair.seen == game.tick - 1 and pair.root or root
    pair.seen, pair.root = game.tick, root
    local ahead = math.max(0, 2 * root - before)
    local level = ahead * ahead < FLAT and (drawn.height > 0.5 and 1 or 0) or -1
    -- The game draws the part of a level wagon that reaches over the foot of a ramp once more, above the normal layers
    local near = level == 0 and ramp.is_near(pair)
    if level == pair.level and near == pair.near then return end
    pair.level, pair.near = level, near
    for _, part in pairs(pair.parts) do
        if part.valid then
            part.visible = level >= 0
            part.render_layer = (level > 0 or near) and "elevated-higher-object" or "higher-object-under"
        end
    end
end

return ramp
