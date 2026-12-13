extends Minigame
## Sorvete Derretido — inspirado em Frostbite.
## Um sorveteiro pula entre blocos de gelo flutuantes. Cada andar de gelo novo vira uma bola de sorvete;
## com bolas suficientes, chegue à praia para montar o sorvete antes que o sol derreta tudo.
##
## Dificuldade por fase:
## - Gelo: começa com pedacinhos colados (dá para andar de um para o outro), depois ficam menores,
##   e a partir da fase 3 alguns grupos "respiram": abrem e fecham, deixando água entre os pedaços.
## - Água: peixes (fase 2+) empurram o sorveteiro; caranguejos (fase 3+) beliscam.
## - Praia de cima: um cachorro fica no canto e só persegue quem estiver no mesmo andar.

enum State { PLAY, DEAD, WON }

const LANE_Y: Array[float] = [650.0, 560.0, 470.0, 380.0, 290.0, 200.0]
const TOP_LANE := 5
const HOP_TIME := 0.24
const PLAYER_SPEED := 210.0
const CLUSTERS_PER_LANE := 5
const CLUSTER_SPACING := 370.0
const WRAP_MIN := -285.0
const WRAP_LEN := CLUSTERS_PER_LANE * CLUSTER_SPACING
## Distância abaixo da qual dois pedaços de gelo contam como colados (dá para andar entre eles).
const JOIN_GAP := 4.0
const CONE_X := 150.0
const DOG_HOME := 1225.0
const DOG_GRACE := 0.45
const SCOOP_COLORS: Array[Color] = [
	Color(1.0, 0.6, 0.75), Color(0.65, 0.95, 0.8), Color(1.0, 0.95, 0.7),
	Color(0.62, 0.42, 0.3), Color(1.0, 0.45, 0.5), Color(0.6, 0.75, 1.0),
	Color(0.85, 0.65, 1.0), Color(1.0, 0.8, 0.5),
]

var state: State = State.PLAY
var state_t: float = 0.0
var level: int = 1
var lives: int = 3
var scoops: int = 0
var need: int = 5
var melt: float = 1.0

var px: float = 640.0
var lane: int = 0
var hopping: bool = false
var hop_t: float = 0.0
var hop_to: int = 0
var facing: float = 1.0
## Caminhada: walk_amt vai suavemente de 0 a 1; walk_phase marca o passo.
var walk_amt: float = 0.0
var walk_phase: float = 0.0
var walking: bool = false
## Pedaço de gelo onde o jogador está: {"c": grupo, "i": índice do pedaço}. Vazio na praia.
var stand: Dictionary = {}
## Posição do jogador relativa ao centro do pedaço em que está.
var stand_off: float = 0.0
## Empurrão de peixe acumulado neste quadro.
var push_dx: float = 0.0
## Praia que reativa os blocos: a do lado oposto ao de onde a travessia começou.
var refresh_lane: int = TOP_LANE
var dead_msg: String = ""

## Grupos de pedaços de gelo: {lane, cx, vx, n, pw, gap, breathe, gmax, bspd, phase}.
var floes: Array[Dictionary] = []
## Cada andar de gelo vale uma bola até ser pisado.
var lane_fresh: Array[bool] = [true, true, true, true, true, true]
var gulls: Array[Dictionary] = []
var gull_t: float = 4.0
## Peixes e caranguejos: {kind, lane, x, dir, spd}.
var critters: Array[Dictionary] = []
var critter_t: float = 4.0

var dog_x: float = DOG_HOME
var dog_face: float = -1.0
var dog_running: bool = false
var dog_bark_t: float = 1.0
var dog_bark_anim: float = 0.0
var top_t: float = 0.0


func configure() -> void:
	luz_cor = Color(1.0, 0.86, 0.55, 0.13)
	particulas = "brilhos"
	vinheta = 0.3
	game_id = "sorvete"
	accent = Color(0.35, 0.8, 1.0)
	touch_actions = ["left", "right", "up", "down"]


func setup() -> void:
	# o mar fica atrás de tudo, desenhado por um shader
	var mar := ColorRect.new()
	mar.position = Vector2(0, 160)
	mar.size = Vector2(1280, 520)
	mar.show_behind_parent = true
	mar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://games/rio_acima/agua.gdshader")
	mat.set_shader_parameter("fundo", Color(0.02, 0.36, 0.62))
	mat.set_shader_parameter("raso", Color(0.10, 0.70, 0.80))
	mar.material = mat
	add_child(mar)
	new_level()


func new_level() -> void:
	need = mini(8, 4 + level)
	scoops = 0
	build_floes()
	start_life()
	popup("Fase %d" % level, Vector2(640, 330), Color(1, 0.95, 0.7))
	var news := ""
	match level:
		2:
			news = "Cuidado: peixes empurram você!"
		3:
			news = "Caranguejos beliscam! O gelo começa a rachar."
		5:
			news = "Todo o gelo está rachando!"
	if news != "":
		popup(news, Vector2(640, 380), Color(0.8, 0.95, 1.0))


## Formato do gelo de um andar conforme a fase.
func _lane_style(l: int) -> Dictionary:
	var n := 4 if level == 1 else 3
	if level >= 4 and l % 2 == 1:
		n = 2
	var pw := 52.0 if level == 1 else maxf(42.0, 58.0 - 2.0 * level)
	var breathe := level >= 5 or (level >= 3 and l % 2 == 0)
	var gmax := 36.0 + 4.0 * minf(float(level - 3), 4.0)
	return {"n": n, "pw": pw, "breathe": breathe, "gmax": gmax}


func build_floes() -> void:
	floes.clear()
	for l in range(1, TOP_LANE):
		var dir := 1.0 if l % 2 == 0 else -1.0
		var spd := (60.0 + 16.0 * l + 8.0 * level) * dir
		var off := randf() * CLUSTER_SPACING
		var st := _lane_style(l)
		for k in CLUSTERS_PER_LANE:
			floes.append({
				"lane": l,
				"cx": WRAP_MIN + off + k * CLUSTER_SPACING,
				"vx": spd,
				"n": int(st["n"]),
				"pw": float(st["pw"]) + randf_range(-3.0, 3.0),
				"gap": 0.0,
				"breathe": bool(st["breathe"]),
				"gmax": float(st["gmax"]),
				"bspd": 1.1 + 0.08 * level + randf_range(-0.15, 0.15),
				"phase": randf() * TAU,
			})


func start_life() -> void:
	state = State.PLAY
	lane = 0
	px = 640.0
	hopping = false
	stand = {}
	stand_off = 0.0
	refresh_lane = TOP_LANE
	melt = 1.0
	gulls.clear()
	gull_t = 3.0
	critters.clear()
	critter_t = 3.5
	top_t = 0.0
	_reset_floes()


# --------------------------------------------------------------------- lógica

func tick(delta: float) -> void:
	_move_floes(delta)
	_update_gulls(delta)
	push_dx = 0.0
	_update_critters(delta)
	_update_dog(delta)
	walking = false
	match state:
		State.PLAY:
			_play(delta)
		State.DEAD:
			state_t -= delta
			if state_t <= 0.0:
				if lives <= 0:
					end_game("SORVETE DERRETIDO!", "Fase %d  •  %d bolas" % [level, scoops])
				else:
					start_life()
		State.WON:
			state_t -= delta
			px = lerpf(px, CONE_X + 55.0, minf(1.0, delta * 3.0))
			walking = absf(px - (CONE_X + 55.0)) > 4.0
			facing = -1.0
			if int(state_t * 10.0) % 4 == 0:
				burst(Vector2(CONE_X, 120.0), SCOOP_COLORS[randi() % SCOOP_COLORS.size()], 4, 220.0, 260.0)
			if state_t <= 0.0:
				level += 1
				new_level()
	walk_amt = move_toward(walk_amt, 1.0 if walking else 0.0, delta * 8.0)
	if walk_amt > 0.0:
		walk_phase += delta * 13.0
	else:
		walk_phase = 0.0
	info_text = "Fase %d     Bolas %d / %d" % [level, scoops, need]


func _move_floes(delta: float) -> void:
	for c in floes:
		c["cx"] = float(c["cx"]) + float(c["vx"]) * delta
		if float(c["vx"]) > 0.0 and float(c["cx"]) > WRAP_MIN + WRAP_LEN:
			c["cx"] = float(c["cx"]) - WRAP_LEN
		elif float(c["vx"]) < 0.0 and float(c["cx"]) < WRAP_MIN:
			c["cx"] = float(c["cx"]) + WRAP_LEN
		if bool(c["breathe"]):
			var k := 0.5 - 0.5 * cos(time * float(c["bspd"]) + float(c["phase"]))
			c["gap"] = float(c["gmax"]) * k


func _piece_x(c: Dictionary, i: int) -> float:
	var n := int(c["n"])
	return float(c["cx"]) + (i - (n - 1) * 0.5) * (float(c["pw"]) + float(c["gap"]))


## Verdadeiro se o pedaço i do grupo está colado no vizinho do lado `side` (-1 ou 1).
func _joined(c: Dictionary, i: int, side: int) -> bool:
	var j := i + side
	return j >= 0 and j < int(c["n"]) and float(c["gap"]) < JOIN_GAP


## Ao chegar na praia oposta à de partida, os blocos voltam a valer bola e o alvo inverte.
## Voltar para a mesma praia de onde saiu não reativa nada.
func _try_refresh() -> void:
	if lane != refresh_lane:
		return
	_reset_floes()
	refresh_lane = 0 if lane == TOP_LANE else TOP_LANE


## Todos os blocos voltam a valer bola de sorvete.
func _reset_floes() -> void:
	for l in lane_fresh.size():
		lane_fresh[l] = true


func _py() -> float:
	if hopping:
		return lerpf(LANE_Y[lane], LANE_Y[hop_to], hop_t) - sin(hop_t * PI) * 34.0
	return LANE_Y[lane]


func _play(delta: float) -> void:
	melt -= delta / (110.0 - minf(level * 6.0, 40.0))
	if melt <= 0.0:
		_lose("O sol derreteu seu sorvete!", false)
		return
	if hopping:
		hop_t += delta / HOP_TIME
		if hop_t >= 1.0:
			_land()
		return
	var dir := Input.get_axis("left", "right")
	if dir != 0.0:
		facing = signf(dir)
		walking = true
	if not stand.is_empty():
		if not _walk_on_ice(dir * PLAYER_SPEED * delta, false):
			return
		if push_dx != 0.0 and not _walk_on_ice(push_dx, true):
			_lose("Um peixe empurrou você na água!", true)
			burst(Vector2(px, LANE_Y[lane]), Color(0.6, 0.9, 1.0), 20, 240.0, 500.0)
			return
		px = _piece_x(stand["c"], int(stand["i"])) + stand_off
		if px < -8.0 or px > 1288.0:
			_lose("A correnteza levou você!", true)
			return
	else:
		px = clampf(px + dir * PLAYER_SPEED * delta, 30.0, 1250.0)
	if Input.is_action_just_pressed("up") and lane < TOP_LANE:
		_start_hop(lane + 1)
	elif Input.is_action_just_pressed("down") and lane > 0:
		_start_hop(lane - 1)


## Move o jogador sobre o gelo. Passa para o pedaço vizinho se estiverem colados.
## Andando, o jogador para na borda; empurrado (`pushed`), cai na água e a função devolve falso.
func _walk_on_ice(dx: float, pushed: bool) -> bool:
	var c: Dictionary = stand["c"]
	var i := int(stand["i"])
	var pw := float(c["pw"])
	var half := pw * 0.5 - 12.0
	stand_off += dx
	for side: int in [-1, 1]:
		var beyond := stand_off * side
		if beyond <= half:
			continue
		if _joined(c, i, side):
			if beyond > pw * 0.5:
				i += side
				stand_off -= side * (pw + float(c["gap"]))
		elif pushed:
			return false
		else:
			stand_off = side * half
	stand["i"] = i
	return true


func _start_hop(to: int) -> void:
	hopping = true
	hop_t = 0.0
	hop_to = to
	stand = {}
	Game.sfx("jump")


func _land() -> void:
	hopping = false
	lane = hop_to
	var pos := Vector2(px, LANE_Y[lane])
	if lane == 0:
		_try_refresh()
		return
	if lane == TOP_LANE:
		top_t = 0.0
		_try_refresh()
		if scoops >= need:
			state = State.WON
			state_t = 2.2
			var bonus := 300 + int(melt * 200.0)
			add_score(bonus)
			popup("Sorvete pronto! +%d" % bonus, Vector2(640, 300), Color(1, 0.9, 0.4))
			Game.sfx("success")
		else:
			popup("Faltam %d bolas!" % (need - scoops), pos + Vector2(0, -90), Color(1, 0.85, 0.5))
		return
	for c in floes:
		if int(c["lane"]) != lane:
			continue
		var pw := float(c["pw"])
		for i in int(c["n"]):
			var x := _piece_x(c, i)
			if absf(px - x) > pw * 0.5 + 4.0:
				continue
			stand = {"c": c, "i": i}
			stand_off = clampf(px - x, -pw * 0.5 + 12.0, pw * 0.5 - 12.0)
			if lane_fresh[lane]:
				# pisar num bloco gasta todos os blocos deste andar
				lane_fresh[lane] = false
				if scoops < need:
					scoops += 1
					add_score(10)
					popup("+1 bola", pos + Vector2(0, -80), SCOOP_COLORS[(scoops - 1) % SCOOP_COLORS.size()])
					burst(pos, SCOOP_COLORS[(scoops - 1) % SCOOP_COLORS.size()], 10, 160.0, 200.0)
					if scoops == need:
						popup("Sorvete completo! Leve até a praia de cima!", Vector2(640, 330), Color(1, 0.9, 0.4))
						Game.sfx("ready")
					else:
						Game.sfx("coin")
			return
	_lose("Splash!", true)
	burst(pos, Color(0.6, 0.9, 1.0), 20, 240.0, 500.0)


func _lose(msg: String, splash: bool) -> void:
	if state != State.PLAY:
		return
	state = State.DEAD
	state_t = 1.3
	lives -= 1
	dead_msg = msg
	hopping = false
	var pos := Vector2(px, _py())
	popup(msg, Vector2(640, 330), Color(1, 0.6, 0.55))
	burst(pos + Vector2(0, -30), Color(1, 1, 1) if not splash else Color(0.6, 0.9, 1.0), 16, 220.0, 400.0)
	Game.sfx("hit")


func _update_gulls(delta: float) -> void:
	if state == State.PLAY:
		gull_t -= delta
		if gull_t <= 0.0:
			gull_t = maxf(1.6, 4.5 - 0.35 * level)
			var d := 1.0 if randf() < 0.5 else -1.0
			gulls.append({
				"x": -50.0 if d > 0.0 else 1330.0,
				"y": LANE_Y[1 + randi() % 4] - 55.0,
				"dir": d,
				"spd": 200.0 + 18.0 * level,
			})
	for i in range(gulls.size() - 1, -1, -1):
		var g := gulls[i]
		g["x"] = float(g["x"]) + float(g["dir"]) * float(g["spd"]) * delta
		if float(g["x"]) < -80.0 or float(g["x"]) > 1360.0:
			gulls.remove_at(i)
			continue
		if state == State.PLAY:
			var body := Vector2(px, _py() - 38.0)
			if body.distance_to(Vector2(float(g["x"]), float(g["y"]))) < 40.0:
				_lose("A gaivota roubou a casquinha!", false)


## Peixes (fase 2+) empurram; caranguejos (fase 3+) beliscam. Dá para pular por cima deles.
func _update_critters(delta: float) -> void:
	if state == State.PLAY and level >= 2:
		critter_t -= delta
		if critter_t <= 0.0:
			critter_t = maxf(1.4, 6.0 - 0.5 * level) + randf_range(0.0, 1.5)
			var kind := "crab" if level >= 3 and randf() < 0.4 else "fish"
			var d := 1.0 if randf() < 0.5 else -1.0
			var spd := 150.0 + 15.0 * level if kind == "fish" else 70.0 + 8.0 * level
			critters.append({
				"kind": kind,
				"lane": 1 + randi() % 4,
				"x": -40.0 if d > 0.0 else 1320.0,
				"dir": d,
				"spd": spd,
			})
	for i in range(critters.size() - 1, -1, -1):
		var c := critters[i]
		var d := float(c["dir"])
		c["x"] = float(c["x"]) + d * float(c["spd"]) * delta
		var x := float(c["x"])
		if x < -60.0 or x > 1340.0:
			critters.remove_at(i)
			continue
		if state != State.PLAY or hopping or stand.is_empty() or int(c["lane"]) != lane:
			continue
		if str(c["kind"]) == "crab":
			if absf(px - x) < 28.0:
				_lose("O caranguejo beliscou você!", false)
		elif absf(px - x) < 30.0:
			# o peixe empurra o sorveteiro para a frente dele
			var ahead := x + d * 30.0
			if (ahead - px) * d > 0.0:
				push_dx += ahead - px


## O cachorro espera no canto da praia de cima e só persegue quem pisa nela.
func _update_dog(delta: float) -> void:
	var on_top := state == State.PLAY and lane == TOP_LANE and not hopping
	if on_top:
		top_t += delta
	var chase := on_top and top_t > DOG_GRACE
	var target := px if chase else DOG_HOME
	var spd := minf(185.0, 95.0 + 12.0 * level) if chase else 150.0
	var before := dog_x
	dog_x = move_toward(dog_x, target, spd * delta)
	dog_running = absf(dog_x - before) > 0.01
	if dog_running:
		dog_face = signf(dog_x - before)
	elif not chase:
		dog_face = -1.0
	if chase and absf(dog_x - px) < 26.0:
		_lose("O cachorro pegou sua casquinha!", false)
	dog_bark_anim = maxf(0.0, dog_bark_anim - delta)
	dog_bark_t -= delta
	if dog_bark_t <= 0.0 and state != State.WON:
		Game.sfx("bark")
		dog_bark_anim = 0.35
		dog_bark_t = randf_range(0.6, 0.9) if chase else randf_range(1.8, 3.2)


# ------------------------------------------------------------------- desenho

func _draw() -> void:
	_draw_background()
	_draw_waves_and_floes()
	for c in critters:
		if str(c["kind"]) == "crab":
			_draw_crab(c)
		else:
			_draw_fish(c)
	_draw_shore()
	_draw_dog()
	for g in gulls:
		_draw_gull(g)
	_draw_player()
	_draw_status()


func _draw_background() -> void:
	Gfx.vgrad(self, Rect2(0, 0, 1280, 162), Color(0.4, 0.75, 1.0), Color(0.85, 0.95, 1.0))
	# sol que esquenta conforme o sorvete derrete
	var heat := 1.0 - melt
	var sp := Vector2(1010, 100)
	Gfx.glow(self, sp, 150.0 + heat * 60.0, Color(1.0, 0.85, 0.3, 0.3 + heat * 0.3), 6)
	for k in 14:
		var a := time * 0.3 + k * TAU / 14.0
		Arte.linha(self, sp + Vector2(cos(a), sin(a)) * 52.0, sp + Vector2(cos(a), sin(a)) * (70.0 + heat * 14.0), Color(1.0, 0.9, 0.4, 0.8), 4.0, true)
	draw_circle(sp, 46.0, Color(1.0, 0.9, 0.35).lerp(Color(1.0, 0.55, 0.25), heat))
	RioArte.brilho(self, sp + Vector2(-12, -12), 34.0, Color(1, 1, 0.9, 0.8))
	# nuvens
	for k in 3:
		var cx := fmod(k * 470.0 + time * (10.0 + k * 4.0), 1500.0) - 110.0
		var cy := 70.0 + k * 34.0
		Arte.nuvem(self, Vector2(cx, cy), 0.75 + k * 0.1)


func _draw_waves_and_floes() -> void:
	for l in range(1, TOP_LANE):
		var y := LANE_Y[l] + 26.0
		var pts := PackedVector2Array()
		for i in 42:
			pts.append(Vector2(i * 32.0, y + sin(time * 2.0 + i * 0.6 + l) * 3.0))
		draw_polyline(pts, Color(1, 1, 1, 0.22), 2.0)
	for c in floes:
		var y := LANE_Y[int(c["lane"])]
		var fresh := lane_fresh[int(c["lane"])]
		var top := Color(0.9, 0.98, 1.0) if fresh else Color(1.0, 0.72, 0.82)
		var side := Color(0.55, 0.82, 0.98) if fresh else Color(0.92, 0.5, 0.65)
		var pw := float(c["pw"])
		# pedaços colados encostam um no outro (1 px de sobra para não aparecer fresta)
		var w := pw + (1.0 if float(c["gap"]) < JOIN_GAP else 0.0)
		for i in int(c["n"]):
			var x := _piece_x(c, i)
			if x < -80.0 or x > 1360.0:
				continue
			Gfx.panel(self, Rect2(x - w * 0.5 + 3, y + 8, w - 6, 24), Color(side.r, side.g, side.b, 0.55), 10.0)
			Gfx.panel(self, Rect2(x - w * 0.5, y - 3, w, 24), top, 10.0, 2.0, side, 6.0)
			Gfx.vgrad(self, Rect2(x - w * 0.5 + 6, y - 1, w - 12, 8), Color(1, 1, 1, 0.8), Color(1, 1, 1, 0.0))
			if fresh:
				var tw := 0.5 + 0.5 * sin(time * 4.0 + x * 0.05)
				Arte.bola(self, Vector2(x + w * 0.2, y + 6), 2.5 * tw + 1.0, Color(1, 1, 1, 0.9))
			# rachadura nos grupos que se abrem
			if bool(c["breathe"]) and i < int(c["n"]) - 1 and float(c["gap"]) < JOIN_GAP * 3.0:
				var sx := x + pw * 0.5 + float(c["gap"]) * 0.5
				Arte.linha(self, Vector2(sx, y - 2), Vector2(sx - 3, y + 8), side.darkened(0.2), 2.0)
				Arte.linha(self, Vector2(sx - 3, y + 8), Vector2(sx + 2, y + 18), side.darkened(0.2), 2.0)


func _draw_fish(c: Dictionary) -> void:
	var d := float(c["dir"])
	var x := float(c["x"])
	var p := Vector2(x, LANE_Y[int(c["lane"])] + 16.0 + sin(time * 6.0 + x * 0.05) * 3.0)
	var body := Color(1.0, 0.55, 0.2)
	var dark := Color(0.9, 0.35, 0.15)
	var flap := sin(time * 14.0) * 4.0
	Arte.poli(self, 
		PackedVector2Array([p + Vector2(-d * 14.0, 0), p + Vector2(-d * 30.0, -11.0 + flap), p + Vector2(-d * 30.0, 11.0 + flap)]), dark
	)
	Arte.poli(self, 
		PackedVector2Array([p + Vector2(-d * 6.0, -9.0), p + Vector2(d * 6.0, -9.0), p + Vector2(-d * 4.0, -20.0)]), dark
	)
	Arte.bola(self, p + Vector2(-d * 4.0, 0), 12.0, body)
	Arte.bola(self, p + Vector2(d * 6.0, 0), 11.0, body)
	Arte.bola(self, p + Vector2(d * 10.0, -3.0), 3.5, Color(1, 1, 1))
	Arte.bola(self, p + Vector2(d * 11.0, -3.0), 1.8, Color(0.1, 0.1, 0.15))
	# linha d'água por cima do peixe
	Arte.caixa(self, Rect2(p.x - 34.0, p.y + 6.0, 68.0, 8.0), Color(0.2, 0.6, 0.85, 0.55))
	Arte.linha(self, Vector2(p.x - 30.0, p.y + 6.0), Vector2(p.x + 30.0, p.y + 6.0), Color(1, 1, 1, 0.5), 2.0)


func _draw_crab(c: Dictionary) -> void:
	var x := float(c["x"])
	var p := Vector2(x, LANE_Y[int(c["lane"])] + 12.0)
	var red := Color(0.92, 0.25, 0.22)
	var dark := Color(0.7, 0.15, 0.15)
	for side in [-1.0, 1.0]:
		for k in 3:
			var wig := sin(time * 16.0 + k * 1.3 + side) * 3.0
			Arte.linha(self, p + Vector2(side * 10.0, 2.0 + k * 3.0), p + Vector2(side * (24.0 + k * 2.0), 14.0 + k * 2.0 + wig), dark, 2.5)
		var claw := p + Vector2(side * 24.0, -12.0 + sin(time * 8.0 + side) * 3.0)
		Arte.linha(self, p + Vector2(side * 10.0, -4.0), claw, red, 4.0)
		Arte.bola(self, claw, 7.0, red)
		Arte.poli(self, 
			PackedVector2Array([claw + Vector2(-3.0, -8.0), claw + Vector2(3.0, -8.0), claw + Vector2(0.0, -1.0)]), Color(0.2, 0.6, 0.85)
		)
		Arte.linha(self, p + Vector2(side * 5.0, -10.0), p + Vector2(side * 6.0, -20.0), dark, 2.0)
		Arte.bola(self, p + Vector2(side * 6.0, -21.0), 3.5, Color(1, 1, 1))
		Arte.bola(self, p + Vector2(side * 6.0, -21.0), 1.6, Color(0.1, 0.1, 0.15))
	Arte.bola(self, p, 15.0, red)
	Arte.bola(self, p + Vector2(-5.0, -5.0), 5.0, Color(1, 1, 1, 0.3))
	draw_arc(p + Vector2(0, 2.0), 5.0, 0.3, PI - 0.3, 6, Color(0.4, 0.05, 0.08), 1.5)


func _draw_dog() -> void:
	var d := dog_face
	var base := Vector2(dog_x, LANE_Y[TOP_LANE] + 6.0)
	var bob := absf(sin(time * 14.0)) * 3.0 if dog_running else 0.0
	var body := base + Vector2(0, -24.0 - bob)
	var fur := Color(0.76, 0.52, 0.3)
	var dark := Color(0.48, 0.3, 0.17)
	Arte.bola(self, base + Vector2(0, -2), 20.0, Color(0, 0, 0, 0.12))
	# patas
	for k in 4:
		var lx := -15.0 + k * 10.0
		var sw := sin(time * 14.0 + k * 1.6) * 6.0 if dog_running else 0.0
		Arte.linha(self, body + Vector2(lx, 6.0), base + Vector2(lx + sw, -2.0), dark, 5.0, true)
	# rabo abanando
	var wag := sin(time * (20.0 if dog_running else 9.0)) * 0.7
	var tail0 := body + Vector2(-d * 18.0, -4.0)
	Arte.linha(self, tail0, tail0 + Vector2(-d * cos(wag) * 14.0, -10.0 - sin(wag) * 8.0), fur, 5.0, true)
	# corpo
	Arte.bola(self, body + Vector2(-8.0, 0), 13.0, fur)
	Arte.bola(self, body + Vector2(8.0, 0), 13.0, fur)
	Arte.caixa(self, Rect2(body + Vector2(-8.0, -13.0), Vector2(16.0, 26.0)), fur)
	Arte.bola(self, body + Vector2(-6.0, -4.0), 6.0, dark)
	# cabeça
	var head := body + Vector2(d * 20.0, -14.0)
	Arte.linha(self, head + Vector2(-d * 9.0, 8.0), head + Vector2(-d * 2.0, 12.0), Color(0.9, 0.2, 0.25), 4.0)
	Arte.bola(self, head, 12.0, fur)
	Arte.bola(self, head + Vector2(d * 11.0, 4.0), 7.5, Color(0.92, 0.76, 0.56))
	Arte.bola(self, head + Vector2(d * 17.0, 1.0), 3.5, Color(0.1, 0.08, 0.08))
	Arte.poli(self, 
		PackedVector2Array([head + Vector2(-d * 2.0, -10.0), head + Vector2(-d * 13.0, -6.0), head + Vector2(-d * 8.0, 10.0)]), dark
	)
	Arte.bola(self, head + Vector2(d * 4.0, -4.0), 2.5, Color(0.1, 0.08, 0.08))
	if dog_bark_anim > 0.0:
		Arte.poli(self, 
			PackedVector2Array([head + Vector2(d * 7.0, 9.0), head + Vector2(d * 19.0, 8.0), head + Vector2(d * 14.0, 15.0)]), Color(0.6, 0.1, 0.15)
		)
		Gfx.text(self, "AU! AU!", head + Vector2(-d * 6.0, -24.0), 18, Color(1, 1, 1), HORIZONTAL_ALIGNMENT_CENTER, 4)


func _draw_shore() -> void:
	# praia de cima (com o carrinho de sorvete)
	var top_y := LANE_Y[TOP_LANE]
	Gfx.vgrad(self, Rect2(0, top_y - 70, 1280, 100), Color(1.0, 0.9, 0.62), Color(0.93, 0.76, 0.5))
	Arte.textura(self, Rect2(0, top_y - 70, 1280, 100), "grao", 0.55)
	_draw_espuma(top_y + 30.0, 1.0)
	_draw_palmeira(Vector2(330, top_y + 4.0), 1.0)
	_draw_palmeira(Vector2(905, top_y - 2.0), -1.0)
	# guarda-sol
	Arte.linha(self, Vector2(560, top_y + 10), Vector2(560, top_y - 100), Color(0.85, 0.85, 0.9), 5.0)
	Arte.poli(self, 
		PackedVector2Array([Vector2(480, top_y - 90), Vector2(640, top_y - 90), Vector2(560, top_y - 135)]),
		Color(1.0, 0.45, 0.5)
	)
	Arte.poli(self, 
		PackedVector2Array([Vector2(533, top_y - 90), Vector2(587, top_y - 90), Vector2(560, top_y - 135)]),
		Color(1, 1, 1)
	)
	# casinha do cachorro
	var hx := DOG_HOME + 10.0
	Arte.caixa(self, Rect2(hx - 30, top_y - 52, 60, 50), Color(0.75, 0.35, 0.3))
	Arte.poli(self, 
		PackedVector2Array([Vector2(hx - 38, top_y - 50), Vector2(hx + 38, top_y - 50), Vector2(hx, top_y - 82)]),
		Color(0.55, 0.22, 0.2)
	)
	Gfx.panel(self, Rect2(hx - 14, top_y - 34, 28, 32), Color(0.2, 0.1, 0.1), 12.0)
	# sorvete em construção
	_draw_cone(Vector2(CONE_X, top_y + 8.0))
	# praia de baixo
	var by := LANE_Y[0]
	Gfx.vgrad(self, Rect2(0, by - 12, 1280, 90), Color(1.0, 0.9, 0.62), Color(0.88, 0.7, 0.45))
	Arte.textura(self, Rect2(0, by - 12, 1280, 720 - by + 12), "grao", 0.55)
	_draw_espuma(by - 12.0, -1.0)
	for k in 9:
		var p := Vector2(90 + k * 150.0, by + 40 + (k % 3) * 8.0)
		if k % 2 == 0:
			# estrela-do-mar
			var pts := PackedVector2Array()
			for i in 10:
				pts.append(p + Vector2.from_angle(i * TAU / 10.0 + k) * (12.0 if i % 2 == 0 else 5.0))
			Arte.poli(self, pts, Color(0.98, 0.5, 0.35))
		else:
			# conchinha
			Arte.bola(self, p, 7.0, Color(1.0, 0.85, 0.82))
			for i in 3:
				draw_line(p + Vector2(0, 6), p + Vector2((i - 1) * 5.0, -5), Color(0.8, 0.55, 0.55), 1.2, true)


## Espuma das ondas lambendo a areia.
func _draw_espuma(y: float, lado: float) -> void:
	for camada in 2:
		var pts := PackedVector2Array()
		for i in 65:
			var x := i * 20.0
			var onda := sin(time * 1.6 + i * 0.45 + camada * 2.0) * 4.0 + sin(i * 1.1 - time) * 2.0
			pts.append(Vector2(x, y + lado * (camada * 9.0 + onda)))
		draw_polyline(pts, Color(1, 1, 1, 0.75 - camada * 0.45), 7.0 - camada * 4.0, true)


func _draw_palmeira(base: Vector2, lado: float) -> void:
	RioArte.brilho(self, base + Vector2(20, 2), 42.0, Color(0, 0, 0, 0.45))
	var topo := base
	for i in 7:
		var p := base + Vector2(lado * i * i * 0.9, -(i + 1) * 13.0)
		Arte.linha(self, topo, p, Color(0.6, 0.42, 0.24).darkened(0.12 * (i % 2)), 13.0 - i)
		topo = p
	for i in 7:
		var a := -PI + i * PI / 6.0 + sin(time * 1.3 + i + base.x) * 0.07
		var d := Vector2(cos(a), sin(a) * 0.75)
		var meio := topo + d * 34.0 + Vector2(0, -12)
		var ponta := topo + d * 68.0 + Vector2(0, 8)
		var n := d.orthogonal() * 11.0
		Arte.poli(self, PackedVector2Array([topo, meio - n, ponta, meio + n * 0.4]), Color(0.18, 0.62, 0.3).lightened(0.06 * (i % 3)))
		draw_polyline(PackedVector2Array([topo, meio - n * 0.3, ponta]), Color(0.55, 0.85, 0.4, 0.8), 1.5, true)
	for o: Vector2 in [Vector2(-7, 6), Vector2(7, 7)]:
		Arte.bola(self, topo + o, 7.0, Color(0.55, 0.35, 0.16))


func _draw_cone(base: Vector2) -> void:
	var tilt := 0.0
	if melt < 0.35:
		tilt = sin(time * 6.0) * (0.35 - melt) * 4.0
	Arte.poli(self, 
		PackedVector2Array([base + Vector2(-20, -52), base + Vector2(20, -52), base]), Color(0.9, 0.65, 0.32)
	)
	for k in 4:
		Arte.linha(self, base + Vector2(-16 + k * 9.0, -50), base + Vector2(-4 + k * 3.0, -6), Color(0.65, 0.42, 0.2), 1.5)
	var step := 64.0 / need
	for i in scoops:
		var c := base + Vector2(tilt * i * 0.5, -56.0 - i * step)
		var col := SCOOP_COLORS[i % SCOOP_COLORS.size()]
		Arte.bola(self, c, 19.0, col)
		Arte.bola(self, c + Vector2(-6, -6), 6.0, Color(1, 1, 1, 0.5))
		if melt < 0.4:
			Arte.bola(self, c + Vector2(16, 14 + fmod(time * 40.0 + i * 9.0, 20.0)), 3.0, col)
	if scoops >= need:
		var top := base + Vector2(0, -56.0 - (need - 1) * step - 20.0)
		Arte.bola(self, top, 6.5, Color(0.9, 0.15, 0.25))
		Arte.linha(self, top, top + Vector2(8, -14), Color(0.35, 0.55, 0.2), 2.0)
		Gfx.glow(self, top, 40.0, Color(1, 1, 0.6, 0.4), 4)


func _draw_gull(g: Dictionary) -> void:
	var p := Vector2(float(g["x"]), float(g["y"]))
	var d := float(g["dir"])
	var flap := sin(time * 12.0 + p.x * 0.02) * 20.0
	for side in [-1.0, 1.0]:
		Arte.poli(self, 
			PackedVector2Array([p + Vector2(-8, 0), p + Vector2(8, 0), p + Vector2(-d * 8.0 + side * 6.0, side * (14.0 + flap) - 18.0 * (1.0 if flap > 0 else 0.5))]),
			Color(0.96, 0.96, 0.98)
		)
	Arte.bola(self, p, 13.0, Color(1, 1, 1))
	Arte.bola(self, p + Vector2(d * 14.0, -4.0), 8.0, Color(1, 1, 1))
	Arte.poli(self, 
		PackedVector2Array([p + Vector2(d * 20.0, -6.0), p + Vector2(d * 31.0, -3.0), p + Vector2(d * 20.0, -1.0)]),
		Color(1.0, 0.6, 0.15)
	)
	Arte.bola(self, p + Vector2(d * 16.0, -6.0), 1.8, Color(0.1, 0.1, 0.15))


func _draw_player() -> void:
	if state == State.DEAD:
		return
	var p := Vector2(px, _py())
	var arc := sin(hop_t * PI) if hopping else 0.0
	Arte.bola(self, Vector2(px, LANE_Y[lane] + 4.0), 18.0 - arc * 6.0, Color(0, 0, 0, 0.18))
	Chars.scooper(self, p, facing, time, 0.75, arc, 0.0 if hopping else walk_amt, walk_phase)


func _draw_status() -> void:
	for i in 3:
		var col := Color(1.0, 0.35, 0.5) if i < lives else Color(1, 1, 1, 0.25)
		Gfx.heart(self, Vector2(40 + i * 38.0, 78), 30.0, col)
	var r := Rect2(440, 54, 400, 10)
	Gfx.panel(self, r, Color(0, 0, 0, 0.35), 5.0)
	var col2 := Color(1.0, 0.75, 0.3).lerp(Color(1.0, 0.25, 0.25), 1.0 - clampf(melt, 0.0, 1.0))
	if melt > 0.0:
		Gfx.panel(self, Rect2(r.position, Vector2(r.size.x * melt, r.size.y)), col2, 5.0)
