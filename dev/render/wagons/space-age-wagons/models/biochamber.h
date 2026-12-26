// Biochamber: a glass vessel in the middle, an open vat with a stirrer and a green box with a fan at each end
namespace biochamber {
static const int N = 12, BLADES = 6;
static const V VAT{84, 0, 0}, FAN{142, 16, 143};
static float stir() { return turned(P1, 3.1415927f, N); }
static float blow() { return turned(P2, 6.2831853f / 4, BLADES); }
static H model(V p) {
  H h{1e9f, NONE}; Sides q(p); V a = q.a, r = q.r;
  if (cutIcon(h, a, 56)) return h;
  deck(h, a, r, GREEN, PIPES);
  // the vessel
  float ro = hypotf(p.x, p.y);
  if (nearBox(h, a, {0, 0, 158}, {52, 42, 50})) {
    h.add(cylz(p, {0, 0, 118}, 37, 6, 3), RUSTY); h.add(rivets(p, 36, 124, 20), METAL);
    h.add(cylz(p, {0, 0, 127}, 33.5f, 4, 1.5f), BRASS);
    h.add(max(len(V{p.x, p.y, max(p.z - 160, 0.f)}) - 30, 124 - p.z), GOO);
    h.add(ring(p, {0, 0, 160}, 30, 1.7f), BRASS);
    V s = around(p, 6, .52f); h.add(max(box(s, {30.2f, 0, 143}, {1.6f, 2, 18}, .8f), 0.f), BRASS);
    h.add(cylz(p, {0, 0, 189}, 12, 3.5f, 1.5f), RUSTY); h.add(rivets(p, 9.5f, 192.5f, 8), METAL);
    h.add(cylz(p, {0, 0, 196}, 7.5f, 5, 1), STEELY);
    // a pipe from its lid to each vat
    h.add(bend(a, {0, 0, 198}, {48, 0, 212}, {50, 0, 150}, 6.2f, 0), RUSTY);
    h.add(caps(a, {50, 0, 150}, {50, 0, 116}, 6.2f), RUSTY);
    h.add(cylz(a, {50, 0, 152}, 8.6f, 2.4f, 1), METAL); h.add(cylz(a, {50, 0, 128}, 8.6f, 2.4f, 1), METAL);
    // tanks and a valve beside it
    h.add(caps(r, {24, 34, 122}, {24, 34, 136}, 8), GREEN); h.add(ring(r, {24, 34, 129}, 8, 1.2f), STEELY);
    h.add(caps(r, {44, -26, 116}, {44, -26, 132}, 7), OLIVE);
    h.add(bend(r, {24, 34, 144}, {30, 26, 152}, {32, 18, 138}, 2.6f, 0), COPPER);
    h.add(ring({r.x, r.z, r.y}, {40, 122, 41}, 5, 1.2f), RED); h.add(caps(r, {40, 34, 122}, {40, 41, 122}, 1.6f), RED);
  }
  // the vat
  V v = r - VAT; float rv = hypotf(v.x, v.y);
  if (nearBox(h, v, {0, 0, 124}, {36, 40, 24})) {
    float bowl = max(rv - 25 - (v.z - 112) * .42f, fabsf(v.z - 121) - 9);
    h.add(max(bowl * .92f, -max(rv - 29, 122 - v.z)), RUSTY);
    h.add(ring(v, {0, 0, 130}, 31, 2.4f), STEELY); h.add(rivets(v, 31, 132.6f, 16), METAL);
    h.add(max(rv - 29.5f, v.z - 124 - 1.6f * noise(r * .16f)) * .8f, SLUDGE);
    if (has(P1)) {
      int mv = moves(P1); V d = spin(v, {0, 0, 0}, -stir()), e{fabsf(d.x), d.x < 0 ? -d.y : d.y, d.z};
      h.add(caps(d, {0, 0, 120}, {0, 0, 140}, 3), METAL + mv);
      h.add(cylz(d, {0, 0, 140}, 6, 3.5f, 1.5f), RUSTY + mv);
      h.add(beam(e, {0, 0, 137}, {24, 0, 134}, 1.8f, 2.2f), STEELY + mv);
      h.add(box(e, {14, 0, 128}, {2.4f, 1.6f, 8}, .8f), METAL + mv); h.add(box(e, {23, 0, 128}, {2.4f, 1.6f, 8}, .8f), METAL + mv);
    }
  }
  // green box with the fan, and a barrel beside it
  if (nearBox(h, r, {144, 0, 128}, {30, 42, 24})) {
    h.add(max(box(r, {142, 16, 126}, {19, 20, 14}, 3), (r.x + r.z - 293) * .7071f), GREEN);
    h.add(max(fabsf(box({r.x, r.y, 0}, {142, 16, 0}, {19, 20, 9}, 3)) - 1.2f, fabsf(r.z - 116) - 2), RUSTY);
    fanHole(h, r - FAN + V{0, 0, 2}, 13, RUSTY);
    if (has(P2)) fan(h, r - FAN, 13, 4, blow(), moves(P2));
    h.add(cylx(r, {142, -20, 126}, 14, 20, 4), OLIVE);
    for (float u : {130.f, 154.f}) h.add(cylx(r, {u, -20, 126}, 15.2f, 2, 1), RUSTY);
    h.add(cylz(r, {142, -20, 140}, 6, 2.5f, 1), METAL);
    h.add(cylx(r, {163, -20, 126}, 6, 1.6f, .8f), GOO); h.add(cylx(r, {162.4f, -20, 126}, 8, 1.4f, .8f), METAL);
    h.add(bend(r, {142, -20, 142}, {126, -14, 156}, {110, -10, 132}, 3.2f), BRASS);
    h.add(bend(r, {126, 26, 128}, {114, 34, 134}, {106, 24, 124}, 3.2f, 0), COPPER);
  }
  return cut(h, a, 54);
}
static V resting(V m) { V r = fold(m); if (part == P1) return spin(r, VAT, -stir()); return part == P2 ? fanRest(r, FAN, blow()) : m; }
static V light(V m, int k) {
  if (k != GOO || fabsf(m.x) > 40) { float ro = hypotf(m.x, m.y); return V{.35f, .9f, .08f} * (.20f * near0(ro - 30, 6) * near0(m.z - 188, 6)) * (1 - sstep(38, 50, ro)); }
  // bubbles that rise, each once in a cycle or twice
  float an = atan2f(m.y, m.x) * 30, b = 0;
  for (int i = 0; i < 26; i++) {
    float at = (hash3(i, 1, 4) * 2 - 1) * 94, t = hash3(i, 2, 4) + (float)phase / 12 * (1 + i % 2); t -= floorf(t);
    float r = 1.6f + 2.4f * hash3(i, 3, 4), dx = an - at - 2 * sinf(t * 9 + i); dx -= 188.5f * roundf(dx / 188.5f);
    float d = hypotf(dx, m.z - 124 - 60 * t); b = max(b, (1 - sstep(r - 1.4f, r, fabsf(d - r * .4f))) * sstep(0, .12f, t) * (1 - sstep(.85f, 1, t)));
  }
  return V{.30f, .50f, .05f} * (.45f + .25f * fbm(m * .08f)) + V{.6f, .75f, .25f} * (.8f * b);
}
}
