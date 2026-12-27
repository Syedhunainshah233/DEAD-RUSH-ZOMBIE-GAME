shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
// Khaai ki aag ki deewar: 3D gas simulation wale shole, daayen baayen jurti hui tasveer (2x8 khane, 16 waqt).
uniform sampler2D sheet : filter_linear;
uniform float clock = 0.0;
uniform float power = 1.0;
float heat(float x, float y, float f) {
	f = mod(f, 16.0);
	vec2 c = vec2(mod(f, 2.0), floor(f * 0.5));
	return texture(sheet, (c + vec2(clamp(fract(x), 0.002, 0.998), clamp(y, 0.01, 0.99))) / vec2(2.0, 8.0)).r;
}
void fragment() {
	float f = clock * 13.0;
	float h = mix(heat(UV.x, UV.y, floor(f)), heat(UV.x, UV.y, floor(f) + 1.0), fract(f));
	h = h * h * mix(1.7, 3.1, UV.y) * COLOR.a * power;
	vec3 c = 1.0 - exp(-h * vec3(1.55, 0.46, 0.085) * (1.0 + h * 0.42));
	COLOR = vec4(c, clamp(c.r * 0.70, 0.0, 1.0));
}
