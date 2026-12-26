-- What the script does for each wagon of this mod. Wagons that are not listed here belong to the game or to other mods.
--   inputs    function(machine, wagon) that says which items the machine wants, see items.lua. They come from the wagon's own cargo, then from cargo wagons
--   fuel_inputs  the same for the fuel of a machine that also has inputs
--   products  true: finished items go to cargo wagons
--   spent_fuel  true: what is left of its fuel goes to cargo wagons, or to its own cargo
--   reactor   true: it gets hot, can explode and has a bonus for neighbours, see reactor.lua
--   heats     true: its fuel heats the train where buildings freeze, see freezing.lua. Its machine burns fuel
--   fluids    true: fluids are exchanged with fluid wagons, for a recipe or for the ore of a drill
--   drill     true: the machine looks for resources under the wagon, and works only while it stands on level ground, see drill.lua
--   tower     true: an agricultural tower, which works only while the wagon stands on level ground, see tower.lua.
--             It needs a second machine, "<wagon>-slave-travelling"
--   beacon    true: the modules in it affect all machines of the train, see beacon.lua
--   fuel      true: its cargo fuels the whole train
--   robots    true: it has a personal roboport, see roboport.lua
--   own_window  true: a click opens the wagon and not the machine
--   picker    {caption, text, items = function that lists item names}: the machine's window shows the filters of the wagon's own cargo and lets the player pick them
--   icons     where the game draws icons at the machine in Alt mode, when that is not as in overlay.lua: y = of the first row of modules,
--             columns = modules in a row, up = how much higher the first of several rows is, packs = {y, columns} of the science packs of a lab.
--             They are the icons_positioning of the machine
--   effect    module that draws the moving parts, all functions but update are optional:
--               update(unit, train)  when the wagon is new, then every 15 ticks
--               move(unit, moving)   every tick while the train moves, and once when it has stopped. While the machine is parked,
--                                    parts.ride does this work instead
--               pulse(unit)          every PULSE_TICKS ticks
--               moving(unit)         the parts that turn or slide, which stop at their first picture when the wagon freezes
--               above_frost(unit)    the parts that lie on the frost of a frozen wagon
--             While no player looks at the wagon only move is called, and only with places_machine, but pulse also with always = true in the module.
--             It keeps its state in unit.fx, which is emptied when the mod is updated.
--   places_machine  true: the effect puts the hidden machine where it has to be
-- What works on what is around the train stays with it while the other machines are parked, see parking.lua:
--   turret    true: while an enemy is near, moved every tick
--   by_chunk  true: a radar, moved when it comes to another chunk
--   by_tiles  a machine that may be this many tiles behind
local items = require("scripts.items")

local assembler = require("scripts.effects.assembler")
local smelting = require("scripts.effects.smelting")
local fluid_machine = require("scripts.effects.fluid-machine")

local types = {
    ["tender-wagon"] = {fuel = true, effect = require("scripts.effects.tender")},
    ["burner-wagon"] = {inputs = items.for_recipe, products = true, effect = smelting},
    ["furnace-wagon"] = {inputs = items.for_recipe, products = true, effect = smelting},
    ["assembler-wagon-1"] = {inputs = items.for_recipe, products = true, effect = assembler},
    ["assembler-wagon-2"] = {inputs = items.for_recipe, products = true, fluids = true, effect = assembler},
    ["assembler-wagon"] = {inputs = items.for_recipe, products = true, fluids = true, effect = assembler},
    ["centrifuge-wagon"] = {inputs = items.for_recipe, products = true, effect = require("scripts.effects.centrifuge")},
    ["beacon-wagon"] = {beacon = true, icons = {y = 0, up = 0.3}, effect = require("scripts.effects.beacon")},
    ["power-plant-wagon"] = {effect = require("scripts.effects.power-plant")},
    ["reactor-wagon"] = {inputs = items.for_burner, spent_fuel = true, reactor = true, heats = true, effect = require("scripts.effects.reactor")},
    ["accumulator-wagon"] = {effect = require("scripts.effects.accumulator")},
    ["roboport-wagon"] = {robots = true, own_window = true, effect = require("scripts.effects.roboport")},
    ["defense-wagon"] = {turret = true, effect = require("scripts.effects.turret"), places_machine = true},
    ["lab-wagon"] = {inputs = items.for_research, icons = {y = 0.9}, effect = require("scripts.effects.lab")},
    ["refinery-wagon"] = {icons = {y = 1.25}, inputs = items.for_recipe, products = true, fluids = true, effect = fluid_machine},
    ["chemical-wagon"] = {inputs = items.for_recipe, products = true, fluids = true, effect = fluid_machine},
    ["radar-wagon"] = {by_chunk = true, effect = require("scripts.effects.radar"), places_machine = true},
    ["mining-wagon"] = {drill = true, fluids = true, effect = require("scripts.effects.mining")},
    ["pumpjack-wagon"] = {drill = true, fluids = true, effect = require("scripts.effects.pumpjack")}
}

-- Wagons of other mods. Each has a mod-data prototype with data_type = "mobile-factory-trains-wagon" and data = {wagon = its name, module = path of a file}.
-- The file returns a function that gets modules of this mod and gives an entry like those above. It runs here, not in the mod that it is from
local shared = {items = items, parts = require("scripts.effects.parts")}
for _, prototype in pairs(prototypes.mod_data) do
    if prototype.data_type == "mobile-factory-trains-wagon" then types[prototype.data.wagon] = require(prototype.data.module)(shared) end
end

return types
