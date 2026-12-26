// Frost for the vehicles of the game itself: locomotive, cargo, fluid and artillery wagon. Their models are not ours, so only a rough
// hull is rendered, and the packer keeps of the frost what lies on the sprite of the vehicle.
// Usage: render <vehicle> <outdir> <samples per axis> <threads> <frame,frame,...|all> <frost|ramp-frost>
// 128 directions for half a turn, 256 for a full one where the back differs from the front; ramps 80 and 160.
// Canvas 560 x 640, origin at (280, 360). Units: 64 = one tile. u = along the wagon, v = across it, z = up.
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

enum { NONE, WAGON, STEEL, YELLOW, METAL, CYAN, ORE, BLACK, RED, LAMP, COAL, BRICK, FIRE, WHITE, COPPER, GREEN, GLASS, CRATE, LASER, SAND, PURPLE, GLOW, ORE2, RUBBER, BARK, WOODCUT, CANMETAL, WINDOW, MOVING = 32 };  // MOVING is added to the material of animated parts
struct H { float d; int m; void add(float e, int k) { if (e < d) { d = e; m = k; } } };

// The vanilla wagon body, used only to hide what is behind it and to catch shadows
static bool fluid = false;
enum { LOCOMOTIVE, CARGO, FLUID, ARTILLERY };
static int kind = CARGO;
static const char* NAMES[] = {"locomotive", "cargo-wagon", "fluid-wagon", "artillery-wagon"};
static float hull(V p, float top, float roof, float wide, float half) {
  float u = fabsf(p.x), v = fabsf(p.y);
  return max(max((v - roof) * .866f + (p.z - top) * .5f, (u - half) * .92f + (p.z - top) * .39f), max(p.z - top, max(v - wide, u - half - 25)));
}
static float wagonBody(V p) {
  if (kind == FLUID) {  // three tanks in a frame
    float u = fabsf(p.x), t = hypotf(u - 128 * roundf(min(u / 128, 1.f)), p.y);
    return min(max(max(t - 57, p.z - 112), (t + p.z - 157) * .707f), max(max(u - 200, fabsf(p.y) - 56), p.z - 72));
  }
  if (kind == LOCOMOTIVE) return hull(p, 118, 34, 64, 196);
  if (kind == ARTILLERY) {  // the cannon stands at the rear and higher than the origin, see on_cannon in sketch.py. Here it is parked: pointing forward, with the barrel pulled in
    V g = p - V{-132.5f, 0, 107};
    return min(min(hull(p, 84, 46, 64, 187), max(max(hypotf(g.x, g.y) - 62, g.z - 75), max((hypotf(g.x, g.y) + g.z - 110) * .707f, -60 - g.z))), caps(g, {20, 0, 30}, {222, 0, 88}, 17));
  }
  return hull(p, 109, 30, 64, 187);
}
// Sloped pictures for ramps, numbered like the vanilla ones: 0-39 north and 40-79 east, each from 25 degrees up to 25 degrees down
static bool sloped = false;
static float slopeOf(int i) { i %= 40; return (i < 20 ? 25 - 1.25f * i : -1.25f * (i - 19)) * 3.14159265f / 180; }
struct View {
  float s, c, st, dy, ps, pc, pt;  // p*: sine, cosine and tangent of the slope
  explicit View(int i, int n = 128) {
    float t = 3.14159265f * i / n, a = 0;
    if (sloped) { t = i / 40 * 3.14159265f / 2; a = slopeOf(i); }
    s = sinf(t); c = cosf(t); ps = sinf(a); pc = cosf(a); pt = tanf(a);
    st = 1 + .245f * c * c;  // vanilla wagons are drawn longer when they point north; fitted to the vanilla sprites
    // The vanilla fluid wagon is drawn higher when it points north, its shadow is not. Measured from the lid of the middle tank
    dy = !fluid ? 0 : !sloped ? -9 * fabsf(c * c * c) : i / 40 % 2 == 0 ? cl(-9 + .3f * a * 57.2958f, -12, -5) : 0;  // for the cargo wagon this was -10 * |c|, which put the machine beside the middle of the roof on diagonal track
  }
  // The slope turns the wagon around a point 3 above the ground, measured from the vanilla sprites
  V model(V p) const {
    float u = p.x * s - p.y * c, z = p.z - 3;
    return {(u * pc + z * ps) / st, p.x * c + p.y * s, 3 + z * pc - u * ps};
  }
  // Where a point on the middle line of the model is in the picture, seen from the wagon's origin. In whole pixels
  void screen(float mu, float mz, float& x, float& y) const {
    float u = mu * st * pc - (mz - 3) * ps, z = 3 + mu * st * ps + (mz - 3) * pc;
    x = roundf(u * s); y = roundf((-u * c - z) * .70710678f + dy);
  }
  // A direction given for level track, turned with the wagon
  V tilt(V d) const {
    float u = d.x * s - d.y * c, v = d.x * c + d.y * s, r = u * pc - d.z * ps;
    return {r * s + v * c, v * s - r * c, u * ps + d.z * pc};
  }
  float top() const { return sloped ? 330 : 222; }
  float bottom() const { return sloped ? -120 : 0; }
};
static const float K = .70710678f;
struct RGBA { float r, g, b, a; };

static RGBA frostOn(const View& w, float sx, float sy) {
  sy -= w.dy;
  V o{sx, sy / K + w.top(), w.top()}, d{0, -K, -K}, p = o; float extra = 0; bool hit = false;
  for (; extra < 40 && !hit; extra += 9) {
    float t = 0;
    for (int i = 0; i < 160; i++) {
      p = o + d * t; if (p.z < w.bottom()) break;
      float e = wagonBody(w.model(p)) - extra; if (e < .12f) { hit = true; break; }
      t += e * .9f;
    }
  }
  if (!hit) return {0, 0, 0, 0};
  const float e = .8f;
  auto D = [&](V q) { return wagonBody(w.model(q)); };
  V n = norm({D(p + V{e, 0, 0}) - D(p - V{e, 0, 0}), D(p + V{0, e, 0}) - D(p - V{0, e, 0}), D(p + V{0, 0, e}) - D(p - V{0, 0, e})});
  const V L = norm({-.62f, .22f, .78f}), F = norm({.35f, .75f, .55f});
  V m = w.model(p), nm = w.model(p + n) - m;
  float big = fbm(m * .07f + V{11, 3, 7}), fine = fbm(m * .4f), tiny = noise(m * 1.6f), up = nm.z / len(nm);
  float snow = sstep(.53f, .68f, big * .75f + fine * .4f + .01f + .10f * sstep(.5f, .9f, up)) * .92f;
  float streak = noise({m.x * .33f, m.y * .33f, m.z * .035f}), ice = (1 - sstep(.35f, .7f, up)) * sstep(.56f, .70f, streak * .6f + big * .45f) * .75f;
  float rime = sstep(.5f, .8f, fine * .8f + big * .2f) * .35f, a = max(snow, max(rime, ice));
  V alb = mix({.16f, .27f, .37f}, {.74f, .83f, .90f}, cl(snow * (.1f + 1.5f * sstep(.3f, .75f, big * .5f + fine * .5f)) + rime * .55f + ice * .15f)) * (.8f + .3f * tiny);
  V lit = alb * (V{1.75f, 1.75f, 1.75f} * cl(dot(n, L)) + V{.36f, .42f, .50f} * cl(dot(n, F)) + V{.30f, .38f, .50f} * (.5f + .5f * n.z));
  auto tone = [](float x) { x = x * (1 + x * .12f) / (1 + x * .62f); return powf(cl(x), 1 / 2.2f); };
  return {tone(lit.x), tone(lit.y), tone(lit.z), cl(a)};
}
static void save(const string& dir, int f, const char* ext, const vector<unsigned char>& b) {
  char n[32]; snprintf(n, 32, "/%03d.%s", f, ext);
  FILE* o = fopen((dir + n).c_str(), "wb"); fwrite(b.data(), 1, b.size(), o); fclose(o);
}
int main(int c, char** v) {
  if (c < 7) return 1;
  string out = v[2]; int ss = atoi(v[3]), th = atoi(v[4]); sloped = !strcmp(v[6], "ramp-frost");
  kind = -1; for (int i = 0; i < 4; i++) if (!strcmp(v[1], NAMES[i])) kind = i;
  if (kind < 0) return 2;
  fluid = kind == FLUID;
  vector<int> fr; const int all = (sloped ? 80 : 128) * (kind == LOCOMOTIVE || kind == ARTILLERY ? 2 : 1);
  if (!strcmp(v[5], "all")) for (int i = 0; i < all; i++) fr.push_back(i);
  else for (char* t = strtok(v[5], ","); t; t = strtok(0, ",")) fr.push_back(atoi(t));
  const int W = 560, Hh = 640;
  atomic<int> next{0}; vector<thread> pool;
  for (int k = 0; k < th; k++) pool.emplace_back([&] {
    for (int j; (j = next++) < (int)fr.size();) {
      View w(fr[j]); vector<unsigned char> b(W * Hh * 4);
      for (int y = 0; y < Hh; y++) for (int x = 0; x < W; x++) {
        RGBA s{0, 0, 0, 0};
        for (int k = 0; k < ss * ss; k++) { RGBA q = frostOn(w, x + (k % ss + .5f) / ss - 280, y + (k / ss + .5f) / ss - 360); s.r += q.r * q.a; s.g += q.g * q.a; s.b += q.b * q.a; s.a += q.a; }
        if (s.a <= 0) continue;
        unsigned char* o = &b[(y * W + x) * 4];
        o[0] = 255 * cl(s.r / s.a); o[1] = 255 * cl(s.g / s.a); o[2] = 255 * cl(s.b / s.a); o[3] = 255 * s.a / (ss * ss);
      }
      save(out, fr[j], "under", b);
    }
  });
  for (auto& t : pool) t.join();
}
