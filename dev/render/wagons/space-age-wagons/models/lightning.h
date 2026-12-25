// Lightning collector: a tall mast in the middle with balls around it, and at each end a coil with capacitors
namespace lightning {
static const V TIP{0, 0, 320}, COILS{88, 0, 0};
static H model(V p) {
  H h{1e9f, NONE}; Sides q(p); V a = q.a, r = q.r; float ro = hypotf(p.x, p.y);
  if (cutIcon(h, a, 58)) return h;
  deck(h, a, r, EMBLUE, CELLS);
  if (nearBox(h, a, {0, 0, 215}, {48, 46, 107})) {
    h.add(cylz(p, {0, 0, 117}, 38, 6, 2), STEELY); h.add(max(max(spokes(p, 20) - 1.6f, fabsf(ro - 38) - 1.4f), fabsf(p.z - 117) - 5), BLACK); h.add(ring(p, {0, 0, 123}, 36, 2), METAL);
    // tanks around the foot under a cap
    V t = around(p, 8, .39f); h.add(caps(t, {27, 0, 120}, {25, 0, 134}, 7.5f), EMBLUE); h.add(ring(t, {26, 0, 131}, 7.6f, 1.2f), METAL);
    h.add(max(ro - 30 + (p.z - 137) * 1.0f, fabsf(p.z - 145) - 8) * .70f, STEELY); h.add(ring(p, {0, 0, 138}, 30, 1.8f), RUSTY);
    // body with windows
    V s = around(p, 6); float w = 15.5f - .045f * (p.z - 146) + 1.4f * sinf((p.z - 146) * .13f);
    h.add(max(s.x - w, fabsf(p.z - 180) - 32) * .93f, WHITE); h.add(max(max(fabsf(s.y) - 8.4f, 6.4f - fabsf(s.y)), max(fabsf(s.x - w) - 1.4f, fabsf(p.z - 180) - 32)), METAL);
    { float z = p.z - 180 - 8 * roundf(cl((p.z - 180) / 8, -3, 3)); h.add(max(box({s.x, s.y, z}, {w, 0, 0}, {2.4f, 4.4f, 3}, .8f), fabsf(p.z - 180) - 29), CYANGLASS); }
    for (float z : {150.f, 181.f, 211.f}) h.add(ring(p, {0, 0, z}, 15.5f - .045f * (z - 146), 1.7f), z == 181 ? RUSTY : STEELY);
    // shoulder, insulators and a second crown
    h.add(max(ro - 14 + (p.z - 212) * .5f, fabsf(p.z - 218) - 6) * .88f, METAL);
    { float k = p.z - 230 - 6 * roundf(cl((p.z - 230) / 6, -1, 2)); h.add(cylz({p.x, p.y, k}, {0, 0, 0}, 9.5f, 1.7f, 1.2f), CREAM); h.add(cylz(p, {0, 0, 236}, 5.5f, 14, 1), STEELY); }
    { V e = around(p, 4); h.add(caps(e, {5, 0, 226}, {19, 0, 234}, 1.6f), METAL); h.add(ball(e, {20, 0, 238}, 3.8f), CHROME); }
    // struts to the foot
    { V e = around(p, 4); h.add(caps(e, {33, 0, 123}, {13, 0, 208}, 1.7f), EMBLUE); h.add(cylz(e, {33, 0, 124}, 4, 2.5f, 1), METAL); }
    // copper tip
    h.add(max(ro - 8.5f + (p.z - 248) * .105f, fabsf(p.z - 283) - 36) * .97f, WIREHOT); h.add(cylz(p, {0, 0, 250}, 9.5f, 2.6f, 1.2f), METAL); h.add(ball(p, {0, 0, 319}, 2.6f), CHROME);
    { float an = atan2f(p.y, p.x) / 6.2831853f, z = p.z - 254 - 9 * an, k = z - 9 * roundf(z / 9); h.add(max(hypotf(ro - 8.8f + (p.z - 248) * .105f, k) - 1.2f, fabsf(p.z - 279) - 26) * .7f, METAL); }
    // four balls on arms
    V b = around(p, 4, .7854f); h.add(caps(b, {24, 0, 144}, {35, 0, 156}, 2), METAL); h.add(cylz(b, {35, 0, 158}, 4, 2, 1), CREAM); h.add(caps(b, {35, 0, 158}, {35, 0, 164}, 1.8f), STEELY); h.add(ball(b, {35, 0, 168}, 4.6f), CHROME);
  }
  if (nearBox(h, r, {62, 0, 128}, {34, 40, 22})) {
    h.add(bend(r, {34, -20, 120}, {54, -38, 138}, {76, -20, 118}, 5), REDHOSE); h.add(bend(r, {36, 18, 120}, {52, 34, 140}, {74, 20, 120}, 3, 0), COPPER);
    h.add(box(r, {58, 6, 118}, {8, 12, 6}, 2), OLIVE); h.add(cylz(r, {58, 6, 125}, 4, 2, 1), METAL);
  }
  // the coil
  V c = r - COILS; float rc = hypotf(c.x, c.y);
  if (nearBox(h, c, {0, 0, 142}, {30, 30, 40})) {
    h.add(cylz(c, {0, 0, 117}, 26, 5, 2), STEELY); h.add(rivets(c, 23, 122, 12), METAL);
    h.add(max(rc - 14 - .9f * cosf(c.z * 1.9f), fabsf(c.z - 139) - 17) * .75f, COPPER);
    for (int i = 0; i < 4; i++) h.add(cylz(c, {0, 0, 125.f + i * 10}, 18.5f - i * 1.2f, 1.6f, .8f), WHITE);
    h.add(cylz(c, {0, 0, 160}, 9, 4, 1.5f), METAL); h.add(ring(c, {0, 0, 167}, 12, 4.6f), CHROME); h.add(cylz(c, {0, 0, 167}, 9, 2, 1), STEELY);
    V s = around(c, 4, .7854f); h.add(beam(s, {25, 0, 116}, {21, 0, 156}, 1.8f, 2.2f), EMBLUE); h.add(ring(c, {0, 0, 156}, 20.5f, 2), EMBLUE);
  }
  // capacitors with windows that show their charge
  if (nearBox(h, r, {142, 0, 130}, {28, 40, 26})) {
    h.add(max(box(a, {142, 0, 116}, {27, 36, 6}, 2), (a.x + a.y - 196) * .7071f), STEELY);
    V k{r.x - 142 - 13 * (r.x > 142 ? 1 : -1), fabsf(r.y) - 18, r.z}; float rk = hypotf(k.x, k.y);
    h.add(cylz(k, {0, 0, 131}, 11.5f, 15, 2.5f), EMBLUE); h.add(ring(k, {0, 0, 123}, 11.6f, 1.4f), METAL); h.add(cylz(k, {0, 0, 147}, 8, 2.5f, 1), WHITE); h.add(cylz(k, {0, 0, 151}, 3, 3, 1), COPPER);
    V o = around(k, 4); h.add(max(max(fabsf(o.y) - 2.6f, fabsf(k.z - 134) - 7), fabsf(rk - 11.5f) - .9f), CYANGLASS);
    for (int i = -1; i <= 1; i += 2) h.add(cable(a, {129, 18, 153}, {155, 18, 153}, 5, 1.6f), RED);
    h.add(cable(r, {129, 18, 153}, {96, 4, 162}, 8, 1.8f), REDHOSE); h.add(cable(r, {129, -18, 153}, {129, 18, 153}, 6, 1.6f), BLACK);
  }
  return cut(h, a, 50);
}
static V resting(V m) { return m; }
static V light(V m, int k) {
  V r = fold(m), a{fabsf(m.x), fabsf(m.y), m.z}; const V cyan{.16f, .85f, 1}; float ro = hypotf(m.x, m.y);
  if (sheet == 0) {
    if (ro > 50 || fabsf(m.x) > 48) return {0, 0, 0};
    return cyan * (k == CYANGLASS ? .95f : (.24f * near0(ro - 15, 5) * near0(fabsf(m.z - 180) - 27, 5) + .5f * near0(306 - m.z, 12) * (ro < 12) + .10f * near0(ro - 30, 6) * near0(m.z - 136, 6))) * (1 - sstep(40, 50, ro));
  }
  if (r.x < 58) return {0, 0, 0};
  V b{r.x - 142 - 13 * (r.x > 142 ? 1 : -1), fabsf(r.y) - 18, r.z}; float rk = hypotf(b.x, b.y);
  return cyan * (k == CYANGLASS ? .95f : k == CHROME ? .35f : .20f * near0(rk - 11, 4) * near0(fabsf(r.z - 134) - 7, 4) + .16f * near0(len(r - COILS - V{0, 0, 166}) - 12, 6)) * (1 - sstep(166, 176, r.x));
}
static void bolts(vector<Bolt>& out) {
  int s = 300 + phase * 17;
  for (int i = 0; i < 4; i++) {
    if ((phase * 3 + i) % 4 > 1) continue;
    float an = .7854f + 1.5707963f * i; V b{35 * cosf(an), 35 * sinf(an), 168};
    V up{20 * cosf(an - .7854f), 20 * sinf(an - .7854f), 238};
    crooked(out, V{0, 0, 296.f - 12 * i}, up, 10, 1, s + i); crooked(out, up, b, 11, .9f, s + i + 20);
    if ((phase + i) % 2) crooked(out, b, V{24 * cosf(an + .4f), 24 * sinf(an + .4f), 138}, 8, .7f, s + i + 40);
  }
  crooked(out, TIP, V{(hash3(s, 1, 1) - .5f) * 14, (hash3(s, 2, 1) - .5f) * 14, 256}, 5, .9f, s + 77);
}
}
