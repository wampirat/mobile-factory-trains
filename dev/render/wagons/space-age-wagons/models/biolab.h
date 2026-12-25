// Biolab: a mind under a metal net in the middle, a carousel of flasks, a sample tube and a cabinet with a fan at each end
namespace biolab {
static const int N = 8;                              // pictures of a fifth of a turn
static const V CAROUSEL{96, 6, 176}, FAN{146, 20, 139}, MIND{0, 0, 118};
static float turn() { return turned(P1, 1.2566371f, N); }
static float blow() { return turned(P2, 6.2831853f / 5, 6); }
static float net(V p) { V d = p - MIND; float lat = min(fabsf(d.z - 17), fabsf(d.z - 33)); return min(d.z < 34 ? spokes(d, 8) : 9.f, min(lat, d.z > 17 ? 9.f : spokes(d, 8, .39f))); }
static H model(V p) {
  H h{1e9f, NONE}; Sides q(p); V a = q.a, r = q.r;
  if (cutIcon(h, a, 60)) return h;
  deck(h, a, r, BRASS, BOXES);
  if (nearBox(h, a, {0, 0, 136}, {54, 48, 32})) {
    V d = p - MIND; float ro = len(d);
    h.add(max(max(hypotf(p.x, p.y) - 45, fabsf(p.z - 118) - 7), -(ro - 38)), BRASS);
    h.add(ring(p, {0, 0, 125}, 44.5f, 2), STEELY); h.add(max(max(spokes(p, 16) - 1.5f, hypotf(p.x, p.y) - 46.5f), fabsf(p.z - 118) - 7), RUSTY);
    // folds and lumps
    float f = fabsf(noise(p * .115f + V{3, 5, 7}) - .5f) * 2, lump = noise(p * .075f + V{9, 1, 4});
    h.add((ro - 36.5f - 5.5f * sstep(0, .35f, f) - 3 * lump) * .6f, FLESH);
    float shell = fabsf(ro - 45.5f);
    h.add(max(max(shell - 1.4f, net(p) - 1.5f), 124 - p.z) * .9f, METAL);
    for (int i = 0; i < 2; i++) { float z = i ? 33 : 17, R = sqrtf(45.5f * 45.5f - z * z); V n = around(d, 8); h.add(len(n - V{R, 0, z}) - 3.2f, CREAM); }
    h.add(cylz(p, {0, 0, 163.5f}, 9, 2.5f, 1.2f), METAL); h.add(cylz(p, {0, 0, 167}, 5, 2, 1), CREAM);
    // a lens that looks in
    V e = norm(V{.55f, .62f, .56f}); V g = r - MIND; float al = dot(g, e), rr = len(g - e * al);
    h.add(max(rr - 11, fabsf(al - 47) - 7), TEAL); h.add(max(fabsf(rr - 11) - 2, fabsf(al - 53) - 2), METAL); h.add(max(rr - 8, fabsf(al - 54.5f) - 1.5f), CYANGLASS);
  }
  // column of the carousel
  if (nearBox(h, r, {96, 6, 146}, {34, 34, 44})) {
    V c = r - V{CAROUSEL.x, CAROUSEL.y, 0};
    h.add(cylz(c, {0, 0, 118}, 19, 6, 2), BRASS); h.add(cylz(c, {0, 0, 143}, 11.5f, 22, 2), WHITE);
    h.add(max(max(spokes(c, 6) - 1.5f, hypotf(c.x, c.y) - 13), fabsf(c.z - 143) - 20), RUSTY);
    h.add(max(max(hypotf(c.x, c.y) - 15, 9 - hypotf(c.x, c.y)), fabsf(c.z - 166) - 3), STEELY);
    if (has(P1)) {
      int mv = moves(P1); V d = spin(r, CAROUSEL, -turn()) - CAROUSEL, e = around(d, 5);
      h.add(cylz(d, {0, 0, -4}, 7, 8, 1), STEELY + mv); h.add(cylz(d, {0, 0, 4}, 10, 2.6f, 1.2f), BRASS + mv); h.add(cylz(d, {0, 0, 7.5f}, 5, 2, 1), METAL + mv);
      h.add(cylx(e, {14, 0, 0}, 5.6f, 3, 1), STEELY + mv);
      h.add(caps(e, {17, 0, 0}, {27, 0, 0}, 4.9f), VIOLET + mv);
      h.add(cylx(e, {22, 0, 0}, 5.5f, 1, .5f), METAL + mv); h.add(cylx(e, {32, 0, 0}, 3.2f, 2, 1), METAL + mv);
    }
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
    h.add(bend(r, {38, -26, 122}, {62, -40, 142}, {80, -22, 120}, 4), RUSTY); h.add(bend(r, {80, -4, 120}, {96, -30, 134}, {120, -24, 128}, 3.4f, 0), TEAL);
    h.add(cable(r, {40, 20, 130}, {86, 12, 128}, 9, 1.6f), RED);
    // tweezers on a coil, as on the roof of the building
    h.add(box(r, {76, -28, 119}, {9, 8, 6}, 2), CREAM);
  }
  return cut(h, a, 52);
}
static V resting(V m) { V r = fold(m); if (part == P1) return spin(r, CAROUSEL, -turn()); return part == P2 ? fanRest(r, FAN, blow()) : m; }
static V light(V m, int k) {
  if (sheet == 2) {  // thoughts that run along the net
    V d = m - MIND; if (len(d) > 54 || fabsf(m.x) > 49) return {0, 0, 0};
    float g = 0;
    for (int i = 0; i < 9; i++) {
      int s = phase * 0 + i; float t = (float)phase / 8 + hash3(s, 1, 9); t -= floorf(t);
      float an = 6.2831853f * hash3(s, 2, 9), z = .12f + .8f * hash3(s, 3, 9), R = sqrtf(1 - z * z); V c = V{R * cosf(an), R * sinf(an), z} * 42;
      float on = sstep(0, .15f, t) * (1 - sstep(.25f, .7f, t)); g = max(g, on * near0(len(d - c) - 2 - 13 * t, 5));
    }
    return V{1, .35f, .75f} * ((k == FLESH ? .85f : .4f) * g) + V{.35f, .06f, .16f} * (k == FLESH ? .35f : 0);
  }
  V r = fold(m); if (r.x < 58) return {0, 0, 0};
  float c = len(r - CAROUSEL), v = .30f * near0(c - 20, 9);
  return V{.65f, .12f, 1} * v + V{.40f, .9f, .10f} * (k == GOO ? .6f : .22f * near0(hypotf(r.y + 24, r.z - 126) - 10, 4) * near0(fabsf(r.x - 138) - 13, 4)) + V{.1f, .8f, .9f} * (k == CYANGLASS ? .7f : 0);
}
}
