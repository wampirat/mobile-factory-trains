-- What the machine in each wagon does, for the description of the wagon and for Factoriopedia. The game shows there only what the wagon itself does.
-- Runs after all mods, so that their qualities are in it. The texts are those of the game.
local factoriopedia = require("prototypes.factoriopedia")

local tooltips = {}

local qualities, best = {}, 0
for name, quality in pairs(data.raw.quality) do
  if name ~= "quality-unknown" then
    qualities[name] = quality
    best = math.max(best, quality.level)
  end
end

-- The defaults are those of the prototype docs
local function multiplier(quality, field) return quality[field] or quality.default_multiplier or 1 + 0.3 * quality.level end

local function number(value) return string.format("%.2f", value):gsub("%.?0+$", "") .. "" end -- without the second result of gsub

-- "10MW" and such in millions
local function millions(energy) return util.parse_energy(energy) / 1e6 end

local function watts(value) return value < 1e6 and number(value / 1e3) .. " kW" or number(value / 1e6) .. " MW" end

local function area(radius)
  local side = number(math.floor(2 * radius + 0.5)) -- 2.49 is a square of 5 tiles
  return side .. "×" .. side
end

-- What gets better with quality: {text, sentence about quality, function that gives the value at a quality}
local function main_field(name, machine)
  if machine.type == "assembling-machine" or machine.type == "furnace" then
    return {"crafting-speed", "crafting-speed", function(q) return number(machine.crafting_speed * multiplier(q, "crafting_machine_speed_multiplier")) end}
  elseif machine.type == "lab" then
    return {"research-speed", "increases", function(q) return number(machine.researching_speed * multiplier(q, "lab_research_speed_multiplier")) end}
  elseif machine.type == "burner-generator" then
    local power = millions(machine.max_power_output) * 60 -- parse_energy gives watts per tick
    return {"power-output", "maximum-power-output", function(q) return number(power * multiplier(q)) .. " MW" end}
  elseif machine.type == "accumulator" then
    local capacity = millions(machine.energy_source.buffer_capacity)
    return {"energy-capacity", "energy-capacity", function(q) return number(capacity * (q.accumulator_capacity_multiplier or 1 + q.level)) .. " MJ" end}
  elseif machine.type == "beacon" then
    return {"effect-distribution-efficiency", "beacon-effectivity", function(q)
      return number(machine.distribution_effectivity + (machine.distribution_effectivity_bonus_per_quality_level or 0) * q.level)
    end}
  elseif machine.type == "electric-turret" then
    return {"range", "increases", function(q) return number(machine.attack_parameters.range * (q.range_multiplier or math.min(1 + 0.1 * q.level, 3))) end}
  elseif machine.type == "mining-drill" then
    return {"resource-drain", "mining-drill-resource-drain", function(q)
      return number((machine.resource_drain_rate_percent or 100) * (q.mining_drill_resource_drain_multiplier or 1)) .. "%"
    end}
  elseif name == "roboport-wagon" then
    local power = millions(data.raw["roboport-equipment"]["roboport-wagon-equipment"].charging_energy) * 60
    return {"robot-recharge-rate", "robot-recharge-rate", function(q) return number(power * multiplier(q, "logistic_cell_charging_energy_multiplier")) .. " MW" end}
  end
end

-- The rest, only for Factoriopedia: {text, value}
local function other_fields(name, machine)
  local result = {}
  local function add(text, value) result[#result + 1] = {text, value} end
  local bonus = machine.effect_receiver and machine.effect_receiver.base_effect and machine.effect_receiver.base_effect.productivity
  if bonus and bonus > 0 then add("base-productivity", "+" .. number(bonus * 100) .. "%") end
  if machine.type == "mining-drill" then
    add("mining-speed", number(machine.mining_speed))
    add("mining-area", area(machine.resource_searching_radius))
  elseif machine.type == "lab" and machine.science_pack_drain_rate_percent then
    add("science-pack-drain", number(machine.science_pack_drain_rate_percent) .. "%")
  elseif machine.type == "accumulator" then
    add("input-flow-limit", watts(util.parse_energy(machine.energy_source.input_flow_limit) * 60))
    add("output-flow-limit", watts(util.parse_energy(machine.energy_source.output_flow_limit) * 60))
  elseif name == "roboport-wagon" then
    local equipment = data.raw["roboport-equipment"]["roboport-wagon-equipment"]
    add("personal-roboport-max-robots", number(equipment.robot_limit))
    add("personal-roboport-construction-area", area(equipment.construction_radius))
  end
  -- The roboport and the generators have none of their own
  if type(machine.energy_usage) == "string" and util.parse_energy(machine.energy_usage) > 0 then
    add("energy-consumption", watts(util.parse_energy(machine.energy_usage) * 60))
  end
  if (machine.module_slots or 0) > 0 then add("module-slots", number(machine.module_slots)) end
  return result
end

local function insert(prototype, field)
  prototype.custom_tooltip_fields = prototype.custom_tooltip_fields or {}
  table.insert(prototype.custom_tooltip_fields, field)
end

local function describe(wagon, machine)
  local field = main_field(wagon.name, machine)
  if field then
    local values = {}
    for name, quality in pairs(qualities) do values[name] = field[3](quality) end
    local better = best > 0 -- without the Quality mod there is nothing to compare
    insert(wagon, {
      name = {"description." .. field[1]}, value = values.normal,
      quality_header = better and "quality-tooltip." .. field[2] or nil, quality_values = better and values or nil
    })
  end
  for _, other in ipairs(other_fields(wagon.name, machine)) do
    insert(wagon, {name = {"description." .. other[1]}, value = other[2], show_in_tooltip = false})
  end
end

function tooltips.add()
  for _, type in pairs({
    "assembling-machine", "furnace", "lab", "burner-generator", "accumulator", "beacon", "electric-turret", "mining-drill", "electric-energy-interface",
    "radar", "agricultural-tower", "lightning-attractor"
  }) do
    for name, machine in pairs(data.raw[type] or {}) do
      local wagon = name:match("^(.+%-wagon.*)%-slave$")
      wagon = wagon and (data.raw["cargo-wagon"][wagon] or data.raw["fluid-wagon"][wagon])
      if wagon then describe(wagon, machine) end
    end
  end
end

-- What a carriage needs where trains freeze, and what happens there. text = name of the sentence about it
function tooltips.add_heating(carriage, power, text)
  insert(carriage, {name = {"description.heating-energy"}, value = watts(power), show_in_tooltip = false})
  factoriopedia.add_text(carriage, {"factoriopedia-description." .. text})
end

return tooltips
