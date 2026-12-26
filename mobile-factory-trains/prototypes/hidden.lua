-- Hidden entities that stand under a wagon and do its work.
local hidden = {}

local function empty_sides()
  return {north = util.empty_sprite(), east = util.empty_sprite(), south = util.empty_sprite(), west = util.empty_sprite()}
end

-- For fields that take a rotated sprite
local function empty_rotated()
  return {filename = "__core__/graphics/empty.png", priority = "extra-high", width = 1, height = 1, direction_count = 1}
end

local function hide_pipes(fluid_box)
  if not fluid_box then return end
  fluid_box.pipe_covers = nil
  fluid_box.pipe_picture = empty_sides()
  for _, connection in pairs(fluid_box.pipe_connections or {}) do connection.hide_connection_info = true end
end

-- Takes away what each kind of machine draws
local strip = {
  ["electric-turret"] = function(machine)
    machine.graphics_set = {base_visuals = {animation = util.empty_sprite()}}
    for _, state in pairs({"folded", "folding", "prepared", "preparing", "attacking", "ending_attack"}) do
      machine[state .. "_animation"] = util.empty_sprite()
    end
  end,
  ["mining-drill"] = function(machine)
    machine.graphics_set = {animation = util.empty_sprite()}
    machine.wet_mining_graphics_set = nil
    machine.radius_visualisation_picture = util.empty_sprite()
  end,
  ["lab"] = function(machine)
    machine.on_animation, machine.off_animation = util.empty_sprite(), util.empty_sprite()
  end,
  ["radar"] = function(machine) machine.pictures = empty_rotated() end,
  ["container"] = function(machine) machine.picture = util.empty_sprite() end,
  ["burner-generator"] = function(machine) machine.idle_animation, machine.animation = util.empty_sprite(), util.empty_sprite() end,
  ["assembling-machine"] = function(machine) machine.graphics_set = nil end,
  ["furnace"] = function(machine)
    machine.graphics_set, machine.graphics_set_flipped = nil, nil
    machine.vector_to_place_result = nil -- or a recycler would throw the products out of the train
  end,
  ["beacon"] = function(machine)
    machine.graphics_set = {animation_list = {}}
    machine.radius_visualisation_picture = nil
  end,
  ["accumulator"] = function(machine) machine.chargable_graphics = nil end,
  ["lightning-attractor"] = function(machine) machine.chargable_graphics = nil end,
  ["agricultural-tower"] = function(machine) machine.graphics_set = nil end, -- keeps its crane
  ["electric-energy-interface"] = function(machine) machine.picture = util.empty_sprite() end,
  ["roboport"] = function(machine)
    for _, field in pairs({"base", "base_patch", "base_animation", "door_animation_up", "door_animation_down", "frozen_patch"}) do machine[field] = nil end
    machine.draw_logistic_radius_visualization, machine.draw_construction_radius_visualization = false, false
    machine.working_sound, machine.open_door_trigger_effect, machine.close_door_trigger_effect = nil, nil, nil
  end,
  ["logistic-container"] = function(machine) machine.animation, machine.picture, machine.landing_location_offset = nil, util.empty_sprite(), nil end,
  ["electric-pole"] = function(machine) machine.pictures = empty_rotated() end,
  ["constant-combinator"] = function(machine) machine.sprites, machine.activity_led_sprites = empty_sides(), empty_sides() end
}

-- A copy of an entity that is not drawn, does not collide and cannot be built, mined or blueprinted
function hidden.copy(type, source, name)
  local entity = table.deepcopy(data.raw[type][source])
  entity.name = name
  entity.flags = {"not-on-map", "placeable-off-grid", "not-blueprintable", "not-deconstructable"}
  entity.hidden_in_factoriopedia = true
  entity.collision_mask = {layers = {}}
  entity.selection_box = {{-1, -1}, {1, 1}}
  entity.rotatable = true
  entity.minable = nil
  entity.surface_conditions = nil -- those of the wagon count
  entity.next_upgrade, entity.fast_replaceable_group = nil, nil
  entity.heated_like, entity.heating_energy = {type, source}, nil -- the script decides when a train freezes, see data-final-fixes.lua
  -- Out of reach for the wires of players, which would hang on to the train for good. The script connects from any distance.
  -- With 0 the window would have no conditions for the circuit network
  if entity.circuit_wire_max_distance then entity.circuit_wire_max_distance = 0.01 end
  entity.water_reflection = nil
  entity.integration_patch = nil
  entity.quality_indicator_scale = 0 -- the wagon has its own
  strip[type](entity)
  for _, fluid_box in pairs(entity.fluid_boxes or {}) do hide_pipes(fluid_box) end
  hide_pipes(entity.output_fluid_box)
  hide_pipes(entity.input_fluid_box)
  return entity
end

-- The machine of a wagon. Players click on it, and it has the name of its wagon.
-- Its own name ends with "-slave", because saves of published versions have it.
function hidden.machine(type, source, wagon, changes)
  local machine = hidden.copy(type, source, wagon .. "-slave")
  machine.localised_name = {"entity-name." .. wagon}
  machine.selectable_in_game = true
  for key, value in pairs(changes or {}) do machine[key] = value end
  return machine
end

return hidden
