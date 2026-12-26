-- Frost over the artillery wagons that stand on the map after the first ticks. Only for pictures: it does not follow them.
-- The numbers are those of scripts/effects/parts.lua
local STEP, RISE, K = math.rad(1.25), 0.76, math.sqrt(0.5)
-- The game draws the cannon above higher-object-under and elevated-higher-object
local ABOVE_CANNON, ABOVE_ELEVATED = "wires", "wires-above"

script.on_event(defines.events.on_tick, function(event)
  if event.tick ~= 5 then return end
  for _, surface in pairs(game.surfaces) do
    for _, wagon in pairs(surface.find_entities_filtered{type = "artillery-wagon"}) do
      local drawn, animation, orientation = wagon.draw_data, "artillery-wagon-frost", nil
      local angle = drawn.orientation * 2 * math.pi
      if math.abs(drawn.slope) < 0.0076 then
        orientation = math.atan2(math.sin(angle) * K, math.cos(angle)) / (2 * math.pi) % 1
      else
        local steps = math.max(1, math.min(20, math.floor(math.atan(math.abs(drawn.slope) / K) / STEP + 0.5)))
        animation = animation .. "-ramp"
        orientation = ((drawn.slope > 0 and 20 - steps or 19 + steps) + math.floor(drawn.orientation * 4 + 0.5) % 4 * 40) / 160
      end
      local layer = (drawn.height > 0 or drawn.slope ~= 0) and ABOVE_ELEVATED or ABOVE_CANNON
      local up = RISE * drawn.slope * math.cos(angle)
      rendering.draw_animation{animation = animation, animation_speed = 0, surface = surface, orientation = orientation, render_layer = layer,
        target = {entity = wagon, offset = {drawn.position.x - wagon.position.x, drawn.position.y + drawn.height - wagon.position.y + up}}}
    end
  end
end)
