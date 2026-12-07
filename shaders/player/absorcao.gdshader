
shader_type canvas_item;

uniform vec4 cor_energia : source_color = vec4(1.0, 0.75, 0.35, 1.0);

uniform float progresso : hint_range(0.0, 1.0) = 0.0;
uniform float espessura : hint_range(0.005, 0.2) = 0.035;
uniform float intensidade : hint_range(0.0, 5.0) = 2.5;
uniform float velocidade_rotacao = 2.0;

uniform vec2 centro = vec2(0.5, 0.5);

void fragment() {
    vec2 pos = UV - centro;

    // Corrige a proporção para manter a explosão circular.
    pos.x *= 1920.0 / 1080.0;

    float distancia = length(pos) / 2.0;
    float angulo = atan(pos.y, pos.x);

    // O anel principal se expande a partir da Reimu.
    float raio = mix(0.015, 0.78, progresso);

    // O anel ganha espessura durante a expansão.
    float espessura_atual = mix(
        espessura * 0.6,
        espessura * 1.8,
        progresso
    );

    float diferenca = abs(distancia - raio);

    float anel = 1.0 - smoothstep(
        espessura_atual * 0.35,
        espessura_atual,
        diferenca
    );

    // Halo luminoso ao redor da onda.
    float glow = exp(-diferenca * 28.0);

    // Segunda onda, um pouco mais suave e atrasada.
    float progresso_secundario = clamp(
        (progresso - 0.12) / 0.88,
        0.0,
        1.0
    );

    float raio_secundario = mix(
        0.01,
        0.65,
        progresso_secundario
    );

    float diferenca_secundaria = abs(
        distancia - raio_secundario
    );

    float anel_secundario = 1.0 - smoothstep(
        espessura_atual * 0.3,
        espessura_atual * 1.5,
        diferenca_secundaria
    );

    float glow_secundario = exp(
        -diferenca_secundaria * 24.0
    );

    // Pequenos detalhes giratórios na energia.
    float detalhes = 0.8 + 0.2 * sin(
        angulo * 16.0 + TIME * velocidade_rotacao
    );

    // Clarão inicial no centro da explosão.
    float clarao = exp(-distancia * 18.0)
        * (1.0 - smoothstep(0.0, 0.25, progresso));

    // A explosão desaparece conforme se expande.
    float desaparecimento = 1.0 - smoothstep(
        0.65,
        1.0,
        progresso
    );

    float energia_principal = (
        anel + glow * 0.45
    ) * detalhes;

    float energia_secundaria = (
        anel_secundario + glow_secundario * 0.3
    ) * 0.45;

    float energia = (
        energia_principal
        + energia_secundaria
        + clarao
    ) * intensidade;

    energia *= desaparecimento;

    COLOR = vec4(
        cor_energia.rgb * energia,
        clamp(energia, 0.0, 1.0) * COLOR.a
    );
}
