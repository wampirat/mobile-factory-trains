-- What the script of the main mod does with this wagon, see its scripts/wagon-types.lua. shared = modules of the main mod.
local effect = require("__mobile-factory-trains-space-age__.scripts.effect")

-- The lamps of the greenhouses are on whenever the tower could work
local function powered(unit) return not unit.machine.disabled_by_script and unit.machine.energy > 0 end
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
        local last = moving and unit.fx.last
        -- Trains move after the scripts, so for a moving one it goes by the last step
        unit.machine.teleport(last and {2 * x - last[1], 2 * y - last[2]} or {x, y})
        unit.fx.last = moving and {x, y} or nil
    end
    function module.update(unit)
        update(unit)
        if not unit.fx.placed then
            place(unit, false)
            unit.fx.placed = true
            unit.moved = true -- so that it looks for its plants again
        end
    end
    function module.move(unit, moving)
        move(unit)
        place(unit, moving)
    end
    return module
end

return function(shared)
    return {tower = true, inputs = shared.items.for_planting, products = true, places_machine = true,
        effect = with_crane(shared.parts, effect.new(shared, "agricultural-wagon", EFFECT))}
end
