shader_type canvas_item;
render_mode unshaded;
// Dhuan ki ek musalsal lakeer. UV.y = yeh tukra kab nikla (is liye nakshaa dhuan ke saath behta hai).
// COLOR.r = umar (0 naya, 1 khatam), COLOR.a = zor. Gole golay oopar se roshan, neeche se andhere: asli dhuan ki tarah.
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform float seed = 0.0;
uniform vec4 tint : source_color = vec4(0.1, 0.1, 0.1, 0.7);
float puff(vec2 p) {
	vec2 q = p + (texture(noise, p * 0.55 + seed).rg - 0.5) * 0.34;
	return texture(noise, vec2(q.x * 0.40 + seed, q.y * 0.42)).r * 0.55 + texture(noise, vec2(q.x * 0.95 - seed, q.y * 1.0)).g * 0.30 + texture(noise, vec2(q.x * 2.3, q.y * 2.4 + seed)).b * 0.15;
}
void fragment() {
	vec2 p = UV;
	float side = (UV.x - 0.5) * 2.0;
	float age = COLOR.r;
	float n = puff(p);
	float lit = clamp((n - puff(p + vec2(-0.045, -0.03))) * 4.2 + 0.46 - side * 0.20, 0.0, 1.0);
	float edge = 1.0 - side * side;
	float dens = edge * 1.25 + (n - 0.52) * (1.5 + 1.9 * age) - age * 0.42;
	float a = smoothstep(0.06, 0.95 + 0.25 * age, dens);
	COLOR = vec4(tint.rgb * mix(0.55, 2.3, lit * lit), tint.a * a * smoothstep(1.0, 0.45, age) * COLOR.a);
}
