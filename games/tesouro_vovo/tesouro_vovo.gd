extends Minigame
## Caça ao Tesouro da Vovó — uma menina atravessa a floresta, tela a tela, juntando as peças do
## mapa antes do pôr do sol. No fim da trilha está o baú da vovó.
## Perigos: troncos rolando, buracos que abrem e fecham, lago com cipó, jacarés, cobras e macacos.
## Um túnel secreto (↓ na escada) leva três telas adiante, mas tem morcegos e aranhas.

enum State { PLAY, DEAD, WON }
enum Kind { START, LOGS, PIT, VINE, GATORS, SNAKES, MONKEY, CHEST }

const GROUND := 430.0
const TUNNEL := 610.0
const GRAVITY := 1800.0
const JUMP_V := 650.0
const RUN := 270.0
const LAKE_L := 390.0
const LAKE_R := 890.0
const PIT_X := 640.0
const VINE_TOP := Vector2(640, 96)
const VINE_LEN := 250.0
const LADDER_X := 210.0
const LADDER_B := 1070.0
const HANG := 70.0
const GATOR_X: Array[float] = [485.0, 640.0, 795.0]
const GATOR_HALF := 55.0
const PHASE_NAMES: Array[String] = ["Floresta da manhã", "Pântano verde", "Mata ao luar", "Serra das cachoeiras"]

var state: State = State.PLAY
var state_t: float = 0.0
var level: int = 1
var lives: int = 3
var time_left: float = 150.0
var time_total: float = 150.0

var screens: Array[int] = []
var screen: int = 0
var secret_from: int = 2
var in_tunnel: bool = false
## Peças do mapa: índice da tela -> posição.
var pieces: Dictionary = {}
var pieces_total: int = 4
var pieces_got: int = 0

var pos: Vector2 = Vector2(80, GROUND)
var vel: Vector2 = Vector2.ZERO
var on_ground: bool = true
var hanging: bool = false
var regrab_t: float = 0.0
var facing: float = 1.0
var walk_phase: float = 0.0
var walking: bool = false
var grace: float = 0.0
var entry_x: float = 80.0
var screen_t: float = 0.0
var tip_t: float = 0.0

var logs: Array[float] = []
var log_dir: float = -1.0
var coconuts: Array[Dictionary] = []
var throw_t: float = 1.0


func configure() -> void:
	vinheta = 0.45
	game_id = "tesouro"
	accent = Color(0.45, 0.85, 0.4)
	touch_actions = ["left", "right", "up", "down", "action"]
	touch_labels = {"action": "PULAR"}


func setup() -> void:
	new_level()


func new_level() -> void:
	var count := mini(8 + level, 14)
	var pool: Array[int] = [Kind.LOGS, Kind.VINE, Kind.PIT, Kind.GATORS, Kind.SNAKES, Kind.MONKEY]
	if level == 1:
		pool = [Kind.LOGS, Kind.VINE, Kind.PIT, Kind.SNAKES, Kind.GATORS]
	screens.clear()
	screens.append(Kind.START)
	var bag: Array[int] = []
	while screens.size() < count - 1:
		if bag.is_empty():
			bag = pool.duplicate()
			# na primeira fase os perigos aparecem do mais fácil ao mais difícil
			if level > 1:
				bag.shuffle()
		screens.append(bag.pop_front())
	screens.append(Kind.CHEST)
	secret_from = randi_range(1, count - 5)
	pieces.clear()
	pieces_total = mini(3 + level, 6)
	pieces_got = 0
	var slots: Array[int] = []
	for i in range(1, count - 1):
		slots.append(i)
	slots.shuffle()
	for i in pieces_total:
		var s := slots[i]
		var y := 372.0 if screens[s] == Kind.VINE else 305.0
		pieces[s] = Vector2(640.0, y)
	time_total = 25.0 + count * 13.0
	screen = 0
	popup("Fase %d — %s" % [level, PHASE_NAMES[(level - 1) % 4]], Vector2(640, 170), Color(1, 0.95, 0.75))
	popup("Junte as %d peças do mapa!" % pieces_total, Vector2(640, 215), Color(0.8, 1.0, 0.7))
	time_left = time_total
	in_tunnel = false
	_enter_screen(80.0)


## Prepara a tela atual; o jogador aparece na posição x.
func _enter_screen(x: float) -> void:
	state = State.PLAY
	entry_x = x
	pos = Vector2(x, TUNNEL if in_tunnel else GROUND)
	vel = Vector2.ZERO
	on_ground = true
	hanging = false
	grace = 0.7
	screen_t = 0.0
	coconuts.clear()
	throw_t = 1.2
	logs.clear()
	# os troncos vêm sempre do lado oposto ao que o jogador entrou
	log_dir = -1.0 if x < 640.0 else 1.0
	if not in_tunnel and screens[screen] == Kind.LOGS:
		var n := mini(1 + (level + 1) / 2, 3)
		for i in n:
			var off := 80.0 + i * 420.0
			logs.append(1280.0 + off if log_dir < 0.0 else -off)


# --------------------------------------------------------------------- lógica

func tick(delta: float) -> void:
	screen_t += delta
	tip_t += delta
	match state:
		State.PLAY:
			_play(delta)
		State.DEAD:
			state_t -= delta
			if state_t <= 0.0:
				if lives <= 0:
					end_game("FIM DA EXPEDIÇÃO", "Fase %d  •  %d de %d peças" % [level, pieces_got, pieces_total])
				else:
					if time_left <= 0.0:
						time_left = time_total
					_enter_screen(entry_x)
		State.WON:
			state_t -= delta
			if int(state_t * 10.0) % 3 == 0:
				burst(Vector2(940, GROUND - 60), Color(1.0, 0.85, 0.2), 4, 260.0, 300.0)
			if state_t <= 0.0:
				level += 1
				new_level()
	info_text = "Fase %d   Peças %d/%d   Pôr do sol %d:%02d" % [level, pieces_got, pieces_total, int(time_left) / 60, int(time_left) % 60]


func _vine_angle() -> float:
	return 0.78 * sin(tip_t * (1.7 + 0.05 * mini(level, 6)))


func _vine_tip() -> Vector2:
	var a := _vine_angle()
	return VINE_TOP + Vector2(sin(a), cos(a)) * VINE_LEN


## Largura atual do buraco que abre e fecha.
func _pit_width() -> float:
	var cycle := 4.2 - 0.15 * mini(level, 6)
	var k := fposmod(screen_t + 1.0, cycle) / cycle
	var open := clampf(sin(k * TAU) * 2.0, 0.0, 1.0)
	return open * (170.0 + 12.0 * mini(level, 6))


## Os jacarés abrem a boca em turnos.
func _gator_open(i: int) -> bool:
	var cycle := 3.4 - 0.15 * mini(level, 6)
	return fposmod(screen_t + i * cycle / 3.0, cycle) > cycle * 0.58


func _jump_pressed() -> bool:
	return Input.is_action_just_pressed("action") or (Input.is_action_just_pressed("up") and not _near_ladder())


func _near_ladder() -> bool:
	if in_tunnel:
		return absf(pos.x - LADDER_X) < 45.0 or absf(pos.x - LADDER_B) < 45.0
	return screen == secret_from and absf(pos.x - LADDER_X) < 45.0


func _play(delta: float) -> void:
	time_left = maxf(0.0, time_left - delta)
	if time_left <= 0.0:
		_lose("O sol se pôs!")
		return
	grace = maxf(0.0, grace - delta)
	regrab_t = maxf(0.0, regrab_t - delta)
	var dir := Input.get_axis("left", "right")
	if dir != 0.0:
		facing = signf(dir)
	walking = dir != 0.0 and on_ground
	if walking:
		walk_phase += delta * 14.0
	if hanging:
		pos = _vine_tip() + Vector2(0, HANG)
		if _jump_pressed():
			var a := _vine_angle()
			var w := 1.7 + 0.05 * mini(level, 6)
			vel = Vector2(VINE_LEN * cos(a) * 0.78 * w * cos(tip_t * w) * 0.8 + dir * 180.0, -420.0)
			hanging = false
			regrab_t = 0.6
			Game.sfx("jump")
	else:
		if _near_ladder() and on_ground and Input.is_action_just_pressed("down" if not in_tunnel else "up"):
			_use_ladder()
			return
		if on_ground:
			vel.x = dir * RUN
			if _jump_pressed():
				vel.y = -JUMP_V
				on_ground = false
				Game.sfx("jump")
		elif dir != 0.0:
			vel.x = move_toward(vel.x, dir * RUN, 1600.0 * delta)
		if not on_ground:
			vel.y += GRAVITY * delta
		pos += vel * delta
		_resolve_floor()
		if state != State.PLAY:
			return
	if _change_screen():
		return
	_update_hazards(delta)
	if state != State.PLAY:
		return
	_collect()


func _resolve_floor() -> void:
	var floor_y := TUNNEL if in_tunnel else GROUND
	var kind := screens[screen]
	var over_lake := not in_tunnel and (kind == Kind.VINE or kind == Kind.GATORS) and pos.x > LAKE_L and pos.x < LAKE_R
	if over_lake:
		if kind == Kind.VINE and regrab_t <= 0.0 and not on_ground:
			if (pos + Vector2(0, -HANG)).distance_to(_vine_tip()) < 72.0:
				_grab()
				return
		if kind == Kind.GATORS:
			for i in GATOR_X.size():
				if absf(pos.x - GATOR_X[i]) <= GATOR_HALF and vel.y >= 0.0 and pos.y >= floor_y - 4.0 and pos.y < floor_y + 22.0:
					pos.y = floor_y
					vel.y = 0.0
					on_ground = true
					# a boca fica virada para a esquerda: aberta, só a parte de trás é segura
					if _gator_open(i) and pos.x < GATOR_X[i] + 2.0:
						_lose("Nhac! O jacaré mordeu!")
					return
		on_ground = false
		if pos.y > floor_y + 36.0:
			Game.sfx("splash")
			burst(Vector2(pos.x, floor_y + 20.0), Color(0.6, 0.85, 1.0), 22, 260.0, 500.0)
			_lose("Caiu no lago!")
		return
	# pular para o cipó a partir da margem
	if not in_tunnel and kind == Kind.VINE and regrab_t <= 0.0 and not on_ground:
		if (pos + Vector2(0, -HANG)).distance_to(_vine_tip()) < 72.0:
			_grab()
			return
	if not in_tunnel and kind == Kind.PIT and absf(pos.x - PIT_X) < _pit_width() * 0.5 - 8.0 and pos.y >= floor_y - 2.0:
		on_ground = false
		if pos.y > floor_y + 80.0:
			_lose("Caiu no buraco!")
		return
	if pos.y >= floor_y and pos.y < floor_y + 24.0:
		pos.y = floor_y
		vel.y = 0.0
		on_ground = true
	elif pos.y < floor_y:
		on_ground = false
	else:
		# já caiu para dentro de um buraco que se fechou em volta
		on_ground = false
		_lose("Caiu no buraco!")


func _grab() -> void:
	hanging = true
	on_ground = false
	vel = Vector2.ZERO
	Game.sfx("swing")


func _use_ladder() -> void:
	if not in_tunnel:
		in_tunnel = true
		_enter_screen(LADDER_X)
		popup("Passagem secreta!", Vector2(640, 250), Color(1, 0.9, 0.5))
	else:
		in_tunnel = false
		if pos.x > 640.0:
			screen = secret_from + 3
		_enter_screen(LADDER_X)
	Game.sfx("step")


func _change_screen() -> bool:
	if in_tunnel:
		pos.x = clampf(pos.x, 60.0, 1220.0)
		return false
	if pos.x > 1280.0:
		if screen < screens.size() - 1:
			screen += 1
			hanging = false
			_enter_screen(24.0)
			return true
		pos.x = 1280.0
	elif pos.x < 0.0:
		if screen > 0:
			screen -= 1
			hanging = false
			_enter_screen(1256.0)
			return true
		pos.x = 0.0
	if screens[screen] == Kind.START:
		pos.x = maxf(pos.x, 24.0)
	return false


func _body() -> Vector2:
	return pos + Vector2(0, -44)


func _collect() -> void:
	if not in_tunnel and pieces.has(screen) and _body().distance_to(pieces[screen]) < 48.0:
		var at: Vector2 = pieces[screen]
		pieces.erase(screen)
		pieces_got += 1
		add_score(200)
		burst(at, Color(1.0, 0.9, 0.4), 16, 220.0, 200.0)
		if pieces_got == pieces_total:
			popup("Mapa completo! Corra até o baú!", Vector2(640, 250), Color(1, 0.9, 0.4))
			Game.sfx("ready")
		else:
			popup("Peça %d de %d  +200" % [pieces_got, pieces_total], at + Vector2(0, -50), Color(1, 0.9, 0.4))
			Game.sfx("coin")
	if not in_tunnel and screens[screen] == Kind.CHEST and absf(pos.x - 940.0) < 70.0 and on_ground:
		if pieces_got >= pieces_total:
			state = State.WON
			state_t = 3.0
			walking = false
			var bonus := 500 + int(time_left) * 10
			add_score(bonus)
			popup("Tesouro da vovó encontrado! +%d" % bonus, Vector2(640, 220), Color(1, 0.9, 0.4))
			Game.sfx("success")
		elif grace <= 0.0:
			popup("Faltam %d peças!" % (pieces_total - pieces_got), Vector2(940, 300), Color(1, 0.8, 0.5))
			grace = 1.6


func _hit(point: Vector2, rx: float, ry: float) -> bool:
	var b := _body()
	return absf(b.x - point.x) < rx + 14.0 and absf(b.y - point.y) < ry + 34.0


func _update_hazards(delta: float) -> void:
	if in_tunnel:
		for i in _bat_count():
			if grace <= 0.0 and _hit(_bat_pos(i), 16.0, 8.0):
				_lose("Um morcego assustou você!")
				return
		for i in 2:
			if grace <= 0.0 and _hit(_spider_pos(i), 16.0, 14.0):
				_lose("Uma aranha pegou você!")
				return
		return
	match screens[screen]:
		Kind.LOGS:
			var spd := 210.0 + 18.0 * mini(level, 8)
			for i in logs.size():
				logs[i] += log_dir * spd * delta
				if log_dir < 0.0 and logs[i] < -60.0:
					logs[i] += 1420.0 + randf_range(0.0, 140.0)
				elif log_dir > 0.0 and logs[i] > 1340.0:
					logs[i] -= 1420.0 + randf_range(0.0, 140.0)
				if grace <= 0.0 and absf(pos.x - logs[i]) < 34.0 and pos.y > GROUND - 38.0:
					_lose("Um tronco derrubou você!")
					return
		Kind.SNAKES:
			for x in _snake_xs():
				if grace <= 0.0 and absf(pos.x - x) < 30.0 and pos.y > GROUND - 34.0:
					_lose("A cobra picou!")
					return
		Kind.MONKEY:
			throw_t -= delta
			if throw_t <= 0.0:
				throw_t = maxf(1.0, 2.4 - 0.18 * level)
				var from := Vector2(980, 235)
				var t := randf_range(0.85, 1.15)
				coconuts.append({"p": from, "v": Vector2((pos.x - from.x) / t, (GROUND - 20.0 - from.y) / t - 450.0 * t)})
				Game.sfx("monkey")
			for i in range(coconuts.size() - 1, -1, -1):
				var c := coconuts[i]
				c["v"] = Vector2(c["v"]) + Vector2(0, 900.0 * delta)
				c["p"] = Vector2(c["p"]) + Vector2(c["v"]) * delta
				var p := Vector2(c["p"])
				if grace <= 0.0 and _hit(p, 12.0, 10.0):
					_lose("Coco na cabeça!")
					return
				if p.y > GROUND - 8.0:
					burst(p, Color(0.55, 0.4, 0.2), 6, 120.0, 400.0)
					coconuts.remove_at(i)


func _snake_xs() -> Array[float]:
	var list: Array[float] = [520.0]
	if level >= 1:
		list.append(820.0)
	if level >= 3:
		list.append(1030.0)
	return list


func _bat_count() -> int:
	return mini(1 + level / 2, 3)


func _bat_pos(i: int) -> Vector2:
	var x := 1180.0 - fposmod(screen_t * (190.0 + 10.0 * level) + i * 430.0, 1220.0)
	# mergulha e sobe: dá para passar por baixo na hora certa
	return Vector2(x, TUNNEL - 100.0 + sin(x * 0.014 + i) * 75.0)


func _spider_pos(i: int) -> Vector2:
	var x := 500.0 + i * 310.0
	var k := 0.5 - 0.5 * cos(screen_t * (1.6 + 0.1 * level) + i * 2.4)
	return Vector2(x, 420.0 + k * 165.0)


func _lose(msg: String) -> void:
	if state != State.PLAY:
		return
	state = State.DEAD
	state_t = 1.6
	lives -= 1
	hanging = false
	walking = false
	popup(msg, Vector2(640, 250), Color(1, 0.6, 0.5))
	burst(_body(), Color(1.0, 0.85, 0.6), 14, 220.0, 400.0)
	Game.sfx("hit")


# ------------------------------------------------------------------- desenho

func _draw() -> void:
	if in_tunnel:
		_draw_tunnel()
	else:
		_draw_forest()
		_draw_screen()
	if state != State.DEAD:
		_draw_girl(pos)
	_draw_status()


func _palette() -> Array[Color]:
	match (level - 1) % 4:
		1:
			return [Color(0.5, 0.68, 0.62), Color(0.75, 0.85, 0.7), Color(0.18, 0.35, 0.22), Color(0.36, 0.45, 0.2)]
		2:
			return [Color(0.05, 0.07, 0.18), Color(0.2, 0.22, 0.4), Color(0.06, 0.16, 0.2), Color(0.16, 0.3, 0.25)]
		3:
			return [Color(0.5, 0.75, 0.95), Color(0.85, 0.94, 1.0), Color(0.25, 0.45, 0.45), Color(0.45, 0.6, 0.35)]
	return [Color(0.45, 0.75, 1.0), Color(0.85, 0.95, 0.85), Color(0.14, 0.42, 0.22), Color(0.36, 0.65, 0.25)]


func _draw_forest() -> void:
	var pal := _palette()
	# o céu avermelha quando o sol está se pondo
	var dusk := clampf(1.0 - time_left / (time_total * 0.45), 0.0, 1.0)
	var top: Color = pal[0].lerp(Color(0.35, 0.2, 0.45), dusk)
	var low: Color = pal[1].lerp(Color(1.0, 0.55, 0.3), dusk)
	Gfx.vgrad(self, Rect2(0, 0, 1280, GROUND), top, low)
	var night := (level - 1) % 4 == 2
	var sun := Vector2(1130, 120.0 + (1.0 - time_left / time_total) * 190.0)
	Arte.bola(self, sun, 32.0, Color(0.95, 0.95, 0.85) if night else Color(1.0, 0.85, 0.3))
	var leaf: Color = pal[2]
	particulas = "vagalumes" if night else "folhas"
	luz_cor = Color(0.5, 0.6, 1.0, 0.08) if night else Color(1.0, 0.85, 0.5, 0.14)
	# mata distante, esfumada pela neblina
	var longe := leaf.lerp(low, 0.55)
	for k in 26:
		var x := fposmod(k * 61.0 + screen * 131.0, 1400.0) - 60.0
		var h := 130.0 + float((k * 41 + screen * 17) % 90)
		draw_rect(Rect2(x - 4, GROUND - h, 8, h), longe.darkened(0.08))
		Arte.copa(self, Vector2(x, GROUND - h), 130.0, longe, k, 0.0)
	Gfx.vgrad(self, Rect2(0, GROUND - 130, 1280, 130), Color(low.r, low.g, low.b, 0.0), Color(low.r, low.g, low.b, 0.55))
	# árvores de tronco grosso
	for k in 9:
		var x := fposmod(k * 167.0 + screen * 211.0, 1400.0) - 60.0
		var h := 210.0 + float((k * 53 + screen * 31) % 90)
		Arte.linha(self, Vector2(x, GROUND - h), Vector2(x, GROUND - 6), Color(0.38, 0.25, 0.16).lerp(leaf, 0.25), 20.0)
		for lado: float in [-1.0, 1.0]:
			Arte.linha(self, Vector2(x, GROUND - 30), Vector2(x + lado * 20.0, GROUND - 2), Color(0.38, 0.25, 0.16).lerp(leaf, 0.25), 8.0)
		Arte.copa(self, Vector2(x - 40, GROUND - h + 16), 120.0, leaf.lightened(0.12), k + 1)
		Arte.copa(self, Vector2(x + 42, GROUND - h + 8), 126.0, leaf.lightened(0.2), k + 2)
		Arte.copa(self, Vector2(x, GROUND - h - 34), 160.0, leaf.lightened(0.3), k + 3)
	# fachos de luz entre as folhas
	for k in 4:
		var x := 120.0 + k * 330.0 + (screen % 3) * 70.0
		var forca := (0.06 if night else 0.17) * (0.75 + 0.25 * sin(time * 0.7 + k * 2.0))
		Arte.facho(self, Vector2(x, 80), 20.0, Vector2(x - 130.0, GROUND), 66.0, Color(1.0, 0.95, 0.7, forca))
	if (level - 1) % 4 == 3:
		for k in 2:
			var x := 120.0 + k * 1000.0
			Arte.caixa(self, Rect2(x, 170, 60, GROUND - 170), Color(0.75, 0.9, 1.0, 0.6))
			for j in 6:
				Arte.linha(self, Vector2(x + 8 + j * 9, 170 + fposmod(time * 260.0 + j * 47.0, 220.0)), Vector2(x + 8 + j * 9, 200 + fposmod(time * 260.0 + j * 47.0, 220.0)), Color(1, 1, 1, 0.8), 3.0)
	# copa em cima, com cipós pendurados
	for k in 8:
		var x := 90.0 + k * 170.0 + (screen % 4) * 24.0
		var fim := Vector2(x + sin(time * 1.2 + k) * 10.0, 150.0 + float((k * 47) % 80))
		draw_polyline(PackedVector2Array([Vector2(x, 60), Vector2(x, 60).lerp(fim, 0.5) + Vector2(8, 0), fim]), leaf.darkened(0.15), 3.0, true)
		for j in 3:
			RioArte.elipse(self, Vector2(x, 60).lerp(fim, 0.4 + j * 0.3), 8.0, 4.0, leaf.lightened(0.2))
	for k in 24:
		var x := k * 58.0 + (screen % 3) * 30.0 - 30.0
		Arte.copa(self, Vector2(x, 48.0 + (k % 3) * 22.0), 150.0, leaf.lightened(0.05 + (k % 4) * 0.06), k)
	if night:
		for k in 24:
			var p := Vector2(fposmod(k * 137.0 + sin(time + k) * 30.0, 1280.0), 180.0 + fposmod(k * 71.0, 220.0) + sin(time * 1.3 + k) * 14.0)
			Arte.bola(self, p, 2.5, Color(0.9, 1.0, 0.4, 0.5 + 0.5 * sin(time * 3.0 + k)))
	# chão
	var grass: Color = pal[3]
	Arte.caixa(self, Rect2(0, GROUND, 1280, 24), grass)
	Arte.caixa(self, Rect2(0, GROUND + 24, 1280, 720 - GROUND - 24), Color(0.45, 0.3, 0.18))
	for k in 40:
		Arte.bola(self, Vector2(fposmod(k * k * 137.0 + k * 61.0, 1280.0), GROUND + 50.0 + fposmod(k * k * 29.0 + k * 97.0, 220.0)), 5.0 + k % 4, Color(0.36, 0.23, 0.14))
	_draw_chao(grass, leaf)


## Terra com pedras e raízes, capim, moitas e flores na beira da trilha.
func _draw_chao(grass: Color, leaf: Color) -> void:
	var fundo_terra := Rect2(0, GROUND + 24, 1280, 720 - GROUND - 24)
	Gfx.vgrad(self, fundo_terra, Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.45))
	Arte.textura(self, fundo_terra, "pedra", 0.45, Vector2(screen * 97, 0))
	var pedras := RioArte.rochas()
	for k in 14:
		var p := Vector2(fposmod(k * 293.0 + screen * 71.0, 1260.0), GROUND + 70.0 + fposmod(k * 131.0, 190.0))
		var tam := 26.0 + float((k * 17) % 34)
		draw_texture_rect(pedras[k % 3], Rect2(p, Vector2(tam, tam * 0.8)), false, Color(0.62, 0.48, 0.36))
	Gfx.vgrad(self, Rect2(0, GROUND, 1280, 26), grass.lightened(0.2), grass.darkened(0.3))
	for k in 150:
		var x := k * 8.6 + float((k * 13) % 7)
		var h := 6.0 + float((k * 29 + screen * 11) % 10)
		draw_line(Vector2(x, GROUND + 3), Vector2(x + sin(time * 2.0 + k) * 2.5, GROUND - h), grass.lightened(0.1 + (k % 3) * 0.1), 2.0, true)
	for k in 9:
		var x := fposmod(k * 157.0 + screen * 89.0, 1280.0)
		# moitas só atrás da trilha, sem esconder os perigos
		Arte.copa(self, Vector2(x, GROUND - 16), 52.0 + (k % 3) * 14.0, leaf.lightened(0.28), k, 0.2)
		if k % 2 == 0:
			var cor: Color = [Color(1.0, 0.45, 0.55), Color(1.0, 0.85, 0.3), Color(0.75, 0.55, 1.0)][(k + screen) % 3]
			for i in 5:
				draw_circle(Vector2(x + 24, GROUND - 22) + Vector2.from_angle(i * TAU / 5.0) * 4.5, 3.5, cor)
			draw_circle(Vector2(x + 24, GROUND - 22), 2.5, Color(1.0, 0.95, 0.7))


func _draw_screen() -> void:
	var kind := screens[screen]
	match kind:
		Kind.VINE, Kind.GATORS:
			Arte.caixa(self, Rect2(LAKE_L, GROUND, LAKE_R - LAKE_L, 150), Color(0.15, 0.45, 0.7))
			var wave := PackedVector2Array()
			for i in 26:
				wave.append(Vector2(LAKE_L + i * (LAKE_R - LAKE_L) / 25.0, GROUND + 10.0 + sin(time * 3.0 + i) * 3.0))
			draw_polyline(wave, Color(0.8, 0.95, 1.0, 0.7), 3.0)
		Kind.PIT:
			var w := _pit_width()
			if w > 2.0:
				Arte.caixa(self, Rect2(PIT_X - w * 0.5, GROUND - 2, w, 140), Color(0.08, 0.05, 0.04))
			else:
				Arte.caixa(self, Rect2(PIT_X - 90, GROUND + 2, 180, 8), Color(0.25, 0.17, 0.1))
		Kind.CHEST:
			_draw_chest(Vector2(940, GROUND))
		Kind.START:
			Arte.caixa(self, Rect2(150, GROUND - 90, 10, 90), Color(0.45, 0.3, 0.18))
			Gfx.panel(self, Rect2(95, GROUND - 130, 150, 50), Color(0.85, 0.65, 0.35), 8.0, 2.0, Color(0.45, 0.3, 0.18))
			Gfx.text(self, "TRILHA →", Vector2(170, GROUND - 97), 22, Color(0.25, 0.15, 0.08))
	if screen == secret_from:
		_draw_ladder(LADDER_X, GROUND, GROUND + 90.0)
		Arte.caixa(self, Rect2(LADDER_X - 36, GROUND - 2, 72, 8), Color(0.08, 0.05, 0.04))
		Gfx.text(self, "↓", Vector2(LADDER_X, GROUND - 100 + sin(time * 4.0) * 6.0), 30, Color(1, 0.95, 0.6), HORIZONTAL_ALIGNMENT_CENTER, 6)
	match kind:
		Kind.VINE:
			var tip := _vine_tip()
			Arte.linha(self, VINE_TOP + Vector2(0, -40), VINE_TOP, Color(0.3, 0.2, 0.1), 8.0)
			Arte.linha(self, VINE_TOP, tip, Color(0.33, 0.5, 0.18), 7.0, true)
			for k in 5:
				var p := VINE_TOP.lerp(tip, 0.18 * (k + 1))
				Arte.bola(self, p + Vector2(8 if k % 2 == 0 else -8, 0), 7.0, Color(0.3, 0.62, 0.22))
		Kind.GATORS:
			for i in GATOR_X.size():
				_draw_gator(GATOR_X[i], _gator_open(i))
		Kind.LOGS:
			for x in logs:
				_draw_log(x)
		Kind.SNAKES:
			for x in _snake_xs():
				_draw_snake(x)
		Kind.MONKEY:
			_draw_monkey(Vector2(1000, 240))
			for c in coconuts:
				Arte.bola(self, c["p"], 13.0, Color(0.42, 0.27, 0.13))
				Arte.bola(self, Vector2(c["p"]) + Vector2(-4, -4), 4.0, Color(0.65, 0.48, 0.28))
	if pieces.has(screen):
		_draw_piece(Vector2(pieces[screen]) + Vector2(0, sin(time * 3.0) * 4.0))


func _draw_piece(p: Vector2) -> void:
	Gfx.glow(self, p, 38.0, Color(1.0, 0.9, 0.4, 0.45), 4)
	Arte.poli(self, 
		PackedVector2Array([p + Vector2(-18, -14), p + Vector2(8, -18), p + Vector2(18, 10), p + Vector2(2, 6), p + Vector2(-14, 17)]),
		Color(0.96, 0.87, 0.62)
	)
	Arte.linha(self, p + Vector2(-11, 8), p + Vector2(-2, -3), Color(0.6, 0.3, 0.2), 2.0)
	Arte.linha(self, p + Vector2(-2, -3), p + Vector2(8, -6), Color(0.6, 0.3, 0.2), 2.0)
	Arte.linha(self, p + Vector2(4, -10), p + Vector2(12, -2), Color(0.85, 0.15, 0.15), 3.0)
	Arte.linha(self, p + Vector2(12, -10), p + Vector2(4, -2), Color(0.85, 0.15, 0.15), 3.0)


func _draw_chest(at: Vector2) -> void:
	var open := state == State.WON or pieces_got >= pieces_total
	Gfx.panel(self, Rect2(at.x - 50, at.y - 56, 100, 56), Color(0.6, 0.35, 0.16), 8.0, 3.0, Color(0.95, 0.75, 0.25))
	var lid := -96.0 if state == State.WON else -78.0
	Gfx.panel(self, Rect2(at.x - 54, at.y + lid, 108, 28), Color(0.7, 0.42, 0.2), 12.0, 3.0, Color(0.95, 0.75, 0.25))
	Arte.bola(self, at + Vector2(0, -30), 8.0, Color(0.95, 0.75, 0.25))
	if state == State.WON:
		Gfx.glow(self, at + Vector2(0, -62), 90.0, Color(1.0, 0.85, 0.3, 0.6), 5)
		for k in 6:
			Arte.bola(self, at + Vector2(-34 + k * 13.0, -62 - (k % 2) * 7.0), 8.0, Color(1.0, 0.84, 0.2))
	elif open:
		Gfx.glow(self, at + Vector2(0, -40), 80.0, Color(1.0, 0.85, 0.3, 0.3), 4)


func _draw_log(x: float) -> void:
	var at := Vector2(x, GROUND - 22.0)
	Arte.bola(self, at, 24.0, Color(0.45, 0.28, 0.14))
	Arte.bola(self, at, 17.0, Color(0.75, 0.55, 0.32))
	draw_arc(at, 10.0, 0.0, TAU, 16, Color(0.5, 0.33, 0.18), 2.0)
	var a := x * 0.04
	Arte.linha(self, at, at + Vector2(cos(a), sin(a)) * 16.0, Color(0.5, 0.33, 0.18), 3.0)


func _draw_snake(x: float) -> void:
	var pts := PackedVector2Array()
	for i in 9:
		pts.append(Vector2(x - 32.0 + i * 7.0, GROUND - 8.0 + sin(i * 1.3 + time * 5.0) * 6.0))
	draw_polyline(pts, Color(0.35, 0.65, 0.2), 10.0, true)
	var head := Vector2(x - 32.0, GROUND - 24.0 + sin(time * 4.0) * 3.0)
	Arte.linha(self, pts[0], head, Color(0.35, 0.65, 0.2), 9.0, true)
	Arte.bola(self, head, 9.0, Color(0.42, 0.75, 0.24))
	Arte.bola(self, head + Vector2(-3, -3), 2.0, Color(0.1, 0.1, 0.1))
	if fposmod(time * 2.0, 1.0) > 0.6:
		Arte.linha(self, head + Vector2(-8, 1), head + Vector2(-18, 3), Color(0.9, 0.2, 0.25), 2.0)


func _draw_gator(x: float, open: bool) -> void:
	var y := GROUND + 8.0 + sin(time * 2.0 + x) * 1.5
	var green := Color(0.28, 0.52, 0.22)
	Gfx.panel(self, Rect2(x - GATOR_HALF, y - 8, GATOR_HALF * 2.0, 26), green, 12.0)
	# olhos, na parte de trás
	for k in 2:
		var eye := Vector2(x + 20.0 + k * 20.0, y - 9.0)
		Arte.bola(self, eye, 9.0, green)
		Arte.bola(self, eye, 5.0, Color(1.0, 0.85, 0.2))
		Arte.linha(self, eye + Vector2(0, -4), eye + Vector2(0, 4), Color(0.05, 0.05, 0.05), 2.0)
	if open:
		Arte.poli(self, PackedVector2Array([Vector2(x, y - 4), Vector2(x - 52, y - 46), Vector2(x - 62, y - 34), Vector2(x - 6, y + 6)]), green.lightened(0.1))
		Arte.poli(self, PackedVector2Array([Vector2(x, y + 2), Vector2(x - 58, y + 2), Vector2(x - 6, y - 6)]), Color(0.75, 0.2, 0.25))
		for k in 4:
			var t := Vector2(x - 14.0 - k * 11.0, y - 10.0 - k * 8.0)
			Arte.poli(self, PackedVector2Array([t, t + Vector2(8, 4), t + Vector2(0, 10)]), Color(1, 1, 1))
	else:
		for k in 5:
			Arte.poli(self, PackedVector2Array([Vector2(x - 50 + k * 10, y + 4), Vector2(x - 45 + k * 10, y + 12), Vector2(x - 40 + k * 10, y + 4)]), Color(1, 1, 1))


func _draw_monkey(at: Vector2) -> void:
	Arte.linha(self, at + Vector2(-70, 26), at + Vector2(130, 26), Color(0.4, 0.27, 0.15), 14.0)
	var fur := Color(0.5, 0.32, 0.18)
	draw_arc(at + Vector2(34, 36), 24.0, -0.4, PI * 1.3, 14, fur, 6.0)
	Arte.bola(self, at, 22.0, fur)
	Arte.bola(self, at + Vector2(-6, -28), 18.0, fur)
	Arte.bola(self, at + Vector2(-10, -25), 12.0, Color(0.9, 0.72, 0.52))
	for side: float in [-1.0, 1.0]:
		Arte.bola(self, at + Vector2(-6 + side * 19.0, -32), 7.0, fur)
		Arte.bola(self, at + Vector2(-11 + side * 5.0, -29), 2.5, Color(0.1, 0.07, 0.05))
	var raise := -34.0 if throw_t < 0.35 else -4.0
	Arte.linha(self, at + Vector2(-14, -4), at + Vector2(-34, raise), fur, 8.0, true)


func _draw_tunnel() -> void:
	particulas = "poeira"
	luz_cor = Color(1.0, 0.6, 0.25, 0.08)
	Gfx.vgrad(self, Rect2(0, 0, 1280, 720), Color(0.13, 0.09, 0.08), Color(0.07, 0.05, 0.05))
	Arte.caixa(self, Rect2(0, 370, 1280, TUNNEL - 370), Color(0.19, 0.14, 0.12))
	Arte.caixa(self, Rect2(0, TUNNEL, 1280, 720 - TUNNEL), Color(0.36, 0.25, 0.17))
	Arte.textura(self, Rect2(0, 0, 1280, 720), "pedra", 0.8)
	var pedras := RioArte.rochas()
	for k in 22:
		draw_texture_rect(pedras[k % 3], Rect2(k * 60.0 - 20.0, 322.0 + (k % 3) * 8.0, 78, 62), false, Color(0.42, 0.32, 0.3))
		draw_texture_rect(pedras[(k + 1) % 3], Rect2(k * 60.0 - 34.0, TUNNEL + 8.0 + (k % 4) * 10.0, 80, 58), false, Color(0.55, 0.4, 0.3))
	for x: float in [330.0, 950.0]:
		# tochas na parede
		Arte.linha(self, Vector2(x, 450), Vector2(x, 420), Color(0.45, 0.3, 0.18), 8.0)
		var chama := 1.0 + sin(time * 13.0 + x) * 0.12
		RioArte.brilho(self, Vector2(x, 410), 190.0 * chama, Color(1.0, 0.6, 0.2, 0.32))
		RioArte.brilho(self, Vector2(x, 406), 24.0 * chama, Color(1.0, 0.85, 0.35, 1.0))
	for k in 30:
		var x := fposmod(k * 191.0, 1280.0)
		Arte.poli(self, PackedVector2Array([Vector2(x - 16, 370), Vector2(x + 16, 370), Vector2(x, 390 + k % 5 * 10)]), Color(0.28, 0.2, 0.16))
		Arte.bola(self, Vector2(fposmod(k * 113.0, 1280.0), 90.0 + fposmod(k * 67.0, 250.0)), 6.0 + k % 4 * 3.0, Color(0.2, 0.14, 0.12))
	for x: float in [LADDER_X, LADDER_B]:
		_draw_ladder(x, 350.0, TUNNEL)
		Gfx.glow(self, Vector2(x, 380), 90.0, Color(1.0, 0.9, 0.6, 0.18), 4)
		Gfx.text(self, "↑", Vector2(x, 330 + sin(time * 4.0) * 6.0), 30, Color(1, 0.95, 0.6), HORIZONTAL_ALIGNMENT_CENTER, 6)
	for i in 2:
		var s := _spider_pos(i)
		Arte.linha(self, Vector2(s.x, 370), s, Color(0.85, 0.85, 0.9, 0.6), 2.0)
		for side: float in [-1.0, 1.0]:
			for k in 4:
				Arte.linha(self, s, s + Vector2(side * (20.0 + k % 2 * 6.0), -12.0 + k * 9.0), Color(0.12, 0.08, 0.12), 3.0)
		Arte.bola(self, s, 14.0, Color(0.2, 0.12, 0.22))
		for side: float in [-1.0, 1.0]:
			Arte.bola(self, s + Vector2(side * 5.0, 3.0), 3.0, Color(1.0, 0.3, 0.3))
	for i in _bat_count():
		var b := _bat_pos(i)
		var flap := sin(time * 18.0 + i) * 12.0
		for side: float in [-1.0, 1.0]:
			Arte.poli(self, PackedVector2Array([b, b + Vector2(side * 32.0, -8.0 - flap), b + Vector2(side * 18.0, 4.0)]), Color(0.34, 0.24, 0.45))
		Arte.bola(self, b, 10.0, Color(0.38, 0.27, 0.5))
		for side: float in [-1.0, 1.0]:
			Arte.bola(self, b + Vector2(side * 4.0, -2.0), 2.0, Color(1.0, 0.9, 0.2))


func _draw_ladder(x: float, y0: float, y1: float) -> void:
	for side: float in [-1.0, 1.0]:
		Arte.linha(self, Vector2(x + side * 22.0, y0), Vector2(x + side * 22.0, y1), Color(0.6, 0.42, 0.22), 7.0)
	var y := y0 + 14.0
	while y < y1:
		Arte.linha(self, Vector2(x - 22.0, y), Vector2(x + 22.0, y), Color(0.7, 0.5, 0.28), 5.0)
		y += 24.0


func _draw_girl(at: Vector2) -> void:
	var f := facing
	var skin := Color(0.98, 0.76, 0.58)
	var hair := Color(0.35, 0.18, 0.1)
	var swing := sin(walk_phase) if walking else 0.0
	var air := not on_ground and not hanging
	if on_ground:
		Arte.bola(self, at + Vector2(0, 2), 15.0, Color(0, 0, 0, 0.18))
	# pernas
	for side: float in [-1.0, 1.0]:
		var foot := at + Vector2(side * 6.0 + swing * side * 14.0, -maxf(0.0, swing * side) * 7.0)
		if air:
			foot = at + Vector2(side * 9.0 - f * 4.0, -8.0 - side * 5.0)
		elif hanging:
			foot = at + Vector2(side * 5.0 - f * 6.0, 2.0)
		Arte.linha(self, at + Vector2(side * 5.0, -30), foot, skin, 7.0, true)
		Gfx.panel(self, Rect2(foot.x - 7.0 + f * 2.0, foot.y - 6.0, 14, 9), Color(0.55, 0.3, 0.15), 4.0)
	# mochila atrás, corpo na frente
	Gfx.panel(self, Rect2(at.x - f * 16.0 - 11.0, at.y - 60.0, 22, 28), Color(0.85, 0.3, 0.25), 8.0, 2.0, Color(0.5, 0.15, 0.12))
	Gfx.panel(self, Rect2(at.x - 12.0, at.y - 62.0, 24, 36), Color(0.98, 0.82, 0.25), 8.0)
	Arte.caixa(self, Rect2(at.x - 12.0, at.y - 36.0, 24, 10), Color(0.25, 0.45, 0.75))
	# braços
	if hanging:
		Arte.linha(self, at + Vector2(-6, -56), at + Vector2(0, -HANG - 6.0), skin, 6.0, true)
		Arte.linha(self, at + Vector2(6, -56), at + Vector2(0, -HANG), skin, 6.0, true)
	else:
		for side: float in [-1.0, 1.0]:
			var hand := at + Vector2(side * 16.0 - swing * side * 8.0, -40.0)
			if air:
				hand = at + Vector2(side * 22.0, -66.0)
			Arte.linha(self, at + Vector2(side * 9.0, -54), hand, skin, 6.0, true)
	var head := at + Vector2(f * 2.0, -76)
	Arte.bola(self, head + Vector2(-f * 15.0, 2.0 + swing * 2.0), 8.0, hair)
	Arte.bola(self, head, 15.0, skin)
	Arte.bola(self, head + Vector2(-f * 3.0, -6), 13.0, hair)
	Arte.bola(self, head + Vector2(f * 3.0, 1), 12.0, skin)
	Arte.bola(self, head + Vector2(f * 8.0, -1), 2.2, Color(0.15, 0.1, 0.08))
	draw_arc(head + Vector2(f * 7.0, 5), 3.5, 0.3, PI - 0.3, 6, Color(0.65, 0.2, 0.2), 1.6)
	Arte.bola(self, head + Vector2(-f * 9.0, -3), 4.0, Color(0.95, 0.35, 0.55))


func _draw_status() -> void:
	for i in 3:
		var col := Color(1.0, 0.35, 0.5) if i < lives else Color(1, 1, 1, 0.25)
		Gfx.heart(self, Vector2(250 + i * 34.0, 32), 26.0, col)
	Gfx.text(self, "Trecho %d de %d" % [screen + 1, screens.size()], Vector2(640, 706), 22, Color(1, 1, 1, 0.85), HORIZONTAL_ALIGNMENT_CENTER, 6)
