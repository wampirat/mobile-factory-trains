-- Own graphics: a rendered machine and its shadow, drawn on top of the vanilla wagon.
-- The sprite sheets and their descriptions are in the graphics mod.
local mod = "__mobile-factory-trains-graphics__"
-- Name of the vanilla wagon underneath
local wagons = {
  ["tender-wagon"] = "cargo-wagon", ["burner-wagon"] = "cargo-wagon", ["furnace-wagon"] = "cargo-wagon", ["assembler-wagon"] = "cargo-wagon",
  ["power-plant-wagon"] = "cargo-wagon", ["defense-wagon"] = "cargo-wagon", ["lab-wagon"] = "cargo-wagon", ["refinery-wagon"] = "cargo-wagon",
  ["chemical-wagon"] = "cargo-wagon", ["radar-wagon"] = "cargo-wagon", ["mining-wagon"] = "cargo-wagon", ["pumpjack-wagon"] = "fluid-wagon"
}

local graphics = {wagons = wagons}

-- Icon layers: the vanilla wagon with the machine on top
function graphics.icons(name)
  return {
    {icon = "__base__/graphics/icons/" .. wagons[name] .. ".png", icon_size = 64, scale = 0.5, shift = {0, 4}},
    {icon = mod .. "/graphics/icons/" .. name .. "-machine.png", icon_size = 64, scale = 0.36, shift = {0, -5}}
  }
end

local function layer(name, sprite, extra)
  local result = {
    priority = "very-low",
    dice = 4,
    allow_low_quality_rotation = true,
    back_equals_front = true,
    direction_count = 128,
    usage = "train",
    width = sprite.width,
    height = sprite.height,
    line_length = sprite.line_length,
    lines_per_file = sprite.lines_per_file,
    scale = sprite.scale,
    shift = sprite.shift,
    filenames = {}
  }
  for i, file in ipairs(sprite.files) do
    result.filenames[i] = mod .. "/graphics/entity/" .. name .. "/" .. file
  end
  for key, value in pairs(extra or {}) do result[key] = value end
  return result
end

function graphics.apply(entity)
  local sprites = require(mod .. ".graphics.entity." .. entity.name .. ".sprite")
  local layers = entity.pictures.rotated.layers
  table.insert(layers, layer(entity.name, sprites.body))
  table.insert(layers, layer(entity.name, sprites.shadow, {draw_as_shadow = true}))
  -- On ramps the game draws other pictures: 40 slopes pointing north, then 40 pointing east
  local sloped = entity.pictures.sloped
  if sloped and sprites.slope then
    local extra = {direction_count = 80, back_equals_front = false, allow_low_quality_rotation = false}
    table.insert(sloped.layers, layer(entity.name, sprites.slope, extra))
    extra.draw_as_shadow = true
    table.insert(sloped.layers, layer(entity.name, sprites.slope_shadow, extra))
  end
  -- The opening doors are the wagon's roof and would be drawn over the machine
  entity.horizontal_doors = nil
  entity.vertical_doors = nil

  -- The moving part, drawn over the wagon by control.lua. The sheet covers half a turn, because front equals back,
  -- unless it gives its own number of directions
  if sprites.motion then
    local motion = layer(entity.name, sprites.motion, {
      type = "rotated-animation",
      name = entity.name .. "-motion",
      direction_count = sprites.motion.direction_count or 256,
      frame_count = sprites.motion.frame_count or #sprites.motion.files * sprites.motion.line_length * sprites.motion.lines_per_file / 128
    })
    motion.back_equals_front = nil
    motion.allow_low_quality_rotation = nil
    motion.dice = nil
    if not sprites.motion.direction_count then
      for i = 1, #sprites.motion.files do table.insert(motion.filenames, motion.filenames[i]) end
    end
    data:extend({motion})
  end

  -- White light layers, tinted by lab-lights.lua. The sheets cover half a turn, because front equals back
  for i, sprite in ipairs(sprites.lights or {}) do
    local light = layer(entity.name, sprite, {
      type = "rotated-animation",
      name = entity.name .. "-light-" .. i,
      direction_count = 256,
      frame_count = 1,
      blend_mode = "additive",
      draw_as_glow = true
    })
    light.back_equals_front = nil
    light.allow_low_quality_rotation = nil
    light.dice = nil
    for k = 1, #sprite.files do light.filenames[#sprite.files + k] = light.filenames[k] end
    data:extend({light})
  end
end

-- The dish of the radar wagon: a plain animation of one full turn, drawn over the wagon by control.lua.
-- It is the same for every direction of the wagon, because the dish turns on its own.
function graphics.radar_dish()
  local sprites = require(mod .. ".graphics.entity.radar-wagon.dish")
  local layers = {}
  for i, sprite in ipairs{sprites.dish, sprites.shadow} do
    layers[i] = {
      filename = mod .. "/graphics/entity/radar-wagon/" .. sprite.file,
      priority = "low",
      width = sprite.width,
      height = sprite.height,
      scale = sprite.scale,
      shift = sprite.shift,
      frame_count = 64,
      line_length = 8,
      draw_as_shadow = i == 2
    }
  end
  return {type = "animation", name = "radar-wagon-dish", layers = layers}
end

-- Ore, glow and smoke of the two smelting wagons, used by smelting-fx.lua. The sheets cover half a turn, because front equals back
function graphics.smelting_effects()
  local result = {}
  for _, name in pairs{"furnace-wagon", "burner-wagon"} do
    local sprites = require(mod .. ".graphics.entity." .. name .. ".sprite")
    local effects = {
      ore = {frame_count = 1},
      pour = {frame_count = 6},
      fire = {frame_count = 16, draw_as_glow = true},
      light = {frame_count = 1, draw_as_glow = true, blend_mode = "additive"}
    }
    for key, extra in pairs(effects) do
      extra.type, extra.name, extra.direction_count = "rotated-animation", name .. "-" .. key, 256
      local animation = layer(name, sprites[key], extra)
      animation.back_equals_front = nil
      animation.allow_low_quality_rotation = nil
      animation.dice = nil
      for i = 1, #sprites[key].files do table.insert(animation.filenames, animation.filenames[i]) end
      result[#result + 1] = animation
    end
  end
  -- The smoke of the steel furnace, from the chimneys instead of from the hidden machine
  local smoke = table.deepcopy(data.raw["trivial-smoke"]["smoke"])
  smoke.name = "burner-wagon-smoke"
  result[#result + 1] = smoke
  return result
end

-- Ore in the bins and on the conveyors of the mining wagon, used by mining-ore-fx.lua. Each sheet shows one of the two ends, for a full turn
function graphics.mining_ore()
  local result = {}
  local sprites = require(mod .. ".graphics.entity.mining-wagon.sprite")
  for _, key in pairs{"ore", "ore2", "belt", "belt2"} do
    local animation = layer("mining-wagon", sprites[key], {
      type = "rotated-animation", name = "mining-wagon-" .. key, direction_count = 128, frame_count = 8
    })
    animation.back_equals_front = nil
    animation.allow_low_quality_rotation = nil
    animation.dice = nil
    result[#result + 1] = animation
  end
  return result
end

-- Fluid and smoke of the refinery and chemical wagons, used by fluid-machine-fx.lua. The sheets cover half a turn, because front equals back
function graphics.fluid_machine_effects()
  -- Smoke of the standalone buildings, straight from the base game, moved so that its foot is at the target
  local base = "__base__/graphics/entity/"
  local result = {
    {
      type = "animation", name = "chemical-wagon-smoke-outer", filename = base .. "chemical-plant/chemical-plant-smoke-outer.png",
      frame_count = 47, line_length = 16, width = 90, height = 188, shift = util.by_pixel(-2, -40), scale = 0.5
    },
    {
      type = "animation", name = "chemical-wagon-smoke-inner", filename = base .. "chemical-plant/chemical-plant-smoke-inner.png",
      frame_count = 47, line_length = 16, width = 40, height = 84, shift = util.by_pixel(0, -14), scale = 0.5
    },
    util.sprite_load(base .. "oil-refinery/oil-refinery-fire-smoke", {
      type = "animation", name = "refinery-wagon-smoke", scale = 0.5, frame_count = 20
    }),
    util.sprite_load(base .. "oil-refinery/oil-refinery-fire-light", {
      type = "animation", name = "refinery-wagon-flame", scale = 0.5, frame_count = 20, blend_mode = "additive", draw_as_glow = true
    })
  }
  for _, name in pairs{"refinery-wagon", "chemical-wagon"} do
    local sprites = require(mod .. ".graphics.entity." .. name .. ".sprite")
    for key, frames in pairs{fluid = 12, foam = 12, vat = 1} do
      if sprites[key] then
        local animation = layer(name, sprites[key], {
          type = "rotated-animation", name = name .. "-" .. key, direction_count = 256, frame_count = frames
        })
        animation.back_equals_front = nil
        animation.allow_low_quality_rotation = nil
        animation.dice = nil
        for i = 1, #sprites[key].files do table.insert(animation.filenames, animation.filenames[i]) end
        result[#result + 1] = animation
      end
    end
  end
  return result
end

-- Sparks and smoke of the power plant wagon, used by power-plant-fx.lua
function graphics.power_plant_effects()
  local name = "power-plant-wagon"
  local sprite = require(mod .. ".graphics.entity." .. name .. ".sprite").sparks
  -- Frame 7 is empty: bursts of sparks with pauses between them
  local sparks = layer(name, sprite, {
    type = "rotated-animation", name = name .. "-sparks", direction_count = 128, frame_count = 7, draw_as_glow = true,
    frame_sequence = {
      1, 2, 1, 7, 7, 7, 7, 7, 3, 4, 7, 7, 7, 7, 7, 7, 7, 5, 6, 2, 7, 7, 7, 7, 7, 4, 3, 4, 7, 7, 7, 7, 7, 7, 7, 7, 6, 1, 7, 7
    }
  })
  sparks.back_equals_front = nil
  sparks.allow_low_quality_rotation = nil
  sparks.dice = nil
  sparks.filenames[2] = sparks.filenames[1]

  local smoke = table.deepcopy(data.raw["trivial-smoke"]["train-smoke"])
  smoke.name = name .. "-smoke"
  smoke.color = {r = 0.22, g = 0.21, b = 0.2, a = 0.35}
  smoke.start_scale, smoke.end_scale = 0.2, 0.9
  return {sparks, smoke}
end

return graphics
