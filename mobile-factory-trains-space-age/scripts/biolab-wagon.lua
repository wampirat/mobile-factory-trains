-- What the script of the main mod does with this wagon, see its scripts/wagon-types.lua. shared = modules of the main mod.
local effect = require("__mobile-factory-trains-space-age__.scripts.effect")

local EFFECT = {draw = {
    {"rotor", speed = 0.2}, {"flare", speed = 0.2, with = true}, {"crown", speed = 0.12}, {"crown-flare", speed = 0.12, with = true},
    {"fan", speed = 0.6}, {"mind", speed = 0.12}, {"glow"}, {"panel", speed = 0.08}
}}

return function(shared)
    return {inputs = shared.items.for_research, icons = {y = 1.6, packs = {y = 0.4, columns = 6}}, effect = effect.new(shared, "biolab-wagon", EFFECT)}
end
