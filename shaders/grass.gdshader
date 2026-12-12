shader_type spatial;
render_mode cull_disabled, diffuse_burley;

#include "res://shaders/common.gdshaderinc"

uniform float snow = 0.0;
uniform float autumn = 0.0;
varying vec3 wpos;
varying float tint;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	tint = COLOR.r;
	float sway = sin(TIME * 1.7 + wpos.x * 0.35 + wpos.z * 0.27) * 0.12 + sin(TIME * 3.1 + wpos.x * 1.3) * 0.03;
	VERTEX.x += sway * UV.y * UV.y;
	VERTEX.z += sway * 0.6 * UV.y * UV.y;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	// kelios žolės smilgos ant vieno keturkampio
	float x = UV.x * 7.0;
	float id = floor(x);
	float fx = fract(x) - 0.5;
	float h = 0.55 + 0.45 * hash12(vec2(id, 3.1));
	float w = (1.0 - UV.y / h) * 0.42;
	if (abs(fx + (hash12(vec2(id, 7.7)) - 0.5) * 0.3 * UV.y) > w || UV.y > h) {
		discard;
	}
	vec3 base = vec3(0.16, 0.26, 0.09);
	vec3 tip = mix(vec3(0.42, 0.55, 0.20), vec3(0.62, 0.58, 0.28), tint);
	vec3 c = mix(base, tip, UV.y);
	c = mix(c, c * vec3(1.35, 1.0, 0.55), autumn * 0.6);
	c = mix(c, vec3(0.9, 0.92, 0.95), snow * 0.8);
	ALBEDO = c;
	ROUGHNESS = 0.9;
	SPECULAR = 0.15;
	BACKLIGHT = vec3(0.25, 0.3, 0.12);
}
