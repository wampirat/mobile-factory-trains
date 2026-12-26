-- Items between cargo wagons and hidden machines.
local recipes = require("scripts.recipes")

local items = {}

local CARGO = defines.inventory.cargo_wagon
local CRAFTS = 4            -- a machine gets the ingredients of at least this many crafts
local CRAFT_TICKS = 30      -- and a fast one of as many as it can finish in two rounds of work
local FUEL = 5              -- a reactor keeps this many fuel cells, the others stay in the cargo
local SEEDS = 10            -- an agricultural tower this many seeds of each kind
local SCIENCE_PACKS = 20    -- and a lab this many packs of each kind, so that the labs of a train share them

-- What a machine wants: an inventory for it, and a list of {name, quality, count, own}. Without a quality any will do. own = only from its own wagon.

function items.for_recipe(machine)
    local recipe, quality = machine.get_recipe()
    if not recipe then return end
    local input, wanted = machine.get_inventory(defines.inventory.crafter_input), {}
    local needs = recipes.get(recipe)
    local crafts = math.max(CRAFTS, math.ceil(machine.crafting_speed * CRAFT_TICKS / 60 / needs.time))
    for _, ingredient in ipairs(needs.items) do
        local count = ingredient.amount * crafts - input.get_item_count({name = ingredient.name, quality = quality})
        if count > 0 then wanted[#wanted + 1] = {name = ingredient.name, quality = quality.name, count = count} end
    end
    return input, wanted
end

function items.for_research(lab)
    local input, wanted, present = lab.get_inventory(defines.inventory.lab_input), {}, {}
    for _, item in pairs(input.get_contents()) do present[item.name] = (present[item.name] or 0) + item.count end
    for _, name in pairs(lab.prototype.lab_inputs) do
        local count = SCIENCE_PACKS - (present[name] or 0)
        if count > 0 then wanted[#wanted + 1] = {name = name, count = count} end
    end
    return input, wanted
end

-- Names of all items that a burner takes, the strongest first
local fuels = {}
local function fuels_of(burner, name)
    if not fuels[name] then
        local list = {}
        for item, prototype in pairs(prototypes.item) do
            for _, category in pairs(prototype.fuel_categories or {}) do
                if burner.fuel_categories[category] then list[#list + 1] = item break end
            end
        end
        table.sort(list, function(a, b)
            local x, y = prototypes.item[a].fuel_value, prototypes.item[b].fuel_value
            if x ~= y then return x > y end
            return a < b
        end)
        fuels[name] = list
    end
    return fuels[name]
end

-- count = how much fuel to keep in it, if not a few pieces
function items.for_burner(machine, _, count)
    local burner, wanted = machine.burner, {}
    count = (count or FUEL) - burner.inventory.get_item_count()
    if count > 0 then
        for i, name in ipairs(fuels_of(burner, machine.name)) do wanted[i] = {name = name, count = count} end
    end
    return burner.inventory, wanted
end

-- Seeds of every kind that can be planted
local seeds
function items.for_planting(tower)
    if not seeds then
        seeds = {}
        for name, prototype in pairs(prototypes.item) do
            if prototype.plant_result then seeds[#seeds + 1] = name end
        end
        table.sort(seeds)
    end
    local input, wanted = tower.get_inventory(defines.inventory.agricultural_tower_input), {}
    for _, name in ipairs(seeds) do
        local count = SEEDS - input.get_item_count(name)
        if count > 0 then wanted[#wanted + 1] = {name = name, count = count} end
    end
    return input, wanted
end

-- Where a machine puts what has spoiled in it
local TRASH = {
    ["assembling-machine"] = defines.inventory.crafter_trash, ["furnace"] = defines.inventory.crafter_trash, ["lab"] = defines.inventory.lab_trash
}
function items.trash_of(machine)
    return TRASH[machine.type] and machine.get_inventory(TRASH[machine.type])
end

-- The inventory of a wagon for one round of work. When a machine looks for something in it, supply adds the list of its contents
-- for the other machines
function items.stock_of(wagon)
    return {inventory = wagon.get_inventory(CARGO)}
end

-- Moves up to count items and returns how many it moved
local function move(from, to, name, quality, count)
    local moved = 0
    while moved < count do
        local stack = from.find_item_stack({name = name, quality = quality})
        if not stack then break end
        local wanted = math.min(count - moved, stack.count)
        local inserted = to.insert({
            name = name, quality = quality, count = wanted, health = stack.health, spoil_percent = stack.spoil_percent,
            durability = stack.is_tool and stack.durability or nil, ammo = stack.is_ammo and stack.ammo or nil
        })
        if inserted == 0 then break end
        stack.count = stack.count - inserted
        moved = moved + inserted
        if inserted < wanted then break end
    end
    return moved
end
items.move = move

-- Brings a machine what it wants. stocks = where from: its own wagon, then the others. Returns whether anything was moved
function items.supply(input, wanted, stocks)
    local any = false
    for _, want in ipairs(wanted) do
        local missing = want.count
        for i, stock in ipairs(stocks) do
            if want.own and i > 1 then break end
            stock.contents = stock.contents or stock.inventory.get_contents()
            for _, item in ipairs(stock.contents) do
                if missing > 0 and item.name == want.name and (not want.quality or item.quality == want.quality) then
                    local moved = move(stock.inventory, input, item.name, item.quality, missing)
                    missing = missing - moved
                    any = any or moved > 0
                end
            end
            if missing <= 0 then break end
        end
    end
    return any
end

-- Moves everything that fits from an inventory to the first cargo wagons with space. Returns whether anything was moved
function items.unload(source, stocks)
    if not source or source.is_empty() then return false end
    local any = false
    for i = 1, #source do
        local stack = source[i]
        for _, stock in ipairs(stocks) do
            if not stack.valid_for_read then break end
            local inserted = stock.inventory.insert(stack)
            if inserted > 0 then
                stack.count = stack.count - inserted -- 0 empties the stack
                any = true
            end
        end
    end
    return any
end

return items
