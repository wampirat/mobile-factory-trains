-- Written by pack.py
return {
  body = {files = {"agricultural-wagon-1.png", "agricultural-wagon-2.png"}, width = 389, height = 358, line_length = 8, lines_per_file = 8, scale = 0.5, shift = {0.1328125, -1.0625}},
  shadow = {files = {"agricultural-wagon-shadow-1.png"}, width = 191, height = 156, line_length = 8, lines_per_file = 16, scale = 1, shift = {0.703125, 0.0}},
  parts = {
    ["fan"] = {files = {"agricultural-wagon-fan-1.png"}, width = 98, height = 89, line_length = 32, lines_per_file = 32, scale = 0.5, shift = {-0.03125, -1.0234375}, frame_count = 6, distance = 47, turn = true},
    ["glow"] = {files = {"agricultural-wagon-glow-1.png"}, width = 166, height = 149, line_length = 16, lines_per_file = 8, scale = 0.5, shift = {0.0, -0.8515625}, frame_count = 1, distance = 104, turn = true, glow = true}
  },
  slope = {files = {"agricultural-wagon-slope-1.png", "agricultural-wagon-slope-2.png"}, width = 425, height = 450, line_length = 8, lines_per_file = 5, scale = 0.5, shift = {0.0390625, -0.421875}},
  slope_shadow = {files = {"agricultural-wagon-slope-shadow-1.png"}, width = 179, height = 205, line_length = 8, lines_per_file = 10, scale = 1, shift = {0.859375, -0.015625}}
}
