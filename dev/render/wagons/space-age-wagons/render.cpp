// Renders the machines of the wagons with Space Age buildings, which sit on a vanilla cargo wagon, seen by Factorio's train camera.
// Usage: render <wagon> <outdir> <samples per axis> <threads> <frame,frame,...|all> <body|whole|icon|slope|a name in the wagon's parts>
//        render <wagon> parts   lists the moving parts, for the packers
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

enum { NONE, WAGON, STEEL, YELLOW, METAL, CYAN, ORE, BLACK, RED, LAMP, COAL, BRICK, FIRE, WHITE, COPPER, GREEN, GLASS, CRATE, LASER, SAND, PURPLE, GLOW, CREAM, BLADE, GAUGE, OLIVE, DRUMS, WIRE, PLAIN, RUSTY, BLUE, HAZARD, STEELY, CIRCUIT,
  TEAL, LILAC, EMBLUE, FLESH, GOO, SLUDGE, BRASS, PINK, ICE, CYANGLASS, PLANTS, HOTPLATE, HOTPIPE, MOLTEN, FUSION, VIOLET, SOOT,
  WIREHOT, COIL, GREENWIRE, REDPAINT, HAZARDY, LAMPGLASS, LEAF, PIPED, REDHOSE, CHROME, SCREEN, SIGNAL, HOTGLASS, MOVING = 64 };  // MOVING is added to the material of animated parts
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

static bool iconOnly = false;    // only the centre machine, without the wagon
enum { BODY, P1, P2, P3, LIGHTS, WHOLE };  // body without the moving parts, one of the parts, light on the wagon, everything
static thread_local int part = WHOLE;
static thread_local int phase;   // picture of the moving part
static thread_local bool hotOnly = false;  // leave out all that does not glow by itself
static thread_local int sheet;   // number of the part in the wagon's list, for light
static thread_local float from = -1e9f, to = 1e9f;  // on ramps only this stretch of the wagon, along u, so that a part does not show the next one

// Sheets of the moving parts: canvas, number of pictures, the point in its middle.
// full = 128 directions of the full turn, for a part of the front end
// SOLID  part number `part` of the model
// HOT    only the molten metal of such a part, which also glows at night
// SHINE  light on a moving part and what is around it: as LIGHT, but with the part in its place in every picture
// LIGHT  light on what the picture shows, from the wagon's light()
// AIR    lightning or a flame: light in the air, from the wagon's air()
// lower  how many pixels lower its point is on ramps, see LOWER in pack_ramp.py
enum { SOLID, HOT, SHINE, LIGHT, AIR };
struct Part { const char* name; int kind, part, w, h, n; V at; bool full; int lower; };
static float ceiling = 222;       // nothing of the wagon is higher
struct Bolt { V a, b; float strength; };
struct Wagon {
  const char* name; H (*model)(V);
  V (*resting)(V);                     // where the point of a moving part is while the part rests, for the texture
  V (*light)(V, int);                  // light at a point of the model with this material
  void (*bolts)(vector<Bolt>&);        // lightning in this phase, or null
  V boltColor; V flame;                // foot of a flame, z = 0 without one
  vector<Part> parts;
  float top = 0;                       // of a wagon that is higher than the others
};
#include "scenes.h"
static const Wagon* wagon = 0;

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
  // Where a point on the middle line of the model is in the picture, seen from the wagon's origin. In whole pixels
  void screen(float mu, float mz, float& x, float& y) const {
    float u = mu * st * pc - (mz - 3) * ps, z = 3 + mu * st * ps + (mz - 3) * pc;
    x = roundf(u * s); y = roundf((-u * c - z) * .70710678f + dy);
  }
  // Any point, not rounded
  void project(V m, float& x, float& y) const {
    float u = m.x * st * pc - (m.z - 3) * ps, z = 3 + m.x * st * ps + (m.z - 3) * pc;
    x = u * s + m.y * c; y = (m.y * s - u * c - z) * .70710678f + dy;
  }
  // A direction given for level track, turned with the wagon
  V tilt(V d) const {
    float u = d.x * s - d.y * c, v = d.x * c + d.y * s, r = u * pc - d.z * ps;
    return {r * s + v * c, v * s - r * c, u * ps + d.z * pc};
  }
  float top() const { return sloped ? ceiling + 108 : ceiling; }
  float bottom() const { return sloped ? -120 : 0; }
};
static H mapAll(const View& w, V p) { V m = w.model(p); H h = wagon->model(m); if (!iconOnly) h.add(wagonBody(m), WAGON); return h; }
// Everything is there for shadows, whichever part is in the picture
struct Whole { int was = part; Whole() { part = WHOLE; } ~Whole() { part = was; } };
static const float K = .70710678f;
struct RGBA { float r, g, b, a; };

static float shadowRay(const View& w, V p, V l, float k, float tmax, bool body) {
  Whole all; float res = 1, t = 2.5f;
  for (int i = 0; i < 48 && t < tmax; i++) {
    V q = p + l * t;
    if (q.z > w.top()) break;
    float d = body ? mapAll(w, q).d : wagon->model(w.model(q)).d;
    res = min(res, k * d / t);
    if (res < .01f) return 0;
    t += cl(d, 1.2f, 25);
  }
  return cl(res);
}
// Box of the model around a moving part in all its pictures, so that rays far from it are left out
struct Around { V lo{1e9f, 1e9f, 1e9f}, hi{-1e9f, -1e9f, -1e9f}; };
static Around findPart(const Part& P) {
  Around r; const float step = 3; part = P.part;
  for (phase = 0; phase < P.n; phase++)
    for (float z = 60; z < 225; z += step) for (float y = -75; y < 75; y += step) for (float x = P.full ? 0 : -100; x < 212; x += step) {
      H h = wagon->model({x, y, z}); if (!(h.m & MOVING) || h.d > 3) continue;
      r.lo = {min(r.lo.x, x), min(r.lo.y, y), min(r.lo.z, z)}; r.hi = {max(r.hi.x, x), max(r.hi.y, y), max(r.hi.z, z)};
    }
  const V pad{4, 4, 4}; r.lo = r.lo - pad; r.hi = r.hi + pad; return r;
}
static const Around* box_ = 0;
// How far along the ray the box ends, below 0 when it is missed
static float leaves(const View& w, V o, V d) {
  V a = w.model(o), b = w.model(o + d * 100) - a; float in = 0, out = 1e9f;
  for (int side = 0; side < 2; side++) {         // the box, and for a part of one end the same at the other end
    V q = side ? V{-a.x, -a.y, a.z} : a, e = side ? V{-b.x, -b.y, b.z} : b; in = 0; out = 1e9f;
    const float o3[] = {q.x, q.y, q.z}, d3[] = {e.x, e.y, e.z}, lo[] = {box_->lo.x, box_->lo.y, box_->lo.z}, hi[] = {box_->hi.x, box_->hi.y, box_->hi.z};
    for (int i = 0; i < 3; i++) {
      if (fabsf(d3[i]) < 1e-4f) { if (o3[i] < lo[i] || o3[i] > hi[i]) out = -1; continue; }
      float s = (lo[i] - o3[i]) / d3[i], t = (hi[i] - o3[i]) / d3[i]; in = max(in, min(s, t)); out = min(out, max(s, t));
    }
    if (out >= in) return out * 100;
  }
  return -1;
}
static RGBA shade(const View& w, float sx, float sy) {
  sy -= w.dy;
  V o{sx, sy / K + w.top(), w.top()}, d{0, -K, -K}, p = o;
  float end = 1e9f; if (box_ && (end = leaves(w, o, d)) < 0) return {0, 0, 0, 0};
  float t = 0; H h{0, NONE}; bool hit = false;
  for (int i = 0; i < 160; i++) {
    p = o + d * t;
    if (p.z < w.bottom() || t > end) break;
    h = mapAll(w, p);
    if (h.d < .12f) { hit = true; break; }
    t += h.d * .9f;
  }
  if (!hit) return {0, 0, 0, 0};
  bool moving = h.m & MOVING;
  h.m &= MOVING - 1;
  if (part != BODY && part != WHOLE && (!moving || w.model(p).x < from || w.model(p).x > to)) return {0, 0, 0, 0};
  if (hotOnly && h.m != MOLTEN) return {0, 0, 0, 0};
  const float e = .35f;
  auto D = [&](V q) { return mapAll(w, q).d; };
  V n = norm({D(p + V{e, 0, 0}) - D(p - V{e, 0, 0}), D(p + V{0, e, 0}) - D(p - V{0, e, 0}), D(p + V{0, 0, e}) - D(p - V{0, 0, e})});
  const V L = norm({-.62f, .22f, .78f});
  float sh = shadowRay(w, p + n * .6f, L, 9, 160, h.m != WAGON), ao, k = 1, acc = 0;
  for (int i = 1; i <= 4; i++) {
    float r = i * 3.2f, dd = h.m == WAGON ? wagon->model(w.model(p + n * r)).d : D(p + n * r);
    acc += max(0.f, r - dd) / r * k; k *= .72f;
  }
  ao = cl(1 - acc * .42f);
  if (h.m == WAGON) return {0, 0, 0, cl((1 - (.38f + .62f * sh) * (.3f + .7f * ao)) * .9f) * sstep(52, 66, w.model(p).z) * (1 - sstep(176, 190, fabsf(w.model(p).x)))};

  V m = w.model(p);
  V in = w.model(p + d * 11);      // behind glass
  if (moving) m = wagon->resting(m), in = wagon->resting(in);  // the texture moves with the part
  float grime = fbm(m * .09f), fine = fbm(m * .55f), tiny = noise(m * 1.3f);
  float edge = cl((D(p - n * 1.8f) + 1.8f) / 1.4f);  // > 0 close to outer edges
  V alb, bare{.40f, .38f, .36f}; V glow{0, 0, 0}; float spec = .3f, gloss = 24, metal = 0;
  switch (h.m) {
    case STEEL: alb = mix({.040f, .036f, .034f}, {.105f, .088f, .074f}, fine); spec = .5f; metal = .5f; bare = {.27f, .25f, .23f}; break;
    case YELLOW: alb = mix({.74f, .34f, .018f}, {.46f, .19f, .014f}, grime); spec = .28f; break;
    case METAL: alb = mix({.17f, .165f, .16f}, {.36f, .34f, .32f}, fine); spec = .9f; gloss = 34; metal = .8f; bare = {.7f, .68f, .65f}; break;
    case CYAN: alb = mix({.03f, .25f, .32f}, {.02f, .14f, .19f}, grime); break;
    case ORE: alb = mix({.035f, .065f, .095f}, {.15f, .22f, .28f}, fine); spec = .3f; gloss = 10; bare = {.26f, .33f, .38f}; break;
    case RED: alb = {.42f, .075f, .03f}; spec = .4f; break;
    case COAL: alb = mix({.012f, .012f, .013f}, {.028f, .028f, .031f}, fine); spec = .22f; gloss = 9; bare = {.045f, .045f, .05f}; break;
    case BRICK: {
      float bz = m.z / 5.5f, row = floorf(bz), bu = (fabsf(w.model(n).y) > fabsf(w.model(n).x) ? m.x : m.y) / 11 + .5f * (((int)row) & 1);
      alb = mix({.23f, .155f, .10f}, {.36f, .27f, .19f}, hash3(floorf(bu), row, 5));
      if (bz - row < .16f || bu - floorf(bu) < .09f) alb = alb * .35f;
      bare = alb; spec = .06f; break;
    }
    case WHITE: alb = mix({.58f, .57f, .54f}, {.36f, .34f, .31f}, grime); spec = .25f; bare = {.22f, .20f, .18f}; break;
    case COPPER: alb = mix({.20f, .085f, .04f}, {.10f, .042f, .024f}, grime); spec = .6f; metal = .8f; bare = {.50f, .25f, .14f}; break;
    case GREEN: alb = mix({.115f, .20f, .022f}, {.05f, .075f, .018f}, sstep(.3f, .65f, fbm(m * .13f))); alb = mix(alb, {.10f, .06f, .04f}, sstep(.52f, .66f, fbm(m * .19f + V{3, 8, 2})) * .8f); bare = {.24f, .20f, .17f}; break;
    case CRATE: alb = mix({.30f, .18f, .08f}, {.17f, .10f, .045f}, fine); spec = .05f; if (fabsf(m.x / 7 - roundf(m.x / 7)) < .09f) alb = alb * .4f; bare = alb * 1.3f; break;
    case SAND: alb = mix({.33f, .26f, .15f}, {.22f, .17f, .10f}, fine); spec = .03f; bare = alb; break;
    case PURPLE: alb = mix({.26f, .06f, .36f}, {.14f, .03f, .21f}, grime); break;
    case GLASS: alb = {.05f, .14f, .03f}; spec = 1.6f; gloss = 60; bare = alb; glow = {.02f, .08f, .01f}; break;
    case GLOW: alb = {.075f, .032f, .010f}; spec = 1.2f; gloss = 50; bare = alb; break;  // dark glass, lit by the glow sheet
    case OLIVE: alb = mix({.20f, .19f, .10f}, {.10f, .092f, .05f}, grime); spec = .3f; bare = {.30f, .28f, .24f}; break;
    case DRUMS: alb = mix({.52f, .54f, .44f}, {.33f, .35f, .27f}, grime) * (.55f + .45f * sstep(124, 142, m.z)); spec = .35f; bare = {.62f, .62f, .56f}; break;
    case WIRE: alb = mix({.60f, .43f, .23f}, {.34f, .23f, .11f}, fine); spec = .25f; bare = alb; break;
    case PLAIN: alb = {.62f, .62f, .62f}; spec = .3f; bare = {.75f, .75f, .75f}; break;
    case RUSTY: alb = mix({.20f, .10f, .058f}, {.085f, .05f, .036f}, grime); spec = .4f; metal = .4f; bare = {.44f, .33f, .26f}; break;
    case CIRCUIT: alb = {.06f, .34f, .07f}; spec = .4f; bare = {.5f, .45f, .2f}; break;
    case BLUE: alb = {.05f, .09f, .42f}; spec = .4f; bare = alb; break;
    case HAZARD: { float k = (m.x + m.y + m.z) / 13; alb = k - floorf(k) < .5f ? V{.40f, .37f, .34f} : V{.36f, .07f, .04f}; alb = mix(alb, {.12f, .08f, .06f}, sstep(.45f, .7f, grime)); spec = .25f; bare = {.25f, .2f, .17f}; break; }
    case STEELY: alb = mix({.17f, .155f, .145f}, {.085f, .068f, .06f}, sstep(.3f, .7f, fbm(m * .15f))); alb = mix(alb, {.17f, .075f, .035f}, sstep(.46f, .64f, fbm(m * .2f + V{9, 2, 5})) * .85f); spec = .6f; metal = .6f; bare = {.50f, .47f, .44f}; break;
    case BLADE: alb = mix({.045f, .055f, .055f}, {.10f, .115f, .11f}, fine); spec = .7f; gloss = 30; metal = .5f; bare = {.42f, .42f, .38f}; break;
    case CREAM: alb = mix({.52f, .33f, .12f}, {.27f, .15f, .055f}, grime); spec = .3f; bare = {.22f, .19f, .15f}; break;
    case FIRE: alb = {.3f, .08f, .02f}; bare = alb; glow = V{2.4f, .50f, .035f} * (.35f + 1.1f * fine); break;
    case LASER: alb = {.3f, .03f, .02f}; bare = alb; glow = {1.6f, .16f, .08f}; break;
    case TEAL: alb = mix({.055f, .235f, .20f}, {.03f, .12f, .11f}, grime); alb = mix(alb, {.33f, .36f, .31f}, sstep(.55f, .68f, fbm(m * .17f + V{2, 8, 5})) * .5f); spec = .4f; bare = {.38f, .36f, .31f}; break;
    case LILAC: {
      float bz = m.z / 9, row = floorf(bz), an = atan2f(m.y, m.x - 84 * roundf(m.x / 84)) * 2.1f + .5f * (((int)row) & 1);
      alb = mix({.17f, .125f, .175f}, {.27f, .20f, .27f}, hash3(floorf(an), row, 5)); alb = mix(alb, {.07f, .055f, .06f}, sstep(.5f, .72f, grime));
      if (bz - row < .11f || an - floorf(an) < .06f) alb = alb * .35f;
      bare = {.36f, .30f, .34f}; spec = .2f; break;
    }
    case EMBLUE: alb = mix({.035f, .115f, .33f}, {.024f, .055f, .15f}, sstep(.3f, .68f, grime)); alb = mix(alb, {.10f, .065f, .045f}, sstep(.55f, .7f, fbm(m * .2f + V{7, 1, 9})) * .7f); spec = .45f; bare = {.38f, .40f, .44f}; break;
    case FUSION: alb = mix({.075f, .14f, .235f}, {.15f, .085f, .18f}, sstep(.44f, .68f, fbm(m * .11f + V{4, 4, 1}))); alb = mix(alb, {.11f, .075f, .06f}, sstep(.52f, .68f, fbm(m * .23f + V{1, 6, 2})) * .7f); spec = .45f; metal = .3f; bare = {.40f, .39f, .42f}; break;
    case FLESH: alb = mix({.56f, .27f, .24f}, {.36f, .13f, .15f}, sstep(.35f, .6f, fbm(m * .10f + V{5, 1, 3}))); alb = mix(alb, {.62f, .45f, .33f}, sstep(.55f, .65f, fbm(m * .16f + V{1, 7, 3})) * .7f); spec = .8f; gloss = 40; bare = alb; break;
    case GOO: { float f = fbm(in * .10f); alb = mix({.06f, .125f, .010f}, {.20f, .27f, .03f}, sstep(.36f, .66f, f)); alb = alb * (.65f + .5f * sstep(120, 180, m.z)); spec = 1.1f; gloss = 90; bare = alb; glow = alb * .12f; break; }
    case SLUDGE: alb = mix({.07f, .10f, .012f}, {.22f, .27f, .03f}, sstep(.35f, .65f, fbm(m * .22f))); spec = 1.1f; gloss = 30; bare = alb; break;
    case PLANTS: {
      float f = noise(in * .17f), g = noise(in * .42f + V{3, 3, 3}); V leaf = mix({.02f, .10f, .012f}, {.12f, .32f, .045f}, sstep(.25f, .75f, f * .5f + g * .5f));
      alb = mix(leaf, {.26f, .44f, .12f}, sstep(.66f, .8f, g) * .8f); spec = 1.1f; gloss = 90; bare = alb; glow = alb * .15f; break;
    }
    case BRASS: alb = mix({.30f, .185f, .06f}, {.13f, .08f, .035f}, sstep(.3f, .65f, grime)); spec = .7f; metal = .7f; bare = {.62f, .45f, .22f}; break;
    case PINK: alb = {.085f, .012f, .05f}; spec = 1.3f; gloss = 50; bare = alb; break;
    case VIOLET: alb = {.20f, .02f, .30f}; spec = 1.6f; gloss = 60; bare = alb; glow = V{.30f, .02f, .50f} * (.5f + .9f * noise(in * .3f)); break;
    case ICE: alb = mix({.012f, .035f, .13f}, {.04f, .10f, .26f}, fbm(in * .15f)); spec = 1.6f; gloss = 60; bare = alb; break;
    case CYANGLASS: alb = {.03f, .11f, .125f}; spec = 1.4f; gloss = 50; bare = alb; break;
    case HOTPLATE: alb = mix({.27f, .085f, .018f}, {.09f, .035f, .02f}, sstep(.3f, .65f, fbm(m * .11f))); spec = .3f; bare = {.34f, .16f, .07f}; break;
    case HOTPIPE: alb = mix({.22f, .085f, .025f}, {.12f, .05f, .02f}, fine); spec = .5f; metal = .4f; bare = {.40f, .18f, .08f}; break;
    case MOLTEN: { float f = sstep(.3f, .72f, fbm(m * .16f)); alb = {.3f, .08f, .02f}; bare = alb; glow = mix({1.5f, .24f, .015f}, {3.0f, 1.15f, .12f}, f); break; }
    case WIREHOT: alb = mix({.52f, .17f, .03f}, {.30f, .09f, .02f}, fine); spec = .8f; metal = .5f; bare = {.7f, .36f, .14f}; break;
    case COIL: alb = mix({.09f, .22f, .50f}, {.05f, .12f, .30f}, grime); spec = .9f; gloss = 40; bare = {.40f, .52f, .68f}; break;
    case GREENWIRE: alb = {.05f, .33f, .05f}; spec = .4f; bare = alb; break;
    case REDPAINT: alb = mix({.40f, .045f, .028f}, {.19f, .032f, .024f}, sstep(.3f, .68f, grime)); alb = mix(alb, {.12f, .07f, .05f}, sstep(.54f, .68f, fbm(m * .21f + V{2, 9, 9})) * .7f); spec = .4f; bare = {.36f, .30f, .27f}; break;
    case HAZARDY: { float k = (m.x + m.y + m.z) / 13; alb = k - floorf(k) < .5f ? V{.50f, .30f, .03f} : V{.05f, .045f, .04f}; alb = mix(alb, {.12f, .08f, .06f}, sstep(.45f, .7f, grime)); spec = .25f; bare = {.25f, .2f, .17f}; break; }
    case LAMPGLASS: alb = {.45f, .36f, .20f}; spec = 1.2f; gloss = 50; bare = alb; break;
    case LEAF: alb = mix({.05f, .18f, .02f}, {.16f, .40f, .05f}, fine); spec = .2f; bare = alb; break;
    case PIPED: alb = mix({.26f, .17f, .30f}, {.14f, .10f, .18f}, grime); spec = .5f; metal = .3f; bare = {.44f, .40f, .44f}; break;
    case REDHOSE: alb = mix({.30f, .055f, .035f}, {.15f, .03f, .025f}, grime); spec = .4f; bare = {.38f, .18f, .13f}; break;
    case CHROME: alb = mix({.17f, .175f, .19f}, {.32f, .325f, .335f}, fine); spec = 1.3f; gloss = 45; bare = {.8f, .8f, .8f}; break;
    case SCREEN: alb = {.012f, .028f, .03f}; spec = 1.5f; gloss = 60; bare = alb; break;
    case HOTGLASS: alb = {.10f, .04f, .02f}; spec = 1.3f; gloss = 50; bare = alb; break;
    case SIGNAL: alb = {.09f, .07f, .05f}; spec = 1.2f; gloss = 50; bare = alb; break;
    case SOOT: alb = mix({.03f, .026f, .025f}, {.012f, .011f, .011f}, fine); spec = .1f; bare = {.06f, .05f, .045f}; break;
    case BLACK: alb = {.05f, .05f, .05f}; break;
    default: return {1, .95f, .75f, 1};  // lamp
  }
  alb = mix(alb, bare, sstep(.62f, .80f, edge * .55f + fine * .62f) * .85f);
  if (h.m == YELLOW || h.m == CYAN || h.m == GREEN || h.m == PURPLE || h.m == CREAM || h.m == TEAL || h.m == EMBLUE || h.m == FUSION || h.m == REDPAINT) {
    float rust = sstep(.54f, .68f, fbm(m * .27f + V{30, 5, 9}));
    alb = mix(alb, {.13f, .065f, .03f}, rust * (h.m == CREAM ? .45f : h.m == EMBLUE || h.m == FUSION || h.m == REDPAINT ? .55f : .75f)); spec *= 1 - rust * .7f;
  }
  alb = alb * ((.45f + .9f * grime) * (.78f + .44f * tiny));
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
  return {tone(lit.x), tone(lit.y), tone(lit.z), 1};
}
// Point of the model that the picture shows here, for light on it. k = its material, or NONE
static V seen(const View& w, float sx, float sy, int& k) {
  sy -= w.dy; k = NONE;
  V o{sx, sy / K + w.top(), w.top()}, d{0, -K, -K}; float t = 0;
  if (box_ && leaves(w, o, d) < 0) return {0, 0, 0};
  for (int i = 0; i < 160; i++) {
    V p = o + d * t; if (p.z < w.bottom()) break;
    H h = mapAll(w, p);
    if (h.d >= .12f) { t += h.d * .9f; continue; }
    if (w.model(p).x < from || w.model(p).x > to) break;
    k = h.m & (MOVING - 1); return w.model(p);
  }
  return {0, 0, 0};
}
// Light in the air at a point of the screen: lightning, given as lines on the screen, or a flame
struct Line { float ax, ay, bx, by, s; };
static V inAir(const vector<Line>& lines, const View& w, float x, float y, float side) {
  if (wagon->flame.z > 0) {
    float fx, fy; w.project({wagon->flame.x * side, wagon->flame.y * side, wagon->flame.z}, fx, fy); x -= fx; y = fy - y;   // y = up from the foot
    float turn = 6.2831853f * phase / 12, c = cosf(turn), s = sinf(turn);
    float h = y / 42, sway = 5 * h * (noise({y * .10f - 3 * c, 3 * s + 7, 1}) * 2 - 1);
    float wide = 7.5f * sqrtf(cl(h + .12f)) * (1 - cl(h * (.95f + .25f * c))), d = fabsf(x - sway) - wide;
    float f = h < -.1f ? 0 : (1 - sstep(-3.5f, 1.2f, d)) * (1 - sstep(.7f, .95f, h)), hot = 1 - sstep(-5.5f, -1, d);
    return V{1, .42f, .06f} * f + V{0, .42f, .30f} * (hot * f * (1 - h)) + V{1, .40f, .08f} * (.22f * expf(-max(hypotf(x, y - 11) - 7, 0.f) / 7));
  }
  float core = 0, halo = 0;
  for (auto& l : lines) {
    float dx = l.bx - l.ax, dy = l.by - l.ay, px = x - l.ax, py = y - l.ay, t = cl((px * dx + py * dy) / (dx * dx + dy * dy + 1e-6f));
    float d = hypotf(px - dx * t, py - dy * t);
    core = max(core, l.s * (1 - sstep(.7f, 1.9f, d))); halo = max(halo, l.s * .62f * expf(-d / 3.2f));
  }
  return wagon->boltColor * halo + V{.95f, 1, 1} * core;
}
// Shadow on the ground: light from the west. The slope is measured from the vanilla wagon, so both shadows match
static float ground(const View& w, float sx, float sy) {
  float gy = (sy / K + w.pt * sx * w.s) / (1 + w.pt * w.c); Whole all;  // on a ramp the ground is as steep as the wagon
  V p{sx, gy, w.pt * (sx * w.s - gy * w.c)}, l = w.tilt(norm({-1, 0, 2})); float t = 0;
  for (int i = 0; i < 90; i++) {
    V q = p + l * t;
    if (w.model(q).z > ceiling) return 0;
    float d = wagon->model(w.model(q)).d;
    if (d < .5f) return 1;
    t += max(d, .8f);
  }
  return 0;
}

static void save(const string& dir, int f, const char* ext, const vector<unsigned char>& b) {
  char n[32]; snprintf(n, 32, "/%03d.%s", f, ext);
  FILE* o = fopen((dir + n).c_str(), "wb"); fwrite(b.data(), 1, b.size(), o); fclose(o);
}
#define FROST_SCENE(m) wagon->model(m)
#define FROST_REST(m) wagon->resting(m)
#define FROST_POSE part = WHOLE, phase = 0
#define FROST_DEAD(k) ((k) == MOLTEN || (k) == FIRE)
#include "../../frost.h"
int main(int c, char** v) {
  if (c == 3 && !strcmp(v[2], "parts")) {
    for (auto& w : WAGONS) if (w.name == string(v[1])) for (auto& p : w.parts) printf("%s %d %d %d %g %g %d %d %d\n", p.name, p.w, p.h, p.n, p.at.x, p.at.z, p.full, p.lower, p.kind == SOLID ? 0 : p.kind == HOT ? 2 : 1);
    return 0;
  }
  if (c < 7) return 1;
  string out = v[2]; int ss = atoi(v[3]), th = atoi(v[4]); string mode = v[6];
  vector<int> fr;
  if (!strcmp(v[5], "all")) for (int i = 0; i < 128; i++) fr.push_back(i);
  else for (char* t = strtok(v[5], ","); t; t = strtok(0, ",")) fr.push_back(atoi(t));
  // ramp-<mode>: the same for the 80 slopes, for pack_ramp.py. body goes into <outdir>/slope, in place of the mode slope, when the moving parts have own pictures
  const bool ramp = mode.rfind("ramp-", 0) == 0; const string pre = ramp && mode != "ramp-body" ? "ramp-" : ""; if (ramp) mode = mode.substr(5);
  sloped = mode == "slope" || ramp;
  for (auto& w : WAGONS) if (w.name == string(v[1])) wagon = &w;
  if (!wagon) { fprintf(stderr, "no model %s here, see dev/render/wagons\n", v[1]); return 2; }
  if (wagon->top) ceiling = wagon->top;
  bool ends = false; for (auto& q : wagon->parts) if (mode == q.name) ends = q.full;  // on ramps 160 pictures: the front end for all slopes, then the other one
  if (sloped && !strcmp(v[5], "all")) { fr.clear(); for (int i = 0; i < (ramp && ends ? 160 : 80); i++) fr.push_back(i); }  // ramps need nearly all: 23.5 degrees, because heights are not shortened on the screen
  // body: canvas 480 x 448, wagon origin at (240, 310), and a shadow of 400 x 224 at half resolution, origin at (140, 110)
  // On ramps the small canvases are 60 wider and 80 higher
  // the others: small canvases around a point of the wagon, one below the other for each picture, see Part. Light has its strength as alpha
  for (auto& P : wagon->parts) if (mode == P.name) {
    Around found; if (P.kind <= SHINE) { found = findPart(P); box_ = &found; }
    atomic<int> nx{0}; vector<thread> ts;
    for (int k = 0; k < th; k++) ts.emplace_back([&] {
      hotOnly = P.kind == HOT; part = P.part; sheet = &P - &wagon->parts[0];
      for (int j; (j = nx++) < (int)fr.size();) {
        const int W = P.w + (ramp ? 60 : 0), Hh = P.h + (ramp ? 80 : 0);
        View w(ramp ? fr[j] % 80 : P.full ? fr[j] * 2 : fr[j]);
        float cx = P.at.x * w.st * w.s, cy = (-P.at.x * w.st * w.c - P.at.z) * K;
        from = P.full ? 0 : -1e9f;  // the canvas can reach over the other end
        if (ramp) {
          const float end = fr[j] < 80 ? 1 : -1, near = 0;
          w.screen(end * P.at.x, P.at.z, cx, cy);
          from = P.full ? end > 0 ? near : -1e9f : near > 0 ? -near : -1e9f; to = P.full ? end > 0 ? 1e9f : -near : near > 0 ? near : 1e9f;
        }
        cx -= W / 2; cy -= Hh / 2;
        vector<unsigned char> b(W * Hh * P.n * 4);
        auto put = [&](int x, int y, V c, float al) {
          if (al <= 0) return;
          unsigned char* o = &b[((phase * Hh + y) * W + x) * 4];
          o[0] = 255 * cl(c.x / al); o[1] = 255 * cl(c.y / al); o[2] = 255 * cl(c.z / al); o[3] = 255 * cl(al / (ss * ss));
        };
        auto lit = [&](int x, int y, V c) { float al = max(c.x, max(c.y, c.z)); if (al >= .012f * ss * ss) put(x, y, c, al); };
        const float side = ramp && fr[j] >= 80 ? -1 : 1;
        vector<vector<Line>> air(P.n);
        if (P.kind == AIR && wagon->bolts) for (phase = 0; phase < P.n; phase++) {
          vector<Bolt> bolts; wagon->bolts(bolts);
          for (auto& q : bolts) { Line l; l.s = q.strength; w.project({q.a.x * side, q.a.y * side, q.a.z}, l.ax, l.ay); w.project({q.b.x * side, q.b.y * side, q.b.z}, l.bx, l.by); air[phase].push_back(l); }
        }
        for (int y = 0; y < Hh; y++) for (int x = 0; x < W; x++) {
          vector<V> at(ss * ss); vector<int> kind(ss * ss);
          auto X = [&](int q) { return cx + x + (q % ss + .5f) / ss; }; auto Y = [&](int q) { return cy + y + (q / ss + .5f) / ss; };
          if (P.kind == LIGHT) for (int q = 0; q < ss * ss; q++) at[q] = seen(w, X(q), Y(q), kind[q]);
          for (phase = 0; phase < P.n; phase++) {
            V c{0, 0, 0}; float al = 0;
            if (P.kind == SHINE) for (int q = 0; q < ss * ss; q++) at[q] = seen(w, X(q), Y(q), kind[q]);
            for (int k = 0; k < ss * ss; k++) {
              if (P.kind <= HOT && ss == 3 && k == 4 && al < 1e-3f) break;  // corners first
              static const int order[9] = {0, 2, 6, 8, 1, 3, 4, 5, 7};
              const int q = ss == 3 ? order[k] : k;
              if (P.kind == LIGHT || P.kind == SHINE) { if (kind[q]) c = c + wagon->light(at[q], kind[q]) * (kind[q] == WAGON ? .3f : 1); }
              else if (P.kind == AIR) c = c + inAir(air[phase], w, X(q), Y(q), side);
              else { RGBA s = shade(w, X(q), Y(q)); c = c + V{s.r, s.g, s.b} * s.a; al += s.a; }
            }
            if (P.kind <= HOT) put(x, y, c, al); else lit(x, y, c);
          }
        }
        save(out, fr[j], (pre + P.name).c_str(), b);
      }
    });
    for (auto& t : ts) t.join();
    return 0;
  }
  if (mode == "frost") return frosted(out, fr, ss, th);
  iconOnly = mode == "icon";
  float zoom = iconOnly ? 2 : 1;
  int W = 480 * zoom, Hh = 448 * zoom, ox = 240, oy = 310, phases = 1;
  int sW = 400, sH = 224, sy0 = 110;
  if (sloped) { Hh = 512; sH = 320; sy0 = 160; }  // slope: canvas 480 x 512, origin (240, 310); shadow 400 x 320, origin (140, 160); moving parts included
  atomic<int> next{0}; vector<thread> pool;
  for (int k = 0; k < th; k++) pool.emplace_back([&] {
    part = mode == "body" ? BODY : WHOLE;
    for (int j; (j = next++) < (int)fr.size();) {
      View w(fr[j]);
      vector<unsigned char> b(W * Hh * phases * 4);
      if (mode != "shadow") for (int y = 0; y < Hh * phases; y++) for (int x = 0; x < W; x++) {
        phase = 0;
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
      if (mode != "shadow") save(out, fr[j], "rgba", b);
      if (iconOnly) continue;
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
