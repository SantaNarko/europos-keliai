shader_type spatial;

#include "res://shaders/common.gdshaderinc"

uniform float night = 0.0;

varying vec3 lp;
varying vec3 ln;
varying vec3 sc;
varying float seed;
varying vec3 wall;

void vertex() {
	sc = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	lp = (VERTEX + vec3(0.5)) * sc;
	ln = NORMAL;
	seed = COLOR.a;
	wall = COLOR.rgb;
}

void fragment() {
	float style = floor(seed * 4.0);
	bool side_x = abs(ln.x) > 0.5;
	float u = side_x ? lp.z : lp.x;
	float face_w = side_x ? sc.z : sc.x;
	float y = lp.y;
	float vd = length(VERTEX);
	float near_f = 1.0 - smoothstep(60.0, 220.0, vd);
	// stiliaus parametrai: langelio plotis/aukštis ir lango kraštai
	vec2 cell = vec2(3.2, 3.3);
	vec4 wr = vec4(0.22, 0.78, 0.30, 0.80);
	vec3 base_c = wall;
	if (style < 0.5) {
		// plytos
		cell = vec2(3.0, 3.2);
		wr = vec4(0.30, 0.70, 0.30, 0.76);
		base_c = mix(wall, vec3(0.50, 0.24, 0.17), 0.75);
		float brick = hash12(floor(vec2(u / 0.5 + floor(y / 0.18) * 0.5, y / 0.18)));
		base_c *= 1.0 - near_f * (0.12 * brick);
		float mortar = step(0.85, fract(y / 0.18)) * near_f;
		base_c = mix(base_c, vec3(0.62, 0.58, 0.52), mortar * 0.5);
	} else if (style < 1.5) {
		// tinkas
		cell = vec2(3.4, 3.3);
		wr = vec4(0.26, 0.74, 0.28, 0.80);
		base_c = wall * (0.96 + 0.06 * vnoise(vec2(u, y) * 0.8));
	} else if (style < 2.5) {
		// stiklinis biurų pastatas
		cell = vec2(1.6, 3.6);
		wr = vec4(0.05, 0.95, 0.10, 0.94);
		base_c = mix(wall, vec3(0.30, 0.33, 0.36), 0.6);
	} else {
		// blokinis (plokštės)
		cell = vec2(3.6, 2.9);
		wr = vec4(0.16, 0.62, 0.34, 0.80);
		base_c = mix(wall, vec3(0.70, 0.70, 0.68), 0.5);
		float seam = max(step(0.97, fract(y / 2.9)), step(0.985, fract(u / 3.6)));
		base_c *= 1.0 - seam * 0.25 * near_f;
	}
	// centruojame langus fasade
	float cols = max(1.0, floor(face_w / cell.x));
	float cw = face_w / cols;
	vec2 g = vec2(u / cw, y / cell.y);
	vec2 f = fract(g);
	float ground = step(y, 4.2);
	float win = step(wr.x, f.x) * step(f.x, wr.y) * step(wr.z, f.y) * step(f.y, wr.w);
	float frame = step(wr.x - 0.04, f.x) * step(f.x, wr.y + 0.04) * step(wr.z - 0.05, f.y) * step(f.y, wr.w + 0.05) - win;
	// pirmas aukštas: vitrinos
	if (ground > 0.5) {
		float sf = fract(u / (cw * 2.0));
		win = step(0.08, sf) * step(sf, 0.92) * step(0.6, y) * step(y, 3.4);
		frame = 0.0;
	}
	float roof_band = step(sc.y - 0.7, y);
	float is_roof = step(0.5, ln.y);
	win *= (1.0 - roof_band) * (1.0 - is_roof) * step(-0.5, ln.y);
	frame *= (1.0 - roof_band) * (1.0 - is_roof);
	vec2 wid = floor(g) + vec2(seed * 913.0, ln.x * 7.0 + ln.z * 13.0);
	float r = hash12(wid);
	float lit = step(0.55, r);
	float curtain = step(0.75, hash12(wid + 4.2));
	vec3 glass = mix(vec3(0.07, 0.10, 0.14), vec3(0.42, 0.40, 0.36), curtain * 0.5);
	if (style > 1.5 && style < 2.5) {
		glass = vec3(0.10, 0.17, 0.24);
	}
	vec3 c = base_c;
	c = mix(c, vec3(0.88, 0.87, 0.84), frame * 0.85);
	c = mix(c, glass, win);
	c = mix(c, base_c * 0.45, roof_band * (1.0 - is_roof));
	if (is_roof > 0.5) {
		c = vec3(0.30, 0.30, 0.31) * (0.85 + 0.3 * vnoise(lp.xz * 0.3));
	}
	// purvas apačioje ir senėjimas
	c *= 0.82 + 0.18 * smoothstep(0.0, 5.0, y);
	c *= 0.93 + 0.07 * vnoise(vec2(u * 0.15, y * 0.05) + seed * 31.0);
	ALBEDO = c;
	ROUGHNESS = mix(0.88, 0.06, win);
	METALLIC = win * 0.6;
	SPECULAR = mix(0.3, 0.7, win);
	vec3 warm = mix(vec3(1.0, 0.78, 0.48), vec3(0.85, 0.9, 1.0), step(0.85, r));
	EMISSION = win * night * warm * (lit * 1.6 + ground * 1.2);
}
