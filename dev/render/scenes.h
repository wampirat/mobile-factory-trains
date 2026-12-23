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

static H tender(V p) {
  H h{1e9f, NONE}; P3 q(p); V a = q.a;
  if (!iconOnly) hopper(h, p, 125, COAL, RED);
  deck(h, a, 0, 57, 36, RED);
  if (nearBox(h, p, {0, 0, 145}, {60, 40, 34})) {
    // drums of fuel in a rack, and a bunker of coal between them
    for (int i = 0; i < 2; i++) {
      V c{40, 0, i ? 142.f : 125.f}; float d = cyly(a, c, 9.5f, 27, 2);
      h.add(d, i ? YELLOW : RED);
      h.add(max(cyly(a, c, 10.4f, 21), -cyly(a, c, 20, 18, 0)), METAL);
      h.add(max(cyly(a, c, 10.4f, 9), -cyly(a, c, 20, 6, 0)), METAL);
      h.add(cyly(a, c, 4, 28.5f), BLACK);
    }
    h.add(box(a, {53, 22, 136}, {2, 3, 20}), STEEL);
    h.add(box(a, {27, 22, 136}, {2, 3, 20}), STEEL);
    h.add(beam(a, {27, 22, 155}, {53, 22, 155}, 3, 2), RED);
    float in = max(max(a.x - 21, a.y - 27), 116 - p.z);
    h.add(max(max(max(a.x - 24, a.y - 30), fabsf(p.z - 130) - 14), -in), STEEL);
    h.add(max(max(max(a.x - 26, a.y - 32), fabsf(p.z - 143) - 2.2f), -max(a.x - 21, a.y - 27)), YELLOW);
    if (in < 12) h.add(max(lumps(q.r, {0, 0}, 24, 30, 147, 9), max(a.x - 21.5f, a.y - 27.5f)) * .8f, COAL);
  }
  return h;
}

static float gear(V p, V c, float R, float hz, int n) {
  V d = p - c; float ro = hypotf(d.x, d.y), an = atan2f(d.y, d.x);
  float rim = R + 2.6f * cl(cosf(an * n) * 2.2f, -1, 1);
  return max(max(ro - rim, fabsf(d.z) - hz), R * .30f - ro) * .75f;
}
static H assembler(V p) {
  H h{1e9f, NONE}; P3 q(p); V a = q.a;
  deck(h, a, 0, 57, 36, GREEN);
  if (nearBox(h, p, {0, 0, 145}, {58, 42, 38})) {
    // housing with cut corners, a big gear on top
    float b = max(max(a.x - 48, a.y - 33), (a.x + a.y - 66) * .707f);
    h.add(max(b, fabsf(p.z - 132) - 14), GREEN);
    h.add(max(b + 3, fabsf(p.z - 148) - 3), STEEL);
    h.add(max(b - 1.5f, fabsf(p.z - 124) - 2), STEEL);
    h.add(gear(p, {0, 0, 156}, 26, 4, 12), METAL);
    h.add(gear(p, {0, 0, 161}, 15, 3, 8), YELLOW);
    h.add(cylz(p, {0, 0, 163}, 6, 6), STEEL);
    h.add(gear(q.r, {37, 0, 155}, 8, 3, 6), METAL);
    h.add(cylz(a, {37, 0, 157}, 3, 4), STEEL);
    h.add(box(a, {0, 33, 135}, {17, 2, 7}), BLACK);
    h.add(box(a, {0, 34, 135}, {14, 1.6f, 4.5f}), GLASS);
    h.add(cylz(a, {38, 23, 150}, 4, 10), METAL);
  }
  if (iconOnly) return h;
  deck(h, a, 125, 46, 30, GREEN);
  if (nearBox(h, a, {118, 0, 145}, {56, 34, 38})) {
    // robot arm, crates and a stack of plates
    V r = q.r;
    h.add(cylz(r, {92, 0, 121}, 11, 5), YELLOW);
    h.add(caps(r, {92, 0, 124}, {100, 6, 152}, 5), YELLOW);
    h.add(cyly(r, {100, 6, 152}, 6, 7), STEEL);
    h.add(caps(r, {100, 6, 152}, {126, 2, 146}, 3.6f), YELLOW);
    h.add(cylz(r, {126, 2, 142}, 4, 6), METAL);
    h.add(box(r, {148, -10, 128}, {15, 13, 11}), CRATE);
    h.add(box(r, {148, -10, 128}, {16, 3, 12}), STEEL);
    h.add(box(r, {149, 15, 124}, {12, 9, 7}), CRATE);
    for (int i = 0; i < 4; i++) h.add(box(r, {122.f + (i & 1), 3, 120.f + i * 4}, {9, 13, 1.6f}, .6f), i & 1 ? COPPER : METAL);
  }
  return h;
}
