-- The moving parts, light and smoke of a wagon of this mod, as an effect module for scripts/wagon-types.lua of the main mod.
-- They start and stop slowly. State in unit.fx: moving and lights = lists of drawn parts, power from 0 to 1, running, and speed.
local GRAPHICS = "__mobile-factory-trains-space-age-graphics__.graphics.entity."
local START, STOP = 0.12, 0.06 -- change of the power per pulse

local effect = {}

-- A machine that burns fuel reports "working" also without load, so look at its fuel
function effect.burns(unit)
    local fuel, last = unit.machine.burner.remaining_burning_fuel, unit.fx.fuel
    unit.fx.fuel = fuel
    if unit.heating then return true end -- its heat warms the train, see freezing.lua of the main mod
    return last ~= nil and fuel ~= last and unit.machine.status == defines.entity_status.working
end

-- options:
--   draw     list of the parts in the order in which they are drawn: {name, speed = pictures per tick at a crafting speed of 1,
--            shift = pictures that the part at the rear end is ahead of the front one, rest = the part stops only at this picture or below}
--            with = the light lies on moving parts, so it moves exactly as they do
--            cold = tint while the wagon is frozen, for parts with molten metal in their own pictures
--            Parts that the graphics call a glow are light, which fades. Others are always there
--   running  function(unit) that says whether the parts move, or nil for machines that craft
--   bright   function(unit) that gives the strength of the light, from 0 to 1, or nil for the power
--   smoke    {name = prototype, chimney = {distance, height} in the model, every = pulses between two puffs}
--   pulse    function(unit), called last in each pulse
function effect.new(shared, wagon_name, options)
    local parts = shared.parts
    local sheets = require(GRAPHICS .. wagon_name .. ".sprite").parts
    parts.use_ramps(wagon_name, require(GRAPHICS .. wagon_name .. ".ramp"))
    local running = options.running or function(unit) return parts.is_running(unit.machine) end
    local result = {PULSE_TICKS = 5, move = parts.follow}

    local function create(unit)
        local fx = unit.fx
        fx.moving, fx.lights, fx.power, fx.speed, fx.light = {}, {}, 0, 0, 0
        for number, part in ipairs(options.draw) do
            local sheet = sheets[part[1]]
            -- Sheets with a full turn show the front end, the other one is the same half a turn on
            for i, side in ipairs(sheet.turn and {-1, 1} or {0}) do
                local list = sheet.glow and fx.lights or fx.moving
                list[#list + 1] = {number = number, hot = sheet.hot, object = parts.draw(unit.wagon, wagon_name .. "-" .. part[1], {
                    orientation = side == 1 and 0.5 or 0, oriented_offset = {0, side * sheet.distance / 64},
                    animation_offset = i == 2 and part.shift or 0, visible = not sheet.glow
                })}
            end
        end
    end

    -- All that can be seen now, in the order of drawing
    local function show(unit)
        local shown = {}
        for _, part in ipairs(unit.fx.moving) do
            -- Molten metal has gone out when the wagon is frozen
            if part.hot and unit.fx.cold then part.object.visible = false else shown[#shown + 1] = part.object end
        end
        for _, part in ipairs(unit.fx.lights) do
            if unit.fx.light > 0 then shown[#shown + 1] = part.object else part.object.visible = false end
        end
        parts.set(unit, shown)
    end

    -- with = nil for all of the list, or else only the parts that are light on moving parts (true) or are not (false)
    local function set_speed(list, speed, with)
        for _, part in ipairs(list) do
            local own = options.draw[part.number]
            if with ~= nil and with ~= (own.with or false) then goto continue end
            local wanted = (own.speed or 0) * speed
            if own.rest then
                -- Goes on until it is at rest, at its normal speed
                wanted = speed > 0 and own.speed or part.object.animation_frame > own.rest and own.speed or 0
            end
            if part.speed ~= wanted then
                part.speed = wanted
                part.object.animation_speed = wanted
            end
            ::continue::
        end
    end

    function result.update(unit)
        if unit.fx.moving then return end
        create(unit)
        show(unit)
    end

    function result.moving(unit)
        local objects = {}
        for i, part in ipairs(unit.fx.moving) do objects[i] = part.object end
        return objects
    end

    function result.pulse(unit)
        local fx = unit.fx
        if not fx.moving then return end
        local on = running(unit)
        fx.running = on
        fx.power = on and math.min(1, fx.power + START) or math.max(0, fx.power - STOP)
        -- Faster machines move faster, up to a limit that the eye can follow
        local crafts = unit.machine.type == "assembling-machine" or unit.machine.type == "furnace"
        local fast = crafts and math.min(1.6, math.sqrt(unit.machine.crafting_speed)) or 1
        set_speed(fx.moving, fx.power * fast)
        set_speed(fx.lights, fx.power * fast, true)
        local light = options.bright and options.bright(unit) or not options.bright and fx.power or 0
        light = math.floor(light * 20 + 0.5) / 20
        if light ~= fx.light then
            local switched = (light > 0) ~= (fx.light > 0)
            fx.light = light
            set_speed(fx.lights, light > 0 and 1 or 0, false)
            for _, part in ipairs(fx.lights) do part.object.color = {light, light, light} end
            if switched then show(unit) end
        end
        local smoke = options.smoke
        if smoke and on then
            fx.puff = (fx.puff or 0) + 1
            if fx.puff >= smoke.every then
                fx.puff = 0
                parts.puff(unit, smoke.name, smoke.chimney)
            end
        end
        local cold = unit.frozen and fx.power == 0 or nil
        if cold ~= fx.cold then
            fx.cold = cold
            for _, part in ipairs(fx.moving) do
                local tint = options.draw[part.number].cold
                if tint then part.object.color = cold and tint or {1, 1, 1} end
            end
            show(unit)
        end
        if options.pulse then options.pulse(unit) end
        parts.follow(unit)
    end

    return result
end

return effect
