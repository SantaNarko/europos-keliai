shader_type sky;
render_mode use_half_res_pass;

#include "res://shaders/common.gdshaderinc"

uniform vec3 top_day : source_color = vec3(0.11, 0.30, 0.70);
uniform vec3 hor_day : source_color = vec3(0.58, 0.72, 0.88);
uniform float dayf = 1.0;
uniform float golden = 0.0;
uniform float cover = 0.45;
uniform float overcast = 0.0;
uniform vec2 wind = vec2(0.0);

float fbm(vec2 p, int oct) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		if (i >= oct) {
			break;
		}
		v += a * vnoise(p);
		p = p * 2.03 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return v;
}

// Dangaus gradientas + debesys (brangiausia dalis – skaičiuojama pusine raiška)
vec3 base_sky(vec3 d, int oct, vec3 ldir, vec3 lcol, bool lon) {
	float h = d.y;
	vec3 top = mix(vec3(0.008, 0.015, 0.045), top_day, dayf);
	vec3 hor = mix(vec3(0.03, 0.045, 0.09), mix(hor_day, vec3(0.98, 0.58, 0.34), golden), dayf);
	top = mix(top, vec3(0.42, 0.45, 0.50) * max(dayf, 0.08), overcast * 0.85);
	hor = mix(hor, vec3(0.55, 0.57, 0.60) * max(dayf, 0.08), overcast * 0.85);
	vec3 col = mix(hor, top, pow(clamp(h, 0.0, 1.0), 0.42));
	if (h < 0.0) {
		col = mix(hor, hor * 0.55, clamp(-h * 5.0, 0.0, 1.0));
	}
	if (lon) {
		float sd = max(dot(d, ldir), 0.0);
		col += lcol * (pow(sd, 10.0) * 0.35 * dayf + pow(sd, 3.0) * 0.12 * golden);
	}
	if (h > 0.0) {
		vec2 uv = d.xz / (d.y + 0.10) * 1.4 + wind;
		float n = fbm(uv, oct);
		float cov = mix(cover, 0.98, overcast);
		float c = smoothstep(1.0 - cov, 1.0 - cov + 0.28, n);
		float thick = smoothstep(0.45, 1.0, n);
		vec3 lit = mix(vec3(1.0), vec3(1.0, 0.72, 0.55), golden);
		vec3 cc = mix(vec3(0.05, 0.06, 0.09), lit, dayf) * (1.0 - thick * 0.45);
		cc = mix(cc, cc * 0.6, overcast);
		col = mix(col, cc, c * smoothstep(0.0, 0.10, h) * 0.95);
	}
	return col;
}

void sky() {
	vec3 d = EYEDIR;
	if (AT_HALF_RES_PASS) {
		COLOR = base_sky(d, 4, LIGHT0_DIRECTION, LIGHT0_COLOR, LIGHT0_ENABLED);
	} else if (AT_CUBEMAP_PASS) {
		COLOR = base_sky(d, 2, LIGHT0_DIRECTION, LIGHT0_COLOR, LIGHT0_ENABLED);
	} else {
		vec3 col = HALF_RES_COLOR.rgb;
		if (LIGHT0_ENABLED) {
			float sd = max(dot(d, LIGHT0_DIRECTION), 0.0);
			float disc = smoothstep(0.9994, 0.9997, sd);
			col += LIGHT0_COLOR * disc * 18.0 * (1.0 - overcast * 0.9);
		}
		if (d.y > 0.0 && dayf < 0.6) {
			vec2 sp = d.xz / (d.y + 0.25) * 140.0;
			float st = step(0.9965, hash12(floor(sp)));
			float tw = 0.5 + 0.5 * hash12(floor(sp) + 3.0);
			col += vec3(st * tw) * (1.0 - dayf / 0.6) * (1.0 - overcast);
		}
		COLOR = col;
	}
}
