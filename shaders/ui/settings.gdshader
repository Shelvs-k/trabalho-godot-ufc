shader_type canvas_item;

// Controla o raio/força do desfoque
uniform float blur_radius : hint_range(0.0, 10.0) = 2.0;
// Quantidade de amostras (maior = mais suave, porém mais pesado)
uniform int samples : hint_range(1, 15) = 5;
// Controla a claridade (-1.0 = totalmente escuro, 0.0 = original, 1.0 = totalmente claro)
uniform float brightness : hint_range(-1.0, 1.0) = 0.0;
// Controla a opacidade (0.0 = invisível, 1.0 = opacidade original)
uniform float opacity : hint_range(0.0, 1.0) = 1.0;

float gaussian(float x, float sigma) {
	return exp(-(x * x) / (2.0 * sigma * sigma));
}

void fragment() {
	vec2 pixel_size = TEXTURE_PIXEL_SIZE * blur_radius;
	vec4 color = vec4(0.0);
	float total_weight = 0.0;
	float sigma = float(samples) * 0.5;

	for (int x = -samples; x <= samples; x++) {
		for (int y = -samples; y <= samples; y++) {
			float weight = gaussian(float(x), sigma) * gaussian(float(y), sigma);
			vec2 offset = vec2(float(x), float(y)) * pixel_size;
			color += texture(TEXTURE, UV + offset) * weight;
			total_weight += weight;
		}
	}

	vec4 final_color = color / total_weight;

	// Aplica o ajuste de claridade apenas nos canais RGB
	final_color.rgb += brightness;
	// Multiplica o alpha original pela opacidade desejada
	final_color.a *= opacity;

	COLOR = final_color;
}