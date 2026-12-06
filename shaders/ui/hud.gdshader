shader_type canvas_item;

uniform float opacity : hint_range(0.0, 1.0) = 0.0;

void fragment() {
    vec2 uv = UV;

    float distancia_x = abs(uv.x - 0.5) * 2.0;
    float distancia_y = abs(uv.y - 0.5) * 2.0;

    float borda_x = smoothstep(0.35, 1.0, distancia_x);
    float borda_y = smoothstep(0.35, 1.0, distancia_y);

    float intensidade = borda_x * borda_y;

    COLOR = vec4(0.9, 0.0, 0.0, intensidade * 0.65 * opacity);
}