#version 320 es
#include <flutter/runtime_effect.glsl>
uniform vec2 u_size;
uniform float u_time;
uniform float u_mode;
uniform float u_scale;
uniform float u_warp;
uniform float u_contrast;
uniform float u_bands;
uniform float u_rotation;
uniform float u_lift;
uniform float u_softness;
uniform float u_grain;
uniform float u_vignette;
uniform float u_seed;
uniform float u_animate;
uniform float u_aSpeed;
uniform float u_aAmount;
uniform float u_aWaves;
uniform vec4 u_color1;
uniform vec4 u_color2;
uniform vec4 u_color3;
uniform vec4 u_color4;
uniform vec4 u_color5;
vec2 wp_hash2(vec2 p) {
  vec2 q = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
  return fract(sin(q) * 43758.5453) * 2.0 - 1.0;
}

float wp_hash1(vec2 p) {
  return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}


float wp_noise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = fract(p);
  vec2 u2 = f * f * (3.0 - 2.0 * f);
  return mix(
    mix(dot(wp_hash2(i), f),
        dot(wp_hash2(i + vec2(1.0, 0.0)), f - vec2(1.0, 0.0)), u2.x),
    mix(dot(wp_hash2(i + vec2(0.0, 1.0)), f - vec2(0.0, 1.0)),
        dot(wp_hash2(i + vec2(1.0, 1.0)), f - vec2(1.0, 1.0)), u2.x),
    u2.y);
}


float wp_fbm(vec2 p0) {
  vec2 p = p0;
  float a = 0.6;
  float s = 0.0;
  for (int i = 0; i < 3; i++) {
    s = s + a * wp_noise(p);
    p = p * 2.1;
    a = a * 0.42;
  }
  return s;
}


vec3 wp_pal(float t0) {
  float t = clamp(t0, 0.0, 1.0);
  vec3 c = mix(u_color1.rgb, u_color2.rgb, smoothstep(0.00, 0.46, t));
  c = mix(c, u_color3.rgb, smoothstep(0.44, 0.76, t));
  c = mix(c, u_color4.rgb, smoothstep(0.74, 0.93, t));
  c = mix(c, u_color5.rgb, smoothstep(0.92, 1.00, t));
  return c;
}

vec4 wallpaperMain(vec2 uv01) {
  vec2 res = max(u_size, vec2(1.0));

  vec2 fc = vec2(uv01.x * res.x, res.y - uv01.y * res.y);
  vec2 uv = (fc - 0.5 * res) / res.y;


  float soft = clamp(u_softness, 0.0, 1.0);
  float sc = u_scale * (1.05 - soft * 0.55);
  float wa = u_warp * (0.35 + soft * 0.7);
  float th = radians(u_rotation);



  vec2 uvw = uv;
  if (u_animate > 0.5) {
    float ts = u_time * u_aSpeed;
    uvw = uvw + u_aAmount * vec2(sin(ts + uv.y * u_aWaves),
                                      cos(ts * 0.77 + uv.x * u_aWaves));
  }
  vec2 p = vec2(cos(th) * uvw.x + sin(th) * uvw.y,
                    -sin(th) * uvw.x + cos(th) * uvw.y) * sc + vec2(u_seed);

  vec2 q = vec2(wp_fbm(p), wp_fbm(p + vec2(3.7, 1.3)));
  vec2 r = vec2(wp_fbm(p + wa * q + vec2(1.7, 9.2)),
                    wp_fbm(p + wa * q + vec2(8.3, 2.8)));
  float f = wp_fbm(p + wa * r);

  float t;
  if (u_mode < 0.5) {

    t = 0.46 + f * u_contrast * 1.9;
    float k = t - 0.78;
    if (k > 0.0) { t = 0.78 + k / (1.0 + k * 1.6); }
    t = pow(clamp(t, 0.0, 1.0), 1.35);
  } else {

    t = 0.5 + 0.5 * sin(f * 6.2831 * u_bands * 1.7 + u_seed * 2.0);
    t = pow(clamp(t, 0.0, 1.0), u_contrast);
    float k = t - 0.72;
    if (k > 0.0) { t = 0.72 + k / (1.0 + k * 0.6); }
  }

  vec3 col = wp_pal(t + u_lift);


  float d = length(uv * vec2(0.78, 0.52));
  col = col * mix(1.0, 1.0 - smoothstep(0.1, 1.25, d), clamp(u_vignette, 0.0, 1.0));



  float gs = 1500.0 / res.y;
  float g = wp_hash1(floor(fc * gs) + u_seed * 37.0);
  col = col + vec3((g - 0.5) * clamp(u_grain, 0.0, 1.0) * 0.34 * (0.22 + dot(col, vec3(0.333, 0.333, 0.333))));

  return vec4(max(col, vec3(0.0)), 1.0);
}

out vec4 fragColor;
void main(){ fragColor=wallpaperMain(FlutterFragCoord().xy/u_size); }