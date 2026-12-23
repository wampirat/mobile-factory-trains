-- What the machine in each wagon does at each quality, for the description of the wagon. The game shows there only what the wagon itself does.
-- Runs after all mods, so that their qualities are in it. The texts are those of the game.
local qualities, best = {}, 0
for name, quality in pairs(data.raw.quality) do
  if name ~= "quality-unknown" then
    qualities[name] = quality
    best = math.max(best, quality.level)
  end
end
if best == 0 then return end

-- The defaults are those of the prototype docs
local function multiplier(quality, field) return quality[field] or quality.default_multiplier or 1 + 0.3 * quality.level end

local function number(value) return string.format("%.2f", value):gsub("%.?0+$", "") .. "" end -- without the second result of gsub

-- "10MW" and such in millions
local function millions(energy) return util.parse_energy(energy) / 1e6 end

-- {text, sentence about quality, function that gives the value at a quality}
local function field_of(name, machine)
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

local function describe(wagon, machine)
  local field = field_of(wagon.name, machine)
  if not field then return end
  local values = {}
  for name, quality in pairs(qualities) do values[name] = field[3](quality) end
  wagon.custom_tooltip_fields = wagon.custom_tooltip_fields or {}
  table.insert(wagon.custom_tooltip_fields, {
    name = {"description." .. field[1]}, value = values.normal, quality_header = "quality-tooltip." .. field[2], quality_values = values
  })
end

for _, type in pairs({
  "assembling-machine", "furnace", "lab", "burner-generator", "accumulator", "beacon", "electric-turret", "mining-drill", "electric-energy-interface"
}) do
  for name, machine in pairs(data.raw[type]) do
    local wagon = name:match("^(.+%-wagon.*)%-slave$")
    wagon = wagon and (data.raw["cargo-wagon"][wagon] or data.raw["fluid-wagon"][wagon])
    if wagon then describe(wagon, machine) end
  end
end
