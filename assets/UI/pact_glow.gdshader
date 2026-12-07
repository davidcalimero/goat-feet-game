shader_type canvas_item;
render_mode unshaded;

uniform vec4 blessing_color : source_color = vec4(0.35, 1.0, 0.43, 1.0);
uniform vec4 curse_color : source_color = vec4(1.0, 0.15, 0.12, 1.0);
uniform bool blessing = false;
uniform bool curse = false;
uniform float card_width = 1.0;
uniform float intensity : hint_range(0.0, 1.0) = 0.0;
varying float border_x;

void vertex() {
	border_x = VERTEX.x / card_width;
}

void fragment() {
	vec4 tint = blessing ? blessing_color : curse_color;
	if (blessing && curse) {
		tint = mix(blessing_color, curse_color, smoothstep(0.48, 0.52, border_x));
	}
	float enabled = (blessing || curse) ? 1.0 : 0.0;
	COLOR = vec4(tint.rgb, COLOR.a * tint.a * intensity * enabled);
}
