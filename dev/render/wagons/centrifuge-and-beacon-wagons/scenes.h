// The models. Included by render.cpp.
// a = mirrored in both axes, r = folded by a 180 degree turn at u = 0, s = the same at v = 0. Front must equal back.
struct P3 { V a, r, s; explicit P3(V p) : a{fabsf(p.x), fabsf(p.y), p.z}, r(p.x < 0 ? V{-p.x, -p.y, p.z} : p), s(p.y < 0 ? V{-p.x, -p.y, p.z} : p) {} };
// Skips a group of parts when the point is far from its bounding box
static bool nearBox(H& h, V p, V c, V b) { float g = box(p, c, b, 0); if (g > 12) { h.add(g, STEEL); return false; } return true; }
static float ball(V p, V c, float r) { return len(p - c) - r; }
static float ring(V p, V c, float R, float r) { p = p - c; return hypotf(hypotf(p.x, p.y) - R, p.z) - r; }
// Hanging cable from a to b, drop = how far its middle is below or above them
static float cable(V p, V a, V b, float drop, float r) {
  V m = (a + b) * .5f + V{0, 0, drop}, q = (a + m) * .5f + V{0, 0, drop * .25f}, s = (b + m) * .5f + V{0, 0, drop * .25f};
  return min(min(caps(p, a, q, r), caps(p, q, m, r)), min(caps(p, m, s, r), caps(p, s, b, r)));
}
// Ribbed hose
static float hose(V p, V a, V b, float r) {
  V d = b - a, q = p - a; float L = len(d), t = cl(dot(q, d) / (L * L)) * L;
  return (len(q - d * (t / L)) - r - .9f * cosf(t * 1.9f)) * .75f;
}
// The same bent into an arc, for a point (x, y in the plane of the arc, z out of it) around its middle
static float arch(V p, float R, float r) { return (hypotf(hypotf(p.x, p.y) - R, p.z) - r - .9f * cosf(atan2f(p.y, p.x) * roundf(R * 1.9f))) * .72f; }
// Is this part in the picture, and does it move in it
static bool has(int k) { return part == WHOLE || part == k; }
static int moves(int k) { return has(k) ? MOVING : 0; }
static V spin(V p, float an) { float s = sinf(an), k = cosf(an); return {p.x * k - p.y * s, p.x * s + p.y * k, p.z}; }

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

// ---- Centrifuges: three as in the game, in a row. A perforated drum turns, and an arm pumps the core in it up and down
static const float PITCH = 120;
static const int HOLES = 12, TURNS = 8;     // pictures of the drum: from one hole to the next
static const int LIFTS = 5;                 // pictures of the core: from its lowest place to its highest
static const V DRUM_AT{0, 0, 140}, CORE_AT{0, 0, 160};
static const V PIVOT{42, 0, 164};
static float drumAngle() { return part == DRUM ? 6.2831853f / HOLES * phase / TURNS : 0; }
static float lift() { return part == CORE ? 12.f * (1 - cosf(3.14159265f * phase / (LIFTS - 1))) / 2 : 6; }
static V inBlock(V p) { return {p.x - PITCH * cl(roundf(p.x / PITCH), -1, 1), p.y, p.z}; }
static void centrifuge(H& h, V p, bool middle, float outward) {
  V a{fabsf(p.x), fabsf(p.y), p.z}, b{middle ? a.x : p.x * outward, middle && p.x < 0 ? -p.y : p.y, p.z};
  V c{b.x, fabsf(b.y), b.z};  // the side with the arm
  if (!nearBox(h, p, {0, 0, 152}, {50, 44, 46})) return;
  float ro = hypotf(p.x, p.y);
  h.add(cylz(p, {0, 0, 120}, 37, 4, 2), OLIVE);
  h.add(ring(p, {0, 0, 124}, 33, 2.2f), STEEL);
  V g{a.x - 26, a.y - 27, a.z};
  h.add(cylz(g, {0, 0, 121}, 5, 5, 1.5f), OLIVE); h.add(cylz(g, {0, 0, 127}, 3, 2), METAL);
  if (has(DRUM) || part == CORE) {
    int mv = moves(DRUM);
    float step = 6.2831853f / HOLES, an = atan2f(p.y, p.x) - drumAngle();
    auto hole = [&](float z, float off) { float w = an / step + off; w -= roundf(w); return 3.6f - hypotf(w * step * 31, p.z - z); };
    float shell = max(fabsf(ro - 31) - 2, fabsf(p.z - 142) - 16);
    if (shell < 6) shell = max(shell, max(max(hole(134, 0), hole(145, .5f)), hole(154, 0) + 1.2f)) * .8f;
    h.add(shell, DRUMS + mv);
    h.add(ring(p, {0, 0, 158}, 31, 2.8f), DRUMS + mv);
    h.add(ring(p, {0, 0, 127}, 31, 2.8f), BLADE + mv);
    h.add(cylz(p, {0, 0, 138}, 25, 12, 2), GLOW + mv);
  }
  if (has(CORE)) {
    int mv = moves(CORE); float z = lift();
    h.add(cylz(p, {0, 0, 151 + z}, 17, 12, 2), DRUMS + mv);
    for (int i = 0; i < 3; i++) h.add(ring(p, {0, 0, 157.f + z + i * 5}, 16.5f - i * .8f, 2.6f), METAL + mv);
    h.add(cylz(p, {0, 0, 166 + z}, 12, 1.5f), BLACK + mv);
    h.add(cylz(p, {0, 0, 170 + z}, 5.5f, 4, 2), YELLOW + mv);
    h.add(cylz(p, {0, 0, 176 + z}, 3, 4), METAL + mv);
    // two bars with braces between them, from the post to the core
    V tip{1, 5.5f, 178 + z}, foot = PIVOT + V{2, 6.5f, 0}, mid = (tip + foot) * .5f;
    h.add(beam(c, foot, tip, 1.8f, 2.4f, .7f), YELLOW + mv);
    h.add(caps(c, {mid.x, 0, mid.z}, {mid.x, 6, mid.z}, 1.7f), YELLOW + mv);
    h.add(caps(c, {tip.x, 0, tip.z}, {tip.x, 7, tip.z}, 2.2f), METAL + mv);
  }
  // the post of the arm
  h.add(beam(c, {46, 8, 116}, PIVOT + V{2, 7.5f, 0}, 2, 2.6f, .7f), YELLOW);
  h.add(caps(c, {45, 0, 141}, {45, 8, 141}, 1.6f), YELLOW);
  h.add(caps(c, PIVOT + V{2, 0, 0}, PIVOT + V{2, 10, 0}, 2.6f), METAL);
}
static H centrifuges(V p) {
  H h{1e9f, NONE}; P3 q(p); V a = q.a, s = q.s;
  deck(h, a, 0, 55, 38, OLIVE);
  centrifuge(h, p, true, 1);
  if (iconOnly) return h;
  deck(h, a, 122, 50, 36, OLIVE);
  centrifuge(h, {a.x - PITCH, p.x < 0 ? -p.y : p.y, p.z}, false, 1);
  // a domed vessel between the drums, with hoses to them
  if (nearBox(h, a, {64, 14, 130}, {24, 34, 34})) {
    V v = a - V{64, 0, 0};
    h.add(cylz(v, {0, 0, 128}, 8.5f, 18, 2), BLADE);
    h.add(cylz(v, {0, 0, 146}, 10, 4, 3), METAL);
    h.add(cylz(v, {0, 0, 150.5f}, 6, 1.4f), COPPER);
    h.add(hose(a, {64, 11, 140}, {64, 25, 121}, 4.2f), COPPER);
    h.add(hose(a, {64, 25, 121}, {46, 34, 119}, 4.2f), COPPER);
    h.add(hose(a, {64, 25, 121}, {84, 33, 119}, 4.2f), COPPER);
  }
  // pipes and valves on the walls
  if (nearBox(h, s, {0, 52, 92}, {150, 20, 26})) {
    V w{fabsf(s.x), s.y, s.z};
    h.add(caps(w, {0, 58, 84}, {146, 58, 84}, 3.2f), METAL);
    h.add(caps(w, {146, 58, 84}, {146, 40, 112}, 3.2f), METAL);
    h.add(ball(w, {146, 58, 84}, 5), STEEL);
    h.add(hose(w, {30, 58, 84}, {30, 40, 114}, 3.4f), COPPER);
    h.add(hose(w, {98, 58, 84}, {98, 40, 114}, 3.4f), COPPER);
    for (float u : {30.f, 98.f}) h.add(ball(w, {u, 58, 84}, 5), STEEL);
    h.add(box(w, {0, 53, 95}, {15, 5, 10}, 2), OLIVE);
    h.add(cylz({w.x - 6, w.z - 97, w.y}, {0, 0, 58}, 4, 1.6f), METAL);
    h.add(cylz({w.x - 6, w.z - 97, w.y}, {0, 0, 59}, 2.8f, 1.6f), BLACK);
  }
  return h;
}

// ---- Beacon: a mast in the middle of a tray full of wires, and a socket for a module on both ends
static const V SOCKET{106, 0, 128}, MAST{0, 0, 160};
static const float PULSE = 32;              // distance between two pulses of light on the mast
static const int PULSES = 8;
// Lamp k of a module
static V lampAt(int k) { return SOCKET + V{-9.f + k * 9, -1, 8}; }
// The cables that carry the signal from a socket to the mast. Gives the distance and how far along the cable it is, in units
static const V SIGNAL[3][5] = {
  {{88, 0, 126}, {70, 4, 136}, {48, 2, 139}, {28, -2, 133}, {9, 0, 128}},
  {{94, 18, 126}, {78, 24, 131}, {54, 19, 127}, {32, 12, 129}, {8, 5, 129}},
  {{94, -18, 126}, {74, -23, 129}, {52, -14, 133}, {30, -13, 127}, {8, -5, 129}}
};
static float signal(V r, float& s) {
  float best = 1e9f;
  for (auto& line : SIGNAL) {
    float past = 0;
    for (int i = 0; i < 4; i++) {
      V d = line[i + 1] - line[i], q = r - line[i]; float L = len(d), t = cl(dot(q, d) / (L * L)), e = len(q - d * t);
      if (e < best) { best = e; s = past + t * L; }
      past += L;
    }
  }
  return best;
}
static void module(H& h, V r) {
  V q = r - SOCKET, a{fabsf(q.x), fabsf(q.y), q.z};
  if (!nearBox(h, q, {0, 0, 0}, {27, 27, 15})) return;
  h.add(box(q, {0, 0, -3}, {19, 18, 5}, 1.5f), STEEL);
  h.add(box(q, {0, 0, 2.2f}, {16.5f, 15.5f, .8f}, .4f), BRICK);
  h.add(max(max(fabsf(q.x - 4 * roundf(q.x / 4)) - 1, a.y - 25), max(17 - a.y, fabsf(q.z + 1) - 1.4f)) * .8f, BLADE);  // rows of contacts
  h.add(max(max(fabsf(q.y - 4 * roundf(q.y / 4)) - 1, a.x - 26), max(18 - a.x, fabsf(q.z + 1) - 1.4f)) * .8f, BLADE);
  h.add(max(max(a.x - 18, a.y - 17), fabsf(q.z + 1) - 2), STEEL);
  V k{a.x - 5 * cl(roundf(a.x / 5), 0, 2), a.y - 5 * cl(roundf(a.y / 5), 0, 2), a.z};
  h.add(cylz({k.x, k.y, q.z}, {0, 0, 3.2f}, 1.4f, 1), COPPER);
  for (int i = -1; i <= 1; i += 2) h.add(caps(q, {i * 14.f, i * 17.f, 0}, {i * 15.f, i * 20.f, 9}, 1.8f), METAL);  // clips
  if (part == MODULE || part == WHOLE || part == STRIPE || part == LAMPS) {
    int mv = moves(MODULE);
    h.add(box(q, {0, 0, 5}, {15.5f, 13.5f, 2.5f}, 1.2f), METAL + mv);
    h.add(box(q, {0, -1, 7}, {14, 4.8f, 1.8f}, 1), BLADE + mv);
    for (int i = 0; i < 3; i++) h.add(ball(r, lampAt(i), 3.3f), GLASS + mv);
    int st = moves(STRIPE);
    h.add(box(q, {0, 9.4f, 7}, {13.5f, 2.7f, 1.6f}, .8f), PLAIN + st);
    h.add(box(q, {0, -10, 7}, {13.5f, 2, 1.6f}, .8f), PLAIN + st);
  }
}
static H beacon(V p) {
  H h{1e9f, NONE}; P3 q(p); V a = q.a, r = q.r;
  if (iconOnly && a.x > 62) { h.add(a.x - 60, METAL); return h; }
  // the tray
  if (nearBox(h, a, {90, 18, 116}, {92, 22, 14})) {
    float in = max(a.x - 168, a.y - 28), out = max(max(a.x - 177, a.y - 36), (a.x + a.y - 200) * .7071f);
    h.add(max(max(out, -in), fabsf(a.z - 117) - 7), METAL);
    h.add(max(max(out, fabsf(a.z - 111) - 2), 0.f * a.x), STEEL);
    float u = a.x - 42 * roundf(cl(a.x / 42, 0, 4));
    h.add(box({u, a.y, a.z}, {0, 32, 119}, {5, 6.5f, 7}, 1.5f), STEEL);
    h.add(box({fabsf(a.x - 160), a.y, a.z}, {0, 30, 125}, {10, 9, 2}, 1), RUSTY);
    h.add(cylz(a, {160, 30, 128}, 4.5f, 3), RUSTY);
    // the tangle of wires on its floor
    if (in < 6 && a.z > 132) h.add(a.z - 129, WIRE);
    else if (in < 6 && a.z > 108) {
      for (int i = 0; i < 13; i++) {
        float f = .030f + .0043f * ((i * 5) % 13), y = 25 * sinf(r.x * f + i * 1.93f), z = 118 + (i % 4) * 1.8f + 2.6f * sinf(r.x * .071f + i * 2.4f);
        float e = hypotf(r.y - y, r.z - z);
        h.add(max((e - (i % 6 == 5 ? 2.3f : 1.75f)) * .52f, in), i % 6 == 5 ? RED : i % 5 == 3 ? BLACK : WIRE);
      }
      for (int i = 0; i < 5; i++) {  // and across it
        float x = 38 + i * 31.f + 9 * sinf(r.y * .11f + i * 2.1f), z = 123 + 2.5f * sinf(r.y * .13f + i);
        h.add(max((hypotf(r.x - x, r.z - z) - 1.7f) * .6f, in), i == 2 ? RED : WIRE);
      }
    }
  }
  // straps and an amplifier on both walls
  if (nearBox(h, a, {80, 50, 86}, {86, 20, 36})) {
    for (float u : {52.f, 150.f}) {
      h.add(beam(a, {u, 33, 113}, {u, 66, 56}, 2.6f, 6), STEEL);
      h.add(beam(a, {u, 50, 86}, {u, 60, 68}, 4, 4.5f), RUSTY);
    }
    h.add(box(a, {0, 48, 93}, {30, 8, 13}, 2), METAL);
    float fin = a.x - 5 * roundf(cl(a.x / 5, 0, 5));
    h.add(box({fin, a.y, a.z}, {0, 56, 93}, {1.2f, 4, 10}, .6f), BLADE);
    h.add(hose(a, {30, 50, 92}, {52, 44, 104}, 3.6f), COPPER);
    h.add(hose(a, {52, 44, 104}, {60, 32, 122}, 3.6f), COPPER);
  }
  // thick hoses and red cables
  if (nearBox(h, r, {105, 0, 124}, {74, 34, 24})) {
    V d = r - V{58, 21, 116}; h.add(max(arch({d.x, d.z, d.y}, 17, 5), 113 - r.z), COPPER);
    d = r - V{58, -22, 115}; h.add(max(arch({d.x, d.z, d.y}, 13, 4.2f), 113 - r.z), COPPER);
    d = r - V{146, 2, 114}; h.add(max(arch({d.y, d.z, d.x}, 18, 5.4f), 113 - r.z), COPPER);
    h.add(cable(r, {82, 33, 122}, {126, 33, 122}, 10, 2.5f), RED);
    h.add(cable(r, {124, 12, 126}, {152, 33, 124}, 9, 2.4f), RED);
    h.add(cable(r, {80, -33, 122}, {92, -16, 126}, 10, 2.4f), RED);
    h.add(cable(r, {126, -10, 126}, {164, -26, 122}, 8, 2.4f), RED);
    float s; h.add(signal(r, s) - 2.2f, BLACK);
    // whip antennas on the corners
    V w{r.x - 164, fabsf(r.y) - 20, r.z};
    h.add(cylz(w, {0, 0, 121}, 4, 5), METAL);
  }
  module(h, r);
  // the mast
  if (nearBox(h, a, {0, 0, 164}, {32, 32, 52})) {
    float ro = hypotf(p.x, p.y), step = 6.2831853f / 8, an = atan2f(p.y, p.x) / step + .5f; an = (an - roundf(an)) * step;
    V f{ro * cosf(an), ro * sinf(an), p.z};
    h.add(beam(f, {29, 0, 120}, {17, 0, 126}, 2.6f, 1.3f, .6f), WHITE);
    h.add(beam(f, {17, 0, 126}, {10, 0, 134}, 2.3f, 1.3f, .6f), WHITE);
    h.add(beam(f, {10, 0, 134}, {7, 0, 148}, 2, 1.3f, .6f), WHITE);
    h.add(ring(p, {0, 0, 134}, 10.5f, 1.8f), WHITE);
    h.add(cylz(p, {0, 0, 124}, 9, 8), BLACK);
    h.add(cylz(p, {0, 0, 149}, 7, 2), METAL);
    h.add(cylz(p, {0, 0, 180}, 1.9f, 31, .8f), WHITE);
    float z = p.z - 5 * roundf(cl((p.z - 156) / 5, 0, 7)) - 156;
    h.add(cylz({p.x, p.y, z}, {0, 0, 0}, 6.5f - .07f * (p.z - 156), 1, .5f), WHITE);
    h.add(ball(p, {0, 0, 212}, 2.6f), COPPER);
  }
  if (iconOnly) h.d = max(h.d, a.x - 60);
  return h;
}

// Where the point of a moving part is while the part rests, for the texture
static V resting(V m) {
  if (part == DRUM) {  // every hole gets the same texture, so that the loop has no jump
    V c = inBlock(m); const float step = 6.2831853f / HOLES;
    float ro = hypotf(c.x, c.y), an = atan2f(c.y, c.x) - drumAngle();
    an -= step * roundf(an / step);
    return {ro * cosf(an), ro * sinf(an), c.z};
  }
  if (part == CORE) {
    V c = inBlock(m); float k = cl((PIVOT.x - fabsf(c.x)) / PIVOT.x);  // the arm turns, its end moves with the core
    if (hypotf(c.x, c.y) < 20 && c.z < 174 + lift()) k = 1;
    m.z -= lift() * k;
  }
  return m;
}

// ---- Light, drawn over the wagon at runtime. m = point of the surface, k = its material. White light gets the colour of the module
static V drumLight(V m, int k) {
  V c = inBlock(m); float ro = hypotf(c.x, c.y), l;
  const V green{.20f, 1, .12f};
  if (k == GLOW) return mix(V{.55f, 1, .40f}, green, sstep(130, 152, c.z)) * (.80f + .25f * fbm(c * .4f));
  if (ro < 29.4f && c.z > 124) l = .75f;                                      // between the drum and the core
  else if (c.z > 155) l = .55f * expf(-fabsf(ro - 29) / 3);                   // the rim
  else if (ro < 34 && c.z > 126) l = .16f;
  else l = .42f * expf(-max(ro - 33, 0.f) / 9) * sstep(100, 119, c.z);        // what is around it
  return green * l;
}
static float pulse(float s, float period, float width) { s = s / period - (float)phase / PULSES; s = (s - roundf(s)) * period; return expf(-s * s / (width * width)); }
static V wireLight(V m) {
  V r = m.x < 0 ? V{-m.x, -m.y, m.z} : m; float s = 0, d = signal(r, s) - 2.2f;
  if (r.x < 10 || r.x > 98) return {0, 0, 0};
  return V{1, 1, 1} * (pulse(s, 44, 6) * (d < .4f ? 1 : .42f * expf(-d / 3.5f)));
}
static V mastLight(V m) {
  float ro = hypotf(m.x, m.y); if (ro > 31 || m.z < 116) return {0, 0, 0};
  float way = m.z < 134 ? 134 - (ro - 10) * 1.1f : m.z;                       // along the struts, then up
  return V{1, 1, 1} * (pulse(way, PULSE, 7) * (m.z > 118 ? .95f : .3f) * (ro > 12 ? .6f : 1));
}
static V lampLight(V m, int k) {
  V r = m.x < 0 ? V{-m.x, -m.y, m.z} : m; float l = 0;
  for (int i = 0; i <= phase; i++) {
    float d = len(r - lampAt(i)) - 3.3f;
    l = max(l, d < .4f && k == GLASS ? 1 : .5f * expf(-max(d, 0.f) / 3.5f));
  }
  return V{1, 1, 1} * l;
}
static V light(int kind, V m, int k) { return kind == DRUM ? drumLight(m, k) : kind == WIRES ? wireLight(m) : kind == PULSED ? mastLight(m) : lampLight(m, k); }

// Sheets of the moving parts: canvas, number of pictures, the point in its middle.
// full = 128 directions of the full turn, for a part of the front end. lit = light on what the picture shows, not the part itself
struct Part { const char* name; int part, w, h, n; V at; bool full, lit; };
static const Part PARTS[] = {
  {"drum", DRUM, 80, 100, TURNS, DRUM_AT, false, false},
  {"end-drum", DRUM, 80, 100, TURNS, DRUM_AT + V{PITCH, 0, 0}, true, false},
  {"glow", DRUM, 116, 120, TURNS, DRUM_AT, false, true},
  {"end-glow", DRUM, 116, 120, TURNS, DRUM_AT + V{PITCH, 0, 0}, true, true},
  {"core", CORE, 108, 120, LIFTS, CORE_AT, false, false},
  {"end-core", CORE, 108, 120, LIFTS, CORE_AT + V{PITCH, 0, 0}, true, false},
  {"module", MODULE, 60, 60, 1, SOCKET, true, false},
  {"stripe", STRIPE, 60, 60, 1, SOCKET, true, false},
  {"lamps", LAMPS, 72, 72, 3, SOCKET, true, true},
  {"wires", WIRES, 124, 116, PULSES, {54, 0, 128}, true, true},
  {"mast", PULSED, 80, 120, PULSES, MAST, false, true}
};
