-- Builds the state from what is on the map: in a new game, and after an update of any mod.
local logistics = require("scripts.logistics")
local freezing = require("scripts.freezing")
local trains = require("scripts.trains")
local units = require("scripts.units")

local setup = {}

function setup.rebuild()
    freezing.stop()
    local adopted = storage.units or {} -- keeps the hidden entities, with their recipes and contents
    -- Logistic robots go back into their wagon first, what they do is not taken over
    for _, unit in pairs(adopted) do
        if unit.logistics then
            local valid = unit.wagon.valid
            logistics.close(unit, valid and {unit.wagon.get_inventory(defines.inventory.cargo_wagon)} or {})
        end
    end
    for key in pairs(storage) do storage[key] = nil end
    storage.units, storage.owners, storage.served = {}, {}, {}
    trains.prepare()
    freezing.prepare()
    rendering.clear(script.mod_name)

    for _, train in pairs(game.train_manager.get_trains({})) do trains.register(train, nil, nil, adopted) end
    freezing.start()

    -- Hidden entities that no wagon has any more
    local used = {}
    for _, unit in pairs(storage.units) do
        for _, entity in pairs({unit.pole, unit.combinator, unit.machine}) do used[entity.unit_number] = true end
        for _, relay in pairs(unit.relays or {}) do used[relay.unit_number] = true end
    end
    local names = {}
    for name in pairs(units.HIDDEN) do names[#names + 1] = name end
    for _, surface in pairs(game.surfaces) do
        for _, entity in pairs(surface.find_entities_filtered{name = names}) do
            if not used[entity.unit_number] then entity.destroy() end
        end
    end
end

return setup
