// Fusion: the ring of the reactor around its column in the middle, a generator with a turbine and white tanks at each end
namespace fusion {
static const int N = 8;
static const float HALF = 32, R = 34, TUBE = 15.5f, RING = 128;   // the ring is longer than wide
static const V TURBINE{134, 0, 150};
static float turn() { return turned(P1, 6.2831853f / 7, N); }
// Way along the ring from 0 to 1, and how far from its middle line
static float along(V p, float& off) {
  float u = cl(p.x, -HALF, HALF), dx = p.x - u, ro = hypotf(dx, p.y); off = ro - R;
  const float L = 4 * HALF + 6.2831853f * R; float s;
  if (p.x > HALF) s = HALF + R * (1.5707963f - atan2f(p.y, dx)); else if (p.x < -HALF) s = 3 * HALF + R * 3.1415927f + R * (1.5707963f - atan2f(-p.y, -dx));
  else s = p.y > 0 ? p.x : 2 * HALF + 3.1415927f * R - p.x;
  s /= L; return s - floorf(s);
}
static const int SLITS = 14;
static H model(V p) {
  H h{1e9f, NONE}; Sides q(p); V a = q.a, r = q.r;
  if (cutIcon(h, a, 92)) return h;
  deck(h, a, r, FUSION, CELLS, 0);
  if (nearBox(h, a, {0, 0, 128}, {86, 54, 22})) {
    float off, s = along(p, off), z = p.z - RING, d = hypotf(off, z), L = 4 * HALF + 6.2831853f * R;
    float k = s * SLITS; k = (k - floorf(k) - .5f) * L / SLITS;
    float up = atan2f(off, z);                       // 0 on the top of the tube, more towards the outside
    float slit = max(fabsf(k) - 2.3f, fabsf(up - .35f) * TUBE - 12);
    h.add(max(d - TUBE, -max(slit, TUBE - 2.5f - d)), FUSION);
    h.add(max(d - TUBE + 2, slit - 1), PINK);
    h.add(max(max(fabsf(d - TUBE) - 1.3f, fabsf(fabsf(k) - 9) - 1.7f), 0.f - 9), STEELY);
    h.add(box(V{off, k, z}, {-5, 8.4f, 13.5f}, {4, 3.4f, 2.2f}, 1), METAL);
    h.add(max(max(fabsf(a.y) - 48, a.x - 70), fabsf(p.z - 114) - 2), STEEL);
    // hoses over the inside of the ring
    h.add(bend(r, {14, 10, 122}, {30, 20, 156}, {44, 36, 140}, 2.6f), RUSTY); h.add(bend(r, {14, -8, 122}, {34, -18, 152}, {52, -22, 138}, 2.6f), COPPER);
  }
  // the column with white shields
  if (nearBox(h, a, {0, 0, 160}, {30, 26, 48})) {
    float ro = hypotf(p.x, p.y);
    h.add(max(ro - 17.5f + (p.z - 113) * .045f, fabsf(p.z - 150) - 38), FUSION); for (float z : {132.f, 150.f, 168.f}) h.add(ring(p, {0, 0, z}, 16.4f - (z - 113) * .04f, 1.7f), STEELY);
    h.add(cylz(p, {0, 0, 119}, 21, 5, 2), RUSTY);
    float sh = max(max(fabsf(ro - 18) - 2, a.y - 7.5f), fabsf(p.z - 172) - 22); h.add(sh, WHITE); h.add(max(max(ro - 21, a.y - 3), fabsf(p.z - 172) - 15), METAL);
    h.add(cylz(p, {0, 0, 191}, 12, 4, 1.5f), WHITE); V s = around(p, 3); h.add(box(s, {8, 0, 196}, {5, 2.4f, 2}, 1), METAL); h.add(cylz(p, {0, 0, 196}, 4, 3, 1), STEELY);
    h.add(max(hypotf(a.x, a.z - 160) - 5, fabsf(a.y - 15) - 2), METAL); h.add(max(hypotf(a.x, a.z - 160) - 3.4f, fabsf(a.y - 16) - 2), PINK);
  }
  // white tanks
  if (nearBox(h, r, {96, 0, 138}, {20, 44, 34})) {
    V c = r - V{94, -30, 0}; h.add(caps(c, {0, 0, 112}, {0, 0, 152}, 11.5f), WHITE); h.add(ring(c, {0, 0, 124}, 11.5f, 1.7f), RUSTY); h.add(cylz(c, {0, 0, 164}, 5, 2.4f, 1), STEELY); h.add(box(c, {5, -9, 138}, {3, 4, 6}, 1), STEELY);
    V e = r - V{96, 30, 0}; h.add(caps(e, {0, 0, 112}, {0, 0, 134}, 9.5f), CREAM); h.add(ring(e, {0, 0, 130}, 9.5f, 1.7f), RUSTY); h.add(cylz(e, {0, 0, 144}, 4, 2, 1), METAL);
    h.add(caps(r, {80, 0, 126}, {112, 0, 126}, 7), PIPED); h.add(cylx(r, {96, 0, 126}, 9.5f, 2.6f, 1), STEELY); h.add(cylx(r, {88, 0, 126}, 9.5f, 2, 1), METAL);
  }
  // the generator
  if (nearBox(h, r, {136, 0, 132}, {34, 42, 26})) {
    V d = r - V{134, 0, 126}; float ro = hypotf(d.x, d.y);
    float body = max(max(fabsf(d.x) - 25, fabsf(d.y) - 34), max((fabsf(d.x) + fabsf(d.y) - 47) * .7071f, fabsf(d.z) - 14));
    h.add(max(body, (fabsf(d.y) + d.z - 41) * .7071f), FUSION);
    h.add(max(fabsf(ro - 20) - 3, fabsf(d.z - 17) - 5), STEELY); h.add(rivets(d, 20, 22, 14), METAL); h.add(max(ro - 18, fabsf(d.z - 14.5f) - 1), PINK);
    for (int i = 0; i < 3; i++) h.add(box({d.x, fabsf(d.y), d.z}, {-10.f + i * 10, 34, 0}, {2.2f, 1.6f, 8}, .6f), PINK);
    h.add(box({fabsf(d.x), fabsf(d.y), d.z}, {22, 24, -2}, {4, 4, 13}, 1.5f), METAL);
    if (has(P1)) { int mv = moves(P1); V t = r - TURBINE, b = around(t, 7, turn()); float rt = hypotf(t.x, t.y);
      h.add(max(max(fabsf(t.z - b.y * .5f + 3) - 1, fabsf(b.y) - 1.6f - b.x * .16f), rt - 16.5f) * .65f, METAL + mv); h.add(cylz(t, {0, 0, 0}, 6, 5, 2), WHITE + mv); h.add(cylz(t, {0, 0, 5}, 3, 2, 1), RUSTY + mv); }
    h.add(cylz(a, {166, 14, 118}, 5.5f, 7, 2), CREAM); h.add(box(r, {165, 0, 117}, {5, 7, 6}, 1.5f), STEELY);
  }
  return cut(h, a, 86);
}
static V resting(V m) { return spin(fold(m), TURBINE, -turn()); }
static V light(V m, int k) {
  V r = fold(m); const V pink{1, .08f, .52f};
  if (sheet == 1) {
    float off, s = along(m, off); if (fabsf(m.x) > 86 || fabsf(m.y) > 56) return {0, 0, 0};
    // two bright stretches that go round
    float t = 2 * (s - (float)phase / 24); t = fabsf(t - roundf(t)) * 2; float run = .42f + .58f * expf(-t * t * 7);
    float L = 4 * HALF + 6.2831853f * R, q = s * SLITS; q = fabsf(q - floorf(q) - .5f) * L / SLITS;
    float up = fabsf(atan2f(off, m.z - RING) - .35f) * TUBE - 12, ro = hypotf(m.x, m.y);
    if (k == PINK) return (pink + V{0, .45f, .3f} * (run * run)) * (.35f + .65f * run);
    return pink * (.34f * run * near0(q - 2, 4) * near0(up, 5) * (ro > 24)) * (1 - sstep(78, 86, fabsf(m.x)));
  }
  if (r.x < 74) return {0, 0, 0};
  float d = hypotf(r.x - TURBINE.x, r.y); return pink * (k == PINK ? .8f : .22f * near0(d - 18, 5) * near0(145 - r.z, 6) + .18f * near0(fabsf(r.x - 134) - 12, 4) * near0(fabsf(r.z - 126) - 8, 4) * (fabsf(r.y) > 30)) * (1 - sstep(168, 176, r.x));
}
}
