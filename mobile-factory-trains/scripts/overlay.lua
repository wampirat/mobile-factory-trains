-- What the game itself draws at a machine and what would be missing on the wagon while the machine is parked: in Alt mode the icons of
-- the recipe, the modules and the science packs, and the light of what burns fuel. They follow the wagon by themselves, without the
-- small steps aside of parts.align, which nobody would see here and which would cost time for each of them in every tick.
-- State in unit.overlay = {key, icons, light, shown, next = tick of the next look at the contents}.
local wagon_types = require("scripts.wagon-types")

local overlay = {}

-- The numbers are those of the game, in tiles from the middle of the wagon. Scripts cannot read icons_positioning, see icons in wagon-types.lua
local DEFAULT = {y = 0.7, columns = 2, up = 0.1, packs = {y = 0, columns = 4}}
local SCALE = 0.5
local STEP, PACK_STEP, ROW = 0.55, 0.4545, 0.6
local LIGHT = {color = {1, 1, 1}, intensity = 0.75, scale = 0.85}
local LOOK_TICKS = 60

local function draw_sprite(unit, sprite, layer, x, y, scale)
    table.insert(unit.overlay.icons, rendering.draw_sprite{
        sprite = sprite, render_layer = layer, x_scale = scale, y_scale = scale, only_in_alt_mode = true,
        target = {entity = unit.wagon, offset = {x, y}}, surface = unit.wagon.surface
    })
end

local function draw_icon(unit, sprite, quality, x, y, scale)
    draw_sprite(unit, "utility/entity_info_dark_background", "entity-info-icon", x, y, scale)
    draw_sprite(unit, sprite, "entity-info-icon-above", x, y, scale)
    if quality ~= "normal" then draw_sprite(unit, "quality/" .. quality, "entity-info-icon-above", x - scale / 4, y + scale / 4, scale / 2) end
end

-- places = how many icons there may be. The rows are as wide as that many need
local function draw_rows(unit, list, places, y, columns, step, up)
    if places > columns then y = y - up end
    local middle = (math.min(places, columns) - 1) / 2
    for _, item in ipairs(list) do
        local column, row = (item.place - 1) % columns, math.floor((item.place - 1) / columns)
        draw_icon(unit, "item/" .. item.name, item.quality, (column - middle) * step, y + row * ROW, SCALE)
    end
end

-- The items of an inventory, without places for empty slots if close = true. Adds their names to key
local function items_in(inventory, close, key)
    local list = {}
    for slot = 1, inventory and #inventory or 0 do
        local stack = inventory[slot]
        if stack.valid_for_read then
            local item = {name = stack.name, quality = stack.quality.name, place = close and #list + 1 or slot}
            list[#list + 1] = item
            key[#key + 1] = item.place .. item.name .. "/" .. item.quality
        end
    end
    key[#key + 1] = "|"
    return list
end

local function draw_icons(unit)
    local machine, state, key = unit.machine, unit.overlay, {}
    local recipe, quality
    if machine.type == "assembling-machine" or machine.type == "furnace" then recipe, quality = machine.get_recipe() end
    if recipe then key[1] = recipe.name .. "/" .. quality.name end
    local modules = items_in(machine.get_module_inventory(), true, key)
    local input = machine.type == "lab" and machine.get_inventory(defines.inventory.lab_input)
    local packs = input and items_in(input, false, key)

    key = table.concat(key, ",")
    if key == state.key then return end
    for _, icon in ipairs(state.icons) do icon.destroy() end
    state.key, state.icons = key, {}
    local layout = wagon_types[unit.name].icons or DEFAULT
    if recipe then
        local place = machine.prototype.icon_draw_specification
        draw_icon(unit, "recipe/" .. recipe.name, quality.name, place.shift.x or place.shift[1], place.shift.y or place.shift[2], place.scale)
    end
    draw_rows(unit, modules, #modules, layout.y, layout.columns or DEFAULT.columns, STEP, layout.up or DEFAULT.up)
    if packs then
        local place = layout.packs or DEFAULT.packs
        draw_rows(unit, packs, #input, place.y, place.columns, PACK_STEP, DEFAULT.up)
    end
end

-- For a wagon that a player can see and whose machine is parked. Runs in every round of work. now = true when the wagon was not seen before
function overlay.show(unit, now)
    local state = unit.overlay or {icons = {}}
    unit.overlay = state
    if now or not state.shown or game.tick >= state.next then
        state.next = game.tick + LOOK_TICKS
        draw_icons(unit)
    end
    if not state.shown then
        for _, icon in ipairs(state.icons) do icon.visible = true end
        state.shown = true
    end
    if unit.machine.type ~= "burner-generator" then return end
    local burns = unit.fx.running or (unit.fx.power or 0) > 0
    if burns and not state.light then
        state.light = rendering.draw_light{
            sprite = "utility/light_medium", color = LIGHT.color, intensity = LIGHT.intensity, scale = LIGHT.scale,
            target = unit.wagon, surface = unit.wagon.surface
        }
    end
    if state.light and state.light.visible ~= burns then state.light.visible = burns end
end

-- The machine is with its wagon again
function overlay.hide(unit)
    local state = unit.overlay
    if not (state and state.shown) then return end
    state.shown = false
    for _, icon in ipairs(state.icons) do icon.visible = false end
    if state.light then state.light.visible = false end
end

return overlay
