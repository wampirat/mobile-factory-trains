-- What recipes need. The game makes new tables each time it is asked, and nothing of this changes while it runs, so it need not be saved.
local recipes = {}

local known = {}

-- {time, items = ingredients that are items, fluids = the others by name}
function recipes.get(recipe)
    local name = recipe.name
    local found = known[name]
    if not found then
        found = {time = recipe.energy, items = {}, fluids = {}}
        for _, ingredient in pairs(recipe.ingredients) do
            if ingredient.type == "fluid" then found.fluids[ingredient.name] = ingredient else table.insert(found.items, ingredient) end
        end
        known[name] = found
    end
    return found
end

return recipes
