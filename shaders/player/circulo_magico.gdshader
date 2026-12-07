
shader_type canvas_item;
render_mode unshaded;

uniform vec2 rect_size = vec2(900.0, 900.0);
uniform float rotation = 0.0;
uniform float rotation_externa = 0.0;
uniform float rotation_intermediaria = 0.0;
uniform float opacity = 1.0;
uniform float pulse_speed = 2.5;
uniform float pulse_strength : hint_range(0.0, 1.0) = 0.25;
uniform float glow_strength : hint_range(0.0, 2.0) = 1.3;
uniform float glow_radius : hint_range(0.005, 0.1) = 0.055;

// Calcula a distância de um ponto até um segmento de reta.
float distancia_segmento(vec2 p, vec2 a, vec2 b) {
    vec2 ab = b - a;

    float t = clamp(
        dot(p - a, ab) / dot(ab, ab),
        0.0,
        1.0
    );

    return length(p - (a + t * ab));
}

void fragment() {
    // Coordenadas centralizadas e normalizadas.
    vec2 p = (UV - vec2(0.5)) * 2.0 * (rect_size / 900.0);

    float distancia = length(p);
	float angulo_central = atan(p.y, p.x) + rotation;
	float angulo_externo = atan(p.y, p.x) + rotation_externa;
	float angulo_intermediario = atan(p.y, p.x) + rotation_intermediaria;

    // Suavização das bordas.
    float aa = fwidth(distancia);

    // Cores Hakurei.
	vec3 vermelho = vec3(0.88, 0.08, 0.16);
	vec3 branco = vec3(1.0, 0.94, 0.92);
	vec3 dourado = vec3(0.95, 0.65, 0.28);

    // Anéis concêntricos.
    float anel_externo =
        1.0 - smoothstep(0.008, 0.008 + aa, abs(distancia - 0.92));

    float anel_medio =
        1.0 - smoothstep(0.008, 0.008 + aa, abs(distancia - 0.82));

    float anel_interno =
        1.0 - smoothstep(0.008, 0.008 + aa, abs(distancia - 0.68));

	// Halos luminosos dos anéis.
	float glow_externo = exp(
	    -pow(abs(distancia - 0.92) / glow_radius, 2.0)
	);

	float glow_medio = exp(
	    -pow(abs(distancia - 0.82) / glow_radius, 2.0)
	);

	float glow_interno = exp(
	    -pow(abs(distancia - 0.68) / glow_radius, 2.0)
	);

    // Marcações radiais.
    float setor = fract((angulo_externo + PI) / TAU * 48.0);

    float marcacao =
        1.0 - smoothstep(0.025, 0.045, abs(setor - 0.5));

    float faixa =
        smoothstep(0.70, 0.72, distancia) *
        (1.0 - smoothstep(0.84, 0.86, distancia));

    float marcas = marcacao * faixa;

	float glow_marcas = marcacao * exp(
	    -pow(abs(distancia - 0.78) / 0.06, 2.0)
	) * faixa;
	// Estrela geométrica de oito pontas.
	float onda = 1.0 - abs(
    2.0 * fract(8.0 * angulo_intermediario / TAU) - 1.0
);

	float raio_estrela = mix(0.40, 0.55, onda);

	float estrela = 1.0 - smoothstep(
	    0.006,
	    0.006 + aa,
	    abs(distancia - raio_estrela)
	);
	
	float anel_nucleo =
    1.0 - smoothstep(
        0.006,
        0.006 + aa,
        abs(distancia - 0.30)
    );
	float ornamentos = 0.0;

	for (int i = 0; i < 8; i++) {
	    float angulo_ponto = TAU * float(i) / 8.0 - rotation_intermediaria;

	    vec2 posicao_ponto = vec2(
	        cos(angulo_ponto),
	        sin(angulo_ponto)
	    ) * 0.30;

	    float distancia_ponto = length(p - posicao_ponto);
	    float aa_ponto = fwidth(distancia_ponto);

	    float ponto = 1.0 - smoothstep(
	        0.018,
	        0.018 + aa_ponto,
	        distancia_ponto
	    );

	    ornamentos = max(ornamentos, ponto);
	}
	float glow_estrela = exp(
	    -pow(abs(distancia - raio_estrela) / glow_radius, 2.0)
	);
	// Estrela geométrica formada por dois triângulos.
	float raio_triangulo = 0.23;

	float triangulo_superior = 1e5;
	float triangulo_inferior = 1e5;

	for (int i = 0; i < 3; i++) {
	    float angulo_a = TAU * float(i) / 3.0 - PI / 2.0 - rotation_intermediaria;
	    float angulo_b = TAU * float(i + 1) / 3.0 - PI / 2.0 - rotation_intermediaria;

	    // Primeiro triângulo.
	    vec2 a = vec2(cos(angulo_a), sin(angulo_a)) * raio_triangulo;
	    vec2 b = vec2(cos(angulo_b), sin(angulo_b)) * raio_triangulo;

	    triangulo_superior = min(
	        triangulo_superior,
	        distancia_segmento(p, a, b)
	    );

	    // Segundo triângulo, rotacionado em 60 graus.
	    float angulo_c = angulo_a + PI / 3.0;
	    float angulo_d = angulo_b + PI / 3.0;

	    vec2 c = vec2(cos(angulo_c), sin(angulo_c)) * raio_triangulo;
	    vec2 d = vec2(cos(angulo_d), sin(angulo_d)) * raio_triangulo;

	    triangulo_inferior = min(
	        triangulo_inferior,
	        distancia_segmento(p, c, d)
	    );
	}
	float glow_hexagrama = exp(
	    -pow(
	        min(triangulo_superior, triangulo_inferior) / glow_radius,
	        2.0
	    )
	);
	// Suavização das linhas.
	float aa_triangulo = fwidth(distancia);
	float espessura_triangulo = 0.004;

	float estrela_triangulo = 1.0 - smoothstep(
	    espessura_triangulo,
	    espessura_triangulo + aa_triangulo,
	    min(triangulo_superior, triangulo_inferior)
	);
	
	// Pequenos ornamentos nos seis vértices do hexagrama.
	float vertices_hexagrama = 0.0;

	for (int i = 0; i < 6; i++) {
	    float angulo_vertice =
	        TAU * float(i) / 6.0 - PI / 2.0 - rotation_intermediaria;

	    vec2 posicao_vertice = vec2(
	        cos(angulo_vertice),
	        sin(angulo_vertice)
	    ) * raio_triangulo;

	    float distancia_vertice = length(p - posicao_vertice);

	    float aa_vertice = fwidth(distancia_vertice);

	    float circulo = 1.0 - smoothstep(
	        0.003,
	        0.003 + aa_vertice,
	        abs(distancia_vertice - 0.014)
	    );

	    vertices_hexagrama = max(vertices_hexagrama, circulo);
	}

	float glow_vertices = 0.0;

	for (int i = 0; i < 6; i++) {
	    float angulo_vertice =
    		TAU * float(i) / 6.0 - PI / 2.0 - rotation_intermediaria;

	    vec2 posicao_vertice = vec2(
	        cos(angulo_vertice),
	        sin(angulo_vertice)
	    ) * raio_triangulo;

	    float distancia_vertice = length(p - posicao_vertice);

	    float brilho = exp(
	        -pow(distancia_vertice / glow_radius, 2.0)
	    );

	    glow_vertices = max(glow_vertices, brilho);
	}

	float glow_ornamentos = 0.0;

	for (int i = 0; i < 8; i++) {
	    float angulo_ponto = TAU * float(i) / 8.0 - rotation_intermediaria;

	    vec2 posicao_ponto = vec2(
	        cos(angulo_ponto),
	        sin(angulo_ponto)
	    ) * 0.30;

	    float distancia_ponto = length(p - posicao_ponto);

	    float brilho = exp(
	        -pow(distancia_ponto / glow_radius, 2.0)
	    );

	    glow_ornamentos = max(glow_ornamentos, brilho);
	}
	// Anel do selo central.
	float anel_selo = 1.0 - smoothstep(
	    0.003,
	    0.003 + aa,
	    abs(distancia - 0.055)
	);
	// Seis raios apontando para os vértices do hexágono interno.
	float raios_selo = 0.0;

	for (int i = 0; i < 6; i++) {
	    float angulo_raio = TAU * float(i) / 6.0 - rotation;

	    vec2 direcao = vec2(
	        cos(angulo_raio),
	        sin(angulo_raio)
	    );

	    vec2 inicio = direcao * 0.075;
	    vec2 fim = direcao * 0.105;

	    float distancia_raio = distancia_segmento(
	        p,
	        inicio,
	        fim
	    );

	    float raio = 1.0 - smoothstep(
	        0.002,
	        0.002 + fwidth(distancia_raio),
	        distancia_raio
	    );

	    raios_selo = max(raios_selo, raio);
	}
	float glow_raios_selo = 0.0;

	for (int i = 0; i < 6; i++) {
	    float angulo_raio = TAU * float(i) / 6.0 - rotation;

	    vec2 direcao = vec2(
	        cos(angulo_raio),
	        sin(angulo_raio)
	    );

	    vec2 inicio = direcao * 0.075;
	    vec2 fim = direcao * 0.105;

	    float distancia_raio = distancia_segmento(
	        p,
	        inicio,
	        fim
	    );

	    float brilho = exp(
	        -pow(distancia_raio / 0.012, 2.0)
	    );

	    glow_raios_selo = max(glow_raios_selo, brilho);
	}
	// Pequeno núcleo preenchido.
	float nucleo = 1.0 - smoothstep(
	    0.012,
	    0.012 + aa,
	    distancia
	);

	float distancia_selo = min(
	    abs(distancia - 0.055),
	    distancia
	);

	float glow_selo = exp(
	    -pow(distancia_selo / 0.03, 2.0)
	);
	// Inscrições geométricas radiais.
	float inscricoes = 0.0;

	float passo_inscricao = TAU / 16.0;

	float angulo_inscricao = mod(
    angulo_intermediario + passo_inscricao * 0.5,
    passo_inscricao
) - passo_inscricao * 0.5;

	// Coordenadas locais de cada inscrição.
	float x_inscricao = angulo_inscricao * distancia;
	float y_inscricao = distancia - 0.61;

	// Formato de losango.
	float losango = 
	    abs(x_inscricao) / 0.018 +
	    abs(y_inscricao) / 0.035;

	float aa_losango = fwidth(losango);

	inscricoes = 1.0 - smoothstep(
	    0.06,
	    0.06 + aa_losango,
	    abs(losango - 1.0)
	);
	// Oito talismãs distribuídos radialmente.
	float talismas = 0.0;

	float setor_talisma = TAU / 8.0;

	float angulo_talisma = mod(
	    angulo_externo + setor_talisma * 0.5,
	    setor_talisma
	) - setor_talisma * 0.5;

	// Coordenadas locais do talismã.
	float x_talisma = sin(angulo_talisma) * distancia;
	float y_talisma = cos(angulo_talisma) * distancia - 0.40;

	// Moldura retangular.
	vec2 d = abs(vec2(x_talisma, y_talisma)) - vec2(0.014, 0.038);

	float distancia_moldura =
	    length(max(d, vec2(0.0))) +
	    min(max(d.x, d.y), 0.0);

	float moldura = 1.0 - smoothstep(
	    0.002,
	    0.002 + aa,
	    abs(distancia_moldura)
	);

	// Inscrição central.
	float inscricao_central = 1.0 - smoothstep(
	    0.002,
	    0.002 + aa,
	    abs(x_talisma)
	);

	float glow_inscricoes = exp(
	    -pow(abs(losango - 1.0) / 0.25, 2.0)
	);

	// Pequenas marcas horizontais.
	float marca_superior = 1.0 - smoothstep(
	    0.002,
	    0.002 + aa,
	    abs(y_talisma - 0.012)
	);

	float marca_inferior = 1.0 - smoothstep(
	    0.002,
	    0.002 + aa,
	    abs(y_talisma + 0.012)
	);

	talismas = max(moldura, inscricao_central);
	talismas = max(talismas, marca_superior);
	talismas = max(talismas, marca_inferior);
	// Limita os talismãs e suas inscrições ao círculo externo.
	float limite_circulo = 1.0 - smoothstep(
	    0.92 - aa,
	    0.92 + aa,
	    distancia
	);

	talismas *= limite_circulo;

	float glow_talismas = exp(
	    -pow(abs(distancia_moldura) / glow_radius, 2.0)
	);

	// Pulsação da energia mágica.
	float pulsacao = 1.0 + pulse_strength * sin(TIME * pulse_speed);
    // Composição das cores.
	vec3 cor = vec3(0.0);

	// Elementos principais: vermelho dominante.
	cor += vermelho * anel_externo;
	cor += branco * anel_medio;
	cor += vermelho * anel_interno;
	cor += vermelho * marcas;
	cor += branco * estrela;
	cor += branco * anel_nucleo;

	// Ornamentos.
	cor += vermelho * ornamentos;
	cor += dourado * estrela_triangulo;
	cor += branco * vertices_hexagrama;

	// Detalhes dourados.
	cor += dourado * inscricoes;
	cor += branco * anel_selo;
	cor += dourado * raios_selo;
	cor += dourado * nucleo;
	cor += dourado * talismas;

	// Iluminação dos elementos.
	cor += vermelho * glow_externo * glow_strength;
	cor += vermelho * glow_medio * glow_strength;
	cor += vermelho * glow_interno * glow_strength;
	cor += vermelho * glow_estrela * glow_strength;
	cor += vermelho * glow_hexagrama * glow_strength;
	cor += branco * glow_talismas * glow_strength;
	cor += vermelho * glow_ornamentos * glow_strength;
	cor += dourado * glow_vertices * glow_strength;

	// Iluminação do selo central.
	cor += branco * glow_selo * glow_strength;
	cor += dourado * glow_raios_selo * glow_strength;
	cor += branco * glow_inscricoes * glow_strength;
	cor += vermelho * glow_marcas * glow_strength;
	
    float alpha = max(
        max(anel_externo, anel_medio),
        max(anel_interno, marcas)
    );
	alpha = max(alpha, estrela);
	alpha = max(alpha, anel_nucleo);
	alpha = max(alpha, ornamentos);
	alpha = max(alpha, estrela_triangulo);
	alpha = max(alpha, vertices_hexagrama);
	alpha = max(alpha, inscricoes);
	alpha = max(alpha, anel_selo);
	alpha = max(alpha, raios_selo);
	alpha = max(alpha, nucleo);
	alpha = max(alpha, talismas);
	alpha = max(alpha, glow_externo * glow_strength);
	alpha = max(alpha, glow_medio * glow_strength);
	alpha = max(alpha, glow_interno * glow_strength);
	alpha = max(alpha, glow_estrela * glow_strength);
	alpha = max(alpha, glow_hexagrama * glow_strength);
	alpha = max(alpha, glow_talismas * glow_strength);
	alpha = max(alpha, glow_ornamentos * glow_strength);
	alpha = max(alpha, glow_vertices * glow_strength);
	alpha = max(alpha, glow_selo * glow_strength);
	alpha = max(alpha, glow_raios_selo * glow_strength);
	alpha = max(alpha, glow_inscricoes * glow_strength);
	alpha = max(alpha, glow_marcas * glow_strength * 1.5);
	
    COLOR = vec4(cor * pulsacao, alpha * opacity);
}
