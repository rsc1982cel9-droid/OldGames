class_name RolimaArte
## Modelos 3D do Grande Prêmio Rolimã, todos montados por código: materiais, carrinhos e cenário.

static var _mats: Dictionary = {}
static var _meshes: Dictionary = {}


# ------------------------------------------------------------------ materiais

static func mat(cor: Color, rugoso: float = 0.75, metal: float = 0.0, luz: float = 0.0) -> StandardMaterial3D:
	var chave := "%s/%.2f/%.2f/%.2f" % [cor.to_html(), rugoso, metal, luz]
	if _mats.has(chave):
		return _mats[chave]
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	m.roughness = rugoso
	m.metallic = metal
	if cor.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if luz > 0.0:
		m.emission_enabled = true
		m.emission = cor
		m.emission_energy_multiplier = luz
	_mats[chave] = m
	return m


## Material com manchas de duas cores, para grama, areia, terra, asfalto e madeira.
static func mat_ruido(a: Color, b: Color, freq: float, escala: float, rugoso: float = 0.92) -> StandardMaterial3D:
	var chave := "r%s%s%.3f%.3f%.2f" % [a.to_html(), b.to_html(), freq, escala, rugoso]
	if _mats.has(chave):
		return _mats[chave]
	const N := 256
	var ruido := FastNoiseLite.new()
	ruido.seed = chave.hash()
	ruido.frequency = freq
	ruido.fractal_octaves = 4
	var base := ruido.get_seamless_image(N, N)
	var img := Image.create(N, N, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for y in N:
		for x in N:
			var v := clampf((base.get_pixel(x, y).r - 0.5) * 1.9 + 0.5 + rng.randf_range(-0.16, 0.16), 0.0, 1.0)
			img.set_pixel(x, y, a.lerp(b, v))
	img.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.uv1_scale = Vector3(escala, escala, escala)
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.roughness = rugoso
	_mats[chave] = m
	return m


# -------------------------------------------------------------------- peças

static func peca(pai: Node3D, mesh: Mesh, m: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO, escala: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	mi.rotation = rot
	mi.scale = escala
	pai.add_child(mi)
	return mi


static func caixa(x: float, y: float, z: float) -> BoxMesh:
	var chave := "b%.3f,%.3f,%.3f" % [x, y, z]
	if not _meshes.has(chave):
		var m := BoxMesh.new()
		m.size = Vector3(x, y, z)
		_meshes[chave] = m
	return _meshes[chave]


static func esfera(r: float) -> SphereMesh:
	var chave := "s%.3f" % r
	if not _meshes.has(chave):
		var m := SphereMesh.new()
		m.radius = r
		m.height = r * 2.0
		m.radial_segments = 16
		m.rings = 8
		_meshes[chave] = m
	return _meshes[chave]


static func cilindro(r: float, h: float, topo: float = -1.0) -> CylinderMesh:
	var chave := "c%.3f,%.3f,%.3f" % [r, h, topo]
	if not _meshes.has(chave):
		var m := CylinderMesh.new()
		m.bottom_radius = r
		m.top_radius = r if topo < 0.0 else topo
		m.height = h
		m.radial_segments = 16
		m.rings = 0
		_meshes[chave] = m
	return _meshes[chave]


static func capsula(r: float, h: float) -> CapsuleMesh:
	var chave := "k%.3f,%.3f" % [r, h]
	if not _meshes.has(chave):
		var m := CapsuleMesh.new()
		m.radius = r
		m.height = h
		m.radial_segments = 16
		m.rings = 4
		_meshes[chave] = m
	return _meshes[chave]


static func anel(dentro: float, fora: float) -> TorusMesh:
	var chave := "t%.3f,%.3f" % [dentro, fora]
	if not _meshes.has(chave):
		var m := TorusMesh.new()
		m.inner_radius = dentro
		m.outer_radius = fora
		m.rings = 16
		m.ring_segments = 8
		_meshes[chave] = m
	return _meshes[chave]


static func telhado(x: float, y: float, z: float) -> PrismMesh:
	var chave := "p%.3f,%.3f,%.3f" % [x, y, z]
	if not _meshes.has(chave):
		var m := PrismMesh.new()
		m.size = Vector3(x, y, z)
		_meshes[chave] = m
	return _meshes[chave]


# ------------------------------------------------------------------ carrinho

## Carrinho de rolimã com piloto. A frente aponta para +X.
## Devolve {"raiz", "corpo", "rodas": [..], "direcao": [..], "cabeca", "bolhas", "poeira"}.
static func carrinho(cor: Color, capacete: Color, pele: Color) -> Dictionary:
	var raiz := Node3D.new()
	var corpo := Node3D.new()
	raiz.add_child(corpo)
	var madeira := mat_ruido(Color(0.55, 0.34, 0.16), Color(0.82, 0.58, 0.3), 0.04, 1.6, 0.7)
	var pintura := mat(cor, 0.25, 0.35)
	var escuro := mat(Color(0.08, 0.08, 0.1), 0.85)
	var cromo := mat(Color(0.82, 0.85, 0.92), 0.2, 0.9)

	# tábuas do assoalho e eixos
	peca(corpo, caixa(1.15, 0.09, 0.5), madeira, Vector3(-0.05, 0.2, 0))
	peca(corpo, caixa(0.12, 0.1, 0.92), madeira, Vector3(0.45, 0.17, 0))
	peca(corpo, caixa(0.14, 0.1, 0.96), madeira, Vector3(-0.48, 0.17, 0))
	# bico pintado e laterais
	peca(corpo, capsula(0.2, 0.66), pintura, Vector3(0.46, 0.32, 0), Vector3(0, 0, PI / 2), Vector3(1.0, 1.0, 1.15))
	peca(corpo, caixa(0.62, 0.17, 0.09), pintura, Vector3(-0.14, 0.31, 0.27))
	peca(corpo, caixa(0.62, 0.17, 0.09), pintura, Vector3(-0.14, 0.31, -0.27))
	peca(corpo, caixa(0.16, 0.035, 0.42), mat(Color(1, 0.97, 0.9), 0.4), Vector3(0.45, 0.52, 0))
	peca(corpo, esfera(0.07), mat(Color(1.0, 0.95, 0.7), 0.3, 0.0, 1.4), Vector3(0.8, 0.33, 0))
	# encosto e garrafas de turbo
	peca(corpo, caixa(0.08, 0.3, 0.5), pintura, Vector3(-0.46, 0.38, 0))
	for lado: float in [-1.0, 1.0]:
		var verde := mat(Color(0.2, 0.8, 0.45, 0.82), 0.1, 0.3)
		peca(corpo, cilindro(0.09, 0.36), verde, Vector3(-0.62, 0.34, lado * 0.13), Vector3(0, 0, PI / 2))
		peca(corpo, cilindro(0.035, 0.12, 0.05), mat(Color(0.95, 0.2, 0.2), 0.4), Vector3(-0.85, 0.34, lado * 0.13), Vector3(0, 0, PI / 2))

	# piloto
	var camisa := mat(cor.lightened(0.15), 0.8)
	var tom_pele := mat(pele, 0.65)
	peca(corpo, capsula(0.17, 0.46), camisa, Vector3(-0.22, 0.49, 0), Vector3(0, 0, 0.16))
	var cabeca := Node3D.new()
	cabeca.position = Vector3(-0.2, 0.86, 0)
	corpo.add_child(cabeca)
	peca(cabeca, esfera(0.17), tom_pele, Vector3.ZERO)
	peca(cabeca, esfera(0.2), mat(capacete, 0.15, 0.4), Vector3(-0.025, 0.055, 0), Vector3.ZERO, Vector3(1.0, 0.86, 1.0))
	peca(cabeca, caixa(0.34, 0.03, 0.08), mat(Color(1, 1, 1), 0.3), Vector3(-0.04, 0.225, 0))
	peca(cabeca, caixa(0.07, 0.07, 0.26), mat(Color(0.1, 0.16, 0.3), 0.08, 0.6), Vector3(0.155, 0.025, 0))
	for lado: float in [-1.0, 1.0]:
		peca(corpo, capsula(0.055, 0.4), camisa, Vector3(0.02, 0.56, lado * 0.19), Vector3(0, lado * 0.25, PI / 2 - 0.2))
		peca(corpo, esfera(0.065), tom_pele, Vector3(0.21, 0.52, lado * 0.13))
		peca(corpo, capsula(0.07, 0.4), mat(Color(0.2, 0.26, 0.5), 0.85), Vector3(0.05, 0.3, lado * 0.12), Vector3(0, 0, PI / 2))
	peca(corpo, anel(0.1, 0.14), escuro, Vector3(0.24, 0.52, 0), Vector3(0, 0, PI / 2 - 0.45))

	# rodas de rolimã
	var rodas: Array[Node3D] = []
	var direcao: Array[Node3D] = []
	for x: float in [0.45, -0.48]:
		for z: float in [-0.52, 0.52]:
			var suporte := Node3D.new()
			suporte.position = Vector3(x, 0.17, z)
			raiz.add_child(suporte)
			var eixo := Node3D.new()
			suporte.add_child(eixo)
			var r := 0.15 if x > 0.0 else 0.18
			peca(eixo, cilindro(r, 0.13), escuro, Vector3.ZERO, Vector3(PI / 2, 0, 0))
			peca(eixo, cilindro(r * 0.62, 0.15), cromo, Vector3.ZERO, Vector3(PI / 2, 0, 0))
			peca(eixo, caixa(r * 1.1, 0.035, 0.16), escuro, Vector3.ZERO)
			rodas.append(eixo)
			if x > 0.0:
				direcao.append(suporte)

	# bolhas de refrigerante do turbo e poeira da derrapagem
	var bolhas := _particulas(Color(0.85, 1.0, 0.9, 0.9), 0.09, 34, 0.45, Vector3(-4.5, 1.0, 0), 0.6)
	bolhas.position = Vector3(-0.95, 0.34, 0)
	raiz.add_child(bolhas)
	var poeira := _particulas(Color(0.9, 0.85, 0.75, 0.55), 0.13, 22, 0.6, Vector3(-1.0, 0.9, 0), 0.9)
	poeira.position = Vector3(-0.55, 0.08, 0)
	raiz.add_child(poeira)
	return {"raiz": raiz, "corpo": corpo, "rodas": rodas, "direcao": direcao, "cabeca": cabeca, "bolhas": bolhas, "poeira": poeira}


static func _particulas(cor: Color, tam: float, quantas: int, vida: float, vel: Vector3, espalha: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var bolha := SphereMesh.new()
	bolha.radius = tam
	bolha.height = tam * 2.0
	bolha.radial_segments = 8
	bolha.rings = 4
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	bolha.material = m
	p.mesh = bolha
	p.amount = quantas
	p.lifetime = vida
	p.local_coords = false
	p.direction = vel.normalized()
	p.initial_velocity_min = vel.length() * 0.4
	p.initial_velocity_max = vel.length()
	p.spread = 40.0 * espalha
	p.gravity = Vector3(0, 0.6, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.3
	var g := Gradient.new()
	g.set_color(0, cor)
	g.set_color(1, Color(cor.r, cor.g, cor.b, 0.0))
	p.color_ramp = g
	p.emitting = false
	return p


# ------------------------------------------------------------------- cenário

static func arvore(pai: Node3D, p: Vector3, s: float, cor: Color, rng: RandomNumberGenerator) -> void:
	peca(pai, cilindro(0.14 * s, 0.9 * s, 0.1 * s), mat(Color(0.42, 0.27, 0.16)), p + Vector3(0, 0.45 * s, 0))
	var folha := mat_ruido(cor.darkened(0.35), cor.lightened(0.22), 0.07, 0.9, 0.9)
	peca(pai, esfera(0.62), folha, p + Vector3(0, 1.15 * s, 0), Vector3.ZERO, Vector3.ONE * s)
	for i in 4:
		var a := i * TAU / 4.0 + rng.randf()
		peca(pai, esfera(0.4), folha, p + Vector3(cos(a) * 0.45, 0.95 + rng.randf() * 0.45, sin(a) * 0.45) * s, Vector3.ZERO, Vector3.ONE * s * rng.randf_range(0.8, 1.15))


static func palmeira(pai: Node3D, p: Vector3, s: float, rng: RandomNumberGenerator) -> void:
	var tronco := mat(Color(0.62, 0.45, 0.26))
	var topo := p
	var curva := rng.randf_range(-0.12, 0.12)
	for i in 6:
		topo = p + Vector3(curva * i * i * 0.18, 0.16 + i * 0.3, 0) * s
		peca(pai, cilindro(0.13 - i * 0.008, 0.34), tronco, topo, Vector3(0, 0, -curva * i * 0.5), Vector3.ONE * s)
	var verde := mat(Color(0.2, 0.62, 0.28), 0.7)
	for i in 7:
		var a := i * TAU / 7.0 + rng.randf() * 0.3
		var folha := Node3D.new()
		folha.position = topo + Vector3(0, 0.2 * s, 0)
		folha.rotation = Vector3(0, a, -0.28)
		folha.scale = Vector3.ONE * s
		pai.add_child(folha)
		peca(folha, esfera(0.5), verde, Vector3(0.55, 0, 0), Vector3.ZERO, Vector3(1.25, 0.09, 0.28))
	for i in 3:
		peca(pai, esfera(0.12), mat(Color(0.5, 0.3, 0.14)), topo + Vector3(cos(i * 2.1) * 0.14, 0.04, sin(i * 2.1) * 0.14) * s, Vector3.ZERO, Vector3.ONE * s)


static func casa(pai: Node3D, p: Vector3, giro: float, parede: Color, teto: Color, noite: bool) -> void:
	var c := Node3D.new()
	c.position = p
	c.rotation.y = giro
	pai.add_child(c)
	peca(c, caixa(1.7, 1.0, 1.25), mat(parede), Vector3(0, 0.5, 0))
	peca(c, telhado(2.0, 0.72, 1.5), mat_ruido(teto.darkened(0.25), teto.lightened(0.15), 0.12, 1.4), Vector3(0, 1.36, 0))
	peca(c, caixa(0.34, 0.6, 0.06), mat(Color(0.45, 0.28, 0.16)), Vector3(0, 0.3, 0.64))
	var vidro := mat(Color(1.0, 0.85, 0.45), 0.2, 0.0, 1.8) if noite else mat(Color(0.45, 0.72, 0.92), 0.08, 0.5)
	for x: float in [-0.55, 0.55]:
		peca(c, caixa(0.42, 0.36, 0.06), mat(Color(0.98, 0.96, 0.9)), Vector3(x, 0.58, 0.63))
		peca(c, caixa(0.32, 0.26, 0.08), vidro, Vector3(x, 0.58, 0.64))
	peca(c, caixa(0.22, 0.42, 0.22), mat(Color(0.6, 0.3, 0.24)), Vector3(0.5, 1.55, -0.25))


static func barraca(pai: Node3D, p: Vector3, cor: Color, giro: float) -> void:
	var c := Node3D.new()
	c.position = p
	c.rotation.y = giro
	pai.add_child(c)
	peca(c, caixa(1.3, 0.45, 0.7), mat_ruido(Color(0.55, 0.34, 0.18), Color(0.75, 0.52, 0.3), 0.05, 1.4), Vector3(0, 0.23, 0))
	for x: float in [-0.6, 0.6]:
		peca(c, cilindro(0.035, 1.25), mat(Color(0.85, 0.85, 0.9), 0.3, 0.7), Vector3(x, 0.62, -0.28))
	for i in 7:
		peca(c, caixa(0.21, 0.07, 0.95), mat(cor if i % 2 == 0 else Color(0.97, 0.95, 0.9)), Vector3(-0.63 + i * 0.21, 1.28, 0.02), Vector3(0.22, 0, 0))
	for i in 9:
		var fruta: Color = [Color(1.0, 0.55, 0.1), Color(0.9, 0.18, 0.2), Color(0.45, 0.75, 0.2)][(i / 3) % 3]
		peca(c, esfera(0.11), mat(fruta, 0.4), Vector3(-0.48 + i * 0.12, 0.52 + (i % 2) * 0.05, 0.08 * ((i % 3) - 1)))


static func pessoa(pai: Node3D, p: Vector3, cor: Color) -> Node3D:
	var c := Node3D.new()
	c.position = p
	pai.add_child(c)
	peca(c, capsula(0.14, 0.46), mat(cor, 0.85), Vector3(0, 0.26, 0))
	var tons: Array[Color] = [Color(1.0, 0.8, 0.65), Color(0.72, 0.5, 0.34), Color(0.5, 0.33, 0.22)]
	var i := int(absf(p.x * 7.0 + p.z * 13.0))
	peca(c, esfera(0.12), mat(tons[i % 3]), Vector3(0, 0.6, 0))
	peca(c, esfera(0.125), mat([Color(0.2, 0.12, 0.08), Color(0.9, 0.75, 0.3), Color(0.35, 0.2, 0.12), cor.darkened(0.3)][i % 4]), Vector3(0, 0.65, -0.02), Vector3.ZERO, Vector3(1, 0.75, 1))
	return c


static func poste(pai: Node3D, p: Vector3, noite: bool, com_luz: bool) -> void:
	peca(pai, cilindro(0.06, 2.0), mat(Color(0.2, 0.22, 0.28), 0.4, 0.7), p + Vector3(0, 1.0, 0))
	peca(pai, esfera(0.17), mat(Color(1.0, 0.88, 0.55), 0.3, 0.0, 3.0 if noite else 0.0), p + Vector3(0, 2.1, 0))
	if noite and com_luz:
		var l := OmniLight3D.new()
		l.position = p + Vector3(0, 2.2, 0)
		l.light_color = Color(1.0, 0.8, 0.45)
		l.light_energy = 2.2
		l.omni_range = 6.5
		pai.add_child(l)


static func balao(pai: Node3D, p: Vector3, cor: Color) -> Node3D:
	var c := Node3D.new()
	c.position = p
	pai.add_child(c)
	peca(c, esfera(0.34), mat(cor, 0.15, 0.2), Vector3.ZERO, Vector3.ZERO, Vector3(1, 1.2, 1))
	peca(c, cilindro(0.008, 0.9), mat(Color(0.9, 0.9, 0.9)), Vector3(0, -0.82, 0))
	return c
