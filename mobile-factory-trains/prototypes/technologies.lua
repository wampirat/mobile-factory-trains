local RED_GREEN = {{"automation-science-pack", 1}, {"logistic-science-pack", 1}}
local MILITARY = {{"automation-science-pack", 1}, {"logistic-science-pack", 1}, {"military-science-pack", 1}}
local BLUE = {{"automation-science-pack", 1}, {"logistic-science-pack", 1}, {"chemical-science-pack", 1}}
local PURPLE = {{"automation-science-pack", 1}, {"logistic-science-pack", 1}, {"chemical-science-pack", 1}, {"production-science-pack", 1}}

-- The first wagon gives the technology its icon
local technologies = {
  {name = "mobile-logistics-wagons", wagons = {"tender-wagon"}, after = {"railway"}, count = 100, packs = RED_GREEN},
  {name = "mobile-burner-smelting-wagons", wagons = {"burner-wagon"}, after = {"railway", "advanced-material-processing"}, count = 100, packs = RED_GREEN},
  {name = "mobile-power-wagons", wagons = {"power-plant-wagon"}, after = {"railway", "electric-energy-distribution-1"}, count = 100, packs = RED_GREEN},
  {name = "mobile-nuclear-wagons", wagons = {"reactor-wagon"}, after = {"mobile-power-wagons", "nuclear-power"}, count = 400, packs = BLUE},
  {name = "mobile-centrifuge-wagons", wagons = {"centrifuge-wagon"}, after = {"railway", "uranium-processing"}, count = 200, packs = BLUE},
  {name = "mobile-beacon-wagons", wagons = {"beacon-wagon"}, after = {"railway", "effect-transmission"}, count = 200, packs = PURPLE},
  {name = "mobile-accumulator-wagons", wagons = {"accumulator-wagon"}, after = {"mobile-power-wagons", "electric-energy-accumulators"}, count = 150, packs = RED_GREEN},
  {name = "mobile-robotics-wagons", wagons = {"roboport-wagon"}, after = {"railway", "construction-robotics"}, count = 200, packs = BLUE},
  {name = "mobile-radar-wagons", wagons = {"radar-wagon"}, after = {"railway"}, count = 100, packs = RED_GREEN},
  {name = "mobile-mining-wagon", wagons = {"mining-wagon"}, after = {"railway"}, count = 150, packs = RED_GREEN},
  {name = "mobile-defense-wagons", wagons = {"defense-wagon"}, after = {"railway", "laser"}, count = 150, packs = MILITARY},
  {name = "mobile-electric-smelting-wagons", wagons = {"furnace-wagon"}, after = {"mobile-burner-smelting-wagons", "advanced-material-processing-2"}, count = 200, packs = BLUE},
  {name = "mobile-chemistry-wagons", wagons = {"refinery-wagon", "chemical-wagon"}, after = {"railway", "oil-processing"}, count = 200, packs = BLUE},
  {name = "mobile-pumpjack-wagon", wagons = {"pumpjack-wagon"}, after = {"mobile-mining-wagon", "oil-processing"}, count = 200, packs = BLUE},
  {name = "mobile-research-wagons", wagons = {"lab-wagon"}, after = {"railway", "chemical-science-pack"}, count = 200, packs = BLUE},
  {name = "mobile-basic-assembly-wagons", wagons = {"assembler-wagon-1"}, after = {"railway", "automation"}, count = 75, packs = RED_GREEN},
  {name = "mobile-improved-assembly-wagons", wagons = {"assembler-wagon-2"}, after = {"mobile-basic-assembly-wagons", "automation-2"}, count = 150, packs = RED_GREEN},
  {name = "mobile-assembly-wagons", wagons = {"assembler-wagon"}, after = {"mobile-improved-assembly-wagons", "automation-3"}, count = 250, packs = PURPLE, time = 45}
}

for _, technology in pairs(technologies) do
  local effects = {}
  for i, wagon in ipairs(technology.wagons) do effects[i] = {type = "unlock-recipe", recipe = wagon} end
  data:extend({{
    type = "technology",
    name = technology.name,
    icons = data.raw.recipe[technology.wagons[1]].icons,
    effects = effects,
    prerequisites = technology.after,
    unit = {count = technology.count, ingredients = technology.packs, time = technology.time or 30}
  }})
end
