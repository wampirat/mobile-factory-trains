-- Development-only scene. Run it through dev/shoot.ps1, see dev/README.md.
-- Opens the entry of every wagon in Factoriopedia and takes two pictures of each, to see that it moves.
local options = require("options")
local WAIT = options.wagons and 120 or 20 -- ticks for each wagon, more when only a few were asked for. The previews have run for two seconds by then. The game stops the scene at about tick 750
local names = {}
local function list()
    if #names > 0 then return end
    for name in pairs(prototypes.get_entity_filtered{{filter = "type", type = {"cargo-wagon", "fluid-wagon", "locomotive"}}}) do
        if options.wagons and options.wagons[name] or not options.wagons then names[#names + 1] = name end
    end
    table.sort(names)
end
script.on_event(defines.events.on_tick, function(event)
    list()
    local player = game.players[1]
    if not player then if event.tick > 60 then log("SHOT FAIL no player") log("SHOT DONE") end return end
    if event.tick == 5 then player.force.research_all_technologies() end
    if event.tick < 10 then return end
    local i, phase = math.floor((event.tick - 10) / WAIT) + 1, (event.tick - 10) % WAIT
    local name = names[i]
    if not name then if i == #names + 2 and phase == 0 then log("SHOT DONE") end return end
    if phase == 0 then player.open_factoriopedia_gui(prototypes.entity[name]) end
    if phase == 5 then game.take_screenshot{player = player, by_player = player, show_gui = true, path = name .. "-early.png"} end
    if phase == WAIT - 2 then game.take_screenshot{player = player, by_player = player, show_gui = true, path = name .. ".png"} end
end)
script.on_init(function()
    for kind, group in pairs({entity = prototypes.entity, item = prototypes.item, equipment = prototypes.equipment, recipe = prototypes.recipe}) do
        for name, p in pairs(group) do
            if name:find("wagon") and not p.hidden_in_factoriopedia and not p.hidden then log("SHOT INFO " .. kind .. " " .. name) end
        end
    end
end)
