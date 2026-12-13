shader_type canvas_item;
// Light in the palette (docs/ART.md, Color roles): every pixel under this
// shape turns into its lit color, looked up in a map of Endesga 32 colors,
// so the light never adds a color off the palette. Set the map with
// from_colors and to_colors (the same length, `count` entries); a color not
// in the map stays as it is.

uniform sampler2D screen_texture : hint_screen_texture, filter_nearest;
uniform vec3 from_colors[32];
uniform vec3 to_colors[32];
uniform int count = 0;

void fragment() {
	vec3 under = texture(screen_texture, SCREEN_UV).rgb;
	vec3 lit = under;
	float nearest = 1e9;
	for (int i = 0; i < count; i++) {
		vec3 d = under - from_colors[i];
		float distance = dot(d, d);
		if (distance < nearest) {
			nearest = distance;
			lit = to_colors[i];
		}
	}
	// The shape's own alpha: a mask lights only its opaque pixels.
	COLOR = vec4(lit, COLOR.a);
}
