shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;
// Jet ki aag: wohi asli shole ki tasveer, tez raftaar mein peeche khinchi hui, beech mein garm neeli safed dhaar.
// UV.x = 1 nozzle, 0 = aakhri sira
uniform sampler2D sheet : filter_linear;
uniform sampler2D noise : repeat_enable, filter_linear;
uniform float clock = 0.0;
float heat(vec2 uv, float f) {
	f = mod(f, 32.0);
	return texture(sheet, (vec2(mod(f, 8.0), floor(f / 8.0)) + clamp(uv, vec2(0.01), vec2(0.99))) / vec2(8.0, 4.0)).r;
}
void fragment() {
	float d = 1.0 - UV.x;
	float n = texture(noise, vec2(d * 0.55 - clock * 2.6, UV.y * 0.30 + clock * 0.11)).r - 0.5;
	float n2 = texture(noise, vec2(d * 1.5 - clock * 4.4, UV.y * 0.8)).g - 0.5;
	float y = (UV.y - 0.5) * 2.0 + (n * 0.55 + n2 * 0.22) * d;
	float f = clock * 58.0;
	vec2 uv = vec2(0.5 + y * 0.46, 1.0 - d * 0.92);
	float h = mix(heat(uv, floor(f)), heat(uv, floor(f) + 1.0), fract(f));
	float w = mix(0.52, 0.30, d) + 0.10 * sin(d * 9.0);
	float body = smoothstep(1.0, 0.0, abs(y) / max(w * 1.55, 0.01));
	h = (h * h * 1.6 + body * body * (0.62 + n2 * 1.3 + n * 0.8)) * smoothstep(1.0, 0.25, d) * COLOR.a;
	vec3 c = 1.0 - exp(-h * vec3(1.75, 0.52, 0.10) * (1.0 + h * 0.55));
	// nozzle ke paas neeli safed dhaar, us mein halke hire
	float core = exp(-pow(y / (0.20 * (1.0 - d * 0.7) + 0.02), 2.0)) * smoothstep(0.62, 0.0, d) * (0.80 + 0.28 * cos(d * 46.0));
	c = 1.0 - (1.0 - c) * (1.0 - clamp(vec3(0.62, 0.80, 1.0) * core * 0.9 * COLOR.a, 0.0, 1.0));
	COLOR = vec4(c, clamp(max(c.r, core) * 0.66, 0.0, 1.0) * COLOR.a);
}
