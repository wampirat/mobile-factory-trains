-- The personal roboport of the roboport wagon. It sits in a locked equipment grid, so players cannot take it out.
local hidden = require("prototypes.hidden")

local NAME = "roboport-wagon-equipment"

local roboport = {}

-- Fields of the wagon itself. Without the second one the robots stay inside while the train follows a schedule
roboport.wagon = {equipment_grid = "roboport-wagon-grid", allow_robot_dispatch_in_automatic_mode = true}

function roboport.prototypes()
  local icon = data.raw.item["personal-roboport-equipment"]
  local equipment = table.deepcopy(data.raw["roboport-equipment"]["personal-roboport-mk2-equipment"])
  equipment.name = NAME
  equipment.localised_name = {"entity-name.roboport-wagon"}
  equipment.take_result = nil
  equipment.hidden_in_factoriopedia = true -- the wagon has an entry
  equipment.categories = {"roboport-wagon"}
  equipment.robot_limit = 50
  equipment.construction_radius = 25
  -- The door of the tower and the arms around it, see the model in dev/render
  equipment.stationing_offset = {0, -1.9}
  equipment.charging_station_shift = {0, -1.6}
  equipment.charging_distance = 1.3

  -- For logistic robots, see scripts/logistics.lua
  local port = hidden.copy("roboport", "roboport", "roboport-wagon-port")
  port.energy_source = {type = "electric", usage_priority = "secondary-input", buffer_capacity = "10MJ", input_flow_limit = "0W"}
  port.energy_usage, port.recharge_minimum, port.charging_energy = "0W", "100kJ", "1MW"
  port.logistics_radius, port.logistics_connection_distance, port.construction_radius = 25, 25, 0
  port.radar_range = 0
  port.robot_slots_count, port.material_slots_count = 10, 0
  port.stationing_offset = equipment.stationing_offset
  port.charging_offsets = {{-1.3, -1.6}, {1.3, -1.6}, {-0.9, -2.5}, {0.9, -2.5}}
  local ports = {port}
  for name, source in pairs({provider = "passive-provider", storage = "storage", ["requester-proxy"] = "requester", ["provider-proxy"] = "active-provider"}) do
    local chest = hidden.copy("logistic-container", source .. "-chest", "roboport-wagon-" .. name)
    if name == "provider" then chest.inventory_size = 100 end
    table.insert(ports, chest)
  end
  for _, entity in pairs(ports) do
    entity.hidden = true
    entity.selectable_in_game = false
    entity.localised_name = {"entity-name.roboport-wagon"}
  end

  return {
    port, ports[2], ports[3], ports[4], ports[5],
    {type = "equipment-category", name = "roboport-wagon"},
    {type = "equipment-grid", name = "roboport-wagon-grid", width = 2, height = 2, equipment_categories = {"roboport-wagon"}, locked = true},
    equipment,
    {
      type = "item", name = NAME, localised_name = {"entity-name.roboport-wagon"}, hidden = true, stack_size = 1,
      icon = icon.icon, icon_size = icon.icon_size, icons = icon.icons, place_as_equipment_result = NAME
    }
  }
end

-- Takes the power for the robots from the train. The script passes it on
function roboport.machine()
  return hidden.machine("electric-energy-interface", "electric-energy-interface", "roboport-wagon", {
    selectable_in_game = false,
    heated_like = {"roboport", "roboport"},
    gui_mode = "none",
    energy_source = {type = "electric", usage_priority = "secondary-input", buffer_capacity = "3MJ", input_flow_limit = "5MW"},
    energy_usage = "0W", energy_production = "0W"
  })
end

return roboport
