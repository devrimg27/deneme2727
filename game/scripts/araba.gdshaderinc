// Arabaların ortak ışığı: çevre resmi (tools/make_env.py) boyaya, cama ve metale yansır.
global uniform sampler2D car_env : filter_linear_mipmap, repeat_enable;
global uniform float car_env_gain;
global uniform float canli;
// Hava (scripts/hava.gd): x ıslaklık, y kar, z bulut, w yağmur
global uniform vec4 hava;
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
	c = mix(c, vec3(dot(c, vec3(0.3, 0.5, 0.2))) * vec3(0.96, 1.0, 1.04), hava.z * 0.8);
	c = mix(c, vec3(dot(c, vec3(0.3, 0.55, 0.15))) * vec3(0.99, 1.0, 1.02), 0.4); // mor gök boyayı morartmasın
	return c * c * 4.0 * (car_env_gain * mix(vec3(1.0), vec3(1.05, 0.95, 0.85), lamba) + lam * 0.16);
}

vec3 env_at(vec3 d, float lod) {
	return env_lod(env_uv(d), lod);
}

vec3 env_ref(vec3 eye, vec3 n, float rough) {
	return env_at(reflect(normalize(wp - eye), n), rough * 7.0);
}

// Sürücünün gördüğü ayna camı: arkada uzanan yol, şerit çizgisi, iki yanda binalar ve ağaçlar, üstünde gök.
// Cam sürücüye ayarlıdır: yer camın ortasından yana ve yukarı uzaklık, yolun ucu ortadadır.
vec3 ayna(vec3 ileri, vec2 yer) {
	vec3 sag = vec3(-ileri.z, 0.0, ileri.x);
	vec3 r = normalize(-ileri + sag * yer.x * 2.6 + vec3(0.0, yer.y * 2.2, 0.0));
	vec3 isik = env_at(vec3(0.0, 1.0, 0.0), 5.0) + car_env_gain * 0.3;
	float gri = dot(isik, vec3(0.3, 0.55, 0.15));
	float yan = dot(r, sag);
	float dag = step(wp.x, -290.0); // yayla yolu: bina yok, iki yan çam
	float kar = clamp(hava.y * (1.0 + dag * 1.5) * 2.5, 0.0, 1.0);
	float yol = dot(wp, ileri); // araba yürüdükçe manzara kayar
	if (r.y > 0.0) {
		vec3 c = isik * mix(vec3(1.5, 1.45, 1.35), vec3(0.95, 1.15, 1.45), smoothstep(0.0, 0.2, r.y));
		float ac = smoothstep(0.015, 0.2, abs(yan)); // yolun ucu açık, yanlara doğru yükselir
		float u = yan * 26.0 + (yan > 0.0 ? -1.0 : 1.0) * yol * 0.02 * ac;
		float k = fract(sin(floor(u) * 12.99) * 43758.5);
		float g = 0.004 + fwidth(r.y);
		c = mix(c, gri * mix(vec3(0.95, 0.82, 0.68), vec3(0.62, 0.62, 0.66), k), (1.0 - dag) * (1.0 - smoothstep(-g, g, r.y - ac * (0.07 + 0.09 * k))));
		float t = max(abs(sin(u * 1.9)), 0.8 * abs(sin(u * 2.7 + 1.0))); // yuvarlak ağaç tepeleri
		if (dag > 0.5) t = 1.6 * max(1.0 - 2.0 * abs(fract(u * 1.3) - 0.5), 0.9 - 1.8 * abs(fract(u * 0.9 + 0.3) - 0.5)) + 0.5; // sivri çamlar
		return mix(c, gri * mix(mix(vec3(0.26, 0.36, 0.15), vec3(0.14, 0.24, 0.13), dag), vec3(0.85, 0.9, 0.96), kar * 0.6) * (0.75 + 0.5 * min(t, 1.2)), 1.0 - smoothstep(-g, g * 2.0, r.y - ac * (0.03 + 0.045 * t)));
	}
	float t = 1.3 / max(-r.y, 0.004);
	float en = yan * t; // yerdeki noktanın yolun ortasından uzaklığı
	float g = fwidth(en);
	vec3 c = gri * mix(vec3(0.5, 0.5, 0.52), vec3(0.85, 0.8, 0.72), smoothstep(5.5, 5.5 + g, abs(en + 2.0)));
	float kes = smoothstep(0.45, 0.55, fract((yol - t) / 7.0));
	// Karda yol da beyazdır, yalnız teker izleri koyu kalır.
	float iz = 1.0 - smoothstep(0.25, 0.5 + g, abs(abs(abs(en + 2.0) - 1.9) - 0.75));
	c = mix(c, gri * vec3(1.15, 1.2, 1.26) * (1.0 - 0.28 * iz), kar);
	c += (1.0 - kar) * gri * 0.8 * kes * (1.0 - smoothstep(0.08, 0.1 + g, abs(en + 2.0))) * clamp(1.0 - g, 0.0, 1.0);
	return mix(c, gri * mix(vec3(0.7, 0.7, 0.72), vec3(1.0, 1.04, 1.1), kar), smoothstep(30.0, 200.0, t));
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
