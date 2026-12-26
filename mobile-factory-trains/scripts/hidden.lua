-- Making and replacing hidden entities.
local wires = require("scripts.wires")

local hidden = {}

local shifts = {} -- vertical_selection_shift of each wagon. Depends only on the prototypes, so it need not be saved

-- The game draws the wagons of a train up to more than half a tile away from wagon.position after a curve, and they stay so when
-- the train stops on the straight track behind it. This is how far, in x and y.
-- A wagon without this slip is not drawn at wagon.position either, but further south along its track, by up to the selection shift.
-- drawn, position = its draw_data and position, when they are known
function hidden.slip_of(wagon, drawn, position)
    local shift = shifts[wagon.name]
    drawn, position = drawn or wagon.draw_data, position or wagon.position
    if not shift then
        shift = -(wagon.prototype.vertical_selection_shift or 0)
        shifts[wagon.name] = shift
    end
    local angle = drawn.orientation * 2 * math.pi
    local s, c = math.sin(angle), math.cos(angle)
    -- The drawn position is raised on elevated rails
    return drawn.position.x - position.x + shift * c * s, drawn.position.y + drawn.height - position.y - shift * c * c
end

-- Where the middle of the wagon is for the player
function hidden.position_of(wagon)
    local position = wagon.position
    local x, y = hidden.slip_of(wagon, nil, position)
    return {x = position.x + x, y = position.y + y}
end

-- With the quality of the wagon, for what does its work. The others stay normal: a better pole would reach what stands beside the track
-- position = where to put it, or nil for the middle of the wagon
function hidden.create(name, wagon, direction, quality, position)
    local entity = wagon.surface.create_entity{
        name = name, position = position or hidden.position_of(wagon), direction = direction, force = wagon.force, quality = quality,
        create_build_effect_smoke = false, auto_connect = false
    }
    entity.destructible = false
    return entity
end

-- Hidden machines know four directions
function hidden.direction_of(wagon)
    return math.floor((wagon.orientation + 0.125) * 4) % 4 * 4
end

function hidden.create_machine(name, wagon, direction, position)
    return hidden.create(name, wagon, direction or hidden.direction_of(wagon), wagon.quality, position)
end

-- A frozen machine does nothing. Chests, accumulators and lightning collectors go on: they do not freeze as buildings, and the game
-- cannot switch them off. The second tower of an agricultural wagon has nothing to do anyway, and its crane has to be moved
function hidden.set_frozen(machine, frozen)
    if not machine.is_updatable then return end
    local travelling = machine.name:find("-travelling", 1, true) ~= nil
    machine.disabled_by_script = frozen and not travelling or false
    local diode, status = defines.entity_status_diode, nil
    if frozen then status = {diode = diode.red, label = {"entity-status.frozen"}}
    elseif travelling then status = {diode = diode.yellow, label = {"mobile-factory-trains.drill-stopped"}} end
    machine.custom_status = status
end

-- Puts another machine in place of the present one, for changes that the game allows only to a new entity
function hidden.replace_machine(unit, name)
    local old = unit.machine
    local new = hidden.create_machine(name, unit.wagon, old.direction, old.position)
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
    if unit.frozen then hidden.set_frozen(new, true) end
    return old, new -- the caller destroys the old one
end

return hidden
