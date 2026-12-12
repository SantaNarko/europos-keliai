shader_type spatial;
render_mode cull_disabled;

#include "res://shaders/common.gdshaderinc"

uniform vec2 origin = vec2(0.0);
varying vec2 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz + origin;
}

void fragment() {
	vec2 p = wp * 0.08;
	float t = TIME * 0.6;
	float n1 = vnoise(p + vec2(t, t * 0.7));
	float n2 = vnoise(p * 2.3 - vec2(t * 0.8, t * 0.3));
	vec3 pert = (VIEW_MATRIX * vec4((n1 - 0.5) * 0.3, 0.0, (n2 - 0.5) * 0.3, 0.0)).xyz;
	NORMAL = normalize(NORMAL + pert);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(vec3(0.03, 0.16, 0.25), vec3(0.45, 0.60, 0.70), fres * 0.5);
	ROUGHNESS = 0.05;
	SPECULAR = 0.6;
}
