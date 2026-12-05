shader_type spatial;
// Röntgen-Kreis: Wände, die zwischen Kamera und Figur stehen, werden auf dem Bild um die Figur per Dither durchlässig.
// Die Prüfung läuft auf dem Bild, nicht im Grundriss: bei der schrägen Kamera lägen sonst Wände weit weg von der Figur auf der Linie.
// Wände hinter der Figur und Wände weit weg bleiben voll sichtbar. Die Vorderwand hat ihren eigenen Shader.
render_mode cull_disabled, diffuse_toon, specular_disabled;

uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 spieler_pos = vec3(0.0);
uniform float radius = 0.12;   // Radius des Kreises, Anteil der Bildhöhe
uniform float falloff = 0.05;  // weicher Übergang, Anteil der Bildhöhe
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

void fragment() {
	// Mitte des Kreises: Körpermitte der Figur auf dem Bild (Pixel).
	vec3 mitte = spieler_pos + vec3(0.0, 1.0, 0.0);
	vec4 clip = PROJECTION_MATRIX * VIEW_MATRIX * vec4(mitte, 1.0);
	vec2 ndc = clip.xy / clip.w;
	vec2 mitte_px = vec2(ndc.x * 0.5 + 0.5, 0.5 - ndc.y * 0.5) * VIEWPORT_SIZE;
	// Nur Wände, die vor der Figur liegen, werden durchlässig. Dahinter bleibt alles sichtbar.
	bool vor_figur = distance(welt, CAMERA_POSITION_WORLD) < distance(mitte, CAMERA_POSITION_WORLD) - 0.3;
	float r = radius * VIEWPORT_SIZE.y;
	float dist = distance(FRAGCOORD.xy, mitte_px);
	float anteil = vor_figur ? clamp((dist - r) / (falloff * VIEWPORT_SIZE.y), 0.0, 1.0) : 1.0;
	if (anteil < bayer(FRAGCOORD.xy)) {
		discard;
	}
	vec3 w = abs(normale_welt);
	vec3 c = texture(tex, welt.zy * skala).rgb * w.x + texture(tex, welt.xz * skala).rgb * w.y + texture(tex, welt.xy * skala).rgb * w.z;
	ALBEDO = c;
	ROUGHNESS = 0.92;
}
