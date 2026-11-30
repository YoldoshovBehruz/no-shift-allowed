shader_type canvas_item;

// Screen texture for background/tilemap post-processing (WebGL / Compatibility safe).
uniform sampler2D screen_texture : hint_screen_texture, filter_nearest;

// 0.0 = Pure untouched Pastel, 1.0 = Clean indigo-crimson Dark background tone.
uniform float dark_amount : hint_range(0.0, 1.0) = 0.0;

// Brief 0.15s chromatic aberration spike on Shift or Dash.
uniform float aberration_strength : hint_range(0.0, 0.05) = 0.0;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 col;

	if (aberration_strength > 0.0005) {
		vec2 offset = (uv - vec2(0.5)) * aberration_strength * 2.0;
		float r = texture(screen_texture, clamp(uv + offset, vec2(0.0), vec2(1.0))).r;
		float g = texture(screen_texture, uv).g;
		float b = texture(screen_texture, clamp(uv - offset, vec2(0.0), vec2(1.0))).b;
		col = vec3(r, g, b);
	} else {
		col = texture(screen_texture, uv).rgb;
	}

	// Clean color-tone shift for background in DARK phase (no dark film, no scanlines, no vignette).
	vec3 dark_tone = col * vec3(0.68, 0.44, 0.85);
	vec3 final_col = mix(col, dark_tone, dark_amount);

	COLOR = vec4(clamp(final_col, vec3(0.0), vec3(1.0)), 1.0);
}
