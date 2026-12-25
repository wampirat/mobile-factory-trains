// Foundry: a mould in the middle, a ladle at each end that tips metal into it, and a kiln with hot plates behind the ladle
namespace foundry {
static const V PIVOT{66, 0, 152}, KILN{130, 0, 0};
static const int TILTS = 10;                         // upright to pouring
static const float FAR = 1.45f;
static float tilt() { return part == P1 ? FAR * phase / (TILTS - 1) : 0; }
static void ladle(H& h, V r) {
  if (!nearBox(h, r, {50, 0, 146}, {50, 34, 40})) return;
  int mv = moves(P1); float an = tilt();
  V q = spiny(r, PIVOT, -an) - PIVOT;                // in the ladle: z up, its lip is at -x
  float ro = hypotf(q.x, q.y), wall = ro - 25 - q.z * .06f, z = q.z + 4;
  float cup = max(max(wall, fabsf(z) - 21), -max(ro - 20.5f - q.z * .06f, -12 - z));
  h.add(cup * .95f, STEELY + mv);
  h.add(max(fabsf(wall - 1) - 2.2f, fabsf(z - 19) - 2.6f), OLIVE + mv);
  h.add(max(fabsf(wall - .5f) - 1.8f, fabsf(z + 9) - 2), RUSTY + mv);
  float rib = spokes(q, 10, .3f); h.add(max(max(rib - 1.4f, fabsf(wall - .6f) - 1.6f), fabsf(z - 3) - 12), RUSTY + mv);
  h.add(caps(r, {PIVOT.x, -31, PIVOT.z}, {PIVOT.x, 31, PIVOT.z}, 4.2f), METAL + mv);
  // the metal stays level, and lower the more it is tipped
  float level = 12 - 17 * (an / FAR);
  h.add(max(max(ro - 21 - q.z * .06f, fabsf(z) - 20), (r.z - PIVOT.z) + 4 - level) * .95f, MOLTEN + mv);
  if (an > .95f) {
    V lip = PIVOT + V{-22.5f * cosf(an) - 18 * sinf(an), 0, 18 * cosf(an) - 22.5f * sinf(an)}, foot{min(lip.x - 4, 16.f), 0, 126};
    float wide = part == P1 && phase == TILTS - 1 ? 5 : 3;
    h.add(caps(r, lip + V{5, 0, 4}, lip + V{-3, 0, -4}, wide + .8f), MOLTEN + mv);
    h.add(caps(r, lip + V{-3, 0, -4}, foot, wide), MOLTEN + mv);
  }
}
static H model(V p) {
  H h{1e9f, NONE}; Sides q(p); V a = q.a, r = q.r;
  if (cutIcon(h, a, 104)) return h;
  deck(h, a, r, OLIVE, PIPES);
  // the mould
  if (nearBox(h, a, {0, 0, 121}, {38, 44, 16})) {
    float pit = box(a, {0, 0, 132}, {20, 24, 8}, 3), body = max(box(a, {0, 0, 121}, {30, 37, 11}, 2), (a.x + a.z - 156) * .7071f);
    h.add(max(body, -pit), CREAM);
    h.add(box(a, {0, 0, 124}, {21, 25, 1.5f}), COAL);
    h.add(max(fabsf(box({a.x, a.y, 0}, {0, 0, 0}, {22, 26, 9}, 4)) - 1.8f, fabsf(a.z - 132.5f) - 1.6f), STEELY);
    vent(h, a, {0, 37, 121}, {18, 1.4f, 5}, 6);
    h.add(cyly(a, {24, 38, 120}, 4.5f, 2, 1), METAL);
  }
  // stands of the ladle
  if (nearBox(h, a, {66, 34, 132}, {24, 12, 30})) {
    h.add(beam(a, {52, 34, 112}, {66, 33, 152}, 3, 4), OLIVE);
    h.add(beam(a, {82, 34, 112}, {66, 33, 152}, 3, 4), OLIVE);
    h.add(cyly(a, {66, 34, 152}, 8, 4, 1.5f), OLIVE);
    h.add(cyly(a, {66, 38, 152}, 4.5f, 2, 1), METAL);
    h.add(box(a, {67, 36, 124}, {8, 5, 8}, 2), RUSTY);
    h.add(cable(a, {60, 40, 118}, {66, 40, 146}, -4, 1.4f), BLUE);
  }
  if (has(P1)) ladle(h, r);
  // the kiln with plates that get hot, between bands
  V k = a - KILN; float ro = hypotf(k.x, k.y);
  if (nearBox(h, k, {-16, 0, 154}, {50, 38, 50})) {
    float R = 31 - (k.z - 113) * .11f;
    h.add(max(ro - R, fabsf(k.z - 144) - 31), HOTPLATE);
    for (float z : {117.f, 143.f, 170.f}) h.add(max(fabsf(ro - (31 - (z - 113) * .11f)) - 2.2f, fabsf(k.z - z) - 2.8f), RUSTY);
    h.add(max(max(spokes(k, 8, .39f) - 1.6f, fabsf(ro - R) - 1.8f), fabsf(k.z - 144) - 30), RUSTY);
    h.add(rivets(k, 33, 117, 16), METAL);
    h.add(max(max(ro - 26, 18 - ro), fabsf(k.z - 178) - 4), STEELY);
    h.add(max(ro - 19, fabsf(k.z - 175) - 1), COAL);
    // the big pipe over the top, with its mouth above the ladle
    h.add(bend(r, {146, 0, 176}, {140, 0, 212}, {92, 0, 190}, 8, 0), RUSTY);
    h.add(cylz(k, {16, 0, 178}, 11, 4, 1.5f), METAL);
    V m = r - V{94, 0, 190}; h.add(caps(m, {6, 0, 2.5f}, {-3, 0, -1.5f}, 10.5f), STEELY);
    h.add(ball(r, {112, 0, 198}, 9.4f), METAL);
    for (int i = -1; i <= 1; i += 2) h.add(caps(r, {130, i * 23.f, 176}, {112, i * 6.f, 198}, 1.8f), METAL);
  }
  if (nearBox(h, r, {164, 0, 120}, {12, 34, 14})) {
    h.add(box(r, {164, -14, 119}, {6, 12, 8}, 2), CREAM);
    vent(h, {r.y, r.x, r.z}, {-14, 170, 119}, {8, 1.2f, 4}, 4);
    h.add(caps(r, {164, 10, 112}, {164, 10, 128}, 5), RUSTY);
    h.add(caps(r, {164, 24, 112}, {164, 24, 124}, 4), COPPER);
  }
  return cut(h, a, 98);
}
static V resting(V m) { V r = fold(m); return spiny(r, PIVOT, -tilt()); }
static V light(V m, int k) {
  V r = fold(m), a{fabsf(m.x), fabsf(m.y), m.z}; const V fire{1, .42f, .06f};
  if (sheet == 2) {  // metal in the mould
    float pit = max(max(a.x - 21, a.y - 25), 0.f), wave = 6.2831853f * phase / 8;
    float f = fbm(V{m.x * .12f + .55f * cosf(wave), m.y * .12f + .55f * sinf(wave), 3});
    if (a.z > 123 && a.z < 128 && pit <= 0) return mix({1, .30f, .02f}, {1, .85f, .30f}, sstep(.35f, .65f, f));
    return fire * (.42f * near0(pit, 6) * near0(a.z - 134, 6) * near0(a.x - 30, 5) * near0(a.y - 36, 5) * (.8f + .4f * f)) * (1 - sstep(24, 40, max(a.x, a.y - 4)));
  }
  V q = a - KILN; float ro = hypotf(q.x, q.y);
  float g = k == HOTPLATE ? (.35f + .75f * sstep(.3f, .7f, fbm(m * .06f))) * (1 - .55f * sstep(150, 172, m.z)) : .28f * near0(ro - 31, 7) * near0(m.z - 172, 8);
  if (ro < 19 && m.z > 172 && m.z < 178) g = .9f;
  return fire * cl(g) * (1 - sstep(166, 176, a.x));
}
}
