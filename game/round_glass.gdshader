shader_type canvas_item;

uniform float diameter = 300.0;
varying vec2 local_position;

void vertex() {
	local_position = VERTEX;
}

void fragment() {
	vec2 offset = local_position / diameter - vec2(0.5);
	float radius = length(offset);
	COLOR.rgb *= 1.0 - 0.15 * smoothstep(0.34, 0.5, radius);
	COLOR.a *= 1.0 - smoothstep(0.5 - 1.0 / diameter, 0.5, radius);
}
