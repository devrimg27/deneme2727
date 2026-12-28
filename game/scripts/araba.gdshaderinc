// Arabaların ortak ışığı: çevre resmi (tools/make_env.py) boyaya, cama ve metale yansır.
global uniform sampler2D car_env : filter_linear_mipmap, repeat_enable;
global uniform float car_env_gain;
global uniform float canli;
#include "lamba.gdshaderinc"
varying vec3 lam;
varying vec3 wp;
varying vec3 wn;
varying flat float turn;

// Araba yol aldıkça yansıyan sokak da kayar (turn).
#define WORLD_VARYINGS wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = mat3(MODEL_MATRIX) * NORMAL; turn = (MODEL_MATRIX[3].x + MODEL_MATRIX[3].z) * 0.045; lam = sokak_isigi(wp, normalize(wn));

vec2 env_uv(vec3 d) {
	return vec2((atan(d.x, -d.z) + turn) / TAU + 0.5, acos(clamp(d.y, -1.0, 1.0)) / PI);
}

vec3 env_lod(vec2 q, float lod) {
	vec3 c = textureLod(car_env, q, lod).rgb;
	return c * c * 4.0 * (car_env_gain * mix(vec3(1.0), vec3(1.05, 0.95, 0.85), lamba) + lam * 0.16);
}

vec3 env_at(vec3 d, float lod) {
	return env_lod(env_uv(d), lod);
}

vec3 env_ref(vec3 eye, vec3 n, float rough) {
	return env_at(reflect(normalize(wp - eye), n), rough * 7.0);
}

float schlick(float c, float f0) {
	float k = 1.0 - clamp(c, 0.0, 1.0);
	float k2 = k * k;
	return f0 + (1.0 - f0) * k2 * k2 * k;
}

float ggx(float nh, float a) {
	float a2 = a * a;
	float d = nh * nh * (a2 - 1.0) + 1.0;
	return a2 / (PI * d * d);
}
