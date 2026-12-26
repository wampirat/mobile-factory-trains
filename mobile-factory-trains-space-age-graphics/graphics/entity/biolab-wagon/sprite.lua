-- Written by pack.py
return {
  body = {files = {"biolab-wagon-1.png", "biolab-wagon-2.png"}, width = 389, height = 353, line_length = 8, lines_per_file = 8, scale = 0.5, shift = {0.1328125, -1.0234375}},
  shadow = {files = {"biolab-wagon-shadow-1.png"}, width = 193, height = 156, line_length = 8, lines_per_file = 16, scale = 1, shift = {0.734375, 0.0}},
  parts = {
    ["rotor"] = {files = {"biolab-wagon-rotor-1.png", "biolab-wagon-rotor-2.png"}, width = 129, height = 123, line_length = 16, lines_per_file = 32, scale = 0.5, shift = {0.0546875, -1.2890625}, frame_count = 8, distance = 96, turn = true},
    ["flare"] = {files = {"biolab-wagon-flare-1.png", "biolab-wagon-flare-2.png", "biolab-wagon-flare-3.png", "biolab-wagon-flare-4.png"}, width = 129, height = 134, line_length = 16, lines_per_file = 16, scale = 0.5, shift = {0.0546875, -1.203125}, frame_count = 8, distance = 96, turn = true, glow = true},
    ["crown"] = {files = {"biolab-wagon-crown-1.png"}, width = 126, height = 112, line_length = 32, lines_per_file = 32, scale = 0.5, shift = {0.0, -1.8125}, frame_count = 8, distance = 0, turn = false},
    ["crown-flare"] = {files = {"biolab-wagon-crown-flare-1.png", "biolab-wagon-crown-flare-2.png"}, width = 138, height = 126, line_length = 16, lines_per_file = 32, scale = 0.5, shift = {0.0, -1.703125}, frame_count = 8, distance = 0, turn = false, glow = true},
    ["fan"] = {files = {"biolab-wagon-fan-1.png"}, width = 109, height = 103, line_length = 32, lines_per_file = 32, scale = 0.5, shift = {0.0859375, -1.1015625}, frame_count = 6, distance = 146, turn = true},
    ["mind"] = {files = {"biolab-wagon-mind-1.png", "biolab-wagon-mind-2.png", "biolab-wagon-mind-3.png", "biolab-wagon-mind-4.png"}, width = 152, height = 152, line_length = 16, lines_per_file = 16, scale = 0.5, shift = {0.03125, -1.046875}, frame_count = 8, distance = 0, turn = false, glow = true},
    ["glow"] = {files = {"biolab-wagon-glow-1.png"}, width = 159, height = 120, line_length = 16, lines_per_file = 8, scale = 0.5, shift = {-0.0234375, -0.984375}, frame_count = 1, distance = 120, turn = true, glow = true},
    ["panel"] = {files = {"biolab-wagon-panel-1.png", "biolab-wagon-panel-2.png"}, width = 215, height = 112, line_length = 16, lines_per_file = 32, scale = 0.5, shift = {0.0078125, -0.40625}, frame_count = 8, distance = 0, turn = false, glow = true}
  },
  slope = {files = {"biolab-wagon-slope-1.png", "biolab-wagon-slope-2.png"}, width = 425, height = 450, line_length = 8, lines_per_file = 5, scale = 0.5, shift = {0.0390625, -0.421875}},
  slope_shadow = {files = {"biolab-wagon-slope-shadow-1.png"}, width = 180, height = 205, line_length = 8, lines_per_file = 10, scale = 1, shift = {0.875, -0.015625}}
}
