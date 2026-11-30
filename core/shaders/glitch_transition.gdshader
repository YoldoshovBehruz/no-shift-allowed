shader_type canvas_item;

uniform float progress : hint_range(0.0, 1.0) = 0.0;

float hash11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

void fragment() {
	vec2 uv = UV;
	float band = floor(uv.y * 36.0);
	float rnd = hash11(band + floor(TIME * 24.0) * 0.37);
	float slice_threshold = progress * 1.15;
	float shift = (rnd - 0.5) * 0.18 * sin(progress * 3.14159265);
	float shifted_x = fract(uv.x + shift);

	float mask = step(rnd * 0.65, slice_threshold);
	float solid = smoothstep(0.55, 0.98, progress);
	float alpha = clamp(max(mask * step(0.01, progress), solid), 0.0, 1.0);

	vec3 glitch_col = vec3(0.05, 0.04, 0.08);
	if (progress > 0.02 && progress < 0.96 && rnd > 0.78) {
		glitch_col = mix(vec3(0.95, 0.25, 0.55), vec3(0.45, 0.95, 1.0), step(0.5, fract(shifted_x * 7.0)));
	}

	COLOR = vec4(glitch_col, alpha);
}
