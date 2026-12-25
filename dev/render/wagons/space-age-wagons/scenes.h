// The models. Included by render.cpp. One file for each wagon, and here what they share.
// a = mirrored in both axes, r = folded by a 180 degree turn at u = 0. Front must equal back.
struct Sides { V a, r; explicit Sides(V p) : a{fabsf(p.x), fabsf(p.y), p.z}, r(p.x < 0 ? V{-p.x, -p.y, p.z} : p) {} };
static V fold(V p) { return p.x < 0 ? V{-p.x, -p.y, p.z} : p; }
// Skips a group of parts when the point is far from its bounding box
static bool nearBox(H& h, V p, V c, V b) { float g = box(p, c, b, 0); if (g > 12) { h.add(g, STEEL); return false; } return true; }
static float ball(V p, V c, float r) { return len(p - c) - r; }
static float ring(V p, V c, float R, float r) { p = p - c; return hypotf(hypotf(p.x, p.y) - R, p.z) - r; }
static float cylx(V p, V c, float r, float l, float rd = 1) { return cylz({p.z, p.y, p.x}, {c.z, c.y, c.x}, r, l, rd); }  // along the wagon
static float cyly(V p, V c, float r, float l, float rd = 1) { return cylz({p.x, p.z, p.y}, {c.x, c.z, c.y}, r, l, rd); }  // across it
static V spin(V p, V c, float an) { V d = p - c; float s = sinf(an), k = cosf(an); return {c.x + d.x * k - d.y * s, c.y + d.x * s + d.y * k, p.z}; }
static V spiny(V p, V c, float an) { V d = p - c; float s = sinf(an), k = cosf(an); return {c.x + d.x * k - d.z * s, p.y, c.z + d.x * s + d.z * k}; }
// Hanging cable from a to b, drop = how far its middle is above them
static float cable(V p, V a, V b, float drop, float r) {
  V m = (a + b) * .5f + V{0, 0, drop}, q = (a + m) * .5f + V{0, 0, drop * .25f}, s = (b + m) * .5f + V{0, 0, drop * .25f};
  return min(min(caps(p, a, q, r), caps(p, q, m, r)), min(caps(p, m, s, r), caps(p, s, b, r)));
}
// Ribbed hose, straight or as a smooth curve from a over m to b
static float hose(V p, V a, V b, float r) {
  V d = b - a, q = p - a; float L = len(d), t = cl(dot(q, d) / (L * L)) * L;
  return (len(q - d * (t / L)) - r - .9f * cosf(t * 1.9f)) * .75f;
}
static float bend(V p, V a, V m, V b, float r, float rib = .9f) {
  const int N = 10; float best = 1e9f, at = 0, way = 0; V last = a;
  for (int i = 1; i <= N; i++) {
    float t = (float)i / N; V c = mix(mix(a, m, t), mix(m, b, t), t), d = c - last; float L = len(d), k = cl(dot(p - last, d) / (L * L));
    float e = len(p - last - d * k); if (e < best) { best = e; at = way + k * L; }
    way += L; last = c;
  }
  return (best - r - rib * cosf(at * 1.7f)) * (rib > 0 ? .75f : 1);
}
// Distance to the nearest of n lines around the axis z, in units of length
static float spokes(V d, int n, float turn = 0) { float st = 6.2831853f / n, an = atan2f(d.y, d.x) - turn; return fabsf(an - st * roundf(an / st)) * hypotf(d.x, d.y); }
// Turned to the nearest of n places around the axis z, the place itself is on the x axis
static V around(V d, int n, float turn = 0) { float st = 6.2831853f / n, an = atan2f(d.y, d.x) - turn, k = an - st * roundf(an / st), r = hypotf(d.x, d.y); return {r * cosf(k), r * sinf(k), d.z}; }
// The same for a wheel whose axis is across the wagon
static V upright(V d) { return {d.x, d.z, d.y}; }
// Is this part there. The light falls on the parts too, at rest
static bool has(int k) { return part == WHOLE || part == LIGHTS || part == k; }
static int moves(int k) { return has(k) ? MOVING : 0; }
static float turned(int k, float whole, int n) { return part == k ? whole * phase / n : 0; }
static float near0(float d, float r) { return expf(-max(d, 0.f) / r); }

// A fan with a rim, seen from above, that turns by one of its blades
static void fan(H& h, V d, float r, int blades, float an, int mv) {
  float ro = hypotf(d.x, d.y); if (ro > r + 8 || fabsf(d.z) > 14) { h.add(max(ro - r, fabsf(d.z) - 5), STEEL); return; }
  V q = around(d, blades, an);
  h.add(max(max(fabsf(q.z - q.y * .35f) - .8f, fabsf(q.y) - 1.3f - q.x * .20f), ro - r + 1.5f) * .7f, METAL + mv);
  h.add(cylz(d, {0, 0, 1}, r * .26f, 2.2f, 1), STEELY + mv);
}
static V fanRest(V m, V c, float an) { return spin(m, c, -an); }
static void fanHole(H& h, V d, float r, int rim) {
  float ro = hypotf(d.x, d.y);
  h.add(max(fabsf(ro - r - 1.2f) - 2, fabsf(d.z) - 3), rim);
  h.add(max(ro - r, fabsf(d.z + 4) - 1), SOOT);
}
// Vent with n black slots along x
static void vent(H& h, V p, V c, V half, int n) {
  V q = p - c; float st = 2 * half.x / n, k = q.x - st * (roundf(q.x / st - .5f) + .5f); k = fabsf(q.x) > half.x ? fabsf(q.x) - half.x + st * .5f : k;
  h.add(box({k, q.y, q.z}, {0, 0, 0}, {st * .27f, half.y, half.z}, .5f), BLACK);
}
// Steel deck on the roof with straps down the walls. trim = colour of its parts, wall = what hangs on the walls
enum { HOSES, PIPES, CELLS, BOXES };
static void deck(H& h, V a, V r, int trim, int wall, float slim = 0) {
  if (!nearBox(h, a, {86, 30, 92}, {92, 44, 26})) return;
  h.add(max(box(a, {0, 0, 110}, {174, 44 - slim, 3.5f}, 1.5f), (a.x + a.y - 204) * .7071f), STEEL);
  h.add(max(max(fabsf(a.y - 45 + slim) - 1.8f, a.x - 160), fabsf(a.z - 111) - 4.5f), trim);
  for (float u : {52.f, 150.f}) {
    h.add(beam(a, {u, 33, 112}, {u, 66, 56}, 2.6f, 6), STEEL);
    h.add(beam(a, {u, 50, 86}, {u, 60, 68}, 4, 4.5f), trim);
  }
  if (wall == HOSES) {
    h.add(hose(a, {56, 55, 88}, {144, 55, 88}, 4.4f), BRASS);
    h.add(hose(a, {0, 56, 84}, {48, 55, 88}, 4.4f), BRASS);
    h.add(box(a, {100, 54, 88}, {6, 6.5f, 7}, 2), METAL);
  } else if (wall == PIPES) {
    for (int i = 0; i < 2; i++) h.add(caps(a, {0, 52.f + i * 6, 95.f - i * 11}, {146, 52.f + i * 6, 95.f - i * 11}, 3.2f), i ? RUSTY : COPPER);
    float u = a.x - 38 * roundf(cl(a.x / 38, 0, 3)); h.add(box({u, a.y, a.z}, {0, 55, 90}, {2.4f, 6, 11}, 1.5f), METAL);
    h.add(cyly(a, {76, 61, 90}, 6.5f, 2, 1), RUSTY); h.add(caps(a, {76, 56, 90}, {76, 66, 90}, 1.6f), METAL);
  } else if (wall == CELLS) {
    float k = cl(roundf((a.x - 100) / 15), -2, 2); V c{a.x - 100 - 15 * k, a.y, a.z};
    h.add(cylx({c.x, a.y, a.z}, {0, 54, 88}, 7.2f, 6, 2), trim);
    h.add(caps(a, {60, 54, 88}, {142, 54, 88}, 3), METAL);
    h.add(cable(a, {28, 52, 92}, {62, 55, 90}, -8, 2), COPPER);
  } else {
    h.add(box(a, {100, 53, 89}, {26, 6, 10}, 2), trim);
    vent(h, a, {92, 59, 89}, {13, 1, 6}, 5);
    h.add(cyly(a, {116, 59, 90}, 5.5f, 1.6f, .8f), METAL); h.add(cyly(a, {116, 60.3f, 90}, 4, 1, .5f), CREAM);
    h.add(caps(a, {126, 54, 88}, {146, 54, 88}, 3), COPPER);
  }
  h.add(box(a, {0, 54, 90}, {20, 6, 11}, 2), trim);
  vent(h, a, {0, 60, 90}, {15, 1.2f, 7}, 5);
}
// Rivets on a circle
static float rivets(V d, float R, float z, int n) { V q = around(d, n); return len(V{q.x - R, q.y, d.z - z}) - 1.3f; }
static bool cutIcon(H& h, V a, float u) { if (iconOnly && a.x > u + 6) { h.add(a.x - u, METAL); return true; } return false; }
static H cut(H h, V a, float u) { if (iconOnly) h.d = max(h.d, a.x - u); return h; }
// Crooked line of lightning in pieces
static void crooked(vector<Bolt>& out, V a, V b, float rough, float strength, int seed, int deep = 4) {
  if (!deep) { out.push_back({a, b, strength}); return; }
  auto r = [&](int k) { return (hash3(seed, deep * 7 + k, 11) * 2 - 1) * rough; };
  V m = (a + b) * .5f + V{r(1), r(2), r(3)};
  crooked(out, a, m, rough * .55f, strength, seed * 2 + 1, deep - 1); crooked(out, m, b, rough * .55f, strength, seed * 2 + 2, deep - 1);
}

#include "models/foundry.h"
#include "models/electromagnetic.h"
#include "models/biochamber.h"
#include "models/cryogenic.h"
#include "models/biolab.h"
#include "models/big-mining.h"
#include "models/agricultural.h"
#include "models/heating-tower.h"
#include "models/fusion.h"
#include "models/lightning.h"

static const V NO{0, 0, 0};
static const Wagon WAGONS[] = {
  {"foundry-wagon", foundry::model, foundry::resting, foundry::light, 0, NO, NO, {
    {"ladle", SOLID, P1, 160, 150, 10, {76, 0, 142}, true, 0},
    {"metal", HOT, P1, 160, 150, 10, {76, 0, 142}, true, 0},
    {"melt", LIGHT, LIGHTS, 110, 110, 8, {0, 0, 126}, false, 60},
    {"glow", LIGHT, LIGHTS, 160, 190, 1, {126, 0, 144}, true, 90}}},
  {"electromagnetic-wagon", electromagnetic::model, electromagnetic::resting, electromagnetic::light, electromagnetic::bolts, {.25f, .62f, 1}, NO, {
    {"rotor", SOLID, P1, 110, 130, 12, {0, 0, 138}, false, 0},
    {"glow", LIGHT, LIGHTS, 200, 210, 1, {0, 0, 150}, false, 60},
    {"arcs", AIR, LIGHTS, 150, 150, 8, {0, 0, 165}, false, 90}}},
  {"biochamber-wagon", biochamber::model, biochamber::resting, biochamber::light, 0, NO, NO, {
    {"stirrer", SOLID, P1, 100, 90, 12, {84, 0, 128}, true, 0},
    {"fan", SOLID, P2, 84, 74, 6, {142, 16, 143}, true, 0},
    {"brew", LIGHT, LIGHTS, 120, 150, 12, {0, 0, 155}, false, 60}}},
  {"cryogenic-wagon", cryogenic::model, cryogenic::resting, cryogenic::light, 0, NO, NO, {
    {"pump", SOLID, P1, 90, 100, 8, {150, 22, 140}, true, 0},
    {"swirl", LIGHT, LIGHTS, 130, 140, 12, {0, 0, 155}, false, 60},
    {"glow", LIGHT, LIGHTS, 170, 200, 1, {112, 0, 142}, true, 90}}},
  {"biolab-wagon", biolab::model, biolab::resting, biolab::light, 0, NO, NO, {
    {"rotor", SOLID, P1, 100, 90, 8, {96, 6, 176}, true, 0},
    {"fan", SOLID, P2, 84, 74, 6, {146, 20, 139}, true, 0},
    {"mind", LIGHT, LIGHTS, 140, 130, 8, {0, 0, 135}, false, 60},
    {"glow", LIGHT, LIGHTS, 150, 170, 1, {120, 0, 142}, true, 90}}},
  {"big-mining-wagon", bigmining::model, bigmining::resting, bigmining::light, 0, NO, NO, {
    {"hub", SOLID, P1, 110, 140, 12, {0, 0, 150}, false, 0},
    {"cutter", SOLID, P2, 120, 120, 8, {116, 0, 140}, true, 0},
    {"glow", LIGHT, LIGHTS, 200, 200, 1, {100, 0, 135}, true, 60}}},
  {"agricultural-wagon", agricultural::model, agricultural::resting, agricultural::light, 0, NO, NO, {
    {"fan", SOLID, P1, 84, 74, 6, {47, 18, 124}, true, 0},
    {"glow", LIGHT, LIGHTS, 160, 160, 1, {104, 0, 130}, true, 60}}},
  {"heating-tower-wagon", heating::model, heating::resting, heating::light, 0, NO, {78, -22, 199}, {
    {"wheel", SOLID, P1, 104, 110, 10, {146, 38, 131}, true, 0},
    {"fire", LIGHT, LIGHTS, 130, 170, 8, {0, 0, 150}, false, 60},
    {"glow", LIGHT, LIGHTS, 230, 230, 1, {90, 0, 138}, true, 60},
    {"flame", AIR, LIGHTS, 110, 140, 12, {78, 0, 215}, true, 90}}},
  {"fusion-wagon", fusion::model, fusion::resting, fusion::light, 0, NO, NO, {
    {"turbine", SOLID, P1, 80, 70, 8, {134, 0, 150}, true, 0},
    {"plasma", LIGHT, LIGHTS, 240, 230, 12, {0, 0, 135}, false, 60},
    {"glow", LIGHT, LIGHTS, 150, 160, 1, {132, 0, 135}, true, 60}}},
  {"lightning-wagon", lightning::model, lightning::resting, lightning::light, lightning::bolts, {.12f, .75f, .95f}, NO, {
    {"glow", LIGHT, LIGHTS, 130, 190, 1, {0, 0, 155}, false, 60},
    {"end-glow", LIGHT, LIGHTS, 150, 170, 1, {112, 0, 135}, true, 60},
    {"arcs", AIR, LIGHTS, 160, 190, 8, {0, 0, 168}, false, 90}}}
};
