shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
// ASLI AAG: tasveer 3D gas simulation se bani hai (tools/fire3d.py). Har khane mein sirf garmi hai,
// rang yahan camera ki film ki tarah banta hai: kam garmi laal, zyada narangi, bohat zyada peeli safed.
// R, G, B = teen alag shole. UV.y = 0 jahan jal rahi hai, 1 = nok.
uniform sampler2D sheet : filter_linear;
uniform float clock = 0.0;
uniform float pick : hint_range(0.0, 2.0) = 0.0;
uniform float flip = 1.0;
const vec2 GRID = vec2(8.0, 4.0);
float heat(vec2 uv, float f) {
	f = mod(f, 32.0);
	vec2 cell = vec2(mod(f, GRID.x), floor(f / GRID.x));
	vec3 c = texture(sheet, (cell + clamp(uv, vec2(0.008), vec2(0.992))) / GRID).rgb;
	return pick < 0.5 ? c.r : (pick < 1.5 ? c.g : c.b);
}
void fragment() {
	vec2 uv = vec2((UV.x - 0.5) * flip + 0.5, 1.0 - UV.y);
	float f = clock * 26.0 + pick * 11.0;
	float h = mix(heat(uv, floor(f)), heat(uv, floor(f) + 1.0), fract(f));
	h = h * h * mix(3.0, 1.5, UV.y) * COLOR.a * smoothstep(1.0, 0.70, UV.y);
	float g = max(h - 0.05, 0.0);                                   // kinare dhundle, saaf kata hua kinara nahi
	vec3 c = 1.0 - exp(-g * vec3(1.55, 0.46, 0.085) * (1.0 + g * 0.42));
	c *= mix(0.90, 1.0, g);
	// nok par aag dhuan ban jati hai: rang ghatta hai magar peeche ka manzar halka sa dhaanpti hai
	float soot = smoothstep(0.35, 1.0, UV.y) * h * 0.55;
	COLOR = vec4(c, clamp(c.r * 0.72 + soot * 0.35, 0.0, 1.0));
}
