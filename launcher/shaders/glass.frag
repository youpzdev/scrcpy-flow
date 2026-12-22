#version 460 core
#include <flutter/runtime_effect.glsl>

precision highp float;

uniform vec2 uSize;
uniform vec2 uOrigin;
uniform vec2 uWindow;
uniform vec2 uCenter;
uniform float uRadius;
uniform float uBezel;
uniform float uDepth;
uniform float uFill;
uniform vec3 uDeep;
uniform vec3 uHigh;

out vec4 fragColor;

const float GAP = 10.0;
const float INDEX = 1.5;
const float RINGS = 3.1;

// ImageFilter.shader на винде не завелся, поэтому фон под стеклом считается второй раз, ебано, зато работает
vec3 scene(vec2 p) {
  float unit = uWindow.y / RINGS;
  float x = length(p - uCenter) / unit;
  float band = fract(x);
  float edge = smoothstep(0.0, 1.5 / unit, band);
  float shade = pow(1.0 - band, 1.9) * edge;
  float fade = exp(-x * 0.3) * smoothstep(0.0, 1.0, x);
  return mix(uDeep, uHigh, clamp(shade * fade, 0.0, 1.0));
}

float sdf(vec2 p, vec2 half_size, float r) {
  vec2 q = abs(p) - half_size + r;
  return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void main() {
  vec2 local = FlutterFragCoord().xy;
  if (uBezel <= 0.0) {
    fragColor = vec4(scene(local), 1.0);
    return;
  }

  vec2 half_size = uSize * 0.5;
  vec2 p = local - half_size;
  float dist = sdf(p, half_size, uRadius);
  float cover = clamp(0.5 - dist, 0.0, 1.0);
  float inside = max(-dist, 0.0);

  vec2 q = abs(p) - half_size + uRadius;
  vec2 outward = q.x > 0.0 && q.y > 0.0
      ? normalize(q)
      : (q.x > q.y ? vec2(1.0, 0.0) : vec2(0.0, 1.0));
  outward *= vec2(p.x < 0.0 ? -1.0 : 1.0, p.y < 0.0 ? -1.0 : 1.0);

  float t = clamp(inside / uBezel, 0.02, 1.0);
  float u = 1.0 - t;
  float u4 = u * u * u * u;
  float height = pow(1.0 - u4, 0.25);
  float slope = u * u * u * pow(1.0 - u4, -0.75) * uDepth / uBezel;
  float a = atan(slope);
  float b = asin(sin(a) / INDEX);
  float shift = (height * uDepth + GAP) * tan(a - b);

  vec3 color = scene(uOrigin + local - outward * shift);
  float grey = dot(color, vec3(0.2126, 0.7152, 0.0722));
  color = clamp(mix(vec3(grey), color, 1.25), 0.0, 1.0);
  color = mix(color, vec3(1.0), uFill);

  float facing = dot(outward, normalize(vec2(-0.45, -0.9)));
  float lamp = pow(abs(facing), 1.6) * (facing > 0.0 ? 1.0 : 0.6);
  float rim = exp(-pow((inside - 0.75) / 0.62, 2.0));
  float glow = exp(-pow(max(0.0, inside - 0.8) / 2.8, 2.0));
  color += vec3(rim * (0.05 + 0.34 * lamp) + glow * 0.05 * lamp);

  fragColor = vec4(min(color, vec3(1.0)), 1.0) * cover;
}
