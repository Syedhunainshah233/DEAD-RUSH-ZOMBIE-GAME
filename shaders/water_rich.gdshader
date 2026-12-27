shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
// Paani: UV = satah se jagah (pixel). y manfi = satah se oopar (lehar ki jagah)
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec4 shallow : source_color;
uniform vec4 dark : source_color;
uniform vec4 foam : source_color;
void fragment() {
	float x = UV.x;
	float wave = sin(x * 0.021 + TIME * 1.9) * 3.0 + sin(x * 0.047 - TIME * 2.7) * 2.0 + (texture(noise, vec2(x * 0.0016 + TIME * 0.03, 0.3)).r - 0.5) * 9.0;
	float d = UV.y - wave;
	float n1 = texture(noise, vec2(x * 0.0021 + TIME * 0.035, UV.y * 0.0075 - TIME * 0.02)).g;
	float n2 = texture(noise, vec2(x * 0.0043 - TIME * 0.05, UV.y * 0.013 + 0.4)).b;
	float deep = clamp(d / 150.0, 0.0, 1.0);
	vec3 c = mix(shallow.rgb, dark.rgb, pow(deep, 0.65));
	float a = mix(0.62, 0.94, deep);
	// aks: satah se jitna neeche, screen mein utna hi oopar dekho
	float px = length(vec2(dFdy(UV.x), dFdy(UV.y)));
	vec2 up = SCREEN_UV - vec2((n1 - 0.5) * 0.016, 2.0 * d / max(abs(px), 0.001) * SCREEN_PIXEL_SIZE.y);
	vec3 mirror = texture(screen, clamp(up, vec2(0.002), vec2(0.998))).rgb;
	c = mix(c, mirror * vec3(0.70, 0.80, 0.80), (0.52 - 0.40 * deep) * step(0.0, d));
	vec3 under = texture(screen, SCREEN_UV + vec2((n2 - 0.5) * 0.010, (n1 - 0.5) * 0.008)).rgb;
	c = mix(under * mix(vec3(0.72, 0.84, 0.82), dark.rgb * 3.0, deep), c, a);
	a = 1.0;
	float glint = smoothstep(0.60, 0.80, n1 * 0.6 + n2 * 0.5) * (1.0 - deep);
	c += foam.rgb * glint * 0.30;
	float edge = smoothstep(5.0, 0.0, d) + smoothstep(0.46, 0.70, n2) * smoothstep(26.0, 2.0, d) * 0.75;
	c = mix(c, foam.rgb, clamp(edge, 0.0, 1.0) * 0.85);
	a = max(a, clamp(edge, 0.0, 1.0) * 0.9);
	COLOR = vec4(c, a * smoothstep(-1.5, 1.0, d));
}
