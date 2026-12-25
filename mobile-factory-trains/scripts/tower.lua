-- The hidden towers of agricultural wagons. Like drills they work only while the wagon stands on level ground.
local drill = require("scripts.drill")
local hidden = require("scripts.hidden")

local tower = {}

-- A tower that is moved forgets its plants, and only a new one takes over those that stand in its range
function tower.update(unit)
    drill.switch(unit)
    if unit.machine.disabled_by_script or not unit.moved then return end
    unit.moved = nil
    local old, new = hidden.replace_machine(unit, unit.machine.name)
    for index = 1, old.get_max_inventory_index() do
        local from, to = old.get_inventory(index), new.get_inventory(index)
        for i = 1, from and to and math.min(#from, #to) or 0 do to[i].swap_stack(from[i]) end
    end
    new.energy = old.energy
    old.destroy()
end

return tower
