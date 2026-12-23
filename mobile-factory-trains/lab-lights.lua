-- Lights of the lab wagon: the dome shimmers and the diodes blink in the colours of the science packs being researched.
-- Self-contained: call add() for every lab wagon and update() every tick. State is in storage.lab_lights.
-- Needs the "lab-wagon-light-1" to "-6" animations: 1-3 are bands around the dome, 4-6 are groups of diodes.
local ramp = require("ramp")
local lab_lights = {}

local STEP = 6          -- each lab is updated once in this many ticks, a part of the labs every tick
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

local function hide(lab)
  if not lab.lit then return end
  for _, light in pairs(lab.lights) do
    if light.valid then light.visible = false end
  end
  lab.lit = false
end

local function create_lights(lab)
  for i = 1, 6 do
    lab.lights[i] = rendering.draw_animation{
      animation = "lab-wagon-light-" .. i, animation_speed = 0, render_layer = "higher-object-under", light_mode = "glow",
      target = lab.master, surface = lab.master.surface, orientation_target = lab.master, use_target_orientation = true, visible = false
    }
  end
  lab.lights[GLOW] = rendering.draw_light{
    sprite = "utility/light_medium", scale = 0.9, intensity = 0.55, minimum_darkness = 0.2,
    target = {entity = lab.master, offset = {0, -1.5}}, surface = lab.master.surface, visible = false
  }
  lab.lit, lab.blink, lab.elevated = false, nil, false
end

local function show(lab, tints, blink)
  local lights = lab.lights
  if not (lights[1] and lights[1].valid) then create_lights(lab) end

  for i = 1, 3 do lights[i].color = tints[i] end
  if lab.blink ~= blink then
    for i = 4, GLOW do lights[i].color = tints[i] end
    lab.blink = blink
  end
  -- On elevated rails, and at the foot of a ramp, the wagon is drawn over the usual layer
  local elevated = lab.master.draw_data.height > 0 or ramp.is_near(lab)
  if elevated ~= lab.elevated then
    for i = 1, 6 do lights[i].render_layer = elevated and "elevated-higher-object" or "higher-object-under" end
    lab.elevated = elevated
  end
  if not lab.lit then
    for i = 1, GLOW do lights[i].visible = true end
    lab.lit = true
  end
end

function lab_lights.add(master, slave)
  if not (master and master.valid and slave and slave.valid) then return end
  storage.lab_lights = storage.lab_lights or {}
  if storage.lab_lights[master.unit_number] then return end
  storage.lab_lights_count = (storage.lab_lights_count or 0) + 1
  storage.lab_lights[master.unit_number] = {
    master = master, slave = slave, lights = {}, lit = false, turn = storage.lab_lights_count % STEP
  }
end

-- Where the players look, in the game or in remote view. Nil without players, then everything counts as seen
local function get_views()
  local views
  for _, player in pairs(game.connected_players) do
    views = views or {}
    views[#views + 1] = {surface = player.surface_index, position = player.position}
  end
  return views
end

local function is_seen(master, views)
  if not views then return true end
  local surface, position = master.surface_index, master.position
  for _, view in pairs(views) do
    if view.surface == surface and math.abs(view.position.x - position.x) < VIEW and math.abs(view.position.y - position.y) < VIEW then return true end
  end
  return false
end

function lab_lights.update(event)
  local labs = storage.lab_lights
  if not labs or not next(labs) then return end

  local turn, views, forces = event.tick % STEP, get_views(), {}
  for id, lab in pairs(labs) do
    if lab.turn == turn then
      local master, slave = lab.master, lab.slave
      if not (master.valid and slave.valid) then
        for _, light in pairs(lab.lights) do
          if light.valid then light.destroy() end
        end
        labs[id] = nil
      elseif is_seen(master, views) then
        local status, tints, blink = slave.status, nil, nil
        -- The light layers are made for level track, so the lights go out on ramps
        if (status == defines.entity_status.working or status == defines.entity_status.low_power) and master.draw_data.slope == 0 then
          local index = slave.force_index
          if not forces[index] then forces[index] = {tints_of(slave.force, event.tick)} end
          tints, blink = forces[index][1], forces[index][2]
        end
        if tints then show(lab, tints, blink) else hide(lab) end
      end
    end
  end
end

return lab_lights
