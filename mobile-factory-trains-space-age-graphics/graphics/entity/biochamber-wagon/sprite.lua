-- Written by pack.py
return {
  body = {files = {"biochamber-wagon-1.png", "biochamber-wagon-2.png"}, width = 389, height = 353, line_length = 8, lines_per_file = 8, scale = 0.5, shift = {0.1328125, -1.0234375}},
  shadow = {files = {"biochamber-wagon-shadow-1.png"}, width = 191, height = 156, line_length = 8, lines_per_file = 16, scale = 1, shift = {0.703125, 0.0}},
  parts = {
    ["stirrer"] = {files = {"biochamber-wagon-stirrer-1.png", "biochamber-wagon-stirrer-2.png"}, width = 108, height = 107, line_length = 32, lines_per_file = 32, scale = 0.5, shift = {0.0, -0.9609375}, frame_count = 12, distance = 84, turn = true},
    ["fan"] = {files = {"biochamber-wagon-fan-1.png"}, width = 104, height = 99, line_length = 32, lines_per_file = 32, scale = 0.5, shift = {0.078125, -1.1328125}, frame_count = 6, distance = 142, turn = true},
    ["brew"] = {files = {"biochamber-wagon-brew-1.png", "biochamber-wagon-brew-2.png", "biochamber-wagon-brew-3.png", "biochamber-wagon-brew-4.png", "biochamber-wagon-brew-5.png", "biochamber-wagon-brew-6.png"}, width = 141, height = 157, line_length = 16, lines_per_file = 16, scale = 0.5, shift = {-0.0078125, -1.1171875}, frame_count = 12, distance = 0, turn = false, glow = true}
  },
  slope = {files = {"biochamber-wagon-slope-1.png", "biochamber-wagon-slope-2.png"}, width = 425, height = 450, line_length = 8, lines_per_file = 5, scale = 0.5, shift = {0.0390625, -0.421875}},
  slope_shadow = {files = {"biochamber-wagon-slope-shadow-1.png"}, width = 178, height = 205, line_length = 8, lines_per_file = 10, scale = 1, shift = {0.84375, -0.015625}}
}
