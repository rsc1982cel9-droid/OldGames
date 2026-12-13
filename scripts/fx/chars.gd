class_name Chars
## Personagens e brinquedos desenhados por código. A origem (pos) é sempre o ponto dos pés/base.


static func _begin(ci: CanvasItem, pos: Vector2, facing: float, s: float) -> void:
	ci.draw_set_transform(pos, 0.0, Vector2(s * facing, s))


static func _end(ci: CanvasItem) -> void:
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Mãe correndo. facing = 1 (direita) ou -1 (esquerda); t = tempo da animação; moving anima as pernas.
static func mother(
	ci: CanvasItem, pos: Vector2, facing: float, t: float, s: float = 1.0, moving: bool = true
) -> void:
	_begin(ci, pos, facing, s)
	var skin := Color(1.0, 0.8, 0.65)
	var swing := sin(t * 14.0) * 0.7 if moving else 0.0
	ci.draw_circle(Vector2(0, 0), 20.0, Color(0, 0, 0, 0.12))
	# pernas
	for side in [-1.0, 1.0]:
		var a: float = swing * side
		var foot := Vector2(5.0 * side + sin(a) * 18.0, -max(0.0, -cos(a) * 3.0))
		ci.draw_line(Vector2(5.0 * side, -34), foot, skin, 7.0, true)
		ci.draw_circle(foot + Vector2(3, -2), 5.0, Color(0.25, 0.2, 0.4))
	# vestido
	ci.draw_colored_polygon(
		PackedVector2Array([Vector2(-13, -80), Vector2(13, -80), Vector2(23, -34), Vector2(-23, -34)]),
		Color(1.0, 0.38, 0.5)
	)
	ci.draw_colored_polygon(
		PackedVector2Array([Vector2(-13, -80), Vector2(13, -80), Vector2(11, -60), Vector2(-11, -60)]),
		Color(1.0, 0.55, 0.65)
	)
	# braços
	for side in [-1.0, 1.0]:
		var a2: float = -swing * side
		ci.draw_line(Vector2(0, -74), Vector2(sin(a2) * 22.0 + 6.0, -52.0 + cos(a2) * 4.0), skin, 6.0, true)
	# cabeça e cabelo
	ci.draw_circle(Vector2(-6, -100), 15.0, Color(0.42, 0.24, 0.16))
	ci.draw_circle(Vector2(-12, -114), 8.0, Color(0.42, 0.24, 0.16))
	ci.draw_circle(Vector2(0, -92), 14.0, skin)
	ci.draw_circle(Vector2(-3, -99), 12.0, Color(0.42, 0.24, 0.16))
	ci.draw_circle(Vector2(6, -93), 2.2, Color(0.2, 0.12, 0.1))
	ci.draw_circle(Vector2(8, -88), 3.0, Color(1.0, 0.55, 0.55, 0.55))
	ci.draw_arc(Vector2(7, -87), 3.5, 0.2, PI - 0.2, 6, Color(0.7, 0.2, 0.25), 1.6)
	_end(ci)


## Bebê fofo (fugitivo).
static func baby(
	ci: CanvasItem, pos: Vector2, facing: float, t: float, s: float = 1.0, moving: bool = true
) -> void:
	_begin(ci, pos, facing, s)
	var skin := Color(1.0, 0.82, 0.7)
	var swing := sin(t * 18.0) if moving else 0.0
	ci.draw_circle(Vector2(0, 0), 14.0, Color(0, 0, 0, 0.12))
	for side in [-1.0, 1.0]:
		var a: float = swing * side
		ci.draw_line(Vector2(5.0 * side, -12), Vector2(5.0 * side + a * 7.0, 0), skin, 6.0, true)
	# fralda e corpo
	ci.draw_circle(Vector2(0, -16), 11.0, Color(1, 1, 1))
	ci.draw_circle(Vector2(0, -26), 11.0, Color(0.55, 0.8, 1.0))
	# braços para cima
	ci.draw_line(Vector2(-8, -28), Vector2(-14, -40 + swing * 3.0), skin, 5.0, true)
	ci.draw_line(Vector2(8, -28), Vector2(14, -40 - swing * 3.0), skin, 5.0, true)
	# cabeça
	ci.draw_circle(Vector2(0, -44), 15.0, skin)
	ci.draw_circle(Vector2(3, -58), 3.2, Color(0.45, 0.28, 0.18))
	ci.draw_circle(Vector2(6, -46), 2.2, Color(0.2, 0.12, 0.1))
	ci.draw_circle(Vector2(-4, -46), 2.2, Color(0.2, 0.12, 0.1))
	ci.draw_circle(Vector2(9, -41), 3.0, Color(1.0, 0.55, 0.55, 0.6))
	ci.draw_circle(Vector2(2, -38), 3.0, Color(0.6, 0.9, 0.6))
	_end(ci)


## Sorveteiro com casquinha na mão.
static func scooper(
	ci: CanvasItem, pos: Vector2, facing: float, t: float, s: float = 1.0, jump: float = 0.0,
	walk: float = 0.0, phase: float = 0.0
) -> void:
	## walk (0..1) liga a caminhada; phase é a fase do passo (avança com o tempo enquanto anda).
	_begin(ci, pos, facing, s)
	var skin := Color(1.0, 0.8, 0.65)
	# o corpo sobe e desce a cada passo
	var bob := -absf(sin(phase)) * 3.0 * walk
	ci.draw_circle(Vector2(0, 0), 16.0, Color(0, 0, 0, 0.12))
	for side in [-1.0, 1.0]:
		var swing := sin(phase + (0.0 if side > 0.0 else PI)) * walk
		var hip := Vector2(5.0 * side, -26.0 + bob)
		var foot := Vector2(5.0 * side + side * jump * 6.0 + swing * 11.0, -2.0 - maxf(0.0, swing) * 6.0)
		ci.draw_line(hip, foot, Color(0.25, 0.3, 0.6), 7.0, true)
		ci.draw_circle(foot + Vector2(2, 0), 5.0, Color(0.95, 0.95, 0.95))
	ci.draw_set_transform(pos + Vector2(0, bob * s), 0.0, Vector2(s * facing, s))
	ci.draw_circle(Vector2(0, -40), 17.0, Color(1.0, 1.0, 1.0))
	ci.draw_rect(Rect2(-17, -46, 34, 7), Color(0.35, 0.8, 1.0))
	# braço livre balança no ritmo dos passos
	var arm := sin(phase) * 6.0 * walk
	ci.draw_line(Vector2(-14, -48), Vector2(-24 - arm, -62 + jump * 8.0 + absf(arm) * 0.5), skin, 6.0, true)
	ci.draw_line(Vector2(14, -48), Vector2(22, -34), skin, 6.0, true)
	ci.draw_circle(Vector2(0, -68), 14.0, skin)
	# chapéu de papel
	ci.draw_colored_polygon(
		PackedVector2Array([Vector2(-13, -76), Vector2(13, -76), Vector2(0, -98)]), Color(1, 1, 1)
	)
	ci.draw_rect(Rect2(-13, -80, 26, 5), Color(0.35, 0.8, 1.0))
	ci.draw_circle(Vector2(5, -69), 2.0, Color(0.2, 0.12, 0.1))
	ci.draw_arc(Vector2(5, -64), 3.5, 0.2, PI - 0.2, 6, Color(0.7, 0.2, 0.25), 1.5)
	# casquinha
	ci.draw_colored_polygon(
		PackedVector2Array([Vector2(18, -38), Vector2(32, -38), Vector2(25, -14)]), Color(0.85, 0.6, 0.3)
	)
	ci.draw_circle(Vector2(25, -42), 8.0, Color(1.0, 0.6, 0.75))
	_end(ci)


## Patinho de borracha (brinquedo). Origem no centro.
static func duck(ci: CanvasItem, pos: Vector2, s: float = 1.0, t: float = 0.0) -> void:
	_begin(ci, pos, 1.0, s)
	ci.draw_circle(Vector2(-4, 4), 18.0, Color(1.0, 0.85, 0.2))
	ci.draw_circle(Vector2(8, -12), 11.0, Color(1.0, 0.88, 0.25))
	ci.draw_colored_polygon(
		PackedVector2Array([Vector2(17, -14), Vector2(27, -11), Vector2(17, -8)]), Color(1.0, 0.5, 0.15)
	)
	ci.draw_circle(Vector2(11, -15), 2.0, Color(0.15, 0.1, 0.1))
	ci.draw_arc(Vector2(-8, 6), 9.0, 0.3, 2.6, 8, Color(0.95, 0.7, 0.1), 3.0)
	_end(ci)


## Robô de brinquedo.
static func robot(ci: CanvasItem, pos: Vector2, s: float = 1.0, t: float = 0.0) -> void:
	_begin(ci, pos, 1.0, s)
	ci.draw_line(Vector2(0, -22), Vector2(0, -30), Color(0.7, 0.7, 0.8), 2.0)
	ci.draw_circle(Vector2(0, -32), 3.5, Color(1.0, 0.3, 0.3))
	Gfx.panel(ci, Rect2(-15, -22, 30, 24), Color(0.55, 0.65, 0.95), 6.0, 2.0, Color(0.3, 0.35, 0.7))
	ci.draw_circle(Vector2(-6, -11), 4.5, Color(1, 1, 0.7))
	ci.draw_circle(Vector2(6, -11), 4.5, Color(1, 1, 0.7))
	ci.draw_circle(Vector2(-6 + sin(t * 4.0) * 1.5, -11), 2.0, Color(0.1, 0.1, 0.2))
	ci.draw_circle(Vector2(6 + sin(t * 4.0) * 1.5, -11), 2.0, Color(0.1, 0.1, 0.2))
	ci.draw_rect(Rect2(-8, -3, 16, 3), Color(0.25, 0.3, 0.6))
	Gfx.panel(ci, Rect2(-12, 4, 24, 16), Color(0.45, 0.55, 0.9), 4.0)
	ci.draw_rect(Rect2(-18, 6, 5, 12), Color(0.35, 0.4, 0.75))
	ci.draw_rect(Rect2(13, 6, 5, 12), Color(0.35, 0.4, 0.75))
	_end(ci)


## Carrinho de brinquedo.
static func toy_car(ci: CanvasItem, pos: Vector2, s: float = 1.0, t: float = 0.0) -> void:
	_begin(ci, pos, 1.0, s)
	Gfx.panel(ci, Rect2(-20, -4, 40, 14), Color(0.95, 0.3, 0.35), 6.0)
	Gfx.panel(ci, Rect2(-11, -14, 22, 12), Color(0.95, 0.4, 0.45), 5.0)
	ci.draw_rect(Rect2(-8, -12, 7, 8), Color(0.7, 0.9, 1.0))
	ci.draw_rect(Rect2(1, -12, 7, 8), Color(0.7, 0.9, 1.0))
	for x in [-11.0, 11.0]:
		ci.draw_circle(Vector2(x, 10), 6.0, Color(0.15, 0.15, 0.2))
		ci.draw_circle(Vector2(x, 10), 2.5, Color(0.8, 0.8, 0.85))
	_end(ci)


## Ursinho de pelúcia.
static func teddy(ci: CanvasItem, pos: Vector2, s: float = 1.0, t: float = 0.0) -> void:
	_begin(ci, pos, 1.0, s)
	var fur := Color(0.78, 0.55, 0.35)
	ci.draw_circle(Vector2(-12, -14), 6.0, fur)
	ci.draw_circle(Vector2(12, -14), 6.0, fur)
	ci.draw_circle(Vector2(0, 6), 14.0, fur)
	ci.draw_circle(Vector2(0, -4), 14.0, fur)
	ci.draw_circle(Vector2(0, 0), 7.0, Color(0.95, 0.8, 0.6))
	ci.draw_circle(Vector2(-5, -7), 2.0, Color(0.15, 0.1, 0.1))
	ci.draw_circle(Vector2(5, -7), 2.0, Color(0.15, 0.1, 0.1))
	ci.draw_circle(Vector2(0, -2), 2.5, Color(0.25, 0.15, 0.1))
	_end(ci)


## Bola de gude/bolinha colorida (projétil).
static func ball(ci: CanvasItem, pos: Vector2, r: float, color: Color) -> void:
	Gfx.glow(ci, pos, r * 2.4, Color(color.r, color.g, color.b, 0.35), 4)
	ci.draw_circle(pos, r, color)
	ci.draw_circle(pos + Vector2(-r * 0.3, -r * 0.3), r * 0.35, Color(1, 1, 1, 0.7))


## Pião girando.
static func spin_top(ci: CanvasItem, pos: Vector2, s: float = 1.0, t: float = 0.0) -> void:
	_begin(ci, pos, 1.0, s)
	ci.draw_line(Vector2(0, -12), Vector2(0, -22), Color(0.85, 0.7, 0.45), 4.0)
	ci.draw_colored_polygon(
		PackedVector2Array([Vector2(-18, -6), Vector2(-10, -14), Vector2(10, -14), Vector2(18, -6), Vector2(0, 20)]),
		Color(0.3, 0.75, 0.5)
	)
	ci.draw_rect(Rect2(-18, -7, 36, 6), Color(1.0, 0.85, 0.3))
	# listras correndo dão a impressão de rotação
	for k in 3:
		var x := fposmod(t * 40.0 + k * 12.0, 36.0) - 18.0
		ci.draw_line(Vector2(x, -7), Vector2(x * 0.4, 8), Color(1, 1, 1, 0.7), 2.0)
	ci.draw_line(Vector2(0, 18), Vector2(0, 23), Color(0.6, 0.65, 0.75), 3.0)
	_end(ci)


## Aviãozinho de papel apontando para `angle`.
static func paper_plane(ci: CanvasItem, pos: Vector2, s: float = 1.0, angle: float = 0.0) -> void:
	ci.draw_set_transform(pos, angle, Vector2(s, s))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(24, 0), Vector2(-20, -18), Vector2(-10, 0)]), Color(0.98, 0.98, 1.0))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(24, 0), Vector2(-10, 0), Vector2(-20, 18)]), Color(0.78, 0.82, 0.92))
	ci.draw_line(Vector2(24, 0), Vector2(-10, 0), Color(0.45, 0.5, 0.65), 1.5)
	_end(ci)


## Bola pula-pula listrada.
static func bouncy_ball(ci: CanvasItem, pos: Vector2, r: float, roll: float = 0.0) -> void:
	ci.draw_set_transform(pos, roll, Vector2.ONE)
	ci.draw_circle(Vector2.ZERO, r, Color(0.95, 0.4, 0.65))
	ci.draw_arc(Vector2.ZERO, r * 0.6, 0.0, TAU, 24, Color(1.0, 0.95, 0.5), 5.0)
	ci.draw_line(Vector2(-r, 0), Vector2(r, 0), Color(0.4, 0.8, 1.0), 5.0)
	_end(ci)
	ci.draw_circle(pos + Vector2(-r * 0.35, -r * 0.4), r * 0.2, Color(1, 1, 1, 0.8))


## Caixa surpresa: a chefe, uma caixa com um palhaço na ponta da mola.
static func jack_box(ci: CanvasItem, pos: Vector2, s: float = 1.0, t: float = 0.0, flash: bool = false) -> void:
	_begin(ci, pos, 1.0, s)
	var bob := sin(t * 5.0) * 6.0
	var spring := PackedVector2Array()
	for i in 7:
		spring.append(Vector2(-12.0 if i % 2 == 0 else 12.0, 12.0 - i * (6.0 + bob * 0.15)))
	ci.draw_polyline(spring, Color(0.75, 0.78, 0.86), 4.0)
	var head := Vector2(0, -36 - bob)
	for side: float in [-1.0, 1.0]:
		ci.draw_circle(head + Vector2(side * 26.0, 2), 12.0, Color(1.0, 0.55, 0.2))
	ci.draw_circle(head, 26.0, Color(1, 1, 1) if flash else Color(1.0, 0.9, 0.8))
	ci.draw_colored_polygon(
		PackedVector2Array([head + Vector2(-20, -18), head + Vector2(20, -18), head + Vector2(0, -52)]), Color(0.35, 0.8, 0.95)
	)
	ci.draw_circle(head + Vector2(0, -52), 6.0, Color(1.0, 0.85, 0.3))
	for side: float in [-1.0, 1.0]:
		ci.draw_circle(head + Vector2(side * 9.0, -5), 4.0, Color(0.15, 0.1, 0.15))
		ci.draw_line(head + Vector2(side * 3.0, -13), head + Vector2(side * 16.0, -18), Color(0.3, 0.15, 0.15), 3.0)
	ci.draw_circle(head + Vector2(0, 3), 6.0, Color(1.0, 0.25, 0.3))
	ci.draw_arc(head + Vector2(0, 8), 12.0, 0.3, PI - 0.3, 12, Color(0.7, 0.15, 0.2), 4.0)
	Gfx.panel(ci, Rect2(-46, 14, 92, 52), Color(1, 1, 1) if flash else Color(0.6, 0.38, 0.85), 8.0, 4.0, Color(1.0, 0.85, 0.3), 8.0)
	ci.draw_circle(Vector2(0, 40), 14.0, Color(1.0, 0.85, 0.3))
	Gfx.text(ci, "?", Vector2(0, 49), 26, Color(0.4, 0.2, 0.6))
	_end(ci)
