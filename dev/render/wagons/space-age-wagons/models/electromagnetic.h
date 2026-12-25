// Electromagnetic plant: two arms with coils that circle a hot winding on a turntable, and transformers at the ends
namespace electromagnetic {
static const int N = 16;                             // pictures of half a turn
static const V AXIS{0, 0, 0}, BALL{0, 0, 159}, AIM{33, 0, 177};
static float turn() { return turned(P1, 3.1415927f, N); }
// The winding stands still: hoops through the axis and across it
static void winding(H& h, V p) {
  h.add(cylz(p, {0, 0, 130}, 4.2f, 18, 1), RUSTY); h.add(cylz(p, {0, 0, 146}, 6.5f, 2.4f, 1), METAL); h.add(cylz(p, {0, 0, 121}, 9, 3, 1), STEELY);
  V b = p - BALL; float rb = len(b);
  if (rb < 24) {
    V m = around(b, 9); h.add(hypotf(rb - 13, m.y) - 1.25f, WIREHOT);
    for (float z : {-6.f, 0.f, 6.f}) h.add(ring(b, {0, 0, z}, sqrtf(169 - z * z), 1.35f), WIREHOT);
    h.add(rb - 8, COAL);
  } else h.add(rb - 15, STEEL);
  h.add(max(hypotf(b.x, b.y) - 5 + (b.z - 12) * .55f, fabsf(b.z - 15) - 5) * .85f, METAL);
}
// All that turns: the table with teeth, and two arms that lean over the winding
static void rotor(H& h, V p) {
  if (!nearBox(h, p, {0, 0, 160}, {60, 60, 50})) return;
  int mv = moves(P1); V d = spin(p, AXIS, -turn()); float ro = hypotf(d.x, d.y);
  if (d.z < 132) {
    V t = around(d, 28); float tooth = max(fabsf(t.y) - 2.3f, fabsf(t.x - 44) - 3.4f);
    V s = around(d, 6, .52f); float hole = hypotf(s.x - 22, s.y) - 7;
    h.add(max(max(min(ro - 42.5f, tooth), fabsf(d.z - 118) - 2.4f), -hole), STEELY + mv);
    h.add(max(fabsf(ro - 13) - 2.6f, fabsf(d.z - 120.5f) - 1.8f), METAL + mv);
    h.add(max(fabsf(ro - 34) - 1.6f, fabsf(d.z - 120.5f) - 1.2f), RUSTY + mv);
  }
  V a{fabsf(d.x), fabsf(d.y), d.z}, r = d.x < 0 ? V{-d.x, -d.y, d.z} : d;
  if (!nearBox(h, a, {38, 0, 164}, {22, 28, 48})) return;
  // foot with canisters at its sides
  h.add(max(box(a, {42, 0, 132}, {11, 18, 13}, 2.5f), (a.x + a.z - 188) * .7071f), EMBLUE + mv);
  h.add(caps(a, {42, 21, 122}, {42, 21, 142}, 5.2f), EMBLUE + mv); h.add(cylz(a, {42, 21, 147}, 3.4f, 2, 1), METAL + mv); h.add(ring(a, {42, 21, 130}, 5.4f, 1.1f), STEELY + mv);
  h.add(box(a, {52.5f, 0, 132}, {1.6f, 10, 8}, 1), WHITE + mv); vent(h, {a.y, a.x, a.z}, {0, 54, 132}, {8, 1, 5}, 4); if (h.m == BLACK) h.m += mv;
  // the bent arm: ribs in the middle between two blue beams, cables outside
  for (int i = 0; i < 2; i++) {
    V p0{i ? 45.f : 43.f, i ? 12.f : 0, 142}, p1{i ? 52.f : 49.f, i ? 12.f : 0, 166}, p2{i ? 43.f : 41.f, i ? 12.f : 0, 190};
    float w = i ? 4 : 8, t = i ? 7 : 5; h.add(beam(a, p0, p1, w, t, 2), (i ? EMBLUE : COAL) + mv); h.add(beam(a, p1, p2, w, t, 2), (i ? EMBLUE : COAL) + mv);
  }
  { float z = d.z - 6 * roundf(cl((d.z - 166) / 6, -3, 3) + 166 / 6.f); h.add(max(max(fabsf(a.y) - 8.5f, fabsf(d.z - 166) - 20), max(fabsf(z) - 1.3f, fabsf(a.x - 47) - 9)) * .9f, STEELY + mv); }
  h.add(ball(a, {51, 15, 166}, 5), METAL + mv);
  h.add(cable(r, {50, 16, 142}, {46, 19, 184}, 0, 1.7f), GREENWIRE + mv); h.add(cable(r, {53, -17, 140}, {48, -19, 184}, 0, 1.7f), RED + mv);
  // white head with fins
  h.add(max(max(box(a, {36, 0, 195}, {17, 20, 11}, 3), (a.x * .6f + a.z * .8f - 187.5f)), (-a.x * .6f + a.z * .8f - 145)), WHITE + mv);
  h.add(box(a, {46, 0, 190}, {8, 22, 6}, 2), EMBLUE + mv); h.add(box(a, {33, 20, 195}, {8, 1.6f, 5}, 1), STEELY + mv);
  { float k = a.y - 5 * roundf(cl(a.y / 5, 0, 3)); h.add(box({a.x, k, a.z}, {34, 0, 205}, {10, 1.1f, 3.5f}, .6f), STEELY + mv); }
  // coils that look at the winding
  V c = spiny(a, AIM, .55f) - AIM;
  h.add(cylx(c, {2, 0, 0}, 5, 9, 1), METAL + mv);
  for (int i = 0; i < 3; i++) h.add(cylx(c, {-7.f + i * 5, 0, 0}, 8.5f + i * 1.5f, 1.5f, .8f), COIL + mv);
  h.add(ball(c, {-10, 0, 0}, 3.4f), COPPER + mv);
}
static H model(V p) {
  H h{1e9f, NONE}; Sides q(p); V a = q.a, r = q.r;
  if (cutIcon(h, a, 84)) return h;
  deck(h, a, r, EMBLUE, CELLS, 0, false);
  h.add(cylz(p, {0, 0, 113}, 46, 2, 1), SOOT);
  h.add(max(fabsf(hypotf(p.x, p.y) - 48.5f) - 1.4f, fabsf(p.z - 114) - 3), RUSTY);
  winding(h, p); if (has(P1)) rotor(h, p);
  panel(h, p, WHITE);
  // cables from the transformers to the ring under the table
  if (nearBox(h, r, {78, 0, 126}, {34, 36, 20})) {
    h.add(cable(r, {50, 16, 115}, {104, 12, 142}, 10, 2), GREENWIRE);
    h.add(cable(r, {52, 4, 115}, {104, 3, 142}, 9, 2), RED);
    h.add(cable(r, {50, -15, 115}, {106, -14, 142}, 10, 2), BLUE);
    h.add(caps(a, {62, 27, 118}, {96, 27, 118}, 4), COPPER); h.add(box(a, {70, 27, 118}, {5, 7, 7}, 1.5f), EMBLUE);
  }
  // transformer: windings between two yokes in a blue housing
  if (nearBox(h, a, {124, 0, 132}, {34, 40, 26})) {
    h.add(max(box(a, {124, 0, 117}, {29, 34, 7}, 2), (a.x + a.y - 180) * .7071f), EMBLUE);
    V c{a.x - 124, a.y - 22 * roundf(cl(a.y / 22, 0, 1)), a.z};
    float ro = hypotf(c.x, c.y);
    h.add(max(ro - 10 - .9f * cosf(c.z * 1.9f), fabsf(c.z - 134) - 11) * .75f, COPPER);
    h.add(cylz(c, {0, 0, 149}, 7, 3, 1), WHITE); h.add(cylz(c, {0, 0, 154}, 4.6f, 3, 1), WHITE); h.add(ball(c, {0, 0, 159}, 3), METAL);
    h.add(box(a, {124, 0, 146}, {8, 33, 2.6f}, 1), STEELY);
    for (int i = -1; i <= 1; i += 2) h.add(box(a, {124.f + i * 20, 0, 131}, {5, 30, 12}, 2), i > 0 ? WHITE : EMBLUE);
    vent(h, {a.y, a.x, a.z}, {0, 144, 144}, {24, 3, 1}, 9);
  }
  // capacitors at the very end
  if (nearBox(h, a, {161, 0, 122}, {10, 34, 18})) {
    V c{a.x, a.y - 18 * roundf(cl((a.y - 9) / 18, 0, 1)) - 9, a.z};
    h.add(cylz(c, {161, 0, 122}, 7.5f, 11, 2), EMBLUE); h.add(cylz(c, {161, 0, 133}, 4, 2, 1), METAL);
  }
  return cut(h, a, 80);
}
static V resting(V m) { return spin(m, AXIS, -turn()); }
static V light(V m, int k) {
  if (sheet == 3) return panelLight(m, k, {.12f, .55f, 1}, {1, .5f, .08f});
  V d = spin(m, AXIS, -turn()), a{fabsf(d.x), fabsf(d.y), d.z}; const V blue{.12f, .45f, 1}, hot{1, .40f, .05f};
  V c = spiny(a, AIM, .55f) - AIM;
  float g = k == COIL ? .85f : .30f * near0(len(c + V{5, 0, 0}) - 10, 8), b = len(m - BALL);
  V out = blue * g + hot * (k == WIREHOT ? .95f : .20f * near0(b - 14, 9));
  return (out + blue * (.16f * near0(len(m - V{0, 0, 121}) - 8, 14))) * (1 - sstep(50, 62, hypotf(m.x, m.y)));
}
static void bolts(vector<Bolt>& out) {
  int s = 40 + phase * 13; float an = 3.1415927f * phase / N;
  for (int i = -1; i <= 1; i += 2) {
    V tip = spin({21.f * i, 0, 170}, AXIS, an), in = spin({9.f * i, 0, 163}, AXIS, an);
    if ((phase + i) % 4) crooked(out, tip, in + V{(hash3(s, i + 5, 2) - .5f) * 10, (hash3(s, i + 5, 4) - .5f) * 10, 0}, 5, 1, s + i);
    if ((phase + 2 * i) % 5 == 0) crooked(out, in - V{0, 0, 10}, spin({26.f * i, 14, 122}, AXIS, an), 7, .7f, s + i + 50);
  }
}
}
