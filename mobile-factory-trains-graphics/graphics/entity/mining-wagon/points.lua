-- Points of the 3D model, 64 units per tile. Written by hand: change them together with the model.
return {
  belt = {distance = 101, height = 152, middle = 80}, -- end of a conveyor, and the middle of its sheet along the wagon
  bin = {rim = 138, middle = 125, half_length = 39.5, half_width = 26.5}, -- opening of a bin; middle is also the middle of the ore sheet
  ore = {lowest = 113, rise = 31} -- height of the ore in a bin: nearly empty, and how much higher when full
}
