-- Hidden entities that connect the wagons of a train, one of each per wagon.
local hidden = require("prototypes.hidden")

local pole = hidden.copy("electric-pole", "small-electric-pole", "train-power-pole-slave")
pole.hidden = true
pole.selectable_in_game = false
-- Only the script connects these poles. With a reach, a pole that a player builds next to a train would hang on to it for good
pole.maximum_wire_distance = 0
pole.supply_area_distance = 4
pole.draw_copper_wires = false
pole.draw_circuit_wires = false
local center = {copper = {0, 0}, red = {0, 0}, green = {0, 0}}
pole.connection_points = {{wire = center, shadow = center}}

-- Sends the contents of its wagon to the circuit network of the train
local combinator = hidden.copy("constant-combinator", "constant-combinator", "train-combinator-slave")
combinator.hidden = true
combinator.selectable_in_game = false
combinator.selection_box = {{-0.5, -0.5}, {0.5, 0.5}}
combinator.draw_circuit_wires = false -- it stays behind while the train moves
table.insert(combinator.flags, "hide-alt-info")

data:extend({pole, combinator})
