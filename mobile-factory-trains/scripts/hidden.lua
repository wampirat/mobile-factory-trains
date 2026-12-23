-- Making and replacing hidden entities.
local wires = require("scripts.wires")

local hidden = {}

function hidden.create(name, wagon, direction)
    local entity = wagon.surface.create_entity{
        name = name, position = wagon.position, direction = direction, force = wagon.force,
        create_build_effect_smoke = false, auto_connect = false
    }
    entity.destructible = false
    return entity
end

-- Hidden machines know four directions
function hidden.direction_of(wagon)
    return math.floor((wagon.orientation + 0.125) * 4) % 4 * 4
end

-- Puts another machine in place of the present one, for changes that the game allows only to a new entity
function hidden.replace_machine(unit, name)
    local old = unit.machine
    local new = hidden.create(name, unit.wagon, old.direction)
    new.copy_settings(old)
    local from, to = old.get_module_inventory(), new.get_module_inventory()
    if from and to then
        for i = 1, math.min(#from, #to) do to[i].set_stack(from[i]) end
    end
    for i = 1, old.fluids_count do
        local fluid = old.get_fluid(i)
        if fluid then new.insert_fluid(fluid) end
    end
    if old.burner and new.burner then
        for _, key in pairs({"inventory", "burnt_result_inventory"}) do
            local source, target = old.burner[key], new.burner[key]
            if source and target then
                for i = 1, math.min(#source, #target) do target[i].set_stack(source[i]) end
            end
        end
        new.burner.currently_burning = old.burner.currently_burning
        new.burner.remaining_burning_fuel = old.burner.remaining_burning_fuel
    end
    unit.machine = new
    storage.owners[old.unit_number] = nil
    storage.owners[new.unit_number] = unit.id
    wires.connect_unit(unit)
    return old, new -- the caller destroys the old one
end

return hidden
