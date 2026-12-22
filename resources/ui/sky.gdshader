shader_type canvas_item;

// 同一張背景調成不同時段：0 白天、1 黃昏、2 入夜、3 深夜
uniform float hour : hint_range(0.0, 3.0) = 0.0;
// 星星對齊背景圖的像素格
uniform vec2 star_grid = vec2(237.0, 133.0);

const float SATURATION[4] = { 1.0, 0.5, 0.55, 0.35 };
const vec3 SKY_TINT[4] = { vec3(1.0), vec3(0.62, 0.45, 0.75), vec3(0.40, 0.38, 0.64), vec3(0.17, 0.23, 0.44) };
const vec3 LAND_TINT[4] = { vec3(1.0), vec3(0.90, 0.50, 0.45), vec3(0.50, 0.39, 0.54), vec3(0.17, 0.23, 0.44) };
const vec3 LIFT[4] = { vec3(0.0), vec3(0.03, 0.0, 0.05), vec3(0.02, 0.02, 0.05), vec3(0.0, 0.005, 0.03) };

vec3 grade(vec3 color, int i, float height) {
	float luma = dot(color, vec3(0.299, 0.587, 0.114));
	return mix(vec3(luma), color, SATURATION[i]) * mix(SKY_TINT[i], LAND_TINT[i], height) + LIFT[i];
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec3 source = texture(TEXTURE, UV).rgb;
	int from = int(clamp(floor(hour), 0.0, 2.0));
	vec3 color = mix(grade(source, from, UV.y), grade(source, from + 1, UV.y), hour - float(from));

	vec2 cell = floor(UV * star_grid);
	bool is_clear_sky = source.b - source.r > 0.22 && UV.y < 0.44;
	if (is_clear_sky && hash(cell) > 0.9955) {
		float twinkle = 0.65 + 0.35 * sin(TIME * 1.3 + hash(cell + 7.0) * 6.28);
		color += vec3(0.75, 0.82, 1.0) * smoothstep(1.5, 2.6, hour) * twinkle * (0.35 + 0.65 * hash(cell + 3.0));
	}
	COLOR = vec4(color, 1.0);
}
