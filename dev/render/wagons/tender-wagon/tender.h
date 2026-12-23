// The model of the tender: three equal open bins and the fuel in them. Included by render.cpp.
static const int LEVELS = 6;
static thread_local int level = LEVELS - 1;

// The middle bin has to look the same after half a turn, so an object left of the middle is the turned copy of the one on the right.
// Gives the point as seen by the object of cell X, Y, and changes the cell to the one on the right
static V mirrored(V q, int& X, int& Y, bool on) {
  if (on && X < 0) { X = -X - 1; Y = -Y - 1; return {-q.x, -q.y, q.z}; }
  return q;
}
static float cube(V n, float R, int X, int Y) {
  float e = len(n) - R * 1.75f; if (e > R) return e;
  float a = 6.2831853f * hash3(X, Y, 11), t = .9f * (hash3(X, Y, 12) - .5f), k = .9f * (hash3(X, Y, 14) - .5f), c = cosf(a), s = sinf(a);
  V q{n.x * c - n.y * s, n.x * s + n.y * c, n.z}; c = cosf(t); s = sinf(t);
  q = {q.x * c - q.z * s, q.y, q.x * s + q.z * c}; c = cosf(k); s = sinf(k);
  q = {q.x, q.y * c - q.z * s, q.y * s + q.z * c};
  return box(q, {0, 0, 0}, {R, R, R}, .9f);
}
// Logs and canisters lie across the wagon in rows: 6 in the lowest, then 5, 6 ... An odd row has one in the middle
static void stacked(H& h, V q, bool cans) {
  const float R = cans ? 6.3f : 6.2f, STEP = 12.6f, RISE = 10.6f;
  static const int COUNT[LEVELS] = {3, 6, 8, 11, 14, 17};  // how many lie in the bin at each level
  static const int ORDER[6] = {2, 3, 1, 4, 0, 5};          // from the middle to the walls
  int left = COUNT[level];
  for (int row = 0; row < 3 && left > 0; row++) {
    int n = 6 - (row & 1);
    for (int k = 0; k < n && left > 0; k++, left--) {
      int i = n == 6 ? ORDER[k] : (k & 1) ? 2 - (k + 1) / 2 : 2 + k / 2;
      float x = (i - (n - 1) * .5f) * STEP, z = 112 + R + row * RISE;
      if (fabsf(q.x - x) > 22 && fabsf(q.z - z) > 22) { h.add(hypotf(q.x - x, q.z - z) - 12, ORE); continue; }
      bool turned = x < -.1f; V l = turned ? V{-q.x, -q.y, q.z} : q; int id = turned ? n - 1 - i : i; float X = fabsf(x);
      float j = fabsf(x) < .1f ? 0 : hash3(id, row, 31) - .5f;
      if (!cans) {
        float rr = R * (.88f + .2f * hash3(id, row, 32)), half = 20.5f - row + 2 * hash3(id, row, 33);
        V c{X, j * 4, z};
        float d = cyly(l, c, rr + .9f * noise({l.y * .16f, id * 5.f, row * 3.f}) - .5f, half, 1);
        bool cut = fabsf(l.y - c.y) > half - .7f;
        float ro = hypotf(l.x - c.x, l.z - c.z);
        h.add(d * .9f, cut && ro < rr - 1.1f ? WOODCUT : BARK);
      } else for (int e = -1; e <= 1; e += 2) {  // two, end to end
        V c{X, e * 11.8f + j, z}; float v = (l.y - c.y) * e;
        h.add(cyly(l, c, R, 8, 1.2f), CANMETAL);
        h.add(cyly(l, {c.x, c.y - e * 8.6f, z}, R - 1.3f, 2, .8f), BLACK);
        h.add(cyly(l, {c.x, c.y + e * 8.8f, z}, R - .5f, 1.4f, .8f), METAL);
        // the glass is on the upper side, a little turned, and stands out by a hair
        float a = atan2f(l.x - c.x, l.z - c.z) - .5f * j;
        float win = max(max(cyly(l, c, R + .35f, 5.2f, .6f), (fabsf(a) - .62f) * R * .8f), fabsf(v) - 4.6f);
        h.add(win * .8f, WINDOW);
      }
    }
  }
}
// The fuel in the bin around c. clip = distance to the inside of the walls
static void fuel(H& h, V p, float c, float clip) {
  V q{p.x - c, p.y, p.z};
  if (kind >= LOGS) { stacked(h, q, kind == CANS); return; }
  const float G = kind == CUBES ? 11.5f : 10.5f;
  float top = 113 + 31 * load01, bulge = 9 + 9 * (1 - load01);
  auto surf = [&](float x, float y) { x /= 36; y /= 24; return top - bulge * (x * x + y * y); };
  int gx = floorf(q.x / G), gy = floorf(q.y / G);
  for (int i = -1; i <= 1; i++) for (int j = -1; j <= 1; j++) {
    int X = gx + i, Y = gy + j; V l = mirrored(q, X, Y, c == 0);
    V m{(X + .2f + .6f * hash3(X, Y, 1)) * G, (Y + .2f + .6f * hash3(X, Y, 2)) * G, 0};
    m.z = surf(m.x, m.y) + 3.5f * hash3(X, Y, 3) - 1;
    float d = kind == CUBES ? cube(l - m, 5.f + .7f * hash3(X, Y, 4), X, Y) : chunk(l - m, 6 + 3.4f * hash3(X, Y, 4), X, Y);
    h.add(max(d, clip) * .75f, ORE);
  }
  h.add(max(q.z - surf(q.x, q.y) + 3.5f, clip) * .7f, ORE);
}
// An open bin, the same as on the mining wagon but without the conveyor
static void bin(H& h, V p, float c, int trim) {
  V a{c ? fabsf(p.x) : p.x, fabsf(p.y), p.z};
  V o{fabsf(a.x - c), a.y, p.z};
  float g = box(o, {0, 0, 113}, {48, 68, 46}, 0);
  if (g > 12) { h.add(g, STEEL); return; }
  float fl = (p.z - 124) * .2f;
  float outer = max(max((o.x - 40 - fl) * .97f, (o.y - 27 - fl) * .97f), fabsf(p.z - 124) - 14);
  float inner = max(max((o.x - 36.5f - fl) * .97f, (o.y - 23.5f - fl) * .97f), 111.5f - p.z);
  h.add(max(outer, -inner), STEEL);
  h.add(max(max(max(o.x - 45, o.y - 32), fabsf(p.z - 138) - 2.2f), -max(o.x - 39.5f, o.y - 26.5f)), trim);
  for (int i = 0; i < 2; i++) h.add(beam(o, {i ? 32.f : 11.f, 27, 111}, {i ? 32.f : 11.f, 32, 137}, 1.8f, 2.2f), trim);
  h.add(beam(o, {0, 30, 111}, {0, 47, 82}, 2.4f, 7), STEEL);
  if (part == WHOLE || (part == LOAD && c == loaded && p.x * side > (c ? 60 : -1e9f))) fuel(h, p, c * side, max(max(o.x - 37 - fl, o.y - 24 - fl), 111 - p.z));
}
static H tender(V p) {
  H h{1e9f, NONE};
  bin(h, p, 0, RED);
  if (iconOnly) return h;
  bin(h, p, 125, RED);
  // between the bins: a footplate and the pipe that feeds the train
  V a{fabsf(fabsf(p.x) - 62.5f), fabsf(p.y), p.z};
  float g = box(a, {0, 0, 115}, {24, 36, 12}, 0);
  if (g > 12) h.add(g, STEEL);
  else {
    h.add(box(a, {0, 0, 110}, {15, 26, 2.5f}), STEEL);
    h.add(box(a, {0, 26, 112}, {15, 1.6f, 3.5f}), RED);
    h.add(cylz({a.z, a.y, a.x}, {119, 12, 0}, 4, 24), METAL);
    h.add(cylz({a.z, a.y, a.x}, {119, 12, 0}, 5.4f, 3), RED);
  }
  return h;
}
