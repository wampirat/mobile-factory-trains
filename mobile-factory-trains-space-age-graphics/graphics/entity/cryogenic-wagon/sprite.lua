-- Written by pack.py
return {
  body = {files = {"cryogenic-wagon-1.png", "cryogenic-wagon-2.png"}, width = 389, height = 370, line_length = 8, lines_per_file = 8, scale = 0.5, shift = {0.1328125, -1.15625}},
  shadow = {files = {"cryogenic-wagon-shadow-1.png"}, width = 197, height = 156, line_length = 8, lines_per_file = 16, scale = 1, shift = {0.796875, 0.0}},
  parts = {
    ["pump"] = {files = {"cryogenic-wagon-pump-1.png"}, width = 117, height = 126, line_length = 32, lines_per_file = 32, scale = 0.5, shift = {0.0859375, -1.09375}, frame_count = 8, distance = 150, turn = true},
    ["swirl"] = {files = {"cryogenic-wagon-swirl-1.png", "cryogenic-wagon-swirl-2.png", "cryogenic-wagon-swirl-3.png"}, width = 140, height = 120, line_length = 16, lines_per_file = 32, scale = 0.5, shift = {0.03125, -1.265625}, frame_count = 12, distance = 0, turn = false, glow = true},
    ["glow"] = {files = {"cryogenic-wagon-glow-1.png"}, width = 143, height = 162, line_length = 16, lines_per_file = 8, scale = 0.5, shift = {-0.0546875, -1.203125}, frame_count = 1, distance = 112, turn = true, glow = true},
    ["panel"] = {files = {"cryogenic-wagon-panel-1.png", "cryogenic-wagon-panel-2.png"}, width = 213, height = 122, line_length = 16, lines_per_file = 32, scale = 0.5, shift = {-0.0078125, -0.484375}, frame_count = 8, distance = 0, turn = false, glow = true}
  },
  slope = {files = {"cryogenic-wagon-slope-1.png", "cryogenic-wagon-slope-2.png"}, width = 432, height = 460, line_length = 8, lines_per_file = 5, scale = 0.5, shift = {0.0, -0.484375}},
  slope_shadow = {files = {"cryogenic-wagon-slope-shadow-1.png"}, width = 185, height = 205, line_length = 8, lines_per_file = 10, scale = 1, shift = {0.953125, -0.015625}}
}
