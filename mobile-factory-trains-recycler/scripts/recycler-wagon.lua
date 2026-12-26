-- What the script of the main mod does with the recycler wagon: what it recycles, and its moving parts, light and smoke.
-- The main mod loads this file and runs it, see scripts/wagon-types.lua there. shared = its modules.
local GRAPHICS = "__mobile-factory-trains-recycler-graphics__.graphics.entity.recycler-wagon."
local ramp, points = require(GRAPHICS .. "ramp"), require(GRAPHICS .. "points")

local SPEED, MAX_SPEED = 0.6, 1  -- pictures per tick at a crafting speed of 1, 16 are one way of the carriages there and back
local JAW_SPEED = 0.5            -- the jaw takes this part of it, so that it is slower than the press

-- Whether a quality level passes the comparator of a filter
local COMPARE = {
    ["="] = function(a, b) return a == b end, ["≠"] = function(a, b) return a ~= b end,
    [">"] = function(a, b) return a > b end, ["≥"] = function(a, b) return a >= b end,
    ["<"] = function(a, b) return a < b end, ["≤"] = function(a, b) return a <= b end
}

-- Names of the qualities that a filter lets through, or nil for any
local function qualities_of(filter)
    if not filter.quality then return end
    local wanted = type(filter.quality) == "string" and prototypes.quality[filter.quality] or filter.quality
    local passes, result = COMPARE[filter.comparator or "="], {}
    for name, quality in pairs(prototypes.quality) do
        if passes(quality.level, wanted.level) then result[#result + 1] = name end
    end
    return result
end

-- What the filters of the wagon's own cargo name, as {name, quality}. The recycler takes this from the cargo wagons too
local function filtered(cargo)
    local result, seen = {}, {}
    if not cargo.is_filtered() then return result end
    for slot = 1, #cargo do
        local filter = cargo.get_filter(slot)
        if filter and filter.name then
            for _, quality in ipairs(qualities_of(filter) or {false}) do
                local key = filter.name .. "/" .. tostring(quality)
                if not seen[key] then
                    seen[key] = true
                    result[#result + 1] = {name = filter.name, quality = quality or nil}
                end
            end
        end
    end
    return result
end

-- Whatever is in the wagon's own cargo, and from the cargo wagons only what its filters name: the rest of the train's cargo is not scrap
local function inputs(machine, wagon)
    local input = machine.get_inventory(defines.inventory.crafter_input)
    local cargo = wagon.get_inventory(defines.inventory.cargo_wagon)
    local present, wanted = input[1], {}
    if present.valid_for_read then
        local name, quality = present.name, present.quality.name
        local missing = present.prototype.stack_size - present.count
        if missing <= 0 then return end
        local own = true
        for _, filter in ipairs(filtered(cargo)) do
            if filter.name == name and (not filter.quality or filter.quality == quality) then own = false break end
        end
        return input, {{name = name, quality = quality, count = missing, own = own}}
    end
    for _, item in ipairs(cargo.get_contents()) do
        if input.can_insert({name = item.name, quality = item.quality}) then
            return input, {{name = item.name, quality = item.quality, count = prototypes.item[item.name].stack_size, own = true}}
        end
    end
    for _, item in ipairs(filtered(cargo)) do
        if input.can_insert({name = item.name, quality = item.quality}) then
            wanted[#wanted + 1] = {name = item.name, quality = item.quality, count = prototypes.item[item.name].stack_size}
        end
    end
    return input, wanted
end

-- Names of the items that can be recycled, for the buttons in the window
local recyclable
local function items()
    if not recyclable then
        local found = {}
        recyclable = {}
        for _, recipe in pairs(prototypes.get_recipe_filtered{{filter = "category", category = "recycling"}}) do
            for _, ingredient in pairs(recipe.ingredients) do
                if ingredient.type == "item" and not found[ingredient.name] then
                    found[ingredient.name] = true
                    recyclable[#recyclable + 1] = ingredient.name
                end
            end
        end
    end
    return recyclable
end

return function(shared)
    local parts = shared.parts
    parts.use_ramps("recycler-wagon", ramp)
    local effect = {PULSE_TICKS = 8, move = parts.follow}

    local function create(unit)
        local wagon, fx = unit.wagon, unit.fx
        fx.works = parts.draw(wagon, "recycler-wagon-works")
        fx.jaws, fx.glows = {}, {}
        -- These sheets show the front end, the other one is the same half a turn on. The two jaws open in turns
        for i, side in ipairs({-1, 1}) do
            local function draw(name, distance, properties)
                properties.orientation, properties.oriented_offset = side == -1 and 0 or 0.5, {0, side * distance / 64}
                return parts.draw(wagon, name, properties)
            end
            fx.jaws[i] = draw("recycler-wagon-jaw", points.jaw.distance, {animation_offset = (i - 1) * 16})
            fx.glows[i] = draw("recycler-wagon-glow", points.glow.distance, {visible = false})
        end
    end

    function effect.update(unit)
        local fx, machine = unit.fx, unit.machine
        local new = not fx.works
        if new then create(unit) end
        local running = parts.is_running(machine)
        local speed = running and math.min(MAX_SPEED, SPEED * machine.crafting_speed) or 0
        if speed ~= fx.speed then
            fx.speed = speed
            fx.works.animation_speed = speed
            for _, jaw in ipairs(fx.jaws) do jaw.animation_speed = speed * JAW_SPEED end
        end
        if running == fx.running and not new then return end
        fx.running = running
        local shown = {fx.works, fx.jaws[1], fx.jaws[2]}
        for _, glow in ipairs(fx.glows) do
            if running then shown[#shown + 1] = glow else glow.visible = false end
        end
        parts.set(unit, shown)
    end

    function effect.moving(unit) return {unit.fx.works, unit.fx.jaws[1], unit.fx.jaws[2]} end

    function effect.pulse(unit)
        if unit.fx.running then parts.puff(unit, "recycler-wagon-smoke", points.chimney) end
    end

    local picker = {caption = {"mobile-factory-trains-recycler.filters"}, text = {"mobile-factory-trains-recycler.filters-text"}, items = items}
    return {inputs = inputs, products = true, icons = {y = 0.2}, effect = effect, picker = picker}
end
