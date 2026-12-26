local add_wagon = require("__mobile-factory-trains__.prototypes.add-wagon")
local add_effects = require("prototypes.effects")
local wagons = require("prototypes.wagons")

local GRAPHICS = "__mobile-factory-trains-space-age-graphics__"

for _, wagon in ipairs(wagons) do
  wagon.graphics = GRAPHICS
  add_wagon(wagon)
  add_effects(wagon.name, GRAPHICS)
  -- Tells the script of the main mod about the wagon, see its scripts/wagon-types.lua
  data:extend({{
    type = "mod-data", name = wagon.name, data_type = "mobile-factory-trains-wagon",
    data = {wagon = wagon.name, module = "__mobile-factory-trains-space-age__.scripts." .. wagon.name}
  }})
end

require("prototypes.technologies")
