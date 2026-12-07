shader_type canvas_item;

uniform float quantidade = 8.0;
uniform float velocidade = 1.0;
uniform float raio = 0.15;
uniform float comprimento = 0.12;
uniform float velocidade_subida = 0.25;
uniform float altura_subida = 0.18;
uniform vec2 centro = vec2(0.5, 0.5);

void fragment() {
	vec2 posicao = UV - centro;

	float angulo = atan(posicao.y, posicao.x);
	float tempo = TIME * velocidade;

float angulo_rotacionado = angulo - tempo;
float angulo_normalizado = mod(
	angulo_rotacionado + 3.14159265,
	6.2831853
);

float angulo_setor = 6.2831853 / quantidade;

float indice = floor(
	angulo_normalizado / angulo_setor
);
float aleatorio = fract(
	sin(indice * 127.1) * 43758.5453
);
float velocidade_individual = velocidade_subida * (
    0.8 + aleatorio * 0.4
);

float ciclo_subida = fract(
    TIME * velocidade_individual + aleatorio
);

vec2 posicao_feixe = posicao;

float angulo_feixe = atan(
    posicao_feixe.y,
    posicao_feixe.x
);

posicao_feixe.y += ciclo_subida * altura_subida;

float distancia = length(posicao_feixe);
float pulsacao_comprimento = 0.5 + 0.5 * sin(
	TIME * 2.0 + aleatorio * 6.2831
);

float comprimento_atual = comprimento * (
    0.45 + aleatorio * 1.1
) * (
    0.85 + pulsacao_comprimento * 0.15
);

float raio_individual = 0.07 + aleatorio * 0.03;

float limite_interno = raio_individual;
float limite_externo = limite_interno + comprimento_atual;

float alcance = smoothstep(
	limite_interno,
	limite_interno + 0.04,
	distancia
) * (1.0 - smoothstep(
	limite_externo - 0.04,
	limite_externo,
	distancia
));

float largura_angular = 0.06;
float progresso_radial = clamp(
    (distancia - limite_interno) / comprimento_atual,
    0.0,
    1.0
);

float largura_atual = mix(
    largura_angular,
    largura_angular * 0.15,
    progresso_radial
);

float deslocamento_angular = (
    aleatorio - 0.5
) * angulo_setor * 0.5;

float centro_setor = (
    indice + 0.5
) * angulo_setor + deslocamento_angular;

float angulo_feixe_rotacionado = angulo_feixe - tempo;

float angulo_feixe_normalizado = mod(
    angulo_feixe_rotacionado + 3.14159265,
    6.2831853
);

float diferenca_angular = abs(
    mod(
        angulo_feixe_normalizado - centro_setor + 3.14159265,
        6.2831853
    ) - 3.14159265
);

float nucleo = (1.0 - smoothstep(
	largura_atual * 0.25,
	largura_atual * 0.5,
	diferenca_angular
)) * alcance;

float halo = (1.0 - smoothstep(
	largura_atual * 0.5,
	largura_atual * 2.5,
	diferenca_angular
)) * alcance;

float feixe = nucleo + halo * 0.4;
float nascimento = smoothstep(
    0.0,
    0.2,
    ciclo_subida
);

float desaparecimento = 1.0 - smoothstep(
    0.7,
    1.0,
    ciclo_subida
);

float ciclo_visibilidade = nascimento * desaparecimento;
float pulsacao = 0.8 + 0.2 * sin(
    TIME * 3.0 + aleatorio * 6.2831
);
feixe *= ciclo_visibilidade * pulsacao;
	COLOR = vec4(1.0, 1.0, 1.0, feixe * COLOR.a);
}