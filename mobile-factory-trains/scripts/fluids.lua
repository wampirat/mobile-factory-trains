-- Fluids between fluid wagons and hidden machines.
local recipes = require("scripts.recipes")

local fluids = {}

-- Merged boxes give a list of prototypes, which all have the same type
local function type_of(machine, index)
    local prototype = machine.get_fluid_box_prototype(index)
    if not prototype then return end
    return (prototype.object_name and prototype or prototype[1]).production_type
end

local function fits(ingredient, temperature)
    return temperature >= (ingredient.minimum_temperature or -math.huge) and temperature <= (ingredient.maximum_temperature or math.huge)
end

-- These return whether anything was moved, and fill also whether there is enough for the next craft
local function fill(machine, index, ingredient, wagons)
    local any = false
    local present = machine.get_fluid(index)
    local missing = machine.get_fluid_capacity(index) - (present and present.amount or 0)
    for _, wagon in ipairs(wagons) do
        if missing <= 0 then break end
        local fluid = wagon.get_fluid(1)
        if fluid and fluid.name == ingredient.name and fits(ingredient, fluid.temperature) then
            fluid.amount = math.min(fluid.amount, missing)
            local added = machine.add_fluid(index, fluid)
            if added > 0 then
                wagon.remove_fluid(1, added)
                missing = missing - added
                any = true
            end
        end
    end
    return any, machine.get_fluid_capacity(index) - missing >= (ingredient.amount or 0)
end

local function drain(machine, index, wagons)
    local fluid, any = machine.get_fluid(index), false
    if not fluid then return false end
    -- Wagons that have this fluid first, so that a second fluid still finds an empty one
    for _, empty in ipairs({false, true}) do
        for _, wagon in ipairs(wagons) do
            local present = wagon.get_fluid(1)
            if empty and not present or not empty and present and present.name == fluid.name then
                local added = wagon.insert_fluid(fluid)
                if added > 0 then
                    machine.remove_fluid(index, added)
                    fluid.amount = fluid.amount - added
                    any = true
                end
                if fluid.amount <= 0 then return true end
            end
        end
    end
    return any
end

-- A drill has one input for whatever its ore needs. When the next ore needs another fluid, what is left goes back to the tanks,
-- and what does not fit there is lost, or the drill would stay blocked
local function supply_drill(machine, index, wagons)
    local target = machine.mining_target
    local name = target and target.prototype.mineable_properties.required_fluid
    if not name then return false end
    local present = machine.get_fluid(index)
    if present and present.name ~= name then
        drain(machine, index, wagons)
        machine.clear_fluid(index)
    end
    return fill(machine, index, {name = name}, wagons)
end

-- What to do with each fluid box: {output = true}, {ingredient = what the recipe says about it}, or false for nothing. It depends only on the machine and its recipe, so it need not be saved
local plans = {}
local function plan_for(machine, recipe)
    local key = machine.name .. "/" .. (recipe and recipe.name or "")
    local plan = plans[key]
    if not plan then
        plan = {}
        for index = 1, machine.fluids_count do
            local type = type_of(machine, index)
            local filter = type == "input" and machine.get_fluid_filter(index)
            local ingredient = filter and recipe and recipes.get(recipe).fluids[filter.name]
            plan[index] = type == "output" and {output = true} or ingredient and {ingredient = ingredient} or false
        end
        plans[key] = plan
    end
    return plan
end

-- Fills the inputs of a machine for its recipe or its ore and empties its outputs. Returns whether anything was moved, and whether there is enough for the next craft
function fluids.exchange(machine, wagons)
    if #wagons == 0 or machine.fluids_count == 0 then return false, true end
    if machine.type == "mining-drill" then
        local any = false
        for index = 1, machine.fluids_count do
            if type_of(machine, index) == "output" then any = drain(machine, index, wagons) or any
            else any = supply_drill(machine, index, wagons) or any end -- the type of its input is "none"
        end
        return any, true
    end
    local any, enough = false, true
    for index, box in ipairs(plan_for(machine, machine.type == "assembling-machine" and machine.get_recipe() or nil)) do
        if box and box.output then
            any = drain(machine, index, wagons) or any
        elseif box then
            local filled, has = fill(machine, index, box.ingredient, wagons)
            any, enough = filled or any, enough and has
        end
    end
    return any, enough
end

return fluids
