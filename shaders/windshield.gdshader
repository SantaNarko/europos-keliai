shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, specular_schlick_ggx;

#include "res://shaders/common.gdshaderinc"

uniform float rain = 0.0;
uniform float wiper_t = 0.0;      // valytuvų fazė (s)
uniform float wiper_on = 0.0;
uniform float period = 1.6;
uniform float sweep = 1.75;        // valytuvo mosto kampas (rad)
uniform vec2 ws_size = vec2(2.3, 1.1);
uniform vec2 piv1 = vec2(0.95, 0.04);
uniform vec2 piv2 = vec2(2.0, 0.04);
uniform float blade = 0.92;

varying vec3 lp;

void vertex() {
	lp = VERTEX;
}

float since_wipe(vec2 p, vec2 piv) {
	vec2 d = p - piv;
	if (length(d) > blade || d.y < -0.02) {
		return 1000.0;
	}
	float phi = atan(d.y, -d.x);
	if (phi < 0.0 || phi > sweep) {
		return 1000.0;
	}
	if (wiper_on < 0.5) {
		return 1000.0;
	}
	float w = 6.2831853 / period;
	float th0 = acos(clamp(1.0 - 2.0 * phi / sweep, -1.0, 1.0));
	float ph = mod(wiper_t * w, 6.2831853);
	float c1 = th0;
	float c2 = 6.2831853 - th0;
	float last = ph >= c2 ? c2 : (ph >= c1 ? c1 : c2 - 6.2831853);
	return (ph - last) / w;
}

void fragment() {
	vec2 p = vec2(lp.x + ws_size.x * 0.5, lp.y + ws_size.y * 0.5);
	float sw = min(since_wipe(p, piv1), since_wipe(p, piv2));
	vec2 g = p * vec2(26.0, 26.0);
	vec2 id = floor(g);
	vec2 f = fract(g) - 0.5;
	float h1 = hash12(id);
	float h2 = hash12(id + 7.3);
	vec2 off = vec2(hash12(id + 1.1), hash12(id + 2.2)) - 0.5;
	float r = 0.12 + 0.22 * hash12(id + 3.3);
	float dist = length(f - off * 0.5);
	float present = step(h1, rain * 0.75) * step(h2 * period * 1.4, sw);
	float drop = (1.0 - smoothstep(r * 0.6, r, dist)) * present;
	float rim = smoothstep(r * 0.3, r * 0.9, dist) * drop;
	ALBEDO = mix(vec3(0.05, 0.08, 0.11), vec3(0.75, 0.80, 0.85), drop * 0.6 + rim * 0.4);
	ALPHA = clamp(0.14 + drop * 0.5, 0.0, 0.9);
	ROUGHNESS = 0.04;
	METALLIC = 0.2;
	SPECULAR = 0.8;
}
