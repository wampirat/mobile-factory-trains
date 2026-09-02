-- -------------------------------------------------------------------
-- 1. Hide Mining Drill Earth Marks & 3. Restore Mining Area Visual
-- -------------------------------------------------------------------
local mining_slave = data.raw["mining-drill"]["mining-wagon-slave"]
if mining_slave then
    local empty_4way = {
        north = util.empty_sprite(),
        east = util.empty_sprite(),
        south = util.empty_sprite(),
        west = util.empty_sprite()
    }
    -- Remove ground patch and clear drill graphic set
    mining_slave.base_picture = empty_4way
    mining_slave.graphics_set = {
        animation = util.empty_sprite(),
        drilling_sprites = nil,
        working_visualisations = nil
    }
    mining_slave.base_render_layer = "lower-object"

    -- Ensure mining area rectangle is visible when hovered/selected
    mining_slave.radius_visualisation_picture = {
        filename = "__base__/graphics/entity/electric-mining-drill/electric-mining-drill-radius-visualization.png",
        width = 12,
        height = 12
    }
end

-- -------------------------------------------------------------------
-- 2. Set Mining Wagon Master Cargo Capacity to 1 Stack
-- -------------------------------------------------------------------
if data.raw["cargo-wagon"]["mining-wagon"] then
    data.raw["cargo-wagon"]["mining-wagon"].inventory_size = 1
end

-- -------------------------------------------------------------------
-- 4. Add Custom Alt-Mode Icons to Wagons
-- -------------------------------------------------------------------
local wagon_icons = {
    ["assembler-wagon"]   = "__base__/graphics/icons/assembling-machine-3.png",
    ["furnace-wagon"]     = "__base__/graphics/icons/electric-furnace.png",
    ["burner-wagon"]      = "__base__/graphics/icons/burner-inserter.png",
    ["refinery-wagon"]    = "__base__/graphics/icons/oil-refinery.png",
    ["chemical-wagon"]    = "__base__/graphics/icons/chemical-plant.png",
    ["mining-wagon"]      = "__base__/graphics/icons/electric-mining-drill.png",
    ["pumpjack-wagon"]    = "__base__/graphics/icons/pumpjack.png",
    ["lab-wagon"]         = "__base__/graphics/icons/lab.png",
    ["defense-wagon"]     = "__base__/graphics/icons/gun-turret.png",
    ["power-plant-wagon"] = "__base__/graphics/icons/steam-engine.png",
    ["tender-wagon"]      = "__base__/graphics/icons/locomotive.png",
    ["radar-wagon"]       = "__base__/graphics/icons/radar.png"
}

for wagon_name, overlay_icon in pairs(wagon_icons) do
    local wagon = data.raw["cargo-wagon"][wagon_name] or data.raw["fluid-wagon"][wagon_name]
    if wagon then
        wagon.icon_draw_specification = {
            scale = 0.8,
            shift = {0, -0.5}
        }
        wagon.icons = {
            { icon = "__base__/graphics/icons/cargo-wagon.png", icon_size = 64 },
            { icon = overlay_icon, icon_size = 64, scale = 0.35, shift = {0, -4} }
        }
    end
end