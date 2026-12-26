-- One technology for each wagon, after that of its machine
local PACKS = {
  a = "automation-science-pack", l = "logistic-science-pack", c = "chemical-science-pack", p = "production-science-pack", u = "utility-science-pack",
  s = "space-science-pack", m = "metallurgic-science-pack", e = "electromagnetic-science-pack", g = "agricultural-science-pack", k = "cryogenic-science-pack"
}

for wagon, technology in pairs({
  ["foundry-wagon"] = {after = {"foundry", "metallurgic-science-pack"}, count = 300, packs = "alcsm"},
  ["electromagnetic-wagon"] = {after = {"electromagnetic-plant", "electromagnetic-science-pack"}, count = 300, packs = "alcse"},
  ["biochamber-wagon"] = {after = {"biochamber", "agricultural-science-pack"}, count = 300, packs = "alcsg"},
  ["cryogenic-wagon"] = {after = {"cryogenic-plant", "cryogenic-science-pack"}, count = 500, packs = "alcsk"},
  ["biolab-wagon"] = {after = {"biolab"}, count = 500, packs = "alcpusg"},
  ["big-mining-wagon"] = {after = {"big-mining-drill", "metallurgic-science-pack", "mobile-mining-wagon"}, count = 300, packs = "alcsm"},
  ["agricultural-wagon"] = {after = {"agriculture"}, count = 200, packs = "alcs"},
  ["heating-tower-wagon"] = {after = {"heating-tower", "mobile-nuclear-wagons"}, count = 200, packs = "alcs"},
  ["fusion-wagon"] = {after = {"fusion-reactor"}, count = 1000, packs = "alcpusmegk", time = 60},
  ["lightning-wagon"] = {after = {"lightning-collector", "mobile-accumulator-wagons"}, count = 300, packs = "alcse"}
}) do
  local ingredients = {}
  for letter in technology.packs:gmatch(".") do ingredients[#ingredients + 1] = {PACKS[letter], 1} end
  table.insert(technology.after, 1, "railway")
  data:extend({{
    type = "technology",
    name = "mobile-" .. wagon .. "s",
    icons = data.raw.recipe[wagon].icons,
    effects = {{type = "unlock-recipe", recipe = wagon}},
    prerequisites = technology.after,
    unit = {count = technology.count, ingredients = ingredients, time = technology.time or 30}
  }})
end
