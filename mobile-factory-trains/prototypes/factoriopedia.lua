-- What Factoriopedia shows about a wagon: the wagon at work in a small simulation, and a longer text from the locale files.
--
-- The simulation runs the script of this mod, so the parts of the wagon move as on a map. preview in the entry of the wagon says what it needs for that,
-- all fields are optional and counts are kept at that level:
--   planet    where it stands, Nauvis without it
--   zoom      of the picture, less than the usual 2 to show more of what is around the wagon
--   recipe    of its machine
--   items     in its machine, by name, also fuel and modules
--   fluids    in its machine, by name
--   cargo     in its own cargo space, by name
--   load      power that is taken from a generator. All others get power
--   swing     power that goes in and out by turns, for an accumulator
--   resource  that it stands on
--   research  true: a lab
--   enemy     that attacks from time to time
--   build     entity that its robots build again and again
--   plant     that grows around it
--   lightning true: it is struck from time to time
local factoriopedia = {}

local SCENE = [[
  local preview, name = %s, "%s"
  local surface, force = game.surfaces[1], game.forces.player
  game.simulation.camera_position = {1, 0.5}
  if preview.zoom then game.simulation.camera_zoom = preview.zoom end
  force.research_all_technologies()

  local function put(entity, x, y, more)
    local options = {name = entity, position = {x, y}, force = force}
    for key, value in pairs(more or {}) do options[key] = value end
    return surface.create_entity(options)
  end

  for x = -21, 23, 2 do put("straight-rail", x, 1, {direction = defines.direction.east}) end
  if preview.resource then
    local oil = prototypes.entity[preview.resource].infinite_resource
    for x = oil and 1 or -2, oil and 1 or 4 do
      for y = oil and 1 or -2, oil and 1 or 3 do put(preview.resource, x, y, {amount = 1000000, force = "neutral"}) end
    end
  end
  local function grow()
    for _, place in pairs({{-3, -3}, {1, -4}, {5, -3}, {-2, 5}, {3, 5}}) do
      if not surface.find_entities_filtered{name = preview.plant, position = place, radius = 1, limit = 1}[1] then
        local plant = put(preview.plant, place[1], place[2], {force = "neutral"})
        if plant then plant.tick_grown = game.tick + 60 end
      end
    end
  end
  if preview.plant then grow() end
  local wagon = put(name, 1, 1, {direction = defines.direction.east, raise_built = true})

  -- Beside the picture
  put("substation", 1, 10)
  local power = put("electric-energy-interface", 1, 13)
  power.electric_buffer_size = 1e8
  power.power_production, power.power_usage = 1e7, 0
  if preview.load then power.power_production, power.power_usage, power.energy = 0, preview.load / 60, 0 end

  local function keep(entity, items)
    for item, count in pairs(items or {}) do
      local missing = count - entity.get_item_count(item)
      if missing > 0 then entity.insert{name = item, count = missing} end
    end
  end

  local science
  if preview.research then
    science = force.technologies["utility-science-pack"]
    science.researched = false
  end

  local function supply()
    if not wagon.valid then return end
    local machine = surface.find_entities_filtered{name = name .. "-slave", limit = 1}[1]
    if preview.resource then
      for item, count in pairs(preview.cargo or {}) do
        local surplus = wagon.get_item_count(item) - 2 * count
        if surplus > 0 then wagon.remove_item{name = item, count = surplus + count} end
      end
    end
    keep(wagon, preview.cargo)
    if not machine then return end
    if preview.recipe then
      if not machine.get_recipe() then machine.set_recipe(preview.recipe) end
      machine.get_output_inventory().clear()
    end
    if machine.type == "furnace" then machine.get_output_inventory().clear() end
    for index = 1, machine.fluids_count do machine.clear_fluid(index) end
    for fluid, amount in pairs(preview.fluids or {}) do machine.insert_fluid{name = fluid, amount = amount} end
    keep(machine, preview.items)
    if machine.burner and machine.burner.burnt_result_inventory then machine.burner.burnt_result_inventory.clear() end
    if science then
      if not force.current_research then force.add_research(science) end
      force.research_progress = 0
      local packs = {}
      for _, pack in pairs(science.research_unit_ingredients) do packs[pack.name] = 20 end
      keep(machine, packs)
    end
  end
  script.on_nth_tick(60, supply)

  local round = 0
  script.on_nth_tick(240, function()
    round = round + 1
    if preview.enemy then
      for _, corpse in pairs(surface.find_entities_filtered{type = "corpse"}) do corpse.destroy() end
      local enemy = surface.create_entity{name = preview.enemy, position = {round %% 2 == 0 and 14 or -12, round %% 3 * 3 - 4}, force = "enemy"}
      enemy.commandable.set_command{type = defines.command.attack, target = wagon}
    end
    if preview.plant and round %% 4 == 0 then grow() end
    if preview.lightning then surface.execute_lightning{name = "lightning", position = {1, 0}} end
    if preview.build then
      for _, old in pairs(surface.find_entities_filtered{name = preview.build}) do old.destroy() end
      for x = -3, 5, 4 do put("entity-ghost", x + 0.5, -2.5, {inner_name = preview.build}) end
    end
  end)
  if preview.swing then
    local machine = surface.find_entities_filtered{name = name .. "-slave", limit = 1}[1]
    machine.energy = machine.electric_buffer_size / 2
    script.on_event(defines.events.on_tick, function(event)
      if machine.valid then machine.energy = machine.energy + (event.tick %% 480 < 240 and 1 or -1) * preview.swing / 60 end
    end)
  end
]]

-- watts, because a simulation has no util.parse_energy
local function in_watts(power) return power and util.parse_energy(power) * 60 end

-- The game shows the text for Factoriopedia in place of the usual description, so that goes before it. Without the new text everything stays as it is
function factoriopedia.add_text(entity, text)
  local before = entity.factoriopedia_description or {"?", entity.localised_description or {"entity-description." .. entity.name}, ""}
  entity.factoriopedia_description = {"?", {"", before, "\n\n", text}, before}
end

function factoriopedia.fill(entity, preview)
  preview = table.deepcopy(preview or {})
  preview.load, preview.swing = in_watts(preview.load), in_watts(preview.swing)
  entity.factoriopedia_simulation = {
    planet = preview.planet,
    mods = {"mobile-factory-trains"},
    init = SCENE:format(serpent.line(preview, {comment = false}), entity.name),
    init_update_count = 120 -- so that it is at work when the player sees it
  }
  -- Add-ons need not have a longer text
  factoriopedia.add_text(entity, {"factoriopedia-description." .. entity.name})
end

return factoriopedia
