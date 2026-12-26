// Renders the machine that sits on top of a vanilla cargo wagon, seen by Factorio's train camera.
// Usage: render <wagon> <outdir> <samples per axis> <threads> <frame,frame,...|all> <body|motion|whole|icon|shadow|slope|load|belt|ramp-load|ramp-belt|mask>
// Writes raw RGBA frames; pack.py turns them into sprite sheets.
// Units: 64 = one tile. u = along the wagon, v = across it, z = up. The roof of the wagon is at z = 109.
#include <atomic>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <string>
#include <thread>
#include <vector>
using namespace std;
struct V { float x, y, z; };
static V operator+(V a, V b) { return {a.x + b.x, a.y + b.y, a.z + b.z}; }
static V operator-(V a, V b) { return {a.x - b.x, a.y - b.y, a.z - b.z}; }
static V operator*(V a, float k) { return {a.x * k, a.y * k, a.z * k}; }
static V operator*(V a, V b) { return {a.x * b.x, a.y * b.y, a.z * b.z}; }
static float dot(V a, V b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
static V cross(V a, V b) { return {a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x}; }
static float len(V a) { return sqrtf(dot(a, a)); }
static V norm(V a) { return a * (1 / len(a)); }
static float cl(float x, float a = 0, float b = 1) { return x < a ? a : x > b ? b : x; }
static float sstep(float a, float b, float x) { x = cl((x - a) / (b - a)); return x * x * (3 - 2 * x); }
static V mix(V a, V b, float t) { return a * (1 - t) + b * t; }

// ---- noise
static float hash3(int x, int y, int z) {
  unsigned h = (unsigned)x * 374761393u + (unsigned)y * 668265263u + (unsigned)z * 2147483647u;
  h = (h ^ (h >> 13)) * 1274126177u; h ^= h >> 16;
  return (h & 0xffffff) / 16777215.f;
}
static float noise(V p) {
  int x = floorf(p.x), y = floorf(p.y), z = floorf(p.z);
  float fx = p.x - x, fy = p.y - y, fz = p.z - z;
  fx = fx * fx * (3 - 2 * fx); fy = fy * fy * (3 - 2 * fy); fz = fz * fz * (3 - 2 * fz);
  auto L = [](float a, float b, float t) { return a + (b - a) * t; };
  return L(L(L(hash3(x, y, z), hash3(x + 1, y, z), fx), L(hash3(x, y + 1, z), hash3(x + 1, y + 1, z), fx), fy),
           L(L(hash3(x, y, z + 1), hash3(x + 1, y, z + 1), fx), L(hash3(x, y + 1, z + 1), hash3(x + 1, y + 1, z + 1), fx), fy), fz);
}
static float fbm(V p) { return noise(p) * .55f + noise(p * 2.1f + V{7, 3, 1}) * .3f + noise(p * 4.3f + V{1, 9, 4}) * .15f; }

// ---- distance functions
static float box(V p, V c, V h, float r = 1.2f) {
  p = p - c; V q{fabsf(p.x) - h.x + r, fabsf(p.y) - h.y + r, fabsf(p.z) - h.z + r};
  V m{max(q.x, 0.f), max(q.y, 0.f), max(q.z, 0.f)};
  return len(m) + min(max(q.x, max(q.y, q.z)), 0.f) - r;
}
static float cylz(V p, V c, float r, float h, float rd = 1) {
  p = p - c; float a = sqrtf(p.x * p.x + p.y * p.y) - r + rd, b = fabsf(p.z) - h + rd;
  return min(max(a, b), 0.f) + sqrtf(max(a, 0.f) * max(a, 0.f) + max(b, 0.f) * max(b, 0.f)) - rd;
}
static float caps(V p, V a, V b, float r) { V d = b - a, q = p - a; return len(q - d * cl(dot(q, d) / dot(d, d))) - r; }
// Square beam from a to b, half width w, half height h
static float beam(V p, V a, V b, float w, float h, float r = 1) {
  V d = b - a; float L = len(d); d = d * (1 / L);
  V s = norm(cross(d, fabsf(d.z) > .95f ? V{1, 0, 0} : V{0, 0, 1})), t = cross(s, d), q = p - (a + b) * .5f;
  return box({dot(q, d), dot(q, s), dot(q, t)}, {0, 0, 0}, {L / 2, w, h}, r);
}

enum { NONE, WAGON, STEEL, YELLOW, METAL, CYAN, ORE, BLACK, RED, LAMP, COAL, BRICK, FIRE, WHITE, COPPER, GREEN, GLASS, CRATE, LASER, SAND, PURPLE, GLOW, ORE2, RUBBER, MOVING = 32 };  // MOVING is added to the material of animated parts
struct H { float d; int m; void add(float e, int k) { if (e < d) { d = e; m = k; } } };

// The vanilla wagon body, used only to hide what is behind it and to catch shadows
static bool fluid = false;
static float wagonBody(V p) {
  if (fluid) {  // three tanks in a frame
    float u = fabsf(p.x), t = hypotf(u - 128 * roundf(min(u / 128, 1.f)), p.y);
    return min(max(max(t - 57, p.z - 112), (t + p.z - 157) * .707f), max(max(u - 200, fabsf(p.y) - 56), p.z - 72));
  }
  float u = fabsf(p.x), v = fabsf(p.y);
  float side = (v - 30) * .866f + (p.z - 109) * .5f;  // sloped side panels
  float end = (u - 187) * .92f + (p.z - 109) * .39f;
  return max(max(side, end), max(p.z - 109, max(v - 64, u - 212)));
}

static float cyly(V p, V c, float r, float l, float rd = 1) { return cylz({p.x, p.z, p.y}, {c.x, c.z, c.y}, r, l, rd); }  // across the wagon
static bool iconOnly = false;    // only the centre machine, without the wagon
enum { BODY, MOTION, WHOLE, LOAD, BELT, MASK };    // body without the moving part, only the moving part, both
static int part = WHOLE;
static thread_local float load01 = 1;   // how full the bins are
static thread_local float belt = 0;   // how far the lumps on the conveyor have moved, 0-1
static thread_local float side = 0;  // on ramps, 1 or -1: only the end at u > 0 or at u < 0 of a part that is at both
static thread_local float turn;  // angle of the moving part

// An angular chunk of ore: a few random planes cut from a ball
static float chunk(V n, float R, int X, int Y) {
  float e = len(n) - R * 1.08f;
  if (e > R * .6f) return e;
  static const V N[8] = {{.58f,.58f,.58f},{-.58f,.58f,.58f},{.58f,-.58f,.58f},{-.58f,-.58f,.58f},{0,.25f,.97f},{.97f,.1f,-.2f},{-.95f,.2f,.25f},{.1f,.98f,-.15f}};
  float a = 6.2831853f * hash3(X, Y, 11), t = .55f * (hash3(X, Y, 12) - .5f), c = cosf(a), s = sinf(a);
  V q{n.x * c - n.y * s, n.x * s + n.y * c, n.z}; q = {q.x + q.z * t, q.y - q.z * t * .7f, q.z};
  q.x *= .86f + .3f * hash3(X, Y, 13);
  for (int i = 0; i < 8; i++) e = max(e, (i < 5 ? dot(q, N[i]) : fabsf(dot(q, N[i]))) - R * (.62f + .34f * hash3(X, Y, 20 + i)));
  return e;
}
// Ore in a bin around c: loose chunks over a solid core. At low levels the heap lies on the floor, below the conveyor
static void ore(H& h, V r, V c, float clip) {
  const float G = 10.5f;
  float top = 113 + 31 * load01, cx = c.x - 12 * (1 - load01), k = 9 + 13 * (1 - load01);
  auto surf = [&](float x, float y) { x = (x - cx) / 36; y = (y - c.y) / 24; return top - k * (x * x + y * y); };
  int gx = floorf(r.x / G), gy = floorf(r.y / G);
  for (int i = -1; i <= 1; i++) for (int j = -1; j <= 1; j++) {
    int X = gx + i, Y = gy + j;
    V m{(X + .2f + .6f * hash3(X, Y, 1)) * G, (Y + .2f + .6f * hash3(X, Y, 2)) * G, 0};
    m.z = surf(m.x, m.y) + 3.5f * hash3(X, Y, 3) - 1;
    h.add(max(chunk(r - m, 6 + 3.4f * hash3(X, Y, 4), X, Y), clip) * .75f, hash3(X, Y, 5) < .42f ? ORE2 : ORE);
  }
  h.add(max(r.z - surf(r.x, r.y) + 3.5f, clip) * .7f, ORE);
}
static const V B0{54, 0, 121}, B1{98, 0, 150};  // conveyor
static thread_local V lumpAt;  // the place on the chunk that hopper() found nearest on the conveyor, for its texture
// An open bin on each end of the wagon, with a conveyor from the middle
static void hopper(H& h, V p, float c, int load, int trim) {
  V a{fabsf(p.x), fabsf(p.y), p.z}, r = p.x < 0 ? V{-p.x, -p.y, p.z} : p;
  float g = box(a, {c, 0, 126}, {76, 48, 32}, 0);
  if (g > 12) { h.add(g, STEEL); return; }
  float fl = (p.z - 124) * .2f;
  V o{fabsf(a.x - c), a.y, p.z};
  float outer = max(max((o.x - 40 - fl) * .97f, (o.y - 27 - fl) * .97f), fabsf(p.z - 124) - 14);
  float inner = max(max((o.x - 36.5f - fl) * .97f, (o.y - 23.5f - fl) * .97f), 111.5f - p.z);
  h.add(max(outer, -inner), STEEL);
  h.add(max(max(max(o.x - 45, o.y - 32), fabsf(p.z - 138) - 2.2f), -max(o.x - 39.5f, o.y - 26.5f)), trim);
  for (int i = 0; i < 2; i++) h.add(beam(o, {i ? 32.f : 11.f, 27, 111}, {i ? 32.f : 11.f, 32, 137}, 1.8f, 2.2f), trim);
  h.add(beam(a, {c, 30, 111}, {c, 47, 82}, 2.4f, 7), STEEL);
  if (part == LOAD || part == WHOLE) if (load01 > 0) ore(h, r, {c, 0, 0}, max(o.x - 37 - fl, o.y - 24 - fl));
  // conveyor
  h.add(beam(a, B0, B1, 10, 1.6f), RUBBER);
  V d = norm(B1 - B0); float along = dot(a - B0, d), L = len(B1 - B0);
  if (part != BELT) { float w = along - 5.5f * roundf(along / 5.5f); h.add(max(beam(a, B0, B1, 9.5f, 2.6f), fabsf(w) - .8f), METAL); }
  h.add(beam(a, B0 + V{0, 11.5f, 1.5f}, B1 + V{0, 11.5f, 1.5f}, 1.8f, 3.8f), trim);
  h.add(cyly(a, B1, 3, 10), METAL);
  h.add(beam(a, {84, 11.5f, 112}, {84, 11.5f, 138}, 1.6f, 1.6f), STEEL);
  float nearest = 1e9f;
  if (part == BELT || (part == WHOLE && load01 > 0)) for (int i = 0; i < 5; i++) {
    // 5 slots, moving up by two; chunks of both sizes repeat every two slots
    float x = (i - 1 + 2 * belt) * L / 4; if (x < 0 || x > L) continue;
    int id = i & 1; float R = (5.2f + 1.3f * id) * sstep(0, 9, x);
    V m = B0 + d * x + V{0, id ? 3.4f : -3.2f, 3.2f + R * .5f};
    if (R <= .5f) continue;
    float e = chunk(r - m, R, 40 + id, 7) * .75f; h.add(e, id ? ORE2 : ORE);  // the second one can take the colour of a second ore
    if (e < nearest) { nearest = e; lumpAt = r - m + V{id * 40.f, 0, 0}; }
  }
}

static H mining(V p) {
  H h{1e9f, NONE};
  V a{fabsf(p.x), fabsf(p.y), p.z};
  V r = p.x < 0 ? V{-p.x, -p.y, p.z} : p;  // 180 degree symmetry: front equals back
  float g = box(p, {0, 0, 150}, {66, 72, 78}, 0);
  if (g > 12) h.add(g, STEEL);
  else {
    // deck with a round collar for the drill
    float deck = box(a, {0, 0, 113}, {57, 36, 5}, 1.5f);
    deck = max(deck, -cylz(p, {0, 0, 118}, 19, 9, 0));
    h.add(deck, STEEL);
    h.add(max(cylz(p, {0, 0, 119}, 25, 4), -cylz(p, {0, 0, 119}, 19, 9, 0)), YELLOW);
    h.add(box(a, {57, 0, 115}, {2.5f, 37, 6}), YELLOW);
    // straps down the sides of the wagon
    h.add(beam(a, {49, 33, 113}, {49, 66, 56}, 2.6f, 6), STEEL);
    h.add(beam(a, {49, 50, 86}, {49, 60, 68}, 4, 4.5f), YELLOW);
    // legs
    V f{47, 31, 118}, t{17, 13, 187};
    h.add(box(a, {47, 31, 121}, {8, 7, 5}), STEEL);
    h.add(beam(a, f, t, 4.2f, 4.8f), YELLOW);
    h.add(beam(a, f + (t - f) * .02f, f + (t - f) * .4f, 5.6f, 6), STEEL);
    h.add(beam(a, f + (t - f) * .62f, f + (t - f) * .7f, 5.4f, 5.8f), METAL);
    // braces between the legs
    V k = f + (t - f) * .52f;
    h.add(caps(a, {k.x, 0, k.z}, k, 1.8f), METAL);
    // crown, motor
    h.add(box(a, {0, 0, 191}, {25, 17, 7}, 2.5f), YELLOW);
    h.add(box(a, {25, 0, 191}, {5, 10, 5}, 1.5f), CYAN);
    h.add(box(a, {0, 17, 191}, {11, 3.5f, 4.5f}, 1.5f), CYAN);
    h.add(cylz(p, {0, 0, 203}, 13, 7, 1.5f), STEEL);
    float ang = atan2f(p.y, p.x);
    h.add((cylz(p, {0, 0, 204}, 14.5f, 4, .5f) + .45f * (1 + cosf(ang * 16))) * .7f, METAL);
    h.add(cylz(p, {0, 0, 211.5f}, 8, 2.5f), YELLOW);
    // hydraulic rams
    h.add(caps(a, {33, 0, 118}, {27, 0, 152}, 3.4f), STEEL);
    h.add(caps(a, {27, 0, 150}, {21, 0, 184}, 1.9f), METAL);
    // drill: chuck and a double screw, narrower at the bottom
    h.add(cylz(p, {0, 0, 180}, 11, 6), STEEL);
    h.add(cylz(p, {0, 0, 172.5f}, 8.5f, 3), RED);
    float rad = sqrtf(p.x * p.x + p.y * p.y), R = 11 + 7 * cl((p.z - 108) / 50);
    if (rad < 30) {
      const float pitch = 21;
      float w = p.z - (ang + turn) / 6.2831853f * pitch * 2;
      w -= pitch * roundf(w / pitch);
      float blade = max(max(fabsf(w) - 2.f - .16f * (R - rad), rad - R), max(p.z - 170, 100 - p.z));
      if (part == MOTION || part == WHOLE) h.add(blade * .55f, METAL + MOVING);
      h.add(cylz(p, {0, 0, 138}, R * .48f, 34), STEEL + MOVING);
    }
    // hoses
    h.add(caps(r, {12, 14, 196}, {34, 25, 178}, 2.1f), RED);
    h.add(caps(r, {34, 25, 178}, {40, 12, 150}, 2.1f), RED);
    h.add(caps(r, {40, 12, 150}, {44, 14, 116}, 2.1f), RED);
    h.add(box(r, {44, -14, 121}, {6, 8, 6}), CYAN);
  }
  if (iconOnly) return h;
  hopper(h, p, 125, ORE, YELLOW);
  // work lamps on the deck corners
  h.add(box(a, {58, 26, 124}, {3, 5, 3.5f}), BLACK);
  h.add(box(a, {61, 26, 124}, {1, 3.6f, 2.4f}, .5f), LAMP);
  return h;
}


struct Named { const char* name; H (*f)(V); };
static const Named SCENES[] = {
  {"mining-wagon", mining}
};
static H (*scene)(V) = mining;
static const int PHASES = 8;

// Sloped pictures for ramps, numbered like the vanilla ones: 0-39 north and 40-79 east, each from 25 degrees up to 25 degrees down
static bool sloped = false;
static float slopeOf(int i) { i %= 40; return (i < 20 ? 25 - 1.25f * i : -1.25f * (i - 19)) * 3.14159265f / 180; }
struct View {
  float s, c, st, dy, ps, pc, pt;  // p*: sine, cosine and tangent of the slope
  explicit View(int i, int n = 128) {
    float t = 3.14159265f * i / n, a = 0;
    if (sloped) { t = i < 40 ? 0 : 3.14159265f / 2; a = slopeOf(i); }
    s = sinf(t); c = cosf(t); ps = sinf(a); pc = cosf(a); pt = tanf(a);
    st = 1 + .245f * c * c;  // vanilla wagons are drawn longer when they point north; fitted to the vanilla sprites
    // The vanilla fluid wagon is drawn higher when it points north, its shadow is not. Measured from the lid of the middle tank
    dy = !fluid ? 0 : !sloped ? -9 * fabsf(c * c * c) : i < 40 ? cl(-9 + .3f * a * 57.2958f, -12, -5) : 0;  // for the cargo wagon this was -10 * |c|, which put the machine beside the middle of the roof on diagonal track
  }
  // The slope turns the wagon around a point 3 above the ground, measured from the vanilla sprites
  V model(V p) const {
    float u = p.x * s - p.y * c, z = p.z - 3;
    return {(u * pc + z * ps) / st, p.x * c + p.y * s, 3 + z * pc - u * ps};
  }
  // A direction given for level track, turned with the wagon
  V tilt(V d) const {
    float u = d.x * s - d.y * c, v = d.x * c + d.y * s, r = u * pc - d.z * ps;
    return {r * s + v * c, v * s - r * c, u * ps + d.z * pc};
  }
  // Where a point on the middle line of the model is in the picture, seen from the wagon's origin
  void screen(float mu, float mz, float& x, float& y) const {
    float u = mu * st * pc - (mz - 3) * ps, z = 3 + mu * st * ps + (mz - 3) * pc;
    x = u * s; y = (-u * c - z) * .70710678f + dy;
  }
  float top() const { return sloped ? 330 : 222; }
  float bottom() const { return sloped ? -120 : 0; }
};
static H mapAll(const View& w, V p) { V m = w.model(p); H h = scene(m); if (!iconOnly) h.add(wagonBody(m), WAGON); return h; }
static const float K = .70710678f;
struct RGBA { float r, g, b, a; };

static float shadowRay(const View& w, V p, V l, float k, float tmax, bool body) {
  float res = 1, t = 2.5f;
  for (int i = 0; i < 48 && t < tmax; i++) {
    V q = p + l * t;
    if (q.z > w.top()) break;
    float d = body ? mapAll(w, q).d : scene(w.model(q)).d;
    res = min(res, k * d / t);
    if (res < .01f) return 0;
    t += cl(d, 1.2f, 25);
  }
  return cl(res);
}
static RGBA shade(const View& w, float sx, float sy) {
  sy -= w.dy;
  V o{sx, sy / K + w.top(), w.top()}, d{0, -K, -K}, p = o;
  float t = 0; H h{0, NONE}; bool hit = false;
  for (int i = 0; i < 160; i++) {
    p = o + d * t;
    if (p.z < w.bottom()) break;
    h = mapAll(w, p);
    if (h.d < .12f) { hit = true; break; }
    t += h.d * .9f;
  }
  if (!hit) return {0, 0, 0, 0};
  if (part == MASK) {  // 1 = inside of the empty bin, 2 = conveyor, 3 = anything else
    V m = w.model(p); bool in = m.x > 84 && m.x < 166 && fabsf(m.y) < 27.5f && m.z < 137;
    float on = fabsf((m.x - B0.x) * (B1.z - B0.z) - (m.z - B0.z) * (B1.x - B0.x)) / len(B1 - B0);
    return {m.x > 50 && m.x < 103 && on < 7 && fabsf(m.y) < 14 ? 2.f : in ? 1.f : 3.f, 0, 0, 1};
  }
  bool moving = h.m & MOVING;
  h.m &= MOVING - 1;
  if (part == MOTION && !moving) return {0, 0, 0, 0};
  if (part >= LOAD && ((h.m != ORE && h.m != ORE2) || w.model(p).x * side < 0)) return {0, 0, 0, 0};
  bool second = h.m == ORE2; if (second) h.m = ORE;
  const float e = .35f;
  auto D = [&](V q) { return mapAll(w, q).d; };
  V n = norm({D(p + V{e, 0, 0}) - D(p - V{e, 0, 0}), D(p + V{0, e, 0}) - D(p - V{0, e, 0}), D(p + V{0, 0, e}) - D(p - V{0, 0, e})});
  const V L = norm({-.62f, .22f, .78f});
  float sh = shadowRay(w, p + n * .6f, L, 9, 160, h.m != WAGON), ao, k = 1, acc = 0;
  for (int i = 1; i <= 4; i++) {
    float r = i * 3.2f, dd = h.m == WAGON ? scene(w.model(p + n * r)).d : D(p + n * r);
    acc += max(0.f, r - dd) / r * k; k *= .72f;
  }
  ao = cl(1 - acc * .42f);
  if (h.m == WAGON) return {0, 0, 0, cl((1 - (.38f + .62f * sh) * (.3f + .7f * ao)) * .9f) * sstep(52, 66, w.model(p).z) * (1 - sstep(176, 190, fabsf(w.model(p).x)))};

  V m = w.model(p);
  // The dirt moves with the part, otherwise the part seems to shimmer. The drill loops after half a turn, so its dirt repeats then,
  // mirrored so that there is no seam
  if (part == MOTION) {
    const float ro = hypotf(m.x, m.y), step = 3.14159265f; float an = atan2f(m.y, m.x) + turn; an = fabsf(an - step * roundf(an / step));
    m = {ro * cosf(an), ro * sinf(an), m.z};
  }
  if (part == BELT) { mapAll(w, p); m = lumpAt; }
  float grime = fbm(m * .09f), fine = fbm(m * .55f), tiny = noise(m * 1.3f);
  float edge = cl((D(p - n * 1.8f) + 1.8f) / 1.4f);  // > 0 close to outer edges
  V alb, bare{.40f, .38f, .36f}; V glow{0, 0, 0}; float spec = .3f, gloss = 24, metal = 0;
  switch (h.m) {
    case STEEL: alb = mix({.040f, .036f, .034f}, {.105f, .088f, .074f}, fine); spec = .5f; metal = .5f; bare = {.27f, .25f, .23f}; break;
    case YELLOW: alb = mix({.74f, .34f, .018f}, {.46f, .19f, .014f}, grime); spec = .28f; break;
    case METAL: alb = mix({.17f, .165f, .16f}, {.36f, .34f, .32f}, fine); spec = .9f; gloss = 34; metal = .8f; bare = {.7f, .68f, .65f}; break;
    case CYAN: alb = mix({.03f, .25f, .32f}, {.02f, .14f, .19f}, grime); break;
    // neutral light grey, tinted in the game with the colour of the ore
    case ORE: { float v = .25f + .32f * fine; alb = {v, v, v}; spec = .4f; gloss = 16; bare = {.78f, .78f, .78f}; break; }
    case RUBBER: alb = mix({.035f, .033f, .032f}, {.07f, .065f, .06f}, fine); spec = .15f; bare = {.10f, .095f, .09f}; break;
    case RED: alb = {.42f, .075f, .03f}; spec = .4f; break;
    case COAL: alb = mix({.012f, .012f, .013f}, {.028f, .028f, .031f}, fine); spec = .22f; gloss = 9; bare = {.045f, .045f, .05f}; break;
    case BRICK: {
      float bz = m.z / 5.5f, row = floorf(bz), bu = (fabsf(w.model(n).y) > fabsf(w.model(n).x) ? m.x : m.y) / 11 + .5f * (((int)row) & 1);
      alb = mix({.23f, .155f, .10f}, {.36f, .27f, .19f}, hash3(floorf(bu), row, 5));
      if (bz - row < .16f || bu - floorf(bu) < .09f) alb = alb * .35f;
      bare = alb; spec = .06f; break;
    }
    case WHITE: alb = mix({.58f, .57f, .54f}, {.36f, .34f, .31f}, grime); spec = .25f; bare = {.22f, .20f, .18f}; break;
    case COPPER: alb = mix({.46f, .17f, .07f}, {.28f, .10f, .045f}, grime); spec = .8f; metal = .8f; bare = {.62f, .30f, .16f}; break;
    case GREEN: alb = mix({.10f, .27f, .06f}, {.05f, .15f, .035f}, grime); break;
    case CRATE: alb = mix({.30f, .18f, .08f}, {.17f, .10f, .045f}, fine); spec = .05f; if (fabsf(m.x / 7 - roundf(m.x / 7)) < .09f) alb = alb * .4f; bare = alb * 1.3f; break;
    case SAND: alb = mix({.33f, .26f, .15f}, {.22f, .17f, .10f}, fine); spec = .03f; bare = alb; break;
    case PURPLE: alb = mix({.26f, .06f, .36f}, {.14f, .03f, .21f}, grime); break;
    case GLASS: alb = {.03f, .10f, .15f}; spec = 1.6f; gloss = 60; bare = alb; glow = {.02f, .11f, .16f}; break;
    case GLOW: alb = {.05f, .20f, .03f}; spec = 1; gloss = 50; bare = alb; glow = V{.10f, .42f, .04f} * (.6f + .8f * fine); break;
    case FIRE: alb = {.3f, .08f, .02f}; bare = alb; glow = V{2.4f, .50f, .035f} * (.35f + 1.1f * fine); break;
    case LASER: alb = {.3f, .03f, .02f}; bare = alb; glow = {1.6f, .16f, .08f}; break;
    case BLACK: alb = {.05f, .05f, .05f}; break;
    default: return {1, .95f, .75f, 1};  // lamp
  }
  alb = mix(alb, bare, sstep(.62f, .80f, edge * .55f + fine * .62f) * .85f);
  if (h.m == YELLOW || h.m == CYAN || h.m == GREEN || h.m == PURPLE || h.m == WHITE) {
    float rust = sstep(.54f, .68f, fbm(m * .27f + V{30, 5, 9}));
    alb = mix(alb, {.13f, .065f, .03f}, rust * (h.m == WHITE ? .4f : .75f)); spec *= 1 - rust * .7f;
  }
  alb = alb * (h.m == ORE ? (.8f + .3f * grime) * (.8f + .4f * tiny) : (.45f + .9f * grime) * (.78f + .44f * tiny));
  if (h.m != ORE && fabsf(n.z) > .8f) {  // panel seams on flat tops
    float su = fabsf(m.x) / 19, sv = fabsf(m.y + 9) / 18; su = fabsf(su - roundf(su)) * 19; sv = fabsf(sv - roundf(sv)) * 18;
    if (h.m == STEEL && min(su, sv) < .8f) alb = alb * .35f;
    else if (h.m == STEEL && hypotf(su - 3.5f, sv - 3.5f) < 1.3f) alb = alb * 2.6f;  // rivets
  }
  alb = mix(alb, {.028f, .022f, .018f}, (1 - ao) * .75f);

  const V F = norm({.35f, .75f, .55f}), C{0, K, K};
  float dif = cl(dot(n, L)) * sh, fil = cl(dot(n, F)), sky = .5f + .5f * n.z;
  float sp = powf(cl(dot(n, norm(L + C))), gloss) * sh, rim = powf(cl(1 - dot(n, C)), 3) * cl(n.z);
  V lit = alb * (V{2.75f, 2.6f, 2.35f} * dif + V{.46f, .45f, .46f} * (fil * (.25f + .75f * ao)) + V{.24f, .27f, .33f} * (sky * ao * ao));
  V sc = metal > 0 ? mix({1, 1, 1}, alb * 2.4f, .4f) : V{1, 1, 1};
  lit = lit + sc * (sp * spec * 1.5f + rim * .10f * ao) + glow;
  auto tone = [](float x) { x = x * (1 + x * .12f) / (1 + x * .62f); return powf(cl(x), 1 / 2.2f); };
  if (part >= LOAD) { float v = tone(lit.x * .3f + lit.y * .59f + lit.z * .11f); return {v, second ? 1.f : 0.f, 0, 1}; }
  return {tone(lit.x), tone(lit.y), tone(lit.z), 1};
}
// Shadow on the ground: light from the west. The slope is measured from the vanilla wagon, so both shadows match
static float ground(const View& w, float sx, float sy) {
  float gy = (sy / K + w.pt * sx * w.s) / (1 + w.pt * w.c);  // on a ramp the ground is as steep as the wagon
  V p{sx, gy, w.pt * (sx * w.s - gy * w.c)}, l = w.tilt(norm({-1, 0, 2})); float t = 0;
  for (int i = 0; i < 90; i++) {
    V q = p + l * t;
    if (w.model(q).z > 222) return 0;
    float d = scene(w.model(q)).d;
    if (d < .5f) return 1;
    t += max(d, .8f);
  }
  return 0;
}

static void save(const string& dir, int f, const char* ext, const vector<unsigned char>& b) {
  char n[32]; snprintf(n, 32, "/%03d.%s", f, ext);
  FILE* o = fopen((dir + n).c_str(), "wb"); fwrite(b.data(), 1, b.size(), o); fclose(o);
}
#define FROST_POSE part = WHOLE, load01 = 0  // empty bins, the ore is drawn over the frost
#include "../../frost.h"
int main(int c, char** v) {
  if (c < 7) return 1;
  string out = v[2]; int ss = atoi(v[3]), th = atoi(v[4]); string mode = v[6];
  vector<int> fr;
  if (!strcmp(v[5], "all")) for (int i = 0; i < 128; i++) fr.push_back(i);
  else for (char* t = strtok(v[5], ","); t; t = strtok(0, ",")) fr.push_back(atoi(t));
  bool ramp = mode.rfind("ramp-", 0) == 0;
  sloped = mode == "slope" || ramp;
  if (sloped && !strcmp(v[5], "all")) { fr.clear(); for (int i = 0; i < (ramp ? 160 : 80); i++) fr.push_back(i); }  // ramps need nearly all: 23.5 degrees, because heights are not shortened on the screen
  bool found = false;
  for (auto& w : SCENES) if (w.name == string(v[1])) { scene = w.f; found = true; }
  if (!found) return 2;
  fluid = !strcmp(v[1], "pumpjack-wagon");
  // body: canvas 480 x 448, wagon origin at (240, 310), and a shadow of 400 x 224 at half resolution, origin at (140, 110)
  // motion: PHASES canvases of 48 x 112 stacked in one file, origin at (24, 160)
  if (mode == "frost" || mode == "ramp-frost") return frosted(out, fr, ss, th);
  iconOnly = mode == "icon"; part = mode == "body" ? BODY : mode == "motion" ? MOTION : WHOLE;
  float zoom = iconOnly ? 2 : 1;
  int W = 480 * zoom, Hh = 448 * zoom, ox = 240, oy = 310, phases = 1;
  int sW = 400, sH = 224, sy0 = 110;
  if (sloped) { Hh = 512; sH = 320; sy0 = 160; }  // slope: canvas 480 x 512, origin (240, 310); shadow 400 x 320, origin (140, 160); with the drill at rest
  if (part == MOTION) { W = 48; Hh = 112; ox = 24; oy = 160; phases = PHASES; }
  // load, belt: one bin or conveyor (the one in front), for 128 directions of the full circle. Grey + alpha, phases stacked.
  // load: LEVELS canvases for all chunks, then the same for the second ore only
  if (mode == "mask") {  // for check_pour.py: one byte per pixel, same canvas as load
    part = MASK;
    for (int j : fr) {
      View w(j * 2); float cx = 125 * w.st * w.s, cy = (-125 * w.st * w.c - 128) * K;
      vector<unsigned char> b(140 * 150);
      for (int y = 0; y < 150; y++) for (int x = 0; x < 140; x++) b[y * 140 + x] = shade(w, cx + x - 69.5f, cy + y - 74.5f).r;
      save(out, j, "mask", b);
    }
    return 0;
  }
  // ramp-load, ramp-belt: the ore on ramps around RAMP_U, RAMP_Z of the model (the same numbers are in pack_ramp.py), canvas 180 x 220.
  // 160 pictures: the end at u > 0 for all 80 slopes, then the other end. load: 8 levels stacked. belt: one phase, the wagon never mines on a ramp
  if (ramp) {
    part = mode == "ramp-load" ? LOAD : BELT;
    const float RAMP_U = part == LOAD ? 125 : 80, RAMP_Z = 128;
    const int N = part == LOAD ? 8 : 1, w0 = 180, h0 = 220;
    atomic<int> nx{0}; vector<thread> ts;
    for (int k = 0; k < th; k++) ts.emplace_back([&] {
      for (int j; (j = nx++) < (int)fr.size();) {
        View w(fr[j] % 80); side = fr[j] < 80 ? 1 : -1;
        float cx, cy; w.screen(fr[j] < 80 ? RAMP_U : -RAMP_U, RAMP_Z, cx, cy); cx = roundf(cx); cy = roundf(cy);
        vector<unsigned char> b(w0 * h0 * N * 4);
        for (int f = 0; f < N; f++) {
          load01 = part == LOAD ? (f + .35f) / (N - .65f) : 0;
          for (int y = 0; y < h0; y++) for (int x = 0; x < w0; x++) {
            RGBA s{0, 0, 0, 0}; float n = 0, n2 = 0, s2 = 0; int cnt = 0;
            for (int k = 0; k < ss * ss; k++) {
              if (ss == 3 && k == 4 && !n) break;  // corners first: skip the rest where nothing is there
              static const int order[9] = {0, 2, 6, 8, 1, 3, 4, 5, 7};
              int q = ss == 3 ? order[k] : k; cnt++;
              RGBA c = shade(w, cx + x - w0 / 2 + (q % ss + .5f) / ss, cy + y - h0 / 2 + (q / ss + .5f) / ss);
              if (c.a <= 0) continue;
              s.r += c.r; s.g += c.g; s.b += c.b; n++; if (c.g > 0) { s2 += c.r; n2++; }
            }
            unsigned char* o = &b[((f * h0 + y) * w0 + x) * 4];
            if (!n) continue;
            o[0] = 255 * cl(s.r / n); o[1] = 255 * n / cnt;
            if (n2) { o[2] = 255 * cl(s2 / n2); o[3] = 255 * n2 / cnt; }
          }
        }
        save(out, fr[j], mode.c_str(), b);
      }
    });
    for (auto& t : ts) t.join();
    return 0;
  }
  if (mode == "load" || mode == "belt") {
    part = mode == "load" ? LOAD : BELT;
    const int LEVELS = 8, N = part == LOAD ? LEVELS : 8, w0 = 140, h0 = 150;
    atomic<int> nx{0}; vector<thread> ts;
    for (int k = 0; k < th; k++) ts.emplace_back([&] {
      for (int j; (j = nx++) < (int)fr.size();) {
        View w(fr[j] * 2);
        float cu = part == LOAD ? 125 : 80, cz = 128, cx = cu * w.st * w.s, cy = (-cu * w.st * w.c - cz) * K;
        vector<unsigned char> b(w0 * h0 * N * 4);
        for (int f = 0; f < N; f++) {
          if (part == LOAD) load01 = (f + .35f) / (N - .65f); else belt = (float)f / N;
          for (int y = 0; y < h0; y++) for (int x = 0; x < w0; x++) {
            float s = 0, n = 0, s2 = 0, n2 = 0;
            for (int k = 0; k < ss * ss; k++) {
              if (ss == 3 && k == 4 && !n) break;  // corners first: skip the rest where nothing is there
              static const int order[9] = {0, 2, 6, 8, 1, 3, 4, 5, 7};
              int q = ss == 3 ? order[k] : k;
              RGBA c = shade(w, cx + x - w0 / 2 + (q % ss + .5f) / ss, cy + y - h0 / 2 + (q / ss + .5f) / ss);
              if (c.a <= 0) continue;
              s += c.r; n++; if (c.g > 0) { s2 += c.r; n2++; }
            }
            unsigned char* o = &b[((f * h0 + y) * w0 + x) * 4];
            if (n) { o[0] = 255 * cl(s / n); o[1] = 255 * n / (ss * ss); }
            if (n2) { o[2] = 255 * cl(s2 / n2); o[3] = 255 * n2 / (ss * ss); }
          }
        }
        save(out, fr[j], mode.c_str(), b);
      }
    });
    for (auto& t : ts) t.join();
    return 0;
  }
  atomic<int> next{0}; vector<thread> pool;
  for (int k = 0; k < th; k++) pool.emplace_back([&] {
    if (sloped) load01 = 0;  // the ore is drawn by script, with the pictures of ramp-load and ramp-belt
    for (int j; (j = next++) < (int)fr.size();) {
      View w(fr[j]);
      vector<unsigned char> b(W * Hh * phases * 4);
      if (mode != "shadow") for (int y = 0; y < Hh * phases; y++) for (int x = 0; x < W; x++) {
        turn = 3.14159265f * (y / Hh) / phases;  // the double screw looks the same after half a turn
        RGBA s{0, 0, 0, 0};
        int cnt = 0;
        for (int k = 0; k < ss * ss; k++) {
          if (ss == 3 && k == 4 && s.a < 1e-3f) break;  // corners first: skip the rest where nothing is there
          static const int order[9] = {0, 2, 6, 8, 1, 3, 4, 5, 7};
          int a = ss == 3 ? order[k] : k; cnt++;
          RGBA q = shade(w, (x + (a % ss + .5f) / ss) / zoom - ox, (y % Hh + (a / ss + .5f) / ss) / zoom - oy);
          s.r += q.r * q.a; s.g += q.g * q.a; s.b += q.b * q.a; s.a += q.a;
        }
        if (s.a <= 0) continue;
        unsigned char* o = &b[(y * W + x) * 4];
        o[0] = 255 * cl(s.r / s.a); o[1] = 255 * cl(s.g / s.a); o[2] = 255 * cl(s.b / s.a); o[3] = 255 * s.a / cnt;
      }
      if (mode != "shadow") save(out, fr[j], part == MOTION ? "motion" : "rgba", b);
      if (part == MOTION || iconOnly) continue;
      vector<unsigned char> g(sW * sH);
      for (int y = 0; y < sH; y++) for (int x = 0; x < sW; x++) {
        float s = 0;
        for (int a = 0; a < 4; a++) s += ground(w, (x + a % 2 * .5f + .25f - 140) * 2, (y + a / 2 * .5f + .25f - sy0) * 2);
        g[y * sW + x] = 255 * s / 4;
      }
      save(out, fr[j], "shadow", g);
    }
  });
  for (auto& t : pool) t.join();
}
