local sprites = require("prototypes.sprites")
local wagons = require("prototypes.wagons")

for _, wagon in pairs(wagons) do
  local icons = sprites.icons(wagon.name, wagon.base)

  local item = table.deepcopy(data.raw["item-with-entity-data"][wagon.base])
  item.name = wagon.name
  item.place_result = wagon.name
  item.order = "a[train-system]-m[" .. wagon.name .. "]"
  item.icon, item.icons = nil, icons

  local entity = table.deepcopy(data.raw[wagon.base][wagon.base])
  entity.name = wagon.name
  entity.minable.result = wagon.name
  entity.color = wagon.color
  entity.icon, entity.icons = nil, icons
  entity.icon_draw_specification = {scale = 0.8, shift = {0, -0.5}}
  if wagon.base == "fluid-wagon" then entity.capacity = wagon.capacity else entity.inventory_size = wagon.slots end
  -- What the Quality mod does to the wagons of the game, but later than here. The hidden machines need nothing like that
  if mods["quality"] then entity[wagon.base == "fluid-wagon" and "quality_affects_capacity" or "quality_affects_inventory_size"] = true end
  for key, value in pairs(wagon.fields or {}) do entity[key] = value end
  sprites.apply(entity)

  data:extend({item, entity, {
    type = "recipe",
    name = wagon.name,
    enabled = false,
    energy_required = wagon.craft_time,
    ingredients = wagon.ingredients,
    results = {{type = "item", name = wagon.name, amount = 1}},
    icons = icons
  }})
  data:extend(wagon.machines)
  if wagon.effects then data:extend(wagon.effects) end
  if wagon.prototypes then data:extend(wagon.prototypes) end
end

data:extend(sprites.ramp_parts())

require("prototypes.technologies")
require("prototypes.connections")

-- The game has no window for fluid wagons, so scripts/gui.lua opens the machine when a player clicks on one
data:extend({{type = "custom-input", name = "mobile-factory-trains-open", key_sequence = "", linked_game_control = "open-gui"}})
