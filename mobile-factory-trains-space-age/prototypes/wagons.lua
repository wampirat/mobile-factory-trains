-- All wagons of this mod, for prototypes/add-wagon.lua of the main mod. The fields are described in its prototypes/wagons.lua.
-- What the script does with a wagon is in scripts/<wagon>.lua, and its technology in technologies.lua.
local hidden = require("__mobile-factory-trains__.prototypes.hidden")

-- Trains cannot be built in space. On a planet, a wagon can be built where its machine could
local GRAVITY = {property = "gravity", min = 1}
local function only_where(condition) return {surface_conditions = {GRAVITY, condition}} end

-- A machine that does not freeze on Aquilo, because a train has no heat pipes, and that no pipe beside the track can connect to
local function machine(kind, source, wagon, changes)
  local result = hidden.machine(kind, source, wagon, changes)
  result.heating_energy = nil
  local sound = result.working_sound
  if sound then
    -- Those that go with the animation of the building. Of several main sounds the loop stays
    sound.sound_accents = nil
    for _, main in pairs(sound.main_sounds or {}) do
      if type(main) == "table" and table.concat(main.play_for_working_visualisations or {}):find("rotation") then
        main.play_for_working_visualisations = nil
        sound.main_sounds = {main}
        break
      end
    end
  end
  for _, fluid_box in pairs(result.fluid_boxes or {}) do
    fluid_box.pipe_connections = {}
    fluid_box.enable_working_visualisations = nil -- pipes of the building
  end
  return result
end

local function item(name, amount) return {type = "item", name = name, amount = amount} end

-- The crane that the game draws stands on the mast of the wagon, not on the building
local function agricultural_tower(wagon)
  local result = machine("agricultural-tower", "agricultural-tower", wagon)
  result.crane.origin = {0, 0, 2.9}
  return result
end

-- The same for a wagon that drives, see scripts/tower.lua of the main mod. The script moves its crane and gives it energy,
-- which is never enough for a plant
local function travelling(tower)
  local result = table.deepcopy(tower)
  result.name = tower.name .. "-travelling"
  result.hidden = true
  result.energy_source = {
    type = "electric", usage_priority = "secondary-input", buffer_capacity = "1MJ", input_flow_limit = "0W", drain = "0W",
    render_no_power_icon = false, render_no_network_icon = false
  }
  result.energy_usage, result.crane_energy_usage = "1TJ", "1W"
  result.crane.speed = {
    arm = {turn_rate = 0.5, extension_speed = 10},
    grappler = {vertical_turn_rate = 0.5, horizontal_turn_rate = 0.5, extension_speed = 10, allow_transpolar_movement = true}
  }
  for _, sound in pairs({"arm_extending", "central_orienting", "grappler_extending", "grappler_orienting"}) do result[sound .. "_sound"] = nil end
  return result
end

local TOWER = agricultural_tower("agricultural-wagon")

-- A generator that burns fuel, with the power of the machines in the wagon's recipe
local function generator(wagon, power, category, effectivity, slots)
  return machine("burner-generator", "burner-generator", wagon, {
    max_power_output = power,
    burner = {type = "burner", fuel_categories = {category}, effectivity = effectivity, fuel_inventory_size = slots}
  })
end

return {
  {
    name = "foundry-wagon", base = "cargo-wagon", icon = "foundry", menu = {"production", "c"}, color = {0.75, 0.35, 0.1}, craft_time = 20,
    preview = {recipe = "casting-iron", fluids = {["molten-iron"] = 1000}},
    slots = 30,
    ingredients = {item("cargo-wagon", 1), item("foundry", 1), item("tungsten-plate", 10), item("pipe", 10)},
    machines = {machine("assembling-machine", "foundry", "foundry-wagon")}
  },
  {
    name = "electromagnetic-wagon", base = "cargo-wagon", icon = "electromagnetic-plant", menu = {"production", "g"}, color = {0.45, 0.35, 0.65}, craft_time = 20,
    preview = {recipe = "electronic-circuit", items = {["iron-plate"] = 50, ["copper-cable"] = 150}},
    slots = 30,
    ingredients = {item("cargo-wagon", 1), item("electromagnetic-plant", 1), item("holmium-plate", 10), item("copper-cable", 20)},
    machines = {machine("assembling-machine", "electromagnetic-plant", "electromagnetic-wagon")}
  },
  {
    name = "biochamber-wagon", base = "cargo-wagon", icon = "biochamber", menu = {"production", "h"}, color = {0.45, 0.6, 0.2}, craft_time = 20,
    preview = {recipe = "bioflux", items = {nutrients = 20, ["yumako-mash"] = 60, jelly = 48}},
    slots = 30,
    ingredients = {item("cargo-wagon", 1), item("biochamber", 1), item("pipe", 10), item("steel-plate", 10)},
    machines = {machine("assembling-machine", "biochamber", "biochamber-wagon")}
  },
  {
    name = "cryogenic-wagon", base = "cargo-wagon", icon = "cryogenic-plant", menu = {"production", "i"}, color = {0.35, 0.6, 0.75}, craft_time = 20,
    preview = {recipe = "fluoroketone-cooling", fluids = {["fluoroketone-hot"] = 200}},
    slots = 30,
    ingredients = {item("cargo-wagon", 1), item("cryogenic-plant", 1), item("lithium-plate", 10), item("pipe", 10)},
    machines = {machine("assembling-machine", "cryogenic-plant", "cryogenic-wagon")}
  },
  {
    name = "biolab-wagon", base = "cargo-wagon", icon = "biolab", menu = {"support", "b"}, color = {0.65, 0.35, 0.55}, craft_time = 20,
    preview = {research = true},
    slots = 20, fields = only_where({property = "pressure", min = 1000, max = 1000}), -- Nauvis
    ingredients = {item("cargo-wagon", 1), item("biolab", 1), item("processing-unit", 5), item("steel-plate", 10)},
    machines = {machine("lab", "biolab", "biolab-wagon")}
  },
  {
    name = "big-mining-wagon", base = "cargo-wagon", icon = "big-mining-drill", menu = {"resources", "b"}, color = {0.6, 0.5, 0.25}, craft_time = 20,
    preview = {zoom = 1.2, resource = "tungsten-ore", cargo = {["tungsten-ore"] = 200}},
    slots = 10, -- more kinds of ore than under a mining wagon, because it reaches farther
    ingredients = {item("cargo-wagon", 1), item("big-mining-drill", 1), item("tungsten-carbide", 10), item("steel-plate", 10)},
    machines = {machine("mining-drill", "big-mining-drill", "big-mining-wagon", {
      vector_to_place_result = {0, 0},
      radius_visualisation_picture = data.raw["mining-drill"]["big-mining-drill"].radius_visualisation_picture
    })}
  },
  {
    name = "agricultural-wagon", base = "cargo-wagon", icon = "agricultural-tower", menu = {"resources", "d"}, color = {0.3, 0.55, 0.3}, craft_time = 15,
    preview = {zoom = 0.8, plant = "tree-plant", items = {["tree-seed"] = 10}},
    slots = 30, fields = only_where({property = "pressure", min = 1000, max = 2000}),
    ingredients = {item("cargo-wagon", 1), item("agricultural-tower", 1), item("electronic-circuit", 10), item("steel-plate", 10)},
    machines = {TOWER, travelling(TOWER)}
  },
  {
    -- The output of one heat exchanger with its two turbines, like the reactor wagon. The water stays in the wagon
    name = "heating-tower-wagon", base = "cargo-wagon", icon = "heating-tower", menu = {"power", "c"}, color = {0.55, 0.3, 0.2}, craft_time = 15,
    preview = {items = {coal = 20}, load = "8MW"},
    slots = 20,
    ingredients = {item("cargo-wagon", 1), item("heating-tower", 1), item("heat-exchanger", 1), item("steam-turbine", 2)},
    machines = {generator("heating-tower-wagon", "10MW", "chemical", data.raw.reactor["heating-tower"].energy_source.effectivity, 2)}
  },
  {
    -- As much as one fusion generator. The coolant stays in the wagon
    name = "fusion-wagon", base = "cargo-wagon", icon = "fusion-reactor", menu = {"power", "e"}, color = {0.65, 0.4, 0.75}, craft_time = 30,
    preview = {items = {["fusion-power-cell"] = 2}, load = "40MW"},
    slots = 20,
    ingredients = {item("cargo-wagon", 1), item("fusion-reactor", 1), item("fusion-generator", 1), item("superconductor", 20)},
    machines = {generator("fusion-wagon", "50MW", "fusion", 1, 1)}
  },
  {
    name = "lightning-wagon", base = "cargo-wagon", icon = "lightning-collector", menu = {"power", "g"}, color = {0.3, 0.35, 0.7}, craft_time = 15,
    preview = {planet = "fulgora", zoom = 1.2, lightning = true},
    slots = 0,
    ingredients = {item("cargo-wagon", 1), item("lightning-collector", 1), item("copper-cable", 20), item("steel-plate", 10)},
    machines = {machine("lightning-attractor", "lightning-collector", "lightning-wagon")}
  }
}
