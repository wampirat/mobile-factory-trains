-- Written by pack.py
return {
  body = {files = {"lightning-wagon-1.png", "lightning-wagon-2.png"}, width = 389, height = 361, line_length = 8, lines_per_file = 8, scale = 0.5, shift = {0.1328125, -1.0859375}},
  shadow = {files = {"lightning-wagon-shadow-1.png"}, width = 194, height = 156, line_length = 8, lines_per_file = 16, scale = 1, shift = {0.75, 0.0}},
  parts = {
    ["glow"] = {files = {"lightning-wagon-glow-1.png"}, width = 139, height = 235, line_length = 16, lines_per_file = 8, scale = 0.5, shift = {-0.0078125, -1.7421875}, frame_count = 1, distance = 0, turn = false, glow = true},
    ["end-glow"] = {files = {"lightning-wagon-end-glow-1.png"}, width = 172, height = 139, line_length = 16, lines_per_file = 8, scale = 0.5, shift = {0.0, -1.0234375}, frame_count = 1, distance = 112, turn = true, glow = true},
    ["arcs"] = {files = {"lightning-wagon-arcs-1.png", "lightning-wagon-arcs-2.png", "lightning-wagon-arcs-3.png", "lightning-wagon-arcs-4.png"}, width = 151, height = 223, line_length = 16, lines_per_file = 16, scale = 0.5, shift = {0.0234375, -1.9765625}, frame_count = 8, distance = 0, turn = false, glow = true}
  },
  slope = {files = {"lightning-wagon-slope-1.png", "lightning-wagon-slope-2.png"}, width = 426, height = 501, line_length = 8, lines_per_file = 5, scale = 0.5, shift = {0.03125, -0.8046875}},
  slope_shadow = {files = {"lightning-wagon-slope-shadow-1.png"}, width = 182, height = 205, line_length = 8, lines_per_file = 10, scale = 1, shift = {0.90625, -0.015625}}
}
