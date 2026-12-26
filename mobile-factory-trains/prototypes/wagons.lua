-- All wagons: the item, its recipe, the wagon and the hidden machine in it. data.lua makes the prototypes.
-- What the script does with a wagon is in scripts/wagon-types.lua, and its technology in technologies.lua.
--   base       vanilla wagon that it is made from and drawn on
--   icon       item whose icon it has, with a small wagon in the corner
--   menu       its row in the railway tab, see menu.lua, and its place there
--   slots      size of its own cargo space, 0 if its work neither uses nor makes items; capacity on a fluid wagon
--   machines   hidden entities, the first one named "<wagon>-slave"
--   effects    animations and smoke that the script draws
--   fields     more fields of the wagon itself
--   prototypes  whatever else it needs
--   preview    what it does in Factoriopedia, see factoriopedia.lua
--   graphics   mod with its pictures, as "__name__", if they are not in the graphics mod of this one
local hidden = require("prototypes.hidden")
local roboport = require("prototypes.roboport")
local sprites = require("prototypes.sprites")
local turret = require("prototypes.turret")

-- The smoke comes from the chimneys of the wagon, see scripts/effects
local function without_smoke(energy_source)
  local result = table.deepcopy(energy_source)
  result.smoke = nil
  return result
end

-- Reaches only what stands on the same spot. A beacon wagon has one of these in every wagon that it affects, see scripts/beacon.lua
local function beacon_relay()
  local relay = hidden.copy("beacon", "beacon", "beacon-wagon-relay")
  relay.hidden = true
  relay.selectable_in_game = false
  relay.supply_area_distance = 0
  relay.collision_box, relay.selection_box = {{-0.1, -0.1}, {0.1, 0.1}}, {{-0.1, -0.1}, {0.1, 0.1}}
  relay.energy_source = {type = "void"}
  relay.working_sound = nil
  return relay
end

-- One for each number of neighbouring reactor wagons. More power from the same fuel, like the bonus of the game's reactors
local function reactor_machines()
  local result = {}
  for neighbours = 0, 2 do
    local machine = hidden.machine("burner-generator", "burner-generator", "reactor-wagon", {
      max_power_output = 10 * (1 + neighbours) .. "MW",
      burner = {type = "burner", fuel_categories = {"nuclear"}, effectivity = 1 + neighbours, fuel_inventory_size = 1, burnt_inventory_size = 1}
    })
    if neighbours > 0 then machine.name = machine.name .. "-" .. neighbours end
    result[neighbours + 1] = machine
  end
  return result
end

return {
  {
    name = "tender-wagon", base = "cargo-wagon", icon = "rocket-fuel", menu = {"power", "a"}, color = {0.2, 0.2, 0.2}, craft_time = 5,
    preview = {cargo = {coal = 700, ["solid-fuel"] = 500, ["rocket-fuel"] = 100}},
    slots = 40,
    ingredients = {
      {type = "item", name = "cargo-wagon", amount = 1},
      {type = "item", name = "steel-chest", amount = 2},
      {type = "item", name = "inserter", amount = 2},
      {type = "item", name = "steel-plate", amount = 10}
    },
    machines = {hidden.machine("container", "steel-chest", "tender-wagon")},
    effects = sprites.tender_fuel()
  },
  {
    name = "burner-wagon", base = "cargo-wagon", icon = "steel-furnace", menu = {"production", "a"}, color = {0.5, 0.3, 0.2}, craft_time = 5,
    preview = {recipe = "copper-plate", items = {coal = 20, ["copper-ore"] = 50}},
    slots = 30,
    ingredients = {
      {type = "item", name = "cargo-wagon", amount = 1},
      {type = "item", name = "steel-furnace", amount = 1},
      {type = "item", name = "burner-inserter", amount = 2},
      {type = "item", name = "steel-plate", amount = 10}
    },
    machines = {hidden.machine("assembling-machine", "assembling-machine-3", "burner-wagon", {
      crafting_categories = {"smelting"}, crafting_speed = 2, module_slots = 0, energy_source = without_smoke(data.raw.furnace["steel-furnace"].energy_source)
    })},
    effects = sprites.smelting_effects("burner-wagon")
  },
  {
    name = "furnace-wagon", base = "cargo-wagon", icon = "electric-furnace", menu = {"production", "b"}, color = {0.8, 0.3, 0.1}, craft_time = 10,
    preview = {recipe = "iron-plate", items = {["iron-ore"] = 50}},
    slots = 30,
    ingredients = {
      {type = "item", name = "cargo-wagon", amount = 1},
      {type = "item", name = "electric-furnace", amount = 1},
      {type = "item", name = "advanced-circuit", amount = 5},
      {type = "item", name = "copper-cable", amount = 10}
    },
    machines = {hidden.machine("assembling-machine", "assembling-machine-3", "furnace-wagon", {
      crafting_categories = {"smelting"}, crafting_speed = 2, energy_source = table.deepcopy(data.raw.furnace["electric-furnace"].energy_source)
    })},
    effects = sprites.smelting_effects("furnace-wagon")
  },
  {
    name = "assembler-wagon-1", base = "cargo-wagon", icon = "assembling-machine-1", menu = {"production", "d"}, color = {0.4, 0.38, 0.3}, craft_time = 6,
    preview = {recipe = "iron-gear-wheel", items = {["iron-plate"] = 50}},
    slots = 30,
    ingredients = {
      {type = "item", name = "cargo-wagon", amount = 1},
      {type = "item", name = "assembling-machine-1", amount = 1},
      {type = "item", name = "electronic-circuit", amount = 5},
      {type = "item", name = "iron-gear-wheel", amount = 10}
    },
    machines = {hidden.machine("assembling-machine", "assembling-machine-1", "assembler-wagon-1")}
  },
  {
    name = "assembler-wagon-2", base = "cargo-wagon", icon = "assembling-machine-2", menu = {"production", "e"}, color = {0.1, 0.3, 0.6}, craft_time = 9,
    preview = {recipe = "iron-gear-wheel", items = {["iron-plate"] = 50}},
    slots = 30,
    ingredients = {
      {type = "item", name = "cargo-wagon", amount = 1},
      {type = "item", name = "assembling-machine-2", amount = 1},
      {type = "item", name = "electronic-circuit", amount = 10},
      {type = "item", name = "iron-gear-wheel", amount = 10}
    },
    machines = {hidden.machine("assembling-machine", "assembling-machine-2", "assembler-wagon-2")}
  },
  -- Assembling machine 3. It was the only assembler wagon at first, so its name has no number
  {
    name = "assembler-wagon", base = "cargo-wagon", icon = "assembling-machine-3", menu = {"production", "f"}, color = {0.3, 0.45, 0.1}, craft_time = 12,
    preview = {recipe = "iron-gear-wheel", items = {["iron-plate"] = 100}},
    slots = 30,
    ingredients = {
      {type = "item", name = "cargo-wagon", amount = 1},
      {type = "item", name = "assembling-machine-3", amount = 1},
      {type = "item", name = "advanced-circuit", amount = 5},
      {type = "item", name = "iron-gear-wheel", amount = 10}
    },
    machines = {hidden.machine("assembling-machine", "assembling-machine-3", "assembler-wagon")},
    effects = sprites.assembler_effects()
  },
  {
    name = "centrifuge-wagon", base = "cargo-wagon", icon = "centrifuge", menu = {"resources", "g"}, color = {0.4, 0.45, 0.25}, craft_time = 15,
    preview = {recipe = "uranium-processing", items = {["uranium-ore"] = 40}},
    slots = 30,
    ingredients = {
      {type = "item", name = "cargo-wagon", amount = 1},
      {type = "item", name = "centrifuge", amount = 1},
      {type = "item", name = "advanced-circuit", amount = 5},
      {type = "item", name = "steel-plate", amount = 10}
    },
    machines = {hidden.machine("assembling-machine", "centrifuge", "centrifuge-wagon")},
    effects = sprites.centrifuge_effects()
  },
  {
    -- The machine itself has the window, the modules and the power use. Its effect goes through the relays
    name = "beacon-wagon", base = "cargo-wagon", icon = "beacon", menu = {"support", "c"}, color = {0.6, 0.45, 0.35}, craft_time = 15,
    preview = {items = {["speed-module-3"] = 1, ["efficiency-module-2"] = 1}},
    slots = 0,
    ingredients = {
      {type = "item", name = "cargo-wagon", amount = 1},
      {type = "item", name = "beacon", amount = 1},
      {type = "item", name = "advanced-circuit", amount = 10},
      {type = "item", name = "copper-cable", amount = 20}
    },
    machines = {hidden.machine("beacon", "beacon", "beacon-wagon", {
      supply_area_distance = 0, collision_box = {{-0.1, -0.1}, {0.1, 0.1}}
    }), beacon_relay()},
    effects = sprites.beacon_effects()
  },
  {
    name = "power-plant-wagon", base = "cargo-wagon", icon = "steam-engine", menu = {"power", "b"}, color = {0.9, 0.8, 0.2}, craft_time = 10,
    preview = {items = {coal = 20}, load = "800kW"},
    slots = 20,
    ingredients = {
      {type = "item", name = "cargo-wagon", amount = 1},
      {type = "item", name = "steam-engine", amount = 1},
      {type = "item", name = "boiler", amount = 1},
      {type = "item", name = "copper-cable", amount = 15}
    },
    machines = {hidden.machine("burner-generator", "burner-generator", "power-plant-wagon", {
      burner = without_smoke(data.raw["burner-generator"]["burner-generator"].burner)
    })},
    effects = sprites.power_plant_effects()
  },
  {
    -- The output of one heat exchanger with its two turbines. The water stays in the wagon
    name = "reactor-wagon", base = "cargo-wagon", icon = "nuclear-reactor", menu = {"power", "d"}, color = {0.75, 0.7, 0.5}, craft_time = 20,
    preview = {items = {["uranium-fuel-cell"] = 2}, load = "7MW"},
    slots = 20,
    ingredients = {
      {type = "item", name = "cargo-wagon", amount = 1},
      {type = "item", name = "nuclear-reactor", amount = 1},
      {type = "item", name = "heat-exchanger", amount = 1},
      {type = "item", name = "steam-turbine", amount = 2}
    },
    machines = reactor_machines(),
    effects = sprites.reactor_effects()
  },
  {
    -- As much as the accumulators in its recipe
    name = "accumulator-wagon", base = "cargo-wagon", icon = "accumulator", menu = {"power", "f"}, color = {0.3, 0.4, 0.8}, craft_time = 10,
    preview = {swing = "6MW"},
    slots = 0,
    ingredients = {
      {type = "item", name = "cargo-wagon", amount = 1},
      {type = "item", name = "accumulator", amount = 20},
      {type = "item", name = "copper-cable", amount = 20},
      {type = "item", name = "steel-plate", amount = 10}
    },
    machines = {hidden.machine("accumulator", "accumulator", "accumulator-wagon", {
      energy_source = {type = "electric", usage_priority = "tertiary", buffer_capacity = "100MJ", input_flow_limit = "6MW", output_flow_limit = "6MW"}
    })},
    effects = sprites.accumulator_effects()
  },
  {
    name = "roboport-wagon", base = "cargo-wagon", icon = "roboport", menu = {"support", "d"}, color = {0.8, 0.6, 0.1}, craft_time = 15,
    preview = {zoom = 1.2, cargo = {["construction-robot"] = 10, ["iron-chest"] = 10}, build = "iron-chest"},
    slots = 30, fields = roboport.wagon,
    ingredients = {
      {type = "item", name = "cargo-wagon", amount = 1},
      {type = "item", name = "roboport", amount = 1},
      {type = "item", name = "advanced-circuit", amount = 10},
      {type = "item", name = "steel-plate", amount = 10}
    },
    machines = {roboport.machine()},
    prototypes = roboport.prototypes(),
    effects = sprites.roboport_effects()
  },
  {
    name = "defense-wagon", base = "cargo-wagon", icon = "laser-turret", menu = {"support", "f"}, color = {0.7, 0.1, 0.1}, craft_time = 10,
    preview = {zoom = 0.9, enemy = "medium-biter"},
    slots = 0,
    ingredients = {
      {type = "item", name = "cargo-wagon", amount = 1},
      {type = "item", name = "laser-turret", amount = 1},
      {type = "item", name = "advanced-circuit", amount = 5},
      {type = "item", name = "steel-plate", amount = 10}
    },
    machines = turret.machines()
  },
  {
    name = "lab-wagon", base = "cargo-wagon", icon = "lab", menu = {"support", "a"}, color = {0.6, 0.2, 0.8}, craft_time = 12,
    preview = {research = true},
    slots = 20,
    ingredients = {
      {type = "item", name = "cargo-wagon", amount = 1},
      {type = "item", name = "lab", amount = 1},
      {type = "item", name = "advanced-circuit", amount = 5},
      {type = "item", name = "copper-cable", amount = 10}
    },
    machines = {hidden.machine("lab", "lab", "lab-wagon", {researching_speed = 1.5})}
  },
  {
    name = "refinery-wagon", base = "cargo-wagon", icon = "oil-refinery", menu = {"resources", "e"}, color = {0.3, 0.3, 0.3}, craft_time = 15,
    preview = {recipe = "basic-oil-processing", fluids = {["crude-oil"] = 1000}},
    slots = 30,
    ingredients = {
      {type = "item", name = "cargo-wagon", amount = 1},
      {type = "item", name = "oil-refinery", amount = 1},
      {type = "item", name = "pipe", amount = 10},
      {type = "item", name = "steel-plate", amount = 10}
    },
    machines = {hidden.machine("assembling-machine", "oil-refinery", "refinery-wagon", {crafting_categories = {"oil-processing"}})},
    effects = sprites.refinery_effects()
  },
  {
    name = "chemical-wagon", base = "cargo-wagon", icon = "chemical-plant", menu = {"resources", "f"}, color = {0.1, 0.7, 0.2}, craft_time = 15,
    preview = {recipe = "plastic-bar", items = {coal = 20}, fluids = {["petroleum-gas"] = 1000}},
    slots = 30,
    ingredients = {
      {type = "item", name = "cargo-wagon", amount = 1},
      {type = "item", name = "chemical-plant", amount = 1},
      {type = "item", name = "pipe", amount = 10},
      {type = "item", name = "steel-plate", amount = 10}
    },
    machines = {hidden.machine("assembling-machine", "chemical-plant", "chemical-wagon", {crafting_categories = {"chemistry"}})},
    effects = sprites.chemical_effects()
  },
  {
    name = "radar-wagon", base = "cargo-wagon", icon = "radar", menu = {"support", "e"}, color = {0.1, 0.6, 0.7}, craft_time = 8,
    slots = 0,
    ingredients = {
      {type = "item", name = "cargo-wagon", amount = 1},
      {type = "item", name = "radar", amount = 1},
      {type = "item", name = "electronic-circuit", amount = 10},
      {type = "item", name = "steel-plate", amount = 10}
    },
    machines = {hidden.machine("radar", "radar", "radar-wagon")},
    effects = sprites.radar_dish()
  },
  {
    name = "mining-wagon", base = "cargo-wagon", icon = "electric-mining-drill", menu = {"resources", "a"}, color = {0.4, 0.7, 0.3}, craft_time = 10,
    preview = {zoom = 1.5, resource = "iron-ore", cargo = {["iron-ore"] = 100}},
    slots = 5, -- one for each ore of Nauvis, or a mixed deposit would stop the drill
    ingredients = {
      {type = "item", name = "cargo-wagon", amount = 1},
      {type = "item", name = "electric-mining-drill", amount = 1},
      {type = "item", name = "electronic-circuit", amount = 5},
      {type = "item", name = "steel-plate", amount = 10}
    },
    machines = {hidden.machine("mining-drill", "electric-mining-drill", "mining-wagon", {
      resource_searching_radius = 3, vector_to_place_result = {0, 0},
      radius_visualisation_picture = data.raw["mining-drill"]["electric-mining-drill"].radius_visualisation_picture
    })},
    effects = sprites.mining_effects()
  },
  {
    name = "pumpjack-wagon", base = "fluid-wagon", icon = "pumpjack", menu = {"resources", "c"}, color = {0.2, 0.6, 0.6}, craft_time = 10,
    preview = {zoom = 1.5, resource = "crude-oil"},
    capacity = 0,
    ingredients = {
      {type = "item", name = "fluid-wagon", amount = 1},
      {type = "item", name = "pumpjack", amount = 1},
      {type = "item", name = "pipe", amount = 10},
      {type = "item", name = "steel-plate", amount = 10}
    },
    machines = {hidden.machine("mining-drill", "pumpjack", "pumpjack-wagon", {
      resource_searching_radius = 3, vector_to_place_result = {0, 0},
      allowed_effects = {"consumption", "speed", "productivity", "pollution"} -- oil has no quality
    })}
  }
}
