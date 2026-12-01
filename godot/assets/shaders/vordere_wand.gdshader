shader_type spatial;
// Vordere Wand (zur Straße): pro Pixel wird verworfen, was zwischen Kamera und einer Figur liegt.
// Gerasterte (Bayer-) Transparenz: der Rest bleibt undurchsichtig und im Tiefenpuffer. Gleiche Regel wie GameData.ausschnitt_grad.

uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 figuren[8];
uniform vec3 kamera;
uniform float ausblend = 0.0;   // 0 = normal, 1 = Vorderwand ganz durchlässig (Figur ist im Gebäude)
uniform int anzahl = 0;
uniform float radius = 0.8;
uniform float skala = 0.6;

varying vec3 welt;
varying vec3 normale_welt;

void vertex() {
	welt = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normale_welt = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

float bayer(vec2 p) {
	int x = int(mod(p.x, 4.0));
	int y = int(mod(p.y, 4.0));
	float m[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return (m[y * 4 + x] + 0.5) / 16.0;
}

float verdeckung() {
	float v = 0.0;
	vec3 kam = kamera;
	for (int i = 0; i < 8; i++) {
		if (i >= anzahl) {
			break;
		}
		vec3 zu_f = figuren[i] - kam;
		float lf = length(zu_f);
		vec3 zu_w = welt - kam;
		if (length(zu_w) >= lf) {
			continue;
		}
		float t = clamp(dot(zu_w, zu_f) / (lf * lf), 0.0, 1.0);
		float d = length(welt - (kam + zu_f * t));
		v = max(v, clamp(1.0 - d / radius, 0.0, 1.0));
	}
	return v;
}

void fragment() {
	if (max(verdeckung(), ausblend) > bayer(FRAGCOORD.xy)) {
		discard;
	}
	vec3 w = abs(normale_welt);
	vec3 c = texture(tex, welt.zy * skala).rgb * w.x + texture(tex, welt.xz * skala).rgb * w.y + texture(tex, welt.xy * skala).rgb * w.z;
	ALBEDO = c;
	ROUGHNESS = 0.85;
}
