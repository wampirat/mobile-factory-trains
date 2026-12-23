// Fluid wagon with one large pumpjack on each outer tank. Included by render.cpp.
// x = along the wagon from the centre of an outer tank, towards the horse head. Both ends are the same after a 180 degree turn.
static thread_local bool onGround = false;  // the shadow on the ground always has the beam, in its middle pose
static float headDir = 1;                 // 1 = heads over the ends of the wagon, -1 = heads over the middle tank
static const V PIVOT{0, 0, 190};
static const float TAIL = 50, CRANK = 14, CRANKZ = 145;
static float beamAngle() { return -asinf(CRANK * sinf(turn) / TAIL); }  // > 0 = head up
static V rotY(V p, V c, float t) { V d = p - c; float k = cosf(t), s = sinf(t); return {c.x + d.x * k + d.z * s, p.y, c.z - d.x * s + d.z * k}; }  // turns by -t
static V local(V p) { V r = p.x < 0 ? V{-p.x, -p.y, p.z} : p; return {(r.x - 128) * headDir, r.y * headDir, r.z}; }
static V toBeam(V q) { return rotY(q, PIVOT, beamAngle()); }

// Beam, horse head, rod, cranks. b = local point with y >= 0
static void moving(H& h, V b) {
  if (!nearBox(h, b, {-2, 0, 178}, {76, 22, 60})) return;
  V t = toBeam(b);
  // walking beam: an I profile
  float web = beam(t, {-54, 0, 190}, {56, 0, 190}, 3, 6), fl = box({t.x, t.y, fabsf(t.z - 190)}, {1, 0, 7}, {55, 5.5f, 1.8f});
  h.add(min(web, fl), GREEN + MOVING);
  h.add(box({fabsf(t.x), t.y, t.z}, {0, 0, 190}, {11, 6.5f, 9.5f}, 1.5f), YELLOW + MOVING);
  h.add(cyly(t, {-TAIL, 0, 190}, 5, 13), METAL + MOVING);
  // horse head: a slice of a ring around the pivot
  float ro = hypotf(t.x, t.z - 190), z = t.z - 188;
  float head = max(max(ro - 64, 50 - ro + fabsf(z) * .28f), max(fabsf(t.y) - 6.5f, max(30 - t.x, fabsf(z) - 25)));
  h.add(head * .9f, GREEN + MOVING);
  h.add(max(max(fabsf(ro - 64) - 1.8f, fabsf(z) - 25), max(fabsf(t.y) - 7.5f, 30 - t.x)) * .9f, YELLOW + MOVING);
  // bridle and polished rod
  float bar = 158 + 64 * sinf(beamAngle());
  h.add(caps(b, {65, 4, 186}, {65, 4, bar}, 1.1f), METAL + MOVING);
  h.add(box(b, {65, 0, bar}, {3.5f, 7, 2.2f}), RED + MOVING);
  h.add(caps(b, {65, 0, bar}, {65, 0, 134}, 1.7f), METAL + MOVING);
  // cranks with counterweights, pitman arms
  V pin{-TAIL + CRANK * cosf(turn), 13, CRANKZ + CRANK * sinf(turn)}, tail = rotY({-TAIL, 13, 190}, PIVOT, -beamAngle());
  V k = rotY(b, {-TAIL, 0, CRANKZ}, turn);  // crank frame: the pin lies at +x
  h.add(caps(b, pin, tail, 2.2f), METAL + MOVING);
  h.add(box(k, {-TAIL + 4, 11, CRANKZ}, {15, 2, 4}), STEEL + MOVING);
  h.add(max(cyly(k, {-TAIL, 11.5f, CRANKZ}, 19, 3), k.x + TAIL - 3), RED + MOVING);
}

// The place on a moving part where it was at rest, for its texture. q = local point. Otherwise the dirt stays in place while the part
// moves, and the part seems to shimmer
static V atRest(V q, int material) {
  if (material == STEEL || (material == RED && q.x < 0)) return rotY(q, {-TAIL, 0, CRANKZ}, turn);  // cranks
  if (material == METAL && q.x < 0) {
    const V b{q.x, fabsf(q.y), q.z}, pin{-TAIL + CRANK * cosf(turn), 13, CRANKZ + CRANK * sinf(turn)}, tail = rotY({-TAIL, 13, 190}, PIVOT, -beamAngle());
    if (caps(b, pin, tail, 2.2f) < cyly(toBeam(b), {-TAIL, 0, 190}, 5, 13)) {  // pitman arm
      const V pin0{-TAIL + CRANK, 13, CRANKZ}, d = norm(tail - pin), d0 = norm(V{-TAIL, 13, 190} - pin0), e = b - pin;
      const float along = dot(e, d), across = e.x * d.z - e.z * d.x;
      return {pin0.x + d0.x * along + d0.z * across, q.y, pin0.z + d0.z * along - d0.x * across};
    }
  }
  if (material == METAL || material == RED) if (q.x > 40) return q - V{0, 0, 64 * sinf(beamAngle())};  // bridle and polished rod
  return toBeam(q);
}
static void jack(H& h, V q) {
  V b{q.x, fabsf(q.y), q.z};
  // round platform on the lid of the tank
  if (nearBox(h, b, {0, 0, 118}, {56, 56, 16})) {
    h.add(cylz(b, {0, 0, 115}, 50, 4, 1.5f), STEEL);
    h.add(max(cylz(b, {0, 0, 116}, 52.5f, 5), 49.5f - hypotf(b.x, b.y)), YELLOW);
    h.add(box(b, {-4, 14, 121}, {46, 4, 3.5f}), STEEL);  // skids
  }
  if (nearBox(h, b, {0, 0, 155}, {36, 28, 46})) {
    // A frame with bracing
    V m{fabsf(b.x), b.y, b.z};
    h.add(beam(m, {25, 21, 122}, {3, 9, 188}, 3.4f, 3.6f), GREEN);
    h.add(box(m, {25, 21, 123}, {7, 6, 3}), STEEL);
    h.add(caps(m, {0, 17.3f, 143}, {18, 17.3f, 143}, 2), GREEN);
    h.add(caps(m, {0, 13.2f, 165}, {10.7f, 13.2f, 165}, 1.8f), GREEN);
    h.add(caps(m, {18, 0, 143}, {18, 17.3f, 143}, 2), GREEN);
    h.add(cyly(b, PIVOT, 7, 14), METAL);
    h.add(cyly(b, PIVOT, 4, 16), YELLOW);
  }
  if (nearBox(h, b, {-46, 0, 134}, {24, 26, 20})) {
    // gearbox and motor
    h.add(box(b, {-48, 0, 134}, {11, 7, 16}, 2), GREEN);
    h.add(cyly(b, {-50, 0, CRANKZ}, 5, 13), METAL);
    h.add(cylx(b, {-24, 0, 129}, 8, 9, 2), CYAN);
    h.add(cylx(b, {-33, 0, 129}, 4, 5), METAL);
  }
  // wellhead under the horse head
  if (nearBox(h, b, {62, 0, 126}, {12, 14, 20})) {
    h.add(cylz(b, {64, 0, 119}, 9, 6), STEEL);
    h.add(cylz(b, {64, 0, 130}, 6.5f, 7), RED);
    h.add(cylz(b, {64, 0, 138}, 8, 2), METAL);
    h.add(cyly(b, {64, 0, 129}, 3.4f, 11), METAL);
  }
  if (part != BODY || onGround) moving(h, b);
}

static H pumpjack2(V p) {
  H h{1e9f, NONE}; V a{fabsf(p.x), fabsf(p.y), p.z};
  if (iconOnly) { jack(h, p); return h; }
  V r = p.x < 0 ? V{-p.x, -p.y, p.z} : p;
  jack(h, local(p));
  // manifold on the lid of the middle tank, fed by both wellheads
  if (nearBox(h, a, {60, 0, 124}, {140, 58, 24})) {
    h.add(cylz(p, {0, 0, 116}, 20, 4), STEEL);
    h.add(cylz(p, {0, 0, 124}, 9, 8), COPPER);
    h.add(cylz(p, {0, 0, 133}, 11, 2), YELLOW);
    h.add(caps(p, {0, 0, 133}, {0, 0, 140}, 2), METAL);
    h.add(ring(p, {0, 0, 141}, 7, 1.6f), RED);
    if (headDir < 0) h.add(caps(a, {0, 0, 124}, {62, 0, 124}, 3.6f), COPPER);
    else {
      h.add(caps(r, {0, 0, 124}, {50, 0, 124}, 3.6f), COPPER);
      h.add(caps(r, {50, 0, 124}, {84, 42, 124}, 3.6f), COPPER);
      h.add(caps(r, {84, 42, 124}, {166, 42, 124}, 3.6f), COPPER);
      h.add(caps(r, {166, 42, 124}, {192, 11, 124}, 3.6f), COPPER);
    }
  }
  return h;
}
// Moving parts of the pumpjack at the front of the wagon alone, to find quickly which pixels they can cover
static H movingOnly(V p) { H h{1e9f, NONE}; V q{(p.x - 128) * headDir, fabsf(p.y), p.z}; moving(h, q); return h; }
