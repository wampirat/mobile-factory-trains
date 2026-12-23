// The models. Included by render.cpp.
// a = mirrored in both axes, r = folded by a 180 degree turn at u = 0, s = the same at v = 0. Front must equal back.
struct P3 { V a, r, s; explicit P3(V p) : a{fabsf(p.x), fabsf(p.y), p.z}, r(p.x < 0 ? V{-p.x, -p.y, p.z} : p), s(p.y < 0 ? V{-p.x, -p.y, p.z} : p) {} };
// Skips a group of parts when the point is far from its bounding box
static bool nearBox(H& h, V p, V c, V b) { float g = box(p, c, b, 0); if (g > 12) { h.add(g, STEEL); return false; } return true; }
static float cylx(V p, V c, float r, float l, float rd = 1) { return cylz({p.z, p.y, p.x}, {c.z, c.y, c.x}, r, l, rd); }  // along the wagon
static float ball(V p, V c, float r) { return len(p - c) - r; }
static float ring(V p, V c, float R, float r) { p = p - c; return hypotf(hypotf(p.x, p.y) - R, p.z) - r; }
// Hanging cable from a to b, drop = how far its middle is below or above them
static float cable(V p, V a, V b, float drop, float r) {
  V m = (a + b) * .5f + V{0, 0, drop}, q = (a + m) * .5f + V{0, 0, drop * .25f}, s = (b + m) * .5f + V{0, 0, drop * .25f};
  return min(min(caps(p, a, q, r), caps(p, q, m, r)), min(caps(p, m, s, r), caps(p, s, b, r)));
}
static bool has(int k) { return part == WHOLE || part == k; }
static V spin(V p, V c, float an) { V d = p - c; float s = sinf(an), k = cosf(an); return {c.x + d.x * k - d.y * s, c.y + d.x * s + d.y * k, p.z}; }

// Steel deck with a coloured edge and straps down the sides of the wagon, around u = c
static void deck(H& h, V a, float c, float hu, float hv, int trim) {
  V q{fabsf(a.x - c), a.y, a.z};
  if (!nearBox(h, q, {0, 0, 88}, {hu + 6, 72, 40})) return;
  h.add(box(q, {0, 0, 113}, {hu, hv, 5}, 1.5f), STEEL);
  h.add(box(q, {hu, 0, 115}, {2.5f, hv + 1, 5.5f}), trim);
  h.add(box(q, {0, hv, 114}, {hu, 1.8f, 4}), trim);
  h.add(beam(q, {hu - 8, 33, 113}, {hu - 8, 66, 56}, 2.6f, 6), STEEL);
  h.add(beam(q, {hu - 8, 50, 86}, {hu - 8, 60, 68}, 4, 4.5f), trim);
}

// ---- Roboport: a tower with a round door in the middle, robots in cradles and a turning antenna on both ends
static const V HATCH{0, 0, 163}, MAST{166, 0, 158};
static const float NEST[] = {99, 138}, NEST_Z = 134;
static const int DOORS = 8, TURNS = 8;      // pictures: closed to open, and a quarter of a turn
static float opened() { return part == WHOLE ? 0 : 29.f * phase / (DOORS - 1); }
static float antennaAngle() { return part == WHOLE ? .4f : 1.5707963f * phase / TURNS; }
// Where the point of a moving part is while the part rests, for the texture
static V resting(V m, int) {
  if (part == DOOR || (part == WHOLE && hypotf(m.x, m.y) < 40)) return {m.x + (m.x > 0 ? -1 : 1) * opened(), m.y, m.z};
  if (m.x < 0) m = {-m.x, -m.y, m.z};
  return part == ANTENNA ? spin(m, MAST, antennaAngle()) : m;
}
// Like the construction robot of the game: a cream cup with a fan in its open top, grips below and a red light
static void robot(H& h, V p, V c) {
  V q = p - c, a{fabsf(q.x), fabsf(q.y), q.z};
  if (len(q) > 34) { h.add(len(q) - 24, CREAM + MOVING); return; }
  float r = hypotf(q.x, q.y), wide = 13 + q.z * .16f;
  h.add(max(max(r - wide, fabsf(q.z) - 9) * .95f, -max(r - 11.5f, 5 - q.z)), CREAM + MOVING);
  h.add(max(fabsf(r - 13.6f) - 1.7f, fabsf(q.z - 9) - 1.4f), CREAM + MOVING);
  h.add(max(fabsf(r - 12.6f) - .9f, fabsf(q.z + 3) - 1.2f), STEEL + MOVING);
  float an = atan2f(q.y, q.x) / 6.2831853f * 10; an -= roundf(an);
  h.add(max(max(fabsf(q.z - 6 - an * 2) - .8f, fabsf(an) - .3f), r - 11.5f) * .7f, BLADE + MOVING);
  h.add(cylz(q, {0, 0, 7.5f}, 3.6f, 2, 1), METAL + MOVING);
  h.add(box(a, {14, 0, 1}, {2.6f, 4, 5}, 1), STEEL + MOVING);
  h.add(caps(a, {13, 0, -4}, {10, 0, -14}, 1.7f), METAL + MOVING);
  h.add(ball(a, {0, 13.4f, 0}, 2), RED + MOVING);
}
// Arm with a contact, as on the corners of the roboport
static void arm(H& h, V a, V foot, V top) {
  for (int i = 0; i < 2; i++) { V o{i ? 5.f : -3.f, i ? -4.f : 4.f, 0}; h.add(beam(a, foot + o, top + o * .7f, 2.2f, 3), BLUE); }
  V d = norm(top - foot);
  h.add(caps(a, top - d * 8, top + d * 3, 4.6f), STEEL);
  h.add(caps(a, top + V{4, -3, 0}, top + V{6, -5, 11}, 2.1f), WHITE);
  h.add(caps(a, top + V{-3, 4, 0}, top + V{-3, 5, 11}, 2.1f), WHITE);
  h.add(cable(a, foot + V{-5, -4, 8}, top + V{-6, -5, 1}, -7, 1.4f), RED);
}
static H roboport(V p) {
  H h{1e9f, NONE}; P3 q(p); V a = q.a, r = q.r, s = q.s;
  deck(h, a, 0, 60, 38, YELLOW);
  if (nearBox(h, a, {0, 0, 146}, {78, 68, 50})) {
    // grey plinth with eight sides, then a yellow collar that narrows towards the door
    float oct = max(max(a.x - 47, a.y - 41), (a.x + a.y - 68) * .7071f);
    h.add(max(oct, fabsf(a.z - 126) - 13), METAL);
    float z = a.z - 139, in = z * .55f;
    float col = max(max(a.x - 45 + in, a.y - 39 + in), (a.x + a.y - 64 + in * 1.4f) * .7071f) * .87f;
    float shaft = hypotf(a.x, a.y) - 25;
    float dome = max(max(col, fabsf(a.z - 150) - 12), -shaft);
    h.add(dome, YELLOW);
    h.add(max(fabsf(shaft - 3) - 3.4f, fabsf(a.z - 163) - 2.6f), CREAM);             // rim
    h.add(max(max(shaft, a.z - 141), 130 - a.z), BLACK);                            // floor of the shaft
    h.add(max(fabsf(hypotf(a.x, a.y) - 15) - 1.2f, fabsf(a.z - 141.5f) - 1), LASER); // red lights in it
    for (int i = 0; i < 2; i++) h.add(ball(a, V{i ? 28.f : 0, i ? 0 : 28.f, 166}, 1.8f), STEEL);
    h.add(ball(a, {19.8f, 19.8f, 166}, 1.8f), STEEL);
    // seams of the collar, a machine room and pipes on both long sides
    h.add(beam(a, {27, 33, 140}, {23, 25, 160}, 1.6f, 2), STEEL);
    h.add(box(s, {-18, 43, 125}, {15, 7, 11}, 2), STEEL);
    for (int i = 0; i < 3; i++) h.add(box(s, {-18, 50, 119.f + i * 5}, {11, 1.4f, 1.2f}, .5f), BLACK);
    h.add(box(s, {17, 43, 122}, {12, 6, 8}, 2), YELLOW);
    for (int i = 0; i < 3; i++) h.add(caps(s, {8.f + i * 8, 47, 128}, {8.f + i * 8, 38, 141}, 2.2f), i == 1 ? COPPER : METAL);
    h.add(ball(s, {17, 49, 124}, 2.4f), LAMP);
    arm(h, a, {47, 34, 122}, {62, 50, 164});
    if (has(DOOR)) {
      // two halves that slide apart under the rim
      float gap = opened(), half = gap - a.x;
      float leaf = max(max(shaft + 1, fabsf(a.z - 160) - 1.8f), half + .7f);
      float rib = max(max(shaft + 1, fabsf(a.z - 161.5f) - 1.6f), fabsf(a.x - gap - 4) - 1.6f);
      h.add(leaf, METAL + MOVING);
      h.add(rib, YELLOW + MOVING);
      h.add(max(max(shaft + 1, fabsf(a.z - 161.5f) - 1), fabsf(fabsf(a.y) - 10) - 1), STEEL + MOVING);
    }
  }
  if (iconOnly) return h;
  deck(h, a, 122, 50, 32, YELLOW);
  if (nearBox(h, a, {122, 0, 140}, {58, 38, 38})) {
    // cradles, side rails and the mast
    for (float u : NEST) {
      V n{fabsf(a.x - u), a.y, a.z};
      h.add(max(cylz(n, {0, 0, 119}, 19, 3), -cylz(n, {0, 0, 122}, 14, 3, 0)), CREAM);
      h.add(cylz(n, {0, 0, 118}, 14, 1.4f), BLACK);
      h.add(caps(n, {0, 18, 118}, {0, 21, 131}, 2), STEEL);
      h.add(ball(n, {0, 21, 132}, 2.6f), COPPER);
    }
    h.add(caps(a, {82, 29, 126}, {160, 29, 126}, 1.8f), STEEL);
    for (int i = 0; i < 3; i++) h.add(caps(a, {82.f + i * 39, 29, 116}, {82.f + i * 39, 29, 126}, 1.6f), STEEL);
    h.add(cylz(a, {MAST.x, 0, 121}, 8, 4), STEEL);
    h.add(cylz(a, {MAST.x, 0, 136}, 3.4f, 14), METAL);
    h.add(cylz(a, {MAST.x, 0, 149}, 5, 2), COPPER);
    h.add(cable(r, {158, 6, 120}, {MAST.x, 3, 144}, -6, 1.3f), RED);
    if (has(ROBOTS)) {
      for (int i = 0; i < (part == WHOLE ? 2 : phase + 1); i++) robot(h, r, {NEST[i], 0, NEST_Z});
    }
    if (has(ANTENNA)) {
      V d = spin(r, MAST, antennaAngle()) - MAST; V e{fabsf(d.x), fabsf(d.y), d.z}; if (e.y > e.x) swap(e.x, e.y);
      h.add(cylz(d, {0, 0, 0}, 5.5f, 5, 2), METAL + MOVING);
      h.add(cylz(d, {0, 0, 6}, 3, 2), COPPER + MOVING);
      h.add(caps(e, {4, 0, 0}, {21, 0, 0}, 1.4f), WHITE + MOVING);
      for (int i = 0; i < 3; i++) h.add(cylx(e, {9.f + i * 5, 0, 0}, 4.2f - i * .8f, .9f, .4f), METAL + MOVING);
    }
  }
  return h;
}

// ---- Accumulators: three accumulators of the game that stand in the cargo wagon and come out through its roof, and a control panel on both sides
static const float PITCH = 128;
static const float UP = 22;                 // how much higher than on the ground an accumulator stands
static const V TIP{47, 48, 172 + UP};       // electrode of an accumulator, in its own coordinates
static const int LAMPS = 10;
// The panel lies on the sloped side of the wagon: x along the wagon, y up the slope, z out of it
static const float LAMP_Z = 86;             // height of the middle of the panel
static V onPanel(V s) { V d{s.x, s.y - 52, s.z - LAMP_Z}; return {d.x, d.z * .866f - d.y * .5f, d.y * .866f + d.z * .5f}; }
static const float LAMP_STEP = 6.4f;
static int lampOf(V m) { return (int)cl(roundf((m.y < 0 ? -m.x : m.x) / LAMP_STEP + 4.5f), 0, LAMPS - 1); }
static V inBlock(V p) { return {p.x - PITCH * cl(roundf(p.x / PITCH), -1, 1), p.y, p.z}; }
static void accumulator(H& h, V p) {
  P3 q(p); V a = q.a, r = q.r;
  if (!nearBox(h, a, {0, 0, 128}, {58, 72, 72})) return;
  if (iconOnly) h.add(box(a, {0, 0, 76}, {54, 50, 4}, 1.5f), STEEL);
  else deck(h, a, 0, 55, 50, BLUE);
  // four cells with a cap and a contact, and a collar where they come out
  V c{a.x - 25, a.y - 24, a.z};
  float foot = iconOnly ? 78 : 108;  // in the wagon nothing shows below the roof
  h.add(cylz(c, {0, 0, (foot + 138 + UP) / 2}, 23.5f, (138 + UP - foot) / 2, 3), BATTERY);
  h.add(cylz(c, {0, 0, iconOnly ? 84.f : 120.f}, 24.6f, 2, .8f), STEEL);
  a.z -= UP; r.z -= UP; c.z -= UP;
  h.add(cylz(c, {0, 0, 138}, 21.5f, 2.6f, 2), CAP);
  h.add(cylz(c, {0, 0, 143}, 9, 4, 3), BLADE);
  h.add(cylz(c, {0, 0, 149}, 5, 3, 1.5f), STEEL);
  // the bar in the middle with cables to the contacts
  h.add(box(a, {0, 0, 145}, {5, 34, 3.5f}, 1.5f), WHITE);
  h.add(box(a, {0, 24, 149}, {7.5f, 4, 3}, 1), WHITE);
  h.add(box(a, {0, 7, 149}, {7.5f, 4, 3}, 1), METAL);
  h.add(cable(r, {5, 24, 150}, {25, 24, 151}, 9, 1.7f), YELLOW);
  h.add(cable(r, {5, -7, 150}, {25, -24, 151}, 8, 1.7f), RED);
  h.add(cable(r, {5, 7, 150}, {25, 24, 151}, 6, 1.7f), YELLOW);
  // electrodes on the corners
  h.add(beam(a, {51, 47, iconOnly ? 78 - UP : 92.f}, {51, 50, 138}, 2.4f, 2.4f), BLADE);
  h.add(caps(a, {51, 50, 138}, {47, 48, 154}, 2.6f), COPPER);
  h.add(caps(a, {47, 48, 152}, {47, 48, 168}, 2.6f), WHITE);
  for (int i = 0; i < 3; i++) h.add(cylz(a, {47, 48, 154.f + i * 5}, 4.6f, 1.2f, .6f), WHITE);
  h.add(ball(a, {47, 48, 172}, 4), WHITE);
}
// Like the panels of the other wagons: a worn frame around a dark face, with the ten lamps of the charge, dials, buttons and a lever
static void panel(H& h, V s) {
  V p = onPanel(s), a{fabsf(p.x), fabsf(p.y), p.z};
  if (!nearBox(h, p, {0, 4, 4}, {44, 32, 14})) return;
  h.add(max(box(p, {0, 0, 4}, {41.5f, 22.5f, 7}, 2.5f), -box(p, {0, 0, 12}, {36.5f, 17.5f, 5}, 1)), PANEL);
  h.add(box(p, {0, 0, 3}, {37, 18, 4.4f}, .5f), BLACK);
  h.add(cylz(a, {39.2f, 20.2f, 11}, 1.3f, .8f, .4f), STEEL);                                        // screws
  for (int i = -1; i <= 1; i += 2) h.add(caps(p, {i * 27.f, 19, 3}, {i * 27.f, 34, -2}, 2.8f), STEEL);  // it hangs on the deck
  // the lamps in a frame
  h.add(max(box(p, {0, 7, 8}, {35.5f, 9.6f, 2.2f}, .8f), -box(p, {0, 7, 10}, {33.2f, 7.6f, 4}, 0)), METAL);
  h.add(box(p, {(lampOf({p.x, 1, 0}) - 4.5f) * LAMP_STEP, 7, 8.4f}, {2.5f, 6.8f, 1.4f}, .6f), GAUGE);
  for (int i = 0; i < 2; i++) {
    V c{-27.f + i * 15, -9.5f, 8};
    h.add(cylz(p, c, 6, 1.6f, .6f), METAL); h.add(cylz(p, c, 4.7f, 2, .3f), CREAM);
    h.add(caps(p, c + V{0, -1.5f, 2.4f}, c + V{i ? 2.6f : -2.4f, 2.2f, 2.4f}, .7f), RED);
  }
  h.add(cylz(p, {3, -9.5f, 8.5f}, 2.9f, 2.4f, 1), RED);
  h.add(cylz(p, {12, -9.5f, 8.5f}, 2.9f, 2.4f, 1), YELLOW);
  h.add(box(p, {26, -9.5f, 7.5f}, {3, 6, 1.4f}, .5f), METAL);
  h.add(caps(p, {26, -12, 8}, {26, -7, 14}, 1.5f), STEEL);
  h.add(ball(p, {26, -7, 14}, 2.6f), RED);
}
static H accumulators(V p) {
  H h{1e9f, NONE};
  accumulator(h, iconOnly ? p : inBlock(p));
  if (iconOnly) return h;
  P3 q(p); V a = q.a, s = q.s;
  panel(h, s);
  // cable ducts between the accumulators
  h.add(box(a, {64, 0, 113}, {12, 9, 5}, 2), STEEL);
  h.add(caps(a, {50, 20, 116}, {78, 20, 116}, 2.6f), COPPER);
  h.add(caps(a, {50, 28, 115}, {78, 28, 115}, 2.2f), RED);
  return h;
}

// Sheets of the moving parts: canvas, number of pictures, the point in its middle. full = 128 directions of the full turn, for a part of the front end
struct Part { const char* name; int part, w, h, n; V at; bool full; };
static const Part PARTS[] = {
  {"door", DOOR, 72, 60, DOORS, HATCH, false},
  {"antenna", ANTENNA, 64, 56, TURNS, MAST, true},
  {"robots", ROBOTS, 112, 104, 2, {118, 0, NEST_Z}, true}
};
