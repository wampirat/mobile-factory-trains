// Big mining drill: the red motor on four legs over its drill heads, and a toothed drum in a frame at each end
namespace bigmining {
static const int N = 12, STEPS = 8, TEETH = 10;
static const V DRUM{116, 0, 140};
static float turn() { return turned(P1, 2.0943951f, N); }
static float roll() { return part == P2 ? 6.2831853f / TEETH * phase / STEPS : 0; }
static H model(V p) {
  H h{1e9f, NONE}; Sides q(p); V a = q.a, r = q.r;
  if (cutIcon(h, a, 74)) return h;
  deck(h, a, r, REDPAINT, BOXES);
  // legs
  if (nearBox(h, a, {44, 26, 146}, {30, 24, 40})) {
    h.add(beam(a, {18, 10, 172}, {46, 30, 168}, 6, 5, 1.5f), REDPAINT);
    h.add(beam(a, {46, 30, 169}, {60, 38, 150}, 6, 4.5f, 1.5f), REDPAINT);
    for (int i = -1; i <= 1; i += 2) h.add(beam(a, V{58, 37, 154} + V{3.f * i, -4.f * i, 0}, V{66, 40, 112} + V{3.f * i, -4.f * i, 0}, 1.8f, 3), METAL);
    { float z = a.z - 132 - 8 * roundf((a.z - 132) / 8); h.add(max(caps({a.x, a.y, z}, {58.f + (154 - a.z) * .19f, 34, 0}, {64.f + (154 - a.z) * .19f, 42, 0}, 1.4f), fabsf(a.z - 133) - 18), STEELY); }
    h.add(box(a, {66, 39, 116}, {8, 7, 5}, 2), WHITE);
  }
  // the motor
  if (nearBox(h, a, {0, 0, 170}, {42, 38, 22})) {
    V s = around(p, 6, .52f); float hex = s.x - 27, ro = hypotf(p.x, p.y);
    float body = max(max(hex, ro - 29.5f), fabsf(p.z - 167) - 13);
    h.add(max(body, (s.x + p.z - 203) * .7071f), REDPAINT);
    h.add(max(max(ro - 30.8f, 24 - ro), fabsf(p.z - 158) - 2.4f), STEELY);
    V l = around(p, 4, .7854f); h.add(box(l, {29, 0, 168}, {6, 8, 9}, 2), REDPAINT);
    h.add(box(a, {0, 29, 166}, {8, 4, 7}, 1.5f), WHITE); vent(h, a, {0, 33, 166}, {6, 1, 4}, 4);
    h.add(max(fabsf(ro - 20) - 2.2f, fabsf(p.z - 181) - 2.4f), METAL); h.add(max(ro - 18, fabsf(p.z - 179) - 1), SOOT);
  }
  if (has(P1) && nearBox(h, a, {0, 0, 150}, {38, 38, 42})) {
    int mv = moves(P1); V d = spin(p, {0, 0, 0}, -turn()), t = around(d, 3); float ro = hypotf(d.x, d.y);
    // clover on the top
    h.add(max(fabsf(hypotf(t.x - 9, t.y) - 5.5f) - 1.8f, fabsf(d.z - 183) - 2), METAL + mv); h.add(cylz(d, {0, 0, 184}, 5, 3, 1), RUSTY + mv);
    // shaft and three heads with teeth
    h.add(cylz(d, {0, 0, 140}, 8, 20, 1), STEELY + mv);
    V c = t - V{17, 0, 128}; float rc = hypotf(c.y, c.z);
    if (ro < 46 && d.z < 158) {
      float an = atan2f(c.z, c.y) / (6.2831853f / 9), k = fabsf(an - roundf(an)) * 2;
      h.add(max(rc - 11 - 4.5f * (1 - k), fabsf(c.x) - 6 + k * 2) * .6f, BLADE + mv);
      h.add(cylx(c, {7, 0, 0}, 6, 3, 1), METAL + mv); h.add(beam(t, {6, 0, 152}, {15, 0, 132}, 3, 3), REDPAINT + mv);
    }
  }
  h.add(max(hypotf(p.x, p.y) - 36, fabsf(p.z - 114) - 1), SOOT); h.add(ring(p, {0, 0, 115}, 37, 2.2f), HAZARDY);
  // the drum
  if (nearBox(h, r, {116, 0, 138}, {44, 46, 34})) {
    for (int i = 0; i < 2; i++) h.add(beam(a, {i ? 140.f : 92.f, 36, 112}, {116, 35, 142}, 3.4f, 4), METAL);
    h.add(cyly(a, {116, 35, 140}, 12, 5.5f, 2), REDPAINT); h.add(cyly(a, {116, 41, 140}, 7, 1.8f, .8f), STEELY);
    V bolt = around(upright(a - V{116, 42.5f, 140}), 6); h.add(ball(bolt, {5, 0, 0}, 1.2f), METAL);
    h.add(max(box(r, {116, 0, 114}, {30, 31, 3}, 1), 0.f), SOOT);
    h.add(max(fabsf(box({r.x, r.y, 0}, {116, 0, 0}, {30, 31, 9}, 2)) - 1.6f, fabsf(r.z - 115) - 4), HAZARDY);
    if (has(P2)) {
      int mv = moves(P2); V d = r - DRUM; float ro = hypotf(d.x, d.z);
      if (ro < 38) {
        float row = cl(roundf(d.y / 11), -2, 2), y = d.y - row * 11, st = 6.2831853f / TEETH, an = (atan2f(d.z, d.x) + roll()) / st + row * .5f;
        float k = fabsf(an - roundf(an)) * st * ro;
        h.add(max(ro - 17, fabsf(d.y) - 29) * .95f, STEELY + mv);
        h.add(max(fabsf(ro - 17.5f) - 1.6f, fabsf(y) - 3.6f), BLADE + mv);
        h.add(max(max(k, fabsf(y)) * .9f - (28 - ro) * .33f, 16 - ro) * .8f, METAL + mv);
      } else h.add(max(ro - 28, fabsf(d.y) - 29), STEEL);
    }
  }
  // gearbox between, and at the end
  if (nearBox(h, r, {160, 0, 122}, {14, 40, 16})) {
    h.add(max(box(r, {160, 0, 120}, {10, 26, 9}, 2.5f), (r.x + r.z - 293) * .7071f), REDPAINT);
    vent(h, {r.y, r.x, r.z}, {-9, 160, 129}, {9, 6, 1.2f}, 4); h.add(cylz(r, {159, 13, 131}, 6, 3, 1), METAL);
    h.add(caps(a, {163, 31, 112}, {163, 31, 126}, 3.4f), CREAM);
  }
  if (nearBox(h, r, {80, 0, 124}, {14, 40, 18})) {
    h.add(cyly(r, {78, 0, 121}, 8, 26, 2), RUSTY); for (float y : {-18.f, 0.f, 18.f}) h.add(cyly(r, {78, y, 121}, 9.5f, 2, 1), METAL);
    h.add(cable(r, {78, 20, 128}, {110, 38, 148}, 6, 1.8f), BLACK);
  }
  if (nearBox(h, a, {90, 40, 132}, {8, 8, 24})) { h.add(caps(a, {90, 40, 112}, {90, 40, 142}, 1.8f), STEELY); h.add(ball(a, {90, 40, 145}, 4), LAMPGLASS); h.add(cylz(a, {90, 40, 150}, 5.5f, 1.2f, .6f), STEELY); }
  return cut(h, a, 70);
}
static V resting(V m) {
  if (part == P1) return spin(m, {0, 0, 0}, -turn());
  V r = fold(m), d = r - DRUM; const float st = 6.2831853f / TEETH; float ro = hypotf(d.x, d.z), an = atan2f(d.z, d.x) + roll(); an -= st * roundf(an / st);
  return DRUM + V{ro * cosf(an), d.y, ro * sinf(an)};  // every tooth has the same texture
}
static V light(V m, int k) {
  V a{fabsf(m.x), fabsf(m.y), m.z}; float d = len(a - V{90, 40, 145});
  return V{1, .78f, .40f} * (k == LAMPGLASS ? 1 : .55f * near0(d - 4, 12) + .10f * near0(d - 10, 30) * (1 - sstep(24, 50, d)));
}
}
