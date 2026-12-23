-- Where a chunk starts and lands when it falls from a conveyor into a bin. Sizes of the 3D model, 64 units per tile.
local chute = {}

local points = require("__mobile-factory-trains-graphics__.graphics.entity.mining-wagon.points")
local BELT_END, BELT_TOP = points.belt.distance, points.belt.height
local RIM, MIDDLE, HALF_LENGTH, HALF_WIDTH = points.bin.rim, points.bin.middle, points.bin.half_length, points.bin.half_width
local RADIUS = 11 -- of a chunk, so that it does not touch the edge of the opening
local K, GRAVITY = math.sqrt(0.5), 0.004

local function clamp(value, middle, half) return math.max(middle - half, math.min(middle + half, value)) end

-- side = which end of the wagon, load = 0 to 1, r1 to r3 = random numbers from 0 to 1.
-- Returns the position from the drawn position of the wagon, the movement per tick, the height and the vertical speed.
function chute.fall(orientation, side, load, r1, r2, r3)
    -- The game shows the picture whose angle has its north part stretched by the view, see shots/probe.ps1
    local s, c = side * math.sin(orientation * 2 * math.pi) * K, side * math.cos(orientation * 2 * math.pi)
    local length = math.sqrt(s * s + c * c)
    s, c = s / length, c / length -- towards this end of the wagon in the model of render.cpp
    local long = 1 + 0.245 * c * c -- the same view as in render.cpp
    local top = points.ore.lowest + points.ore.rise * load
    -- 4 towards the camera, away from the far edge
    local v0 = 10 * r1 - 5 + 4 * s
    local u, v = 112 + 18 * r2, 24 * r1 - 12 + 4 * s
    -- Particles are drawn over the wagon, so a chunk must land where the camera sees it through the opening, not behind the near wall.
    -- The camera looks down at 45 degrees: what lies d below the rim is seen through a point of the opening that is d nearer to the camera
    local depth = math.max(0, RIM - top)
    local du, dv = -depth * c / long, depth * s
    u = clamp(u + du, MIDDLE, HALF_LENGTH - RADIUS) - du
    v = clamp(v + dv, 0, HALF_WIDTH - RADIUS) - dv

    local height, speed = (BELT_TOP - top) * K / 64, 0.008 * r3
    local ticks = (speed + math.sqrt(speed * speed + 2 * GRAVITY * height)) / GRAVITY
    local x0, y0 = BELT_END * long * s + v0 * c, v0 * s - BELT_END * long * c
    local x1, y1 = u * long * s + v * c, v * s - u * long * c
    return x0 / 64, (y0 - top) * K / 64, (x1 - x0) / 64 / ticks, (y1 - y0) * K / 64 / ticks, height, speed
end

return chute
