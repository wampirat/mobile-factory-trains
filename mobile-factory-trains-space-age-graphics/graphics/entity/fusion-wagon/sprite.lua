-- Written by pack.py
return {
  body = {files = {"fusion-wagon-1.png", "fusion-wagon-2.png"}, width = 389, height = 354, line_length = 8, lines_per_file = 8, scale = 0.5, shift = {0.1328125, -1.03125}},
  shadow = {files = {"fusion-wagon-shadow-1.png"}, width = 191, height = 156, line_length = 8, lines_per_file = 16, scale = 1, shift = {0.703125, 0.0}},
  parts = {
    ["turbine"] = {files = {"fusion-wagon-turbine-1.png"}, width = 96, height = 96, line_length = 32, lines_per_file = 32, scale = 0.5, shift = {0.0, -1.09375}, frame_count = 8, distance = 134, turn = true},
    ["collar"] = {files = {"fusion-wagon-collar-1.png"}, width = 106, height = 99, line_length = 32, lines_per_file = 32, scale = 0.5, shift = {0.0, -1.6015625}, frame_count = 8, distance = 0, turn = false},
    ["collar-shine"] = {files = {"fusion-wagon-collar-shine-1.png"}, width = 108, height = 108, line_length = 32, lines_per_file = 32, scale = 0.5, shift = {0.0, -1.53125}, frame_count = 8, distance = 0, turn = false, glow = true},
    ["plasma"] = {files = {"fusion-wagon-plasma-1.png", "fusion-wagon-plasma-2.png", "fusion-wagon-plasma-3.png", "fusion-wagon-plasma-4.png", "fusion-wagon-plasma-5.png", "fusion-wagon-plasma-6.png"}, width = 220, height = 193, line_length = 16, lines_per_file = 16, scale = 0.5, shift = {0.03125, -0.9765625}, frame_count = 12, distance = 0, turn = false, glow = true},
    ["glow"] = {files = {"fusion-wagon-glow-1.png"}, width = 152, height = 126, line_length = 16, lines_per_file = 8, scale = 0.5, shift = {0.03125, -0.9375}, frame_count = 1, distance = 132, turn = true, glow = true},
    ["panel"] = {files = {"fusion-wagon-panel-1.png", "fusion-wagon-panel-2.png"}, width = 214, height = 111, line_length = 16, lines_per_file = 32, scale = 0.5, shift = {0.0, -0.3984375}, frame_count = 8, distance = 0, turn = false, glow = true}
  },
  slope = {files = {"fusion-wagon-slope-1.png", "fusion-wagon-slope-2.png"}, width = 425, height = 451, line_length = 8, lines_per_file = 5, scale = 0.5, shift = {0.0390625, -0.4296875}},
  slope_shadow = {files = {"fusion-wagon-slope-shadow-1.png"}, width = 179, height = 205, line_length = 8, lines_per_file = 10, scale = 1, shift = {0.859375, -0.015625}}
}
