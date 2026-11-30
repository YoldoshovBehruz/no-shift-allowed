shader_type canvas_item;

uniform vec4 outline_color : source_color = vec4(0.35, 0.95, 1.0, 0.95);
uniform float outline_enabled : hint_range(0.0, 1.0) = 1.0;

varying vec4 v_modulate;

void vertex() {
	v_modulate = COLOR;
}

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	if (base.a > 0.1 || outline_enabled < 0.5) {
		COLOR = base * v_modulate;
	} else {
		vec2 px = TEXTURE_PIXEL_SIZE;
		float neighbor_alpha = 0.0;
		vec2 offsets[4] = vec2[](
			vec2(px.x, 0.0),
			vec2(-px.x, 0.0),
			vec2(0.0, px.y),
			vec2(0.0, -px.y)
		);
		for (int i = 0; i < 4; i++) {
			vec2 uv = UV + offsets[i];
			if (uv.x >= 0.0 && uv.x <= 1.0 && uv.y >= 0.0 && uv.y <= 1.0) {
				neighbor_alpha = max(neighbor_alpha, texture(TEXTURE, uv).a);
			}
		}
		if (neighbor_alpha > 0.1) {
			COLOR = vec4(outline_color.rgb, outline_color.a * v_modulate.a);
		} else {
			COLOR = vec4(0.0);
		}
	}
}
