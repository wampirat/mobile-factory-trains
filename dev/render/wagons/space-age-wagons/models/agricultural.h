// Agricultural tower: the mast in the middle carries the crane that the game draws, a greenhouse stands at each end
namespace agricultural {
static const V HOUSE{104, 0, 126}, FAN{47, 18, 124};
static float blow() { return turned(P1, 6.2831853f / 4, 6); }
static H model(V p) {
  H h{1e9f, NONE}; Sides q(p); V a = q.a, r = q.r;
  if (cutIcon(h, a, 70)) return h;
  deck(h, a, r, GREEN, HOSES);
  // the mast
  if (nearBox(h, a, {0, 0, 146}, {32, 34, 40})) {
    float w = 21 - (a.z - 112) * .15f, m = max(max(a.x - w, a.y - w), (a.x + a.y - w * 1.55f) * .7071f);
    h.add(max(m * .97f, fabsf(a.z - 144) - 32), GREEN);
    h.add(max(max(fabsf(a.x - a.y) * .7071f - 2.6f, (a.x + a.y - w * 1.55f) * .7071f - 1.6f), fabsf(a.z - 144) - 31), BRASS);
    h.add(box(a, {0, 0, 115}, {28, 28, 5}, 2), RUSTY);
    h.add(cylz(p, {0, 0, 177}, 15, 4, 1.5f), RUSTY); h.add(cylz(p, {0, 0, 183}, 11, 3, 1), METAL); h.add(rivets(p, 13, 181, 10), METAL);
    for (float z : {132.f, 160.f}) h.add(max(fabsf(m) - 1.6f, fabsf(a.z - z) - 2.2f), RUSTY);
    h.add(bend(r, {10, -20, 116}, {26, -28, 140}, {8, -13, 172}, 4), BRASS); h.add(bend(r, {-4, -22, 116}, {-14, -26, 146}, {-6, -13, 172}, 3.4f), BRASS);
    h.add(box(r, {0, 20, 144}, {7, 3, 9}, 1), CREAM); h.add(cyly(r, {0, 23, 147}, 4, 1.2f, .6f), METAL);
  }
  // the fan between
  if (nearBox(h, r, {47, 0, 120}, {20, 40, 14})) {
    h.add(box(r, {47, 18, 116}, {15, 16, 6}, 2), OLIVE); fanHole(h, r - FAN + V{0, 0, 1.5f}, 12, METAL); if (has(P1)) fan(h, r - FAN, 12, 4, blow(), moves(P1));
    h.add(cylx(r, {48, -18, 121}, 8.5f, 16, 3), OLIVE); for (int i = -1; i <= 1; i += 2) h.add(cylx(r, {48.f + i * 9, -18, 121}, 9.6f, 1.6f, .8f), RUSTY);
    h.add(bend(r, {48, -18, 130}, {60, -18, 142}, {76, -12, 128}, 3, 0), COPPER);
  }
  // the greenhouse: a glass ball with ribs in a brass cup
  V g = r - HOUSE; float ro = len(g);
  if (nearBox(h, g, {0, 0, 6}, {40, 40, 38})) {
    h.add(max(ro - 34, -g.z - 14), PLANTS);
    h.add(max(max(fabsf(ro - 35) - 1.5f, spokes(g, 6) - 1.7f), -g.z - 8), BRASS);
    h.add(max(fabsf(ro - 35) - 1.5f, fabsf(g.z - 16) - 1.6f), BRASS);
    h.add(max(max(ro - 37, 32 - ro), fabsf(g.z + 6) - 5), GREEN); h.add(ring(g, {0, 0, -1}, 36.4f, 2), RUSTY); h.add(rivets(g, 37.4f, -6, 18), METAL);
    h.add(cylz(g, {0, 0, 34}, 11, 3, 1.5f), RUSTY); h.add(cylz(g, {0, 0, 39}, 6, 3, 1), METAL); h.add(rivets(g, 8.5f, 37, 8), METAL);
    h.add(cylz(g, {0, 0, -13}, 30, 3, 1), STEELY);
  }
  if (nearBox(h, r, {120, 0, 150}, {44, 34, 26})) h.add(bend(r, {104, 0, 168}, {150, 4, 178}, {156, 12, 134}, 4), BRASS);
  // seed boxes and a tank at the end
  if (nearBox(h, r, {156, 0, 122}, {16, 42, 18})) {
    h.add(caps(r, {155, 14, 114}, {155, 14, 128}, 10.5f), GREEN); h.add(ring(r, {155, 14, 124}, 10.5f, 1.6f), RUSTY);
    float pit = box(r, {155, -17, 126}, {9, 15, 6}, 1); h.add(max(box(r, {155, -17, 118}, {11.5f, 17.5f, 8}, 1.5f), -pit), RUSTY);
    h.add(box(r, {155, -17, 120}, {9.5f, 15.5f, 1.5f}), SOOT);
    for (int i = 0; i < 6; i++) { V c{151.f + 8 * (i % 2), -28.f + 11 * (i / 2), 121}; float s = 3.4f + 1.4f * hash3(i, 2, 6); h.add((ball(r, c + V{0, 0, 3}, s) + 1.2f * (noise(r * .7f) - .5f)) * .7f, LEAF); }
  }
  return cut(h, a, 66);
}
static V resting(V m) { return part == P1 ? fanRest(fold(m), FAN, blow()) : m; }
static V light(V m, int k) {
  V r = fold(m), g = r - HOUSE; if (r.x < 62) return {0, 0, 0};
  const V c{.42f, 1, .30f};
  if (k == PLANTS) return c * (.26f + .34f * sstep(.4f, .75f, noise(m * .12f))) + V{.5f, .4f, .2f} * (.5f * near0(hypotf(g.x, g.y) - 8, 9));
  return c * (.20f * near0(len(g) - 35, 7)) * (1 - sstep(48, 60, len(g)));
}
}
