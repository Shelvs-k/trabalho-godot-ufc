
shader_type canvas_item;

uniform vec4 cor_nucleo : source_color = vec4(1.0, 0.95, 1.0, 1.0);
uniform vec4 cor_borda : source_color = vec4(1.0, 0.15, 0.4, 1.0);

uniform float intensidade = 1.0;
uniform float suavidade_horizontal = 0.12;
uniform float espessura = 0.35;

void fragment() {
	vec2 uv = UV;

	float horizontal = smoothstep(0.0, suavidade_horizontal, uv.x)
		* (1.0 - smoothstep(1.0 - suavidade_horizontal, 1.0, uv.x));

	float vertical = 1.0 - smoothstep(0.0, espessura, abs(uv.y - 0.5));

	vec3 cor = mix(cor_borda.rgb, cor_nucleo.rgb, vertical);

	float alpha = horizontal * vertical * intensidade;

	COLOR = vec4(cor, alpha);
}
