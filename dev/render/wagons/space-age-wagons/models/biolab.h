// Biolab: a mind under a metal net on a drum with windows, crowned with flasks and held by arches, and a carousel of flasks, a sample tube and a cabinet with a fan at each end
namespace biolab {
static const int N = 8;                              // pictures of a fifth of a turn
static const V CAROUSEL{96, 6, 162}, CROWN{0, 0, 205}, FAN{146, 20, 139}, MIND{0, 0, 130};
static float turn() { return turned(P1, 1.2566371f, N); }
static float wheel() { return turned(P3, 1.0471976f, N); }
static float blow() { return turned(P2, 6.2831853f / 5, 6); }
static float net(V p) { V d = p - MIND; float lat = min(fabsf(d.z - 16), fabsf(d.z - 34)); return min(d.z < 35 ? spokes(d, 10) : 9.f, min(lat, d.z > 16 ? 9.f : spokes(d, 10, .314f))); }
// A wheel of n violet flasks around c
static void flasks(H& h, V r, V c, int n, float an, float big, int mv) {
  V d = spin(r, c, -an) - c, e = around(d, n);
  h.add(cylz(d, {0, 0, -4}, 7 * big, 8, 1), STEELY + mv); h.add(cylz(d, {0, 0, 4}, 10 * big, 2.6f, 1.2f), BRASS + mv); h.add(cylz(d, {0, 0, 7.5f}, 5 * big, 2, 1), METAL + mv);
  h.add(cylx(e, {13 * big, 0, 0}, 5.6f * big, 3, 1), STEELY + mv); h.add(caps(e, {16 * big, 0, 0}, {25 * big, 0, 0}, 4.9f * big), VIOLET + mv);
  h.add(cylx(e, {20.5f * big, 0, 0}, 5.5f * big, 1, .5f), METAL + mv); h.add(cylx(e, {30 * big, 0, 0}, 3.2f * big, 2, 1), METAL + mv);
}
static H model(V p) {
  H h{1e9f, NONE}; Sides q(p); V a = q.a, r = q.r;
  if (cutIcon(h, a, 72)) return h;
  deck(h, a, r, BRASS, BOXES, 0, false);
  panel(h, p, BRASS);
  if (nearBox(h, a, {0, 0, 165}, {56, 54, 58})) {
    V d = p - MIND; float ro = len(d), rc = hypotf(p.x, p.y);
    // the drum: windows between pillars, under a cornice
    h.add(cylz(p, {0, 0, 114}, 50, 3, 1), STEELY); h.add(max(max(rc - 45, fabsf(p.z - 123) - 9), -(ro - 40)), BRASS); h.add(cylz(p, {0, 0, 134}, 50, 2.4f, 1.2f), BRASS); h.add(ring(p, {0, 0, 130}, 48, 1.8f), RUSTY);
    { V e = around(p, 20); h.add(caps(e, {47.5f, 0, 116}, {47.5f, 0, 130}, 2.1f), CREAM); V g = around(p, 20, .157f); h.add(max(max(box({g.x, g.y, p.z}, {45, 0, 121}, {1.6f, 4, 5}, 1), -1e9f), -(rc - 38)), CYANGLASS); h.add(max(hypotf(g.y, p.z - 125.5f) - 4, fabsf(rc - 45) - 1.6f), CYANGLASS); }
    // folds and lumps
    float f = fabsf(noise(p * .105f + V{3, 5, 7}) - .5f) * 2, lump = noise(p * .068f + V{9, 1, 4});
    h.add((ro - 38 - 5.5f * sstep(0, .35f, f) - 3 * lump) * .6f, FLESH);
    float shell = fabsf(ro - 47.5f);
    h.add(max(max(shell - 1.5f, net(p) - 1.6f), 134 - p.z) * .9f, METAL);
    for (int i = 0; i < 2; i++) { float z = i ? 34 : 16, R = sqrtf(47.5f * 47.5f - z * z); V n = around(d, 10); h.add(len(n - V{R, 0, z}) - 3.3f, BRASS); }
    // the lantern on top carries the crown
    h.add(cylz(p, {0, 0, 177}, 17, 3, 1.5f), BRASS); { V e = around(p, 6); h.add(caps(e, {11, 0, 178}, {11, 0, 190}, 1.7f), CREAM); } h.add(cylz(p, {0, 0, 184}, 8, 7, 1), VIOLET);
    h.add(max(rc - 14 + (p.z - 189) * .8f, fabsf(p.z - 193) - 4) * .78f, BRASS); h.add(ring(p, {0, 0, 190}, 13.6f, 1.6f), METAL);
    if (has(P3)) { int mv = moves(P3); flasks(h, p, CROWN, 6, wheel(), 1.12f, mv); V t = p - CROWN; h.add(caps(t, {0, 0, 8}, {0, 0, 13}, 1.8f), BRASS + mv); h.add(ball(t, {0, 0, 13}, 3), VIOLET + mv); }
    // a lens that looks in
    V e = norm(V{.55f, .62f, .56f}); V g = r - MIND; float al = dot(g, e), rr = len(g - e * al);
    h.add(max(rr - 10, fabsf(al - 48) - 7), TEAL); h.add(max(fabsf(rr - 10) - 2, fabsf(al - 54) - 2), BRASS); h.add(max(rr - 7.4f, fabsf(al - 55.5f) - 1.5f), CYANGLASS);
  }
  // four arches that hold the dome
  if (nearBox(h, a, {44, 22, 152}, {30, 18, 46})) {
    h.add(bend(a, {66, 36, 118}, {66, 34, 190}, {12, 10, 182}, 3.4f, 0), BRASS); h.add(bend(a, {66, 36, 134}, {56, 30, 168}, {37, 24, 160}, 2, 0), STEELY);
    h.add(box(a, {66, 36, 118}, {7, 6, 9}, 2), BRASS); h.add(box(a, {66, 36, 128}, {5, 4.5f, 3}, 1), CREAM); h.add(cylz(a, {61, 34, 164}, 2, 5, 1), METAL); h.add(ball(a, {61, 34, 171}, 2.8f), BRASS);
  }
  // column of the carousel
  if (nearBox(h, r, {96, 6, 142}, {34, 34, 40})) {
    V c = r - V{CAROUSEL.x, CAROUSEL.y, 0};
    h.add(cylz(c, {0, 0, 118}, 19, 6, 2), BRASS); h.add(cylz(c, {0, 0, 136}, 11.5f, 15, 2), WHITE);
    h.add(max(max(spokes(c, 6) - 1.5f, hypotf(c.x, c.y) - 13), fabsf(c.z - 136) - 14), RUSTY);
    h.add(max(max(hypotf(c.x, c.y) - 15, 9 - hypotf(c.x, c.y)), fabsf(c.z - 152) - 3), STEELY);
    if (has(P1)) flasks(h, r, CAROUSEL, 5, turn(), 1, moves(P1));
  }
  // sample tube
  if (nearBox(h, r, {138, -24, 124}, {32, 16, 18})) {
    h.add(cylx(r, {138, -24, 126}, 9.5f, 14, 1), GOO);
    for (int i = -1; i <= 1; i += 2) { h.add(cylx(r, {138.f + i * 17, -24, 126}, 12, 5, 3), METAL); h.add(box(r, {138.f + i * 17, -24, 115}, {4, 9, 6}, 1.5f), RUSTY); }
    h.add(ball(r, {162, -24, 126}, 8), METAL); h.add(caps(r, {126, -14.5f, 126}, {150, -14.5f, 126}, 1.4f), BRASS); h.add(caps(r, {126, -33.5f, 126}, {150, -33.5f, 126}, 1.4f), BRASS);
  }
  if (nearBox(h, r, {146, 18, 126}, {24, 24, 18})) {
    h.add(box(r, {146, 20, 124}, {18, 18, 13}, 2.5f), STEELY); h.add(max(fabsf(box({r.x, r.y, 0}, {146, 20, 0}, {18, 18, 9}, 2.5f)) - 1.2f, fabsf(r.z - 118) - 2), BRASS);
    fanHole(h, r - FAN + V{0, 0, 3}, 12, METAL); if (has(P2)) fan(h, r - FAN, 12, 5, blow(), moves(P2));
    h.add(box(r, {165, 20, 124}, {2, 11, 7}, 1), CYANGLASS);
  }
  if (nearBox(h, r, {76, -20, 130}, {40, 24, 24})) {
    h.add(bend(r, {44, -14, 118}, {62, -20, 142}, {80, -18, 120}, 4), RUSTY); h.add(bend(r, {80, -4, 120}, {96, -30, 134}, {120, -24, 128}, 3.4f, 0), TEAL);
    h.add(cable(r, {40, 20, 130}, {86, 12, 128}, 9, 1.6f), RED);
    // tweezers on a coil, as on the roof of the building
    h.add(box(r, {76, -28, 119}, {9, 8, 6}, 2), CREAM);
  }
  return cut(h, a, 68);
}
static V resting(V m) { V r = fold(m); if (part == P3) return spin(m, CROWN, -wheel()); if (part == P1) return spin(r, CAROUSEL, -turn()); return part == P2 ? fanRest(r, FAN, blow()) : m; }
static V light(V m, int k) {
  const V violet{.60f, .10f, 1};
  if (sheet == 7) return panelLight(m, k, {.75f, .25f, 1}, {.25f, .95f, .55f});
  if (sheet == 3) return violet * (k == VIOLET && m.z > 194 ? .75f : .22f * near0(len(m - CROWN) - 24, 8)) * (1 - sstep(44, 56, hypotf(m.x, m.y)));
  if (sheet == 1) { V r = fold(m); float c = len(r - CAROUSEL); return violet * (k == VIOLET ? .75f : .22f * near0(c - 22, 8)) * (1 - sstep(36, 44, c)); }
  if (sheet == 5) {  // thoughts that run along the net
    V d = m - MIND; if (len(d) > 64 || hypotf(m.x, m.y) > 54) return {0, 0, 0};
    if (k == CYANGLASS && m.z < 134) return V{1, .62f, .22f} * .85f;
    if (k == VIOLET) return violet * .8f; if (m.z < 128) return {0, 0, 0};
    float g = 0;
    for (int i = 0; i < 9; i++) {
      int s = phase * 0 + i; float t = (float)phase / 8 + hash3(s, 1, 9); t -= floorf(t);
      float an = 6.2831853f * hash3(s, 2, 9), z = .12f + .8f * hash3(s, 3, 9), R = sqrtf(1 - z * z); V c = V{R * cosf(an), R * sinf(an), z} * 44;
      float on = sstep(0, .15f, t) * (1 - sstep(.25f, .7f, t)); g = max(g, on * near0(len(d - c) - 2 - 13 * t, 5));
    }
    return V{1, .35f, .75f} * ((k == FLESH ? .85f : .4f) * g) + V{.35f, .06f, .16f} * (k == FLESH ? .35f : 0);
  }
  V r = fold(m); if (r.x < 58) return {0, 0, 0};
  return V{.40f, .9f, .10f} * (k == GOO ? .6f : .22f * near0(hypotf(r.y + 24, r.z - 126) - 10, 4) * near0(fabsf(r.x - 138) - 13, 4)) + V{.1f, .8f, .9f} * (k == CYANGLASS && r.x > 120 ? .7f : 0);
}
}
