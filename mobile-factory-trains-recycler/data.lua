local add_wagon = require("__mobile-factory-trains__.prototypes.add-wagon")
local hidden = require("__mobile-factory-trains__.prototypes.hidden")
local sprites = require("__mobile-factory-trains__.prototypes.sprites")

local WAGON, GRAPHICS = "recycler-wagon", "__mobile-factory-trains-recycler-graphics__"
local pictures = require(GRAPHICS .. ".graphics.entity.recycler-wagon.sprite")

-- The smoke of the chimneys, see scripts/recycler-wagon.lua
local smoke = table.deepcopy(data.raw["trivial-smoke"]["smoke"])
smoke.name = WAGON .. "-smoke"
smoke.color = {r = 0.35, g = 0.36, b = 0.3, a = 0.35}
smoke.start_scale, smoke.end_scale = 0.25, 0.9

add_wagon({
  name = WAGON, base = "cargo-wagon", icon = "recycler", menu = {"production", "j"}, color = {0.35, 0.5, 0.15}, craft_time = 15,
  slots = 30, graphics = GRAPHICS,
  preview = {cargo = {["advanced-circuit"] = 50}},
  ingredients = {
    {type = "item", name = "cargo-wagon", amount = 1},
    {type = "item", name = "recycler", amount = 1},
    {type = "item", name = "advanced-circuit", amount = 5},
    {type = "item", name = "steel-plate", amount = 10}
  },
  -- As wide as the other machines: the recycler is so narrow that the hidden beacons of a beacon wagon would miss it
  machines = {hidden.machine("furnace", "recycler", WAGON, {collision_box = {{-1.2, -1.2}, {1.2, 1.2}}})},
  effects = {
    -- Carriages and rollers of the press, the jaw of one end, and the lights of one end
    sprites.part(WAGON, "works", pictures.works, 16, nil, nil, GRAPHICS),
    -- The jaw stays closed for a while, opens, waits and shuts quickly
    sprites.part(WAGON, "jaw", pictures.jaw, 8, {frame_sequence = {
      1, 1, 1, 1, 1, 1, 1, 1, 2, 3, 4, 5, 6, 7, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 8, 7, 5, 3, 1, 1, 1
    }}, 128, GRAPHICS),
    sprites.part(WAGON, "glow", pictures.glow, 1, {draw_as_glow = true, blend_mode = "additive"}, 128, GRAPHICS),
    smoke
  }
})
data:extend(sprites.ramp_parts({WAGON}, GRAPHICS))

data:extend({
  {
    type = "technology",
    name = "mobile-recycling-wagons",
    icons = data.raw.recipe[WAGON].icons,
    effects = {{type = "unlock-recipe", recipe = WAGON}},
    prerequisites = {"railway", "recycling"},
    unit = {
      count = 300, time = 30,
      ingredients = {{"automation-science-pack", 1}, {"logistic-science-pack", 1}, {"chemical-science-pack", 1}}
    }
  },
  -- Tells the script of the main mod about the wagon, see its scripts/wagon-types.lua
  {
    type = "mod-data", name = WAGON, data_type = "mobile-factory-trains-wagon",
    data = {wagon = WAGON, module = "__mobile-factory-trains-recycler__.scripts.recycler-wagon", frost = GRAPHICS}
  }
})
