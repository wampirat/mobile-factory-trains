-- The parts that scripts/effect.lua draws on a wagon: all in its sprite.lua, their pictures for ramps, and smoke
local sprites = require("__mobile-factory-trains__.prototypes.sprites")

-- Pictures one after the other. The ladle stands, tips over, pours for a while and goes back
local LADLE = {
  1, 1, 1, 1, 1, 1, 1, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10, 10,
  9, 8, 7, 6, 5, 4, 3, 2, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1
}
local SEQUENCES = {["foundry-wagon-ladle"] = LADLE, ["foundry-wagon-metal"] = LADLE}

local function smoke(name, color, start_scale, end_scale)
  local result = table.deepcopy(data.raw["trivial-smoke"]["smoke"])
  result.name, result.color, result.start_scale, result.end_scale = name, color, start_scale, end_scale
  return result
end

data:extend({
  smoke("foundry-wagon-smoke", {r = 0.3, g = 0.28, b = 0.26, a = 0.35}, 0.25, 0.9),
  smoke("cryogenic-wagon-mist", {r = 0.75, g = 0.85, b = 0.9, a = 0.22}, 0.25, 0.7),
  smoke("big-mining-wagon-dust", {r = 0.42, g = 0.36, b = 0.28, a = 0.3}, 0.3, 0.8),
  smoke("heating-tower-wagon-smoke", {r = 0.2, g = 0.19, b = 0.19, a = 0.4}, 0.35, 1.1)
})

return function(wagon, graphics)
  local result = {}
  for key, sheet in pairs(require(graphics .. ".graphics.entity." .. wagon .. ".sprite").parts) do
    local extra = sheet.glow and {draw_as_glow = true, blend_mode = "additive"} or {draw_as_glow = sheet.hot}
    extra.frame_sequence = SEQUENCES[wagon .. "-" .. key]
    result[#result + 1] = sprites.part(wagon, key, sheet, sheet.frame_count, extra, sheet.turn and 128 or nil, graphics)
  end
  data:extend(result)
  data:extend(sprites.ramp_parts({wagon}, graphics))
end
