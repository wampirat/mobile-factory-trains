-- dev/bench.ps1 puts this at the start of control.lua in its copy of the mod: it measures the time of all event handlers of the mod.
local profiler, depth, on -- not in storage, a profiler cannot be saved

local function timed(handler)
    if type(handler) ~= "function" then return handler end
    return function(...)
        if not on then return handler(...) end
        depth = depth + 1 -- a handler can raise an event of another one
        if depth == 1 then profiler.restart() end
        handler(...)
        depth = depth - 1
        if depth == 0 then profiler.stop() end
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
    start = function() profiler, depth, on = helpers.create_profiler(true), 0, true end,
    stop = function(ticks)
        on = false
        profiler.divide(ticks)
        log({"", "BENCH TIME ", profiler})
    end
})
