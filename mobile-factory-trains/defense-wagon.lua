-- Graphics of the turning turret of the defense wagon that the hidden laser turret draws,
-- so the game itself turns it to the target, lights its lens and starts the beam at the barrel. No runtime script but the turret's position.
-- The sprite sheets and their descriptions are in the graphics mod.
local mod = "__mobile-factory-trains-graphics__"
local dir = mod .. "/graphics/entity/defense-wagon/"
local defense = {}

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

function defense.apply_turret(slave)
  local sprites = require(mod .. ".graphics.entity.defense-wagon.turret")
  local animation = {layers = {turret_layer(sprites.head), turret_layer(sprites.shadow, {draw_as_shadow = true})}}
  -- The turret does not fold, so it looks the same in every state
  for _, state in pairs{"folded", "preparing", "prepared", "attacking", "ending_attack", "folding"} do
    slave[state .. "_animation"] = table.deepcopy(animation)
  end
  -- In the layer of the wagon, wagons that point north would be drawn over the turret
  slave.gun_animation_render_layer = "higher-object-under"
  slave.energy_glow_animation = turret_layer(sprites.glow, {blend_mode = "additive"})

  slave.attack_parameters.source_offset = {0, -MUZZLE}
  slave.attack_parameters.ammo_type.action.action_delivery.source_offset = {0, -HEIGHT}
end

-- The same turret for ramps and elevated rails, where wagons are drawn in higher layers. It has no shadow: on a ramp
-- the distance to the ground changes, and on elevated rails the shadow of the bridge hides it.
function defense.elevated_turret(slave)
  local result = table.deepcopy(slave)
  result.name = slave.name .. "-elevated"
  result.hidden = true
  result.gun_animation_render_layer = "elevated-higher-object"
  for _, state in pairs{"folded", "preparing", "prepared", "attacking", "ending_attack", "folding"} do
    result[state .. "_animation"].layers[2] = nil
  end
  return result
end

return defense
