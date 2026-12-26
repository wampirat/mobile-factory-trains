-- Pictures of the wagons: a rendered machine and its shadow, drawn on top of the vanilla wagon, and the parts that the script draws.
-- The sheets and their descriptions (sprite.lua) are in the graphics mod.
local MOD = "__mobile-factory-trains-graphics__"
local BASE = "__base__/graphics/entity/"
local sprites = {}

local function described(wagon, file, mod)
  return require((mod or MOD) .. ".graphics.entity." .. wagon .. "." .. (file or "sprite"))
end

-- Icon layers: the icon that the player knows from the building, with a small wagon in the corner. Together they fill 32 x 32.
-- building = item with that icon. Published add-ons do not name one and get the vanilla wagon with the machine of the wagon on top.
function sprites.icons(wagon, base, mod, building)
  if building then
    local item = data.raw.item[building]
    local icons = item.icons and table.deepcopy(item.icons) or {{icon = item.icon, icon_size = item.icon_size}}
    for _, layer in pairs(icons) do
      local shift = layer.shift or {0, 0}
      layer.scale = (layer.scale or 32 / (layer.icon_size or 64)) * 0.875
      layer.shift = {(shift.x or shift[1]) * 0.875 + 2, (shift.y or shift[2]) * 0.875 - 2}
    end
    icons[#icons + 1] = {icon = "__base__/graphics/icons/" .. base .. ".png", icon_size = 64, scale = 0.28, shift = {-7, 7}, draw_background = true}
    return icons
  end
  return {
    {icon = "__base__/graphics/icons/" .. base .. ".png", icon_size = 64, scale = 0.5, shift = {0, 4}},
    {icon = (mod or MOD) .. "/graphics/icons/" .. wagon .. "-machine.png", icon_size = 64, scale = 0.36, shift = {0, -5}}
  }
end

-- The fields that all sheets have. mod = where the files are, if not in the graphics mod of this one
local function sheet(wagon, sprite, extra, mod)
  local result = {
    priority = "very-low",
    usage = "train",
    width = sprite.width,
    height = sprite.height,
    line_length = sprite.line_length,
    lines_per_file = sprite.lines_per_file,
    scale = sprite.scale,
    shift = sprite.shift,
    filenames = {}
  }
  for i, file in ipairs(sprite.files) do result.filenames[i] = (mod or MOD) .. "/graphics/entity/" .. wagon .. "/" .. file end
  for key, value in pairs(extra or {}) do result[key] = value end
  return result
end

-- A layer of the wagon itself. Front equals back, so 128 pictures are half a turn
local function body_layer(wagon, sprite, extra, mod)
  local result = sheet(wagon, sprite, {dice = 4, direction_count = 128, allow_low_quality_rotation = true, back_equals_front = true}, mod)
  for key, value in pairs(extra or {}) do result[key] = value end
  return result
end

-- An animation named "<wagon>-<key>" that the script draws over the wagon. Most sheets have 128 directions for half a turn,
-- which the game takes as 256 with every file listed twice. For other sheets, turn is their number of directions in a full turn.
local function part(wagon, key, sprite, frames, extra, turn, mod)
  local result = sheet(wagon, sprite, extra, mod)
  result.type, result.name, result.frame_count, result.direction_count = "rotated-animation", wagon .. "-" .. key, frames, turn or 256
  if not turn then
    for i = 1, #sprite.files do table.insert(result.filenames, result.filenames[i]) end
  end
  return result
end

sprites.part = part

-- Wagons whose parts have pictures for ramps, ramp.lua
local WITH_RAMPS = {
  "tender-wagon", "burner-wagon", "furnace-wagon", "assembler-wagon", "power-plant-wagon", "reactor-wagon", "lab-wagon",
  "refinery-wagon", "chemical-wagon", "radar-wagon", "mining-wagon",
  "roboport-wagon", "accumulator-wagon", "centrifuge-wagon", "beacon-wagon"
}

-- The same parts on ramps, "<wagon>-<key>-ramp": the directions are the 80 slopes, for scripts/effects/parts.lua.
-- Copies of the parts for level track, so this comes after them
function sprites.ramp_parts(wagons, mod)
  local result = {}
  for _, wagon in ipairs(wagons or WITH_RAMPS) do
    for key, description in pairs(described(wagon, "ramp", mod)) do
      local copy = part(wagon, key .. "-ramp", description, description.frame_count, {apply_projection = false}, description.direction_count, mod)
      local level = data.raw["rotated-animation"][wagon .. "-" .. key] or {} -- the dish of the radar has no directions
      copy.blend_mode, copy.draw_as_glow, copy.frame_sequence = level.blend_mode, level.draw_as_glow, level.frame_sequence
      table.insert(result, copy)
    end
  end
  return result
end

-- Draws the machine on the wagon, and adds its moving part and lights if it has them.
function sprites.apply(entity, mod)
  local wagon, description = entity.name, described(entity.name, nil, mod)
  local layers = entity.pictures.rotated.layers
  table.insert(layers, body_layer(wagon, description.body, nil, mod))
  table.insert(layers, body_layer(wagon, description.shadow, {draw_as_shadow = true}, mod))
  -- On ramps the game draws other pictures: 40 slopes pointing north, then 40 pointing east
  local sloped = entity.pictures.sloped
  if sloped and description.slope then
    local extra = {direction_count = 80, back_equals_front = false, allow_low_quality_rotation = false}
    table.insert(sloped.layers, body_layer(wagon, description.slope, extra, mod))
    extra.draw_as_shadow = true
    table.insert(sloped.layers, body_layer(wagon, description.slope_shadow, extra, mod))
  end
  -- The opening doors are the wagon's roof and would be drawn over the machine
  entity.horizontal_doors = nil
  entity.vertical_doors = nil

  local motion = description.motion
  if motion then
    local frames = motion.frame_count or #motion.files * motion.line_length * motion.lines_per_file / 128
    data:extend({part(wagon, "motion", motion, frames, nil, motion.direction_count, mod)})
  end
  -- White, tinted by scripts/effects/lab.lua
  for i, light in ipairs(description.lights or {}) do
    data:extend({part(wagon, "light-" .. i, light, 1, {blend_mode = "additive", draw_as_glow = true}, nil, mod)})
  end
end

-- The dish of the radar wagon: one full turn, the same for every direction of the wagon, because the dish turns on its own
function sprites.radar_dish()
  local description = described("radar-wagon", "dish")
  local layers = {}
  for i, sprite in ipairs({description.dish, description.shadow}) do
    layers[i] = {
      filename = MOD .. "/graphics/entity/radar-wagon/" .. sprite.file,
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
  return {{type = "animation", name = "radar-wagon-dish", layers = layers}}
end

-- Ore, glow and smoke of a smelting wagon
function sprites.smelting_effects(wagon)
  local description = described(wagon)
  local result = {
    part(wagon, "ore", description.ore, 1),
    part(wagon, "pour", description.pour, 6),
    part(wagon, "fire", description.fire, 16, {draw_as_glow = true}),
    part(wagon, "light", description.light, 1, {draw_as_glow = true, blend_mode = "additive"})
  }
  if wagon == "burner-wagon" then
    local smoke = table.deepcopy(data.raw["trivial-smoke"]["smoke"])
    smoke.name = "burner-wagon-smoke"
    table.insert(result, smoke)
  end
  return result
end

-- Ore in the bins and on the conveyors of the mining wagon. Each sheet shows one of the two ends, for a full turn
function sprites.mining_effects()
  local description, result = described("mining-wagon"), {}
  for i, key in ipairs({"ore", "ore2", "belt", "belt2"}) do
    result[i] = part("mining-wagon", key, description[key], 8, nil, 128)
  end
  return result
end

-- Fuel in the bins of the tender, frames are fill levels. "side" is one of the two ends, for a full turn, "mid" the middle bin.
-- Glass is drawn over the canisters. Chunks, cubes and glass are grey, tinted by scripts/effects/tender.lua
function sprites.tender_fuel()
  local description, result = described("tender-wagon"), {}
  for _, look in ipairs({"chunks", "cubes", "logs", "cans", "glass"}) do
    table.insert(result, part("tender-wagon", "side-" .. look, description["side_" .. look], description.levels, nil, 128))
    -- 64 pictures for half a turn
    local middle = part("tender-wagon", "mid-" .. look, description["mid_" .. look], description.levels)
    middle.direction_count = 128
    table.insert(result, middle)
  end
  return result
end

-- The smoke of the standalone buildings, moved so that its foot is at the target
function sprites.refinery_effects()
  return {
    part("refinery-wagon", "fluid", described("refinery-wagon").fluid, 12),
    util.sprite_load(BASE .. "oil-refinery/oil-refinery-fire-smoke", {
      type = "animation", name = "refinery-wagon-smoke", scale = 0.5, frame_count = 20
    }),
    util.sprite_load(BASE .. "oil-refinery/oil-refinery-fire-light", {
      type = "animation", name = "refinery-wagon-flame", scale = 0.5, frame_count = 20, blend_mode = "additive", draw_as_glow = true
    })
  }
end

function sprites.chemical_effects()
  local description = described("chemical-wagon")
  return {
    part("chemical-wagon", "fluid", description.fluid, 12),
    part("chemical-wagon", "foam", description.foam, 12),
    part("chemical-wagon", "vat", description.vat, 1),
    {
      type = "animation", name = "chemical-wagon-smoke-outer", filename = BASE .. "chemical-plant/chemical-plant-smoke-outer.png",
      frame_count = 47, line_length = 16, width = 90, height = 188, shift = util.by_pixel(-2, -40), scale = 0.5
    },
    {
      type = "animation", name = "chemical-wagon-smoke-inner", filename = BASE .. "chemical-plant/chemical-plant-smoke-inner.png",
      frame_count = 47, line_length = 16, width = 40, height = 84, shift = util.by_pixel(0, -14), scale = 0.5
    }
  }
end

function sprites.power_plant_effects()
  local wagon = "power-plant-wagon"
  -- Frame 7 is empty: bursts of sparks with pauses between them
  local sparks = part(wagon, "sparks", described(wagon).sparks, 7, {
    draw_as_glow = true,
    frame_sequence = {
      1, 2, 1, 7, 7, 7, 7, 7, 3, 4, 7, 7, 7, 7, 7, 7, 7, 5, 6, 2, 7, 7, 7, 7, 7, 4, 3, 4, 7, 7, 7, 7, 7, 7, 7, 7, 6, 1, 7, 7
    }
  }, 128)
  sparks.filenames[2] = sparks.filenames[1]

  local smoke = table.deepcopy(data.raw["trivial-smoke"]["train-smoke"])
  smoke.name = wagon .. "-smoke"
  smoke.color = {r = 0.22, g = 0.21, b = 0.2, a = 0.35}
  smoke.start_scale, smoke.end_scale = 0.2, 0.9
  return {sparks, smoke}
end

-- Drums that turn, their green light, and the cores that an arm pumps up and down: in the middle and at both ends
function sprites.centrifuge_effects()
  local wagon, result = "centrifuge-wagon", {}
  local description = described(wagon)
  for prefix, turn in pairs({[""] = false, ["end-"] = 128}) do
    local key = prefix == "" and "" or "end_"
    table.insert(result, part(wagon, prefix .. "drum", description[key .. "drum"], 8, nil, turn))
    table.insert(result, part(wagon, prefix .. "glow", description[key .. "glow"], 8, {draw_as_glow = true, blend_mode = "additive"}, turn))
    table.insert(result, part(wagon, prefix .. "core", description[key .. "core"], 5, nil, turn))
  end
  return result
end

-- The module in the socket at one end, and the light that runs from it to the mast and up. Stripe and light are white, tinted by scripts/effects/beacon.lua
function sprites.beacon_effects()
  local wagon, light = "beacon-wagon", {draw_as_glow = true, blend_mode = "additive"}
  local description = described(wagon)
  return {
    part(wagon, "module", description.module, 1, nil, 128),
    part(wagon, "stripe", description.stripe, 1, nil, 128),
    part(wagon, "lamps", description.lamps, 3, light, 128),
    part(wagon, "wires", description.wires, 8, light, 128),
    part(wagon, "mast", description.mast, 8, light)
  }
end

function sprites.roboport_effects()
  local wagon = "roboport-wagon"
  local description = described(wagon)
  return {
    part(wagon, "door", description.door, 8),
    part(wagon, "antenna", description.antenna, 8, nil, 128),
    part(wagon, "robots", description.robots, 2, nil, 128)
  }
end

function sprites.accumulator_effects()
  local wagon = "accumulator-wagon"
  local description, light = described(wagon), {draw_as_glow = true, blend_mode = "additive"}
  return {
    part(wagon, "glow", description.glow, 1, light),
    part(wagon, "gauge", description.gauge, 10, light),
    part(wagon, "arcs", description.arcs, 8, light),
    part(wagon, "end-arcs", description.end_arcs, 8, light, 128)
  }
end

-- The machinery and the robot arms, used by all three assembler wagons. The arm sheet shows one end, for a full turn
function sprites.assembler_effects()
  local wagon = "assembler-wagon"
  local description = described(wagon)
  return {
    part(wagon, "works", description.works, 16),
    part(wagon, "arm", description.arm, 16, nil, 128),
    part(wagon, "pistons", description.pistons, 16, nil, 128), -- one end as well
    part(wagon, "gauge", description.gauge, 10, {draw_as_glow = true, blend_mode = "additive"})
  }
end

function sprites.reactor_effects()
  local wagon = "reactor-wagon"
  local description = described(wagon)
  local steam = table.deepcopy(data.raw["trivial-smoke"]["turbine-smoke"])
  steam.name = wagon .. "-steam"
  steam.color = {r = 0.6, g = 0.6, b = 0.6, a = 0.25}
  steam.start_scale, steam.end_scale = 0.35, 1
  return {
    part(wagon, "fan", description.fan, 8, nil, 128),
    part(wagon, "glow", description.glow, 1, {draw_as_glow = true, blend_mode = "additive"}),
    part(wagon, "heat", description.heat, 1, {draw_as_glow = true, blend_mode = "additive"}),
    part(wagon, "gauge", description.gauge, 10, {draw_as_glow = true, blend_mode = "additive"}),
    steam
  }
end

-- What scripts/freezing.lua draws over a frozen carriage, on level track and on ramps. shift as in parts.use_frost
function sprites.frost(name, sheets, shift, mod)
  local slope = table.deepcopy(sheets.slope)
  slope.shift[2] = slope.shift[2] - shift
  local body = sheets.body.directions
  return {
    part(name, "frost", sheets.body, 1, nil, body ~= 128 and body or nil, mod),
    part(name, "frost-ramp", slope, 1, {apply_projection = false}, slope.directions, mod)
  }
end

return sprites
