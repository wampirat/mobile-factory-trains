-- Fuel in the three bins of the tender: which kind, and how full the tender is.
local ore_color = require("scripts.effects.ore-color")
local parts = require("scripts.effects.parts")
local tender = {move = parts.follow}
parts.use_ramps("tender-wagon", require("__mobile-factory-trains-graphics__.graphics.entity.tender-wagon.ramp"))

local REACH = 125 / 64    -- from the middle of the wagon to the middle of an outer bin
local LEVELS = 6          -- frames of the sheets, from a few pieces to a heap
local STRONG = 5e7        -- fuel of other mods with more joules than this is shown as canisters

-- look = which sheet, color = its tint. Logs have their own colours, of a canister only the glass is tinted
local LOOKS = {
    ["wood"] = {look = "logs"},
    ["coal"] = {look = "chunks", color = {0.27, 0.26, 0.24}},
    ["carbon"] = {look = "chunks", color = {0.20, 0.21, 0.24}},
    ["solid-fuel"] = {look = "cubes", color = {0.33, 0.32, 0.33}},
    ["rocket-fuel"] = {look = "cans", color = {1.00, 0.62, 0.12}},
    ["nuclear-fuel"] = {look = "cans", color = {0.30, 1.00, 0.15}}
}
local FALLBACK = {0.55, 0.48, 0.38}

local function look_of(name)
    if LOOKS[name] then return LOOKS[name] end
    local item = prototypes.item[name]
    local strong = item.fuel_value >= STRONG
    if not strong and ore_color.is_ore(name) then return {look = "chunks", color = ore_color.get(name)} end
    -- Most fuels leave the colour of their glow out, which reads as black
    local glow = item.fuel_glow_color
    local color = glow and glow.r + glow.g + glow.b > 0.3 and {glow.r, glow.g, glow.b} or FALLBACK
    return {look = strong and "cans" or "chunks", color = color}
end

-- The fuels in the tender, the most first, with the share of its slots that each one takes
local function contents(unit)
    local shares, slots = {}, 0
    local function add(inventory, own)
        if not inventory then return end
        if own then slots = #inventory end
        for _, item in pairs(inventory.get_contents()) do
            local prototype = prototypes.item[item.name]
            if prototype.fuel_value > 0 then shares[item.name] = (shares[item.name] or 0) + item.count / prototype.stack_size end
        end
    end
    add(unit.wagon.get_inventory(defines.inventory.cargo_wagon), true)
    add(unit.machine.get_inventory(defines.inventory.chest))
    local fuels = {}
    for name, stacks in pairs(shares) do fuels[#fuels + 1] = {name = name, share = stacks / math.max(slots, 1)} end
    table.sort(fuels, function(a, b) if a.share ~= b.share then return a.share > b.share end return a.name < b.name end)
    return fuels
end

-- Which fuel is in which bin: {front, middle, back}. A bin is a third of the tender.
-- One kind is in all three, of two kinds the larger one is in both outer bins, and of more kinds the three largest are shown
local function bins(fuels)
    local a, b, c = fuels[1], fuels[2], fuels[3]
    if not a then return {} end
    local function level(fuel, count) return math.max(1, math.min(LEVELS, math.ceil(fuel.share * 3 / count * LEVELS - 1e-6))) - 1 end
    if not b then
        local bin = {name = a.name, level = level(a, 3)}
        return {bin, bin, bin}
    elseif not c then
        local bin = {name = a.name, level = level(a, 2)}
        return {bin, {name = b.name, level = level(b, 1)}, bin}
    end
    return {{name = b.name, level = level(b, 1)}, {name = a.name, level = level(a, 1)}, {name = c.name, level = level(c, 1)}}
end

local function draw(wagon, bin, look)
    local side = bin ~= 2
    return parts.draw(wagon, "tender-wagon-" .. (side and "side-" or "mid-") .. look, {
        visible = false, orientation = bin == 3 and 0.5 or 0,
        oriented_offset = side and {0, bin == 1 and -REACH or REACH} or nil -- turns with the wagon, but not with orientation
    })
end

function tender.update(unit)
    if not parts.is_look_due(unit) then return end
    local fx = unit.fx
    local wanted, key = bins(contents(unit)), {}
    for i = 1, 3 do key[i] = wanted[i] and wanted[i].name .. ":" .. wanted[i].level or "" end
    key = table.concat(key, "/")
    if key == fx.look then return end
    fx.look = key

    -- fx.bins[i] = {look = the sheet that is drawn, objects = {fuel, glass}}
    fx.bins = fx.bins or {}
    local shown = {}
    for i = 1, 3 do
        local bin, drawn = wanted[i], fx.bins[i]
        local kind = bin and look_of(bin.name)
        if drawn and (not kind or drawn.look ~= kind.look) then
            for _, object in ipairs(drawn.objects) do object.destroy() end
            drawn = nil
        end
        if kind then
            if not drawn then
                drawn = {look = kind.look, objects = {draw(unit.wagon, i, kind.look)}}
                if kind.look == "cans" then drawn.objects[2] = draw(unit.wagon, i, "glass") end -- over the canisters
            end
            for _, object in ipairs(drawn.objects) do
                object.animation_frame = bin.level
                shown[#shown + 1] = object
            end
            if kind.color then drawn.objects[#drawn.objects].color = kind.color end
        end
        fx.bins[i] = drawn
    end
    parts.set(unit, shown)
end

function tender.above_frost(unit)
    local result = {}
    for _, bin in pairs(unit.fx.bins or {}) do
        for _, object in ipairs(bin.objects) do result[#result + 1] = object end
    end
    return result
end

return tender
