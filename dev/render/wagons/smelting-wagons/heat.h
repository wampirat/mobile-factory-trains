// The two smelting wagons: grate windows on both sides that glow while working, fans on the electric one, chimneys on the burner one.
// HEAT and EMBER are drawn cold here; the glowing version comes from the "fire" mode. MOVING parts are turned by `turn`.
static float rrect(float x, float y, float hx, float hy, float r) {
  float a = fabsf(x) - hx + r, b = fabsf(y) - hy + r;
  return hypotf(max(a, 0.f), max(b, 0.f)) + min(max(a, b), 0.f) - r;
}
// Window lying on the sloped side of the wagon, between the straps
static void grateWindow(H& h, V a, bool electric) {
  const V n{0, .866f, .5f}, t{0, -.5f, .866f}, o{0, 44.4f, 84};
  V q = a - o; float x = a.x, y = dot(q, t), d = dot(q, n);
  float g = max(max(x - 46, fabsf(y) - 24), fabsf(d) - 10); if (g > 10) { h.add(g, STEEL); return; }
  float in = rrect(x, y, 34, 13, electric ? 7 : 3);
  h.add(max(max(rrect(x, y, 42, 21, 7), fabsf(d) - 3), -in), STEEL);
  if (!electric) h.add(max(max(max(rrect(x, y, 37.5f, 16.5f, 5), -in), d - 8.5f + .5f * max(0.f, -in - 1)), -d), STEEL);  // deep mouth of the firebox
  h.add(max(max(in, d - .5f), -4 - d), electric ? HEAT : EMBER);
  h.add(max(max(max(rrect(x, y, 38, 17, electric ? 9 : 5), -in), d - 5), -d), electric ? METAL : STEEL);
  // bolts around the frame
  float kx = x - 11.f * roundf(min(x / 11.f, 3.f));
  h.add(len({kx, fabsf(y) - 19.f, d - 3}) - 1.2f, METAL);
  if (electric) {  // two thin rods along the window
    h.add(max(hypotf(fabsf(y) - 5.f, d - 3.6f) - 1.1f, x - 35), METAL);
  } else {  // cast grate: slim upright bars that hold the coal back, with a rail; above it the fire is open
    float bx = x - 9.f * roundf(min(x / 9.f, 3.f));
    h.add(max(hypotf(bx, d - 6.f) - 1.15f, max(y + 1.5f, -14 - y)), BLACK);
    h.add(max(hypotf(y + 2.f, d - 6.f) - 1.3f, x - 34.5f), BLACK);
  }
}

// Chute from a bin down into the side of the furnace: (u0, z0) = bottom, (u1, z1) = top, half width 13. The ore on it slides by one
// cell of three lumps per loop, so the loop has no seam
static thread_local V lumpAt;  // the place on the lump of sliding ore that chute() found nearest, for its texture
static void chute(H& h, V a, V r, float u0, float z0, float u1, float z1, int trim) {
  float g = box(a, {(u0 + u1) / 2, 0, (z0 + z1) / 2 + 4}, {(u1 - u0) / 2 + 6, 18, (z1 - z0) / 2 + 12}, 0); if (g > 10) { h.add(g, STEEL); return; }
  h.add(beam(a, {u0, 0, z0}, {u1, 0, z1}, 13, 1.6f), STEEL);
  h.add(beam(a, {u0 + 5, 13, z0 + 4.5f}, {u1, 13, z1 + 3}, 1.8f, 4.5f), trim);
  if (!showOre || oreOnly) return;  // a layer of its own, not shown on ramps
  const float C = 15; float L = hypotf(u1 - u0, z1 - z0), cu = (u1 - u0) / L, cz = (z1 - z0) / L;
  V q{(r.x - u0) * cu + (r.z - z0) * cz, r.y, (r.z - z0) * cu - (r.x - u0) * cz};  // along, across, above the floor
  static const float K3[4][4] = {{.10f, -7.2f, 4.6f, 1}, {.42f, 1.2f, 5.2f, 2}, {.62f, 8.0f, 4.3f, 3}, {.93f, -3.f, 4.0f, 4}};  // place in the cell, across, size
  float e = 1e9f, s = q.x + C * flow;
  for (auto& k : K3) {
    float x = s - C * k[0]; x -= C * roundf(x / C);
    V n{x, q.y - k[1], q.z - k[2] * .8f - 1.4f}; float b = k[3];
    float cut = max(fabsf(n.x * .8f + n.y * (b > 2 ? -.6f : .6f)), max(fabsf(n.y * .8f - n.z * .6f), fabsf(n.z * .8f + n.x * .5f)));
    float dist = max(len(n) - k[2], cut - k[2] * .82f);
    if (dist < e) { e = dist; lumpAt = n + V{b * 40, 0, 0}; }
  }
  h.add(max(max(e, 2 - q.x), q.x - L + 1) * .8f, POUR);
}
// Tall container for the ore: heaped at the open top, with an outlet low in the wall that faces the furnace. The chute starts inside,
// so the sliding ore comes out of the dark and never meets the still heap. c, hu, hv = place and half sizes, top = height, out = floor of the outlet
static void container(H& h, V a, V r, float c, float hu, float hv, float top, float out) {
  float g = box(a, {c, 0, (112 + top) / 2}, {hu + 5, hv + 6, (top - 112) / 2 + 6}, 0); if (g > 10) { h.add(g, STEEL); return; }
  V o{fabsf(a.x - c), a.y, a.z}; float mid = (111 + top) / 2, half = (top - 111) / 2;
  float in = max(max(o.x - hu + 3, o.y - hv + 3), out - 6 - a.z);
  float outlet = box(a, {c - hu, 0, out + 9}, {8, 11.5f, 10}, 0);
  h.add(max(max(max(max(o.x - hu, o.y - hv), fabsf(a.z - mid) - half), -in), -outlet), STEEL);
  h.add(max(max(max(o.x - hu - 3, o.y - hv - 3), fabsf(a.z - top) - 2.6f), -max(o.x - hu + 3.5f, o.y - hv + 3.5f)), YELLOW);  // rim
  h.add(box(o, {hu, hv, mid}, {2.6f, 2.6f, half}), YELLOW);  // corner posts
  h.add(max(max(max(o.x - hu - 1.8f, o.y - hv - 1.8f), fabsf(a.z - out - 24) - 1.8f), -in), STEEL);  // hoop above the outlet
  for (int i = 0; i < 2; i++) if (i * 2 * hu / 3 < hu - 6) h.add(box(o, {i ? hu * .62f : 0, hv, mid}, {1.8f, 2, half}), METAL);  // ribs on the long sides
  h.add(max(box(a, {c - hu, 0, out + 9}, {2.6f, 15, 13}), -outlet), YELLOW);  // frame of the outlet
  h.add(beam(a, {c, hv, 113}, {c, 47, 82}, 2.4f, 7), STEEL);
  h.add(box(a, {c, 0, 109}, {hu + 3, hv + 3, 4}), STEEL);
  if (showOre && in < 12) h.add(max(lumps(r, {c, 0}, hu, hv, top - 1, 7), max(o.x - hu + 3, o.y - hv + 3)) * .8f, ORE);
}
static H burner(V p) {
  H h{1e9f, NONE}; P3 q(p); V a = q.a;
  if (!iconOnly) {
    container(h, a, q.r, 128, 32, 27, 172, 139); grateWindow(h, a, false);
    chute(h, a, q.r, 38, 121, 109, 143, YELLOW);
  }
  deck(h, a, 0, 57, 36, YELLOW);
  if (nearBox(h, p, {0, 0, 165}, {58, 42, 58})) {
    // brick furnace with a mouth on both sides and two chimneys
    float taper = (p.z - 118) * .16f, body = max(max(a.x + taper - 44, a.y + taper - 32) * .97f, fabsf(p.z - 138) - 21);
    float mouth = max(max(hypotf(a.x, max(p.z - 128, 0.f)) - 15, 119 - p.z), 24 - a.y);
    float inlet = box(a, {44, 0, 131}, {9, 12, 10});  // where the ore falls in
    h.add(max(max(body, -mouth), -inlet), BRICK);
    h.add(box(a, {34, 0, 131}, {1.5f, 14, 12}), BLACK);
    h.add(max(box(a, {42, 0, 132}, {2.5f, 16, 14}), -box(a, {42, 0, 130}, {6, 12, 12})), STEEL);
    h.add(box(a, {0, 20, 130}, {17, 5, 14}), EMBER);
    float arch = max(max(fabsf(hypotf(a.x, max(p.z - 128, 0.f)) - 16.5f) - 2.2f, 118 - p.z), fabsf(a.y - 31) - 3);
    h.add(arch, STEEL);
    for (int i = -1; i <= 1; i++) h.add(caps({p.x, a.y, p.z}, {i * 8.f, 30, 118}, {i * 8.f, 30, 127}, .9f), BLACK);
    h.add(caps(a, {0, 30, 127}, {15, 30, 127}, 1), BLACK);
    h.add(box(a, {0, 0, 160}, {39, 27, 3}, 1.5f), STEEL);
    h.add(box(a, {39, 24, 138}, {4, 4, 21}), STEEL);
    h.add(max(cylz(a, {21, 0, 183}, 11, 24), -cylz(a, {21, 0, 200}, 8, 12)), STEEL);
    h.add(max(cylz(a, {21, 0, 205}, 13, 3.5f), -cylz(a, {21, 0, 205}, 8, 9)), YELLOW);
    h.add(cylz(a, {21, 0, 170}, 13, 3), METAL);
    h.add(cylz(a, {21, 0, 194}, 8, 3), EMBER);
    h.add(cylx(a, {0, 0, 178}, 4, 21), METAL);
  }
  return h;
}

// Five blades on each fan; the picture repeats after 72 degrees
static void fans(H& h, V p) {
  V r = P3(p).r; float X = r.x - 22, ro = hypotf(X, r.y);
  float g = max(ro - 15, fabsf(p.z - 161.5f) - 3); if (g > 8) { h.add(g, METAL + MOVING); return; }
  float an = atan2f(r.y, X) - turn;
  float pitch = 1.1f * sinf(an * 5), bl = fabsf(sinf(an * 2.5f)) * ro * .35f - 2.4f;
  h.add(max(max(bl, ro - 14.3f), fabsf(p.z - 161.5f - pitch) - 1.1f) * .6f, METAL + MOVING);
  h.add(cylz(r, {22, 0, 162}, 4.5f, 2.5f), YELLOW + MOVING);
}
// The place on a moving part where it was at rest, for its texture. Otherwise the dirt stays in place while the part moves, and the part
// seems to shimmer. A part whose loop is shorter than a full turn repeats its dirt, mirrored so that there is no seam
static V fanAtRest(V m) {
  const float side = m.x < 0 ? -1.f : 1.f, X = m.x * side - 22, Y = m.y * side, ro = hypotf(X, Y), step = 6.2831853f / 5;
  float an = atan2f(Y, X) - turn; an = fabsf(an - step * roundf(an / step));
  return {(22 + ro * cosf(an)) * side, ro * sinf(an) * side, m.z};
}
static H furnace(V p) {
  H h{1e9f, NONE}; P3 q(p); V a = q.a;
  if (!iconOnly) grateWindow(h, a, true);
  deck(h, a, 0, 57, 36, YELLOW);
  if (nearBox(h, p, {0, 0, 145}, {58, 42, 36})) {
    float ch = max(max(a.x - 48, a.y - 32), (a.x - 48 + p.z - 158) * .707f + 5);
    h.add(max(max(ch, fabsf(p.z - 138) - 20), (a.y - 32 + p.z - 158) * .707f + 4), WHITE);
    // heater slots on the sides
    h.add(box(a, {0, 32, 134}, {32, 2, 10}), BLACK);
    float bx = a.x - 7 * roundf(a.x / 7); if (a.x < 30) h.add(max(fabsf(bx) - 1.6f, box(a, {0, 34, 134}, {30, 1.2f, 8.5f})), HEAT);
    // two fans on the roof
    float ro = hypotf(a.x - 22, a.y);
    h.add(max(fabsf(ro - 17) - 2.2f, fabsf(p.z - 160) - 4), YELLOW);
    h.add(cylz(a, {22, 0, 158.5f}, 15, 1), BLACK);
    if (part != BODY) fans(h, p);
    h.add(box(a, {0, 0, 163}, {3.5f, 24, 5}), STEEL);
    h.add(max(box(a, {50, 0, 132}, {5, 20, 13}), -box(a, {53, 0, 131}, {7, 12, 10})), STEEL);
    h.add(box(a, {46, 0, 131}, {1.2f, 13, 11}), BLACK);
  }
  if (iconOnly) return h;
  deck(h, a, 125, 46, 30, YELLOW);
  chute(h, a, q.r, 48, 122, 97, 143, YELLOW);
  container(h, a, q.r, 107, 22, 23, 168, 137);
  if (nearBox(h, a, {118, 0, 130}, {56, 36, 24})) {
    h.add(box(a, {125, 0, 121}, {40, 22, 4}), STEEL);
    // copper coil between white end caps on the end of the roof, with its cables led past the bin
    V c{149, 0, 132};
    h.add(cyly(a, c, 12 + .9f * cosf(a.y * 2.0f), 19) * .6f, COPPER);
    h.add(cyly({a.x, a.y - 21, a.z}, c, 15, 3), WHITE);
    h.add(cyly({a.x, a.y - 24, a.z}, c, 5, 2.5f), METAL);
    h.add(caps(a, {52, 27.5f, 125}, {138, 27.5f, 125}, 2.6f), RED);
    h.add(caps(a, {138, 27.5f, 125}, {149, 26, 132}, 2.6f), RED);
  }
  return h;
}

// ---- heat. m = point on the glowing surface, model space
static bool inWindow(V m) { return m.z < 107; }
// Distance to the bent heating rod, as in the electric furnace of the game
static float coil(V m) {
  float x = m.x, y = (m.z - 84) * 1.155f, P = 14;
  x -= P * roundf(x / P);
  if (y < -5) return fabsf(hypotf(x, y + 5) - 3.5f);
  if (y > 5) return fabsf(hypotf(fabsf(x) - 7, y - 5) - 3.5f);
  return fabsf(fabsf(x) - 3.5f);
}
// Colour of the working heat at phase t (0..1, loops), as it is seen on the screen
static V heatAt(int mat, V m, float t) {
  float T = 6.2831853f * t, edge = 1;
  if (inWindow(m)) edge = .5f + .5f * cl(-rrect(m.x, (m.z - 84) * 1.155f, 34, 13, mat == HEAT ? 7 : 3) / 5);
  if (mat == HEAT) {
    float wave = .94f + .06f * sinf(T + m.x * .16f) + .03f * sinf(2 * T - m.x * .3f);
    if (!inWindow(m)) return V{1, .50f, .06f} * wave;
    float d = coil(m), core = 1 - sstep(.8f, 2.3f, d), halo = expf(-d * .45f);
    V back = mix({.70f, .16f, .01f}, {1, .46f, .03f}, halo) * edge;
    return mix(back, {1, .93f, .16f}, core) * wave;
  }
  // Burning coal like in the steel furnace of the game: large soft yellow flames, dark glowing coal between them, mostly at the bottom.
  // The pattern creeps upwards and is faded into itself, so that it loops.
  bool win = inWindow(m); float x = m.x + (m.y < 0 ? 217.f : 0.f) + (win ? 0 : 90), y = win ? (m.z - 84) * 1.155f + 13 : (m.z - 118) * 1.1f;  // y = height above the bottom
  auto flames = [&](float up, float seed) {
    V r{(x * .85f + (y - up) * .52f) * .085f, ((y - up) * .85f - x * .52f) * .075f, seed};  // turned, so the noise grid does not show
    V w{noise(r * 1.3f + V{4, 1, 7}) - .5f, noise(r * 1.3f + V{9, 5, 2}) - .5f, 0};
    V k = r + w * 1.1f; return noise(k) * .62f + noise(k * 2.3f + V{3, 8, 1}) * .27f + noise(k * 5.1f) * .11f;
  };
  float a = 1 - t, b = t, k = sqrtf(a * a + b * b);
  float n = .5f + (a * (flames(13 * t, 0) - .5f) + b * (flames(13 * (t - 1), 0) - .5f)) / k;
  float low = 1 - sstep(1, 15, y);
  float crack = noise({x * .42f, y * .42f, 3 + .4f * sinf(T)}) * .6f + noise({x * .9f, y * .9f, 6}) * .4f;  // edges of the lumps of coal
  float v = (n - .30f) / .44f + .12f - .10f * low + (crack - .5f) * (.42f + .45f * low);
  v = cl(v) * (.35f + .65f * edge);
  V c = mix({.07f, .02f, .01f}, {.50f, .06f, .0f}, sstep(.02f, .20f, v));
  c = mix(c, {.90f, .25f, .0f}, sstep(.16f, .38f, v));
  c = mix(c, {1, .58f, .01f}, sstep(.32f, .54f, v));
  c = mix(c, {1, .90f, .07f}, sstep(.46f, .72f, v));
  return mix(c, {1, .99f, .36f}, sstep(.72f, 1.f, v));
}
// Light that the glowing surfaces throw on a point with normal n
static float heatLight(V m, V n) {
  bool el = scene == furnace; float e = 0;
  auto from = [&](V s, V sn, float k) {
    V d = s - m; float r = len(d); d = d * (1 / max(r, .1f));
    e += k * (.15f + .85f * cl(dot(n, d) * .7f + .3f)) * cl(.25f - dot(sn, d)) / (1 + r * r / 55);
  };
  for (int side = -1; side <= 1; side += 2) {
    if (m.y * side < -8) continue;  // the other side of the wagon
    for (int i = -2; i <= 2; i++) from({i * 14.f, side * 45.f, 85}, {0, side * .866f, .5f}, .55f);
    for (int i = -1; i <= 1; i++) from({i * (el ? 20.f : 7.f), side * (el ? 35.f : 27.f), el ? 134.f : 130.f}, {0, (float)side, 0}, el ? .35f : .45f);
  }
  if (!el) for (int i = -1; i <= 1; i += 2) if (m.z > 196) from({i * 21.f, 0, 197}, {0, 0, 1}, .5f);
  e *= 4.2f;
  return e;
}
