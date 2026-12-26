-- What the game itself draws at a machine and what would be missing on the wagon while the machine is parked: in Alt mode the icons of
-- the recipe and the modules, and the light of what burns fuel. They follow the wagon by themselves, without the small steps aside of parts.align, which nobody
-- would see here and which would cost time for each of them in every tick. State in unit.overlay = {key, icons, light, shown}.
local overlay = {}

local RECIPE = {y = -0.3, scale = 1} -- in tiles from the middle of the wagon
local MODULES = {y = 0.75, scale = 0.5, step = 0.6, count = 8}
local LIGHT = {color = {1, 0.85, 0.6}, intensity = 0.6, scale = 1.5}

local function draw_icon(unit, sprite, x, y, scale)
    local objects = unit.overlay.icons
    for _, layer in ipairs({{"utility/entity_info_dark_background", "entity-info-icon"}, {sprite, "entity-info-icon-above"}}) do
        objects[#objects + 1] = rendering.draw_sprite{
            sprite = layer[1], render_layer = layer[2], x_scale = scale, y_scale = scale, only_in_alt_mode = true,
            target = {entity = unit.wagon, offset = {x, y}}, surface = unit.wagon.surface
        }
    end
end

-- The recipe and the modules of a machine, and one text for all of them
local function contents_of(machine)
    local crafts = machine.type == "assembling-machine" or machine.type == "furnace"
    local recipe = crafts and machine.get_recipe()
    local inventory, modules = machine.get_module_inventory(), {}
    for _, item in ipairs(inventory and inventory.get_contents() or {}) do
        for _ = 1, item.count do modules[#modules + 1] = item.name end
    end
    return recipe and recipe.name, modules, (recipe and recipe.name or "") .. "/" .. table.concat(modules, "/")
end

-- For a wagon that a player can see and whose machine is parked. Runs in every round of work
function overlay.show(unit)
    local machine, state = unit.machine, unit.overlay or {icons = {}}
    unit.overlay = state
    local recipe, modules, key = contents_of(machine)
    if key ~= state.key then
        for _, icon in ipairs(state.icons) do icon.destroy() end
        state.key, state.icons = key, {}
        if recipe then draw_icon(unit, "recipe/" .. recipe, 0, RECIPE.y, RECIPE.scale) end
        local count = math.min(#modules, MODULES.count)
        for i = 1, count do
            draw_icon(unit, "item/" .. modules[i], (i - (count + 1) / 2) * MODULES.step, recipe and MODULES.y or 0, MODULES.scale)
        end
    elseif not state.shown then
        for _, icon in ipairs(state.icons) do icon.visible = true end
    end
    state.shown = true
    if machine.type ~= "burner-generator" then return end
    local burns = unit.fx.running or (unit.fx.power or 0) > 0
    if burns and not state.light then
        state.light = rendering.draw_light{
            sprite = "utility/light_medium", color = LIGHT.color, intensity = LIGHT.intensity, scale = LIGHT.scale,
            target = unit.wagon, surface = unit.wagon.surface
        }
    end
    if state.light then state.light.visible = burns end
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
