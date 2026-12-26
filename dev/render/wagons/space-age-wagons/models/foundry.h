// Foundry: a mould in the middle, a ladle at each end that tips metal into it, a kiln with hot plates behind it, and a pump for the metal at the end
namespace foundry {
static const V PIVOT{66, 0, 152}, KILN{121, 0, 0}, PUMP{163, 12, 130};
static const int TILTS = 10;                         // upright to pouring
static const float FAR = 1.45f;
static float pumped() { return turned(P2, 6.2831853f / 5, 8); }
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
    float R = 28 - (k.z - 113) * .11f;
    h.add(max(ro - R, fabsf(k.z - 144) - 31), HOTPLATE);
    for (float z : {117.f, 143.f, 170.f}) h.add(max(fabsf(ro - (28 - (z - 113) * .11f)) - 2.2f, fabsf(k.z - z) - 2.8f), RUSTY);
    h.add(max(max(spokes(k, 8, .39f) - 1.6f, fabsf(ro - R) - 1.8f), fabsf(k.z - 144) - 30), RUSTY);
    h.add(rivets(k, 30, 117, 16), METAL);
    h.add(max(max(ro - 23.5f, 17 - ro), fabsf(k.z - 178) - 4), STEELY);
    h.add(max(ro - 18, fabsf(k.z - 175) - 1), COAL);
    // the big pipe over the top, with its mouth above the ladle
    h.add(bend(r, {135, 0, 176}, {130, 0, 212}, {88, 0, 190}, 8, 0), RUSTY);
    h.add(cylz(k, {14, 0, 178}, 10.5f, 4, 1.5f), METAL);
    V m = r - V{90, 0, 190}; h.add(caps(m, {6, 0, 2.5f}, {-3, 0, -1.5f}, 10.5f), STEELY);
    h.add(ball(r, {106, 0, 198}, 9.4f), METAL);
    for (int i = -1; i <= 1; i += 2) h.add(caps(r, {121, i * 21.f, 176}, {106, i * 6.f, 198}, 1.8f), METAL);
  }
  // the pump: a housing with a window and a flywheel, its motor, and hot pipes from the kiln and down the wall
  if (nearBox(h, r, {160, 6, 122}, {26, 60, 44})) {
    V d = r - PUMP; float ro = hypotf(d.x, d.z);
    h.add(box(r, {163, 0, 115}, {13, 34, 3.5f}, 1.5f), STEELY);
    h.add(max(max(ro - 14, fabsf(d.y) - 7.5f), -max(ro - 8.5f, 5.5f - d.y)), OLIVE); h.add(max(ro - 8.8f, fabsf(d.y - 4.5f) - 1), HOTGLASS);
    h.add(max(fabsf(ro - 13) - 2.2f, fabsf(fabsf(d.y) - 6.5f) - 1.6f), METAL);
    { V q = around(upright(d), 8); h.add(len(q - V{13, 0, 8}) - 1.4f, CREAM); }
    h.add(box(r, {163, 12, 117}, {9, 6, 5}, 1), OLIVE);
    // motor with cooling ribs
    { float k = r.y + 14 - 4 * roundf((r.y + 14) / 4), rm = hypotf(r.x - 163, r.z - 128); h.add(max(min(rm - 8.5f, max(rm - 10.5f, fabsf(k) - 1)), fabsf(r.y + 14) - 15) * .9f, CREAM);
      h.add(cyly(r, {163, -30, 128}, 9, 2.5f, 1), RUSTY); h.add(box(r, {163, -14, 139}, {5, 7, 3}, 1), STEELY); }
    if (has(P2)) { int mv = moves(P2); V w = upright(d) - V{0, 0, 14}, s = around(w, 5, pumped()); float rw = hypotf(w.x, w.y);
      h.add(max(fabsf(rw - 13.5f) - 2, fabsf(w.z) - 1.8f), RUSTY + mv); h.add(max(max(fabsf(s.y) - 1.5f, fabsf(w.z) - 1.1f), rw - 13), METAL + mv); h.add(cylz(w, {0, 0, 0}, 3.6f, 3, 1), CREAM + mv); }
    h.add(caps(r, {163, 14, 130}, {163, 27, 130}, 2), METAL);
    h.add(bend(r, {142, 16, 122}, {152, 24, 122}, {158, 10, 126}, 4.6f, 0), HOTPIPE); h.add(ball(r, {145, 17, 122}, 6.2f), METAL);
    h.add(bend(r, {163, 8, 140}, {163, 30, 168}, {146, 47, 116}, 4.6f, 0), HOTPIPE); h.add(caps(r, {146, 47, 116}, {146, 58, 88}, 4.6f), HOTPIPE);
    h.add(cylz(r, {163, 8, 144}, 7, 2, 1), METAL); h.add(ball(r, {146, 47, 116}, 6.6f), METAL); h.add(ball(r, {146, 58, 88}, 7.2f), METAL);
  }
  return cut(h, a, 98);
}
static V resting(V m) { V r = fold(m); if (part == P2) { V d = spin(upright(r - PUMP), {0, 0, 0}, -pumped()); return upright(d) + PUMP; } return spiny(r, PIVOT, -tilt()); }
static V light(V m, int k) {
  V r = fold(m), a{fabsf(m.x), fabsf(m.y), m.z}; const V fire{1, .42f, .06f};
  if (sheet == 3) {  // metal in the mould
    float pit = max(max(a.x - 21, a.y - 25), 0.f), wave = 6.2831853f * phase / 8;
    float f = fbm(V{m.x * .12f + .55f * cosf(wave), m.y * .12f + .55f * sinf(wave), 3});
    if (a.z > 123 && a.z < 128 && pit <= 0) return mix({1, .30f, .02f}, {1, .85f, .30f}, sstep(.35f, .65f, f));
    return fire * (.42f * near0(pit, 6) * near0(a.z - 134, 6) * near0(a.x - 30, 5) * near0(a.y - 36, 5) * (.8f + .4f * f)) * (1 - sstep(24, 40, max(a.x, a.y - 4)));
  }
  V q = a - KILN; float ro = hypotf(q.x, q.y);
  if (k == HOTPIPE && r.x > 60) return fire * ((.65f + .5f * sstep(.35f, .65f, fbm(m * .09f))) * (.35f + .65f * sstep(84, 112, m.z)));
  if (k == HOTGLASS) return mix({1, .34f, .03f}, {1, .80f, .28f}, sstep(.35f, .65f, fbm(m * .16f)));
  float g = k == HOTPLATE ? (.35f + .75f * sstep(.3f, .7f, fbm(m * .06f))) * (1 - .55f * sstep(150, 172, m.z)) : .28f * near0(ro - 28, 7) * near0(m.z - 172, 8);
  if (ro < 18 && m.z > 172 && m.z < 178) g = .9f;
  return fire * cl(g) * (1 - sstep(168, 180, a.x));
}
}
