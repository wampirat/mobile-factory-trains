local base_cargo_item = data.raw["item-with-entity-data"]["cargo-wagon"] or data.raw["item"]["cargo-wagon"]

-- Master Cargo Wagons Configuration & Thematic Recipes
local wagons = {
  {
    name = "tender-wagon", color = {r=0.2, g=0.2, b=0.2, a=1}, inv = 40, overlay = "__base__/graphics/icons/coal.png",
    tech = "mobile-logistics-wagons",
    ingredients = {
      {type = "item", name = "cargo-wagon", amount = 1},
      {type = "item", name = "steel-chest", amount = 2},
      {type = "item", name = "inserter", amount = 2},
      {type = "item", name = "steel-plate", amount = 10}
    }
  },
  {
    name = "burner-wagon", color = {r=0.5, g=0.3, b=0.2, a=1}, inv = 30, overlay = "__base__/graphics/icons/steel-furnace.png",
    tech = "mobile-burner-smelting-wagons",
    ingredients = {
      {type = "item", name = "cargo-wagon", amount = 1},
      {type = "item", name = "steel-furnace", amount = 1},
      {type = "item", name = "burner-inserter", amount = 2},
      {type = "item", name = "steel-plate", amount = 10}
    }
  },
  {
    name = "furnace-wagon", color = {r=0.8, g=0.3, b=0.1, a=1}, inv = 30, overlay = "__base__/graphics/icons/electric-furnace.png",
    tech = "mobile-electric-smelting-wagons",
    ingredients = {
      {type = "item", name = "cargo-wagon", amount = 1},
      {type = "item", name = "electric-furnace", amount = 1},
      {type = "item", name = "advanced-circuit", amount = 5},
      {type = "item", name = "copper-cable", amount = 10}
    }
  },
  {
    name = "assembler-wagon", color = {r=0.2, g=0.5, b=0.8, a=1}, inv = 30, overlay = "__base__/graphics/icons/assembling-machine-3.png",
    tech = "mobile-assembly-wagons",
    ingredients = {
      {type = "item", name = "cargo-wagon", amount = 1},
      {type = "item", name = "assembling-machine-3", amount = 1},
      {type = "item", name = "advanced-circuit", amount = 5},
      {type = "item", name = "iron-gear-wheel", amount = 10}
    }
  },
  {
    name = "power-plant-wagon", color = {r=0.9, g=0.8, b=0.2, a=1}, inv = 20, overlay = "__base__/graphics/icons/steam-engine.png",
    tech = "mobile-power-wagons",
    ingredients = {
      {type = "item", name = "cargo-wagon", amount = 1},
      {type = "item", name = "steam-engine", amount = 1},
      {type = "item", name = "boiler", amount = 1},
      {type = "item", name = "copper-cable", amount = 15}
    }
  },
  {
    name = "defense-wagon", color = {r=0.7, g=0.1, b=0.1, a=1}, inv = 20, overlay = "__base__/graphics/icons/laser-turret.png",
    tech = "mobile-defense-wagons",
    ingredients = {
      {type = "item", name = "cargo-wagon", amount = 1},
      {type = "item", name = "laser-turret", amount = 1},
      {type = "item", name = "advanced-circuit", amount = 5},
      {type = "item", name = "steel-plate", amount = 10}
    }
  },
  {
    name = "lab-wagon", color = {r=0.6, g=0.2, b=0.8, a=1}, inv = 20, overlay = "__base__/graphics/icons/lab.png",
    tech = "mobile-research-wagons",
    ingredients = {
      {type = "item", name = "cargo-wagon", amount = 1},
      {type = "item", name = "lab", amount = 1},
      {type = "item", name = "advanced-circuit", amount = 5},
      {type = "item", name = "copper-cable", amount = 10}
    }
  },
  {
    name = "refinery-wagon", color = {r=0.3, g=0.3, b=0.3, a=1}, inv = 30, overlay = "__base__/graphics/icons/oil-refinery.png",
    tech = "mobile-chemistry-wagons",
    ingredients = {
      {type = "item", name = "cargo-wagon", amount = 1},
      {type = "item", name = "oil-refinery", amount = 1},
      {type = "item", name = "pipe", amount = 10},
      {type = "item", name = "steel-plate", amount = 10}
    }
  },
  {
    name = "chemical-wagon", color = {r=0.1, g=0.7, b=0.2, a=1}, inv = 30, overlay = "__base__/graphics/icons/chemical-plant.png",
    tech = "mobile-chemistry-wagons",
    ingredients = {
      {type = "item", name = "cargo-wagon", amount = 1},
      {type = "item", name = "chemical-plant", amount = 1},
      {type = "item", name = "pipe", amount = 10},
      {type = "item", name = "steel-plate", amount = 10}
    }
  },
  {
    name = "radar-wagon", color = {r=0.1, g=0.6, b=0.7, a=1}, inv = 20, overlay = "__base__/graphics/icons/radar.png",
    tech = "mobile-radar-wagons",
    ingredients = {
      {type = "item", name = "cargo-wagon", amount = 1},
      {type = "item", name = "radar", amount = 1},
      {type = "item", name = "electronic-circuit", amount = 10},
      {type = "item", name = "steel-plate", amount = 10}
    }
  }
}

for _, w in ipairs(wagons) do
  local layered_icons = {
    {icon = "__base__/graphics/icons/cargo-wagon.png", icon_size = 64},
    {icon = w.overlay, icon_size = 64, scale = 0.4, shift = {0, -2}}
  }

  local item = table.deepcopy(base_cargo_item)
  item.name = w.name
  item.place_result = w.name
  item.order = "a[train-system]-m[" .. w.name .. "]"
  item.icon = nil
  item.icons = layered_icons

  local entity = table.deepcopy(data.raw["cargo-wagon"]["cargo-wagon"])
  entity.name = w.name
  entity.minable.result = w.name
  entity.inventory_size = w.inv
  entity.color = w.color
  entity.icon = nil
  entity.icons = layered_icons

  local recipe = {
    type = "recipe",
    name = w.name,
    enabled = false,
    ingredients = w.ingredients,
    results = {{type = "item", name = w.name, amount = 1}},
    icons = layered_icons
  }
  data:extend({item, entity, recipe})
end

-- Technologies Registration
local technologies = {
  {
    type = "technology",
    name = "mobile-logistics-wagons",
    icon = "__base__/graphics/icons/cargo-wagon.png",
    icon_size = 64,
    effects = {
      {type = "unlock-recipe", recipe = "tender-wagon"}
    },
    prerequisites = {"railway"},
    unit = {
      count = 100,
      ingredients = {{"automation-science-pack", 1}, {"logistic-science-pack", 1}},
      time = 30
    }
  },
  {
    type = "technology",
    name = "mobile-burner-smelting-wagons",
    icon = "__base__/graphics/icons/steel-furnace.png",
    icon_size = 64,
    effects = {
      {type = "unlock-recipe", recipe = "burner-wagon"}
    },
    prerequisites = {"railway", "advanced-material-processing"},
    unit = {
      count = 150,
      ingredients = {{"automation-science-pack", 1}, {"logistic-science-pack", 1}},
      time = 30
    }
  },
  {
    type = "technology",
    name = "mobile-electric-smelting-wagons",
    icon = "__base__/graphics/icons/electric-furnace.png",
    icon_size = 64,
    effects = {
      {type = "unlock-recipe", recipe = "furnace-wagon"}
    },
    prerequisites = {"mobile-burner-smelting-wagons", "advanced-material-processing-2"},
    unit = {
      count = 200,
      ingredients = {{"automation-science-pack", 1}, {"logistic-science-pack", 1}, {"chemical-science-pack", 1}},
      time = 30
    }
  },
  {
    type = "technology",
    name = "mobile-assembly-wagons",
    icon = "__base__/graphics/icons/assembling-machine-3.png",
    icon_size = 64,
    effects = {
      {type = "unlock-recipe", recipe = "assembler-wagon"}
    },
    prerequisites = {"railway", "automation-3"},
    unit = {
      count = 250,
      ingredients = {{"automation-science-pack", 1}, {"logistic-science-pack", 1}, {"chemical-science-pack", 1}, {"production-science-pack", 1}},
      time = 30
    }
  },
  {
    type = "technology",
    name = "mobile-chemistry-wagons",
    icon = "__base__/graphics/icons/oil-refinery.png",
    icon_size = 64,
    effects = {
      {type = "unlock-recipe", recipe = "refinery-wagon"},
      {type = "unlock-recipe", recipe = "chemical-wagon"}
    },
    prerequisites = {"railway", "oil-processing"},
    unit = {
      count = 200,
      ingredients = {{"automation-science-pack", 1}, {"logistic-science-pack", 1}, {"chemical-science-pack", 1}},
      time = 30
    }
  },
  {
    type = "technology",
    name = "mobile-power-wagons",
    icon = "__base__/graphics/icons/steam-engine.png",
    icon_size = 64,
    effects = {
      {type = "unlock-recipe", recipe = "power-plant-wagon"}
    },
    prerequisites = {"railway", "electric-energy-distribution-1"},
    unit = {
      count = 150,
      ingredients = {{"automation-science-pack", 1}, {"logistic-science-pack", 1}},
      time = 30
    }
  },
  {
    type = "technology",
    name = "mobile-defense-wagons",
    icon = "__base__/graphics/icons/laser-turret.png",
    icon_size = 64,
    effects = {
      {type = "unlock-recipe", recipe = "defense-wagon"}
    },
    prerequisites = {"railway", "laser"},
    unit = {
      count = 200,
      ingredients = {{"automation-science-pack", 1}, {"logistic-science-pack", 1}, {"military-science-pack", 1}},
      time = 30
    }
  },
  {
    type = "technology",
    name = "mobile-research-wagons",
    icon = "__base__/graphics/icons/lab.png",
    icon_size = 64,
    effects = {
      {type = "unlock-recipe", recipe = "lab-wagon"}
    },
    prerequisites = {"railway", "chemical-science-pack"},
    unit = {
      count = 250,
      ingredients = {{"automation-science-pack", 1}, {"logistic-science-pack", 1}, {"chemical-science-pack", 1}},
      time = 30
    }
  },
  {
    type = "technology",
    name = "mobile-radar-wagons",
    icon = "__base__/graphics/icons/radar.png",
    icon_size = 64,
    effects = {
      {type = "unlock-recipe", recipe = "radar-wagon"}
    },
    prerequisites = {"railway", "radar"},
    unit = {
      count = 150,
      ingredients = {{"automation-science-pack", 1}, {"logistic-science-pack", 1}},
      time = 30
    }
  }
}

data:extend(technologies)

-- Strip visuals, set selection box to 2x2, and disable entity rotations
local function make_machine_slave(base_type, base_prototype_name, slave_name, master_name)
  local slave = table.deepcopy(data.raw[base_type][base_prototype_name])
  slave.name = slave_name
  if master_name then
    slave.localised_name = {"entity-name." .. master_name}
  end
  slave.flags = {"not-on-map", "placeable-off-grid", "not-blueprintable", "not-deconstructable"}
  slave.collision_mask = {layers = {}}
  
  -- Set selection box to 2x2, enable selectability, and disable rotation
  slave.selection_box = {{-1.0, -1.0}, {1.0, 1.0}}
  slave.selectable_in_game = true
  slave.rotatable = false

  slave.minable = nil
  slave.water_reflection = nil

  if slave.graphics_set then
    slave.graphics_set.animation = util.empty_sprite()
    slave.graphics_set.working_visualisations = nil
    slave.graphics_set.idle_animation = nil
  end
  if slave.animation then slave.animation = util.empty_sprite() end
  if slave.pictures then slave.pictures = util.empty_sprite() end
  if slave.picture then slave.picture = util.empty_sprite() end
  if slave.working_visualisations then slave.working_visualisations = nil end
  if slave.idle_animation then slave.idle_animation = util.empty_sprite() end

  if slave.fluid_boxes then
    for k, fb in pairs(slave.fluid_boxes) do
      if type(fb) == "table" then
        fb.pipe_covers = nil
        fb.pipe_picture = util.empty_sprite()

        fb.hide_connection_info = true
        if fb.pipe_connections then
          for _, conn in pairs(fb.pipe_connections) do
            conn.hide_connection_info = true
          end
        end
      end
    end
  end

  return slave
end

-- Slaves Registration
local assembler_slave = make_machine_slave("assembling-machine", "assembling-machine-3", "assembler-wagon-slave", "assembler-wagon")
assembler_slave.crafting_speed = 1.25

-- Electric Furnace Wagon
local furnace_slave = make_machine_slave("assembling-machine", "assembling-machine-3", "furnace-wagon-slave", "furnace-wagon")
furnace_slave.crafting_categories = {"smelting"}
furnace_slave.crafting_speed = 2.0
furnace_slave.energy_source = table.deepcopy(data.raw["furnace"]["electric-furnace"].energy_source)

-- Burner Furnace Wagon (no modules allowed)
local burner_slave = make_machine_slave("assembling-machine", "assembling-machine-3", "burner-wagon-slave", "burner-wagon")
burner_slave.crafting_categories = {"smelting"}
burner_slave.crafting_speed = 2.0
burner_slave.energy_source = table.deepcopy(data.raw["furnace"]["steel-furnace"].energy_source)
burner_slave.module_specification = { module_slots = 0 }

local lab_slave = make_machine_slave("lab", "lab", "lab-wagon-slave", "lab-wagon")
lab_slave.researching_speed = 1.5
lab_slave.on_animation = util.empty_sprite()
lab_slave.off_animation = util.empty_sprite()

local defense_slave = make_machine_slave("electric-turret", "laser-turret", "defense-wagon-slave", "defense-wagon")
defense_slave.folded_animation = util.empty_sprite()
defense_slave.folding_animation = util.empty_sprite()
defense_slave.prepared_animation = util.empty_sprite()
defense_slave.preparing_animation = util.empty_sprite()
defense_slave.attacking_animation = util.empty_sprite()

local power_slave = make_machine_slave("burner-generator", "burner-generator", "power-plant-wagon-slave", "power-plant-wagon")
power_slave.animation = util.empty_sprite()

local refinery_slave = make_machine_slave("assembling-machine", "oil-refinery", "refinery-wagon-slave", "refinery-wagon")
refinery_slave.crafting_categories = {"oil-processing"}

local chemical_slave = make_machine_slave("assembling-machine", "chemical-plant", "chemical-wagon-slave", "chemical-wagon")
chemical_slave.crafting_categories = {"chemistry"}

local tender_slave = make_machine_slave("container", "steel-chest", "tender-wagon-slave", "tender-wagon")
tender_slave.picture = util.empty_sprite()

local radar_slave = make_machine_slave("radar", "radar", "radar-wagon-slave", "radar-wagon")
radar_slave.pictures = {
  filename = "__core__/graphics/empty.png",
  priority = "extra-high",
  width = 1,
  height = 1,
  direction_count = 1
}
radar_slave.integration_patch = nil

-- Power Pole Slave
local pole_slave = table.deepcopy(data.raw["electric-pole"]["small-electric-pole"])
pole_slave.name = "train-power-pole-slave"
pole_slave.flags = {"not-on-map", "placeable-off-grid", "not-blueprintable", "not-deconstructable"}
pole_slave.collision_mask = {layers = {}}
pole_slave.selection_box = {{-1.0, -1.0}, {1.0, 1.0}}
pole_slave.selectable_in_game = false
pole_slave.rotatable = false
pole_slave.minable = nil
pole_slave.maximum_wire_distance = 15
pole_slave.supply_area_distance = 4
pole_slave.draw_copper_wires = false
pole_slave.draw_circuit_wires = false

pole_slave.pictures = {
  filename = "__core__/graphics/empty.png",
  priority = "extra-high",
  width = 1,
  height = 1,
  direction_count = 1
}

pole_slave.connection_points = {
  {
    wire = { copper = {0, 0}, red = {0, 0}, green = {0, 0} },
    shadow = { copper = {0, 0}, red = {0, 0}, green = {0, 0} }
  }
}

pole_slave.radius_visualisation_picture = util.empty_sprite()
pole_slave.water_reflection = nil

-- Invisible Combinator Prototype
local combinator_slave = table.deepcopy(data.raw["constant-combinator"]["constant-combinator"])
combinator_slave.name = "train-combinator-slave"
combinator_slave.hidden = true
combinator_slave.flags = {"not-on-map", "placeable-off-grid", "not-blueprintable", "not-deconstructable", "hide-alt-info"}
combinator_slave.collision_mask = {layers = {}}
combinator_slave.selection_box = {{-0.5, -0.5}, {0.5, 0.5}}
combinator_slave.selectable_in_game = false
combinator_slave.minable = nil

combinator_slave.sprites = {
  north = util.empty_sprite(),
  east = util.empty_sprite(),
  south = util.empty_sprite(),
  west = util.empty_sprite()
}
combinator_slave.activity_led_sprites = {
  north = util.empty_sprite(),
  east = util.empty_sprite(),
  south = util.empty_sprite(),
  west = util.empty_sprite()
}

data:extend({
  assembler_slave, furnace_slave, burner_slave, lab_slave, defense_slave,
  power_slave, refinery_slave, chemical_slave, tender_slave, radar_slave, 
  pole_slave, combinator_slave
})