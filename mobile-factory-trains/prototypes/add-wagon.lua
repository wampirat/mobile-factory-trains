-- Makes the prototypes of one wagon from an entry like those in wagons.lua. Other mods can call it in their data.lua, see dev/README.md.
local factoriopedia = require("__mobile-factory-trains__.prototypes.factoriopedia")
local sprites = require("__mobile-factory-trains__.prototypes.sprites")

return function(wagon)
  local icons = sprites.icons(wagon.name, wagon.base, wagon.graphics, wagon.icon)

  local item = table.deepcopy(data.raw["item-with-entity-data"][wagon.base])
  item.name = wagon.name
  item.place_result = wagon.name
  -- Published add-ons do not name a row
  local row, place = table.unpack(wagon.menu or {"support", "z"})
  item.subgroup = "mobile-factory-trains-" .. row
  item.order = place .. "[" .. wagon.name .. "]"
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
  factoriopedia.fill(entity, wagon.preview)
  for key, value in pairs(wagon.fields or {}) do entity[key] = value end
  sprites.apply(entity, wagon.graphics)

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
