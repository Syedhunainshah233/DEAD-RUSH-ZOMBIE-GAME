shader_type canvas_item;
render_mode unshaded;
// Garmi ki lehar: peeche ki tasveer hilti hai
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D noise : repeat_enable, filter_linear;
uniform float power = 1.0;
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float m = smoothstep(1.0, 0.25, length(q * vec2(1.0, 1.0)));
	vec2 n = vec2(texture(noise, vec2(UV.x * 0.55 + TIME * 0.30, UV.y * 0.8 + TIME * 0.55)).r, texture(noise, vec2(UV.x * 0.7 - TIME * 0.22, UV.y * 0.6 + TIME * 0.8)).g) - 0.5;
	COLOR = vec4(texture(screen, SCREEN_UV + n * 0.030 * m * power).rgb, m);
}
