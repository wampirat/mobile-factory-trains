-- Colour of an ore, to tint lumps that are drawn in neutral light grey. Shared by the wagons that show ore.
local ore_color = {}

-- The lit sides of the ore on the ground, for sheets whose lit sides are nearly white. The colours on the map are too dull, too red or black
local MEASURED = {
    ["iron-ore"] = {0.57, 0.70, 0.78}, ["copper-ore"] = {1.00, 0.58, 0.38}, ["coal"] = {0.27, 0.26, 0.24}, ["stone"] = {0.80, 0.70, 0.46},
    ["uranium-ore"] = {0.48, 0.88, 0.18}, ["tungsten-ore"] = {0.56, 0.50, 0.65}, ["calcite"] = {0.80, 0.79, 0.80}, ["scrap"] = {0.50, 0.44, 0.42},
    ["holmium-ore"] = {0.90, 0.62, 0.66}
}
local FALLBACK = {0.60, 0.60, 0.62}

local colors

-- Every item that a resource gives, with the resource's colour on the map, so ores of other mods work too
local function collect()
    colors = {}
    for _, resource in pairs(prototypes.get_entity_filtered{{filter = "type", type = "resource"}}) do
        for _, product in pairs(resource.mineable_properties.products or {}) do
            if product.type == "item" and not colors[product.name] then
                local c = resource.map_color
                -- Black on the map would hide the shapes
                colors[product.name] = c and {math.max(c.r, 0.15), math.max(c.g, 0.15), math.max(c.b, 0.15)} or FALLBACK
            end
        end
    end
    for name, color in pairs(MEASURED) do if colors[name] then colors[name] = color end end
end

function ore_color.get(item_name)
    if not colors then collect() end
    return colors[item_name] or MEASURED[item_name] or FALLBACK
end

-- Whether a resource gives this item
function ore_color.is_ore(item_name)
    if not colors then collect() end
    return colors[item_name] ~= nil
end

return ore_color
