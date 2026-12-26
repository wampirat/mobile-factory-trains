-- What the script of the main mod does with this wagon, see its scripts/wagon-types.lua. shared = modules of the main mod.
local effect = require("__mobile-factory-trains-space-age__.scripts.effect")

-- The lamps of the greenhouses are on whenever the tower could work
local function powered(unit) return not unit.crane and not unit.frozen and unit.machine.energy > 0 end
local EFFECT = {draw = {
    {"fan", speed = 0.6}, {"glow"}
}, running = powered}

local MAST = 186 -- height of its top in the model

-- The crane belongs to the hidden tower, so the tower stands where the wagon is drawn, also on ramps and elevated rails
local function with_crane(parts, module)
    local update, move = module.update, module.move
    local function place(unit, moving)
        local drawn, x, y = unit.wagon.draw_data.position, parts.lean(unit, MAST)
        x, y = drawn.x + x, drawn.y + y
        -- Trains move after the scripts, so for a moving one it goes by the last step. While nobody looks it is not moved every tick
        moving = moving and not unit.fx.unseen
        local last = moving and unit.fx.last
        unit.fx.last = moving and {x, y} or nil
        if last then x, y = 2 * x - last[1], 2 * y - last[2] end
        local before = unit.machine.position
        if math.abs(before.x - x) < 0.01 and math.abs(before.y - y) < 0.01 then return end
        unit.machine.teleport({x, y})
        unit.moved = true -- it has to look for its plants again
    end
    function module.update(unit)
        update(unit)
        if unit.fx.unseen then unit.fx.last = nil end -- too old when it is seen again
        if not unit.fx.placed then
            place(unit, false)
            unit.fx.placed = true
        end
    end
    function module.move(unit, moving)
        move(unit, moving)
        place(unit, moving)
    end
    return module
end

return function(shared)
    return {tower = true, inputs = shared.items.for_planting, products = true, places_machine = true,
        effect = with_crane(shared.parts, effect.new(shared, "agricultural-wagon", EFFECT))}
end
