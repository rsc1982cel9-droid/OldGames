extends Minigame
## Arraiá do Pinball — uma festa junina numa mesa de pinball.
## Três missões (balões, barracas e comidas) acendem a fogueira; acerte o buraco dela para o
## prêmio grande e os fogos, que soltam três bolas. Cinco voltas no pau de sebo dão bola extra.

const BURACO := Vector2(390, 175)
const ENTRADA_RAMPA := Vector2(112, 408)
const META_BALOES := 15
const TEMPO_SALVA := 12.0

var fisica: ArraiaFisica = ArraiaFisica.new()
var mesa: ArraiaMesa
## {"p", "v", "presa", "rampa" (distância na rampa, -1 fora), "buraco" (tempo), "sumida", "parada"}
var bolas: Array[Dictionary] = []
var restantes: int = 3
var bolas_usadas: int = 1
var forca: float = 0.0
var salva_t: float = 0.0
var multi: int = 1
var raias: Array[bool] = [false, false, false]
var barracas: Array[bool] = [false, false, false, false]
var comidas: Array[bool] = [false, false, false]
var missoes: Array[bool] = [false, false, false]
var baloes: int = 0
var bandeiras: int = 0
var festas: int = 0
var aviso: String = ""
var aviso_t: float = 0.0
var reset_barracas_t: float = 0.0
var reset_comidas_t: float = 0.0
var fila_bolas: int = 0
var fila_t: float = 0.0
var msaa_antes: int = 0

var _toque_e: Dictionary = {}
var _toque_d: Dictionary = {}
var _mouse_e: bool = false
var _mouse_d: bool = false
var _lancando: bool = false


func configure() -> void:
	game_id = "arraia"
	accent = Color(1.0, 0.7, 0.2)
	touch_actions = []
	particulas = "vagalumes"
	vinheta = 0.4
	luz_cor = Color(1.0, 0.6, 0.3, 0.05)


func setup() -> void:
	msaa_antes = get_viewport().msaa_3d
	get_viewport().msaa_3d = Viewport.MSAA_4X
	mesa = ArraiaMesa.new()
	add_child(mesa)
	mesa.montar(fisica)
	mesa.enquadrar()
	_nova_bola()
	_avisar("Segure ESPAÇO e solte para lançar", 6.0)


func _exit_tree() -> void:
	get_viewport().msaa_3d = msaa_antes as Viewport.MSAA


func _nova_bola(automatica: bool = false) -> void:
	bolas.append({"p": ArraiaFisica.LANCADOR, "v": Vector2.ZERO, "presa": false, "rampa": -1.0, "buraco": 0.0,
		"sumida": false, "parada": 0.0, "auto": automatica, "espera": 0.6})


func _avisar(texto: String, dura: float = 2.5) -> void:
	aviso = texto
	aviso_t = dura


func _pontos(n: int, onde: Vector2, texto: String = "") -> void:
	add_score(n * multi)
	if texto != "":
		popup("%s +%d" % [texto, n * multi], _tela(onde), Color(1.0, 0.88, 0.4))


func _tela(p: Vector2) -> Vector2:
	return mesa.camera.unproject_position(ArraiaMesa.pos(p, 0.8))


## Há uma bola esperando no lançador?
func _no_lancador() -> Dictionary:
	for b in bolas:
		if Vector2(b["p"]).x > 472.0 and Vector2(b["p"]).y > 940.0:
			return b
	return {}


# -------------------------------------------------------------------- lógica

func tick(delta: float) -> void:
	aviso_t = maxf(0.0, aviso_t - delta)
	var esquerda := Input.is_action_pressed("left") or _mouse_e or not _toque_e.is_empty()
	var direita := Input.is_action_pressed("right") or _mouse_d or not _toque_d.is_empty()
	var esperando := _no_lancador()

	# lançador: segure e solte
	var segurando := Input.is_action_pressed("action") or Input.is_action_pressed("down") or (_lancando and (_mouse_e or not _toque_e.is_empty() or not _toque_d.is_empty()))
	if esperando.is_empty():
		forca = 0.0
		_lancando = false
	elif bool(esperando["auto"]):
		esperando["espera"] = float(esperando["espera"]) - delta
		if float(esperando["espera"]) <= 0.0:
			_lancar(esperando, randf_range(0.6, 0.9))
	elif segurando:
		forca = minf(1.0, forca + delta * 1.1)
	elif forca > 0.0:
		_lancar(esperando, forca)
		forca = 0.0

	for k in 2:
		var aperta: bool = (esquerda if k == 0 else direita) and not _lancando
		if aperta and not fisica.palhetas[k]["apertada"]:
			Game.sfx("step")
			# as luzes das raias giram junto com as palhetas
			if k == 0:
				raias.append(raias.pop_front())
			else:
				raias.push_front(raias.pop_back())
		fisica.palhetas[k]["apertada"] = aperta

	fisica.passo(delta, bolas)
	for t in fisica.toques:
		_toque(t)
	for i in range(bolas.size() - 1, -1, -1):
		_seguir_bola(bolas[i], delta)

	salva_t = maxf(0.0, salva_t - delta)
	if reset_barracas_t > 0.0:
		reset_barracas_t -= delta
		if reset_barracas_t <= 0.0:
			barracas.assign([false, false, false, false])
			for i in 4:
				fisica.ativar("barraca", i, true)
				mesa.barracas_vis[i].position.y = 0.0
	if reset_comidas_t > 0.0:
		reset_comidas_t -= delta
		if reset_comidas_t <= 0.0:
			comidas.assign([false, false, false])
	if fila_bolas > 0:
		fila_t -= delta
		if fila_t <= 0.0 and _no_lancador().is_empty():
			fila_bolas -= 1
			fila_t = 0.7
			_nova_bola(true)

	_acender()
	mesa.atualizar(delta, bolas, forca)


func _lancar(b: Dictionary, quanto: float) -> void:
	b["v"] = Vector2(0, -lerpf(1250.0, 1850.0, quanto))
	b["auto"] = false
	if salva_t <= 0.0:
		salva_t = TEMPO_SALVA
	Game.sfx("jump")


func _toque(t: Dictionary) -> void:
	var p: Vector2 = t["p"]
	var id: int = t["id"]
	match t["tipo"]:
		"balao":
			mesa.balao_brilho[id] = 1.0
			_pontos(150, p)
			Game.note([523.0, 659.0, 784.0][id], 0.09, 0.22)
			burst(_tela(p), [Color(1, 0.4, 0.4), Color(0.4, 0.7, 1), Color(1, 0.85, 0.3)][id], 7, 130.0, 100.0)
			if not missoes[0]:
				baloes += 1
				if baloes >= META_BALOES:
					_missao(0, "Céu cheio de balões!")
		"estilingue":
			mesa.estilingue_brilho[id] = 1.0
			_pontos(60, p)
			Game.sfx("land")
		"barraca":
			if barracas[id]:
				return
			barracas[id] = true
			fisica.ativar("barraca", id, false)
			mesa.barracas_vis[id].position.y = -0.6
			_pontos(400, p, "Barraca!")
			Game.sfx("snap")
			if not barracas.has(false):
				_missao(1, "Quermesse completa!")
				reset_barracas_t = 1.6
		"comida":
			_pontos(300, p)
			Game.sfx("coin")
			if not comidas[id]:
				comidas[id] = true
				popup(["Milho verde!", "Pipoca!", "Maçã do amor!"][id], _tela(p), Color(0.6, 1.0, 0.7))
				if not comidas.has(false):
					_missao(2, "Que banquete!")
					reset_comidas_t = 1.6
		"parede":
			if float(t["forca"]) > 600.0:
				Game.note(200.0, 0.04, 0.1)


func _missao(i: int, texto: String) -> void:
	if missoes[i]:
		return
	missoes[i] = true
	_pontos(2000, Vector2(237, 560), texto)
	Game.sfx("ready")
	if not missoes.has(false):
		mesa.acesa = true
		_avisar("A FOGUEIRA ACENDEU! Acerte o buraco dela!", 4.0)
	else:
		_avisar(texto)


func _seguir_bola(b: Dictionary, delta: float) -> void:
	var p: Vector2 = b["p"]
	var v: Vector2 = b["v"]
	# subindo o trilho do pau de sebo
	if float(b["rampa"]) >= 0.0:
		var total := mesa.rampa_curva.get_baked_length()
		b["rampa"] = float(b["rampa"]) + delta * 16.0
		if float(b["rampa"]) >= total:
			b["rampa"] = -1.0
			b["presa"] = false
			b["p"] = Vector2(67, 742)
			b["v"] = Vector2(0, 160)
		return
	# no buraco da fogueira
	if float(b["buraco"]) > 0.0:
		b["buraco"] = float(b["buraco"]) - delta
		if float(b["buraco"]) <= 0.0:
			b["presa"] = false
			b["sumida"] = false
			b["p"] = BURACO + Vector2(-26, 24)
			b["v"] = Vector2(randf_range(-330.0, -240.0), randf_range(240.0, 340.0))
			Game.sfx("shoot")
		return

	if p.distance_to(ENTRADA_RAMPA) < 30.0 and v.y < -420.0:
		b["presa"] = true
		b["rampa"] = 0.0
		_volta_na_rampa()
	elif p.distance_to(BURACO) < 17.0 and v.length() < 1300.0:
		_no_buraco(b)
	for i in 3:
		if not raias[i] and p.distance_to(Vector2(187.5 + i * 55.0, 108)) < 22.0:
			raias[i] = true
			_pontos(500, p)
			Game.sfx("coin")
			if not raias.has(false):
				multi = mini(5, multi + 1)
				raias.assign([false, false, false])
				_avisar("Pontos valendo x%d" % multi)
				Game.sfx("ready")

	# encalhada em algum canto: um empurrãozinho
	if v.length() < 14.0 and p.y < 900.0 and p.x < 470.0:
		b["parada"] = float(b["parada"]) + delta
		if float(b["parada"]) > 2.0:
			b["v"] = Vector2(randf_range(-200.0, 200.0), -350.0)
			b["parada"] = 0.0
	else:
		b["parada"] = 0.0

	if p.y > 1020.0:
		bolas.erase(b)
		_perdeu()


func _volta_na_rampa() -> void:
	_pontos(1000, ENTRADA_RAMPA, "Pau de sebo!")
	Game.sfx("swing")
	bandeiras += 1
	if bandeiras >= 5:
		bandeiras = 0
		restantes += 1
		_avisar("BOLA EXTRA!", 3.0)
		Game.sfx("success")


func _no_buraco(b: Dictionary) -> void:
	b["presa"] = true
	b["sumida"] = true
	b["buraco"] = 1.2
	b["v"] = Vector2.ZERO
	b["p"] = BURACO
	if mesa.acesa:
		festas += 1
		var premio := 20000 + festas * 5000
		_pontos(premio, BURACO, "PRÊMIO GRANDE!")
		_avisar("VIVA SÃO JOÃO! Três bolas!", 4.0)
		mesa.acesa = false
		mesa.soltar_fogos()
		missoes.assign([false, false, false])
		baloes = 0
		fila_bolas = maxi(0, 3 - bolas.size())
		fila_t = 0.4
		salva_t = TEMPO_SALVA
		b["buraco"] = 2.2
		Game.sfx("success")
		for k in 5:
			burst(Vector2(330 + k * 155, 170), [Color(1, 0.3, 0.3), Color(1, 0.85, 0.2), Color(0.4, 0.8, 1)][k % 3], 30, 340.0, 220.0)
	else:
		_pontos(750, BURACO, "Correio elegante")
		Game.sfx("splash")


func _perdeu() -> void:
	if salva_t > 0.0:
		_avisar("Bola salva!", 1.8)
		Game.sfx("ready")
		fila_bolas += 1
		fila_t = minf(fila_t, 0.6)
		if fila_t <= 0.0:
			fila_t = 0.6
		return
	if not bolas.is_empty() or fila_bolas > 0:
		Game.sfx("hit")
		return
	restantes -= 1
	if restantes <= 0:
		end_game("FIM DE FESTA", "%d festas completas" % festas)
		return
	bolas_usadas += 1
	multi = 1
	Game.sfx("lose")
	_avisar("Próxima bola!")
	_nova_bola()


func _acender() -> void:
	for i in 3:
		mesa.lampada("raia%d" % i, raias[i])
		mesa.lampada("comida%d" % i, comidas[i])
		var quase := i == 0 and baloes > 0 and not missoes[0] and fmod(time * (1.0 + 4.0 * baloes / META_BALOES), 1.0) < 0.3
		mesa.lampada("missao%d" % i, missoes[i] or quase)
	for i in 4:
		mesa.lampada("barraca%d" % i, barracas[i])
	for i in 5:
		mesa.lampada("bandeira%d" % i, i < bandeiras)
	mesa.lampada("fogueira", mesa.acesa and fmod(time * 5.0, 1.0) < 0.6)
	mesa.lampada("salva", salva_t > 0.0 and (salva_t > 3.0 or fmod(time * 6.0, 1.0) < 0.5))
	mesa.lampada("extra", restantes > 3)


func _input(event: InputEvent) -> void:
	super(event)
	if over:
		_toque_e.clear()
		_toque_d.clear()
		_mouse_e = false
		_mouse_d = false
		return
	# no celular: cada metade da tela é uma palheta
	if event is InputEventScreenTouch:
		if event.pressed:
			if MENU_PILL.has_point(event.position):
				return
			if not _no_lancador().is_empty():
				_lancando = true
			if event.position.x < 640.0:
				_toque_e[event.index] = true
			else:
				_toque_d[event.index] = true
		else:
			_toque_e.erase(event.index)
			_toque_d.erase(event.index)
	elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_mouse_e = event.pressed and not MENU_PILL.has_point(event.position)
			if _mouse_e and not _no_lancador().is_empty():
				_lancando = true
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_mouse_d = event.pressed


# ----------------------------------------------------------------- desenho 2D

func _draw() -> void:
	if mesa == null:
		return
	_draw_placar()
	_draw_missoes()
	if aviso_t > 0.0 and aviso != "":
		var a := minf(1.0, aviso_t * 2.0)
		var larg := 30.0 + aviso.length() * 11.5
		Gfx.panel(self, Rect2(640 - larg * 0.5, 8, larg, 40), Color(0.08, 0.04, 0.14, 0.82 * a), 22.0, 2.0, Color(1.0, 0.8, 0.3, a))
		Gfx.text(self, aviso, Vector2(640, 36), 21, Color(1.0, 0.95, 0.8, a), HORIZONTAL_ALIGNMENT_CENTER, 4)
	if forca > 0.0:
		Gfx.panel(self, Rect2(900, 500, 22, 190), Color(0, 0, 0, 0.6), 8.0, 2.0, Color(1, 1, 1, 0.5))
		var h := 180.0 * forca
		Gfx.panel(self, Rect2(905, 685 - h, 12, maxf(4.0, h)), Color(1.0, 0.9 - forca * 0.6, 0.2), 5.0)
		Gfx.text(self, "FORÇA", Vector2(911, 490), 14, Color.WHITE)


func _quadro(r: Rect2) -> void:
	Gfx.panel(self, r, Color(0.1, 0.05, 0.14, 0.86), 18.0, 3.0, Color(1.0, 0.72, 0.25, 0.9), 14.0)
	var cores: Array[Color] = [Color(0.95, 0.25, 0.3), Color(1.0, 0.8, 0.2), Color(0.2, 0.75, 0.5), Color(0.25, 0.55, 1.0)]
	var n := int(r.size.x / 22.0)
	for i in n:
		var x := r.position.x + 8.0 + i * (r.size.x - 16.0) / n
		draw_colored_polygon(PackedVector2Array([Vector2(x, r.position.y + 4), Vector2(x + 15, r.position.y + 4), Vector2(x + 7.5, r.position.y + 20 + sin(time * 3.0 + i) * 1.5)]), cores[i % 4])


func _draw_placar() -> void:
	_quadro(Rect2(28, 84, 280, 290))
	Gfx.text(self, "PLACAR", Vector2(168, 136), 20, Color(1.0, 0.8, 0.35))
	Gfx.text(self, str(score), Vector2(168, 188), 50 if score < 1000000 else 40, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 6)
	Gfx.text(self, "Bolas", Vector2(168, 232), 17, Color(1, 1, 1, 0.75))
	for i in maxi(3, restantes):
		var p := Vector2(168 - (maxi(3, restantes) - 1) * 18.0 + i * 36.0, 260)
		if i < restantes:
			Arte.bola(self, p, 13.0, Color(0.86, 0.9, 1.0))
		else:
			draw_arc(p, 11.0, 0, TAU, 20, Color(1, 1, 1, 0.3), 2.0, true)
	Gfx.text(self, "Pontos x%d" % multi, Vector2(168, 308), 24, Color(1.0, 0.85, 0.3) if multi > 1 else Color(1, 1, 1, 0.55))
	if salva_t > 0.0:
		Gfx.text(self, "Bola salva  %d s" % ceili(salva_t), Vector2(168, 346), 17, Color(0.4, 1.0, 0.9))
	_quadro(Rect2(28, 396, 280, 150))
	Gfx.text(self, "PAU DE SEBO", Vector2(168, 450), 18, Color(0.6, 1.0, 0.8))
	for i in 5:
		var c := Vector2(108 + i * 30.0, 482)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-11, -12), c + Vector2(11, -12), c + Vector2(0, 13)]), Color(0.45, 0.75, 1.0) if i < bandeiras else Color(1, 1, 1, 0.18))
	Gfx.text(self, "5 voltas = bola extra", Vector2(168, 526), 15, Color(1, 1, 1, 0.7))


func _draw_missoes() -> void:
	_quadro(Rect2(972, 84, 280, 330))
	Gfx.text(self, "MISSÕES DA FESTA", Vector2(1112, 136), 19, Color(1.0, 0.8, 0.35))
	var nomes: Array[String] = ["Balões", "Barracas", "Comidas"]
	var contas: Array[String] = ["%d/%d" % [mini(baloes, META_BALOES), META_BALOES], "%d/4" % barracas.count(true), "%d/3" % comidas.count(true)]
	var cores: Array[Color] = [Color(1.0, 0.4, 0.4), Color(1.0, 0.8, 0.25), Color(0.4, 1.0, 0.6)]
	for i in 3:
		var y := 158.0 + i * 56.0
		Gfx.panel(self, Rect2(988, y, 248, 46), Color(cores[i], 0.26 if missoes[i] else 0.08), 12.0)
		draw_circle(Vector2(1012, y + 23), 10.0, cores[i] if missoes[i] else Color(1, 1, 1, 0.2))
		Gfx.text(self, nomes[i], Vector2(1032, y + 30), 21, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT)
		Gfx.text(self, "feito!" if missoes[i] else contas[i], Vector2(1222, y + 30), 19, cores[i], HORIZONTAL_ALIGNMENT_RIGHT)
	var acesa := mesa.acesa
	Gfx.text(self, "FOGUEIRA ACESA!" if acesa else "Complete para acender", Vector2(1112, 356), 22 if acesa else 16, Color(1.0, 0.6, 0.2) if acesa else Color(1, 1, 1, 0.65))
	Gfx.text(self, "Festas: %d" % festas, Vector2(1112, 390), 17, Color(1, 0.9, 0.6))
	_quadro(Rect2(972, 434, 280, 150))
	var linhas: Array[String] = ["←  →  ou mouse: palhetas", "Espaço: segure e solte", "M: música"]
	if Game.touch_mode:
		linhas = ["Toque à esquerda e à direita", "Segure para lançar a bola", "Complete as três missões"]
	for i in linhas.size():
		Gfx.text(self, linhas[i], Vector2(1112, 488.0 + i * 30.0), 17, Color(1, 1, 1, 0.85))
