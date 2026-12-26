// Cryogenic plant: a riveted dome with windows in the middle, a small one, a white tank and a pump at each end
namespace cryogenic {
static const int N = 8;
static const V SMALL{98, 8, 122}, TANK{112, -26, 0}, PUMP{150, 22, 0};
static float lifted() { return part == P1 ? 7.5f * (1 - cosf(6.2831853f * phase / N)) : 0; }
static H model(V p) {
  H h{1e9f, NONE}; Sides q(p); V a = q.a, r = q.r;
  if (cutIcon(h, a, 62)) return h;
  deck(h, a, r, TEAL, HOSES, 0, false); panel(h, p, WHITE);
  if (nearBox(h, a, {0, 0, 155}, {48, 48, 46})) {
    h.add(cylz(p, {0, 0, 116}, 45, 4, 2), RUSTY);
    h.add(max(len(V{p.x, p.y, (p.z - 116) * .82f}) - 43, 114 - p.z), TEAL);
    h.add(cylz(p, {0, 0, 148}, 30, 4, 2), METAL); h.add(rivets(p, 28.5f, 152, 18), STEELY);
    V u = p - V{0, 0, 156}; h.add(max(len(u) - 27, 148 - p.z), TEAL);
    // windows of the upper dome, in white frames
    V w = around(u, 4, .7854f); V t = spiny(w, {0, 0, 0}, -.55f);
    float pane = max(fabsf(t.y) - 11 + t.z * .22f, fabsf(t.z) - 8.5f);
    h.add(max(max(pane - 3, len(u) - 28.6f), 24 - t.x), WHITE);
    h.add(max(max(pane, len(u) - 29.2f), 24 - t.x), ICE);
    h.add(max(max(spokes(p, 4) - 2, fabsf(len(u) - 27) - 1.6f), 152 - p.z), STEELY);
    h.add(cylz(p, {0, 0, 184}, 10, 3, 1.5f), METAL); h.add(rivets(p, 7.5f, 187, 8), STEELY); h.add(cylz(p, {0, 0, 188}, 4, 2.5f, 1), RUSTY);
    // ribs and round windows on the lower one
    V l = p - V{0, 0, 116}; float rl = len(V{l.x, l.y, l.z * .82f});
    h.add(max(max(spokes(p, 8, .39f) - 2, fabsf(rl - 43) - 1.6f), p.z - 148), STEELY);
    V g = a - V{0, 38, 131}; V n = norm(V{0, .85f, .5f}); float al = dot(g, n), rr = len(g - n * al);
    h.add(max(rr - 11, fabsf(al) - 4), WHITE); h.add(max(rr - 7.5f, fabsf(al) - 4.8f), ICE);
  }
  // thick hoses from the big dome over to the small one
  if (nearBox(h, r, {62, 0, 140}, {40, 44, 34})) {
    h.add(bend(r, {24, -22, 152}, {66, -34, 180}, {76, 0, 134}, 6.4f), BRASS);
    h.add(bend(r, {34, 26, 124}, {60, 50, 142}, {82, 30, 122}, 6.4f), BRASS);
    h.add(ball(r, {24, -22, 152}, 9), METAL); h.add(ball(r, {82, 30, 120}, 9), METAL);
  }
  if (nearBox(h, r, {100, 0, 146}, {30, 44, 44})) {
    V s = r - SMALL; h.add(cylz(s, {0, 0, -5}, 29, 4, 2), RUSTY);
    h.add(max(len(s) - 27, -s.z - 6), TEAL); h.add(max(max(spokes(s, 6) - 1.6f, fabsf(len(s) - 27) - 1.4f), s.z - 21), STEELY);
    h.add(cylz(s, {0, 0, 25}, 14, 3.5f, 2), WHITE); h.add(rivets(s, 12, 28.5f, 10), STEELY);
    h.add(max(len(s) - 29.8f, hypotf(s.x, s.y) - 9), ICE);
    // white tank with a window all the way up
    V t = r - TANK; float ro = hypotf(t.x, t.y);
    h.add(caps(t, {0, 0, 112}, {0, 0, 180}, 12.5f), WHITE);
    for (float z : {124.f, 176.f}) h.add(ring(t, {0, 0, z}, 12.5f, 1.8f), METAL);
    V f{fabsf(t.x), t.y, t.z}; V o = spin(f, {0, 0, 0}, 1.05f - 0);
    h.add(max(max(fabsf(o.y) - 3.6f, fabsf(t.z - 151) - 20), fabsf(ro - 12.5f) - 1), ICE);
    h.add(max(max(fabsf(fabsf(o.y) - 4.8f) - 1.1f, fabsf(t.z - 151) - 22), fabsf(ro - 12.5f) - 1.6f), METAL);
    h.add(bend(r, {112, -26, 192}, {112, 2, 206}, {100, 4, 150}, 3, 0), RUSTY);
  }
  // the pump: bellows between a base and a plate that goes up and down
  if (nearBox(h, r, {150, 0, 132}, {24, 42, 32})) {
    h.add(box(r, {150, 20, 117}, {17, 19, 6}, 2), METAL);
    h.add(box(r, {148, -24, 121}, {17, 13, 10}, 3), WHITE); vent(h, r, {148, -24, 131}, {12, 8, 1}, 6);
    for (int i = -1; i <= 1; i += 2) h.add(caps(r, {150.f + i * 13, 22, 118}, {150.f + i * 13, 22, 158}, 1.7f), STEELY);
    h.add(caps(r, {137, 22, 158}, {163, 22, 158}, 2.6f), TEAL);
    if (has(P1)) {
      int mv = moves(P1); V d = r - PUMP; float up = 134 + lifted(), ro = hypotf(d.x, d.y), s = (d.z - 122) / (up - 122);
      float fold = cosf(s * 6.2831853f * 4);
      h.add(max(ro - 10.5f - 2 * fold, fabsf(d.z - (122 + up) / 2) - (up - 122) / 2) * .5f, COAL + mv);
      h.add(cylz(d, {0, 0, up + 2}, 13, 2.6f, 1), WHITE + mv); h.add(cylz(d, {0, 0, up + 7}, 4, 5, 1), METAL + mv);
      h.add(box({fabsf(d.x), d.y, d.z}, {13, 0, up + 2}, {3.4f, 3.4f, 2.4f}, 1), RUSTY + mv);
    }
    h.add(bend(r, {126, 24, 122}, {132, 38, 128}, {140, 30, 118}, 3.5f), BRASS);
  }
  return cut(h, a, 50);
}
static V resting(V m) { V r = fold(m); if (r.z > 124) { float up = lifted(); r.z = r.z > 133 + up ? r.z - up : 122 + (r.z - 122) * 12 / (12 + up); } return r; }
static V light(V m, int k) {
  V r = fold(m); const V blue{.10f, .38f, 1};
  if (sheet == 3) return panelLight(m, k, {.15f, .65f, 1}, {.2f, .95f, .75f});
  if (sheet == 1) {
    float an = atan2f(m.y, m.x), t = 6.2831853f * phase / 12;
    if (fabsf(m.x) > 47) return {0, 0, 0};
    if (k == ICE) {
      float c = cosf(2 * an + m.z * .16f - t), f = fbm(V{m.x * .14f + 1.1f * cosf(t), m.y * .14f + 1.1f * sinf(t), m.z * .14f});
      return blue * (.35f + .45f * sstep(.1f, 1, c)) + V{.7f, .85f, 1} * (.8f * sstep(.56f, .70f, f));
    }
    float ro = hypotf(m.x, m.y);
    return blue * ((.20f * near0(fabsf(m.z - 164) - 9, 4) * sstep(.2f, .9f, fabsf(sinf(2 * an)))) * (ro > 18)) * (1 - sstep(34, 46, ro));
  }
  if (r.x < 60) return {0, 0, 0};
  float g = k == ICE ? .55f + .6f * sstep(.4f, .7f, fbm(m * .13f)) : .07f * near0(hypotf(r.x - TANK.x, r.y - TANK.y) - 13, 5) + .18f * near0(len(r - SMALL - V{0, 0, 28}) - 9, 5);
  return blue * g + V{.5f, .6f, .6f} * (k == ICE ? .35f * sstep(.52f, .7f, fbm(m * .13f)) : 0);
}
}
