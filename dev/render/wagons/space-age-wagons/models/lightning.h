// Lightning collector: the spire in the middle with balls around it, and at each end a coil with capacitors
namespace lightning {
static const V TIP{0, 0, 219}, COILS{88, 0, 0};
static H model(V p) {
  H h{1e9f, NONE}; Sides q(p); V a = q.a, r = q.r; float ro = hypotf(p.x, p.y);
  if (cutIcon(h, a, 58)) return h;
  deck(h, a, r, EMBLUE, CELLS);
  if (nearBox(h, a, {0, 0, 164}, {48, 46, 54})) {
    h.add(cylz(p, {0, 0, 117}, 38, 6, 2), STEELY); h.add(max(max(spokes(p, 20) - 1.6f, fabsf(ro - 38) - 1.4f), fabsf(p.z - 117) - 5), BLACK); h.add(ring(p, {0, 0, 123}, 36, 2), METAL);
    // tanks around the foot under a cap
    V t = around(p, 8, .39f); h.add(caps(t, {27, 0, 120}, {25, 0, 134}, 7.5f), EMBLUE); h.add(ring(t, {26, 0, 131}, 7.6f, 1.2f), METAL);
    h.add(max(ro - 30 + (p.z - 137) * 1.0f, fabsf(p.z - 145) - 8) * .70f, STEELY); h.add(ring(p, {0, 0, 138}, 30, 1.8f), RUSTY);
    // body with windows
    V s = around(p, 6); float w = 13 + 2 * sinf((p.z - 146) * .09f);
    h.add(max(s.x - w, fabsf(p.z - 163) - 15) * .93f, WHITE); h.add(max(max(fabsf(s.y) - 8.6f, 6.6f - fabsf(s.y)), max(fabsf(s.x - w) - 1.4f, fabsf(p.z - 163) - 15)), METAL);
    { float z = p.z - 163 - 7.5f * roundf(cl((p.z - 163) / 7.5f, -1, 1)); h.add(max(box({s.x, s.y, z}, {w, 0, 0}, {2.4f, 5, 3}, .8f), fabsf(p.z - 163) - 12), CYANGLASS); }
    h.add(max(ro - 13 + (p.z - 178) * .55f, fabsf(p.z - 183) - 6) * .87f, METAL); h.add(cylz(p, {0, 0, 190}, 8.5f, 2.6f, 1.2f), CREAM); h.add(ring(p, {0, 0, 178}, 13.4f, 1.8f), STEELY);
    // copper tip
    h.add(max(ro - 7 + (p.z - 191) * .22f, fabsf(p.z - 206) - 15) * .95f, WIREHOT);
    { float an = atan2f(p.y, p.x) / 6.2831853f, z = p.z - 191 - 6 * an, k = z - 6 * roundf(z / 6); h.add(max(hypotf(ro - 7.2f + (p.z - 191) * .22f, k) - 1.1f, fabsf(p.z - 204) - 12) * .7f, METAL); }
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
    return cyan * (k == CYANGLASS ? .95f : (.24f * near0(ro - 16, 5) * near0(fabsf(m.z - 163) - 11, 5) + .4f * near0(214 - m.z, 7) * (ro < 12) + .10f * near0(ro - 30, 6) * near0(m.z - 136, 6))) * (1 - sstep(40, 50, ro));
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
    crooked(out, TIP, b, 11, 1, s + i);
    if ((phase + i) % 2) crooked(out, b, V{24 * cosf(an + .4f), 24 * sinf(an + .4f), 138}, 8, .7f, s + i + 40);
  }
  crooked(out, TIP, V{(hash3(s, 1, 1) - .5f) * 12, (hash3(s, 2, 1) - .5f) * 12, 186}, 4, .8f, s + 77);
}
}
