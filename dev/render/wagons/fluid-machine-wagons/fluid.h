// Refinery and chemical wagon: windows on both sides of the wagon, pumps, chimney in the middle.
// Tinted at runtime: FLUID (windows, reactor) and VAT. MOVING parts are in *Moving(), animated by `turn` (one turn = one cycle).
static float rrect(float x, float y, float hx, float hy, float r) {
  float a = fabsf(x) - hx + r, b = fabsf(y) - hy + r;
  return hypotf(max(a, 0.f), max(b, 0.f)) + min(max(a, b), 0.f) - r;
}
// Window lying on the sloped side of the wagon, between the straps. round = three portholes, else one wide window with bars
static void sideWindow(H& h, V a, bool round, int trim) {
  const V n{0, .866f, .5f}, t{0, -.5f, .866f}, o{0, 44.4f, 84};
  V q = a - o; float x = a.x, y = dot(q, t), d = dot(q, n);
  float g = max(max(x - 46, fabsf(y) - 24), fabsf(d) - 9); if (g > 10) { h.add(g, STEEL); return; }
  float plate = max(rrect(x, y, 42, 20, 6), fabsf(d) - 3);
  if (round) {
    float cx = x - 27 * roundf(min(x / 27, 1.f)), r = hypotf(cx, y);
    h.add(max(plate, 11.5f - r), STEEL);
    h.add(max(max(r - 11.8f, d - 1.8f), -3 - d), FLUID);
    h.add(max(max(fabsf(r - 13) - 1.9f, d - 5.5f), -d), trim);
    float an = atan2f(y, cx), k = an - .785398f * roundf(an / .785398f);
    h.add(len({r * cosf(k) - 13, r * sinf(k), d - 5.3f}) - 1.1f, METAL);
  } else {
    float in = rrect(x, y, 35, 13, 4);
    h.add(max(plate, -in), STEEL);
    h.add(max(max(in, d - 1.8f), -3 - d), FLUID);
    h.add(max(max(max(rrect(x, y, 38.5f, 16.5f, 5), -in), d - 5), -d), trim);
    h.add(max(max(fabsf(x - 11.7f) - 1.3f, fabsf(y) - 14), max(d - 4.6f, -d)), METAL);
    float kx = x - 11.f * roundf(min(x / 11.f, 3.f));
    h.add(len({kx, fabsf(y) - 14.8f, d - 5}) - 1.1f, METAL);
  }
}
// Twin piston pump with a flywheel on both sides, standing at u = c. r = point folded by the half turn
static void pumpBody(H& h, V r, float c, int trim) {
  V m{r.x, fabsf(r.y), r.z};
  h.add(box(m, {c, 0, 121}, {8, 24, 4}), STEEL);
  h.add(cylz(m, {c, 11, 130}, 6.2f, 10, 1.5f), METAL);
  h.add(cylz(m, {c, 11, 139}, 7.2f, 1.6f), trim);
  h.add(box(m, {c, 0, 129}, {4.5f, 5, 7}), trim);
  h.add(cyly(m, {c, 20, 131}, 2.2f, 7), STEEL);
}
static void pumpMoving(H& h, V r, float c, int wheel, int cap) {
  float g = box(r, {c, 0, 142}, {14, 34, 26}, 0); if (g > 10) { h.add(g, STEEL + MOVING); return; }
  float lift = 6.5f * sinf(turn) * (r.y < 0 ? -1.f : 1.f), ay = fabsf(r.y), z = 150 + lift;
  V m{r.x, ay, r.z};
  h.add(max(hypotf(r.x - c, ay - 11) - 2.4f, max(r.z - z, 136 - r.z)) * .9f, METAL + MOVING);
  h.add(cylz(m, {c, 11, z}, 5.6f, 2.8f), cap + MOVING);
  float X = r.x - c, Z = r.z - 131, ro = hypotf(X, Z), an = atan2f(Z, X) - turn;
  h.add(max(fabsf(ro - 11) - 1.9f, fabsf(ay - 27.5f) - 2), wheel + MOVING);
  float sp = fabsf(sinf(an * 1.5f)) * ro * .66f - 1.4f;
  h.add(max(max(sp, ro - 10.5f), fabsf(ay - 27.5f) - 1.2f) * .7f, METAL + MOVING);
  h.add(max(ro - 3.2f, fabsf(ay - 28) - 2.6f), STEEL + MOVING);
}

static void refineryMoving(H& h, V p) { pumpMoving(h, P3(p).r, 48, RED, YELLOW); }
static H refinery(V p) {
  H h{1e9f, NONE}; P3 q(p); V a = q.a, r = q.r;
  deck(h, a, 0, 57, 36, YELLOW);
  if (!iconOnly) sideWindow(h, a, true, YELLOW);
  if (nearBox(h, p, {0, 0, 167}, {62, 44, 55})) {
    // two tall columns, two shorter ones, platforms and pipes
    h.add(cylz(r, {24, 13, 164}, 12, 47, 4), WHITE);
    for (int i = 0; i < 3; i++) h.add(cylz(r, {24, 13, 134.f + i * 28}, 13.4f, 1.8f), i == 1 ? RED : STEEL);
    h.add(cylz(r, {24, -16, 145}, 10, 28, 4), METAL);
    h.add(cylz(r, {24, -16, 158}, 11.3f, 1.8f), YELLOW);
    h.add(cylz(r, {24, -16, 134}, 11.3f, 1.8f), STEEL);
    h.add(max(cylz(r, {24, 13, 182}, 17, 1.3f), -cylz(r, {24, 13, 182}, 11, 9)), STEEL);
    h.add(ring(r, {24, 13, 190}, 16.5f, 1), YELLOW);
    h.add(caps(r, {24, 13, 208}, {24, 13, 214}, 3), METAL);
    h.add(caps(r, {24, 13, 213}, {7, 26, 206}, 2.4f), METAL);
    h.add(caps(r, {7, 26, 206}, {7, 26, 120}, 2.4f), METAL);
    h.add(caps(r, {24, -16, 174}, {9, -10, 178}, 2.6f), COPPER);
    h.add(caps(r, {9, -10, 178}, {9, -10, 120}, 2.6f), COPPER);
    // flare stack in the middle, with a crown like on the refinery
    h.add(cylz(p, {0, 0, 160}, 4.6f, 44), STEEL);
    h.add(cylz(p, {0, 0, 124}, 8, 7, 2), METAL);
    h.add(cylz(p, {0, 0, 188}, 6, 1.6f), RED);
    float ro = hypotf(p.x, p.y), an = atan2f(p.y, p.x);
    h.add(max(fabsf(ro - 6) - 1.3f, fabsf(p.z - 207) - 5), METAL);
    h.add(max(max(fabsf(ro - 7.6f) - 1, fabsf(p.z - 207) - 7), fabsf(sinf(an * 3)) * 2.5f - 1) * .7f, STEEL);
    pumpBody(h, r, 48, YELLOW);
    if (part != BODY) refineryMoving(h, p);
  }
  if (iconOnly) return h;
  deck(h, a, 125, 46, 30, YELLOW);
  if (nearBox(h, a, {115, 0, 134}, {60, 34, 26})) {
    // two storage tanks lying side by side
    h.add(cylx(a, {127, 14, 133}, 12.5f, 36, 6), WHITE);
    for (int i = -1; i <= 1; i++) h.add(cylx(a, {127.f + i * 22, 14, 133}, 13.4f, 1.6f), i ? STEEL : RED);
    h.add(box(a, {127, 0, 121}, {34, 24, 4}), STEEL);
    h.add(cylz(a, {116, 14, 147}, 4, 3), YELLOW);
    h.add(caps(a, {138, 14, 146}, {138, 0, 152}, 2.4f), COPPER);
    h.add(caps(a, {138, 0, 152}, {74, 0, 152}, 2.4f), COPPER);
    h.add(caps(a, {74, 0, 152}, {56, 0, 126}, 2.4f), COPPER);
  }
  return h;
}

static void chemicalMoving(H& h, V p) {
  pumpMoving(h, P3(p).r, 44, YELLOW, RED);
  // drive of the stirrer around the chimney: a quarter turn per cycle
  float g = cylz(p, {0, 0, 184}, 26, 8, 0); if (g > 10) { h.add(g, STEEL + MOVING); return; }
  float c = cosf(turn / 4), s = sinf(turn / 4); V k{p.x * c + p.y * s, p.y * c - p.x * s, p.z};
  float ro = hypotf(k.x, k.y);
  h.add(max(gear(k, {0, 0, 183}, 12.5f, 2.6f, 8), 7 - ro), YELLOW + MOVING);
  float arm = min(max(fabsf(k.x) - 1.8f, fabsf(k.y) - 21), max(fabsf(k.y) - 1.8f, fabsf(k.x) - 21));
  h.add(max(max(arm, fabsf(k.z - 187) - 1.5f), 7 - ro), METAL + MOVING);
  V b{max(fabsf(k.x), fabsf(k.y)), min(fabsf(k.x), fabsf(k.y)), k.z};
  h.add(ball(b, {21, 0, 187}, 3.4f), RED + MOVING);
}
static H chemical(V p) {
  H h{1e9f, NONE}; P3 q(p); V a = q.a, r = q.r;
  deck(h, a, 0, 57, 36, GREEN);
  if (!iconOnly) sideWindow(h, a, false, GREEN);
  if (nearBox(h, p, {0, 0, 167}, {60, 44, 55})) {
    // reactor with a window all around and a chimney, pumps on both ends
    h.add(cylz(p, {0, 0, 146}, 23, 28, 7), WHITE);
    h.add(max(fabsf(hypotf(p.x, p.y) - 23) - 1.4f, fabsf(p.z - 145) - 9), FLUID);
    float an = atan2f(p.y, p.x), ro = hypotf(p.x, p.y);
    h.add(max(max(fabsf(ro - 24) - 1.6f, fabsf(p.z - 145) - 10), fabsf(sinf(an * 5)) * 24 / 5 - 1.4f) * .7f, STEEL);
    h.add(cylz(p, {0, 0, 157}, 25, 2.2f), GREEN);
    h.add(cylz(p, {0, 0, 133}, 25, 2.2f), GREEN);
    h.add(cylz(p, {0, 0, 176}, 9, 4), STEEL);
    h.add(max(cylz(p, {0, 0, 194}, 6, 20), -cylz(p, {0, 0, 214}, 4.2f, 9)), METAL);
    h.add(max(cylz(p, {0, 0, 211}, 7.4f, 2.4f), -cylz(p, {0, 0, 214}, 4.2f, 9)), STEEL);
    h.add(caps(a, {44, 0, 134}, {37, 0, 164}, 2.8f), COPPER);
    h.add(caps(a, {37, 0, 164}, {14, 0, 169}, 2.8f), COPPER);
    h.add(caps(r, {24, 26, 120}, {24, 26, 158}, 2.4f), RED);
    h.add(caps(r, {24, 26, 158}, {12, 12, 166}, 2.4f), RED);
    pumpBody(h, r, 44, GREEN);
    if (part != BODY) chemicalMoving(h, p);
  }
  if (iconOnly) return h;
  deck(h, a, 125, 46, 30, GREEN);
  if (nearBox(h, a, {118, 0, 132}, {56, 34, 24})) {
    // open vats
    for (int i = 0; i < 2; i++) {
      V c{104.f + i * 42, 0, 0};
      h.add(max(cylz(a, {c.x, 0, 130}, 19, 13, 1.5f), -cylz(a, {c.x, 0, 142}, 16, 9)), STEEL);
      h.add(max(cylz(a, {c.x, 0, 142}, 20.5f, 2), -cylz(a, {c.x, 0, 142}, 16, 9)), i ? GREEN : YELLOW);
      h.add(cylz(a, {c.x, 0, 137}, 16.5f, 1), VAT);
      h.add(box(a, {c.x, 0, 146}, {2, 20, 1.6f}), STEEL);
      h.add(cylz(a, {c.x, 0, 149}, 5, 4), METAL);
    }
    h.add(caps(a, {54, 0, 126}, {88, 0, 126}, 3.4f), COPPER);
  }
  return h;
}
