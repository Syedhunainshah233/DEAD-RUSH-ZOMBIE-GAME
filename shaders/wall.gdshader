shader_type canvas_item;
render_mode unshaded;
// Kamre aur surang ki deewar: camera ke saath thora sa peeche rehti hai, darwaze ke paas bahar ki roshni
uniform float cam = 0.0;
uniform float left = 0.0;
uniform float right = 1.0;
uniform float top = 716.0;           // tasveer ka oopar wala kinara
uniform vec2 tile = vec2(2560.0, 900.0);
uniform float gain = 1.15;
uniform bool fold = false;           // farsh ke neeche: tasveer ulti ho kar andhere mein ghul jati hai
uniform float band = 0.13;           // tasveer ke oopar ka saada hissa
varying vec2 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; }
void fragment() {
	vec2 p = vec2(w.x - cam * 0.42, w.y - top) / tile;
	float low = 0.0;
	if (fold) {
		low = max(p.y - 0.985, 0.0);
		float up = mod(-p.y, 2.0 * band);              // gehri surang ka khula utar: oopar sirf deewar ki patti, ulti tasveer nahi
		p.y = p.y < 0.0 ? (up < band ? up : 2.0 * band - up) : p.y;
		p.y = clamp(p.y < 0.985 ? p.y : 1.97 - p.y, 0.004, 0.985);
	}
	vec4 c = texture(TEXTURE, p);
	float inside = smoothstep(left - 260.0, left + 900.0, w.x) * (1.0 - smoothstep(right - 900.0, right + 260.0, w.x));
	COLOR = vec4(c.rgb * mix(vec3(1.83, 1.52, 1.30) * gain, vec3(gain), inside) * mix(1.0, 0.22, smoothstep(0.0, 0.30, low)), 1.0);
}
