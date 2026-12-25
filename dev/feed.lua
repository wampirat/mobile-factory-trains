-- Gives the hidden machine of a wagon something to do, for the scenes. dev/shoot.ps1 puts this file next to the scene's control.lua.
-- feed(wagon, machine) once, feed.keep(wagon, machine) in every tick after it.
local feed = {
    -- Wagons that need a consumer instead of power
    GENERATORS = {["power-plant-wagon"] = true, ["reactor-wagon"] = true, ["heating-tower-wagon"] = true, ["fusion-wagon"] = true},
    ORES = {["mining-wagon"] = "iron-ore", ["pumpjack-wagon"] = "crude-oil", ["big-mining-wagon"] = "stone"}
}

-- recipe, items and fluids
local CRAFTERS = {
    ["refinery-wagon"] = {"basic-oil-processing", nil, {["crude-oil"] = 1000}},
    ["chemical-wagon"] = {"plastic-bar", {coal = 50}, {["petroleum-gas"] = 1000}},
    ["furnace-wagon"] = {"iron-plate", {["iron-ore"] = 100}},
    ["burner-wagon"] = {"copper-plate", {coal = 20, ["copper-ore"] = 100}},
    ["centrifuge-wagon"] = {"uranium-processing", {["uranium-ore"] = 100}},
    ["foundry-wagon"] = {"casting-iron", nil, {["molten-iron"] = 1000}},
    ["electromagnetic-wagon"] = {"electronic-circuit", {["iron-plate"] = 100, ["copper-cable"] = 200}},
    ["biochamber-wagon"] = {"bioflux", {nutrients = 20, ["yumako-mash"] = 60, jelly = 48}},
    ["cryogenic-wagon"] = {"fluoroketone-cooling", nil, {["fluoroketone-hot"] = 200}}
}
local ITEMS = {
    ["power-plant-wagon"] = {coal = 50}, ["reactor-wagon"] = {["uranium-fuel-cell"] = 5}, ["beacon-wagon"] = {["speed-module-3"] = 1, ["efficiency-module-2"] = 1},
    ["heating-tower-wagon"] = {coal = 50}, ["fusion-wagon"] = {["fusion-power-cell"] = 5}
}
local CARGO = {
    ["mining-wagon"] = {["iron-ore"] = 170}, ["recycler-wagon"] = {["rocket-silo"] = 10}, ["roboport-wagon"] = {["construction-robot"] = 10},
    ["tender-wagon"] = {["coal"] = 700, ["solid-fuel"] = 500, ["rocket-fuel"] = 100} -- three kinds, one in each bin
}

local function insert(entity, items)
    for name, count in pairs(items or {}) do entity.insert{name = name, count = count} end
end

local function start(wagon, machine)
    local name = wagon.name
    local crafter = CRAFTERS[name] or name:find("assembler", 1, true) and {"iron-gear-wheel", {["iron-plate"] = 200}}
    if crafter then
        machine.set_recipe(crafter[1])
        insert(machine, crafter[2])
        for fluid, amount in pairs(crafter[3] or {}) do machine.insert_fluid{name = fluid, amount = amount} end
    end
    insert(machine, ITEMS[name])
    insert(wagon, CARGO[name])
    if name == "accumulator-wagon" then machine.energy = 6e7 end
    if name == "lab-wagon" or name == "biolab-wagon" then
        local force = wagon.force
        if not force.current_research then
            force.technologies["utility-science-pack"].researched = false
            force.add_research("utility-science-pack")
        end
        for _, pack in pairs(force.current_research.research_unit_ingredients) do machine.insert{name = pack.name, count = 50} end
    end
end

-- change = joules that an accumulator gets or gives in a tick
function feed.keep(wagon, machine, change)
    if wagon.name == "accumulator-wagon" then machine.energy = machine.energy + change end
    if wagon.name == "lightning-wagon" then machine.energy = machine.energy + 1e5 end
end

return setmetatable(feed, {__call = function(_, wagon, machine) start(wagon, machine) end})
