local tooltips = require("prototypes.machine-tooltips")
tooltips.add()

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

-- For trains on planets where buildings freeze, see scripts/freezing.lua
local FROST = "mobile-factory-trains-frost-graphics"
local KINDS = {"locomotive", "cargo-wagon", "fluid-wagon", "artillery-wagon"}
-- What stands for a carriage, as {type, name}. The game heats neither trains nor chests, so locomotives and cargo wagons get LEAST
local BUILDINGS = {["fluid-wagon"] = {"storage-tank", "storage-tank"}, ["artillery-wagon"] = {"artillery-turret", "artillery-turret"}}
local LEAST = 50000 -- watts, also for machines that do not freeze as buildings
-- The ore and the fuel in these lie on the frost
local OPEN = {["mining-wagon"] = true, ["tender-wagon"] = true}
-- What Factoriopedia says about freezing, by the name or the type. The usual text is for wagons with a machine
local TEXTS = {
  ["locomotive"] = "freezing-locomotive", ["cargo-wagon"] = "freezing-carriage", ["fluid-wagon"] = "freezing-fluid", ["artillery-wagon"] = "freezing",
  ["tender-wagon"] = "freezing-carriage", ["accumulator-wagon"] = "freezing-goes-on", ["lightning-wagon"] = "freezing-goes-on",
  ["reactor-wagon"] = "freezing-heater", ["heating-tower-wagon"] = "freezing-heater"
}
local SHIFT = 3 -- tiles, see parts.use_frost

local function watts_of(building)
  local source = building and data.raw[building[1]] and data.raw[building[1]][building[2]]
  return source and source.heating_energy and util.parse_energy(source.heating_energy) * 60 or 0
end

local buildings = {} -- by the name of the wagon, from prototypes/hidden.lua
for _, group in pairs(data.raw) do
  for name, prototype in pairs(group) do
    if prototype.heated_like then
      buildings[name] = prototype.heated_like
      prototype.heated_like = nil
    end
  end
end

local cold = false
for _, planet in pairs(data.raw.planet) do cold = cold or planet.entities_require_heating end
if mods[FROST] and cold then
  local sprites = require("prototypes.sprites")
  local own = {} -- wagons of add-ons that have their frost in another mod
  for _, prototype in pairs(data.raw["mod-data"]) do
    if prototype.data_type == "mobile-factory-trains-wagon" then own[prototype.data.wagon] = prototype.data.frost end
  end
  local heating, frost = {}, {}
  for _, kind in ipairs(KINDS) do
    for name, carriage in pairs(data.raw[kind]) do
      heating[name] = math.max(LEAST, watts_of(buildings[name .. "-slave"] or BUILDINGS[kind]))
      tooltips.add_heating(carriage, heating[name], TEXTS[name] or buildings[name .. "-slave"] and "freezing" or TEXTS[kind])
      local mod = own[name] or "__" .. FROST .. "__"
      local found, sheets = pcall(require, mod .. ".graphics.entity." .. name .. ".frost")
      if found then
        local shift = OPEN[name] and -SHIFT or SHIFT
        data:extend(sprites.frost(name, sheets, shift, mod))
        frost[name] = {slopes = sheets.slope.directions, shift = shift}
      end
    end
  end
  data:extend({{type = "mod-data", name = "mobile-factory-trains-freezing", data = {heating = heating, frost = frost}}})
end
