// Heating tower: the furnace tower in the middle, glowing heat pipes, a torch, a boiler and a turbine with a flywheel at each end
namespace heating {
static const int N = 10, ARMS = 5;
static const V WHEEL{146, 38, 131}, TORCH{78, -22, 0}, BOILER{84, 20, 0};
static float turn() { return turned(P1, 6.2831853f / ARMS, N); }
static float pipes(V r) {
  float d = bend(r, {30, 10, 128}, {52, 40, 150}, {72, 24, 126}, 3.6f, 0);
  d = min(d, bend(r, {22, -22, 146}, {48, -34, 156}, {66, -8, 122}, 3.6f, 0)); d = min(d, caps(r, {66, -8, 122}, {104, -4, 118}, 3.6f));
  return min(d, bend(r, {96, 22, 134}, {112, 26, 144}, {118, 8, 128}, 3.6f, 0));
}
static H model(V p) {
  H h{1e9f, NONE}; Sides q(p); V a = q.a, r = q.r;
  if (cutIcon(h, a, 66)) return h;
  deck(h, a, r, RUSTY, PIPES);
  float ro = hypotf(p.x, p.y);
  if (nearBox(h, a, {0, 0, 156}, {42, 42, 48})) {
    h.add(max(ro - 37 + (p.z - 113) * .10f, fabsf(p.z - 134) - 22) * .98f, LILAC);
    h.add(max(max(ro - 38.5f, 30 - ro), fabsf(p.z - 116) - 3), STEELY); h.add(ring(p, {0, 0, 156}, 31.5f, 2.6f), STEELY);
    // grille with the fire behind it, between posts
    h.add(cylz(p, {0, 0, 170}, 24, 14, 1), HOTPLATE);
    { float z = p.z - 170 - 4 * roundf(cl((p.z - 170) / 4, -3, 3)); h.add(max(fabsf(ro - 25) - 1.5f, fabsf(z) - .8f) * .9f, STEELY); }
    V s = around(p, 6); h.add(box(s, {26, 0, 170}, {2.6f, 3.4f, 14}, 1), LILAC);
    // white crown
    h.add(max(max(ro - 30, 20 - ro), fabsf(p.z - 187) - 4), WHITE); h.add(max(max(ro - 31.5f, spokes(p, 8, .2f) - 3.4f), max(fabsf(p.z - 187) - 5.5f, 21 - ro)), METAL);
    h.add(cylz(p, {0, 0, 183}, 21, 1.5f, .5f), HOTPLATE);
    // doors of the furnace
    h.add(box(a, {0, 35, 131}, {9, 4, 13}, 1.5f), STEELY); h.add(box(a, {0, 38, 131}, {6, 2, 10}, 1), HOTPLATE); { float z = a.z - 131 - 5 * roundf(cl((a.z - 131) / 5, -1, 1)); h.add(box({a.x, a.y, z}, {0, 40.4f, 0}, {7, 1, 1.1f}, .5f), STEELY); }
  }
  if (nearBox(h, r, {74, 0, 130}, {54, 44, 34})) h.add(pipes(r), HOTPIPE);
  // the torch
  V t = r - TORCH; float rt = hypotf(t.x, t.y);
  if (nearBox(h, t, {0, 0, 154}, {20, 20, 48})) {
    h.add(cylz(t, {0, 0, 121}, 16, 9, 3), LILAC); h.add(cylz(t, {0, 0, 131}, 17, 2, 1), STEELY);
    h.add(cylz(t, {0, 0, 155}, 9.5f, 26, 1), LILAC); for (float z : {146.f, 166.f}) h.add(ring(t, {0, 0, z}, 9.5f, 1.8f), STEELY);
    h.add(max(max(rt - 8 - (t.z - 180) * .35f, 5 - rt), fabsf(t.z - 187) - 7) * .9f, WHITE); h.add(rivets(t, 11, 187, 8), STEELY);
    h.add(cylz(t, {0, 0, 192}, 3.4f, 6, 1), STEELY); h.add(max(rt - 8, fabsf(t.z - 187) - 1), SOOT);
  }
  // the boiler
  V b = r - BOILER;
  if (nearBox(h, b, {0, 0, 130}, {20, 20, 24})) {
    h.add(max(len(V{b.x, b.y, max(b.z - 134, 0.f)}) - 16, 112 - b.z), OLIVE); h.add(ring(b, {0, 0, 134}, 16, 2), BRASS); h.add(ring(b, {0, 0, 117}, 16, 2), BRASS);
    h.add(cylz(b, {0, 0, 150}, 6, 3, 1), METAL); h.add(max(hypotf(b.x, b.z - 126) - 5.5f, fabsf(b.y - 16) - 1.5f), METAL); h.add(max(hypotf(b.x, b.z - 126) - 4, fabsf(b.y - 17.2f) - 1), CREAM);
  }
  // the turbine
  if (nearBox(h, r, {136, 0, 130}, {40, 46, 26})) {
    V d = r - V{136, -6, 128}; float rr = hypotf(d.y, d.z), k = d.x - 12 * roundf(cl(d.x / 12, -2, 2));
    h.add(cylx(d, {0, 0, 0}, 19, 26, 4), STEELY); h.add(max(rr - 21, fabsf(k) - 1.8f), RUSTY); h.add(cylx(d, {29, 0, 0}, 13, 5, 2), METAL); h.add(cylx(d, {-29, 0, 0}, 12, 5, 2), LILAC);
    h.add(box(d, {0, 0, -13}, {28, 23, 4}, 1.5f), RUSTY); h.add(cylz(d, {-8, 0, 21}, 6.5f, 3.5f, 1), BRASS); h.add(box(d, {10, 0, 20}, {7, 6, 3}, 1), CREAM);
    h.add(caps(r, {146, 12, 131}, {146, 42, 131}, 3.4f), METAL); h.add(beam(a, {146, 31, 112}, {146, 31, 131}, 3, 3.4f), RUSTY);
    if (has(P1)) {
      int mv = moves(P1); V w = upright(r - WHEEL); V e = around(w, ARMS, turn()); float rw = hypotf(w.x, w.y);
      h.add(max(fabsf(rw - 18) - 3, fabsf(w.z) - 2.8f), RUSTY + mv); h.add(max(fabsf(rw - 18.5f) - 1.2f, fabsf(w.z) - 3.6f), METAL + mv);
      h.add(caps(e, {0, 0, 0}, {17, 0, 0}, 2), RUSTY + mv); h.add(cylz(w, {0, 0, 0}, 5, 4, 1), METAL + mv);
    }
  }
  return cut(h, a, 60);
}
static V resting(V m) { V r = fold(m), w = upright(r - WHEEL); w = spin(w, {0, 0, 0}, -turn()); return WHEEL + V{w.x, w.z, w.y}; }
static V light(V m, int k) {
  V r = fold(m), a{fabsf(m.x), fabsf(m.y), m.z}; const V fire{1, .36f, .05f}; float ro = hypotf(m.x, m.y), wave = 6.2831853f * phase / 8;
  if (sheet == 1) {
    if (ro > 46) return {0, 0, 0};
    float f = fbm(V{m.x * .11f + .7f * cosf(wave), m.y * .11f + .7f * sinf(wave), m.z * .06f});
    if (k == HOTPLATE) return mix({.95f, .22f, .02f}, {1, .75f, .22f}, sstep(.38f, .66f, f)) * (m.z > 181 ? 1 : .85f);
    float g = .34f * near0(ro - 25, 5) * near0(fabsf(m.z - 170) - 13, 4) + .3f * near0(ro - 20, 5) * sstep(180, 184, m.z) + .3f * near0(fabsf(a.x) - 8, 4) * near0(fabsf(m.z - 131) - 11, 4) * sstep(30, 36, a.y) * (k != HOTPIPE);
    return fire * (g * (.75f + .5f * f)) * (1 - sstep(38, 46, ro));
  }
  if (r.x < 24) return {0, 0, 0};
  float d = pipes(r), in = sstep(24, 36, r.x);
  return fire * ((k == HOTPIPE ? .75f + .4f * fbm(m * .1f) : .30f * near0(d, 6)) * in);
}
}
