-- Puts the frost on every wagon that has it, to see in dev/shoot.ps1 whether it fits (-Extra <frost graphics mod>,<this folder>).
-- In the mod itself only frozen wagons get it, so there it is drawn by script. Here the parts drawn by script stay above it.
-- The game draws the cannon of the artillery wagon above the wagon's layers, so that frost is drawn by script here too, see control.lua.
local function find(wagon)
  for _, mod in ipairs({"__mobile-factory-trains-frost-graphics__", "__mobile-factory-trains-recycler-graphics__"}) do
    if mods[mod:sub(3, -3)] then
      local found, frost = pcall(require, mod .. ".graphics.entity." .. wagon .. ".frost")
      if found then return frost, mod end
    end
  end
end

local function layer(wagon, mod, sheet, half_turn)
  local files = {}
  for i, file in ipairs(sheet.files) do files[i] = mod .. "/graphics/entity/" .. wagon .. "/" .. file end
  return {
    priority = "very-low", usage = "train", filenames = files, width = sheet.width, height = sheet.height,
    line_length = sheet.line_length, lines_per_file = sheet.lines_per_file, scale = sheet.scale, shift = sheet.shift,
    direction_count = sheet.directions, back_equals_front = half_turn, allow_low_quality_rotation = half_turn
  }
end

for _, kind in ipairs({"locomotive", "cargo-wagon", "fluid-wagon", "artillery-wagon"}) do
  for name, wagon in pairs(data.raw[kind]) do
    local frost, mod = find(name)
    if frost then
      log("FROST " .. name)
      if kind == "artillery-wagon" then
        for key, sheet in pairs({[""] = frost.body, ["-ramp"] = frost.slope}) do
          local animation = layer(name, mod, sheet)
          animation.type, animation.name, animation.frame_count = "rotated-animation", name .. "-frost" .. key, 1
          animation.apply_projection = false -- control.lua picks the picture
          data:extend({animation})
        end
        goto continue
      end
      table.insert(wagon.pictures.rotated.layers, layer(name, mod, frost.body, frost.body.directions == 128))
      if wagon.pictures.sloped then table.insert(wagon.pictures.sloped.layers, layer(name, mod, frost.slope, false)) end
      wagon.horizontal_doors, wagon.vertical_doors = nil, nil
    end
    ::continue::
  end
end
