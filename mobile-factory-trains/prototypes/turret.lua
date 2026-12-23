-- Graphics of the turning turret of the defense wagon that the hidden laser turret draws,
-- so the game itself turns it to the target, lights its lens and starts the beam at the barrel. The script only moves it, see scripts/effects/turret.lua.
-- The sprite sheets and their descriptions are in the graphics mod.
local hidden = require("prototypes.hidden")

local mod = "__mobile-factory-trains-graphics__"
local dir = mod .. "/graphics/entity/defense-wagon/"
local turret = {}

local STATES = {"folded", "preparing", "prepared", "attacking", "ending_attack", "folding"}

-- Middle of the lens in the 3D model, in tiles: distance from the axis and height. The camera looks down at 45 degrees.
local lens = require(mod .. ".graphics.entity.defense-wagon.points").lens
local MUZZLE, HEIGHT = lens.distance / 64, lens.height / 64 * math.sqrt(0.5)

local function turret_layer(sprite, extra)
  local result = {
    filename = dir .. sprite.file,
    priority = "medium",
    width = sprite.width,
    height = sprite.height,
    scale = sprite.scale,
    shift = sprite.shift,
    direction_count = 64,
    line_length = 8
  }
  for key, value in pairs(extra or {}) do result[key] = value end
  return result
end

-- The turret, and the same one for ramps and elevated rails, where wagons are drawn in higher layers: an entity keeps its layer for life.
-- The second one has no shadow, because on a ramp the distance to the ground changes, and on elevated rails the shadow of the bridge hides it.
function turret.machines()
  local sprites = require(mod .. ".graphics.entity.defense-wagon.turret")
  local machine = hidden.machine("electric-turret", "laser-turret", "defense-wagon")
  -- In the layer of the wagon, wagons that point north would be drawn over the turret
  machine.gun_animation_render_layer = "higher-object-under"
  machine.energy_glow_animation = turret_layer(sprites.glow, {blend_mode = "additive"})
  machine.attack_parameters.source_offset = {0, -MUZZLE}
  machine.attack_parameters.ammo_type.action.action_delivery.source_offset = {0, -HEIGHT}

  local elevated = table.deepcopy(machine)
  elevated.name = machine.name .. "-elevated"
  elevated.hidden = true
  elevated.gun_animation_render_layer = "elevated-higher-object"

  -- The turret does not fold, so it looks the same in every state
  for _, state in pairs(STATES) do
    machine[state .. "_animation"] = {layers = {turret_layer(sprites.head), turret_layer(sprites.shadow, {draw_as_shadow = true})}}
    elevated[state .. "_animation"] = {layers = {turret_layer(sprites.head)}}
  end
  return {machine, elevated}
end

return turret
