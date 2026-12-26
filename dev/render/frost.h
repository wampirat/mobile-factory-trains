// Frost on a wagon at rest: one more layer, drawn over it while it is frozen. Include it after shade() and save(), and call frosted()
// in main when the scene, sloped and fluid are set. The modes are frost and ramp-frost, the canvas is that of body and slope.
// Two pictures for each direction: .frost lies on the machine, with the icicles. .under lies on the vanilla wagon below, which is not
// in the model, so the packer limits it to what the sprite of that wagon shows.
// Can be defined before: FROST_SCENE(m) the model, FROST_REST(m) where a point of a moving part was at rest, FROST_POSE how the wagon
// is drawn, FROST_DEAD(k) materials that glow on the wagon and are cold now
#ifndef FROST_SCENE
#define FROST_SCENE(m) scene(m)
#endif
#ifndef FROST_REST
#define FROST_REST(m) m
#endif
#ifndef FROST_POSE
#define FROST_POSE part = WHOLE
#endif
#ifndef FROST_DEAD
#define FROST_DEAD(k) ((k) == FIRE)
#endif
static const int ICICLE = -1;
// Icicles below the edge of the roof
static float icicles(V m) {
  float v = fabsf(m.y) - 46.5f; if (fabsf(m.x) > 164 || m.z > 116 || m.z < 82 || fabsf(v) > 10) return max(max(fabsf(m.x) - 160, fabsf(v) - 4), max(m.z - 109, 86 - m.z));
  float best = 8;
  for (int k = -1; k <= 1; k++) {
    float i = roundf(m.x / 5.2f) + k; int j = (int)i, s = m.y > 0 ? 1 : 2; float r = hash3(j, s, 21), wave = noise({i * .33f, (float)s * 9, 4});
    if (r < .22f) continue;
    float L = 3 + 17 * r * wave, x = m.x - (i + .5f * (hash3(j, s, 5) - .5f)) * 5.2f, t = cl((107 - m.z) / L);
    best = min(best, max(hypotf(x, v) - 1.9f * (1 - t) - .15f, max(m.z - 108, 107 - L - m.z)) * .8f);
  }
  return best;
}
// The tanks of a fluid wagon have no such edge
static H frostMap(const View& w, V p) { V m = w.model(p); H h = FROST_SCENE(m); if (!fluid) h.add(icicles(m), ICICLE); h.add(wagonBody(m), WAGON); return h; }
static RGBA frostShade(const View& w, float sx, float sy, bool& under) {
  under = false; sy -= w.dy;
  V o{sx, sy / K + w.top(), w.top()}, d{0, -K, -K}, p = o;
  float t = 0; H h{0, NONE}; bool hit = false;
  for (int i = 0; i < 160; i++) {
    p = o + d * t;
    if (p.z < w.bottom()) break;
    h = frostMap(w, p);
    if (h.d < .12f) { hit = true; break; }
    t += h.d * .9f;
  }
  if (!hit) return {0, 0, 0, 0};
  const bool icicle = h.m == ICICLE, moving = !icicle && (h.m & MOVING); if (!icicle) h.m &= MOVING - 1;
  const float e = .35f;
  auto D = [&](V q) { return frostMap(w, q).d; };
  V n = norm({D(p + V{e, 0, 0}) - D(p - V{e, 0, 0}), D(p + V{0, e, 0}) - D(p - V{0, e, 0}), D(p + V{0, 0, e}) - D(p - V{0, 0, e})});
  const V L = norm({-.62f, .22f, .78f});
  float sh = shadowRay(w, p + n * .6f, L, 9, 160, h.m != WAGON), ao, k = 1, acc = 0;
  for (int i = 1; i <= 4; i++) {
    float r = i * 3.2f, dd = h.m == WAGON ? FROST_SCENE(w.model(p + n * r)).d : D(p + n * r);
    acc += max(0.f, r - dd) / r * k; k *= .72f;
  }
  ao = cl(1 - acc * .42f);

  V m = w.model(p), nm = w.model(p + n) - m; if (moving) m = FROST_REST(m);
  float big = fbm(m * .07f + V{11, 3, 7}), fine = fbm(m * .4f), tiny = noise(m * 1.6f), up = nm.z / len(nm);
  float edge = cl((D(p - n * 1.8f) + 1.8f) / 1.4f);
  // Snow lies on what looks up, thickest where nothing is close above
  float snow = sstep(.54f, .64f, up * .46f + big * .78f - .15f + (fine - .5f) * .5f - (1 - ao) * .22f);
  // Rime on edges, and ice that ran down the sides
  float rime = sstep(.55f, .8f, edge * .5f + fine * .55f + big * .2f - .1f) * .8f;
  float streak = noise({m.x * .33f, m.y * .33f, m.z * .035f}), ice = (1 - sstep(.35f, .7f, up)) * sstep(.56f, .70f, streak * .6f + big * .45f) * .75f;
  float a = max(snow, max(rime, ice)); const bool dead = !icicle && FROST_DEAD(h.m);
  if (h.m == WAGON) {
    if (up > .8f && !fluid) return {0, 0, 0, 0};
    rime *= .5f; snow = sstep(.52f, .68f, big * .75f + fine * .4f + .03f) * .9f; a = max(snow, max(rime, ice));
  }
  if (icicle) { snow = .25f; ice = 1; rime = .3f + .5f * tiny; a = .9f; }
  under = h.m == WAGON;
  if (a < .04f && !dead) return {0, 0, 0, 0};
  V alb = mix({.16f, .27f, .37f}, {.74f, .83f, .90f}, cl(snow * (.1f + 1.5f * sstep(.3f, .75f, big * .5f + fine * .5f)) + rime * .55f + ice * .15f)) * (.8f + .3f * tiny);
  if (dead) { alb = mix(mix({.05f, .045f, .045f}, {.13f, .11f, .10f}, fine), alb, a); a = 1; }
  const V F = norm({.35f, .75f, .55f}), C{0, K, K};
  float dif = cl(dot(n, L)) * sh, sp = powf(cl(dot(n, norm(L + C))), 30) * sh;
  V lit = alb * (V{1.75f, 1.75f, 1.75f} * dif + V{.36f, .42f, .50f} * (cl(dot(n, F)) * (.25f + .75f * ao)) + V{.30f, .38f, .50f} * ((.5f + .5f * n.z) * ao)) + V{1, 1, 1} * (sp * (.25f + .8f * ice));
  auto tone = [](float x) { x = x * (1 + x * .12f) / (1 + x * .62f); return powf(cl(x), 1 / 2.2f); };
  return {tone(lit.x), tone(lit.y), tone(lit.z), cl(a)};
}
static int frosted(const string& out, const vector<int>& fr, int ss, int th, int W = 480, int Hh = sloped ? 512 : 448, int ox = 240, int oy = 310) {
  atomic<int> next{0}; vector<thread> pool;
  for (int k = 0; k < th; k++) pool.emplace_back([&] {
    FROST_POSE;
    for (int j; (j = next++) < (int)fr.size();) {
      View w(fr[j]);
      vector<unsigned char> b(W * Hh * 4), below(b.size());
      for (int y = 0; y < Hh; y++) for (int x = 0; x < W; x++) {
        RGBA s{0, 0, 0, 0}, u{0, 0, 0, 0}; int cnt = 0;
        for (int k = 0; k < ss * ss; k++) {
          if (ss == 3 && k == 4 && s.a + u.a < 1e-3f) break;  // corners first: skip the rest where nothing is there
          static const int order[9] = {0, 2, 6, 8, 1, 3, 4, 5, 7};
          int a = ss == 3 ? order[k] : k; cnt++; bool under;
          RGBA q = frostShade(w, x + (a % ss + .5f) / ss - ox, y + (a / ss + .5f) / ss - oy, under);
          RGBA& to = under ? u : s; to.r += q.r * q.a; to.g += q.g * q.a; to.b += q.b * q.a; to.a += q.a;
        }
        auto write = [&](vector<unsigned char>& to, RGBA c) {
          if (c.a <= 0) return;
          unsigned char* o = &to[(y * W + x) * 4];
          o[0] = 255 * cl(c.r / c.a); o[1] = 255 * cl(c.g / c.a); o[2] = 255 * cl(c.b / c.a); o[3] = 255 * c.a / cnt;
        };
        write(b, s); write(below, u);
      }
      save(out, fr[j], "under", below); save(out, fr[j], "frost", b);
    }
  });
  for (auto& t : pool) t.join();
  return 0;
}
