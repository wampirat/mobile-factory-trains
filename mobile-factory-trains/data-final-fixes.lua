-- -------------------------------------------------------------------
-- 1. Hide Mining Drill Earth Marks & 3. Restore Mining Area Visual
-- -------------------------------------------------------------------
local mining_slave = data.raw["mining-drill"]["mining-wagon-slave"]
if mining_slave then
    -- Clear drill graphic set (since 2.1 it also holds the ground patch)
    mining_slave.graphics_set = {
        animation = util.empty_sprite(),
        drilling_sprites = nil,
        working_visualisations = nil
    }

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
local wagon_graphics = require("wagon-graphics")

for wagon_name in pairs(wagon_graphics.wagons) do
    local wagon = data.raw["cargo-wagon"][wagon_name] or data.raw["fluid-wagon"][wagon_name]
    if wagon then
        wagon.icon_draw_specification = {
            scale = 0.8,
            shift = {0, -0.5}
        }
        wagon.icons = wagon_graphics.icons(wagon_name)
    end
end

-- -------------------------------------------------------------------
-- 5. Colours of recipes for the refinery and chemical wagons
-- -------------------------------------------------------------------
-- Which of the four colours a recipe leaves out: the game draws those white, but gives scripts black for them
local missing = {}
for name, recipe in pairs(data.raw.recipe) do
  local tint = recipe.crafting_machine_tint or {}
  for i, key in ipairs({"primary", "secondary", "tertiary", "quaternary"}) do
    if not tint[key] then
      missing[name] = missing[name] or {}
      missing[name][tostring(i)] = true
    end
  end
end
data:extend({{type = "mod-data", name = "fluid-wagon-missing-tints", data = missing}})

-- -------------------------------------------------------------------
-- 6. Falling ore of the mining wagon
-- -------------------------------------------------------------------
-- The chunks that the game throws up while mining an ore, once more, to fall into the bins: over the wagon and gone soon after landing
local name = "mining-wagon"
local function falling(particle)
  local source = data.raw["optimized-particle"][particle]
  if not source or data.raw["optimized-particle"][name .. "-" .. particle] then return end
  for suffix, layer in pairs({[""] = "higher-object-above", ["-elevated"] = "elevated-higher-object"}) do
    local copy = table.deepcopy(source)
    copy.name = name .. "-" .. particle .. suffix
    copy.render_layer, copy.render_layer_when_on_ground = layer, layer
    copy.life_time, copy.fade_away_duration = 32, 6
    copy.vertical_acceleration, copy.movement_modifier, copy.movement_modifier_when_on_ground = -0.004, 1, 0
    copy.shadows, copy.regular_trigger_effect, copy.ended_in_water_trigger_effect, copy.ended_on_ground_trigger_effect = nil, nil, nil, nil
    data:extend({copy})
  end
end
falling("stone-particle") -- for ores that have none
for _, resource in pairs(data.raw.resource) do
  if resource.minable and resource.minable.mining_particle then falling(resource.minable.mining_particle) end
end
