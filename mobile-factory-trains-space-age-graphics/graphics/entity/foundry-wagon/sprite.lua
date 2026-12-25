-- Written by pack.py
return {
  body = {files = {"foundry-wagon-1.png", "foundry-wagon-2.png"}, width = 395, height = 376, line_length = 8, lines_per_file = 8, scale = 0.5, shift = {0.1015625, -1.109375}},
  shadow = {files = {"foundry-wagon-shadow-1.png"}, width = 198, height = 158, line_length = 8, lines_per_file = 16, scale = 1, shift = {0.8125, 0.0}},
  parts = {
    ["ladle"] = {files = {"foundry-wagon-ladle-1.png", "foundry-wagon-ladle-2.png", "foundry-wagon-ladle-3.png", "foundry-wagon-ladle-4.png", "foundry-wagon-ladle-5.png"}, width = 160, height = 172, line_length = 16, lines_per_file = 16, scale = 0.5, shift = {0.0, -0.890625}, frame_count = 10, distance = 76, turn = true},
    ["metal"] = {files = {"foundry-wagon-metal-1.png", "foundry-wagon-metal-2.png", "foundry-wagon-metal-3.png", "foundry-wagon-metal-4.png", "foundry-wagon-metal-5.png"}, width = 160, height = 158, line_length = 16, lines_per_file = 16, scale = 0.5, shift = {0.0, -0.78125}, frame_count = 10, distance = 76, turn = true, hot = true},
    ["wheel"] = {files = {"foundry-wagon-wheel-1.png"}, width = 104, height = 120, line_length = 32, lines_per_file = 32, scale = 0.5, shift = {-0.03125, -0.984375}, frame_count = 8, distance = 163, turn = true},
    ["melt"] = {files = {"foundry-wagon-melt-1.png", "foundry-wagon-melt-2.png"}, width = 130, height = 122, line_length = 16, lines_per_file = 32, scale = 0.5, shift = {0.0, -0.9375}, frame_count = 8, distance = 0, turn = false, glow = true},
    ["glow"] = {files = {"foundry-wagon-glow-1.png"}, width = 174, height = 178, line_length = 16, lines_per_file = 8, scale = 0.5, shift = {0.0, -0.875}, frame_count = 1, distance = 130, turn = true, glow = true}
  },
  slope = {files = {"foundry-wagon-slope-1.png", "foundry-wagon-slope-2.png"}, width = 434, height = 460, line_length = 8, lines_per_file = 5, scale = 0.5, shift = {0.0, -0.46875}},
  slope_shadow = {files = {"foundry-wagon-slope-shadow-1.png"}, width = 185, height = 210, line_length = 8, lines_per_file = 10, scale = 1, shift = {0.953125, -0.03125}}
}
