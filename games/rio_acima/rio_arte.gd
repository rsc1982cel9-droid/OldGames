class_name RioArte
## Desenho do Rio Acima: texturas de copa geradas em código, o tucano Pipo e os bichos do rio.

static var _copas: Array[ImageTexture] = []
static var _flores: Array[ImageTexture] = []
static var _luz: GradientTexture2D
static var _rochas: Array[ImageTexture] = []


## Copas de árvore em tons de cinza (a cor vem do modulate de cada região).
static func copas() -> Array[ImageTexture]:
	if _copas.is_empty():
		for i in 5:
			_copas.append(_gerar_copa(i + 1, false))
	return _copas


## Copas floridas, para os ipês que as sementes fazem brotar.
static func flores() -> Array[ImageTexture]:
	if _flores.is_empty():
		for i in 3:
			_flores.append(_gerar_copa(i + 20, true))
	return _flores


static func _gerar_copa(semente_rng: int, florida: bool) -> ImageTexture:
	const N := 96
	var rng := RandomNumberGenerator.new()
	rng.seed = semente_rng
	var tufos: Array[Vector3] = [Vector3(48, 48, 26)]
	for i in 11:
		var a := i * TAU / 11.0 + rng.randf() * 0.4
		var d := rng.randf_range(16.0, 30.0)
		tufos.append(Vector3(48 + cos(a) * d, 48 + sin(a) * d, rng.randf_range(11.0, 17.0)))
	for i in 6:
		tufos.append(Vector3(48 + rng.randf_range(-18, 18), 48 + rng.randf_range(-20, 12), rng.randf_range(9.0, 14.0)))
	var img := Image.create(N, N, false, Image.FORMAT_RGBA8)
	var sol := Vector3(-0.55, -0.65, 0.52).normalized()
	for y in N:
		for x in N:
			var alto := -1000.0
			var normal := Vector3.ZERO
			var borda := 0.0
			for t: Vector3 in tufos:
				var dx := (x - t.x) / t.z
				var dy := (y - t.y) / t.z
				var q := dx * dx + dy * dy
				if q >= 1.0:
					continue
				var z := sqrt(1.0 - q)
				var altura := z * t.z - t.y * 0.08 + t.z * 0.3
				if altura > alto:
					alto = altura
					normal = Vector3(dx, dy, z)
					borda = maxf(borda, 1.0 - q)
			if alto <= -1000.0:
				continue
			var v := 0.42 + 0.58 * maxf(0.0, normal.dot(sol))
			v += rng.randf_range(-0.1, 0.1)
			if florida and rng.randf() < 0.14:
				v += 0.35
			v = clampf(v, 0.2, 1.0)
			img.set_pixel(x, y, Color(v, v, v, clampf(borda * 7.0, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)


## Blocos de pedra facetados, para as paredes do cânion.
static func rochas() -> Array[ImageTexture]:
	if _rochas.is_empty():
		for i in 3:
			_rochas.append(_gerar_rocha(i + 40))
	return _rochas


static func _gerar_rocha(semente_rng: int) -> ImageTexture:
	const N := 96
	var rng := RandomNumberGenerator.new()
	rng.seed = semente_rng
	var faces: Array[Vector2] = []
	var tons: Array[float] = []
	for i in 9:
		var p := Vector2(rng.randf_range(12, 84), rng.randf_range(12, 84))
		faces.append(p)
		# faces viradas para o alto e a esquerda pegam mais luz
		tons.append(clampf(0.72 - (p.x - 48.0 + p.y - 48.0) / 150.0 + rng.randf_range(-0.12, 0.12), 0.3, 1.0))
	var raio: Array[float] = []
	for i in 10:
		raio.append(rng.randf_range(36.0, 47.0))
	var img := Image.create(N, N, false, Image.FORMAT_RGBA8)
	for y in N:
		for x in N:
			var d := Vector2(x - 48, y - 48)
			var a := fposmod(d.angle(), TAU) / TAU * 10.0
			var i := int(a)
			var limite := lerpf(raio[i % 10], raio[(i + 1) % 10], a - i)
			if d.length() > limite:
				continue
			var perto := 1.0e9
			var segundo := 1.0e9
			var face := 0
			for k in faces.size():
				var q := faces[k].distance_to(Vector2(x, y))
				if q < perto:
					segundo = perto
					perto = q
					face = k
				elif q < segundo:
					segundo = q
			var v := tons[face] + rng.randf_range(-0.05, 0.05)
			if segundo - perto < 2.0:
				v *= 0.6
			if d.length() > limite - 3.0:
				v *= 0.7
			img.set_pixel(x, y, Color(v, v, v, 1.0))
	return ImageTexture.create_from_image(img)


## Mancha de luz macia (usada com mistura aditiva).
static func luz() -> GradientTexture2D:
	if _luz == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.35, Color(1, 1, 1, 0.45))
		_luz = GradientTexture2D.new()
		_luz.gradient = g
		_luz.width = 64
		_luz.height = 64
		_luz.fill = GradientTexture2D.FILL_RADIAL
		_luz.fill_from = Vector2(0.5, 0.5)
		_luz.fill_to = Vector2(1.0, 0.5)
	return _luz


static func brilho(ci: CanvasItem, p: Vector2, r: float, c: Color) -> void:
	ci.draw_texture_rect(luz(), Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, c)


static func elipse(ci: CanvasItem, p: Vector2, rx: float, ry: float, c: Color) -> void:
	var pts := PackedVector2Array()
	for i in 18:
		var a := i * TAU / 18.0
		pts.append(p + Vector2(cos(a) * rx, sin(a) * ry))
	ci.draw_colored_polygon(pts, c)


## Pipo visto de cima, voando para o alto da tela. `bater` é a fase das asas.
static func tucano(ci: CanvasItem, p: Vector2, bater: float, inclina: float, s: float = 1.0, sombra: bool = false) -> void:
	var preto := Color(0.07, 0.08, 0.13)
	var azul := Color(0.13, 0.19, 0.34)
	var branco := Color(1.0, 0.97, 0.86)
	var vermelho := Color(0.93, 0.2, 0.17)
	if sombra:
		preto = Color(0, 0, 0, 0.25)
	ci.draw_set_transform(p, inclina * 0.22, Vector2(s, s))
	var abre := 0.72 + 0.28 * sin(bater)
	var ponta := 12.0 - cos(bater) * 14.0
	for lado: float in [-1.0, 1.0]:
		var asa := PackedVector2Array([
			Vector2(lado * 9, -12), Vector2(lado * 34 * abre, -18 + ponta * 0.2), Vector2(lado * 62 * abre, -4 + ponta),
			Vector2(lado * 50 * abre, 6 + ponta), Vector2(lado * 55 * abre, 14 + ponta), Vector2(lado * 40 * abre, 13 + ponta * 0.6),
			Vector2(lado * 42 * abre, 21 + ponta * 0.6), Vector2(lado * 24 * abre, 17), Vector2(lado * 8, 12),
		])
		ci.draw_colored_polygon(asa, preto)
		if not sombra:
			ci.draw_polyline(asa, Color(0.45, 0.62, 0.95, 0.75), 1.5, true)
			ci.draw_polyline(PackedVector2Array([asa[0], asa[1], asa[2]]), azul.lightened(0.25), 3.0, true)
			for k in 3:
				var q := (18.0 + k * 11.0) * abre
				ci.draw_line(Vector2(lado * q, -6 + ponta * k * 0.3), Vector2(lado * (q + 3.0), 11 + ponta * k * 0.3), azul, 2.5, true)
	# cauda em leque
	var cauda := sin(bater * 0.5) * 3.0
	ci.draw_colored_polygon(
		PackedVector2Array([Vector2(-8, 14), Vector2(8, 14), Vector2(15 + cauda, 40), Vector2(5, 46), Vector2(-5, 46), Vector2(-15 + cauda, 40)]), preto
	)
	elipse(ci, Vector2(0, 2), 13.0, 22.0, preto)
	if not sombra:
		elipse(ci, Vector2(0, 19), 8.0, 7.0, vermelho)
		elipse(ci, Vector2(-4, -2), 5.0, 12.0, azul)
		# papo branco e amarelo
		elipse(ci, Vector2(0, -16), 12.0, 11.0, branco)
		elipse(ci, Vector2(0, -13), 8.0, 7.0, Color(1.0, 0.86, 0.3))
	elipse(ci, Vector2(0, -23), 10.0, 9.5, preto)
	# bico enorme: laranja, com faixa amarela e ponta escura
	var bico := PackedVector2Array([
		Vector2(-7, -28), Vector2(-8.5, -40), Vector2(-6, -53), Vector2(0, -60), Vector2(6, -53), Vector2(8.5, -40), Vector2(7, -28),
	])
	ci.draw_colored_polygon(bico, preto if sombra else Color(1.0, 0.55, 0.08))
	if not sombra:
		ci.draw_line(Vector2(0, -29), Vector2(0, -54), Color(1.0, 0.85, 0.25), 3.5, true)
		ci.draw_colored_polygon(PackedVector2Array([Vector2(-5.5, -52), Vector2(0, -60), Vector2(5.5, -52)]), Color(0.16, 0.09, 0.08))
		ci.draw_line(Vector2(-7, -29), Vector2(7, -29), preto, 2.5)
		for lado: float in [-1.0, 1.0]:
			ci.draw_circle(Vector2(lado * 7.0, -24), 3.6, Color(0.25, 0.75, 1.0))
			ci.draw_circle(Vector2(lado * 7.0, -24.5), 2.0, Color(0.05, 0.05, 0.1))
			ci.draw_circle(Vector2(lado * 7.0 - 0.6, -25.3), 0.8, Color.WHITE)
	ci.draw_set_transform(Vector2.ZERO)


static func semente(ci: CanvasItem, p: Vector2, ang: float) -> void:
	ci.draw_set_transform(p, ang, Vector2.ONE)
	elipse(ci, Vector2.ZERO, 4.0, 9.0, Color(0.45, 0.22, 0.06))
	elipse(ci, Vector2(-1, -2), 2.0, 4.5, Color(1.0, 0.78, 0.28))
	ci.draw_set_transform(Vector2.ZERO)


static func jacare(ci: CanvasItem, p: Vector2, lado: float, t: float) -> void:
	var couro := Color(0.2, 0.42, 0.18)
	var escuro := Color(0.12, 0.27, 0.12)
	ci.draw_set_transform(p, 0.0, Vector2(lado, 1.0))
	for k in 3:
		ci.draw_arc(Vector2(-10 - k * 16, 4), 14.0 + k * 5.0, 2.0, 4.3, 10, Color(1, 1, 1, 0.3 - k * 0.08), 2.0, true)
	var rabo := PackedVector2Array([Vector2(-16, -7), Vector2(-52, sin(t * 4.0) * 9.0), Vector2(-16, 9)])
	ci.draw_colored_polygon(rabo, escuro)
	elipse(ci, Vector2(-2, 1), 24.0, 13.0, couro)
	var boca := maxf(0.0, sin(t * 2.3)) * 9.0
	ci.draw_colored_polygon(PackedVector2Array([Vector2(16, -8), Vector2(46, -4 - boca), Vector2(46, -1 - boca), Vector2(18, 0)]), couro)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(16, 8), Vector2(46, 4 + boca), Vector2(46, 1 + boca), Vector2(18, 0)]), escuro)
	for k in 4:
		ci.draw_circle(Vector2(24 + k * 6, -2 - boca * 0.75), 1.4, Color.WHITE)
		ci.draw_circle(Vector2(27 + k * 6, 2 + boca * 0.75), 1.4, Color.WHITE)
	for k in 4:
		ci.draw_circle(Vector2(-16 + k * 9, 0), 3.0, escuro)
	for y: float in [-8.0, 8.0]:
		ci.draw_circle(Vector2(14, y), 5.0, couro)
		ci.draw_circle(Vector2(15, y), 2.6, Color(1.0, 0.85, 0.2))
		ci.draw_circle(Vector2(15.5, y), 1.1, Color(0.05, 0.05, 0.05))
	ci.draw_set_transform(Vector2.ZERO)


static func peixe(ci: CanvasItem, p: Vector2, lado: float, ang: float, s: float) -> void:
	ci.draw_set_transform(p, ang * lado, Vector2(lado * s, s))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-16, 0), Vector2(-30, -12), Vector2(-27, 0), Vector2(-30, 12)]), Color(0.95, 0.35, 0.25))
	elipse(ci, Vector2.ZERO, 20.0, 11.0, Color(0.55, 0.68, 0.75))
	elipse(ci, Vector2(1, 4), 15.0, 6.0, Color(0.96, 0.42, 0.28))
	ci.draw_circle(Vector2(11, -3), 3.4, Color.WHITE)
	ci.draw_circle(Vector2(12, -3), 1.8, Color(0.1, 0.05, 0.05))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-4, -10), Vector2(6, -18), Vector2(8, -9)]), Color(0.4, 0.5, 0.6))
	ci.draw_set_transform(Vector2.ZERO)


## Gavião voando para baixo, na direção de Pipo.
static func gaviao(ci: CanvasItem, p: Vector2, t: float, inclina: float) -> void:
	var pena := Color(0.45, 0.24, 0.14)
	ci.draw_set_transform(p, inclina, Vector2.ONE)
	var abre := 0.75 + 0.25 * sin(t * 11.0)
	for lado: float in [-1.0, 1.0]:
		ci.draw_colored_polygon(
			PackedVector2Array([
				Vector2(lado * 7, 8), Vector2(lado * 40 * abre, 4), Vector2(lado * 48 * abre, -14), Vector2(lado * 30 * abre, -8),
				Vector2(lado * 24 * abre, -16), Vector2(lado * 7, -8),
			]), pena
		)
		ci.draw_line(Vector2(lado * 8, 5), Vector2(lado * 38 * abre, 1), Color(0.72, 0.48, 0.28), 3.0, true)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-7, -12), Vector2(7, -12), Vector2(10, -30), Vector2(-10, -30)]), pena.darkened(0.2))
	elipse(ci, Vector2.ZERO, 11.0, 18.0, pena)
	ci.draw_circle(Vector2(0, 15), 9.0, Color(0.95, 0.9, 0.8))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-4, 21), Vector2(4, 21), Vector2(0, 31)]), Color(1.0, 0.78, 0.15))
	for lado: float in [-1.0, 1.0]:
		ci.draw_circle(Vector2(lado * 4.0, 16), 2.4, Color(1.0, 0.75, 0.1))
		ci.draw_circle(Vector2(lado * 4.0, 16.5), 1.1, Color.BLACK)
		ci.draw_line(Vector2(lado * 1.0, 11), Vector2(lado * 8.0, 14), Color(0.2, 0.1, 0.05), 2.0)
	ci.draw_set_transform(Vector2.ZERO)


static func morcego(ci: CanvasItem, p: Vector2, t: float) -> void:
	var pele := Color(0.2, 0.12, 0.3)
	ci.draw_set_transform(p)
	var sobe := sin(t * 16.0) * 10.0
	for lado: float in [-1.0, 1.0]:
		ci.draw_colored_polygon(
			PackedVector2Array([
				Vector2(lado * 6, -4), Vector2(lado * 34, -12 + sobe), Vector2(lado * 28, 2 + sobe * 0.6), Vector2(lado * 20, -1),
				Vector2(lado * 15, 8 + sobe * 0.3), Vector2(lado * 6, 6),
			]), pele
		)
	ci.draw_circle(Vector2.ZERO, 10.0, pele.lightened(0.1))
	for lado: float in [-1.0, 1.0]:
		ci.draw_colored_polygon(PackedVector2Array([Vector2(lado * 3, -8), Vector2(lado * 11, -18), Vector2(lado * 10, -4)]), pele)
	ci.draw_set_transform(Vector2.ZERO)


static func vespa(ci: CanvasItem, p: Vector2, t: float) -> void:
	ci.draw_set_transform(p)
	var asa := 7.0 + sin(t * 60.0) * 3.0
	for lado: float in [-1.0, 1.0]:
		elipse(ci, Vector2(lado * 9, -3), asa, 4.0, Color(0.9, 0.97, 1.0, 0.6))
	elipse(ci, Vector2.ZERO, 7.0, 12.0, Color(1.0, 0.8, 0.1))
	for y: float in [-3.0, 3.0]:
		ci.draw_line(Vector2(-6, y), Vector2(6, y), Color(0.12, 0.08, 0.05), 3.0)
	ci.draw_circle(Vector2(0, 11), 5.0, Color(0.15, 0.1, 0.08))
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-2, -11), Vector2(2, -11), Vector2(0, -18)]), Color(0.1, 0.07, 0.04))
	ci.draw_set_transform(Vector2.ZERO)


static func tora(ci: CanvasItem, p: Vector2, meia: float, ang: float) -> void:
	ci.draw_set_transform(p, ang, Vector2.ONE)
	Gfx.panel(ci, Rect2(-meia, -17, meia * 2.0, 34), Color(0.46, 0.27, 0.13), 15.0, 3.0, Color(0.26, 0.14, 0.07), 9.0)
	for k in 4:
		var x := -meia + 18.0 + k * (meia * 2.0 - 36.0) / 3.0
		ci.draw_line(Vector2(x, -11), Vector2(x + 14, -9), Color(0.62, 0.4, 0.2), 3.0, true)
		ci.draw_line(Vector2(x - 6, 7), Vector2(x + 10, 9), Color(0.3, 0.17, 0.08), 3.0, true)
	elipse(ci, Vector2(meia - 9, 0), 8.0, 15.0, Color(0.85, 0.66, 0.4))
	ci.draw_arc(Vector2(meia - 9, 0), 6.0, 0.0, TAU, 14, Color(0.55, 0.36, 0.2), 1.5)
	ci.draw_set_transform(Vector2.ZERO)


## Barcaça dos lenhadores.
static func barca(ci: CanvasItem, p: Vector2, lado: float, t: float) -> void:
	ci.draw_set_transform(p, 0.0, Vector2(lado, 1.0))
	for k in 4:
		ci.draw_circle(Vector2(-50 - k * 13, 6 + sin(t * 8.0 + k) * 3.0), 9.0 - k * 1.6, Color(1, 1, 1, 0.45 - k * 0.09))
	ci.draw_colored_polygon(
		PackedVector2Array([Vector2(-44, -16), Vector2(26, -16), Vector2(48, 0), Vector2(26, 18), Vector2(-44, 18)]), Color(0.5, 0.2, 0.18)
	)
	Gfx.panel(ci, Rect2(-38, -10, 58, 22), Color(0.72, 0.56, 0.36), 4.0)
	for k in 3:
		ci.draw_rect(Rect2(-34, -8 + k * 7, 34, 5), Color(0.45, 0.27, 0.13))
		ci.draw_circle(Vector2(0, -5.5 + k * 7), 2.6, Color(0.9, 0.72, 0.45))
	Gfx.panel(ci, Rect2(6, -20, 18, 22), Color(0.85, 0.8, 0.7), 3.0, 2.0, Color(0.35, 0.3, 0.3))
	ci.draw_rect(Rect2(10, -15, 10, 7), Color(0.3, 0.6, 0.85))
	ci.draw_set_transform(Vector2.ZERO)


static func fumaca(ci: CanvasItem, p: Vector2, r: float, t: float, ferida: bool = false) -> void:
	var base := Color(0.9, 0.85, 0.85) if ferida else Color(0.3, 0.27, 0.32)
	for k in 7:
		var a := k * TAU / 7.0 + t * 0.6
		ci.draw_circle(p + Vector2(cos(a), sin(a)) * r * 0.55, r * (0.55 + 0.1 * sin(t * 3.0 + k)), Color(base.r, base.g, base.b, 0.75))
	ci.draw_circle(p, r * 0.7, base.darkened(0.15))
	for lado: float in [-1.0, 1.0]:
		var olho := p + Vector2(lado * r * 0.27, -r * 0.08)
		ci.draw_colored_polygon(
			PackedVector2Array([olho + Vector2(-lado * r * 0.18, r * 0.02), olho + Vector2(lado * r * 0.17, -r * 0.14), olho + Vector2(lado * r * 0.08, r * 0.14)]),
			Color(1.0, 0.55, 0.1)
		)


## Vitória-régia com uma gota d'água: é onde Pipo mata a sede.
static func fonte(ci: CanvasItem, p: Vector2, t: float) -> void:
	for k in 2:
		var f := fposmod(t * 0.7 + k * 0.5, 1.0)
		ci.draw_arc(p, 30.0 + f * 30.0, 0.0, TAU, 28, Color(0.8, 1.0, 1.0, 0.5 * (1.0 - f)), 2.0, true)
	ci.draw_circle(p + Vector2(6, 9), 34.0, Color(0, 0, 0, 0.18))
	ci.draw_circle(p, 34.0, Color(0.16, 0.55, 0.26))
	ci.draw_arc(p, 32.0, 0.0, TAU, 32, Color(0.55, 0.85, 0.35), 4.0, true)
	ci.draw_colored_polygon(PackedVector2Array([p, p + Vector2(16, 31), p + Vector2(30, 18)]), Color(0.05, 0.25, 0.2))
	for k in 7:
		var a := k * TAU / 7.0 + 0.3
		ci.draw_line(p, p + Vector2(cos(a), sin(a)) * 27.0, Color(0.32, 0.7, 0.32), 1.5, true)
	var q := p + Vector2(0, sin(t * 3.0) * 3.0)
	ci.draw_circle(q + Vector2(0, 5), 13.0, Color(0.2, 0.7, 1.0))
	ci.draw_colored_polygon(PackedVector2Array([q + Vector2(-11.5, -1), q + Vector2(0, -21), q + Vector2(11.5, -1)]), Color(0.2, 0.7, 1.0))
	ci.draw_circle(q + Vector2(-4, 2), 4.0, Color(0.85, 0.97, 1.0))


## Ninho boiando com um filhote para resgatar.
static func ninho(ci: CanvasItem, p: Vector2, t: float) -> void:
	ci.draw_circle(p, 24.0, Color(0.45, 0.3, 0.14))
	for k in 14:
		var a := k * TAU / 14.0
		ci.draw_line(p + Vector2(cos(a), sin(a)) * 14.0, p + Vector2(cos(a + 0.7), sin(a + 0.7)) * 27.0, Color(0.68, 0.5, 0.26), 2.5, true)
	ci.draw_circle(p, 15.0, Color(0.3, 0.2, 0.1))
	var q := p + Vector2(0, -3.0 - absf(sin(t * 5.0)) * 5.0)
	ci.draw_circle(q, 11.0, Color(1.0, 0.88, 0.35))
	ci.draw_colored_polygon(PackedVector2Array([q + Vector2(-4, 1), q + Vector2(4, 1), q + Vector2(0, 9)]), Color(1.0, 0.5, 0.1))
	for lado: float in [-1.0, 1.0]:
		ci.draw_circle(q + Vector2(lado * 4.5, -3), 2.2, Color(0.08, 0.05, 0.05))


## Frutas com poderes: 0 açaí (tiro triplo), 1 pena dourada (escudo), 2 pimenta (tiro rápido).
static func fruta(ci: CanvasItem, p: Vector2, tipo: int, t: float) -> void:
	var cores: Array[Color] = [Color(0.6, 0.3, 0.9), Color(1.0, 0.82, 0.2), Color(1.0, 0.3, 0.2)]
	var q := p + Vector2(0, sin(t * 4.0) * 4.0)
	ci.draw_circle(q, 23.0, Color(1, 1, 1, 0.25))
	ci.draw_arc(q, 23.0, 0.0, TAU, 28, cores[tipo], 3.0, true)
	match tipo:
		0:
			for o: Vector2 in [Vector2(-7, 4), Vector2(7, 4), Vector2(0, -5), Vector2(0, 11)]:
				ci.draw_circle(q + o, 7.0, Color(0.35, 0.1, 0.55))
				ci.draw_circle(q + o + Vector2(-2, -2), 2.0, Color(0.85, 0.65, 1.0))
		1:
			ci.draw_set_transform(q, 0.7, Vector2.ONE)
			elipse(ci, Vector2.ZERO, 7.0, 17.0, Color(1.0, 0.8, 0.15))
			ci.draw_line(Vector2(0, -15), Vector2(0, 20), Color(1.0, 0.97, 0.7), 2.0, true)
			ci.draw_set_transform(Vector2.ZERO)
		_:
			ci.draw_colored_polygon(
				PackedVector2Array([q + Vector2(-8, -8), q + Vector2(6, -10), q + Vector2(9, 0), q + Vector2(2, 10), q + Vector2(-10, 15), q + Vector2(-4, 4)]),
				Color(0.93, 0.18, 0.12)
			)
			ci.draw_line(q + Vector2(0, -9), q + Vector2(5, -17), Color(0.3, 0.7, 0.25), 4.0, true)


## Represa de troncos que fecha cada região. `dano` vai de 0 a 1.
static func represa(ci: CanvasItem, p: Vector2, meia: float, dano: float, t: float) -> void:
	for k in 3:
		var y := -18.0 + k * 18.0
		Gfx.panel(ci, Rect2(p.x - meia - 20, p.y + y - 10, meia * 2.0 + 40, 20), Color(0.5 - k * 0.04, 0.3 - k * 0.03, 0.14), 9.0, 2.0, Color(0.24, 0.13, 0.06), 6.0)
	var n := int(meia * 2.0 / 56.0)
	for i in n + 1:
		var x := p.x - meia + i * meia * 2.0 / n
		ci.draw_circle(Vector2(x, p.y - 2), 13.0, Color(0.78, 0.58, 0.34))
		ci.draw_arc(Vector2(x, p.y - 2), 8.0, 0.0, TAU, 14, Color(0.5, 0.32, 0.17), 2.0)
	for i in int(dano * 9.0):
		var x := p.x - meia + fposmod(i * 137.0, meia * 2.0)
		ci.draw_polyline(PackedVector2Array([Vector2(x, p.y - 26), Vector2(x + 9, p.y - 6), Vector2(x - 6, p.y + 4), Vector2(x + 5, p.y + 26)]), Color(0.75, 0.93, 1.0), 3.0, true)
	for i in int(meia / 14.0):
		var x := p.x - meia + i * 28.0 + 12.0
		ci.draw_circle(Vector2(x, p.y + 33 + sin(t * 7.0 + i) * 3.0), 6.0, Color(1, 1, 1, 0.55))


## Chefe da queimada: a balsa serradeira.
static func serradeira(ci: CanvasItem, p: Vector2, t: float, ferida: bool) -> void:
	var casco := Color(1, 1, 1) if ferida else Color(0.55, 0.2, 0.17)
	Gfx.panel(ci, Rect2(p.x - 105, p.y - 45, 210, 90), casco, 26.0, 5.0, Color(0.25, 0.1, 0.1), 16.0)
	Gfx.panel(ci, Rect2(p.x - 62, p.y - 62, 124, 66), Color(0.5, 0.52, 0.58), 10.0, 4.0, Color(0.25, 0.26, 0.32))
	for lado: float in [-1.0, 1.0]:
		var c := p + Vector2(lado * 112.0, 18)
		for k in 14:
			var d := Vector2.from_angle(t * 11.0 * lado + k * TAU / 14.0)
			ci.draw_colored_polygon(PackedVector2Array([c + d * 30.0 + d.orthogonal() * 6.0, c + d * 44.0, c + d * 30.0 - d.orthogonal() * 6.0]), Color(0.82, 0.86, 0.92))
		ci.draw_circle(c, 31.0, Color(0.68, 0.72, 0.8))
		ci.draw_circle(c, 9.0, Color(0.25, 0.26, 0.32))
		ci.draw_circle(p + Vector2(lado * 26.0, -38), 13.0, Color(1.0, 0.8, 0.2))
		ci.draw_circle(p + Vector2(lado * 26.0, -36), 6.0, Color(0.6, 0.05, 0.05))
		ci.draw_line(p + Vector2(lado * 8.0, -58), p + Vector2(lado * 44.0, -48), Color(0.2, 0.2, 0.25), 6.0, true)
	for k in 7:
		ci.draw_rect(Rect2(p.x - 48 + k * 14, p.y - 18, 9, 14), Color(0.2, 0.2, 0.25))
	Gfx.text(ci, "SERRA & CIA", p + Vector2(0, 30), 20, Color(1.0, 0.85, 0.4))


## Chefe final: o Rei Fumaça, que prende a chuva na nascente.
static func rei_fumaca(ci: CanvasItem, p: Vector2, t: float, ferida: bool) -> void:
	fumaca(ci, p, 92.0, t, ferida)
	var coroa := PackedVector2Array([
		p + Vector2(-44, -60), p + Vector2(-50, -112), p + Vector2(-24, -86), p + Vector2(0, -122), p + Vector2(24, -86),
		p + Vector2(50, -112), p + Vector2(44, -60),
	])
	ci.draw_colored_polygon(coroa, Color(1.0, 0.75, 0.2))
	ci.draw_circle(p + Vector2(0, -76), 8.0, Color(0.95, 0.25, 0.2))
	var boca := PackedVector2Array()
	for i in 9:
		boca.append(p + Vector2(-36 + i * 9, 30 + (10 if i % 2 == 0 else -3)))
	ci.draw_polyline(boca, Color(1.0, 0.55, 0.1), 5.0, true)


static func serra(ci: CanvasItem, p: Vector2, t: float) -> void:
	for k in 9:
		var d := Vector2.from_angle(t * 14.0 + k * TAU / 9.0)
		ci.draw_colored_polygon(PackedVector2Array([p + d * 13.0 + d.orthogonal() * 4.0, p + d * 21.0, p + d * 13.0 - d.orthogonal() * 4.0]), Color(0.9, 0.92, 0.96))
	ci.draw_circle(p, 14.0, Color(0.7, 0.73, 0.8))
	ci.draw_circle(p, 4.0, Color(0.3, 0.3, 0.35))


static func brasa(ci: CanvasItem, p: Vector2, t: float) -> void:
	ci.draw_circle(p, 12.0 + sin(t * 20.0) * 2.0, Color(0.95, 0.3, 0.08))
	ci.draw_circle(p, 7.0, Color(1.0, 0.75, 0.2))
	ci.draw_circle(p, 3.0, Color(1.0, 1.0, 0.8))
