local add_wagon = require("prototypes.add-wagon")
local sprites = require("prototypes.sprites")
local wagons = require("prototypes.wagons")

require("prototypes.menu")

for _, wagon in pairs(wagons) do add_wagon(wagon) end

data:extend(sprites.ramp_parts())

require("prototypes.technologies")
require("prototypes.connections")

-- The game has no window for fluid wagons, so scripts/gui.lua opens the machine when a player clicks on one
data:extend({{type = "custom-input", name = "mobile-factory-trains-open", key_sequence = "", linked_game_control = "open-gui"}})
