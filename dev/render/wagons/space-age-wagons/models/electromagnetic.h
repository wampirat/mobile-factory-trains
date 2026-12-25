// Electromagnetic plant: two arms with coils over a turning winding, and transformers at the ends
namespace electromagnetic {
static const int N = 12;                             // pictures of a third of a turn
static const V AXIS{0, 0, 0}, BALL{0, 0, 159};
static float turn() { return turned(P1, 2.0943951f, N); }
static void rotor(H& h, V p) {
  if (!nearBox(h, p, {0, 0, 142}, {38, 38, 34})) return;
  int mv = moves(P1); V d = spin(p, AXIS, -turn()); float ro = hypotf(d.x, d.y);
  if (d.z < 128) {
    V t = around(d, 24); float tooth = max(fabsf(t.y) - 2.1f, fabsf(t.x - 34) - 3.4f);
    V s = around(d, 6, .52f); float hole = hypotf(s.x - 20, s.y) - 6;
    h.add(max(max(min(ro - 32.5f, tooth), fabsf(d.z - 117) - 2.4f), -hole), STEELY + mv);
    h.add(max(fabsf(ro - 11) - 2.6f, fabsf(d.z - 119.5f) - 1.8f), METAL + mv);
    V b = around(d, 3); h.add(box(b, {17, 0, 119}, {9, 3, 2.2f}, 1), RUSTY + mv);
  }
  h.add(cylz(d, {0, 0, 132}, 4.2f, 16, 1), RUSTY + mv);
  h.add(cylz(d, {0, 0, 146}, 6.5f, 2.4f, 1), METAL + mv);
  // the winding: hoops through the axis and across it
  V b = d - BALL; float rb = len(b);
  if (rb < 24) {
    V m = around(b, 9); h.add(hypotf(rb - 13, m.y) - 1.25f, WIREHOT + mv);
    for (float z : {-6.f, 0.f, 6.f}) h.add(ring(b, {0, 0, z}, sqrtf(169 - z * z), 1.35f), WIREHOT + mv);
    h.add(rb - 8, COAL + mv);
  } else h.add(rb - 15, STEEL);
  h.add(max(hypotf(b.x, b.y) - 5 + (b.z - 12) * .55f, fabsf(b.z - 15) - 5) * .85f, METAL + mv);
}
static H model(V p) {
  H h{1e9f, NONE}; Sides q(p); V a = q.a, r = q.r;
  if (cutIcon(h, a, 84)) return h;
  deck(h, a, r, EMBLUE, CELLS);
  h.add(cylz(p, {0, 0, 113}, 37, 2, 1), SOOT);
  h.add(max(fabsf(hypotf(p.x, p.y) - 38.5f) - 1.6f, fabsf(p.z - 114) - 3), RUSTY);
  if (has(P1)) rotor(h, p);
  // the arms
  if (nearBox(h, a, {52, 0, 154}, {38, 34, 48})) {
    h.add(max(box(a, {62, 0, 126}, {17, 30, 15}, 3), (a.x + a.z - 210) * .7071f), EMBLUE);
    h.add(box(a, {62, 30, 124}, {10, 3, 10}, 1.5f), WHITE);
    vent(h, a, {62, 33, 124}, {7, 1, 6}, 4);
    for (int i = 0; i < 2; i++) h.add(beam(a, {66, i ? 19.f : 0, 136}, {58, i ? 17.f : 0, 176}, i ? 5 : 3.5f, i ? 8 : 11, 2), i ? EMBLUE : STEELY);
    h.add(beam(a, {74, 10, 138}, {68, 9, 176}, 2.4f, 3), METAL);
    // white head with fins on its back
    h.add(max(box(a, {50, 0, 184}, {17, 23, 11}, 3), (a.x * .5f + a.z * .866f - 194) ), WHITE);
    h.add(box(a, {63, 0, 180}, {8, 25, 7}, 2), EMBLUE);
    vent(h, {a.y, a.x, a.z}, {0, 47, 195}, {15, 8, 1.6f}, 7);
    h.add(box(a, {45, 23, 184}, {8, 1.6f, 5}, 1), STEELY);
    // coils that look at the winding
    V c = spiny(a, {38, 0, 176}, .45f) - V{38, 0, 176};
    h.add(cylx(c, {-3, 0, 0}, 5, 13, 1), METAL);
    for (int i = 0; i < 3; i++) h.add(cylx(c, {-13.f + i * 6, 0, 0}, 9.5f + i * 1.5f, 1.8f, 1), COIL);
    h.add(ball(c, {-17, 0, 0}, 4), COPPER);
  }
  // cables from the arms to the transformers
  if (nearBox(h, r, {88, 0, 142}, {30, 36, 36})) {
    h.add(cable(r, {66, 12, 178}, {104, 12, 140}, 10, 2), GREENWIRE);
    h.add(cable(r, {66, 6, 178}, {104, 3, 140}, 9, 2), RED);
    h.add(cable(r, {66, -13, 176}, {106, -14, 140}, 10, 2), BLUE);
    h.add(caps(a, {78, 24, 118}, {96, 24, 118}, 4), COPPER);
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
  V a{fabsf(m.x), fabsf(m.y), m.z}; const V blue{.12f, .45f, 1}, hot{1, .40f, .05f};
  V c = spiny(a, {38, 0, 176}, .45f) - V{38, 0, 176};
  float g = k == COIL ? .8f : .30f * near0(len(c + V{8, 0, 0}) - 11, 9), b = len(m - BALL);
  V out = blue * g + hot * (k == WIREHOT ? .95f : .16f * near0(b - 14, 9));
  return (out + blue * (.16f * near0(len(m - V{0, 0, 117}) - 8, 14))) * (1 - sstep(62, 84, len(V{m.x, m.y, 0})));
}
static void bolts(vector<Bolt>& out) {
  int s = 40 + phase * 13;
  V e{22, 0, 168.5f};
  for (int i = -1; i <= 1; i += 2) {
    V tip{e.x * i, 0, e.z};
    if ((phase + i) % 3) crooked(out, tip, V{i * 9.f, (hash3(s, i + 5, 2) - .5f) * 14, 164}, 5, .9f, s + i);
    if ((phase + 2 * i + 4) % 4 == 0) crooked(out, tip, V{i * 24.f, (hash3(s, i + 5, 3) - .5f) * 44, 120}, 11, .6f, s + i * 3);
  }
  if (phase % 2) crooked(out, V{e.x, 3, e.z + 4}, V{-e.x, -3, e.z + 4}, 9, 1, s + 9);
}
}
