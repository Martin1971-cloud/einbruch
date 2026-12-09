shader_type spatial;
render_mode diffuse_toon, specular_disabled, cull_disabled;   // wie die übrigen Wände (Toon-Licht, keine Spiegelung), beide Seiten zeichnen
// Vordere Wand (zur Straße): gerasterte Durchlässigkeit, sobald eine Figur im Gebäude ist.
// Pixel werden per Bayer-Matrix verworfen, der Rest bleibt undurchsichtig und im Tiefenpuffer.

uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform float ausblend = 0.0;   // Anteil der verworfenen Pixel (0 = normal, 1 = ganz durchlässig)
uniform float skala = 0.6;
uniform vec4 tint : source_color = vec4(1.0);   // Farbe für Teile ohne Textur (z. B. Fensterrahmen aus Holz)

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

void fragment() {
	if (ausblend > bayer(FRAGCOORD.xy)) {
		discard;
	}
	vec3 w = abs(normale_welt);
	vec3 c = texture(tex, welt.zy * skala).rgb * w.x + texture(tex, welt.xz * skala).rgb * w.y + texture(tex, welt.xy * skala).rgb * w.z;
	ALBEDO = c * tint.rgb;
	ROUGHNESS = 0.92;
}
