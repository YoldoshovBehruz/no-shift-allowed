shader_type canvas_item;

uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform vec4 vignette_color : source_color = vec4(0.95, 0.12, 0.18, 0.72);

void fragment() {
	vec2 centered = UV * 2.0 - vec2(1.0);
	float dist = length(centered);
	float edge = smoothstep(0.42, 1.15, dist);
	float alpha = edge * clamp(intensity, 0.0, 1.0) * vignette_color.a;
	COLOR = vec4(vignette_color.rgb, clamp(alpha, 0.0, 1.0));
}
