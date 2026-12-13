shader_type canvas_item;
// Água do rio: manchas de profundidade, cáusticas, cristas de onda e reflexos cintilantes.

uniform vec3 fundo : source_color = vec3(0.04, 0.27, 0.38);
uniform vec3 raso : source_color = vec3(0.10, 0.52, 0.56);
uniform vec3 brilho : source_color = vec3(0.85, 1.0, 0.95);
uniform float correnteza = 0.0;

float acaso(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(acaso(i), acaso(i + vec2(1.0, 0.0)), f.x),
			mix(acaso(i + vec2(0.0, 1.0)), acaso(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = UV * vec2(1320.0, 760.0);
	p.y -= correnteza;
	float a = ruido(p * 0.008 + vec2(TIME * 0.08, TIME * 0.03));
	float b = ruido(p * 0.025 - vec2(TIME * 0.2, -TIME * 0.3));
	vec3 cor = mix(fundo, raso, smoothstep(0.25, 0.8, a * 0.7 + b * 0.3));
	float c = abs(ruido(p * 0.021 + vec2(b * 2.2, TIME * 0.45)) - 0.5);
	cor += brilho * smoothstep(0.055, 0.0, c) * 0.13;
	float onda = ruido(vec2(p.x * 0.018 + sin(p.y * 0.02) * 0.6, p.y * 0.1 + TIME * 1.2));
	cor += brilho * smoothstep(0.76, 0.95, onda) * 0.16;
	vec2 celula = floor(p / 9.0);
	float fagulha = step(0.994, acaso(celula));
	fagulha *= smoothstep(0.45, 0.1, length(fract(p / 9.0) - 0.5));
	fagulha *= pow(max(0.0, sin(TIME * 3.0 + acaso(celula + 7.0) * 30.0)), 6.0);
	cor += brilho * fagulha * 0.85;
	COLOR = vec4(cor, 1.0);
}
