-- Lights of the lab wagon: the dome shimmers and the diodes blink in the colours of the science packs being researched.
-- Animations "lab-wagon-light-1" to "-3" are bands around the dome, "-4" to "-6" are groups of diodes.
local parts = require("scripts.effects.parts")
local lab = {PULSE_TICKS = 6}

local VIEW = 150        -- labs further than this from every player are left alone, in tiles
local DOME_TURN = 240   -- ticks in which one colour takes the place of the next one on the dome
local BLINK = 18        -- ticks between two changes of the diodes
local GLOW = 7          -- index of the light that falls on the surroundings at night
local DIODE_OFF = 0.10  -- brightness of a diode between blinks

local COLORS = {
  ["automation-science-pack"]      = {1.00, 0.13, 0.10},
  ["logistic-science-pack"]        = {0.15, 1.00, 0.18},
  ["military-science-pack"]        = {0.50, 0.56, 0.72},
  ["chemical-science-pack"]        = {0.10, 0.75, 1.00},
  ["production-science-pack"]      = {0.70, 0.18, 1.00},
  ["utility-science-pack"]         = {1.00, 0.78, 0.12},
  ["space-science-pack"]           = {0.95, 0.95, 1.00},
  ["metallurgic-science-pack"]     = {1.00, 0.45, 0.05},
  ["agricultural-science-pack"]    = {0.70, 0.95, 0.08},
  ["electromagnetic-science-pack"] = {1.00, 0.12, 0.60},
  ["cryogenic-science-pack"]       = {0.18, 0.28, 1.00},
  ["promethium-science-pack"]      = {0.30, 0.22, 0.75}
}

-- Packs of other mods get a bright colour made from their name, so it is always the same one
local function color_of(name)
  local color = COLORS[name]
  if not color then
    local hash = 0
    for i = 1, #name do hash = (hash * 31 + name:byte(i)) % 65521 end
    local hue = hash * 0.618034 % 1 * 6
    local function channel(offset)
      local h = (hue + offset) % 6
      return 0.12 + 0.88 * math.max(0, math.min(1, math.abs(h - 3) - 1))
    end
    color = {channel(0), channel(4), channel(2)}
    COLORS[name] = color
  end
  return color
end

-- Tints of the six layers at this tick, the same for all labs of a force
local function tints_of(force, tick)
  local research = force.current_research
  local packs = research and research.research_unit_ingredients
  local count = packs and #packs or 0
  if count == 0 then return end

  local tints, glow = {}, {0, 0, 0}
  for band = 0, 2 do
    local place = tick / DOME_TURN + band * math.max(count, 3) / 3
    local first = math.floor(place)
    local step = place - first
    step = math.max(0, step * 2 - 1) -- keep the pure colour half of the time, then fade
    step = step * step * (3 - 2 * step)
    local a, b = color_of(packs[first % count + 1].name), color_of(packs[(first + 1) % count + 1].name)
    -- A wave of brightness runs around the dome too, so it also shimmers when there is only one pack
    local power = 0.80 + 0.20 * math.sin(tick / 40 + band * 2 * math.pi / 3)
    local red, green, blue = a[1] + (b[1] - a[1]) * step, a[2] + (b[2] - a[2]) * step, a[3] + (b[3] - a[3]) * step
    glow[1], glow[2], glow[3] = glow[1] + red / 3, glow[2] + green / 3, glow[3] + blue / 3
    power = power / math.max(red, green, blue) -- halfway between two colours would be darker
    tints[band + 1] = {red * power, green * power, blue * power, 1}
  end
  tints[GLOW] = glow
  local blink = math.floor(tick / BLINK)
  for group = 0, 2 do
    local color = color_of(packs[(group + math.floor(blink / 3)) % count + 1].name)
    local power = (blink + group) % 3 == 0 and DIODE_OFF or 1
    tints[group + 4] = {color[1] * power, color[2] * power, color[3] * power, 1}
  end
  return tints, blink
end

function lab.update(unit)
  local fx, wagon = unit.fx, unit.wagon
  if fx.lights then return end
  fx.lights, fx.lit, fx.elevated = {}, false, false
  for i = 1, 6 do fx.lights[i] = parts.draw(wagon, "lab-wagon-light-" .. i, {light_mode = "glow", visible = false}) end
  fx.lights[GLOW] = parts.attach_upright(wagon, rendering.draw_light{
    sprite = "utility/light_medium", scale = 0.9, intensity = 0.55, minimum_darkness = 0.2,
    target = wagon, surface = wagon.surface, visible = false
  }, {0, -1.5})
end

local function switch(fx, on)
  if fx.lit == on then return end
  for _, light in pairs(fx.lights) do light.visible = on end
  fx.lit = on
end

local function show(unit, tints, blink)
  local fx = unit.fx
  for i = 1, 3 do fx.lights[i].color = tints[i] end
  if fx.blink ~= blink then
    for i = 4, GLOW do fx.lights[i].color = tints[i] end
    fx.blink = blink
  end
  -- On elevated rails, and at the foot of a ramp, the wagon is drawn over the usual layer
  local elevated = unit.wagon.draw_data.height > 0 or parts.is_near_ramp(unit)
  if elevated ~= fx.elevated then
    for i = 1, 6 do parts.set_elevated(fx.lights[i], elevated) end
    fx.elevated = elevated
  end
  switch(fx, true)
end

-- Whether a player looks at the wagon, in the game or in remote view. Without players everything counts as seen
local function is_seen(wagon)
  local players = game.connected_players
  if #players == 0 then return true end
  local surface, position = wagon.surface_index, wagon.position
  for _, player in pairs(players) do
    local view = player.position
    if player.surface_index == surface and math.abs(view.x - position.x) < VIEW and math.abs(view.y - position.y) < VIEW then return true end
  end
  return false
end

function lab.pulse(unit)
  if not is_seen(unit.wagon) then return end
  -- The light layers are made for level track, so the lights go out on ramps
  if parts.is_running(unit.machine) and unit.wagon.draw_data.slope == 0 then
    local tints, blink = tints_of(unit.machine.force, game.tick)
    if tints then return show(unit, tints, blink) end
  end
  switch(unit.fx, false)
end

return lab
