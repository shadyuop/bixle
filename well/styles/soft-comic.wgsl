// After comic-ink of the engine: the same line and the same wedges of the brush, but shade is a deep warm tone, skin has one clean border, and the sky is that of a clear day.
//@light
//@with strokes.wgsl
@diagnostic(off, derivative_uniformity) fn look_light(q: Ink) -> vec3f {
  // Heads of games/anime_face, known by their roughness: one clean border between light and shade, from a normal as round as a ball. Only what stands farther than
  // an arm from the head throws shade on it: neither nose nor fringe nor veil.
  let face = abs(q.rough - 0.913) < 0.004; let hair = abs(q.rough - 0.887) < 0.004; let white = abs(q.rough - 0.861) < 0.004;
  if (face || hair || white) {
    let own_ = look_mark_own(q); let open = bones_shadow(q.w + bones.sun_dir.xyz * 0.55, q.n); let turn = dot(q.n, bones.sun_dir.xyz) + select(0.02, 0.16, face);
    let sun = max(smoothstep(-0.04, 0.04, turn) * open * smoothstep(0.02, 0.25, q.day), min(ink_grey(q.lamps), 1.0)); bones_line = select(0.84, 0.9, face);
    var o = own_ * mix(select(select(vec3f(0.66, 0.60, 0.66), vec3f(0.80, 0.76, 0.80), white), vec3f(0.87, 0.73, 0.70), face), vec3f(1.0), sun);
    // A second, deeper tone where form turns quite away, and a warm rim where the sky stands behind.
    o *= mix(vec3f(0.86, 0.80, 0.82), vec3f(1.0), smoothstep(-0.62, -0.56, turn + (1.0 - open)));
    let rim = smoothstep(0.66, 0.70, 1.0 - saturate(dot(q.n, q.v))) * smoothstep(-0.10, 0.10, q.n.y + 0.25) * q.day * open; o = mix(o, min(own_ * 1.35 + vec3f(0.34, 0.22, 0.06), vec3f(1.0)), rim * select(select(0.80, 0.30, white), 0.0, face));
    if (hair) { let up = normalize(q.v + vec3f(0.0, 0.9, 0.0)); o = mix(o, min(own_ * 1.45 + 0.05, vec3f(1.0)), smoothstep(0.935, 0.945, dot(q.n, up)) * 0.46 * sun); }
    return ink_linear(o) + q.glow;
  }
  // Bodies and clothes: the same clean border and a second tone, no strokes of the brush. Their own shade is asked for a hand's breadth nearer to the sun, or cloth would be
  // sown with specks of its own shadow.
  if (q.living && q.what != BONES_EYE) {
    let own_ = look_mark_own(q); let bare = q.what == BONES_SKIN || q.what == BONES_FACE; let turn = dot(q.n, bones.sun_dir.xyz); let toward = bones.sun_dir.xyz; let open = (bones_shadow(q.w + toward * 0.06 + q.n * 0.02, q.n) + bones_shadow(q.w + toward * 0.10 + q.n * 0.03, q.n) + bones_shadow(q.w + toward * 0.14 + q.n * 0.02, q.n)) / 3.0;
    let sun = max(smoothstep(-0.03, 0.05, turn) * smoothstep(0.48, 0.62, open) * smoothstep(0.02, 0.25, q.day), min(ink_grey(q.lamps), 1.0)); bones_line = select(0.84, 0.9, bare);
    var o = own_ * mix(select(vec3f(0.70, 0.62, 0.68), vec3f(0.87, 0.73, 0.70), bare), vec3f(1.0), sun); o *= mix(vec3f(0.86, 0.80, 0.82), vec3f(1.0), smoothstep(-0.62, -0.54, turn));
    return ink_linear(o) + q.glow;
  }
  let p = look_mark_face(q); let small = look_mark_small(q); var c = look_mark_own(q);
  // Pictures are sharp here for the sake of the faces (calm=1), so the ripples of the ground are evened out by hand.
  if (q.what == BONES_GROUND) { c = mix(c, ink_srgb(LOOK_FIELD), 0.82); }
  let lamps = min(ink_grey(q.lamps), 1.0); var sun = max(look_mark_sun(q) * mix(0.3, 1.0, q.day), lamps * 0.9); if (q.what == BONES_EYE) { sun = 1.0; }
  if (look_mark_body(q)) { sun = saturate(sun * 1.25 + 0.06); }
  // On skin the black is a few wedges and never a patch: an eye in it would be gone. On a face of planes even wedges are a net over neck and eye: there the darker tone is enough.
  // A low sun only grazes the ground: what lies open to it is light all the same.
  if (q.what == BONES_GROUND || small) { sun = saturate(sun * 0.75 / clamp(bones.sun_dir.y, 0.22, 0.75)); }
  let skin = q.what == BONES_SKIN || q.what == BONES_FACE; if (skin) { sun = 0.40 + 0.60 * sun; bones_line = 0.9; } else if (q.living && q.what != BONES_HAIR) { bones_line = 0.84; }
  let grit = ink_noise(p * 6.0) * 0.02; let wide = 1.0 - smoothstep(0.08, 0.42, sun); let wedge = look_mark_strokes(p.x * 0.8 + p.y * 0.6, p.y * 0.8 - p.x * 0.6, q.foot, LOOK_WEDGE, LOOK_WEDGE * wide, 0.5) * select(1.0, 0.0, skin);
  let half = ink_srgb(LOOK_COOL); var o = select(c, c * select(half, vec3f(0.84, 0.70, 0.66), skin), sun < 0.45 + select(grit, 0.0, skin)); var black = max(wedge, 1.0 - smoothstep(0.05, 0.08, sun + grit * 0.3));
  // Lawns and floors are too wide to be black: they keep a deep tone of their own.
  if (small || q.what == BONES_GROUND || (q.n.y > 0.85 && !q.living)) { black *= 0.72; } let ink = ink_srgb(LOOK_INK); let edge = smoothstep(0.52, 0.60, (1.0 - saturate(dot(q.n, q.v))) * 1.25 * (0.6 + 0.4 * dot(q.n, normalize(vec3f(-bones.sun_dir.x, 0.35, -bones.sun_dir.z)))));
  o = mix(o, mix(c * half * 0.62, ink, 0.30), black * mix(0.6, 1.0, LOOK_DEEP) ); o = mix(o, ink, black * LOOK_DEEP * 0.35); if (!small && q.what != BONES_HAIR && q.what != BONES_GROUND && (q.living || q.n.y < 0.85) && sun < 0.12) { o = mix(o, mix(c, ink_srgb(LOOK_COLD), 0.7), edge * 0.8); if (q.living) { o = mix(o, c, 0.16); } } return ink_linear(o) + q.glow;
}
fn look_sky(c: vec3f, d: vec3f) -> vec3f {
  let day = ink_day(); let high = smoothstep(0.28, 0.55, bones.sun_dir.y); let sky = look_mark_sky(c, d, mix(vec3f(0.99, 0.80, 0.56), vec3f(0.58, 0.82, 0.95), high), mix(vec3f(0.62, 0.62, 0.76), vec3f(0.08, 0.38, 0.76), high), vec3f(1.0, 0.98, 0.92), mix(vec3f(0.90, 0.62, 0.54), vec3f(0.80, 0.88, 0.95), high)); return mix(c * 0.6, ink_linear(sky), smoothstep(0.35, 0.6, day));
}
fn look_water(q: InkWater) -> vec3f {
  let w = look_mark_wave(q); let far = smoothstep(0.1, 0.5, q.foot / max(q.v.y, 0.03)); let on = mix(step(0.60, w), 0.25, far); let c = mix(ink_srgb(LOOK_INK), vec3f(0.30, 0.52, 0.62), on * (0.3 + 0.7 * q.shadow)); return ink_linear(mix(c, vec3f(0.97, 0.95, 0.88), step(0.12, q.foam))) * mix(0.35, 1.0, q.day);
}
//@page
//@with folds.wgsl
/// Inner lines: none on people, where the edge of every fold and hem would be a row of dashes; the outer line and the shade draw them.
fn soft_fold(q: Page) -> f32 {
  if (q.inner <= 0.0 || look_fold_skin(q)) { return 0.0; }
  if (q.far < 30.0 && abs(page_lined(q.uv) - 0.84) <= 0.028) { return 0.0; }
  return q.inner;
}
fn look_page(q: Page) -> vec3f {
  return mix(q.c, LOOK_INK, max(q.line, soft_fold(q)));
}
