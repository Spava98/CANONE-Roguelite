shader_type canvas_item;
// Correzione dei colori per il daltonismo: le stesse matrici di index.html (feColorMatrix) applicate
// a tutto lo schermo. Le tre righe sono i coefficienti di R, G e B del colore in uscita.
uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform vec3 r_row = vec3(1.0, 0.0, 0.0);
uniform vec3 g_row = vec3(0.0, 1.0, 0.0);
uniform vec3 b_row = vec3(0.0, 0.0, 1.0);

void fragment() {
	vec3 c = texture(screen_tex, SCREEN_UV).rgb;
	COLOR = vec4(clamp(vec3(dot(r_row, c), dot(g_row, c), dot(b_row, c)), 0.0, 1.0), 1.0);
}
