shader_type canvas_item;

// 在圖的邊緣描一圈，用來標示對手
uniform vec4 outline_color : source_color = vec4(0.89, 0.33, 0.27, 1.0);
uniform float width = 2.0;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 color = texture(TEXTURE, UV);
	if (color.a < 0.5) {
		float edge = 0.0;
		for (int x = -1; x <= 1; x++) {
			for (int y = -1; y <= 1; y++) {
				vec2 neighbor = UV + vec2(float(x), float(y)) * TEXTURE_PIXEL_SIZE * width;
				edge = max(edge, texture(TEXTURE, clamp(neighbor, vec2(0.0), vec2(1.0))).a);
			}
		}
		color = vec4(outline_color.rgb, step(0.5, edge));
	}
	COLOR = color * tint;
}
