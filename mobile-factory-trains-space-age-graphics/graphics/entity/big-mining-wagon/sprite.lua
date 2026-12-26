-- Written by pack.py
return {
  body = {files = {"big-mining-wagon-1.png", "big-mining-wagon-2.png"}, width = 389, height = 351, line_length = 8, lines_per_file = 8, scale = 0.5, shift = {0.1328125, -1.0078125}},
  shadow = {files = {"big-mining-wagon-shadow-1.png"}, width = 191, height = 156, line_length = 8, lines_per_file = 16, scale = 1, shift = {0.703125, 0.0}},
  parts = {
    ["hub"] = {files = {"big-mining-wagon-hub-1.png", "big-mining-wagon-hub-2.png", "big-mining-wagon-hub-3.png"}, width = 110, height = 134, line_length = 32, lines_per_file = 16, scale = 0.5, shift = {0.0, -1.1875}, frame_count = 12, distance = 0, turn = false},
    ["cutter"] = {files = {"big-mining-wagon-cutter-1.png", "big-mining-wagon-cutter-2.png", "big-mining-wagon-cutter-3.png", "big-mining-wagon-cutter-4.png"}, width = 134, height = 134, line_length = 16, lines_per_file = 16, scale = 0.5, shift = {0.0, -1.0625}, frame_count = 8, distance = 116, turn = true},
    ["glow"] = {files = {"big-mining-wagon-glow-1.png"}, width = 190, height = 182, line_length = 16, lines_per_file = 8, scale = 0.5, shift = {0.0, -1.0}, frame_count = 1, distance = 100, turn = true, glow = true}
  },
  slope = {files = {"big-mining-wagon-slope-1.png", "big-mining-wagon-slope-2.png"}, width = 425, height = 451, line_length = 8, lines_per_file = 5, scale = 0.5, shift = {0.0390625, -0.4140625}},
  slope_shadow = {files = {"big-mining-wagon-slope-shadow-1.png"}, width = 178, height = 205, line_length = 8, lines_per_file = 10, scale = 1, shift = {0.84375, -0.015625}}
}
