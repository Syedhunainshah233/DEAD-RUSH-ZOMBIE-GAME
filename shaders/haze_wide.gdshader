shader_type canvas_item;
render_mode unshaded;
// Aag wale ilaqe mein poori screen ke neeche garmi
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D noise : repeat_enable, filter_linear;
uniform float power = 0.0;
void fragment() {
	float m = smoothstep(0.18, 0.75, UV.y) * power;
	float n = texture(noise, vec2(UV.x * 1.4 + TIME * 0.05, UV.y * 1.8 + TIME * 0.42)).r - 0.5;
	COLOR = vec4(texture(screen, SCREEN_UV + vec2(n * 0.0085 * m, n * 0.004 * m)).rgb, 1.0);
}
