shader_type spatial;

uniform sampler2D die_texture : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D die_normal : hint_normal, filter_linear_mipmap_anisotropic;
uniform float die_roughness : hint_range(0.0, 1.0) = 0.45;
uniform float progress : hint_range(0.0, 1.0) = 0.0;

varying vec3 die_position;
varying float die_height;

float hash_cell(vec3 cell) {
	return fract(sin(dot(cell, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float noise_at(vec3 position) {
	vec3 cell = floor(position);
	vec3 blend = smoothstep(vec3(0.0), vec3(1.0), fract(position));
	vec4 lower = vec4(hash_cell(cell), hash_cell(cell + vec3(1, 0, 0)),
			hash_cell(cell + vec3(0, 1, 0)), hash_cell(cell + vec3(1, 1, 0)));
	cell.z += 1.0;
	vec4 upper = vec4(hash_cell(cell), hash_cell(cell + vec3(1, 0, 0)),
			hash_cell(cell + vec3(0, 1, 0)), hash_cell(cell + vec3(1, 1, 0)));
	vec4 corners = mix(lower, upper, blend.z);
	return mix(mix(corners.x, corners.y, blend.x), mix(corners.z, corners.w, blend.x), blend.y);
}

void vertex() {
	die_position = VERTEX;
	die_height = (MODEL_MATRIX * vec4(VERTEX, 0.0)).y;
}

void fragment() {
	float grain = noise_at(die_position * 14.0);
	float edge = die_height + (grain - 0.5) * 0.26 - mix(-1.25, 1.04, progress);
	if (edge < 0.0) {
		discard;
	}
	float charred = smoothstep(0.025, 0.23, edge);
	ALBEDO = texture(die_texture, UV).rgb * mix(vec3(0.09, 0.055, 0.045), vec3(1.0), charred);
	NORMAL_MAP = texture(die_normal, UV).rgb;
	NORMAL_MAP_DEPTH = 0.32;
	ROUGHNESS = mix(0.9, die_roughness, charred);
	SPECULAR = 0.42;
	float ember = (1.0 - smoothstep(0.0, 0.11, edge)) * mix(0.55, 1.4, grain);
	EMISSION = mix(vec3(0.95, 0.08, 0.009), vec3(1.0, 0.56, 0.11), ember * 0.65) * ember;
}
