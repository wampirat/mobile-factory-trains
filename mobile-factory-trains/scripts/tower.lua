-- The hidden towers of agricultural wagons. Like drills they work only while the wagon stands on level ground.
-- For the ride the wagon gets a second tower, "<wagon>-slave-travelling", which can not plant or harvest and whose crane goes at once
-- where the script wants it: the script folds it along the wagon, and unfolds it when the wagon has stopped.
-- State in unit: crane = {pose, from, goal, step} while there is the travelling tower.
-- pose = {angle, reach, height} of the end of the crane, seen from its tower, in tiles of the 3D space of the game, where y points north
-- and is longer than on the map. angle = 0 to the north, grows to the east.
local drill = require("scripts.drill")
local hidden = require("scripts.hidden")

local tower = {}

local STEPS = 75                     -- ticks for folding or unfolding
local REACH, HEIGHT = 2.35, 2.6      -- of the folded crane
local K = math.sqrt(0.5)             -- how long a tile to the north of the map is, seen from the camera
local TURN = 2 * math.pi

local function pose_of(machine)
    local tip, base = machine.crane_end_position_3d, machine.position
    local x, y = tip.x - base.x, tip.y + base.y / K
    return {math.atan2(x, y), math.sqrt(x * x + y * y), tip.z}
end

local function set_pose(machine, pose)
    local base = machine.position
    machine.energy = 1e6
    machine.crane_destination_3d = {base.x + pose[2] * math.sin(pose[1]), pose[2] * math.cos(pose[1]) - base.y / K, pose[3]}
end

-- Along the wagon, towards the end that is nearer to where the crane is now. On a ramp it follows the slope
local function folded(wagon, angle)
    local drawn = wagon.draw_data
    local along = drawn.orientation * TURN
    along = math.atan2(math.sin(along) * K, math.cos(along))
    local slope = drawn.slope
    if math.cos(angle - along) < 0 then along, slope = along + math.pi, -slope end
    return {along, REACH, HEIGHT + REACH * slope * 1.4}
end

local function between(a, b, part)
    part = part * part * (3 - 2 * part)
    local turn = (b[1] - a[1] + math.pi) % TURN - math.pi
    return {a[1] + turn * part, a[2] + (b[2] - a[2]) * part, a[3] + (b[3] - a[3]) * part}
end

local function replace(unit, name)
    local old, new = hidden.replace_machine(unit, name)
    for index = 1, old.get_max_inventory_index() do
        local from, to = old.get_inventory(index), new.get_inventory(index)
        for i = 1, from and to and math.min(#from, #to) or 0 do to[i].swap_stack(from[i]) end
    end
    new.energy = old.energy
    for _, player in pairs(game.connected_players) do
        if player.opened == old then player.opened = new end
    end
    old.destroy()
    return new
end

-- Every tick while the wagon moves or its crane is not back yet, after the tower was put in its place.
-- Returns whether it needs the next tick, too
function tower.follow(unit)
    local crane, stopped = unit.crane, not drill.may_work(unit.wagon)
    if not crane then
        if not stopped then return false end
        local pose = pose_of(unit.machine)
        crane = {pose = pose, from = pose, step = 0, folding = true}
        unit.crane = crane
        local new = replace(unit, unit.name .. "-slave-travelling")
        new.custom_status = {diode = defines.entity_status_diode.yellow, label = {"mobile-factory-trains.drill-stopped"}}
        crane.rest = pose_of(new) -- where the crane of every new tower starts
    end
    if crane.folding ~= stopped then
        crane.folding, crane.from, crane.step = stopped, crane.pose, 0
    end
    crane.step = math.min(STEPS, crane.step + 1)
    local goal = stopped and folded(unit.wagon, crane.pose[1]) or crane.rest
    crane.pose = between(crane.from, goal, crane.step / STEPS)
    set_pose(unit.machine, crane.pose)
    if crane.step < STEPS then return true end
    if not stopped then
        unit.crane, unit.moved = nil, nil
        replace(unit, unit.name .. "-slave")
    end
    return false
end

-- A tower that is moved forgets its plants, and only a new one takes over those that stand in its range
function tower.update(unit)
    if unit.crane or not unit.moved or not drill.may_work(unit.wagon) then return end
    unit.moved = nil
    replace(unit, unit.machine.name)
end

return tower
