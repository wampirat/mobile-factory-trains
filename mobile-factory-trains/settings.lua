-- Without the frost graphics nothing freezes, see data-final-fixes.lua
if mods["mobile-factory-trains-frost-graphics"] then
  data:extend({{type = "bool-setting", name = "mobile-factory-trains-freezing", setting_type = "runtime-global", default_value = true}})
end
