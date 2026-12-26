// Fusion: the ring of the reactor with its magnets around a column with a turning collar and four injectors, a generator with a turbine and white tanks at each end
namespace fusion {
static const int N = 8;
static const float HALF = 32, R = 34, TUBE = 15.5f, RING = 128;   // the ring is longer than wide
static const V TURBINE{134, 0, 150};
static float collar() { return turned(P2, 1.0471976f, N); }
static float turn() { return turned(P1, 6.2831853f / 7, N); }
// Way along the ring from 0 to 1, and how far from its middle line
static float along(V p, float& off) {
  float u = cl(p.x, -HALF, HALF), dx = p.x - u, ro = hypotf(dx, p.y); off = ro - R;
  const float L = 4 * HALF + 6.2831853f * R; float s;
  if (p.x > HALF) s = HALF + R * (1.5707963f - atan2f(p.y, dx)); else if (p.x < -HALF) s = 3 * HALF + R * 3.1415927f + R * (1.5707963f - atan2f(-p.y, -dx));
  else s = p.y > 0 ? p.x : 2 * HALF + 3.1415927f * R - p.x;
  s /= L; return s - floorf(s);
}
static const int SLITS = 12;
static H model(V p) {
  H h{1e9f, NONE}; Sides q(p); V a = q.a, r = q.r;
  if (cutIcon(h, a, 92)) return h;
  deck(h, a, r, FUSION, CELLS, 0, false); panel(h, p, WHITE);
  if (nearBox(h, a, {0, 0, 128}, {86, 54, 22})) {
    float off, s = along(p, off), z = p.z - RING, d = hypotf(off, z), L = 4 * HALF + 6.2831853f * R;
    float k = s * SLITS; k = (k - floorf(k) - .5f) * L / SLITS;
    float up = atan2f(off, z);                       // 0 on the top of the tube, more towards the outside
    float slit = max(fabsf(k) - 2.3f, fabsf(up - .35f) * TUBE - 12);
    h.add(max(d - TUBE, -max(slit, TUBE - 2.5f - d)), FUSION);
    h.add(max(d - TUBE + 2, slit - 1), PINK);
    h.add(max(max(fabsf(d - TUBE) - 1.3f, fabsf(fabsf(k) - 10) - 1.5f), 0.f - 9), STEELY);
    h.add(box(V{off, k, z}, {-5, 7.5f, 13.5f}, {4, 3.4f, 2.2f}, 1), METAL);
    // magnets: windings between yokes at every second joint
    { float g = s * SLITS / 2; g = (g - roundf(g)) * 2 * L / SLITS;
      h.add(max(fabsf(d - TUBE - 1) - 3, fabsf(g) - 4.2f) , COPPER); h.add(max(fabsf(d - TUBE - 1.5f) - 4, fabsf(fabsf(g) - 5.6f) - 1.5f), STEELY);
      h.add(box(V{off, g, z}, {0, 0, TUBE + 5}, {6, 6, 3.4f}, 1.2f), WHITE); h.add(cylz(V{off, g, z}, {0, 0, TUBE + 9}, 2.6f, 1.6f, .8f), PINK); }
    h.add(max(max(fabsf(a.y) - 48, a.x - 70), fabsf(p.z - 114) - 2), STEEL);
    // hoses over the inside of the ring
    h.add(bend(r, {14, 10, 122}, {30, 20, 156}, {44, 36, 140}, 2.6f), RUSTY); h.add(bend(r, {14, -8, 122}, {34, -18, 152}, {52, -22, 138}, 2.6f), COPPER);
  }
  // the column: shields below, a turning collar, and an emitter on top
  if (nearBox(h, a, {0, 0, 166}, {34, 32, 54})) {
    float ro = hypotf(p.x, p.y);
    h.add(max(ro - 17.5f + (p.z - 113) * .045f, fabsf(p.z - 148) - 36), FUSION); for (float z : {132.f, 150.f, 166.f}) h.add(ring(p, {0, 0, z}, 16.4f - (z - 113) * .04f, 1.7f), STEELY);
    h.add(cylz(p, {0, 0, 119}, 21, 5, 2), RUSTY); { V e = around(p, 8); h.add(box(e, {17, 0, 140}, {3, 2, 16}, 1), METAL); }
    float sh = max(max(fabsf(ro - 18) - 2, a.y - 7.5f), fabsf(p.z - 154) - 15); h.add(sh, WHITE); h.add(max(max(ro - 21, a.y - 3), fabsf(p.z - 154) - 10), METAL);
    h.add(max(hypotf(a.x, a.z - 152) - 5, fabsf(a.y - 15) - 2), METAL); h.add(max(hypotf(a.x, a.z - 152) - 3.4f, fabsf(a.y - 16) - 2), PINK);
    h.add(cylz(p, {0, 0, 175}, 20, 2.4f, 1), STEELY); h.add(cylz(p, {0, 0, 184}, 13, 9, 1), COAL); h.add(cylz(p, {0, 0, 195}, 17, 3, 1.5f), WHITE);
    if (has(P2)) { int mv = moves(P2); V c = spin(p, {0, 0, 0}, -collar()), e = around(c, 6), g = around(c, 6, .5236f);
      h.add(max(fabsf(ro - 16.5f) - 2, fabsf(p.z - 184.5f) - 5.5f), FUSION + mv); h.add(box(e, {20, 0, 184.5f}, {4.5f, 3.4f, 7}, 1.2f), WHITE + mv); h.add(box(e, {24.5f, 0, 184.5f}, {1.4f, 1.8f, 4.5f}, .6f), METAL + mv);
      h.add(box(g, {18.4f, 0, 184.5f}, {1.4f, 4, 3}, .8f), PINK + mv); }
    h.add(cylz(p, {0, 0, 200}, 9, 4, 1.5f), FUSION); { V e = around(p, 3); h.add(beam(e, {12, 0, 197}, {7, 0, 213}, 1.8f, 2.4f), METAL); } h.add(ball(p, {0, 0, 208}, 6), PINK); h.add(ring(p, {0, 0, 213}, 6.5f, 1.4f), STEELY);
  }
  // injectors from the column down into the ring
  if (nearBox(h, a, {38, 14, 156}, {34, 22, 24})) {
    V p0{14, 5, 170}, p1{58, 24, 148}; h.add(caps(a, p0, p1, 3.4f), CHROME); V t = norm(p1 - p0);
    auto collarAt = [&](float k, float r, float l, int m) { V q = a - (p0 + (p1 - p0) * k); float al = dot(q, t); h.add(max(len(q - t * al) - r, fabsf(al) - l), m); };
    collarAt(.30f, 6, 5, WHITE); collarAt(.50f, 4.6f, 1.6f, PINK); collarAt(.62f, 4.6f, 1.6f, PINK); collarAt(.74f, 4.6f, 1.6f, PINK); collarAt(.98f, 7, 4, METAL);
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
static V resting(V m) { if (part == P2) return spin(m, {0, 0, 0}, -collar()); return spin(fold(m), TURBINE, -turn()); }
static V light(V m, int k) {
  V r = fold(m); const V pink{1, .08f, .52f};
  if (sheet == 5) return panelLight(m, k, {1, .25f, .75f}, {.2f, .75f, 1});
  if (sheet == 2) return pink * (hypotf(m.x, m.y) > 36 || m.z < 170 ? 0 : k == PINK && m.z < 200 ? .95f : .25f * near0(fabsf(m.z - 184) - 5, 5)) + pink * 0;
  if (sheet == 3) {
    float off, s = along(m, off); if (fabsf(m.x) > 86 || fabsf(m.y) > 56) return {0, 0, 0};
    // two bright stretches that go round
    float t = 2 * (s - (float)phase / 24); t = fabsf(t - roundf(t)) * 2; float run = .42f + .58f * expf(-t * t * 7);
    float L = 4 * HALF + 6.2831853f * R, q = s * SLITS; q = fabsf(q - floorf(q) - .5f) * L / SLITS;
    float up = fabsf(atan2f(off, m.z - RING) - .35f) * TUBE - 12, ro = hypotf(m.x, m.y);
    if (k == PINK) return (pink + V{0, .45f, .3f} * (run * run)) * (.35f + .65f * run);
    if (fabsf(m.z - 184.5f) < 9 && ro < 28) return {0, 0, 0};
    return pink * (.34f * run * near0(q - 2, 4) * near0(up, 5) * (ro > 24)) * (1 - sstep(78, 86, fabsf(m.x)));
  }
  if (r.x < 74) return {0, 0, 0};
  float d = hypotf(r.x - TURBINE.x, r.y); return pink * (k == PINK ? .8f : .22f * near0(d - 18, 5) * near0(145 - r.z, 6) + .18f * near0(fabsf(r.x - 134) - 12, 4) * near0(fabsf(r.z - 126) - 8, 4) * (fabsf(r.y) > 30)) * (1 - sstep(168, 176, r.x));
}
}
