local wagon_graphics = require("wagon-graphics")
local defense_wagon = require("defense-wagon")
local base_cargo_item = data.raw["item-with-entity-data"]["cargo-wagon"] or data.raw["item"]["cargo-wagon"]

-- Master Wagons Configuration
local wagons = {
  {
    name = "tender-wagon", color = {r=0.2, g=0.2, b=0.2, a=1}, inv = 40,
    tech = "mobile-logistics-wagons", craft_time = 5,
    ingredients = {
      {type = "item", name = "cargo-wagon", amount = 1},
      {type = "item", name = "steel-chest", amount = 2},
      {type = "item", name = "inserter", amount = 2},
      {type = "item", name = "steel-plate", amount = 10}
    }
  },
  {
    name = "burner-wagon", color = {r=0.5, g=0.3, b=0.2, a=1}, inv = 30,
    tech = "mobile-burner-smelting-wagons", craft_time = 5,
    ingredients = {
      {type = "item", name = "cargo-wagon", amount = 1},
      {type = "item", name = "steel-furnace", amount = 1},
      {type = "item", name = "burner-inserter", amount = 2},
      {type = "item", name = "steel-plate", amount = 10}
    }
  },
  {
    name = "furnace-wagon", color = {r=0.8, g=0.3, b=0.1, a=1}, inv = 30,
    tech = "mobile-electric-smelting-wagons", craft_time = 10,
    ingredients = {
      {type = "item", name = "cargo-wagon", amount = 1},
      {type = "item", name = "electric-furnace", amount = 1},
      {type = "item", name = "advanced-circuit", amount = 5},
      {type = "item", name = "copper-cable", amount = 10}
    }
  },
  {
    name = "assembler-wagon", color = {r=0.2, g=0.5, b=0.8, a=1}, inv = 30,
    tech = "mobile-assembly-wagons", craft_time = 12,
    ingredients = {
      {type = "item", name = "cargo-wagon", amount = 1},
      {type = "item", name = "assembling-machine-3", amount = 1},
      {type = "item", name = "advanced-circuit", amount = 5},
      {type = "item", name = "iron-gear-wheel", amount = 10}
    }
  },
  {
    name = "power-plant-wagon", color = {r=0.9, g=0.8, b=0.2, a=1}, inv = 20,
    tech = "mobile-power-wagons", craft_time = 10,
    ingredients = {
      {type = "item", name = "cargo-wagon", amount = 1},
      {type = "item", name = "steam-engine", amount = 1},
      {type = "item", name = "boiler", amount = 1},
      {type = "item", name = "copper-cable", amount = 15}
    }
  },
  {
    name = "defense-wagon", color = {r=0.7, g=0.1, b=0.1, a=1}, inv = 20,
    tech = "mobile-defense-wagons", craft_time = 10,
    ingredients = {
      {type = "item", name = "cargo-wagon", amount = 1},
      {type = "item", name = "laser-turret", amount = 1},
      {type = "item", name = "advanced-circuit", amount = 5},
      {type = "item", name = "steel-plate", amount = 10}
    }
  },
  {
    name = "lab-wagon", color = {r=0.6, g=0.2, b=0.8, a=1}, inv = 20,
    tech = "mobile-research-wagons", craft_time = 12,
    ingredients = {
      {type = "item", name = "cargo-wagon", amount = 1},
      {type = "item", name = "lab", amount = 1},
      {type = "item", name = "advanced-circuit", amount = 5},
      {type = "item", name = "copper-cable", amount = 10}
    }
  },
  {
    name = "refinery-wagon", color = {r=0.3, g=0.3, b=0.3, a=1}, inv = 30,
    tech = "mobile-chemistry-wagons", craft_time = 15,
    ingredients = {
      {type = "item", name = "cargo-wagon", amount = 1},
      {type = "item", name = "oil-refinery", amount = 1},
      {type = "item", name = "pipe", amount = 10},
      {type = "item", name = "steel-plate", amount = 10}
    }
  },
  {
    name = "chemical-wagon", color = {r=0.1, g=0.7, b=0.2, a=1}, inv = 30,
    tech = "mobile-chemistry-wagons", craft_time = 15,
    ingredients = {
      {type = "item", name = "cargo-wagon", amount = 1},
      {type = "item", name = "chemical-plant", amount = 1},
      {type = "item", name = "pipe", amount = 10},
      {type = "item", name = "steel-plate", amount = 10}
    }
  },
  {
    name = "radar-wagon", color = {r=0.1, g=0.6, b=0.7, a=1}, inv = 20,
    tech = "mobile-radar-wagons", craft_time = 8,
    ingredients = {
      {type = "item", name = "cargo-wagon", amount = 1},
      {type = "item", name = "radar", amount = 1},
      {type = "item", name = "electronic-circuit", amount = 10},
      {type = "item", name = "steel-plate", amount = 10}
    }
  },
  {
    name = "mining-wagon", color = {r=0.4, g=0.7, b=0.3, a=1}, inv = 0,
    tech = "mobile-mining-wagon", craft_time = 10,
    ingredients = {
      {type = "item", name = "cargo-wagon", amount = 1},
      {type = "item", name = "electric-mining-drill", amount = 1},
      {type = "item", name = "electronic-circuit", amount = 5},
      {type = "item", name = "steel-plate", amount = 10}
    }
  },
  {
    name = "pumpjack-wagon", color = {r=0.2, g=0.6, b=0.6, a=1}, inv = 0,
    tech = "mobile-pumpjack-wagon", craft_time = 10, is_fluid = true,
    ingredients = {
      {type = "item", name = "fluid-wagon", amount = 1},
      {type = "item", name = "pumpjack", amount = 1},
      {type = "item", name = "pipe", amount = 10},
      {type = "item", name = "steel-plate", amount = 10}
    }
  }
}

for _, w in ipairs(wagons) do
  local layered_icons = wagon_graphics.icons(w.name)
  local base_proto = w.is_fluid and data.raw["item-with-entity-data"]["fluid-wagon"] or base_cargo_item
  local entity_proto = w.is_fluid and data.raw["fluid-wagon"]["fluid-wagon"] or data.raw["cargo-wagon"]["cargo-wagon"]

  local item = table.deepcopy(base_proto)
  item.name = w.name
  item.place_result = w.name
  item.order = "a[train-system]-m[" .. w.name .. "]"
  item.icon = nil
  item.icons = layered_icons

  local entity = table.deepcopy(entity_proto)
  entity.name = w.name
  entity.minable.result = w.name
  if w.is_fluid then
    entity.capacity = w.inv -- Capacity 0 for pumpjack wagon
  else
    entity.inventory_size = w.inv -- Capacity 0 for mining wagon
  end
  entity.color = w.color
  entity.icon = nil
  entity.icons = layered_icons
  wagon_graphics.apply(entity)

  local recipe = {
    type = "recipe",
    name = w.name,
    enabled = false,
    energy_required = w.craft_time,
    ingredients = w.ingredients,
    results = {{type = "item", name = w.name, amount = 1}},
    icons = layered_icons
  }
  data:extend({item, entity, recipe})
end

-- Rebalanced & Structured Technology Definitions
local technologies = {
  {
    type = "technology",
    name = "mobile-logistics-wagons",
    icons = wagon_graphics.icons("tender-wagon"),
    effects = {{type = "unlock-recipe", recipe = "tender-wagon"}},
    prerequisites = {"railway"},
    unit = {count = 100, ingredients = {{"automation-science-pack", 1}, {"logistic-science-pack", 1}}, time = 30}
  },
  {
    type = "technology",
    name = "mobile-burner-smelting-wagons",
    icons = wagon_graphics.icons("burner-wagon"),
    effects = {{type = "unlock-recipe", recipe = "burner-wagon"}},
    prerequisites = {"railway", "advanced-material-processing"},
    unit = {count = 100, ingredients = {{"automation-science-pack", 1}, {"logistic-science-pack", 1}}, time = 30}
  },
  {
    type = "technology",
    name = "mobile-power-wagons",
    icons = wagon_graphics.icons("power-plant-wagon"),
    effects = {{type = "unlock-recipe", recipe = "power-plant-wagon"}},
    prerequisites = {"railway", "electric-energy-distribution-1"},
    unit = {count = 100, ingredients = {{"automation-science-pack", 1}, {"logistic-science-pack", 1}}, time = 30}
  },
  {
    type = "technology",
    name = "mobile-radar-wagons",
    icons = wagon_graphics.icons("radar-wagon"),
    effects = {{type = "unlock-recipe", recipe = "radar-wagon"}},
    prerequisites = {"railway"},
    unit = {count = 100, ingredients = {{"automation-science-pack", 1}, {"logistic-science-pack", 1}}, time = 30}
  },
  {
    type = "technology",
    name = "mobile-mining-wagon",
    icons = wagon_graphics.icons("mining-wagon"),
    effects = {{type = "unlock-recipe", recipe = "mining-wagon"}},
    prerequisites = {"railway"},
    unit = {count = 150, ingredients = {{"automation-science-pack", 1}, {"logistic-science-pack", 1}}, time = 30}
  },
  {
    type = "technology",
    name = "mobile-defense-wagons",
    icons = wagon_graphics.icons("defense-wagon"),
    effects = {{type = "unlock-recipe", recipe = "defense-wagon"}},
    prerequisites = {"railway", "laser"},
    unit = {count = 150, ingredients = {{"automation-science-pack", 1}, {"logistic-science-pack", 1}, {"military-science-pack", 1}}, time = 30}
  },
  {
    type = "technology",
    name = "mobile-electric-smelting-wagons",
    icons = wagon_graphics.icons("furnace-wagon"),
    effects = {{type = "unlock-recipe", recipe = "furnace-wagon"}},
    prerequisites = {"mobile-burner-smelting-wagons", "advanced-material-processing-2"},
    unit = {count = 200, ingredients = {{"automation-science-pack", 1}, {"logistic-science-pack", 1}, {"chemical-science-pack", 1}}, time = 30}
  },
  {
    type = "technology",
    name = "mobile-chemistry-wagons",
    icons = wagon_graphics.icons("refinery-wagon"),
    effects = {
      {type = "unlock-recipe", recipe = "refinery-wagon"},
      {type = "unlock-recipe", recipe = "chemical-wagon"}
    },
    prerequisites = {"railway", "oil-processing"},
    unit = {count = 200, ingredients = {{"automation-science-pack", 1}, {"logistic-science-pack", 1}, {"chemical-science-pack", 1}}, time = 30}
  },
  {
    type = "technology",
    name = "mobile-pumpjack-wagon",
    icons = wagon_graphics.icons("pumpjack-wagon"),
    effects = {{type = "unlock-recipe", recipe = "pumpjack-wagon"}},
    prerequisites = {"mobile-mining-wagon", "oil-processing"},
    unit = {count = 200, ingredients = {{"automation-science-pack", 1}, {"logistic-science-pack", 1}, {"chemical-science-pack", 1}}, time = 30}
  },
  {
    type = "technology",
    name = "mobile-research-wagons",
    icons = wagon_graphics.icons("lab-wagon"),
    effects = {{type = "unlock-recipe", recipe = "lab-wagon"}},
    prerequisites = {"railway", "chemical-science-pack"},
    unit = {count = 200, ingredients = {{"automation-science-pack", 1}, {"logistic-science-pack", 1}, {"chemical-science-pack", 1}}, time = 30}
  },
  {
    type = "technology",
    name = "mobile-assembly-wagons",
    icons = wagon_graphics.icons("assembler-wagon"),
    effects = {{type = "unlock-recipe", recipe = "assembler-wagon"}},
    prerequisites = {"railway", "automation-3"},
    unit = {count = 250, ingredients = {{"automation-science-pack", 1}, {"logistic-science-pack", 1}, {"chemical-science-pack", 1}, {"production-science-pack", 1}}, time = 45}
  }
}

data:extend(technologies)

-- Empty sprite helpers
local empty_4way = {
  north = util.empty_sprite(),
  east = util.empty_sprite(),
  south = util.empty_sprite(),
  west = util.empty_sprite()
}

local empty_single_sprite = {
  filename = "__core__/graphics/empty.png",
  priority = "extra-high",
  width = 1,
  height = 1,
  direction_count = 1
}

-- Strip graphics, set selection box to 2x2, clean pipe visuals & fluid connections
local function make_machine_slave(base_type, base_prototype_name, slave_name, master_name)
  local slave = table.deepcopy(data.raw[base_type][base_prototype_name])
  slave.name = slave_name
  if master_name then slave.localised_name = {"entity-name." .. master_name} end
  slave.flags = {"not-on-map", "placeable-off-grid", "not-blueprintable", "not-deconstructable"}
  slave.collision_mask = {layers = {}}
  slave.selection_box = {{-1.0, -1.0}, {1.0, 1.0}}
  slave.selectable_in_game = true
  slave.rotatable = true

  slave.minable = nil
  slave.water_reflection = nil
  slave.integration_patch = nil -- marks on the ground, showed next to the wagon

  slave.animation = util.empty_sprite()
  slave.animations = nil
  slave.pictures = empty_4way
  slave.picture = util.empty_sprite()
  slave.idle_animation = util.empty_sprite()

  if base_type == "electric-turret" then
    slave.graphics_set = {
      base_visuals = { animation = util.empty_sprite() }
    }
    slave.folded_animation = util.empty_sprite()
    slave.folding_animation = util.empty_sprite()
    slave.prepared_animation = util.empty_sprite()
    slave.preparing_animation = util.empty_sprite()
    slave.attacking_animation = util.empty_sprite()
    slave.ending_attack_animation = util.empty_sprite()
  elseif base_type == "mining-drill" then
    slave.graphics_set = {
      animation = util.empty_sprite(),
      drilling_sprites = nil,
      working_visualisations = nil
    }
    slave.wet_mining_graphics_set = nil
    slave.radius_visualisation_picture = util.empty_sprite()
  elseif base_type == "lab" then
    slave.on_animation = util.empty_sprite()
    slave.off_animation = util.empty_sprite()
  else
    slave.graphics_set = nil
  end

  local function clean_fb(fb)
    if type(fb) == "table" then
      fb.pipe_covers = nil
      fb.pipe_picture = empty_4way
      if fb.pipe_connections then
        for _, conn in pairs(fb.pipe_connections) do
          conn.hide_connection_info = true
          conn.connector_graphics = nil
        end
      end
    end
  end

  if slave.fluid_boxes then
    for k, fb in pairs(slave.fluid_boxes) do clean_fb(fb) end
  end
  if slave.output_fluid_box then clean_fb(slave.output_fluid_box) end
  if slave.input_fluid_box then clean_fb(slave.input_fluid_box) end

  return slave
end

-- Slaves Registration
local assembler_slave = make_machine_slave("assembling-machine", "assembling-machine-3", "assembler-wagon-slave", "assembler-wagon")
assembler_slave.crafting_speed = 1.25

local furnace_slave = make_machine_slave("assembling-machine", "assembling-machine-3", "furnace-wagon-slave", "furnace-wagon")
furnace_slave.crafting_categories = {"smelting"}
furnace_slave.crafting_speed = 2.0
furnace_slave.energy_source = table.deepcopy(data.raw["furnace"]["electric-furnace"].energy_source)

local burner_slave = make_machine_slave("assembling-machine", "assembling-machine-3", "burner-wagon-slave", "burner-wagon")
burner_slave.crafting_categories = {"smelting"}
burner_slave.crafting_speed = 2.0
burner_slave.energy_source = table.deepcopy(data.raw["furnace"]["steel-furnace"].energy_source)
burner_slave.module_slots = 0
burner_slave.energy_source.smoke = nil -- smoke comes from the chimneys of the wagon
data:extend(wagon_graphics.smelting_effects())

local lab_slave = make_machine_slave("lab", "lab", "lab-wagon-slave", "lab-wagon")
lab_slave.researching_speed = 1.5

local defense_slave = make_machine_slave("electric-turret", "laser-turret", "defense-wagon-slave", "defense-wagon")
defense_wagon.apply_turret(defense_slave)
local defense_slave_elevated = defense_wagon.elevated_turret(defense_slave)

local power_slave = make_machine_slave("burner-generator", "burner-generator", "power-plant-wagon-slave", "power-plant-wagon")
power_slave.burner.smoke = nil -- smoke comes from the chimneys of the wagon
data:extend(wagon_graphics.power_plant_effects())

local refinery_slave = make_machine_slave("assembling-machine", "oil-refinery", "refinery-wagon-slave", "refinery-wagon")
refinery_slave.crafting_categories = {"oil-processing"}

local chemical_slave = make_machine_slave("assembling-machine", "chemical-plant", "chemical-wagon-slave", "chemical-wagon")
chemical_slave.crafting_categories = {"chemistry"}
data:extend(wagon_graphics.fluid_machine_effects())

local tender_slave = make_machine_slave("container", "steel-chest", "tender-wagon-slave", "tender-wagon")

local radar_slave = make_machine_slave("radar", "radar", "radar-wagon-slave", "radar-wagon")
radar_slave.pictures = empty_single_sprite
data:extend({wagon_graphics.radar_dish()})

local mining_slave = make_machine_slave("mining-drill", "electric-mining-drill", "mining-wagon-slave", "mining-wagon")
data:extend(wagon_graphics.mining_ore())
mining_slave.resource_searching_radius = 3.0
mining_slave.vector_to_place_result = {0, 0} -- Direct drop into inventory at drill location

local pumpjack_slave = make_machine_slave("mining-drill", "pumpjack", "pumpjack-wagon-slave", "pumpjack-wagon")
pumpjack_slave.resource_searching_radius = 3.0
pumpjack_slave.vector_to_place_result = {0, 0}

-- Power Pole Slave
local pole_slave = table.deepcopy(data.raw["electric-pole"]["small-electric-pole"])
pole_slave.name = "train-power-pole-slave"
pole_slave.flags = {"not-on-map", "placeable-off-grid", "not-blueprintable", "not-deconstructable"}
pole_slave.collision_mask = {layers = {}}
pole_slave.selection_box = {{-1.0, -1.0}, {1.0, 1.0}}
pole_slave.selectable_in_game = false
pole_slave.rotatable = true
pole_slave.minable = nil
pole_slave.maximum_wire_distance = 15
pole_slave.supply_area_distance = 4
pole_slave.draw_copper_wires = false
pole_slave.draw_circuit_wires = false
pole_slave.pictures = empty_single_sprite
pole_slave.connection_points = {
  { wire = { copper = {0, 0}, red = {0, 0}, green = {0, 0} }, shadow = { copper = {0, 0}, red = {0, 0}, green = {0, 0} } }
}

-- Invisible Combinator Prototype
local combinator_slave = table.deepcopy(data.raw["constant-combinator"]["constant-combinator"])
combinator_slave.name = "train-combinator-slave"
combinator_slave.hidden = true
combinator_slave.flags = {"not-on-map", "placeable-off-grid", "not-blueprintable", "not-deconstructable", "hide-alt-info"}
combinator_slave.collision_mask = {layers = {}}
combinator_slave.selection_box = {{-0.5, -0.5}, {0.5, 0.5}}
combinator_slave.selectable_in_game = false
combinator_slave.rotatable = true
combinator_slave.minable = nil
combinator_slave.sprites = empty_4way
combinator_slave.activity_led_sprites = empty_4way

data:extend({
  assembler_slave, furnace_slave, burner_slave, lab_slave, defense_slave, defense_slave_elevated,
  power_slave, refinery_slave, chemical_slave, tender_slave, radar_slave, 
  mining_slave, pumpjack_slave, pole_slave, combinator_slave
})