-- A tab for the railway in the crafting menu, right after logistics. Everything of the game and of other mods that is in the row
-- "train-transport" moves there too: rails, stops, signals, locomotives and wagons.
local GROUP = "mobile-factory-trains-railway"

data:extend({{type = "item-group", name = GROUP, order = "a[railway]", icon = "__base__/graphics/technology/railway.png", icon_size = 256}})
data.raw["item-subgroup"]["train-transport"].group = GROUP

-- The rows of the wagons. An entry in wagons.lua names its row without the prefix
for i, row in ipairs({"resources", "production", "power", "support"}) do
  data:extend({{type = "item-subgroup", name = "mobile-factory-trains-" .. row, group = GROUP, order = "f" .. i}})
end
