shader_type spatial;
render_mode cull_disabled;

#include "res://shaders/common.gdshaderinc"

uniform float snow = 0.0;
uniform float autumn = 0.0;

varying vec2 wp;
varying float hgt;
varying float ny;

void vertex() {
	wp = UV2;
	hgt = VERTEX.y;
	ny = NORMAL.y;
}

void fragment() {
	float n = vnoise(wp * 0.013) * 0.55 + vnoise(wp * 0.07) * 0.3 + vnoise(wp * 0.5) * 0.15;
	vec3 grass = mix(vec3(0.25, 0.40, 0.14), vec3(0.40, 0.53, 0.19), n);
	vec3 c = grass;
	float vd = length(VERTEX);
	float farm = COLOR.r;
	if (farm > 0.02) {
		vec2 rg = floor(wp / 1100.0);
		float ra = hash12(rg) * 3.1416;
		float cs = cos(ra);
		float sn = sin(ra);
		vec2 p = vec2(cs * wp.x + sn * wp.y, -sn * wp.x + cs * wp.y);
		vec2 fsz = vec2(70.0 + hash12(rg + 1.7) * 50.0, 40.0 + hash12(rg + 3.1) * 30.0);
		vec2 id = floor(p / fsz);
		vec2 f = fract(p / fsz);
		float r = hash12(id + rg * 13.0);
		vec3 fc = grass;
		if (r < 0.2) { fc = vec3(0.74, 0.64, 0.30); }
		else if (r < 0.34) { fc = vec3(0.40, 0.30, 0.20); }
		else if (r < 0.5) { fc = vec3(0.34, 0.50, 0.17); }
		else if (r < 0.6) { fc = vec3(0.56, 0.60, 0.28); }
		else if (r < 0.66) { fc = mix(vec3(0.85, 0.76, 0.14), vec3(0.34, 0.50, 0.17), autumn); }
		else if (r < 0.74) { fc = vec3(0.62, 0.54, 0.34); }
		float stp = sin((r > 0.5 ? p.x : p.y) * 1.9) * 0.5 + 0.5;
		fc *= 1.0 - smoothstep(280.0, 60.0, vd) * 0.1 * stp;
		float e = min(min(f.x, 1.0 - f.x) * fsz.x, min(f.y, 1.0 - f.y) * fsz.y);
		float hw = 1.5 + vd * 0.003;
		float hedge = 1.0 - smoothstep(hw * 0.55, hw, e);
		vec3 hc = hash12(id * 1.3 + 5.0) > 0.45 ? vec3(0.16, 0.28, 0.11) : grass * 0.9;
		fc = mix(fc, hc, hedge);
		fc *= 0.92 + 0.16 * vnoise(wp * 0.05);
		c = mix(c, fc, farm * 0.9);
	}
	c = mix(c, vec3(0.17, 0.29, 0.12) * (0.8 + 0.4 * n), COLOR.g);
	c = mix(c, c * vec3(1.25, 0.95, 0.6), autumn * 0.5);
	float slope = 1.0 - ny;
	c = mix(c, vec3(0.46, 0.44, 0.40) * (0.8 + 0.4 * n), smoothstep(0.22, 0.42, slope));
	c = mix(vec3(0.80, 0.74, 0.56), c, smoothstep(0.6, 2.0, hgt));
	float sn2 = max(smoothstep(260.0, 330.0, hgt + n * 40.0), snow) * smoothstep(0.55, 0.35, slope);
	c = mix(c, vec3(0.93, 0.95, 0.98), sn2);
	ALBEDO = c;
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
