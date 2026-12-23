// The models. Included by render.cpp.
// a = mirrored in both axes, r = folded by a 180 degree turn at u = 0, s = the same at v = 0. Front must equal back.
struct P3 { V a, r, s; explicit P3(V p) : a{fabsf(p.x), fabsf(p.y), p.z}, r(p.x < 0 ? V{-p.x, -p.y, p.z} : p), s(p.y < 0 ? V{-p.x, -p.y, p.z} : p) {} };
// Skips a group of parts when the point is far from its bounding box
static bool nearBox(H& h, V p, V c, V b) { float g = box(p, c, b, 0); if (g > 12) { h.add(g, STEEL); return false; } return true; }
static float cylx(V p, V c, float r, float l, float rd = 1) { return cylz({p.z, p.y, p.x}, {c.z, c.y, c.x}, r, l, rd); }  // along the wagon
static float cyly(V p, V c, float r, float l, float rd = 1) { return cylz({p.x, p.z, p.y}, {c.x, c.z, c.y}, r, l, rd); }  // across it
static float ball(V p, V c, float r) { return len(p - c) - r; }
static float ring(V p, V c, float R, float r) { p = p - c; return hypotf(hypotf(p.x, p.y) - R, p.z) - r; }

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

// Disc or short cylinder with the axis n
static float disc(V p, V c, V n, float r, float h) { p = p - c; float t = dot(p, n), q = sqrtf(max(dot(p, p) - t * t, 0.f)); return max(q - r, fabsf(t) - h); }
// Window with a green glow in the wall of a vessel, n points out
static void porthole(H& h, V p, V c, V n, float r) {
  h.add(disc(p, c, n, r + 3, 2.6f), CREAM);
  h.add(disc(p, c, n, r + .8f, 3.4f), BLACK);
  h.add(disc(p, c, n, r, 4), GLOW);
}
// The windows of one long side, the other side is the same half a turn on
struct Window { V c, n; float r; };
static const V DOME{0, 0, 136};
static Window window(int i) {
  const V n = norm(i == 0 ? V{-.42f, .74f, .52f} : i == 1 ? V{.30f, .93f, .10f} : V{0, .8f, .6f});
  return {i == 2 ? V{-41, 27, 139} + n * 7 : DOME + n * 35, n, i == 0 ? 7.5f : i == 1 ? 4.5f : 3.4f};
}
static const V FAN{120, 0, 164};       // middle of a fan
static const int BLADES = 12;
// The control panel on both sides of the middle segment, in its own coordinates: x along the wagon, y up the sloped wall, z out of it
static const int LAMPS = 10;
static V onPanel(V s) { V d = s - V{0, 48, 87}; return {d.x, d.z * .866f - d.y * .5f, d.y * .866f + d.z * .5f}; }
static int lampOf(V s) { return (int)cl(roundf(onPanel(s).x / 4.2f + 4.5f), 0, LAMPS - 1); }
static void panel(H& h, V s) {
  V p = onPanel(s);
  h.add(box(p, {0, 0, -2}, {27, 15, 4}, 2), CREAM);
  h.add(box(p, {0, 0, 1}, {24.5f, 12.5f, 2}), BLACK);
  for (int i = -1; i <= 1; i += 2) h.add(caps(p, {i * 20.f, 12, -3}, {i * 20.f, 32, -9}, 2.4f), STEEL);
  // the lamps of the temperature gauge in a frame
  float x = p.x - (lampOf(s) - 4.5f) * 4.2f;
  h.add(max(box(p, {0, 5, 3}, {23, 5.6f, 1.6f}), -box(p, {0, 5, 4}, {21.4f, 4, 3}, 0)), METAL);
  h.add(box({x, p.y, p.z}, {0, 5, 3}, {1.6f, 3.5f, 1.4f}, .5f), GAUGE);
  // two dials, a lever and buttons
  for (int i = 0; i < 2; i++) {
    V c{-17.f + i * 11, -6, 3};
    h.add(cylz(p, c, 4.7f, 1.4f), METAL); h.add(cylz(p, c, 3.7f, 1.8f), CREAM);
    h.add(caps(p, c + V{0, -1, 2}, c + V{i ? 2.2f : -1.8f, 2, 2}, .7f), RED);
  }
  h.add(cylz(p, {5, -6, 3}, 2.4f, 2.2f), RED); h.add(cylz(p, {11, -6, 3}, 2.4f, 2.2f), YELLOW);
  h.add(caps(p, {19, -9, 3}, {19, -3, 7}, 1.3f), STEEL); h.add(ball(p, {19, -3, 7}, 2.2f), RED);
}
// Pipes on the walls, in the coordinates of one sloped long wall: x along the wagon, y up the wall from its lower part to 0 at the roof, z out of it
static V onWall(V s) { V d = s - V{0, 30, 109}; return {d.x, d.z * .866f - d.y * .5f, d.y * .866f + d.z * .5f}; }
// Point in the coordinates of a straight pipe from a to b: x along it, y across it in the plane of the wall
static V along(V p, V a, V b, float& L) { V d = b - a; L = len(d); d = d * (1 / L); V q = p - a; return {dot(q, d), q.y * d.x - q.x * d.y, q.z}; }
// Heat pipes, as in the game two tubes side by side in dark clamps. From the reactor down the wall, then in a coil on both end segments
static const float HOT = 4;  // height above the wall
static const V COIL[] = {{37, 6, HOT}, {37, -50, HOT}, {155, -50, HOT}, {155, -34, HOT}, {97, -34, HOT}, {97, -18, HOT}, {143, -18, HOT}, {143, 4, HOT}};
static const int COILS = 7;
static const V UNDER{0, -50, HOT};  // the coils of both ends meet below the control panel
static float heatPipe(V p, V a, V b, float& clamps) {
  float L; V q = along(p, a, b, L);
  float t = q.x - L / 2, step = L / max(1.f, roundf(L / 19)); t -= step * cl(roundf(t / step), -roundf(L / 38), roundf(L / 38));
  clamps = min(clamps, box({t, q.y, q.z}, {0, 0, 0}, {2, 6, 3.6f}, 1));
  return caps({q.x, fabsf(q.y), q.z}, {0, 2.6f, 0}, {L, 2.6f, 0}, 2.5f);
}
static float heatPipes(V a, V s, float& clamps) {
  float d = 1e9f;
  V w = onWall(s); w.x = fabsf(w.x);
  float g = box(w, {96, -24, HOT}, {104, 36, 6}, 0);
  if (g > 12) d = g;
  else {
    for (int i = 0; i < COILS; i++) {
      d = min(d, heatPipe(w, COIL[i], COIL[i + 1], clamps));
      clamps = min(clamps, box(w, COIL[i + 1], {5.6f, 5.6f, 3.7f}, 2));
    }
    d = min(d, heatPipe(w, UNDER, COIL[1], clamps));
  }
  // on the roof, from the reactor to the turbine between the hoses
  return min(d, heatPipe(a - V{0, 0, 121}, {40, 0, 0}, {92, 0, 0}, clamps));
}
// Water pipe with flanges
static void pipe(H& h, V p, V a, V b, float r, int m) {
  float L; V q = along(p, a, b, L);
  h.add(caps(q, {0, 0, 0}, {L, 0, 0}, r), m);
  for (int i = 0; i < 2; i++) h.add(cylx(q, {i ? L - 4 : 4.f, 0, 0}, r + 1.8f, 1.5f, .5f), STEEL);
}
static void valve(H& h, V p, V c) {
  h.add(caps(p, c, c + V{0, 0, 9}, 1.4f), STEEL);
  h.add(ring(p, c + V{0, 0, 9}, 5, 1.2f), RED);
  h.add(caps(p, c + V{-5, 0, 9}, c + V{5, 0, 9}, .9f), RED);
  h.add(caps(p, c + V{0, -5, 9}, c + V{0, 5, 9}, .9f), RED);
}
static void pipes(H& h, V a, V s) {
  float clamps = 1e9f, d = heatPipes(a, s, clamps);
  h.add(d, HEATPIPE); h.add(clamps, STEEL);
  V w = onWall(s); w.x = fabsf(w.x);
  if (nearBox(h, w, {90, -30, 6}, {96, 40, 12})) {
    // the water main at the bottom, and branches up to the roof in the gaps between the segments
    pipe(h, w, {0, -62, 4}, {68, -62, 4}, 3.4f, METAL);
    pipe(h, w, {68, -62, 4}, {120, -62, 4}, 3.4f, METAL);
    pipe(h, w, {120, -62, 4}, {176, -62, 4}, 3.4f, METAL);
    pipe(h, w, {68, -62, 4}, {68, -4, 9}, 3.4f, CREAM);
    h.add(ball(w, {68, -62, 4}, 5.6f), STEEL);
    valve(h, w, {68, -26, 8});
    pipe(h, w, {176, -62, 4}, {176, -6, 4}, 3, COPPER);
    h.add(ball(w, {176, -62, 4}, 5), STEEL);
  }
  // down the end walls
  if (nearBox(h, a, {188, 14, 96}, {24, 8, 34})) {
    h.add(caps(a, {168, 14, 122}, {186, 14, 118}, 3.4f), METAL);
    h.add(caps(a, {186, 14, 118}, {207, 14, 72}, 3.4f), METAL);
    h.add(ball(a, {186, 14, 118}, 5), STEEL);
    h.add(ball(a, {204, 14, 78}, 5), STEEL);
  }
}
// The nuclear reactor between two steam turbines
static H reactor(V p) {
  H h{1e9f, NONE}; P3 q(p); V a = q.a, s = q.s;
  deck(h, a, 0, 57, 36, CREAM);
  if (nearBox(h, s, {0, 50, 92}, {32, 18, 26})) panel(h, s);
  if (nearBox(h, p, {0, 0, 146}, {62, 46, 36})) {
    // cream dome with riveted seams
    const V C = DOME;
    h.add(cylz(p, {0, 0, 121}, 39, 4), STEEL);
    h.add(max(ball(p, C, 36), 116 - p.z), CREAM);
    h.add(ring(p, {0, 0, 151}, 32.8f, 1.5f), STEEL);
    h.add(max(max(ball(p, C, 37), fabsf(a.x) - 1.6f), 151 - p.z), STEEL);
    h.add(cylz(p, {0, 0, 172}, 10, 3), STEEL);
    h.add(cylz(p, {0, 0, 175}, 6, 2), CREAM);
    // on both long sides: windows, a coolant tank and red hoses
    for (int i = 0; i < 3; i++) { Window w = window(i); porthole(h, s, w.c, w.n, w.r); }
    h.add(cylz(s, {39, 26, 131}, 10, 14, 3), STEEL);
    h.add(cylz(s, {39, 26, 146}, 6, 3), METAL);
    h.add(caps(s, {-41, 27, 118}, {-41, 27, 140}, 9), CREAM);
    h.add(cylz(s, {-41, 27, 129}, 10, 1.6f), STEEL);
    h.add(caps(s, {39, 26, 149}, {31, 27, 158}, 2.6f), RED);
    h.add(caps(s, {31, 27, 158}, {8, 27, 162}, 2.6f), RED);
    h.add(caps(s, {8, 27, 162}, {-8, 20, 167}, 2.6f), RED);
    h.add(caps(s, {-41, 27, 146}, {-33, 14, 156}, 2.4f), METAL);
  }
  if (iconOnly) return h;
  pipes(h, a, s);
  // ribbed hoses carry the steam over to the turbines
  if (nearBox(h, a, {54, 0, 160}, {42, 24, 28})) {
    float x = a.x - 52, z = a.z - 152, y = a.y - 12, an = atan2f(z, x);
    float tube = hypotf(hypotf(x, z) - 24, y) - 6.2f - .9f * cosf(an * 24);
    h.add(max(tube, -z) * .75f, STEEL);
    h.add(caps(a, {76, 12, 140}, {76, 12, 152}, 6.4f), STEEL);
    h.add(caps(a, {76, 12, 140}, {92, 6, 138}, 6.4f), STEEL);
    h.add(disc(a, {27, 12, 153}, {0, 0, 1}, 9, 2.5f), CREAM);
  }
  deck(h, a, 125, 46, 30, CREAM);
  if (nearBox(h, a, {125, 0, 145}, {56, 34, 36})) {
    V r = q.r;
    h.add(cylx(a, {122, 0, 137}, 21, 28, 4), CREAM);
    for (int i = -1; i <= 1; i += 2) h.add(cylx(a, {122.f + i * 25, 0, 137}, 23, 3), STEEL);
    h.add(cylx(a, {153, 0, 137}, 16, 6, 2), METAL);
    h.add(cylx(a, {163, 0, 137}, 10, 6), COPPER);
    h.add(cylx(a, {169, 0, 137}, 12, 2), STEEL);
    h.add(box(a, {122, 0, 122}, {30, 19, 5}), STEEL);
    h.add(caps(r, {100, 23, 124}, {146, 23, 126}, 3), RED);
    h.add(caps(r, {146, -23, 126}, {150, -16, 146}, 2.6f), COPPER);
    // the big fan on top
    const V f = FAN;
    h.add(max(cylz(r, f, 28, 9), -cylz(r, f + V{0, 0, 6}, 24.5f, 11, 0)), CREAM);
    h.add(max(cylz(r, f + V{0, 0, 6}, 29.5f, 2), -cylz(r, f, 24.5f, 30, 0)), STEEL);
    h.add(cylz(r, f - V{0, 0, 4}, 25, 2), BLACK);
    if (part != BODY) {
      V d = r - f; float ro = hypotf(d.x, d.y), an = atan2f(d.y, d.x) + turn;
      // swept blades, each higher on one edge
      float w = (an + ro * .035f) * BLADES / 6.2831853f; w -= roundf(w);
      float across = w * 6.2831853f * max(ro, 5.f) / BLADES;
      h.add(max(max(fabsf(d.z - 1 - across * .55f) - 1.f, fabsf(across) - .19f * ro - .6f), ro - 24) * .6f, BLADE + MOVING);
    }
    h.add(cylz(r, f + V{0, 0, 4}, 5, 4), CREAM);
  }
  return h;
}
