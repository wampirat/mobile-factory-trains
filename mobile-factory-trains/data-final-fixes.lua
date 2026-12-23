require("prototypes.quality-tooltips")

-- Copies of what recipes and resources define, made last so that those of other mods are in them.

-- Which of the four colours a recipe leaves out: the game draws those white, but gives scripts black for them.
-- Read by scripts/effects/fluid-machine.lua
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

-- The chunks that the game throws up while mining an ore, once more, to fall into the bins of the mining wagon:
-- drawn over the wagon and gone soon after landing. Used by scripts/effects/mining.lua
local function add_falling(particle)
  local source = data.raw["optimized-particle"][particle]
  if not source or data.raw["optimized-particle"]["mining-wagon-" .. particle] then return end
  for suffix, layer in pairs({[""] = "higher-object-above", ["-elevated"] = "elevated-higher-object"}) do
    local copy = table.deepcopy(source)
    copy.name = "mining-wagon-" .. particle .. suffix
    copy.render_layer, copy.render_layer_when_on_ground = layer, layer
    copy.life_time, copy.fade_away_duration = 32, 6
    copy.vertical_acceleration, copy.movement_modifier, copy.movement_modifier_when_on_ground = -0.004, 1, 0
    copy.shadows, copy.regular_trigger_effect, copy.ended_in_water_trigger_effect, copy.ended_on_ground_trigger_effect = nil, nil, nil, nil
    data:extend({copy})
  end
end
add_falling("stone-particle") -- for ores that have none
for _, resource in pairs(data.raw.resource) do
  if resource.minable and resource.minable.mining_particle then add_falling(resource.minable.mining_particle) end
end
