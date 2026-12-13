class_name Arte
## Kit de arte comum: formas com volume (mesma assinatura das funções draw_*), texturas de
## materiais geradas em código e peças de cenário usadas por vários jogos.

static var _bola: ImageTexture
static var _vinheta: GradientTexture2D
static var _materiais: Dictionary = {}


static func _textura_bola() -> ImageTexture:
	if _bola == null:
		const N := 96
		var img := Image.create(N, N, false, Image.FORMAT_RGBA8)
		var sol := Vector3(-0.45, -0.62, 0.65).normalized()
		for y in N:
			for x in N:
				var d := Vector2(x + 0.5 - N * 0.5, y + 0.5 - N * 0.5) / (N * 0.5)
				var q := d.length()
				var alfa := clampf((1.0 - q) * N * 0.5, 0.0, 1.0)
				if alfa <= 0.0:
					continue
				var n := Vector3(d.x, d.y, sqrt(maxf(0.0, 1.0 - d.length_squared())))
				var v := 0.64 + 0.42 * maxf(0.0, n.dot(sol))
				v -= 0.16 * smoothstep(0.82, 1.0, q)
				# luz refletida na borda de baixo
				v += 0.12 * smoothstep(0.55, 0.95, q) * maxf(0.0, d.y)
				v = clampf(v, 0.0, 1.0)
				img.set_pixel(x, y, Color(v, v, v, alfa))
		_bola = ImageTexture.create_from_image(img)
	return _bola


## Círculo com volume. Sombras viram manchas macias; olhos e transparências continuam chapados.
static func bola(ci: CanvasItem, p: Vector2, r: float, c: Color) -> void:
	if c.a < 0.9:
		if r >= 6.0 and c.a < 0.6 and c.r < 0.15 and c.g < 0.15 and c.b < 0.2:
			RioArte.brilho(ci, p, r * 1.45, Color(0, 0, 0, minf(0.75, c.a * 2.4)))
		else:
			ci.draw_circle(p, r, c)
		return
	if r < 3.5:
		ci.draw_circle(p, r, c)
		return
	ci.draw_texture_rect(_textura_bola(), Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, c)
	if r >= 7.0:
		RioArte.brilho(ci, p + Vector2(-0.3, -0.38) * r, r * 0.42, Color(1, 1, 1, 0.5))


## Linha grossa vira um "tubo" arredondado com luz e sombra.
static func linha(ci: CanvasItem, a: Vector2, b: Vector2, c: Color, w: float = -1.0, aa: bool = false) -> void:
	if w < 4.5 or c.a < 0.9:
		ci.draw_line(a, b, c, w, aa)
		return
	var escuro := c.darkened(0.3)
	ci.draw_line(a, b, escuro, w, true)
	ci.draw_circle(a, w * 0.5, escuro)
	ci.draw_circle(b, w * 0.5, escuro)
	var luz := Vector2(-0.11, -0.13) * w
	ci.draw_line(a + luz, b + luz, c, w * 0.66, true)
	ci.draw_circle(a + luz, w * 0.33, c)
	ci.draw_circle(b + luz, w * 0.33, c)
	ci.draw_line(a + luz * 2.0, b + luz * 2.0, c.lightened(0.3), maxf(1.0, w * 0.18), true)


## Polígono com degradê de cima para baixo e contorno suave.
static func poli(ci: CanvasItem, pts: PackedVector2Array, c: Color) -> void:
	if c.a < 0.9 or pts.size() < 3:
		ci.draw_colored_polygon(pts, c)
		return
	var alto := pts[0].y
	var baixo := pts[0].y
	for p in pts:
		alto = minf(alto, p.y)
		baixo = maxf(baixo, p.y)
	var cores := PackedColorArray()
	for p in pts:
		var t := (p.y - alto) / maxf(1.0, baixo - alto)
		cores.append(c.lightened(0.2).lerp(c.darkened(0.22), t))
	ci.draw_polygon(pts, cores)
	var borda := pts.duplicate()
	borda.append(pts[0])
	ci.draw_polyline(borda, c.darkened(0.35), 1.2, true)


## Retângulo com degradê.
static func caixa(ci: CanvasItem, r: Rect2, c: Color, cheio: bool = true, w: float = -1.0) -> void:
	if not cheio:
		ci.draw_rect(r, c, false, w)
		return
	if c.a < 0.9 or r.size.x < 10.0 or r.size.y < 10.0:
		ci.draw_rect(r, c)
		return
	Gfx.vgrad(ci, r, c.lightened(0.1), c.darkened(0.14))


## Textura de material, repetida sobre `r`. Tipos: "grao", "madeira", "pedra", "tecido".
static func textura(ci: CanvasItem, r: Rect2, tipo: String, forca: float = 1.0, desloc: Vector2 = Vector2.ZERO) -> void:
	ci.draw_texture_rect_region(material(tipo), r, Rect2(desloc, r.size), Color(1, 1, 1, forca))


static func material(tipo: String) -> ImageTexture:
	if _materiais.has(tipo):
		return _materiais[tipo]
	const N := 256
	var freq: Dictionary = {"grao": 0.16, "madeira": 0.05, "pedra": 0.045, "tecido": 0.09}
	var ruido := FastNoiseLite.new()
	ruido.seed = tipo.hash()
	ruido.noise_type = FastNoiseLite.TYPE_CELLULAR if tipo == "pedra" else FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	ruido.frequency = freq[tipo]
	var base := ruido.get_seamless_image(N, N)
	var img := Image.create(N, N, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for y in N:
		for x in N:
			var v := base.get_pixel(x, y).r - 0.5
			match tipo:
				"madeira":
					# veios compridos na horizontal
					v = base.get_pixel(x / 6, y).r - 0.5
					v += sin((y + v * 40.0) * TAU / 16.0) * 0.18
					if y % 64 < 2:
						v = -0.6
				"tecido":
					v = v * 0.4 + (0.22 if (x / 4 + y / 4) % 2 == 0 else -0.22)
				"grao":
					v += rng.randf_range(-0.25, 0.25)
			var tom := 1.0 if v > 0.0 else 0.0
			img.set_pixel(x, y, Color(tom, tom, tom, clampf(absf(v) * 0.55, 0.0, 0.5)))
	_materiais[tipo] = ImageTexture.create_from_image(img)
	return _materiais[tipo]


static func vinheta() -> GradientTexture2D:
	if _vinheta == null:
		var g := Gradient.new()
		g.set_color(0, Color(0, 0, 0, 0))
		g.set_color(1, Color(0.02, 0.01, 0.06, 1))
		g.add_point(0.55, Color(0, 0, 0, 0))
		_vinheta = GradientTexture2D.new()
		_vinheta.gradient = g
		_vinheta.width = 160
		_vinheta.height = 90
		_vinheta.fill = GradientTexture2D.FILL_RADIAL
		_vinheta.fill_from = Vector2(0.5, 0.5)
		_vinheta.fill_to = Vector2(1.05, 0.95)
	return _vinheta


## Copa de árvore (ou moita) texturizada com sombra.
static func copa(ci: CanvasItem, p: Vector2, tam: float, cor: Color, variante: int = 0, sombra: float = 0.3) -> void:
	var tex: ImageTexture = RioArte.copas()[variante % 5]
	var r := Rect2(p - Vector2(tam, tam) * 0.5, Vector2(tam, tam))
	if sombra > 0.0:
		ci.draw_texture_rect(tex, Rect2(r.position + Vector2(tam, tam) * 0.1, r.size), false, Color(0, 0, 0, sombra))
	ci.draw_texture_rect(tex, r, false, cor)


## Faixa de luz inclinada (janelas, copas, holofotes).
static func facho(ci: CanvasItem, topo: Vector2, largura: float, base: Vector2, abre: float, cor: Color) -> void:
	var fim := Color(cor.r, cor.g, cor.b, 0.0)
	ci.draw_polygon(
		PackedVector2Array([topo + Vector2(-largura, 0), topo + Vector2(largura, 0), base + Vector2(abre, 0), base + Vector2(-abre, 0)]),
		PackedColorArray([cor, cor, fim, fim])
	)


static func nuvem(ci: CanvasItem, p: Vector2, s: float, cor: Color = Color(1, 1, 1, 0.9)) -> void:
	for o: Vector3 in [Vector3(-46, 8, 30), Vector3(46, 10, 28), Vector3(-18, -6, 40), Vector3(22, -2, 36), Vector3(0, 12, 42)]:
		RioArte.brilho(ci, p + Vector2(o.x, o.y) * s, o.z * s * 1.35, cor)


## Desenha um cenário parado uma única vez numa textura (muito mais leve que redesenhar sempre).
static func assar(pai: Node, desenha: Callable, tamanho: Vector2i = Vector2i(1280, 720)) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = tamanho
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var n := Node2D.new()
	n.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	n.draw.connect(func() -> void: desenha.call(n))
	vp.add_child(n)
	pai.add_child(vp)
	return vp


static func reassar(vp: SubViewport) -> void:
	(vp.get_child(0) as Node2D).queue_redraw()
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
