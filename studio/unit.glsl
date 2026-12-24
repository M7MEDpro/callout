#version 300 es
precision highp float;
precision highp int;

// A roof unit that needs a service, and the same one an hour later. There was
// nobody to photograph it, so the whole roof is a formula. One unit is a metre.

uniform vec2 uSize;
uniform int uFrame;
uniform float uClean;   // 0 before, 1 after
uniform sampler2D uPrev;
out vec4 outColor;
#define PI 3.14159265

float hash(vec3 p) { p = fract(p * vec3(.1031, .1030, .0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float noise(vec3 p) {
  vec3 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f);
  return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
             mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float fbm(vec3 p) { return noise(p) * .5 + noise(p * 2.1 + 7.) * .27 + noise(p * 4.3 + 3.) * .15 + noise(p * 8.7) * .08; }
float box(vec3 p, vec3 b, float r) { vec3 q = abs(p) - b + r; return length(max(q, 0.)) + min(max(q.x, max(q.y, q.z)), 0.) - r; }
float cap(vec3 p, vec3 a, vec3 b, float r) { vec3 pa = p - a, ba = b - a; return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0., 1.)) - r; }
mat2 rot(float a) { float c = cos(a), s = sin(a); return mat2(c, -s, s, c); }

const vec3 H = vec3(.52, .40, .46);
const float TOP = .92, HOLE = .37;

void add(inout vec2 r, float d, float m) { if (d < r.x) r = vec2(d, m); }

float leaf(vec3 p, vec3 c, float a, float s) {
  p -= c; p.xz *= rot(a); p.xy *= rot(.35 * sin(a * 3.)); p.y -= p.x * p.x * 2.2 * sin(a * 5.);
  vec2 q = vec2(length(p.xz * vec2(1., 2.1 + p.x * 3.)) - s, abs(p.y) - .0012);
  return (min(max(q.x, q.y), 0.) + length(max(q, 0.))) * .55;
}

// 1 roof 2 wall 3 paint 4 coil 5 dark 6 wire 7 blade 8 copper 9 foam 10 leaf 11 plate 12 tag 13 coping 14 steel
vec2 map(vec3 p) {
  vec2 r = vec2(p.y - .006 * fbm(p * 19.), 1.);
  add(r, p.z + 1.75, 2.);
  add(r, box(p - vec3(0., 1.62, -1.75), vec3(9., .05, .16), .015), 13.);
  vec3 q = p - vec3(0., TOP - H.y, 0.);
  float outer = box(q, H, .035);
  if (outer < .12) {
    float shell = max(outer, -box(q, H - .022, .02));
    // The round opening in the lid.
    float hole = length(q.xz) - HOLE;
    shell = max(shell, -max(hole, .25 - q.y));
    // Louvred sides, between solid corner posts.
    vec3 a = abs(q);
    bool front = a.z / H.z > a.x / H.x;
    float along = front ? q.x : q.z, half_ = front ? H.x : H.z;
    float window = max(abs(along) - half_ + .075, abs(q.y + .015) - .30);
    if (front && q.z > 0.) window = max(window, along - .17);
    float depth = front ? H.z - a.z : H.x - a.x;
    if (window < .05) {
      shell = max(shell, -max(window, depth - .04));
      float k = .034, y = q.y + .015, s = mod(y, k) - k * .5;
      float slat = max(abs(s - (depth - .018) * .75) - .0032, max(window, abs(depth - .016) - .016));
      shell = min(shell, slat * .72);
    }
    add(r, shell, 3.);
    add(r, box(q, vec3(H.x - .055, H.y - .06, H.z - .055), .02) > 0. ? box(q - vec3(0., -.05, 0.), vec3(H.x - .05, .31, H.z - .05), .01) : 1., 4.);
    if (q.y > .1) {
      float R = length(q.xz);
      float ring = abs(mod(R + .004, .043) - .0215);
      float w = max(length(vec2(ring, q.y - H.y - .012)) - .0036, R - HOLE - .02);
      float an = atan(q.z, q.x), sec = PI / 4.;
      vec2 u = R * vec2(cos(mod(an, sec) - sec * .5), sin(mod(an, sec) - sec * .5));
      w = min(w, max(length(vec2(u.y, q.y - H.y - .004)) - .0045, R - HOLE - .03));
      w = min(w, max(length(q.xz) - .062, abs(q.y - H.y - .008) - .009));
      add(r, w, 6.);
      vec3 f = q - vec3(0., .29, 0.);
      add(r, max(length(f.xz) - .07, abs(f.y) - .05), 5.);
      float third = 2. * PI / 3., g = mod(an + .5, third) - third * .5;
      vec3 b = vec3(R * cos(g), f.y, R * sin(g));
      b.yz *= rot(.42);
      add(r, max(max(abs(b.y) - .004, abs(b.z) - .105 - b.x * .16), max(R - .345, .05 - R)) * .8, 7.);
    }
    // The access panel's screws, and the maker's plate.
    vec3 s = vec3(abs(q.x - .335) - .115, abs(q.y + .015) - .27, q.z - H.z);
    add(r, max(length(s.xy) - .011, abs(s.z) - .005), 14.);
    add(r, box(q - vec3(.335, .16, H.z), vec3(.085, .055, .003), .002), 11.);
    // A seam round the panel.
    float seam = abs(box(vec3(q.xy - vec2(.335, -.015), 0.), vec3(.142, .302, 1.), .01));
    if (q.z > H.z - .01 && seam < .0022 && r.y == 3.) r = vec2(r.x + .003, 3.);
  } else add(r, outer - .06, 3.);
  for (float x = -.36; x < .5; x += .72) add(r, box(p - vec3(x, .06, 0.), vec3(.05, .06, .56), .008), 14.);

  // Pipes, off to the wall.
  vec3 o = vec3(.52, .30, .12);
  float c = min(cap(p, o, vec3(.70, .30, .12), .011), cap(p, vec3(.70, .30, .12), vec3(.74, .09, .02), .011));
  add(r, min(c, cap(p, vec3(.74, .09, .02), vec3(.80, .07, -1.8), .011)), 8.);
  vec3 e = vec3(0., .055, .07);
  add(r, min(min(cap(p, o + e, vec3(.72, .355, .19), .029), cap(p, vec3(.72, .355, .19), vec3(.86, .10, .04), .029)), cap(p, vec3(.86, .10, .04), vec3(.92, .08, -1.8), .029)) - .002 * noise(p * 60.), 9.);

  if (uClean < .5) {
    if (p.y > .88 && p.y < 1.) for (float i = 0.; i < 11.; i++) {
      float a = i * 2.4 + .4, d = .07 + .33 * hash(vec3(i, 3., 7.));
      add(r, leaf(p, vec3(cos(a) * d, TOP + .021 + .006 * hash(vec3(i)), sin(a) * d), a * 1.7, .032 + .018 * hash(vec3(i, 1., 2.))), 10.);
    }
    if (p.y < .05) for (float i = 0.; i < 13.; i++) {
      vec3 at = vec3(-1.05 + 2.1 * hash(vec3(i, 9., 1.)), .013, .55 + .75 * hash(vec3(i, 2., 5.)));
      add(r, leaf(p, at, i * 2.1, .034 + .016 * hash(vec3(i, 4., 4.))), 10.);
    }
  } else {
    // The service tag, wired to the grille.
    vec3 t = p - vec3(-.16, .62, H.z + .012); t.xy *= rot(.09);
    add(r, max(box(t, vec3(.065, .10, .0016), .001), .011 - length(t.xy - vec2(0., .08))), 12.);
  }
  return r;
}
vec3 normal(vec3 p) { vec2 k = vec2(1., -1.); float e = .0006; return normalize(k.xyy * map(p + k.xyy * e).x + k.yyx * map(p + k.yyx * e).x + k.yxy * map(p + k.yxy * e).x + k.xxx * map(p + k.xxx * e).x); }

uint seed;
float rnd() { seed = seed * 747796405u + 2891336453u; uint w = ((seed >> ((seed >> 28u) + 4u)) ^ seed) * 277803737u; return float((w >> 22u) ^ w) / 4294967296.; }
vec3 ball() { float a = rnd() * 2. * PI, z = rnd() * 2. - 1., r = sqrt(max(0., 1. - z * z)); return vec3(r * cos(a), r * sin(a), z); }

float march(vec3 o, vec3 d, float far, out float m) {
  float t = 0.; m = 0.;
  for (int i = 0; i < 260 && t < far; i++) {
    vec2 h = map(o + d * t);
    if (h.x < .0004 + t * .00012) { m = h.y; return t; }
    t += h.x * .8;
  }
  return -1.;
}
const vec3 SUN = normalize(vec3(-.62, .78, .56));
vec3 sky(vec3 d) { float h = clamp(d.y, 0., 1.); return mix(vec3(.86, .90, .95), vec3(.30, .50, .82), pow(h, .55)) * 1.15; }

// Colour, shine and roughness of what was hit.
void skin(float m, vec3 p, vec3 n, out vec3 c, out float shine, out float rough) {
  shine = .04; rough = .5;
  float dirt = uClean < .5 ? 1. : .03;
  float grime = smoothstep(.38, .72, fbm(p * vec3(5., 2.2, 5.)));
  if (m < 1.5) { float g = fbm(p * 34.); c = mix(vec3(.17, .165, .16), vec3(.34, .33, .31), g * g * 1.7); c *= .86 + .3 * fbm(p * 1.7); if (abs(mod(p.x + .55, 1.1) - .55) > .543) c *= .55; rough = .9; }
  else if (m < 2.5) {
    vec2 u = p.xy / vec2(.24, .083); u.x += .5 * mod(floor(u.y), 2.); vec2 f = abs(fract(u) - .5);
    float id = hash(vec3(floor(u), 3.)); c = mix(vec3(.40, .23, .17), vec3(.54, .34, .25), id) * (.8 + .4 * fbm(p * 26.));
    c = mix(c, vec3(.55, .52, .48), smoothstep(.462, .478, max(f.x, f.y * .98 - .02 + .02))); if (f.y > .43) c = vec3(.53, .50, .46); rough = .9;
  }
  else if (m < 3.5) {
    c = vec3(.70, .70, .665);
    float run = smoothstep(.52, .8, noise(vec3(p.x * 26., p.y * 1.6, p.z * 26.))) * smoothstep(.12, .9, TOP - p.y + .25);
    c = mix(c, vec3(.37, .30, .22), dirt * clamp(grime * .8 + run * .5, 0., .9));
    c = mix(c, vec3(.34, .15, .07), dirt * smoothstep(.62, .78, fbm(p * 9. + 4.)) * .8);
    rough = mix(.28, .6, dirt * grime); shine = .05;
  }
  else if (m < 4.5) { float f = .75 + .25 * step(.5, fract((abs(n.x) > .5 ? p.z : p.x) * 170.)); c = mix(vec3(.60, .62, .64) * f, vec3(.23, .175, .115) * (.6 + .8 * fbm(p * 40.)), uClean < .5 ? .93 : 0.); }
  else if (m < 5.5) c = vec3(.05);
  else if (m < 6.5) { c = mix(vec3(.13), vec3(.30, .19, .12), dirt * .7 * step(.45, noise(p * 40.))); rough = .35; }
  else if (m < 7.5) { c = mix(vec3(.30, .31, .32), vec3(.24, .19, .13), dirt * .8); rough = .4; }
  else if (m < 8.5) { c = mix(vec3(.93, .52, .34), vec3(.40, .33, .25), dirt * .6 * grime); shine = .7; rough = .25; }
  else if (m < 9.5) { c = vec3(.045); rough = .85; }
  else if (m < 10.5) { float h = hash(floor(p * 9.)); c = mix(vec3(.45, .22, .06), vec3(.60, .43, .10), h) * (.7 + .5 * noise(p * 90.)); }
  else if (m < 11.5) {
    vec2 u = p.xy - vec2(.335, .68); c = vec3(.72, .73, .74);
    if (abs(fract(u.y * 62.) - .5) < .16 && abs(u.x) < .066 - .03 * hash(vec3(floor(u.y * 62.))) && u.y < .03) c = vec3(.12);
    if (u.y > .034) c = vec3(.10, .15, .36); shine = .2; rough = .3; c = mix(c, vec3(.35, .28, .2), dirt * .4 * grime);
  }
  else if (m < 12.5) {
    vec3 t = p - vec3(-.16, .62, H.z + .012); t.xy *= rot(.09); c = vec3(.95, .72, .12);
    if (t.y > .045 && t.y < .062 && abs(t.x) < .045) c = vec3(.12, .15, .38);
    if (t.y < .03 && t.y > -.085 && abs(fract(t.y * 42.) - .5) < .07 && abs(t.x) < .05) c = vec3(.25, .27, .42);
    vec2 v = t.xy - vec2(.0, -.028); if (min(cap(vec3(v, 0.), vec3(-.026, .0, 0.), vec3(-.007, -.022, 0.), .0032), cap(vec3(v, 0.), vec3(-.007, -.022, 0.), vec3(.032, .028, 0.), .0032)) < 0.) c = vec3(.10, .14, .46);
  }
  else if (m < 13.5) c = vec3(.50, .49, .47) * (.75 + .4 * fbm(p * 8.));
  else { c = mix(vec3(.46, .47, .48), vec3(.33, .24, .17), dirt * grime); shine = .3; rough = .4; }
  c = pow(c, vec3(1.35));
}

void main() {
  seed = uint(gl_FragCoord.x) * 1973u + uint(gl_FragCoord.y) * 9277u + uint(uFrame) * 26699u + 1u;
  rnd(); rnd();
  vec2 uv = (gl_FragCoord.xy + vec2(rnd(), rnd()) - .5 * uSize) / uSize.y;
  // Held by hand, so the two were not taken from quite the same place.
  vec3 ro = vec3(-1.12, 1.62, 2.05) + (uClean > .5 ? vec3(.05, .02, -.03) : vec3(0.)), at = vec3(.10, .57, 0.);
  vec3 w = normalize(at - ro), u = normalize(cross(w, vec3(0., 1., 0.))), v = cross(u, w);
  vec3 rd = normalize(uv.x * u + uv.y * v + 1.2 * w);
  float fp = length(at - ro) - .35; vec3 focus = ro + rd * fp / dot(rd, w);
  float la = rnd() * 2. * PI, lr = sqrt(rnd()) * .006; ro += (u * cos(la) + v * sin(la)) * lr; rd = normalize(focus - ro);

  vec3 sum = vec3(0.), thr = vec3(1.);
  for (int b = 0; b < 4; b++) {
    float m, t = march(ro, rd, 14., m);
    if (t < 0.) { sum += thr * sky(rd); break; }
    vec3 p = ro + rd * t, n = normal(p), c; float shine, rough;
    if (dot(n, rd) > 0.) n = -n;
    skin(m, p, n, c, shine, rough);
    vec3 off = p + n * .0016;
    float metal = step(.6, shine);
    vec3 sun = normalize(SUN + ball() * .012);
    float k, nl = max(dot(n, sun), 0.);
    if (nl > 0. && march(off, sun, 6., k) < 0.) {
      vec3 h = normalize(sun - rd);
      float sp = pow(max(dot(n, h), 0.), mix(260., 14., rough)) * mix(7., .5, rough) * (shine + .02);
      sum += min(thr * vec3(3.9, 3.55, 3.05) * nl * (c * (1. - metal * .8) + mix(vec3(1.), c, metal) * sp), vec3(9.));
    }
    float fr = shine + (1. - shine) * pow(1. - max(dot(-rd, n), 0.), 5.) * (1. - rough);
    if (rnd() < fr) { rd = normalize(reflect(rd, n) + ball() * rough * rough); if (dot(rd, n) < 0.) rd = reflect(rd, n); thr *= mix(vec3(1.), c, metal); }
    else { rd = normalize(n + ball() * .9995); thr *= c * (1. - metal); }
    ro = off;
  }
  outColor = texelFetch(uPrev, ivec2(gl_FragCoord.xy), 0) + vec4(sum, 1.);
}
