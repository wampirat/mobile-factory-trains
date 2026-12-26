-- dev/bench.ps1 puts this at the start of control.lua in its copy of the mod: it measures the time of all event handlers of the mod.
-- It also gives the mod a player who looks where dev/bench.ps1 says. A benchmark has none, and then the mod takes every train as on the screen.
local view = require("bench-view") -- "away", "screen" or "all"
local profiler, on -- not in storage, a profiler cannot be saved
local depth = 0

-- What the mod reads of a player. x is far from the trains, or over the first ones
local player = {
    index = 1, valid = true, zoom = 1, display_resolution = {width = 1920, height = 1080}, position = {x = view == "away" and -5000 or 60, y = 28},
    render_mode = defines.render_mode.game, controller_type = defines.controllers.character, opened_gui_type = defines.gui_type.none,
    get_pins = function() return {} end
}
local players = view == "all" and {} or {player}
local real_game
local seen_game = setmetatable({}, {__index = function(_, key)
    if key == "connected_players" then return players end
    return real_game[key]
end})

local function timed(handler)
    if type(handler) ~= "function" then return handler end
    return function(...)
        if depth > 0 then return handler(...) end -- raised by another handler
        real_game, game, depth = game, seen_game, 1
        if not player.surface_index then
            local surface = real_game.get_surface("bench")
            player.surface_index = surface and surface.index
        end
        if on then profiler.restart() end
        handler(...)
        if on then profiler.stop() end
        game, depth = real_game, 0
    end
end

local real = script
script = setmetatable({
    on_event = function(event, handler, filters)
        if filters then real.on_event(event, timed(handler), filters) else real.on_event(event, timed(handler)) end
    end,
    on_nth_tick = function(tick, handler) real.on_nth_tick(tick, timed(handler)) end
}, {__index = real})

remote.add_interface("mobile-factory-trains-timer", {
    start = function() profiler, on = helpers.create_profiler(true), true end,
    stop = function(ticks)
        on = false
        profiler.divide(ticks)
        log({"", "BENCH TIME ", profiler})
    end
})
