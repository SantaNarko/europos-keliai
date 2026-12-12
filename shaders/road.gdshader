shader_type spatial;
render_mode cull_disabled;

#include "res://shaders/common.gdshaderinc"

// 0 greitkelis, 1 kelias, 2 sankryža (be linijų), 3 miesto gatvė, 4 šaligatvis/aikštė, 5 kelkraštis
uniform int kind = 0;
uniform float wet = 0.0;
uniform float zbias = 0.0;
uniform bool local_uv = false;
uniform float uv_w = 92.0;

void vertex() {
	if (local_uv) {
		UV = vec2(VERTEX.x / uv_w + 0.5, VERTEX.z);
	}
	POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	POSITION.z *= 1.0 + zbias * 0.00015;
}

void fragment() {
	vec2 uv = UV;
	float vd = length(VERTEX);
	float near_f = 1.0 - smoothstep(25.0, 140.0, vd);
	float big = vnoise(vec2(uv.x * 3.0, uv.y * 0.04));
	float mid = vnoise(vec2(uv.x * 16.0, uv.y * 0.6));
	float fine = vnoise(uv * vec2(140.0, 14.0)) * near_f;
	vec3 c;
	float rough = 0.9;
	if (kind == 4) {
		c = vec3(0.50, 0.49, 0.47) * (0.88 + 0.16 * mid + 0.1 * fine);
		float tile = max(step(0.95, fract(uv.y / 1.5)), step(0.95, fract(uv.x * 3.0)));
		c *= 1.0 - tile * 0.15 * near_f;
		rough = 0.85;
	} else if (kind == 5) {
		// kelkraštis: žvyras, pereinantis į žolę
		float gr = vnoise(vec2(uv.x * 8.0, uv.y * 1.2)) * 0.5 + fine * 0.5;
		vec3 gravel = vec3(0.40, 0.37, 0.33) * (0.8 + 0.35 * gr);
		vec3 grass = vec3(0.26, 0.36, 0.16) * (0.85 + 0.3 * mid);
		c = mix(grass, gravel, smoothstep(0.2, 0.6, uv.x + (mid - 0.5) * 0.35));
		rough = 0.95;
	} else {
		c = vec3(0.155, 0.155, 0.16) * (0.82 + 0.25 * big + 0.12 * mid + 0.2 * fine);
		// lopai
		float pt = step(0.78, vnoise(vec2(uv.x * 2.0, uv.y * 0.025) + 17.0));
		c = mix(c, c * 0.72, pt * 0.8);
		// ratų vėžės – tamsesnės ir glotnesnės
		float lanes = kind == 0 ? 4.0 : 2.0;
		float lx = fract(uv.x * lanes);
		float track = (1.0 - smoothstep(0.04, 0.10, abs(lx - 0.28))) + (1.0 - smoothstep(0.04, 0.10, abs(lx - 0.72)));
		if (kind == 2) {
			track = 0.0;
		}
		c *= 1.0 - track * 0.12;
		rough = 0.9 - track * 0.15;
		float m = 0.0;
		vec3 line_c = vec3(0.86, 0.86, 0.82);
		if (kind != 2) {
			m = max(m, step(abs(uv.x - 0.035), 0.012));
			m = max(m, step(abs(uv.x - 0.965), 0.012));
		}
		if (kind == 0) {
			m = max(m, step(abs(uv.x - 0.5), 0.008));
			float d = step(fract(uv.y / 12.0), 0.5);
			m = max(m, d * step(abs(uv.x - 0.25), 0.008));
			m = max(m, d * step(abs(uv.x - 0.75), 0.008));
		}
		if (kind == 1) {
			float d = step(fract(uv.y / 9.0), 0.45);
			m = max(m, d * step(abs(uv.x - 0.5), 0.012));
		}
		float worn = 0.75 + 0.25 * vnoise(uv * vec2(40.0, 1.5));
		c = mix(c, line_c, m * worn);
		rough = mix(rough, 0.6, m);
	}
	// šlapias kelias: tamsesnis ir blizgus
	c *= 1.0 - wet * 0.35;
	ALBEDO = c;
	ROUGHNESS = mix(rough, 0.08, wet * (0.6 + 0.4 * big));
	SPECULAR = 0.4 + wet * 0.3;
}
