// The model. Included by render.cpp.
// a = mirrored in both axes, r = folded by a 180 degree turn at u = 0. Front must equal back.
struct P3 { V a, r; explicit P3(V p) : a{fabsf(p.x), fabsf(p.y), p.z}, r(p.x < 0 ? V{-p.x, -p.y, p.z} : p) {} };
// Skips a group of parts when the point is far from its bounding box
static bool nearBox(H& h, V p, V c, V b) { float g = box(p, c, b, 0); if (g > 12) { h.add(g, STEEL); return false; } return true; }
static float ball(V p, V c, float r) { return len(p - c) - r; }
static float ring(V p, V c, float R, float r) { p = p - c; return hypotf(hypotf(p.x, p.y) - R, p.z) - r; }
static float cable(V p, V a, V b, float drop, float r) {
  V m = (a + b) * .5f + V{0, 0, drop}, q = (a + m) * .5f + V{0, 0, drop * .25f}, s = (b + m) * .5f + V{0, 0, drop * .25f};
  return min(min(caps(p, a, q, r), caps(p, q, m, r)), min(caps(p, m, s, r), caps(p, s, b, r)));
}
// Ribbed hose
static float hose(V p, V a, V b, float r) {
  V d = b - a, q = p - a; float L = len(d), t = cl(dot(q, d) / (L * L)) * L;
  return (len(q - d * (t / L)) - r - .9f * cosf(t * 1.9f)) * .75f;
}
static float arch(V p, float R, float r) { return (hypotf(hypotf(p.x, p.y) - R, p.z) - r - .9f * cosf(atan2f(p.y, p.x) * roundf(R * 1.9f))) * .72f; }
static float spring(V p, V a, V b, float r) {
  V d = b - a, q = p - a; float L = len(d); d = d * (1 / L); float t = cl(dot(q, d), 0, L);
  float k = t / 5.5f; k = fabsf(k - roundf(k)) * 5.5f; float ro = len(q - d * t);
  return (hypotf(ro - r, k) - 1.4f) * .7f;
}
// Is this part there. The light falls on the parts too, at rest
static bool has(int k) { return part == WHOLE || part == LIGHTS || part == k; }
static int moves(int k) { return has(k) ? MOVING : 0; }

// ---- The press in the middle: two carriages go across the wagon on rods, over two toothed rollers that pull the scrap in
static const int STEPS = 16, TEETH = 8;             // pictures: the carriages there and back, the rollers two teeth on
static const V ROLLER{17, 0, 124}, CARRIAGE{15, 0, 156};
static const float TRAVEL = 23;
static float rolled() { return part == WORKS ? 6.2831853f / TEETH * 2 * phase / STEPS : 0; }
static float moved() { return part == WORKS ? TRAVEL * sinf(6.2831853f * phase / STEPS) : 8; }
// ---- The jaw at each end: a ribbed drum that turns back under the hood and opens the bin
static const int OPENINGS = 8;
static const V HINGE{130, -17, 122};
static const float WIDE = 28, RADIUS = 31;          // half its width, and its radius
static float opened() { return part == JAW ? 1.62f * phase / (OPENINGS - 1) : 0; }

static void press(H& h, V a, V r) {
  if (!nearBox(h, a, {0, 0, 134}, {44, 58, 34})) return;
  // the pit
  float in = max(a.x - 33, a.y - 34);
  h.add(max(max(max(a.x - 38, a.y - 40), -in), fabsf(a.z - 115) - 8), GREEN);
  h.add(box(a, {0, 0, 109}, {36, 38, 2.5f}), COAL);
  // frames on both sides with a round opening
  float edge = (a.x - 38) * .87f + (a.z - 112) * .49f;
  float plate = max(max(edge, a.z - 158), max(fabsf(a.y - 43) - 3, 108 - a.z));
  float hole = hypotf(a.x, a.z - 130);
  h.add(max(plate, 10 - hole), GREEN);
  h.add(max(fabsf(hole - 11.5f) - 2, fabsf(a.y - 46) - 2.2f), RUSTY);
  for (int i = 0; i < 6; i++) { float an = i * 1.0472f; h.add(caps(V{r.x, a.y, r.z}, {11.5f * cosf(an), 48, 130 + 11.5f * sinf(an)}, {11.5f * cosf(an), 49.5f, 130 + 11.5f * sinf(an)}, 1.3f), METAL); }
  h.add(box(a, {0, 43, 159}, {17, 5, 2.5f}, 1), HAZARD);
  h.add(caps(a, {9, 0, 160}, {9, 45, 160}, 2.1f), METAL);
  h.add(caps(a, {21, 0, 154}, {21, 45, 154}, 2.1f), METAL);
  h.add(caps({a.x, a.y, a.z}, {28, 43, 138}, {28, 49, 138}, 2.6f), METAL);
  // cable chain over the middle, held by both frames
  { float x = r.x, k = r.y / 5.5f; k = (k - roundf(k)) * 5.5f; float z = 166 + 3 * cosf(r.y * .08f);
    h.add(max(box({x, k, r.z - z}, {0, 0, 0}, {4.2f, 2.1f, 2.6f}, .8f), a.y - 42) * .9f, BLACK); }
  if (has(WORKS)) {
    int mv = moves(WORKS);
    V q = r - ROLLER; float ro = hypotf(q.x, q.z), an = atan2f(q.z, q.x) + rolled(), st = 6.2831853f / TEETH;
    if (ro < 30) {
      float disc = floorf((q.y + 4) / 8), f = q.y - disc * 8, t = an / st + .5f * (((int)disc) & 1); t = fabsf(t - roundf(t)) * 2;
      float d = max(ro - (11.5f + 6 * (1 - t) * (1 - t)), max(fabsf(f) - 2.7f, fabsf(q.y) - 32)) * .55f;
      h.add(d, BLADE + mv);
      h.add(max(ro - 9.5f, fabsf(q.y) - 33) * .9f, RUSTY + mv);
    } else h.add(ro - 19, STEEL);
    V c = r - CARRIAGE - V{0, moved(), 0};
    h.add(box(c, {0, 0, 0}, {10, 10, 9}, 2.5f), CREAM + mv);
    float rib = c.y - 5 * roundf(cl(c.y / 5, -1, 1));
    h.add(box({c.x, rib, c.z}, {0, 0, 4}, {10.8f, 1.3f, 6}, .7f), CREAM + mv);
    h.add(box(c, {0, 0, 10}, {5, 6, 2}, 1), STEEL + mv);
    h.add(box(c, {0, 0, -11}, {6.5f, 7, 4}, 1), BLADE + mv);
    h.add(cylz(c, {0, 0, -15}, 3.2f, 3), METAL + mv);
  }
}
static void bin(H& h, V r) {
  V a{r.x, fabsf(r.y - HINGE.y), r.z};
  if (nearBox(h, a, {130, 0, 134}, {40, 38, 32})) {
    // the bin with its lip
    float in = max(max(94 - r.x, r.x - 162), a.y - 27);
    h.add(max(max(max(90 - r.x, r.x - 166), a.y - 31), max(-in, fabsf(r.z - 117) - 9)), RUSTY);
    h.add(box(a, {128, 0, 109.5f}, {37, 30, 2}), STEEL);
    h.add(box(a, {165, 0, 126}, {2.6f, 31, 2.6f}), HAZARD);
    // scrap: plates, wires, circuits
    if (in < 4 && r.z < 140) {
      float z = 118 + 5 * noise({r.x * .11f, r.y * .11f, 3});
      h.add(max(r.z - z, in) * .7f, COAL);
      for (int i = 0; i < 34; i++) {
        float x = 100 + 60 * hash3(i, 1, 7), y = HINGE.y + 23 * (2 * hash3(i, 2, 7) - 1), s = 2.5f + 3 * hash3(i, 3, 7), t = hash3(i, 4, 7) * 3.1f, k = (hash3(i, 5, 7) - .5f) * 1.2f;
        V q = r - V{x, y, 123 + 4 * hash3(i, 6, 7)}; float c = cosf(t), n = sinf(t); q = {q.x * c - q.y * n, q.x * n + q.y * c, q.z}; q = {q.x * cosf(k) - q.z * sinf(k), q.y, q.x * sinf(k) + q.z * cosf(k)};
        static const int kinds[] = {METAL, CIRCUIT, RED, RUSTY, BLUE, WIRE, METAL, CIRCUIT, CREAM};
        if (i % 4 == 1) h.add(ring(q, {0, 0, 0}, s, 1.5f), kinds[i * 5 % 9]);
        else h.add(box(q, {0, 0, 0}, {s * 1.5f, s, 1.5f + (i % 3) * 1.1f}, .8f), kinds[i * 5 % 9]);
      }
    }
    // the hood
    V q{r.x - 108, a.y, r.z};
    float outer = max(max(fabsf(q.x) - 20, a.y - 34), max((r.z - 158), (fabsf(q.x) * .55f + (r.z - 158) * .83f - 7)));
    float inner = max(max(fabsf(q.x - 4) - 20, a.y - 30.5f), max(r.z - 154, (fabsf(q.x) * .55f + (r.z - 158) * .83f - 3)));
    float low = 126 - r.z;
    h.add(max(max(outer, -inner), low), GREEN);
    float gap = max(a.y - 30.5f, fabsf(r.x - 112) * .55f + (r.z - 158) * .83f - 3);  // the drum turns back through it
    h.add(max(max(max(fabsf(outer) - 1.4f, low), fabsf(r.x - 125.5f) - 3.5f), -gap), HAZARD);  // its edge
    h.add(box(a, {104, 34, 139}, {5, 3, 14}, 1.5f), RUSTY);
    // hinge and springs on both sides
    h.add(caps(a, {HINGE.x, 32, HINGE.z}, {HINGE.x, 37, HINGE.z}, 6), RUSTY);
    h.add(caps(a, {HINGE.x, 34, HINGE.z}, {HINGE.x, 39, HINGE.z}, 3), METAL);
    h.add(spring(a, {106, 37.5f, 150}, {152, 35.5f, 120}, 3), RED);
    h.add(caps(a, {106, 37.5f, 150}, {152, 35.5f, 120}, 1.6f), METAL);
    // vent on the hood
    float s = r.x - 100 - 4 * roundf(cl((r.x - 100) / 4, -1, 1));
    h.add(box({s, a.y, r.z}, {0, 0, 158.5f}, {1.1f, 12, 1.6f}, .5f), BLACK);
  }
  if (has(JAW)) {
    int mv = moves(JAW);
    V q = r - HINGE; float ro = hypotf(q.x, q.z), y = fabsf(q.y);
    if (ro > 44 || y > 40) { h.add(max(ro - 34, y - 30), STEEL); return; }
    float an = atan2f(q.z, q.x) - opened(), mid = .80f, half = .84f;      // the drum reaches from the lip to the hood
    an -= mid; an -= 6.2831853f * roundf(an / 6.2831853f);
    float side = (fabsf(an) - half) * ro;
    float rib = y - 9 * roundf(cl(y / 9, 0, 3));
    h.add(max(max(fabsf(ro - RADIUS + 2) - 2, y - WIDE), side) * .85f, STEELY + mv);
    h.add(max(max(fabsf(ro - RADIUS) - 1.8f, fabsf(rib) - 1.6f), side) * .85f, STEELY + mv);
    h.add(max(max(fabsf(ro - RADIUS) - 2.4f, y - WIDE - .5f), fabsf(fabsf(an) - half + .07f) * ro - 2.2f) * .85f, RUSTY + mv);
    float arm = max(max(ro - RADIUS, fabsf(y - 28.4f) - 1.3f), side);
    h.add(arm * .85f, STEELY + mv);
  }
}
static H recycler(V p) {
  H h{1e9f, NONE}; P3 q(p); V a = q.a, r = q.r;
  if (iconOnly && a.x > 90) { h.add(a.x - 84, METAL); return h; }
  // the deck with straps down the walls
  if (nearBox(h, a, {86, 30, 92}, {92, 44, 26})) {
    h.add(max(box(a, {0, 0, 110}, {174, 44, 3.5f}, 1.5f), (a.x + a.y - 204) * .7071f), STEEL);
    h.add(max(max(fabsf(a.y - 45) - 1.8f, a.x - 160), fabsf(a.z - 111) - 4.5f), RUSTY);
    for (float u : {52.f, 150.f}) {
      h.add(beam(a, {u, 33, 112}, {u, 66, 56}, 2.6f, 6), STEEL);
      h.add(beam(a, {u, 50, 86}, {u, 60, 68}, 4, 4.5f), GREEN);
    }
    // hoses along the walls
    h.add(hose(a, {56, 55, 88}, {144, 55, 88}, 4.4f), COPPER);
    h.add(hose(a, {0, 56, 84}, {48, 55, 88}, 4.4f), COPPER);
    h.add(box(a, {100, 54, 88}, {6, 6.5f, 7}, 2), METAL);
    h.add(box(a, {0, 54, 90}, {20, 6, 11}, 2), GREEN);
    float s = a.x - 6 * roundf(cl(a.x / 6, 0, 2));
    h.add(box({s, a.y, a.z}, {0, 60, 90}, {1.6f, 1.2f, 7}, .5f), BLACK);
  }
  press(h, a, r);
  bin(h, r);
  // the chimney: a bulb with a riveted band, a neck and a yellow mouth
  V c = r - V{CHIMNEY.x, 0, 0}; float ro = hypotf(c.x, c.y);
  if (nearBox(h, c, {0, 0, 152}, {27, 27, 48})) {
    h.add(cylz(c, {0, 0, 117}, 25, 6, 2), GREEN);
    float bulb = len(V{c.x, c.y, (c.z - 124) * .82f}) - 23;
    h.add(max(bulb, 114 - c.z) * .85f, STEELY);
    h.add(ring(c, {0, 0, 128}, 22.6f, 1.8f), RUSTY);
    float neck = max(ro - 13.5f + (c.z - 140) * .075f, fabsf(c.z - 164) - 24);
    h.add(neck, RUSTY);
    for (int i = 0; i < 8; i++) { float an = i * .7854f + .39f; V f{cosf(an), sinf(an), 0}; h.add(beam(c, f * 14 + V{0, 0, 144}, f * 11.5f + V{0, 0, 182}, 1.6f, 1.3f, .5f), STEELY); }
    h.add(ring(c, {0, 0, 150}, 13.5f, 1.8f), METAL);
    h.add(max(max(ro - 12.5f, 8.2f - ro), fabsf(c.z - 188) - 7.5f), CREAM);
    h.add(ring(c, {0, 0, 195.5f}, 10.4f, 2.2f), CREAM);
    h.add(max(ro - 9, fabsf(c.z - 186) - 3), COAL);
  }
  // the green lamp beside it
  if (nearBox(h, r, {62, -34, 124}, {26, 14, 22})) {
    h.add(box(r, {62, -35, 119}, {17, 8, 7}, 2), GREEN);
    h.add(cylz(r, LAMP_AT + V{0, 0, -4}, 6, 3), RUSTY);
    h.add(max(len(V{r.x - LAMP_AT.x, r.y - LAMP_AT.y, (r.z - LAMP_AT.z) * .7f}) - 4.6f, LAMP_AT.z - 4 - r.z), GLASS);
  }
  // a motor with a gear on the other side
  if (nearBox(h, r, {62, 34, 122}, {24, 14, 16})) {
    V m{r.y - 34, r.z - 122, r.x};
    h.add(cylz(m, {0, 0, 62}, 9.5f, 14, 2), GREEN);
    float an = atan2f(m.y, m.x) / .5236f; an = fabsf(an - roundf(an)) * .5236f * 11;
    h.add(max(max(hypotf(m.x, m.y) - 11, fabsf(m.z - 44) - 2.5f), an - 3.4f) * .8f, METAL);
    h.add(cylz(m, {0, 0, 78}, 7, 3, 1), RUSTY);
  }
  // the boiler beside the bin
  V b = r - V{BOILER.x, BOILER.y, 0};
  if (nearBox(h, b, {0, 0, 132}, {26, 20, 34})) {
    h.add(cylz(b, {0, 0, 116}, 17.5f, 5, 1.5f), RUSTY);
    h.add(cylz(b, {0, 0, 129}, 14, 10, 1), GLOW);
    for (int i = 0; i < 6; i++) { float an = i * 1.0472f + .3f; h.add(box({(b.x * cosf(an) + b.y * sinf(an)), -b.x * sinf(an) + b.y * cosf(an), b.z}, {15.2f, 0, 129}, {1.6f, 2.2f, 10}, .7f), RUSTY); }
    h.add(ring(b, {0, 0, 129}, 15.3f, 1.4f), CREAM);
    h.add(cylz(b, {0, 0, 141}, 17, 3, 1.5f), CREAM);
    h.add(max(len(V{b.x, b.y, (b.z - 143) * .95f}) - 14, 142 - b.z), STEELY);
    h.add(cylz(b, {0, 0, 158}, 5, 4, 1.5f), STEELY);
    V d = V{-(r.x - BOILER.x + 13), 0, r.z - 158}; h.add(max(arch({d.x, d.z, r.y - BOILER.y}, 13, 4), 152 - r.z), COPPER);
    h.add(hose(r, {BOILER.x - 26, BOILER.y, 156}, {BOILER.x - 28, BOILER.y, 118}, 4), COPPER);
  }
  // cables
  if (nearBox(h, r, {70, 0, 134}, {70, 46, 34})) {
    h.add(cable(r, {38, 28, 140}, {54, 30, 130}, 9, 1.5f), BLUE);
    h.add(cable(r, {34, -36, 146}, {58, -28, 128}, 10, 1.5f), BLUE);
    h.add(cable(r, {62, -32, 126}, {94, -30, 142}, 9, 1.5f), RED);
    h.add(cable(r, {74, 10, 134}, {94, 6, 148}, 7, 1.5f), BLUE);
    h.add(cable(r, {70, 36, 130}, {112, 22, 136}, 8, 1.5f), RED);
    h.add(cable(r, {15, 40, 160}, {52, 14, 146}, 6, 1.5f), RED);
  }
  if (iconOnly) h.d = max(h.d, a.x - 84);
  return h;
}

// Where the point of a moving part is while the part rests, for the texture
static V resting(V m) {
  if (part == WORKS) {
    V r = m.x < 0 ? V{-m.x, -m.y, m.z} : m;
    if (r.z > 140.5f) { r.y -= moved(); return r; }
    // every tooth gets the same texture, so that the loop has no jump
    V q = r - ROLLER; const float st = 6.2831853f / TEETH;
    float ro = hypotf(q.x, q.z), an = atan2f(q.z, q.x) + rolled(); an -= st * roundf(an / st);
    return ROLLER + V{ro * cosf(an), q.y, ro * sinf(an)};
  }
  if (part == JAW) {
    V r = m.x < 0 ? V{-m.x, -m.y, m.z} : m, q = r - HINGE; float ro = hypotf(q.x, q.z), an = atan2f(q.z, q.x) - opened();
    return HINGE + V{ro * cosf(an), q.y, ro * sinf(an)};
  }
  return m;
}

// ---- Light, drawn over the wagon while it works: the lamp, the fire in the boiler and in the chimney
static V light(int, V m, int k) {
  V r = m.x < 0 ? V{-m.x, -m.y, m.z} : m;
  const V green{.35f, 1, .10f}, fire{1, .48f, .10f};
  float d = max(len(r - LAMP_AT) - 5, 0.f), g = d < 1.4f && k == GLASS ? 1 : .55f * expf(-d / 9);
  V c = r - V{CHIMNEY.x, 0, 0}, b = r - V{BOILER.x, BOILER.y, 0};
  float f = k == GLOW ? .75f + .4f * fbm(b * .3f) - .02f * fabsf(b.z - 127) : .30f * expf(-max(hypotf(b.x, b.y) - 15, 0.f) / 7 - fabsf(b.z - 129) / 9);
  if (hypotf(c.x, c.y) < 9.5f && c.z > 180) f = max(f, .8f);
  return green * g + fire * cl(f);
}

// Sheets of the parts: canvas, number of pictures, the point in its middle.
// full = 128 directions of the full turn, for a part of the front end. lit = light on what the picture shows, not the part itself
struct Part { const char* name; int part, w, h, n; V at; bool full, lit; };
static const Part PARTS[] = {
  {"works", WORKS, 120, 120, STEPS, {0, 0, 140}, false, false},
  {"jaw", JAW, 124, 124, OPENINGS, {126, 0, 134}, true, false},
  {"glow", LIGHTS, 180, 180, 1, {100, 0, 140}, true, true}
};
