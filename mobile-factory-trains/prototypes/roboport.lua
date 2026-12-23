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
  equipment.categories = {"roboport-wagon"}
  equipment.robot_limit = 50
  equipment.construction_radius = 25
  -- The door of the tower and the arms around it, see the model in dev/render
  equipment.stationing_offset = {0, -1.9}
  equipment.charging_station_shift = {0, -1.6}
  equipment.charging_distance = 1.3
  return {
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
    gui_mode = "none",
    energy_source = {type = "electric", usage_priority = "secondary-input", buffer_capacity = "3MJ", input_flow_limit = "5MW"},
    energy_usage = "0W", energy_production = "0W"
  })
end

return roboport
