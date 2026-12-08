
shader_type canvas_item;
render_mode unshaded;

uniform vec2 rect_size = vec2(1920.0, 1080.0);
uniform float progress : hint_range(0.0, 2.0) = 0.0;
uniform float rotation : hint_range(-6.28318, 6.28318) = 0.0;
uniform float opacity : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	// Coordenadas normalizadas da tela convertidas para pixels.
	vec2 p = (UV - vec2(0.5)) * rect_size;
	// Raio máximo necessário para alcançar os quatro cantos.
	float max_radius = 0.5 * length(rect_size);
	float radius = progress * max_radius;
	if (radius <= 0.001) {
	    COLOR = vec4(0.0);
	} else {
		    
		// Rotaciona o símbolo.
		float c = cos(rotation);
		float s = sin(rotation);
		mat2 rotacao = mat2(vec2(c, s), vec2(-s, c));
		p = rotacao * p;

		// Coordenadas normalizadas dentro do Yin-Yang.
		vec2 q = p / radius;
		float distancia = length(q);

		// Suavização das bordas.
		float aa = fwidth(distancia);

		// Máscara da esfera externa.
		float esfera = 1.0 - smoothstep(1.0 - aa, 1.0 + aa, distancia);

		// Curva em formato de S.
		float limite;

		if (q.y >= 0.0) {
			limite = sqrt(max(0.0, 0.25 - pow(q.y - 0.5, 2.0)));
		} else {
			limite = -sqrt(max(0.0, 0.25 - pow(q.y + 0.5, 2.0)));
		}

		// Região preta e região branca.
		float preto = 1.0 - smoothstep(limite - aa, limite + aa, q.x);

		vec3 cor = mix(vec3(1.0), vec3(0.0), preto);

		// Bolinhas internas do símbolo.
		float raio_bolinha = 0.105;

		float bolinha_branca = 1.0 - smoothstep(
			raio_bolinha - aa,
			raio_bolinha + aa,
			length(q - vec2(0.0, 0.5))
		);

		float bolinha_preta = 1.0 - smoothstep(
			raio_bolinha - aa,
			raio_bolinha + aa,
			length(q - vec2(0.0, -0.5))
		);

		cor = mix(cor, vec3(1.0), bolinha_branca);
		cor = mix(cor, vec3(0.0), bolinha_preta);

		COLOR = vec4(cor, esfera);
		COLOR.a *= opacity;
	}
}
