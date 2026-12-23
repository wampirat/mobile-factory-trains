-- Builds the state from what is on the map: in a new game, after an update of any mod, and in saves of older versions of this one.
local trains = require("scripts.trains")
local units = require("scripts.units")

local setup = {}

-- Hidden entities by the unit number of their wagon
local function hidden_entities()
    local result = {}
    for id, unit in pairs(storage.units or {}) do result[id] = unit end
    -- Until 1.0.2
    for id, pair in pairs(storage.paired_wagons or {}) do
        result[id] = {machine = pair.slave, pole = pair.pole, combinator = pair.combinator}
    end
    return result
end

function setup.rebuild()
    local adopted = hidden_entities()
    for key in pairs(storage) do storage[key] = nil end
    storage.units, storage.owners, storage.trains = {}, {}, {}
    rendering.clear(script.mod_name)
    for _, player in pairs(game.players) do
        local window = player.gui.screen.custom_fluid_wagon_gui -- until 1.0.2
        if window then window.destroy() end
    end

    for _, train in pairs(game.train_manager.get_trains({})) do trains.register(train, nil, nil, adopted) end

    -- Hidden entities that no wagon has any more
    local used = {}
    for _, unit in pairs(storage.units) do
        for _, entity in pairs({unit.pole, unit.combinator, unit.machine, unit.box}) do used[entity.unit_number] = true end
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
