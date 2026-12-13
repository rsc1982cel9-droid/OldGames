class_name ArraiaMesa
extends Node3D
## A mesa do Arraiá em 3D: tampo pintado, trilhos, balões, barraquinhas, fogueira e a festa em volta.

const ESCALA := 50.0
## Trilho de madeira por onde a bola sobe: pontos na mesa e altura de cada um.
const RAMPA: Array[Vector3] = [
	Vector3(112, 408, 0.05), Vector3(78, 330, 0.55), Vector3(52, 220, 1.0), Vector3(62, 120, 1.15), Vector3(118, 58, 1.2),
	Vector3(70, 46, 1.2), Vector3(30, 130, 1.15), Vector3(26, 330, 1.05), Vector3(28, 560, 0.85), Vector3(40, 680, 0.55),
	Vector3(67, 738, 0.1),
]

var camera: Camera3D
var fisica: ArraiaFisica
var bolas_vis: Array[Node3D] = []
var palhetas_vis: Array[Node3D] = []
var baloes_vis: Array[Node3D] = []
var balao_brilho: Array[float] = [0.0, 0.0, 0.0]
var barracas_vis: Array[Node3D] = []
var comidas_vis: Array[MeshInstance3D] = []
var estilingues_vis: Array[MeshInstance3D] = []
var estilingue_brilho: Array[float] = [0.0, 0.0]
## Lâmpadas do tampo, por nome.
var lampadas: Dictionary = {}
var lancador_vis: MeshInstance3D
var fogo: CPUParticles3D
var fogo_luz: OmniLight3D
var fogos: Array[CPUParticles3D] = []
var chapeus: Array[Node3D] = []
var rampa_curva: Curve3D
var acesa: bool = false
var _tampo: SubViewport
var _t: float = 0.0


static func pos(p: Vector2, h: float = 0.0) -> Vector3:
	return Vector3((p.x - 260.0) / ESCALA, h, (p.y - 500.0) / ESCALA)


func montar(f: ArraiaFisica) -> void:
	fisica = f
	_luzes()
	_tampo_pintado()
	_moldura()
	_obstaculos()
	_palhetas()
	_rampa()
	_fogueira()
	_festa()


func _luzes() -> void:
	camera = Camera3D.new()
	camera.fov = 30.0
	camera.far = 200.0
	add_child(camera)
	camera.make_current()
	var lua := DirectionalLight3D.new()
	lua.rotation = Vector3(deg_to_rad(-55.0), deg_to_rad(-30.0), 0)
	lua.light_color = Color(0.75, 0.82, 1.0)
	lua.light_energy = 0.6
	lua.shadow_enabled = true
	lua.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	lua.directional_shadow_max_distance = 70.0
	add_child(lua)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.035, 0.03, 0.09)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.45, 0.7)
	env.ambient_light_energy = 0.55
	# um céu só para os reflexos da bola cromada
	var ceu := ProceduralSkyMaterial.new()
	ceu.sky_top_color = Color(0.2, 0.25, 0.7)
	ceu.sky_horizon_color = Color(1.0, 0.65, 0.35)
	ceu.ground_horizon_color = Color(0.7, 0.3, 0.25)
	ceu.ground_bottom_color = Color(0.12, 0.08, 0.2)
	var sky := Sky.new()
	sky.sky_material = ceu
	env.sky = sky
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 1.7
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_bloom = 0.02
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.15
	env.adjustment_contrast = 1.08
	we.environment = env
	add_child(we)


## Põe a câmera na distância em que a mesa inteira cabe na altura da tela.
func enquadrar() -> void:
	var inclina := deg_to_rad(57.0)
	var alvo := Vector3(0, 0, 0.5)
	var perto := 20.0
	var longe := 120.0
	for i in 30:
		var meio := (perto + longe) * 0.5
		camera.position = alvo + Vector3(0, sin(inclina), cos(inclina)) * meio
		camera.rotation = Vector3(-inclina, 0, 0)
		camera.force_update_transform()
		var cima := camera.unproject_position(Vector3(0, 0.6, -10.4)).y
		var baixo := camera.unproject_position(Vector3(0, 0.3, 10.3)).y
		if cima < 14.0 or baixo > 712.0:
			perto = meio
		else:
			longe = meio
	camera.position = alvo + Vector3(0, sin(inclina), cos(inclina)) * longe
	camera.force_update_transform()


func _tampo_pintado() -> void:
	_tampo = Arte.assar(self, _pintar, Vector2i(1040, 2000))
	(_tampo.get_child(0) as Node2D).scale = Vector2(2, 2)
	var plano := PlaneMesh.new()
	plano.size = Vector2(520.0 / ESCALA, 1000.0 / ESCALA)
	var m := StandardMaterial3D.new()
	m.albedo_texture = _tampo.get_texture()
	m.roughness = 0.32
	m.metallic_specular = 0.35
	m.emission_enabled = true
	m.emission_texture = _tampo.get_texture()
	m.emission_energy_multiplier = 0.12
	RolimaArte.peca(self, plano, m, Vector3.ZERO)


## A pintura do tampo: céu de São João, fogueira, bandeirinhas e os letreiros.
func _pintar(ci: CanvasItem) -> void:
	Gfx.vgrad(ci, Rect2(0, 0, 520, 560), Color(0.07, 0.07, 0.26), Color(0.33, 0.12, 0.4))
	Gfx.vgrad(ci, Rect2(0, 560, 520, 440), Color(0.33, 0.12, 0.4), Color(0.62, 0.2, 0.22))
	Arte.textura(ci, Rect2(0, 0, 520, 1000), "madeira", 0.16)
	for k in 130:
		var p := Vector2(fposmod(k * 137.0, 520.0), fposmod(k * 89.0, 620.0))
		ci.draw_circle(p, 0.8 + (k % 4) * 0.5, Color(1, 0.97, 0.85, 0.75))
	# lua
	RioArte.brilho(ci, Vector2(420, 120), 90.0, Color(1.0, 0.95, 0.7, 0.5))
	ci.draw_circle(Vector2(420, 120), 30.0, Color(1.0, 0.95, 0.75))
	ci.draw_circle(Vector2(408, 112), 24.0, Color(0.14, 0.09, 0.3))
	# clarão da fogueira e rosácea no meio da mesa
	RioArte.brilho(ci, Vector2(390, 180), 130.0, Color(1.0, 0.5, 0.1, 0.55))
	var c := Vector2(237, 520)
	for k in 24:
		var a := k * TAU / 24.0
		var cor := Color(1.0, 0.75, 0.2, 0.3) if k % 2 == 0 else Color(1.0, 0.3, 0.35, 0.3)
		ci.draw_colored_polygon(PackedVector2Array([c, c + Vector2.from_angle(a) * 150.0, c + Vector2.from_angle(a + TAU / 48.0) * 150.0]), cor)
	ci.draw_circle(c, 82.0, Color(0.12, 0.07, 0.26))
	ci.draw_arc(c, 82.0, 0, TAU, 64, Color(1.0, 0.8, 0.3), 5.0, true)
	ci.draw_arc(c, 150.0, 0, TAU, 80, Color(1.0, 0.8, 0.3, 0.6), 3.0, true)
	Gfx.text(ci, "ARRAIÁ", c + Vector2(0, 0), 40, Color(1.0, 0.85, 0.3), HORIZONTAL_ALIGNMENT_CENTER, 8, Color(0.5, 0.1, 0.1))
	Gfx.text(ci, "DO PINBALL", c + Vector2(0, 30), 19, Color(1.0, 0.97, 0.88), HORIZONTAL_ALIGNMENT_CENTER, 4)
	# varais de bandeirinhas pintados
	var cores: Array[Color] = [Color(0.95, 0.25, 0.3), Color(1.0, 0.8, 0.2), Color(0.2, 0.75, 0.5), Color(0.25, 0.55, 1.0), Color(0.95, 0.45, 0.8)]
	for linha in 2:
		var y := 400.0 + linha * 270.0
		for k in 20:
			var x := 8.0 + k * 26.0
			var cai := sin((k + 0.5) / 20.0 * PI) * 22.0
			ci.draw_colored_polygon(PackedVector2Array([Vector2(x, y + cai), Vector2(x + 20, y + cai), Vector2(x + 10, y + cai + 24)]), Color(cores[(k + linha) % 5], 0.8))
		ci.draw_arc(Vector2(268, y - 262), 290.0, PI * 0.35, PI * 0.65, 40, Color(1, 1, 1, 0.35), 2.0)
	# caminhos: setas para a rampa e para a fogueira
	for k in 3:
		_seta(ci, Vector2(128 + k * 14, 470 + k * 34), Vector2(-0.38, -0.92), Color(0.4, 1.0, 0.7))
		_seta(ci, Vector2(372 - k * 12, 300 + k * 40), Vector2(0.28, -0.96), Color(1.0, 0.55, 0.2))
	# letreiros
	for t: Array in [["BARRACAS", Vector2(62, 520), -PI / 2], ["COMIDAS", Vector2(415, 510), PI / 2]]:
		ci.draw_set_transform(t[1], t[2], Vector2.ONE)
		Gfx.text(ci, t[0], Vector2(0, 6), 19, Color(1.0, 0.9, 0.55), HORIZONTAL_ALIGNMENT_CENTER, 5)
		ci.draw_set_transform(Vector2.ZERO)
	Gfx.text(ci, "PAU DE SEBO", Vector2(105, 440), 13, Color(0.6, 1.0, 0.8), HORIZONTAL_ALIGNMENT_CENTER, 4)
	Gfx.text(ci, "FOGUEIRA", Vector2(390, 232), 15, Color(1.0, 0.75, 0.3), HORIZONTAL_ALIGNMENT_CENTER, 4)
	# parte de baixo: chão de terra da quadrilha
	ci.draw_colored_polygon(PackedVector2Array([Vector2(0, 850), Vector2(237, 1000), Vector2(475, 850), Vector2(475, 1000), Vector2(0, 1000)]), Color(0.12, 0.06, 0.16, 0.7))
	Gfx.text(ci, "VIVA SÃO JOÃO", Vector2(237, 760), 22, Color(1.0, 0.85, 0.4, 0.9), HORIZONTAL_ALIGNMENT_CENTER, 5)
	Gfx.vgrad(ci, Rect2(472, 250, 48, 750), Color(0.1, 0.06, 0.18, 0.4), Color(0.05, 0.03, 0.1, 0.85))


func _seta(ci: CanvasItem, p: Vector2, d: Vector2, cor: Color) -> void:
	var n := d.orthogonal()
	ci.draw_colored_polygon(PackedVector2Array([p + d * 16.0, p + n * 13.0 - d * 6.0, p - d * 1.0, p - n * 13.0 - d * 6.0]), Color(cor, 0.85))


func _barra(a: Vector2, b: Vector2, alto: float, grosso: float, m: Material, base: float = 0.0) -> MeshInstance3D:
	var pa := pos(a)
	var pb := pos(b)
	var comp := pa.distance_to(pb)
	var mi := RolimaArte.peca(self, RolimaArte.caixa(1.0, alto, grosso), m, (pa + pb) * 0.5 + Vector3(0, base + alto * 0.5, 0),
		Vector3(0, -atan2(pb.z - pa.z, pb.x - pa.x), 0), Vector3(comp, 1, 1))
	return mi


func _moldura() -> void:
	var cromo := RolimaArte.mat(Color(0.85, 0.87, 0.95), 0.18, 0.95)
	for w in fisica.paredes:
		if w["tipo"] == "portao" or w["tipo"] == "barraca" or w["tipo"] == "comida" or w["tipo"] == "estilingue":
			continue
		var a: Vector2 = w["a"]
		var b: Vector2 = w["b"]
		_barra(a, b, 0.34, 0.1, cromo)
		RolimaArte.peca(self, RolimaArte.cilindro(0.075, 0.42), cromo, pos(a, 0.21))
	# gabinete de madeira em volta
	var madeira := RolimaArte.mat_ruido(Color(0.34, 0.16, 0.08), Color(0.62, 0.34, 0.16), 0.025, 0.35, 0.4)
	for lado: float in [-1.0, 1.0]:
		RolimaArte.peca(self, RolimaArte.caixa(0.6, 0.9, 20.8), madeira, Vector3(lado * 5.55, 0.1, 0.1))
		for k in 20:
			var luz := RolimaArte.peca(self, RolimaArte.esfera(0.09), RolimaArte.mat([Color(1.0, 0.75, 0.3), Color(1.0, 0.3, 0.35), Color(0.3, 0.9, 0.7)][k % 3], 0.3, 0.0, 2.2), Vector3(lado * 5.55, 0.6, -9.6 + k * 1.0))
			luz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	RolimaArte.peca(self, RolimaArte.caixa(11.7, 1.1, 0.6), madeira, Vector3(0, 0.2, -10.3))
	RolimaArte.peca(self, RolimaArte.caixa(11.7, 0.7, 0.45), madeira, Vector3(0, -0.15, 10.3))


func _obstaculos() -> void:
	var cores: Array[Color] = [Color(1.0, 0.25, 0.3), Color(0.25, 0.65, 1.0), Color(1.0, 0.75, 0.15)]
	for o in fisica.redondos:
		var p: Vector2 = o["p"]
		var r: float = float(o["r"]) / ESCALA
		if o["tipo"] == "pino":
			RolimaArte.peca(self, RolimaArte.cilindro(r, 0.45), RolimaArte.mat(Color(0.95, 0.95, 0.95), 0.6), pos(p, 0.22))
			RolimaArte.peca(self, RolimaArte.anel(r * 0.8, r * 1.3), RolimaArte.mat(Color(0.9, 0.2, 0.25), 0.7), pos(p, 0.3))
			continue
		var cor := cores[int(o["id"])]
		var no := Node3D.new()
		no.position = pos(p)
		add_child(no)
		RolimaArte.peca(no, RolimaArte.cilindro(r * 1.12, 0.16), RolimaArte.mat(Color(0.85, 0.87, 0.95), 0.2, 0.9), Vector3(0, 0.08, 0))
		RolimaArte.peca(no, RolimaArte.cilindro(r * 0.8, 0.4), RolimaArte.mat(Color(0.98, 0.95, 0.85), 0.4), Vector3(0, 0.34, 0))
		# o balão: bojo listrado de gomos
		RolimaArte.peca(no, RolimaArte.esfera(r), RolimaArte.mat(cor, 0.22, 0.2, 0.35), Vector3(0, 0.78, 0), Vector3.ZERO, Vector3(1, 0.62, 1))
		for k in 6:
			RolimaArte.peca(no, RolimaArte.anel(r * 0.9, r * 1.01), RolimaArte.mat(Color(1.0, 0.95, 0.8), 0.4, 0.0, 0.5), Vector3(0, 0.78, 0), Vector3(PI / 2, k * PI / 6.0, 0), Vector3(1, 1, 0.62))
		RolimaArte.peca(no, RolimaArte.cilindro(r * 0.28, 0.14), RolimaArte.mat(Color(1.0, 0.85, 0.3), 0.2, 0.9, 1.0), Vector3(0, 1.2, 0))
		var l := OmniLight3D.new()
		l.name = "luz"
		l.position = Vector3(0, 1.5, 0)
		l.light_color = cor
		l.omni_range = 3.0
		l.light_energy = 0.4
		no.add_child(l)
		baloes_vis.append(no)
	# barraquinhas que caem
	for i in 4:
		var no := Node3D.new()
		no.position = pos(Vector2(30, 455 + i * 40))
		add_child(no)
		RolimaArte.peca(no, RolimaArte.caixa(0.18, 0.5, 0.58), RolimaArte.mat(Color(1.0, 0.88, 0.6), 0.5, 0.0, 0.25), Vector3(0, 0.25, 0))
		for k in 3:
			RolimaArte.peca(no, RolimaArte.caixa(0.34, 0.09, 0.19), RolimaArte.mat(Color(0.95, 0.2, 0.25) if k % 2 == 0 else Color(1, 1, 1), 0.6), Vector3(0.03, 0.55, -0.19 + k * 0.19))
		barracas_vis.append(no)
	# alvos das comidas: milho, pipoca e maçã do amor
	for i in 3:
		var a := Vector2(440, 440 + i * 52)
		var mi := _barra(a, a + Vector2(0, 36), 0.55, 0.14, RolimaArte.mat(Color(0.4, 0.35, 0.5), 0.5))
		comidas_vis.append(mi)
		var topo := pos(a + Vector2(14, 18), 0.6)
		match i:
			0:
				RolimaArte.peca(self, RolimaArte.capsula(0.13, 0.55), RolimaArte.mat(Color(1.0, 0.82, 0.2), 0.5, 0.0, 0.5), topo, Vector3(PI / 2, 0, 0))
			1:
				RolimaArte.peca(self, RolimaArte.cilindro(0.14, 0.32, 0.2), RolimaArte.mat(Color(0.95, 0.2, 0.25), 0.5), topo)
				for k in 5:
					RolimaArte.peca(self, RolimaArte.esfera(0.09), RolimaArte.mat(Color(1.0, 0.96, 0.82), 0.8, 0.0, 0.4), topo + Vector3(cos(k * 1.3) * 0.1, 0.2, sin(k * 1.3) * 0.1))
			_:
				RolimaArte.peca(self, RolimaArte.esfera(0.2), RolimaArte.mat(Color(0.9, 0.08, 0.1), 0.08, 0.3, 0.35), topo)
				RolimaArte.peca(self, RolimaArte.cilindro(0.025, 0.3), RolimaArte.mat(Color(0.8, 0.6, 0.35)), topo + Vector3(0, 0.28, 0))
	# estilingues
	for lado: float in [-1.0, 1.0]:
		var alto := Vector2(ArraiaFisica.MEIO + lado * 152.0, 692)
		var ponta := Vector2(ArraiaFisica.MEIO + lado * 100.0, 822)
		estilingues_vis.append(_barra(alto, ponta, 0.3, 0.16, RolimaArte.mat(Color(1.0, 0.8, 0.2), 0.4, 0.2, 0.3)))
		var canto := Vector2(ArraiaFisica.MEIO + lado * 152.0, 788)
		var tampa := ImmediateMesh.new()
		tampa.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		var pts: Array[Vector2] = [alto, ponta, canto]
		if lado < 0.0:
			pts = [alto, canto, ponta]
		for q in pts:
			tampa.surface_set_normal(Vector3.UP)
			tampa.surface_add_vertex(pos(q, 0.36))
		tampa.surface_end()
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.9, 0.2, 0.35, 0.8)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 0.15
		RolimaArte.peca(self, tampa, m, Vector3.ZERO)
	# lâmpadas do tampo
	for i in 3:
		_lampada("raia%d" % i, Vector2(187.5 + i * 55.0, 150), Color(1.0, 0.85, 0.3), 0.16)
	for i in 4:
		_lampada("barraca%d" % i, Vector2(78, 455 + i * 40), Color(1.0, 0.35, 0.35), 0.13)
	for i in 3:
		_lampada("comida%d" % i, Vector2(394, 458 + i * 52), Color(0.4, 1.0, 0.5), 0.14)
		_lampada("missao%d" % i, Vector2(197 + i * 40, 578), [Color(1.0, 0.4, 0.4), Color(1.0, 0.8, 0.25), Color(0.4, 1.0, 0.6)][i], 0.2)
	for i in 5:
		_lampada("bandeira%d" % i, Vector2(157 + i * 40, 705), Color(0.45, 0.75, 1.0), 0.14)
	_lampada("fogueira", Vector2(390, 200), Color(1.0, 0.55, 0.1), 0.24)
	_lampada("salva", Vector2(237, 915), Color(0.3, 1.0, 0.9), 0.2)
	_lampada("extra", Vector2(237, 855), Color(1.0, 0.5, 0.9), 0.2)
	# o buraco da fogueira
	RolimaArte.peca(self, RolimaArte.anel(0.26, 0.4), RolimaArte.mat(Color(0.85, 0.87, 0.95), 0.15, 0.95), pos(Vector2(390, 175), 0.04))
	RolimaArte.peca(self, RolimaArte.cilindro(0.27, 0.02), RolimaArte.mat(Color(0.02, 0.01, 0.02), 1.0), pos(Vector2(390, 175), 0.012))
	lancador_vis = RolimaArte.peca(self, RolimaArte.cilindro(0.24, 0.35), RolimaArte.mat(Color(0.95, 0.2, 0.25), 0.2, 0.6), pos(Vector2(492.5, 985), 0.2), Vector3(PI / 2, 0, 0))


func _lampada(nome: String, p: Vector2, cor: Color, r: float) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = cor.darkened(0.55)
	m.roughness = 0.15
	m.emission_enabled = true
	m.emission = cor
	m.emission_energy_multiplier = 0.08
	var mi := RolimaArte.peca(self, RolimaArte.cilindro(r, 0.03), m, pos(p, 0.02))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lampadas[nome] = m


func lampada(nome: String, ligada: bool) -> void:
	var m: StandardMaterial3D = lampadas[nome]
	m.emission_energy_multiplier = 2.4 if ligada else 0.08


func _palhetas() -> void:
	for k in 2:
		var no := Node3D.new()
		no.position = pos(fisica.palhetas[k]["pivo"])
		add_child(no)
		var comp := ArraiaFisica.PALHETA / ESCALA
		var corpo := ImmediateMesh.new()
		corpo.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		var r0 := 12.0 / ESCALA
		var r1 := 7.5 / ESCALA
		var borda: Array[Vector3] = []
		for i in 9:
			var a := PI / 2 + i * PI / 8.0
			borda.append(Vector3(cos(a) * r0, 0, sin(a) * r0))
		for i in 9:
			var a := -PI / 2 + i * PI / 8.0
			borda.append(Vector3(comp + cos(a) * r1, 0, sin(a) * r1))
		var alto := Vector3(0, 0.42, 0)
		var meio := Vector3(comp * 0.4, 0.42, 0)
		for i in borda.size():
			var a := borda[i]
			var b := borda[(i + 1) % borda.size()]
			for v: Vector3 in [meio, a + alto, b + alto]:
				corpo.surface_set_normal(Vector3.UP)
				corpo.surface_add_vertex(v)
			var n := (b - a).cross(Vector3.UP).normalized()
			for v: Vector3 in [a + alto, a, b, a + alto, b, b + alto]:
				corpo.surface_set_normal(-n)
				corpo.surface_add_vertex(v)
		corpo.surface_end()
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.95, 0.93, 0.85)
		m.roughness = 0.25
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		RolimaArte.peca(no, corpo, m, Vector3.ZERO)
		RolimaArte.peca(no, RolimaArte.caixa(comp * 0.75, 0.04, 0.1), RolimaArte.mat(Color(0.95, 0.15, 0.2), 0.3, 0.0, 0.6), Vector3(comp * 0.48, 0.44, 0))
		RolimaArte.peca(no, RolimaArte.cilindro(0.1, 0.1), RolimaArte.mat(Color(1.0, 0.8, 0.25), 0.2, 0.9), Vector3(0, 0.48, 0))
		palhetas_vis.append(no)


func _rampa() -> void:
	rampa_curva = Curve3D.new()
	var pts: Array[Vector3] = []
	for q in RAMPA:
		pts.append(pos(Vector2(q.x, q.y), q.z))
	for i in pts.size():
		var antes := pts[maxi(0, i - 1)]
		var depois := pts[mini(pts.size() - 1, i + 1)]
		var t := (depois - antes) / 6.0
		rampa_curva.add_point(pts[i], -t, t)
	# dois trilhos finos com dormentes de madeira, sem esconder o que está embaixo
	var total := rampa_curva.get_baked_length()
	var cromo := RolimaArte.mat(Color(1.0, 0.82, 0.35), 0.2, 0.9)
	var madeira := RolimaArte.mat(Color(0.62, 0.38, 0.18), 0.6)
	var passos := int(total / 0.3)
	var antes_e := Vector3.ZERO
	var antes_d := Vector3.ZERO
	for i in passos + 1:
		var s := total * i / passos
		var p := rampa_curva.sample_baked(s)
		var rumo := (rampa_curva.sample_baked(minf(total, s + 0.1)) - rampa_curva.sample_baked(maxf(0.0, s - 0.1))).normalized()
		var lado := rumo.cross(Vector3.UP).normalized() * 0.3
		var e := p - lado + Vector3(0, 0.16, 0)
		var d := p + lado + Vector3(0, 0.16, 0)
		if i > 0:
			_cano(antes_e, e, 0.035, cromo)
			_cano(antes_d, d, 0.035, cromo)
		if i % 4 == 0:
			_cano(e - Vector3(0, 0.16, 0), d - Vector3(0, 0.16, 0), 0.03, madeira)
		antes_e = e
		antes_d = d


func _cano(a: Vector3, b: Vector3, r: float, m: Material) -> void:
	var d := b - a
	var comp := d.length()
	if comp < 0.001:
		return
	var mi := RolimaArte.peca(self, RolimaArte.cilindro(r, 1.0), m, (a + b) * 0.5)
	mi.basis = Basis(Quaternion(Vector3.UP, d / comp)).scaled_local(Vector3(1, comp * 1.08, 1))


func _fogueira() -> void:
	var base := pos(Vector2(412, 112))
	var tora := RolimaArte.mat_ruido(Color(0.3, 0.16, 0.08), Color(0.55, 0.33, 0.16), 0.06, 1.6)
	for andar in 4:
		var larg := 1.05 - andar * 0.16
		for lado: float in [-1.0, 1.0]:
			var giro := (andar % 2) * PI / 2
			var desvio := Vector3(0, 0.1 + andar * 0.17, lado * larg * 0.38).rotated(Vector3.UP, giro)
			RolimaArte.peca(self, RolimaArte.cilindro(0.09, larg), tora, base + desvio, Vector3(0, giro, PI / 2))
	fogo = RolimaArte._particulas(Color(1.0, 0.55, 0.1, 0.9), 0.17, 60, 0.7, Vector3(0, 1.6, 0), 0.5)
	fogo.gravity = Vector3(0, 1.5, 0)
	fogo.position = base + Vector3(0, 0.55, 0)
	add_child(fogo)
	fogo.emitting = true
	fogo_luz = OmniLight3D.new()
	fogo_luz.position = base + Vector3(-0.3, 2.0, 0.5)
	fogo_luz.light_color = Color(1.0, 0.55, 0.2)
	fogo_luz.omni_range = 8.0
	add_child(fogo_luz)


## A quermesse em volta da mesa: chão, bandeirinhas, lanternas, gente e os fogos.
func _festa() -> void:
	var chao := PlaneMesh.new()
	chao.size = Vector2(70, 60)
	RolimaArte.peca(self, chao, RolimaArte.mat_ruido(Color(0.08, 0.06, 0.13), Color(0.2, 0.13, 0.2), 0.03, 0.12), Vector3(0, -1.6, 0))
	var cores: Array[Color] = [Color(0.95, 0.25, 0.3), Color(1.0, 0.8, 0.2), Color(0.2, 0.75, 0.5), Color(0.25, 0.55, 1.0), Color(0.95, 0.45, 0.8)]
	var rng := RandomNumberGenerator.new()
	rng.seed = 24
	for lado: float in [-1.0, 1.0]:
		for fila in 3:
			var z := -8.0 + fila * 7.0
			for k in 14:
				var x := lado * (6.6 + k * 0.75)
				var cai := sin((k + 0.5) / 14.0 * PI) * 0.7
				var b := RolimaArte.peca(self, RolimaArte.telhado(0.5, 0.6, 0.05), RolimaArte.mat(cores[(k + fila) % 5], 0.8, 0.0, 0.35), Vector3(x, 2.2 - cai, z), Vector3(PI, 0, 0))
				b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				if k % 4 == 2:
					RolimaArte.peca(self, RolimaArte.esfera(0.22), RolimaArte.mat(Color(1.0, 0.7, 0.3), 0.4, 0.0, 2.5), Vector3(x, 1.6 - cai, z))
			RolimaArte.poste(self, Vector3(lado * 17.0, -1.6, z), true, false)
		for k in 3:
			RolimaArte.barraca(self, Vector3(lado * (9.0 + k % 2 * 3.0), -1.6, -5.0 + k * 6.0), cores[(k + int(lado) + 1) % 5], -lado * 0.7)
		for k in 14:
			var p := Vector3(lado * rng.randf_range(7.0, 16.0), -1.6, rng.randf_range(-9.0, 9.0))
			var gente := RolimaArte.pessoa(self, p, cores[rng.randi() % 5])
			gente.scale = Vector3.ONE * 1.6
			# chapéu de palha
			RolimaArte.peca(gente, RolimaArte.cilindro(0.22, 0.03), RolimaArte.mat(Color(0.95, 0.8, 0.45)), Vector3(0, 0.71, 0))
			RolimaArte.peca(gente, RolimaArte.cilindro(0.11, 0.12, 0.07), RolimaArte.mat(Color(0.95, 0.8, 0.45)), Vector3(0, 0.77, 0))
			chapeus.append(gente)
	for k in 5:
		var f := RolimaArte._particulas(cores[k], 0.12, 70, 1.1, Vector3(0, 0.1, 0), 1.0)
		f.spread = 180.0
		f.initial_velocity_min = 2.0
		f.initial_velocity_max = 5.0
		f.gravity = Vector3(0, -2.0, 0)
		f.explosiveness = 0.96
		f.one_shot = true
		f.position = Vector3(-9.0 + k * 4.5, 3.0, -8.0 + (k % 2) * 4.0)
		add_child(f)
		fogos.append(f)


func soltar_fogos() -> void:
	for f in fogos:
		f.restart()
		f.emitting = true


## Atualiza tudo que se mexe. `bolas` vem da regra do jogo; "h" é a altura de quem está na rampa.
func atualizar(delta: float, bolas: Array[Dictionary], forca: float) -> void:
	_t += delta
	while bolas_vis.size() < bolas.size():
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.92, 0.94, 1.0)
		m.metallic = 1.0
		m.roughness = 0.08
		m.emission_enabled = true
		m.emission = Color(0.75, 0.8, 1.0)
		m.emission_energy_multiplier = 0.42
		var esfera := SphereMesh.new()
		esfera.radius = ArraiaFisica.RAIO * 1.08 / ESCALA
		esfera.height = esfera.radius * 2.0
		bolas_vis.append(RolimaArte.peca(self, esfera, m, Vector3.ZERO))
	for i in bolas_vis.size():
		var v := bolas_vis[i]
		v.visible = i < bolas.size() and not bool(bolas[i].get("sumida", false))
		if v.visible:
			var b := bolas[i]
			if float(b.get("rampa", -1.0)) >= 0.0:
				v.position = rampa_curva.sample_baked(float(b["rampa"])) + Vector3(0, ArraiaFisica.RAIO / ESCALA + 0.12, 0)
			else:
				v.position = pos(b["p"], ArraiaFisica.RAIO / ESCALA)
	for k in 2:
		palhetas_vis[k].rotation.y = -float(fisica.palhetas[k]["ang"])
	for i in 3:
		balao_brilho[i] = maxf(0.0, balao_brilho[i] - delta * 4.0)
		var no := baloes_vis[i]
		no.scale = Vector3.ONE * (1.0 + balao_brilho[i] * 0.16)
		(no.get_node("luz") as OmniLight3D).light_energy = 0.4 + balao_brilho[i] * 4.0
	for i in 2:
		estilingue_brilho[i] = maxf(0.0, estilingue_brilho[i] - delta * 5.0)
		estilingues_vis[i].scale.z = 1.0 + estilingue_brilho[i] * 1.8
	lancador_vis.position.z = pos(Vector2(0, 985)).z + forca * 0.5
	var tremor := 1.0 + sin(_t * 17.0) * 0.12 + sin(_t * 29.0) * 0.08
	fogo_luz.light_energy = (3.2 if acesa else 1.3) * tremor
	fogo.scale_amount_max = 2.6 if acesa else 1.2
	for i in chapeus.size():
		chapeus[i].position.y = -1.6 + absf(sin(_t * 4.0 + i)) * 0.25
