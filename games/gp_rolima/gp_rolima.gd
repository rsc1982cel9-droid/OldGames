extends Minigame
## Grande Prêmio Rolimã — oito corridas de carrinhos de rolimã, vistas do alto.
## Chegue em 1º ou 2º para avançar; senão, gasta uma das três fichas e corre de novo.
## Parafusos na pista compram melhorias entre as corridas; o turbo é de garrafa de refrigerante.

enum State { GRID, RACE, FINISH, SHOP }

const PILOTOS: Array[Dictionary] = [
	{"nome": "Você", "cor": Color(0.93, 0.16, 0.16), "capacete": Color(1.0, 0.85, 0.15), "pele": Color(1.0, 0.8, 0.64), "linha": 0.0},
	{"nome": "Zeca", "cor": Color(0.12, 0.46, 0.95), "capacete": Color(0.95, 0.95, 1.0), "pele": Color(0.62, 0.43, 0.28), "linha": -0.45},
	{"nome": "Dona Cida", "cor": Color(0.62, 0.22, 0.85), "capacete": Color(1.0, 0.5, 0.75), "pele": Color(0.95, 0.74, 0.58), "linha": 0.4},
	{"nome": "Tonho", "cor": Color(0.1, 0.68, 0.3), "capacete": Color(1.0, 0.55, 0.1), "pele": Color(0.48, 0.32, 0.22), "linha": 0.1},
]
const MELHORIAS: Array[Dictionary] = [
	{"nome": "Rolamentos", "desc": "Corre mais rápido", "preco": 3},
	{"nome": "Borracha", "desc": "Segura melhor nas curvas", "preco": 3},
	{"nome": "Empurrão", "desc": "Arranca mais forte", "preco": 3},
	{"nome": "Garrafa extra", "desc": "Mais um turbo por corrida", "preco": 3},
]
const RAIO := 19.0

var pista: RolimaPista = RolimaPista.new()
var cena: Node3D
var mundo3d: Node3D
var camera: Camera3D
var sol: DirectionalLight3D
var ambiente: Environment
var marcas: MultiMesh
var marca_i: int = 0

var state: State = State.GRID
var state_t: float = 0.0
var corrida: int = 0
var voltas: int = 3
var fichas: int = 3
var parafusos: int = 0
## Nível de cada melhoria comprada, na ordem de MELHORIAS.
var niveis: Array[int] = [0, 0, 0, 0]
var carros: Array[Dictionary] = []
var chegada: Array[int] = []
var itens: Array[Dictionary] = []
var manchas: Array[Dictionary] = []
var galinhas: Array[Dictionary] = []
var turbos: int = 2
var item_t: float = 3.0
var motor_t: float = 0.0
var escolha: int = 0
var msaa_antes: int = 0


func configure() -> void:
	game_id = "rolima"
	accent = Color(1.0, 0.75, 0.2)
	touch_actions = ["left", "right", "down", "action", "special"]
	touch_labels = {"action": "ACELERA", "special": "TURBO"}
	particulas = ""
	vinheta = 0.34
	luz_cor = Color(1.0, 0.85, 0.55, 0.07)


func setup() -> void:
	msaa_antes = get_viewport().msaa_3d
	get_viewport().msaa_3d = Viewport.MSAA_4X
	_montar_mundo()
	_nova_corrida()


func _exit_tree() -> void:
	get_viewport().msaa_3d = msaa_antes as Viewport.MSAA


func _montar_mundo() -> void:
	mundo3d = Node3D.new()
	add_child(mundo3d)
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 18.3
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	var inclina := deg_to_rad(60.0)
	camera.size = 32.0 * 9.0 / 16.0
	camera.position = Vector3(0, sin(inclina), cos(inclina)) * 30.0
	camera.rotation = Vector3(-inclina, 0, 0)
	camera.far = 80.0
	mundo3d.add_child(camera)
	camera.make_current()
	sol = DirectionalLight3D.new()
	sol.rotation = Vector3(deg_to_rad(-48.0), deg_to_rad(-38.0), 0)
	sol.shadow_enabled = true
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sol.directional_shadow_max_distance = 55.0
	sol.shadow_blur = 1.4
	mundo3d.add_child(sol)
	var we := WorldEnvironment.new()
	ambiente = Environment.new()
	ambiente.background_mode = Environment.BG_COLOR
	ambiente.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	ambiente.tonemap_white = 1.8
	ambiente.glow_enabled = true
	ambiente.glow_intensity = 0.55
	ambiente.glow_bloom = 0.0
	ambiente.adjustment_enabled = true
	ambiente.adjustment_saturation = 1.18
	ambiente.adjustment_contrast = 1.12
	we.environment = ambiente
	mundo3d.add_child(we)


func _clima() -> void:
	var fundo := Color(0.4, 0.55, 0.3)
	if pista.noite:
		sol.light_color = Color(0.55, 0.66, 1.0)
		sol.light_energy = 0.55
		ambiente.ambient_light_color = Color(0.36, 0.4, 0.7)
		ambiente.ambient_light_energy = 0.75
		fundo = Color(0.04, 0.05, 0.12)
	elif pista.tema == "serra":
		sol.light_color = Color(0.85, 0.9, 1.0)
		sol.light_energy = 0.62
		ambiente.ambient_light_color = Color(0.62, 0.7, 0.8)
		ambiente.ambient_light_energy = 0.55
	else:
		sol.light_color = Color(1.0, 0.93, 0.78)
		sol.light_energy = 0.82
		ambiente.ambient_light_color = Color(0.6, 0.7, 0.92)
		ambiente.ambient_light_energy = 0.42
	ambiente.background_color = fundo
	luz_cor = Color(0.4, 0.5, 1.0, 0.08) if pista.noite else Color(1.0, 0.85, 0.55, 0.07)
	particulas = "vagalumes" if pista.noite else ("folhas" if pista.tema == "sitio" or pista.tema == "serra" else "")


# ------------------------------------------------------------------ corrida

func _nova_corrida() -> void:
	pista.carregar(corrida)
	if cena != null:
		cena.queue_free()
	cena = Node3D.new()
	mundo3d.add_child(cena)
	pista.montar(cena)
	_clima()
	_criar_marcas()
	voltas = 3 if corrida < 4 else 4
	turbos = 2 + niveis[3]
	chegada.clear()
	carros.clear()
	itens.clear()
	manchas.clear()
	galinhas.clear()
	var n := pista.meio.size()
	# o jogador larga por último, para ter de ultrapassar
	var ordem: Array[int] = [3, 0, 1, 2]
	for i in 4:
		var d: Dictionary = PILOTOS[i]
		var vaga := ordem[i]
		var idx := n - 4 - vaga * 5
		var pos := pista.ponto(idx) + pista.direcao(idx).orthogonal() * (44.0 if vaga % 2 == 0 else -44.0)
		var m := RolimaArte.carrinho(d["cor"], d["capacete"], d["pele"])
		cena.add_child(m["raiz"])
		if i == 0:
			# aro dourado no chão: é o seu carrinho
			var aro := RolimaArte.peca(m["raiz"], RolimaArte.anel(0.78, 0.9), RolimaArte.mat(Color(1.0, 0.85, 0.2), 0.5, 0.0, 1.6), Vector3(0, 0.03, 0), Vector3.ZERO, Vector3(1.0, 0.25, 0.85))
			aro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if pista.noite:
			var farol := SpotLight3D.new()
			farol.position = Vector3(0.7, 0.55, 0)
			farol.rotation = Vector3(deg_to_rad(-14.0), -PI / 2, 0)
			farol.spot_range = 6.0
			farol.spot_angle = 28.0
			farol.light_energy = 3.0
			farol.light_color = Color(1.0, 0.93, 0.7)
			(m["raiz"] as Node3D).add_child(farol)
		carros.append({
			"id": i, "pos": pos, "ang": pista.direcao(idx).angle(), "vel": Vector2.ZERO,
			# "prog" conta amostras andadas desde a linha de largada (começa negativo)
			"idx": idx, "prog": idx - n, "turbo": 0.0, "gira": 0.0, "lento": 0.0,
			"vira": 0.0, "roda": 0.0, "imune": 0.0, "parado": 0.0, "marco": idx - n, "modelo": m, "fim": false, "nitro_ia": randf_range(3.0, 9.0),
			"sorte": randf_range(-1.0, 1.0),
		})
		_posicionar(carros[i])
	_criar_perigos()
	state = State.GRID
	state_t = 3.6
	item_t = 2.0


func _criar_marcas() -> void:
	marcas = MultiMesh.new()
	marcas.transform_format = MultiMesh.TRANSFORM_3D
	marcas.mesh = RolimaArte.caixa(0.2, 0.004, 0.09)
	marcas.instance_count = 500
	for i in 500:
		marcas.set_instance_transform(i, Transform3D(Basis(), Vector3(0, -5, 0)))
	marca_i = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = marcas
	mi.material_override = RolimaArte.mat(Color(0.03, 0.03, 0.04, 0.55), 1.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cena.add_child(mi)


func _criar_perigos() -> void:
	var n := pista.meio.size()
	var oleos := mini(5, corrida)
	for k in oleos:
		var i := int(n * (k + 1.0) / (oleos + 1.6)) + 9
		_mancha("oleo", pista.ponto(i) + pista.direcao(i).orthogonal() * randf_range(-0.5, 0.5) * pista.meia)
	if pista.tema in ["sitio", "serra", "final"]:
		for k in 3:
			var i := int(n * (k + 0.55) / 3.0)
			_mancha("lama", pista.ponto(i) + pista.direcao(i).orthogonal() * (0.45 if k % 2 == 0 else -0.45) * pista.meia)
	if pista.tema in ["feira", "sitio", "final"]:
		for k in 2:
			var i := int(n * (0.3 + 0.4 * k))
			var g := Node3D.new()
			cena.add_child(g)
			RolimaArte.peca(g, RolimaArte.esfera(0.2), RolimaArte.mat(Color(0.98, 0.97, 0.92)), Vector3(0, 0.27, 0), Vector3.ZERO, Vector3(1.2, 1.0, 0.95))
			RolimaArte.peca(g, RolimaArte.esfera(0.12), RolimaArte.mat(Color(0.98, 0.97, 0.92)), Vector3(0.22, 0.45, 0))
			RolimaArte.peca(g, RolimaArte.caixa(0.1, 0.09, 0.04), RolimaArte.mat(Color(0.9, 0.12, 0.12)), Vector3(0.22, 0.59, 0))
			RolimaArte.peca(g, RolimaArte.cilindro(0.045, 0.12, 0.0), RolimaArte.mat(Color(1.0, 0.65, 0.1)), Vector3(0.36, 0.44, 0), Vector3(0, 0, -PI / 2))
			galinhas.append({"i": i, "fase": k * 2.4, "no": g, "pos": pista.ponto(i)})


func _mancha(tipo: String, p: Vector2) -> void:
	var m := RolimaArte.mat(Color(0.04, 0.03, 0.08), 0.04, 0.7) if tipo == "oleo" else RolimaArte.mat_ruido(Color(0.2, 0.12, 0.06), Color(0.4, 0.26, 0.13), 0.1, 1.5, 0.4)
	for k in 5:
		var q := p + Vector2.from_angle(k * 1.3) * (0.0 if k == 0 else 13.0)
		RolimaArte.peca(cena, RolimaArte.cilindro(0.34 if k == 0 else 0.22, 0.012), m, RolimaPista.mundo(q, 0.03 + k * 0.001))
	manchas.append({"tipo": tipo, "pos": p, "r": 24.0})


func _criar_item() -> void:
	var tipo := "parafuso" if randf() < 0.8 else "garrafa"
	var lider := 0
	for c in carros:
		if int(c["id"]) == 0:
			lider = c["idx"]
	var i := lider + randi_range(25, pista.meio.size() - 20)
	var p := pista.ponto(i) + pista.direcao(i).orthogonal() * randf_range(-0.65, 0.65) * pista.meia
	var no := Node3D.new()
	no.position = RolimaPista.mundo(p, 0.34)
	cena.add_child(no)
	if tipo == "parafuso":
		var ouro := RolimaArte.mat(Color(1.0, 0.8, 0.2), 0.2, 0.9, 0.7)
		RolimaArte.peca(no, RolimaArte.cilindro(0.2, 0.09), ouro, Vector3(0, 0.14, 0))
		RolimaArte.peca(no, RolimaArte.cilindro(0.08, 0.3), ouro, Vector3(0, -0.04, 0))
	else:
		RolimaArte.peca(no, RolimaArte.cilindro(0.13, 0.34), RolimaArte.mat(Color(0.2, 0.95, 0.5), 0.1, 0.3, 0.9), Vector3.ZERO)
		RolimaArte.peca(no, RolimaArte.cilindro(0.05, 0.12), RolimaArte.mat(Color(1.0, 0.25, 0.2), 0.3, 0.0, 0.8), Vector3(0, 0.23, 0))
	RolimaArte.peca(no, RolimaArte.anel(0.3, 0.34), RolimaArte.mat(Color(1.0, 0.95, 0.6), 0.3, 0.0, 2.0), Vector3(0, -0.28, 0))
	itens.append({"tipo": tipo, "pos": p, "no": no, "vida": 9.0})


# -------------------------------------------------------------------- lógica

func tick(delta: float) -> void:
	info_text = "Corrida %d/8  •  %s" % [corrida + 1, pista.nome]
	_animar_cenario(delta)
	match state:
		State.GRID:
			var antes := ceili(state_t)
			state_t -= delta
			if ceili(state_t) != antes and state_t < 3.0:
				Game.note(440.0 if state_t > 0.0 else 880.0, 0.25, 0.2)
			if state_t <= 0.0:
				state = State.RACE
				state_t = 0.0
		State.RACE:
			state_t += delta
			_correr(delta)
		State.FINISH:
			state_t += delta
			_correr(delta)
			if state_t > 1.2 and (state_t > 6.0 or Input.is_action_just_pressed("action")):
				_encerrar_corrida()
		State.SHOP:
			state_t += delta
			if Input.is_action_just_pressed("left"):
				escolha = (escolha + 4) % 5
				Game.sfx("step")
			if Input.is_action_just_pressed("right"):
				escolha = (escolha + 1) % 5
				Game.sfx("step")
			if state_t > 0.4 and Input.is_action_just_pressed("action"):
				_comprar(escolha)


func _animar_cenario(delta: float) -> void:
	for i in pista.torcida.size():
		var t := pista.torcida[i]
		var base: float = t.get_meta("y", t.position.y)
		t.set_meta("y", base)
		t.position.y = base + absf(sin(time * 5.0 + i)) * 0.09
	for i in pista.baloes.size():
		pista.baloes[i].rotation.z = sin(time * 1.4 + i) * 0.12
	for r in pista.girando:
		r.rotation.z += delta * 0.5


func _correr(delta: float) -> void:
	item_t -= delta
	if item_t <= 0.0 and itens.size() < 3:
		item_t = randf_range(2.0, 3.5)
		_criar_item()
	for i in range(itens.size() - 1, -1, -1):
		var it := itens[i]
		it["vida"] = float(it["vida"]) - delta
		var no: Node3D = it["no"]
		no.rotation.y += delta * 3.0
		no.position.y = 0.36 + sin(time * 5.0) * 0.06
		no.visible = float(it["vida"]) > 2.0 or fmod(time * 8.0, 2.0) < 1.3
		if float(it["vida"]) <= 0.0:
			no.queue_free()
			itens.remove_at(i)
	for g in galinhas:
		var i: int = g["i"]
		var lado := sin(time * 0.8 + float(g["fase"]))
		g["pos"] = pista.ponto(i) + pista.direcao(i).orthogonal() * lado * (pista.meia - 14.0)
		var no: Node3D = g["no"]
		no.position = RolimaPista.mundo(g["pos"], absf(sin(time * 9.0)) * 0.08)
		var rumo := pista.direcao(i).orthogonal() * signf(cos(time * 0.8 + float(g["fase"])))
		no.rotation.y = -rumo.angle()

	for c in carros:
		_dirigir(c, delta)
	_colisoes()
	for c in carros:
		_na_pista(c)
		_posicionar(c)

	motor_t -= delta
	if motor_t <= 0.0 and state == State.RACE:
		motor_t = 0.09
		Game.engine(55.0 + Vector2(carros[0]["vel"]).length() * 0.35)


func _dirigir(c: Dictionary, delta: float) -> void:
	var id: int = c["id"]
	var vel: Vector2 = c["vel"]
	var ang: float = c["ang"]
	var frente := Vector2.from_angle(ang)
	var rapidez := vel.dot(frente)
	var vmax := 0.0
	var forca := 0.0
	var aderencia := 0.0
	var acel := 0.0
	var vira := 0.0
	var freio := false
	if id == 0:
		vmax = 262.0 + niveis[0] * 14.0
		forca = 230.0 + niveis[2] * 45.0
		aderencia = 5.2 + niveis[1] * 1.5
		if state == State.RACE:
			vira = Input.get_axis("left", "right")
			acel = 1.0 if Input.is_action_pressed("action") or Input.is_action_pressed("up") else 0.0
			freio = Input.is_action_pressed("down")
			if Input.is_action_just_pressed("special") and turbos > 0 and float(c["turbo"]) <= 0.0:
				turbos -= 1
				c["turbo"] = 1.5
				Game.sfx("splash")
		else:
			acel = 0.0
	else:
		# adversários: miram um ponto à frente e tiram o pé antes das curvas
		var i: int = c["idx"]
		var alcance := 6 + int(absf(rapidez) / 46.0)
		var linha: float = PILOTOS[id]["linha"]
		var deslocar := linha * pista.meia * (0.55 + 0.25 * sin(time * 0.6 + id * 2.0))
		var lado_pista := pista.direcao(i + alcance).orthogonal()
		var alvo := pista.ponto(i + alcance) + lado_pista * deslocar
		# mancha no caminho: passa pelo outro lado
		for m in manchas:
			var ate := Vector2(m["pos"]) - alvo
			if ate.length() < 34.0:
				var onde := (Vector2(m["pos"]) - pista.ponto(i + alcance)).dot(lado_pista)
				alvo = pista.ponto(i + alcance) - lado_pista * (signf(onde) if absf(onde) > 1.0 else 1.0) * (pista.meia - 20.0)
		var erro := wrapf((alvo - Vector2(c["pos"])).angle() - ang, -PI, PI)
		vira = clampf(erro * 4.0, -1.0, 1.0)
		var curva := 0.0
		for passo in [alcance, alcance + 7, alcance + 14]:
			curva = maxf(curva, absf(pista.direcao(i).angle_to(pista.direcao(i + passo))))
		vmax = minf(322.0, 206.0 + corrida * 11.0 + (3 - id) * 7.0 + float(c["sorte"]) * 6.0)
		vmax *= clampf(1.1 - curva * 0.3, 0.55, 1.0)
		if absf(erro) > 0.9:
			vmax = minf(vmax, 110.0)
		# quem fica muito para trás aperta um pouco, quem dispara alivia
		var frente_jogador: int = int(c["prog"]) - int(carros[0]["prog"])
		vmax *= clampf(1.0 - frente_jogador * 0.0007, 0.9, 1.09)
		forca = 205.0 + corrida * 10.0
		aderencia = 8.0
		acel = 1.0 if rapidez < vmax else 0.0
		c["nitro_ia"] = float(c["nitro_ia"]) - delta
		if float(c["nitro_ia"]) <= 0.0 and curva < 0.4 and corrida >= 2:
			c["nitro_ia"] = randf_range(7.0, 14.0)
			c["turbo"] = 0.9
	if bool(c["fim"]):
		acel = 0.0
		c["turbo"] = 0.0

	c["turbo"] = maxf(0.0, float(c["turbo"]) - delta)
	var girava := float(c["gira"]) > 0.0
	c["gira"] = maxf(0.0, float(c["gira"]) - delta)
	c["imune"] = maxf(0.0, float(c["imune"]) - delta)
	if girava and float(c["gira"]) <= 0.0:
		# termina a rodada já virado para o lado certo
		ang = pista.direcao(int(c["idx"])).angle()
		c["imune"] = 1.6
	if float(c["turbo"]) > 0.0:
		vmax *= 1.38
		forca *= 2.4
		acel = 1.0
	var lama := 0.0
	for m in manchas:
		if Vector2(c["pos"]).distance_to(m["pos"]) < float(m["r"]):
			if m["tipo"] == "lama":
				lama = 1.0
			elif float(c["gira"]) <= 0.0 and float(c["imune"]) <= 0.0 and rapidez > 80.0:
				c["gira"] = 0.75
				if id == 0:
					Game.sfx("skid")
	for g in galinhas:
		if Vector2(c["pos"]).distance_to(g["pos"]) < 24.0 and float(c["gira"]) <= 0.0 and float(c["imune"]) <= 0.0:
			c["gira"] = 0.6
			vel *= 0.45
			burst(_tela(g["pos"], 0.4), Color(1, 1, 1), 12, 160.0, 160.0)
			if id == 0:
				Game.sfx("monkey")
	if lama > 0.0:
		vmax *= 0.55

	if float(c["gira"]) > 0.0:
		ang += 11.0 * delta
		vel *= exp(-0.9 * delta)
	else:
		# dá para manobrar mesmo quase parado; só inverte quando está dando ré
		var manobra := clampf(absf(rapidez) / 90.0, 0.45, 1.0) if absf(rapidez) > 8.0 or acel > 0.0 else 0.0
		ang += vira * (3.6 if id == 0 else 4.6) * manobra * (-1.0 if rapidez < -20.0 else 1.0) * delta
		frente = Vector2.from_angle(ang)
		var longe := vel.dot(frente)
		var lado := vel - frente * longe
		lado *= exp(-aderencia * delta)
		if acel > 0.0 and longe < vmax:
			longe = minf(vmax, longe + forca * delta)
		elif freio:
			longe = maxf(-70.0, longe - 420.0 * delta)
		else:
			longe = move_toward(longe, 0.0, 95.0 * delta)
		if longe > vmax:
			longe = move_toward(longe, vmax, 260.0 * delta)
		vel = frente * longe + lado
	c["ang"] = ang
	c["vel"] = vel
	c["vira"] = vira
	c["pos"] = Vector2(c["pos"]) + vel * delta
	c["roda"] = float(c["roda"]) + vel.dot(frente) * delta / 6.0

	if id != 0 and not bool(c["fim"]):
		c["parado"] = float(c["parado"]) + delta
		if int(c["prog"]) - int(c["marco"]) >= 6:
			c["marco"] = c["prog"]
			c["parado"] = 0.0
		elif float(c["parado"]) > 1.2:
			c["parado"] = 0.0
			var rumo := pista.direcao(int(c["idx"]) + 2)
			c["pos"] = Vector2(c["pos"]).lerp(pista.ponto(int(c["idx"])), 0.7)
			c["ang"] = rumo.angle()
			c["vel"] = rumo * 110.0
			c["imune"] = 1.0

	if id == 0:
		for i in range(itens.size() - 1, -1, -1):
			if Vector2(c["pos"]).distance_to(itens[i]["pos"]) < 30.0:
				_pegar(itens[i])
				itens.remove_at(i)


func _pegar(it: Dictionary) -> void:
	var p := _tela(it["pos"], 0.6)
	if it["tipo"] == "parafuso":
		parafusos += 1
		add_score(50)
		popup("+1 parafuso", p, Color(1.0, 0.85, 0.3))
		Game.sfx("coin")
	else:
		turbos += 1
		popup("+1 turbo", p, Color(0.45, 1.0, 0.65))
		Game.sfx("ready")
	burst(p, Color(1.0, 0.9, 0.4), 16, 200.0, 0.0)
	(it["no"] as Node3D).queue_free()


func _colisoes() -> void:
	for a in carros.size():
		for b in range(a + 1, carros.size()):
			var ca := carros[a]
			var cb := carros[b]
			var d := Vector2(cb["pos"]) - Vector2(ca["pos"])
			var q := d.length()
			if q >= RAIO * 2.0 or q < 0.01:
				continue
			var n := d / q
			var sobra := (RAIO * 2.0 - q) * 0.5
			ca["pos"] = Vector2(ca["pos"]) - n * sobra
			cb["pos"] = Vector2(cb["pos"]) + n * sobra
			var rel := (Vector2(cb["vel"]) - Vector2(ca["vel"])).dot(n)
			if rel < 0.0:
				ca["vel"] = Vector2(ca["vel"]) + n * rel * 0.7
				cb["vel"] = Vector2(cb["vel"]) - n * rel * 0.7
				if rel < -90.0 and (a == 0):
					Game.sfx("land")


## Mantém o carro dentro da pista e conta o avanço na volta.
func _na_pista(c: Dictionary) -> void:
	var pos: Vector2 = c["pos"]
	var i: int = c["idx"]
	var n := pista.meio.size()
	var melhor := 0
	var menor := 1.0e12
	# procura só nos trechos vizinhos, para não "pular" para outra parte da pista
	for k in range(-8, 13):
		var d := pos.distance_squared_to(pista.ponto(i + k))
		if d < menor:
			menor = d
			melhor = k
	c["idx"] = posmod(i + melhor, n)
	c["prog"] = int(c["prog"]) + melhor
	var centro := pista.ponto(int(c["idx"]))
	var fora := pos - centro
	var limite := pista.meia - 9.0
	var normal := pista.direcao(int(c["idx"])).orthogonal()
	var desvio := fora.dot(normal)
	if absf(desvio) > limite:
		var lado := signf(desvio)
		c["pos"] = pos - normal * (desvio - lado * limite)
		var vel: Vector2 = c["vel"]
		var batida := vel.dot(normal) * lado
		if batida > 0.0:
			vel -= normal * lado * batida * 1.35
			vel *= 1.0 - minf(0.35, batida / 500.0)
			c["vel"] = vel
			if batida > 90.0:
				burst(_tela(centro + normal * lado * pista.meia, 0.3), Color(1.0, 0.85, 0.4), 8, 140.0, 200.0)
				if int(c["id"]) == 0:
					Game.sfx("land")
			# os adversários se endireitam sozinhos
			if int(c["id"]) != 0:
				c["ang"] = lerp_angle(float(c["ang"]), pista.direcao(int(c["idx"])).angle(), 0.2)

	if not bool(c["fim"]) and int(c["prog"]) >= voltas * n:
		c["fim"] = true
		chegada.append(int(c["id"]))
		if int(c["id"]) == 0:
			state = State.FINISH
			state_t = 0.0
			var lugar := chegada.size()
			add_score([1000, 600, 250, 100][lugar - 1] + corrida * 100 * int(lugar <= 2))
			Game.sfx("success" if lugar <= 2 else "lose")
			if lugar <= 2:
				for k in 6:
					burst(Vector2(240 + k * 160, 250), [Color(1, 0.3, 0.3), Color(1, 0.85, 0.2), Color(0.4, 0.8, 1)][k % 3], 24, 320.0, 260.0)


## Leva o modelo 3D para onde o carro está.
func _posicionar(c: Dictionary) -> void:
	var m: Dictionary = c["modelo"]
	var raiz: Node3D = m["raiz"]
	raiz.position = RolimaPista.mundo(c["pos"], 0.02)
	raiz.rotation.y = -float(c["ang"])
	raiz.scale = Vector3.ONE * 1.3
	var vel: Vector2 = c["vel"]
	var lateral := vel.dot(Vector2.from_angle(float(c["ang"])).orthogonal())
	var corpo: Node3D = m["corpo"]
	corpo.rotation.x = clampf(lateral * 0.0016, -0.16, 0.16)
	corpo.position.y = sin(time * 38.0 + int(c["id"]) * 2.0) * 0.007 * clampf(vel.length() / 200.0, 0.0, 1.0)
	(m["cabeca"] as Node3D).rotation.y = -float(c["vira"]) * 0.45
	for r: Node3D in m["rodas"]:
		r.rotation.z = -float(c["roda"])
	for d: Node3D in m["direcao"]:
		d.rotation.y = -float(c["vira"]) * 0.45
	var derrapa := absf(lateral) > 55.0 or float(c["gira"]) > 0.0
	(m["bolhas"] as CPUParticles3D).emitting = float(c["turbo"]) > 0.0
	(m["poeira"] as CPUParticles3D).emitting = derrapa or (pista.tema == "sitio" and vel.length() > 120.0)
	if derrapa and marcas != null:
		var frente := Vector2.from_angle(float(c["ang"]))
		for lado: float in [-19.0, 19.0]:
			var p := Vector2(c["pos"]) - frente * 20.0 + frente.orthogonal() * lado
			marcas.set_instance_transform(marca_i % 500, Transform3D(Basis(Vector3.UP, -vel.angle()), RolimaPista.mundo(p, 0.032)))
			marca_i += 1


## Onde um ponto da pista aparece na tela.
func _tela(p: Vector2, altura: float = 0.0) -> Vector2:
	return camera.unproject_position(RolimaPista.mundo(p, altura))


func _classificacao() -> Array[int]:
	var resto: Array[int] = []
	for i in 4:
		if not chegada.has(i):
			resto.append(i)
	resto.sort_custom(func(a: int, b: int) -> bool: return int(carros[a]["prog"]) > int(carros[b]["prog"]))
	var lista: Array[int] = chegada.duplicate()
	lista.append_array(resto)
	return lista


func _encerrar_corrida() -> void:
	var lugar := chegada.find(0) + 1
	if lugar <= 2:
		if corrida >= 7:
			add_score(3000 + fichas * 1000)
			end_game("CAMPEÃO!", "Você venceu o Grande Prêmio Rolimã!")
			Game.sfx("success")
			return
		corrida += 1
	else:
		fichas -= 1
		if fichas <= 0:
			end_game("FIM DE JOGO", "Acabaram as fichas na %s" % pista.nome)
			return
	state = State.SHOP
	state_t = 0.0
	escolha = 4


func _comprar(k: int) -> void:
	if k >= 4:
		Game.sfx("jump")
		_nova_corrida()
		return
	var preco: int = MELHORIAS[k]["preco"]
	if parafusos >= preco and niveis[k] < 3:
		parafusos -= preco
		niveis[k] += 1
		Game.sfx("ready")
	else:
		Game.sfx("hit")


func _input(event: InputEvent) -> void:
	super(event)
	if over or state != State.SHOP or state_t < 0.4:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for k in 5:
			if _carta(k).has_point(event.position):
				escolha = k
				_comprar(k)
				return


# ----------------------------------------------------------------- desenho 2D

func _carta(k: int) -> Rect2:
	if k >= 4:
		return Rect2(490, 530, 300, 66)
	return Rect2(146 + k * 250, 260, 238, 220)


func _draw() -> void:
	if carros.is_empty():
		return
	_draw_placar()
	match state:
		State.GRID:
			var t := ceili(state_t)
			var texto := str(t) if t <= 3 else pista.nome
			if state_t < 0.05:
				texto = "JÁ!"
			var escala := 1.0 + fposmod(state_t, 1.0) * 0.3
			Gfx.text(self, texto, Vector2(640, 380), int((90 if t <= 3 else 52) * escala), Color(1.0, 0.9, 0.4), HORIZONTAL_ALIGNMENT_CENTER, 14)
			if t > 3:
				Gfx.text(self, "%d voltas  •  chegue em 1º ou 2º" % voltas, Vector2(640, 440), 24, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 8)
			if corrida == 0:
				var dica := "Segure ACELERA, vire com as setas, TURBO nas retas" if Game.touch_mode else "Espaço ou ↑ acelera   ← → vira   ↓ freia   C / Shift / botão direito = turbo"
				Gfx.text(self, dica, Vector2(640, 660), 21, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 8)
		State.RACE:
			# seta marcando o seu carrinho no começo
			if state_t < 2.5:
				var p := _tela(carros[0]["pos"], 1.5) + Vector2(0, sin(time * 8.0) * 4.0)
				draw_colored_polygon(PackedVector2Array([p + Vector2(-12, -16), p + Vector2(12, -16), p]), Color(1.0, 0.9, 0.3))
				Gfx.text(self, "VOCÊ", p + Vector2(0, -22), 18, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 6)
		State.FINISH:
			_draw_resultado()
		State.SHOP:
			_draw_oficina()


func _draw_placar() -> void:
	var lista := _classificacao()
	var n := pista.meio.size()
	for k in 4:
		var id := lista[k]
		var d: Dictionary = PILOTOS[id]
		var r := Rect2(12, 74 + k * 30, 150, 26)
		Gfx.panel(self, r, Color(0.05, 0.05, 0.1, 0.62), 8.0, 2.0 if id == 0 else 0.0, Color(1.0, 0.9, 0.4))
		Gfx.text(self, "%dº" % (k + 1), r.position + Vector2(8, 19), 16, Color(1, 0.9, 0.5), HORIZONTAL_ALIGNMENT_LEFT)
		draw_circle(r.position + Vector2(44, 13), 8.0, d["cor"])
		Gfx.text(self, d["nome"], r.position + Vector2(60, 19), 15, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
	var volta := clampi(int(floorf(float(carros[0]["prog"]) / n)) + 1, 1, voltas)
	Gfx.panel(self, Rect2(1104, 62, 164, 100), Color(0.05, 0.05, 0.1, 0.62), 12.0)
	Gfx.text(self, "Volta %d/%d" % [volta, voltas], Vector2(1186, 88), 22, Color.WHITE)
	Gfx.text(self, "Fichas %d   Parafusos %d" % [fichas, parafusos], Vector2(1186, 112), 13, Color(1, 0.9, 0.5))
	for k in mini(turbos, 7):
		var p := Vector2(1122 + k * 21.0, 126)
		Gfx.panel(self, Rect2(p, Vector2(13, 26)), Color(0.25, 0.9, 0.5), 5.0)
		draw_rect(Rect2(p + Vector2(4, -5), Vector2(5, 6)), Color(1.0, 0.3, 0.25))


func _draw_resultado() -> void:
	if state_t < 0.8:
		return
	var lista := _classificacao()
	var lugar := chegada.find(0) + 1
	Gfx.panel(self, Rect2(420, 170, 440, 360), Color(0.1, 0.09, 0.2, 0.94), 26.0, 3.0, accent, 24.0)
	var titulo := "VITÓRIA!" if lugar == 1 else ("CLASSIFICADO!" if lugar == 2 else "NÃO FOI DESSA VEZ")
	Gfx.text(self, titulo, Vector2(640, 228), 38 if lugar < 3 else 32, Color(1.0, 0.9, 0.4), HORIZONTAL_ALIGNMENT_CENTER, 8)
	for k in 4:
		var d: Dictionary = PILOTOS[lista[k]]
		var y := 260.0 + k * 52.0
		Gfx.panel(self, Rect2(460, y, 360, 44), Color(1, 1, 1, 0.16 if lista[k] == 0 else 0.06), 12.0)
		Gfx.text(self, "%dº" % (k + 1), Vector2(490, y + 30), 24, Color(1, 0.9, 0.5))
		draw_circle(Vector2(540, y + 22), 13.0, d["cor"])
		Gfx.text(self, d["nome"], Vector2(570, y + 30), 22, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
	Gfx.text(self, "Aperte ação para continuar" if lugar <= 2 else "Você perde uma ficha e tenta de novo", Vector2(640, 508), 18, Color(1, 1, 1, 0.75))


func _draw_oficina() -> void:
	draw_rect(Rect2(Vector2.ZERO, SCREEN), Color(0.03, 0.02, 0.08, 0.72))
	Gfx.text(self, "OFICINA DA GARAGEM", Vector2(640, 150), 42, Color(1.0, 0.85, 0.35), HORIZONTAL_ALIGNMENT_CENTER, 10)
	Gfx.text(self, "Você tem %d parafusos" % parafusos, Vector2(640, 200), 24, Color.WHITE)
	for k in 4:
		var m: Dictionary = MELHORIAS[k]
		var r := _carta(k)
		var sel := k == escolha
		if sel:
			r.position.y -= 8.0
		var pode := parafusos >= int(m["preco"]) and niveis[k] < 3
		Gfx.panel(self, r, Color(0.17, 0.15, 0.32), 20.0, 4.0 if sel else 2.0, accent if sel else Color(1, 1, 1, 0.25), 16.0)
		var c := r.position + Vector2(119, 70)
		RioArte.brilho(self, c, 62.0, Color(accent.r, accent.g, accent.b, 0.35))
		match k:
			0:
				Arte.bola(self, c, 34.0, Color(0.75, 0.78, 0.88))
				Arte.bola(self, c, 13.0, Color(0.3, 0.32, 0.4))
				for j in 8:
					Arte.bola(self, c + Vector2.from_angle(j * TAU / 8.0 + time) * 23.0, 7.0, Color(0.95, 0.96, 1.0))
			1:
				Arte.bola(self, c, 36.0, Color(0.14, 0.14, 0.17))
				Arte.bola(self, c, 17.0, Color(0.9, 0.3, 0.2))
			2:
				for j in 3:
					var x := c.x - 34.0 + j * 24.0
					Arte.poli(self, PackedVector2Array([Vector2(x, c.y - 26), Vector2(x + 26, c.y), Vector2(x, c.y + 26), Vector2(x + 8, c.y)]), Color(1.0, 0.6 + j * 0.12, 0.2))
			3:
				Gfx.panel(self, Rect2(c + Vector2(-16, -22), Vector2(32, 60)), Color(0.25, 0.9, 0.5), 12.0)
				draw_rect(Rect2(c + Vector2(-8, -36), Vector2(16, 15)), Color(0.95, 0.25, 0.2))
		Gfx.text(self, m["nome"], r.position + Vector2(119, 140), 24, Color.WHITE)
		Gfx.text(self, m["desc"], r.position + Vector2(119, 166), 15, Color(1, 1, 1, 0.75))
		for j in 3:
			draw_circle(r.position + Vector2(95 + j * 24, 188), 7.0, accent if j < niveis[k] else Color(1, 1, 1, 0.2))
		var preco := "MÁXIMO" if niveis[k] >= 3 else "%d parafusos" % int(m["preco"])
		Gfx.text(self, preco, r.position + Vector2(119, 214), 16, Color(1, 0.9, 0.5) if pode else Color(1, 1, 1, 0.4))
	var b := _carta(4)
	Gfx.panel(self, b, accent if escolha == 4 else Color(accent.r, accent.g, accent.b, 0.5), 32.0, 0.0, Color.WHITE, 10.0)
	Gfx.text(self, "CORRER!", b.position + Vector2(150, 43), 30, Color(0.1, 0.08, 0.18))
