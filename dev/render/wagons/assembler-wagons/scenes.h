// The models. Included by render.cpp.
// a = mirrored in both axes, r = folded by a 180 degree turn at u = 0, s = the same at v = 0. Front must equal back.
struct P3 { V a, r, s; explicit P3(V p) : a{fabsf(p.x), fabsf(p.y), p.z}, r(p.x < 0 ? V{-p.x, -p.y, p.z} : p), s(p.y < 0 ? V{-p.x, -p.y, p.z} : p) {} };
// Skips a group of parts when the point is far from its bounding box
static bool nearBox(H& h, V p, V c, V b) { float g = box(p, c, b, 0); if (g > 12) { h.add(g, STEEL); return false; } return true; }
static float cylx(V p, V c, float r, float l, float rd = 1) { return cylz({p.z, p.y, p.x}, {c.z, c.y, c.x}, r, l, rd); }  // along the wagon
static float cyly(V p, V c, float r, float l, float rd = 1) { return cylz({p.x, p.z, p.y}, {c.x, c.z, c.y}, r, l, rd); }  // across it
static float ball(V p, V c, float r) { return len(p - c) - r; }
static float ring(V p, V c, float R, float r) { p = p - c; return hypotf(hypotf(p.x, p.y) - R, p.z) - r; }

// Steel deck with a coloured edge and straps down the sides of the wagon, around u = c
static void deck(H& h, V a, float c, float hu, float hv, int trim) {
  V q{fabsf(a.x - c), a.y, a.z};
  if (!nearBox(h, q, {0, 0, 88}, {hu + 6, 72, 40})) return;
  h.add(box(q, {0, 0, 113}, {hu, hv, 5}, 1.5f), STEEL);
  h.add(box(q, {hu, 0, 115}, {2.5f, hv + 1, 5.5f}), trim);
  h.add(box(q, {0, hv, 114}, {hu, 1.8f, 4}), trim);
  h.add(beam(q, {hu - 8, 33, 113}, {hu - 8, 66, 56}, 2.6f, 6), STEEL);
  h.add(beam(q, {hu - 8, 50, 86}, {hu - 8, 60, 68}, 4, 4.5f), trim);
}

static int tier = 3;                   // assembling machine 1, 2 or 3
static const int GEAR_TEETH = 12, SIDE_TEETH = 8;
// Gear with teeth, holes and a hub. an0 = angle of a tooth
static float gear(V p, V c, float R, float hz, int n, int holes, float an0) {
  V d = p - c; float ro = hypotf(d.x, d.y), an = atan2f(d.y, d.x) - an0;
  float rim = R + 1.9f * cl(cosf(an * n) * 2.2f, -1, 1);
  float g = max(ro - rim, fabsf(d.z) - hz);
  float step = 6.2831853f / holes, h = an - step * roundf(an / step);
  float hole = hypotf(ro * cosf(h) - R * .58f, ro * sinf(h)) - R * .21f;
  return max(g, -hole) * .7f;
}
// Robot arm on the front end. turn goes from 0 to 1: it takes a plate from the stack and puts it into the crate
static const V ARM{125, 0, 118};
static void arm(H& h, V r) {
  const float t = turn;
  auto ease = [](float x) { x = cl(x); return x * x * (3 - 2 * x); };
  float go = t < .5f ? ease((t - .10f) / .34f) : 1 - ease((t - .60f) / .34f);
  float down = max(1 - fabsf(t < .5f ? t : t - 1) / .10f, 1 - fabsf(t - .52f) / .08f); down = cl(down);
  float an = 2.72f + (-.36f - 2.72f) * go;
  V dir{cosf(an), sinf(an), 0};
  V shoulder = ARM + V{0, 0, 16}, tip = ARM + dir * 28 + V{0, 0, 32 - 14 * down}, elbow = ARM + dir * 8 + V{0, 0, 42 - 6 * down};
  h.add(cylz(r, ARM + V{0, 0, 11}, 8, 4), YELLOW + MOVING);
  h.add(caps(r, shoulder, elbow, 4.2f), YELLOW + MOVING);
  h.add(ball(r, elbow, 5), STEEL + MOVING);
  h.add(caps(r, elbow, tip + V{0, 0, 6}, 3.1f), YELLOW + MOVING);
  h.add(cylz(r, tip + V{0, 0, 3}, 3.4f, 4), METAL + MOVING);
  h.add(cylz(r, tip, 5, 1.5f), STEEL + MOVING);
  if (t < .53f) h.add(box(r, tip - V{0, 0, 2.6f}, {7, 7, 1.3f}, .5f), COPPER + MOVING);
}
// The machinery in the open housing. turn goes from 0 to 1
static void works(H& h, V p, const P3& q) {
  const float A = turn * 2 * 6.2831853f / GEAR_TEETH;  // two teeth further, the holes match again
  const V side{27.6f, 6.5f, 139}; const float at = atan2f(side.y, side.x);
  const float B = (GEAR_TEETH * (at - A) + SIDE_TEETH * (at + 3.14159265f) - 3.14159265f) / SIDE_TEETH;
  h.add(gear(p, {0, 0, 140}, 17, 3, GEAR_TEETH, 6, A), METAL + MOVING);
  h.add(gear(q.r, side, 11.3f, 3, SIDE_TEETH, 4, B), COPPER + MOVING);
  // pistons and small fans on both long sides
  float push = 5 * cosf(turn * 6.2831853f);
  h.add(cylx(q.s, {-7 + push, 22.5f, 137}, 1.9f, 9), METAL + MOVING);
  h.add(box(q.s, {-16 + push, 22.5f, 137}, {2.2f, 4, 4}), YELLOW + MOVING);
  V d = q.s - V{-33, 17.5f, 141}; float ro = hypotf(d.x, d.y), an = atan2f(d.y, d.x) - turn * 1.5707963f;
  h.add(max(max(fabsf(sinf(an * 2)) * ro * .5f - 1.6f, ro - 7.5f), fabsf(d.z) - 1.2f) * .7f, METAL + MOVING);
}
static H assembler(V p) {
  H h{1e9f, NONE}; P3 q(p); V a = q.a, s = q.s, r = q.r;
  deck(h, a, 0, 57, 36, TINT);
  if (nearBox(h, p, {0, 0, 135}, {60, 44, 24})) {
    // open housing with sloped walls of coloured plates
    float sl = (p.z - 118) * .22f, x = a.x - 52 + sl, y = a.y - 37 + sl;
    float out = max(max(max(x, y) * .97f, fabsf(p.z - 131) - 13.5f), (a.x + a.y - 82 + sl) * .707f);
    float in = max(max(a.x - 42, a.y - 28), 121 - p.z);
    h.add(max(out, -in), TINT);
    float rib = max(fabsf(a.x - 26 * roundf(a.x / 26)) - 1.8f, a.x - 40);  // seams between the plates
    h.add(max(max(max(max(x, y) * .97f - 1.2f, fabsf(p.z - 130) - 12), rib), -in), STEEL);
    h.add(max(max(max(a.x - 46.5f, a.y - 32.5f), fabsf(p.z - 145) - 1.6f), -in), STEEL);
    if (in < 8) {
      h.add(box(a, {0, 0, 120}, {42, 28, 2}), BLACK);
      h.add(cylz(p, {0, 0, 130}, 11, 9), RUST); h.add(cylz(p, {0, 0, 141}, 4.5f, 5), STEEL);
      h.add(cylz(r, {27.6f, 6.5f, 129}, 7, 9), RUST); h.add(cylz(r, {27.6f, 6.5f, 140}, 3.2f, 5), STEEL);
      h.add(cylx(s, {9, 22.5f, 137}, 4.6f, 9, 1.5f), RUST);
      h.add(box(s, {9, 22.5f, 127}, {7, 4, 7}), STEEL);
      h.add(cylx(s, {31, 23, 133}, 5, 8, 2), tier == 1 ? RUST : TINT);
      h.add(max(cylz(s, {-33, 17.5f, 139}, 9.5f, 3), -cylz(s, {-33, 17.5f, 141}, 8, 4, 0)), RUST);
      h.add(cylz(s, {-33, 17.5f, 141}, 2, 2.4f), STEEL);
    }
    if (part != BODY) works(h, p, q);
    // one lamp for each module slot, on both long sides
    if (tier > 1) {
      float n = tier == 2 ? 1 : 2, lx = p.x < 0 ? -p.x : p.x;
      for (int i = 0; i < n; i++) {
        h.add(box({lx, a.y, p.z}, {13.f + i * 14, 36, 132}, {4.5f, 2.2f, 4.5f}), BLACK);
        h.add(box({lx, a.y, p.z}, {13.f + i * 14, 37, 132}, {3, 2.2f, 3}, .8f), CYAN);
      }
    }
  }
  if (iconOnly) return h;
  deck(h, a, 125, 46, 30, TINT);
  if (nearBox(h, a, {125, 0, 141}, {54, 34, 32})) {
    for (int i = 0; i < 4; i++) h.add(box(r, {99.f + (i & 1), 12, 119.f + i * 3.4f}, {10, 9, 1.4f}, .5f), i & 1 ? COPPER : METAL);
    float in = max(max(fabsf(r.x - 152) - 11, fabsf(r.y + 10) - 11), 121 - p.z);
    h.add(max(box(r, {152, -10, 126}, {13.5f, 13.5f, 10}), -in), CRATE);
    h.add(max(box(r, {152, -10, 134}, {14.5f, 14.5f, 1.6f}), -in), STEEL);
    if (in < 6) h.add(box(r, {152, -10, 124}, {11, 11, 3}), COPPER);
    if (tier == 1) {  // no fluids and no arm: more crates
      h.add(box(r, {152, 17, 126}, {11, 9, 8}), CRATE);
      h.add(box(r, {152, 17, 126}, {11.8f, 2.5f, 8.8f}), STEEL);
      h.add(box(r, {125, 1, 127}, {11, 16, 9}), CRATE);
      h.add(box(r, {125, 1, 127}, {11.8f, 3, 9.8f}), STEEL);
      h.add(box(r, {122, 5, 140}, {8, 8, 4}), RUST);
      h.add(box(r, {100, -14, 124}, {8, 9, 6}), RUST);
    } else {
      h.add(cylz(r, ARM + V{0, 0, 3}, 11, 5), STEEL);
      if (part != BODY) arm(h, r);
      // tanks for the fluids
      for (int i = 0; i < tier - 1; i++) {
        V c = i ? V{100, -15, 130} : V{153, 17, 130};
        h.add(cylz(r, c, 8.5f, 12, 3), METAL);
        h.add(cylz(r, c, 9.2f, 3), TINT);
        h.add(cylz(r, c + V{0, 0, 13}, 3, 2), STEEL);
      }
    }
  }
  return h;
}
