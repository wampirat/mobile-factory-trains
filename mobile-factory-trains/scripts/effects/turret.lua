-- The turret of the defense wagon. The hidden laser turret draws it, so it has to stand where the wagon is drawn, not where the wagon is.
local hidden = require("scripts.hidden")
local turret = {}

local function drawn_position(wagon)
    local drawn = wagon.draw_data
    local x, y = drawn.position.x, drawn.position.y
    if drawn.slope ~= 0 then
        -- A ramp tilts the wagon and with it the platform, 1.98 tiles above the point it turns around. Slope 0.297 is drawn as 23.5 degrees.
        -- 0.88: how long a tile along the wagon is on the screen when it points north.
        local tilt, angle = drawn.slope * 1.381, drawn.orientation * 2 * math.pi
        local back = 1.98 * math.sin(tilt)
        x = x - back * math.sin(angle)
        y = y + back * 0.88 * math.cos(angle) + 1.4 * (1 - math.cos(tilt))
    end
    return {x, y}
end

-- An entity is always drawn in the same layer, and elevated wagons are drawn above it. So on ramps and elevated rails
-- the wagon gets a second turret that differs only in its layer.
local function match_layer(unit)
    local name = unit.wagon.draw_data.height > 0 and "defense-wagon-slave-elevated" or "defense-wagon-slave"
    if unit.machine.name == name then return end
    local position = unit.machine.position
    local old, new = hidden.replace_machine(unit, name)
    new.teleport(position)
    new.orientation, new.energy, new.health = old.orientation, old.energy, old.health
    new.kills, new.damage_dealt = old.kills, old.damage_dealt
    old.destroy()
end

function turret.update() end -- the game does the rest

-- Trains move after on_tick, so a part that is only put where the wagon is now would trail behind it.
-- Puts the turret where the wagon will be drawn, going by its last step, and exactly on the wagon once it stands.
function turret.move(unit, moving)
    match_layer(unit)
    local position, last = drawn_position(unit.wagon), unit.fx.last
    if moving and last then
        unit.machine.teleport({2 * position[1] - last[1], 2 * position[2] - last[2]})
    else
        unit.machine.teleport(position)
    end
    unit.fx.last = moving and position or nil
end

return turret
