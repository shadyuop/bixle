// Light for whole dots. A wall, a floor and the ground are lit in the middle of each dot of their paint, so an edge of shadow is made of the same squares; people bring
// that with them. Brightness has four steps, and each step has a hue of its own: violet in the shade, warm in the sun. No pass over the screen is added.
//@light
/// The middle of the dot that this point lies in. Across the wall the place stays as it is. Where a dot is hardly larger than a pixel two are taken together, and far away none.
fn look_dot(q: Ink) -> vec3f {
  let k = select(LOOK_POINTS, LOOK_POINTS * 0.5, q.foot * LOOK_POINTS > 0.55);
  let c = mix((floor(q.w * k) + 0.5) / k, q.w, step(vec3f(0.7), abs(q.n)));
  return select(c, q.w, q.foot * k > 0.8);
}
/// Night, once the sun stands lower than in the last red of the evening: 0 dusk, 1 night. The engine's own brightness does not tell, for it keeps dark hours playable.
fn look_dark() -> f32 { return max(smoothstep(0.068, 0.084, -bones.sun_dir.y), 1.0 - smoothstep(0.04, 0.12, ink_day())); }
/// Whether this dot shows its own colours through all the air: a painted sky (`rich.PAINTED` as its roughness), and what shines before it at night.
var<private> look_own: bool = false;
/// Blue tones for the night, and lamplight over them from ember to straw.
fn look_night(level: f32) -> vec3f { return array<vec3f, 4>(vec3f(0.20, 0.28, 0.56), vec3f(0.27, 0.37, 0.68), vec3f(0.35, 0.47, 0.80), vec3f(0.44, 0.57, 0.90))[i32(level + 0.5)]; }
fn look_flame(tone: vec3f, k: f32) -> vec3f {
  return mix(mix(mix(tone, vec3f(0.66, 0.48, 0.44), smoothstep(0.0, 0.35, k)), vec3f(1.02, 0.76, 0.48), smoothstep(0.30, 0.70, k)), vec3f(1.16, 0.96, 0.66), smoothstep(0.70, 1.0, k));
}
/// Four tones for each hour: shade, half shade, sun, full sun.
fn look_tone(level: f32) -> vec3f {
  let high = smoothstep(0.28, 0.62, bones.sun_dir.y); let day = smoothstep(0.12, 0.55, ink_day()); let i = i32(level + 0.5);
  let noon = array<vec3f, 4>(vec3f(0.53, 0.50, 0.62), vec3f(0.77, 0.70, 0.72), vec3f(0.97, 0.91, 0.80), vec3f(1.12, 1.05, 0.88))[i];
  let gold = array<vec3f, 4>(vec3f(0.48, 0.38, 0.54), vec3f(0.72, 0.51, 0.57), vec3f(1.02, 0.72, 0.50), vec3f(1.22, 0.92, 0.60))[i];
  let night = array<vec3f, 4>(vec3f(0.36, 0.34, 0.60), vec3f(0.42, 0.40, 0.68), vec3f(0.52, 0.50, 0.76), vec3f(0.64, 0.62, 0.86))[i];
  return mix(night, mix(gold, noon, high), day);
}
/// Shadows of clouds: their edge is a row of dots, and they go on by whole dots.
fn look_cloud(at: vec3f) -> f32 {
  let p = at.xz - vec2f(floor(bones.eye.w * LOOK_DRIFT * LOOK_POINTS) / LOOK_POINTS, 0.0); let v = ink_noise(p * 0.060) * 0.72 + ink_noise(p * 0.21 + 7.0) * 0.28;
  return max(select(1.0, 0.0, v > 1.0 - LOOK_CLOUDS * 0.9), smoothstep(45.0, 46.0, distance(at, bones.eye.xyz)));
}
fn look_light(q: Ink) -> vec3f {
  look_own = abs(q.rough - 0.37) < 0.004; if (look_own) { let g = min(q.glow / 1.012, vec3f(0.99999)); return ink_linear(min(ink_srgb(pow(0.379 * g / (1.0 - g), vec3f(1.0 / 1.45)) * max(ink_noon(), 1e-5) / max(1.1 * ink_day(), 1e-5)), vec3f(1.0))); }
  let dark = look_dark();
  let person = abs(q.rough - 0.9) < 0.004; var own = ink_srgb(q.albedo); let at = select(look_dot(q), q.w, person); let sun_on = bones.sun_dir.w > 0.0;
  let turn = dot(q.n, bones.sun_dir.xyz); var open = 0.0; if (sun_on) { open = bones_shadow(at, q.n); }
  let cloud = select(look_cloud(at), 1.0, person && at.y > 2.2);
  var key = open * mix(0.66, 1.0, cloud) * select(smoothstep(0.0, 0.10, turn) * (0.62 + 0.46 * turn), 0.50 + 0.52 * turn, person);
  // What looks at the ground or away from the sky is a little darker than the rest of the shade.
  let level = clamp(floor(key * 3.0 + 0.5), 0.0, 3.0); var tone = look_tone(level);
  // A moon that stands high at the side: no shadow is asked for, only which way a thing looks.
  if (dark > 0.0) { let moon = dot(q.n, normalize(vec3f(0.45, 0.72, 0.53))); tone = mix(tone, look_night(select(clamp(floor(moon * 2.6 + 0.35), 0.0, 2.0), 3.0, person)), dark); }
  if (level < 0.5 && !person) { tone *= 0.90 + 0.14 * q.n.y; }
  // Weather: broad stains on walls and ground, each of whole dots, so that no two metres are alike; and where a wall meets the ground it is darker, with an uneven edge.
  if (!person && q.foot < 0.12) {
    let wall = abs(q.n.y) < 0.5; let place = select(at.xz * 0.34, vec2f((at.x + at.z) * 0.55, at.y * 0.9 + at.x * 0.13), wall); let stain = ink_noise(place) + (ink_hash(floor(at.xz * 24.0) + floor(at.y * 24.0)) - 0.5) * 0.10;
    own *= mix(vec3f(1.0), select(select(vec3f(1.0), vec3f(1.07, 1.03, 0.94), stain > 0.66), vec3f(0.89, 0.92, 0.93), stain < 0.34), LOOK_STAINS);
    if (wall && at.y < 0.62) { own *= select(1.0, 0.84, at.y < 0.16 + 0.30 * ink_hash(vec2f(floor((at.x + at.z) * 6.0), 3.0)) * ink_hash(vec2f(floor((at.x + at.z) * 24.0), 7.0))); }
  }
  // Far slopes have broad fields of scrub, rock and dry grass instead: their own paint would show as stripes.
  if (!person && q.foot >= 0.12 && abs(q.n.y) > 0.2) { let p = floor(at.xz * 0.5) * 2.0; let v = ink_noise(p * 0.060) * 0.6 + ink_noise(p * 0.17 + 5.0) * 0.4; own *= mix(vec3f(1.0), select(select(vec3f(1.0), vec3f(1.10, 1.04, 0.90), v > 0.60), vec3f(0.80, 0.90, 0.78), v < 0.40), LOOK_STAINS); }
  var o = own * tone;
  // People stand in the pool that lies at their feet, or whoever turns his back to the fire would have a black face.
  // Lamps and fire: pools with edges of dots, yellow near by and red at their rim.
  let low = select(0.0, 1.0 - smoothstep(1.6, 3.0, at.y), person); let white = bones_surface(vec3f(1), normalize(mix(q.n, vec3f(0, 1, 0), low) + vec3f(0.0, 0.001, 0.0)), 1.0, 0.0); let e = 0.55 * q.day / max(ink_noon(), 1e-5); let warm = min(ink_grey(bones_lamps(white, q.v, at - vec3f(0.0, low * clamp(at.y - 0.1, 0.0, 0.9), 0.0))) * e, 1.2);
  let ring = i32(floor(min(warm, 1.0) * 4.0 + 0.5)); let fire = array<vec3f, 5>(vec3f(0.0), vec3f(0.72, 0.50, 0.58), vec3f(0.94, 0.66, 0.54), vec3f(1.04, 0.76, 0.52), vec3f(1.16, 0.96, 0.68))[ring]; o = own * mix(max(tone, fire), look_flame(tone, clamp(floor(warm * 9.0 + 0.5 + (ink_hash(floor(at.xz * 24.0) + floor(at.y * 24.0) * 7.0) - 0.5) * 0.8) / 9.0, 0.0, 1.0)), dark);
  // One dot of sun along the side of a person that the sun is on, and none on the other.
  if (person && open > 0.4) { let side = dot(normalize(q.n.xz + 1e-5), normalize(bones.sun_dir.xz + 1e-5)); let rim = step(dot(q.n, normalize(vec3f(q.v.x, 0.0, q.v.z))), 0.76) * step(0.35, side); o = mix(o, min(own * 0.9 + look_tone(3.0) * vec3f(0.44, 0.31, 0.12), vec3f(1.1)), rim * LOOK_EDGE); }
  // Light of its own, as strong as it was written down: a fire shows its own colours, and what only has a breath of it keeps it by day and nearly loses it at night.
  let g = min(q.glow / 1.012, vec3f(0.99999)); let own_light = pow(0.379 * g / (1.0 - g), vec3f(1.0 / 1.45)) * max(ink_noon(), 1e-5) / max(1.1 * ink_day(), 1e-5);
  if (ink_most(own_light) > 0.5) { look_own = dark > 0.5; return min(own_light, vec3f(1.05)); }
  return ink_linear(o) + own_light * mix(0.25, 0.6, smoothstep(0.15, 0.6, q.day));
}
/// A sky of dots as large as those of a wall ten metres away: steps of blue, clouds with a flat foot and a lit head, a square sun, and stars at night. The engine's own clouds are off (`Rich.wear`).
fn look_sky(c: vec3f, d: vec3f) -> vec3f {
  let high = smoothstep(0.28, 0.62, bones.sun_dir.y); let day = smoothstep(0.12, 0.55, ink_day()); let fine = 230.0;
  let turn = (floor(atan2(d.x, d.z) * fine) + 0.5) / fine; let up = (floor(d.y * fine) + 0.5) / fine; let round = vec2f(sin(turn), cos(turn));
  let step_up = floor((smoothstep(0.0, 0.62, up) + (ink_hash(floor(vec2f(turn, up) * fine)) - 0.5) * 0.02) * 10.0 + 0.5) / 10.0;
  let low = mix(vec3f(0.30, 0.28, 0.46), mix(vec3f(0.98, 0.70, 0.46), vec3f(0.74, 0.88, 0.90), high), day); let top = mix(vec3f(0.07, 0.08, 0.20), mix(vec3f(0.36, 0.32, 0.60), vec3f(0.16, 0.42, 0.72), high), day);
  var o = mix(low, top, step_up);
  if (day < 0.6 && up > 0.05) { let cell = floor(vec2f(turn, up) * fine * 0.5); let h = ink_hash(cell); if (h > 0.9975) { o = mix(o, vec3f(0.95, 0.92, 0.84), (1.0 - day) * select(0.5, 1.0, ink_hash(cell + floor(bones.eye.w * 1.5)) > 0.12)); } }
  let dark = look_dark();
  if (dark > 0.0) {
    var deep = mix(vec3f(0.13, 0.27, 0.52), vec3f(0.03, 0.07, 0.25), step_up); let cell = floor(vec2f(turn, up) * fine * 0.5); let h = ink_hash(cell);
    if (up > 0.03 && h > 0.994) { deep = mix(deep, vec3f(0.92, 0.94, 1.0), select(0.35, select(0.6, 1.0, ink_hash(cell + floor(bones.eye.w * 1.5)) > 0.12), h > 0.9972)); }
    o = mix(o, deep, dark);
  }
  let near_sun = dot(normalize(vec3f(round.x * sqrt(max(1.0 - up * up, 0.0)), up, round.y * sqrt(max(1.0 - up * up, 0.0)))), bones.sun_dir.xyz);
  if (day > 0.3 && dark < 0.5) { o = mix(o, mix(vec3f(1.0, 0.78, 0.48), vec3f(1.0, 0.98, 0.86), high), select(select(0.0, 0.35, near_sun > 0.9955), 1.0, near_sun > 0.9988)); }
  if (up > 0.015 && up < 0.62 && LOOK_PUFFS > 0.0) {
    let go = floor(bones.eye.w * 1.2) / fine; let p = vec3f(round.x * 3.6 + go, up * 11.0, round.y * 3.6); let big = ink_noise3(p * 1.15); let cover = 1.0 - LOOK_PUFFS * mix(1.0, 0.8, dark) * (1.0 - smoothstep(0.35, 0.62, up));
    if (big > cover - 0.18) {
      let v = big * 0.80 + ink_noise3(p * 4.3 + 9.0) * 0.24; let head = ink_noise3((p + vec3f(0.0, 0.40, 0.0)) * 1.15) * 0.80 + 0.12;
      if (v > cover) { let k = clamp((v - head) * 3.4 + 0.5, 0.0, 0.999); let bright = mix(vec3f(0.38, 0.35, 0.52), mix(vec3f(1.0, 0.84, 0.62), vec3f(1.0, 0.99, 0.94), high), day); let dim = mix(vec3f(0.22, 0.21, 0.38), mix(vec3f(0.78, 0.48, 0.52), vec3f(0.68, 0.79, 0.90), high), day); o = mix(mix(dim, vec3f(0.08, 0.15, 0.36), dark), mix(bright, vec3f(0.22, 0.34, 0.58), dark), floor(k * 4.0) / 3.0); }
    }
  }
  return ink_linear(o);
}
/// Air between us and what is far, in steps: the mountains stand back.
fn look_air(c: vec3f, w: vec3f, haze: vec4f) -> vec3f {
  if (bones_what == BONES_SKY || look_own) { return c; } let high = smoothstep(0.28, 0.62, bones.sun_dir.y); let day = smoothstep(0.12, 0.55, ink_day());
  let far = 1.0 - exp(-max(distance(w, bones.eye.xyz) - 22.0, 0.0) / 190.0); let k = floor(far * 12.0) / 12.0;
  return mix(c, ink_linear(mix(mix(vec3f(0.22, 0.22, 0.40), mix(vec3f(0.90, 0.62, 0.52), vec3f(0.72, 0.82, 0.90), high), day), vec3f(0.10, 0.21, 0.44), look_dark())), k * 0.75);
}
//@page
fn look_page(q: Page) -> vec3f { let v = (q.uv - 0.5) * vec2f(1.0, 0.9); return q.c * (1.0 - 0.26 * smoothstep(0.22, 0.62, dot(v, v) * 1.6)); }
