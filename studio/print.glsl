#version 300 es
precision highp float;
uniform sampler2D uPrev;
uniform vec2 uSize;
out vec4 outColor;
vec3 film(vec3 x) { x *= .46; return clamp((x * (2.51 * x + .03)) / (x * (2.43 * x + .59) + .14), 0., 1.); }
void main() {
  vec4 a = texelFetch(uPrev, ivec2(gl_FragCoord.xy), 0);
  vec3 c = pow(film(a.rgb / a.a), vec3(1. / 2.2));
  vec2 q = gl_FragCoord.xy / uSize - .5;
  outColor = vec4(c * (1. - dot(q, q) * .28), 1.);
}
