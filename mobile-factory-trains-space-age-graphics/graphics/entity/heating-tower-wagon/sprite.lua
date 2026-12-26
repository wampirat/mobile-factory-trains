-- Written by pack.py
return {
  body = {files = {"heating-tower-wagon-1.png", "heating-tower-wagon-2.png"}, width = 389, height = 360, line_length = 8, lines_per_file = 8, scale = 0.5, shift = {0.1328125, -1.078125}},
  shadow = {files = {"heating-tower-wagon-shadow-1.png"}, width = 195, height = 156, line_length = 8, lines_per_file = 16, scale = 1, shift = {0.765625, 0.0}},
  parts = {
    ["wheel"] = {files = {"heating-tower-wagon-wheel-1.png", "heating-tower-wagon-wheel-2.png", "heating-tower-wagon-wheel-3.png", "heating-tower-wagon-wheel-4.png", "heating-tower-wagon-wheel-5.png"}, width = 148, height = 138, line_length = 16, lines_per_file = 16, scale = 0.5, shift = {0.078125, -1.0625}, frame_count = 10, distance = 146, turn = true},
    ["fire"] = {files = {"heating-tower-wagon-fire-1.png", "heating-tower-wagon-fire-2.png", "heating-tower-wagon-fire-3.png", "heating-tower-wagon-fire-4.png"}, width = 135, height = 144, line_length = 16, lines_per_file = 16, scale = 0.5, shift = {-0.0078125, -1.359375}, frame_count = 8, distance = 0, turn = false, glow = true},
    ["glow"] = {files = {"heating-tower-wagon-glow-1.png"}, width = 148, height = 171, line_length = 16, lines_per_file = 8, scale = 0.5, shift = {-0.046875, -0.8828125}, frame_count = 1, distance = 90, turn = true, glow = true},
    ["flame"] = {files = {"heating-tower-wagon-flame-1.png", "heating-tower-wagon-flame-2.png", "heating-tower-wagon-flame-3.png", "heating-tower-wagon-flame-4.png", "heating-tower-wagon-flame-5.png", "heating-tower-wagon-flame-6.png"}, width = 144, height = 132, line_length = 16, lines_per_file = 16, scale = 0.5, shift = {-0.046875, -2.03125}, frame_count = 12, distance = 78, turn = true, glow = true}
  },
  slope = {files = {"heating-tower-wagon-slope-1.png", "heating-tower-wagon-slope-2.png"}, width = 427, height = 453, line_length = 8, lines_per_file = 5, scale = 0.5, shift = {0.0234375, -0.4296875}},
  slope_shadow = {files = {"heating-tower-wagon-slope-shadow-1.png"}, width = 182, height = 205, line_length = 8, lines_per_file = 10, scale = 1, shift = {0.90625, -0.015625}}
}
