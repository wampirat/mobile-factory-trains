-- An ore that needs another fluid than uranium
local ore = table.deepcopy(data.raw.resource["uranium-ore"])
ore.name = "test-wet-ore"
ore.autoplace = nil
ore.minable.required_fluid = "water"
ore.minable.result = "stone"
data:extend({ore})
