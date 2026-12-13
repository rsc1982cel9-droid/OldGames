extends Minigame
## Pegue seu Bebê — inspirado em Keystone Kapers.
## Uma mãe corre por um shopping enorme (5 telas de largura, 3 andares) atrás do bebê fujão.
## Escadas rolantes nas pontas, elevador no centro, e muitos obstáculos pelo caminho.

const WORLD_W := 6400.0
const CENTER_X := 3200.0
const FLOORS: Array[float] = [640.0, 450.0, 260.0]  # y dos pés em cada andar
const WALL_H := 170.0
const X_MIN := 50.0
const X_MAX := WORLD_W - 50.0
const ESC_TIME := 0.8
const LIFT_TIME := 0.7
const MOTHER_SPEED := 270.0
const GRAVITY := 1500.0
const JUMP_SPEED := 540.0
const FLEE_RANGE := 650.0

const SHOPS: Array = [
	["MODA", "BRINQUEDOS", "CAFÉ", "LIVROS", "SORVETES", "SAPATOS", "ÓTICA", "PERFUMES", "PET SHOP", "RELÓGIOS"],
	["TÊNIS", "JOIAS", "PIZZA", "GAMES", "FLORES", "CELULARES", "ESPORTES", "CHOCOLATE", "PAPELARIA", "BIJU"],
	["CINEMA", "BANCA", "SPA", "LOJA BEBÊ", "DOCES", "BARBEARIA", "LANCHES", "MÚSICA", "ARTE", "YOGURT"],
]
const SHOP_COLORS: Array[Color] = [
	Color(0.95, 0.4, 0.5), Color(0.35, 0.7, 0.95), Color(0.98, 0.7, 0.25),
	Color(0.45, 0.8, 0.5), Color(0.7, 0.5, 0.9),
]
# [largura, altura] dos obstáculos fixos: banco, planta, placa, lixeira
const STATIC_SIZES: Array[Vector2] = [Vector2(90, 32), Vector2(44, 52), Vector2(36, 40), Vector2(36, 44)]


class Runner:
	var x: float = 100.0
	var y: float = 640.0
	var floor_i: int = 0
	var facing: float = 1.0
	var moving: bool = false
	var anim: float = 0.0
	var riding: bool = false
	var ride_t: float = 0.0
	var ride_dur: float = 0.8
	var ride_from: Vector2 = Vector2.ZERO
	var ride_to: Vector2 = Vector2.ZERO
	var ride_floor: int = 0


var stairs: Array[Dictionary] = []

var level: int = 1
var time_left: float = 130.0
var level_total: float = 130.0
var baby_speed: float = 195.0
var caught_t: float = 0.0
var cam: float = 0.0
var fundos: Array[SubViewport] = []

var m: Runner = Runner.new()
var m_jh: float = 0.0
var m_jv: float = 0.0
var m_stun: float = 0.0
var m_inv: float = 0.0
var m_boost: float = 0.0

var b: Runner = Runner.new()
var b_pause: float = 0.0
var b_cool: float = 0.0
var b_wander: float = 1.0
var b_goal_x: float = -1.0
var b_goal_stair: int = -1
var b_dash: float = 0.0
var b_dash_cd: float = 0.0
var b_dash_dir: float = 1.0

var statics: Array[Dictionary] = []
var carts: Array[Dictionary] = []
var balls: Array[Dictionary] = []
var items: Array[Dictionary] = []
var cart_t: float = 2.0
var ball_t: float = 4.0
var item_t: float = 4.0
var lift_y: float = 640.0


func configure() -> void:
	luz_cor = Color(1.0, 0.9, 0.75, 0.08)
	particulas = ""
	vinheta = 0.36
	game_id = "bebe"
	accent = Color(1.0, 0.45, 0.55)
	touch_actions = ["left", "right", "up", "down", "action"]
	touch_labels = {"action": "PULAR"}


func setup() -> void:
	_assar_shopping()
	_build_stairs()
	start_level()


func _add_pair(f: int, to: int, x: float, to_x: float, kind: String) -> void:
	stairs.append({"floor": f, "x": x, "dir": 1, "to_floor": to, "to_x": to_x, "kind": kind})
	stairs.append({"floor": to, "x": to_x, "dir": -1, "to_floor": f, "to_x": x, "kind": kind})


func _build_stairs() -> void:
	stairs.clear()
	# Escadas rolantes em cada ponta, encadeadas em zigue-zague.
	_add_pair(0, 1, 200.0, 380.0, "esc")
	_add_pair(1, 2, 380.0, 560.0, "esc")
	_add_pair(0, 1, WORLD_W - 200.0, WORLD_W - 380.0, "esc")
	_add_pair(1, 2, WORLD_W - 380.0, WORLD_W - 560.0, "esc")
	# Elevador no centro.
	_add_pair(0, 1, CENTER_X, CENTER_X, "lift")
	_add_pair(1, 2, CENTER_X, CENTER_X, "lift")


func level_time() -> float:
	return maxf(75.0, 130.0 - 8.0 * (level - 1))


func start_level() -> void:
	level_total = level_time()
	time_left = level_total
	baby_speed = minf(235.0, 195.0 + 10.0 * (level - 1))
	caught_t = 0.0
	m = Runner.new()
	m.floor_i = 0
	m.x = CENTER_X
	m.y = FLOORS[0]
	m_jh = 0.0
	m_jv = 0.0
	m_stun = 0.0
	m_inv = 0.0
	m_boost = 0.0
	b = Runner.new()
	b.floor_i = randi() % 3
	b.x = CENTER_X + (1.0 if randf() < 0.5 else -1.0) * randf_range(1500.0, 2800.0)
	b.y = FLOORS[b.floor_i]
	b.facing = -1.0
	b_pause = 0.6
	b_cool = 0.0
	b_goal_x = -1.0
	b_goal_stair = -1
	b_dash = 0.0
	b_dash_cd = 0.0
	carts.clear()
	balls.clear()
	items.clear()
	cart_t = 2.5
	ball_t = 5.0
	item_t = 4.0
	lift_y = FLOORS[0]
	_build_statics()
	_build_items()
	cam = clampf(m.x - 640.0, 0.0, WORLD_W - 1280.0)
	position.x = -cam
	popup("Fase %d" % level, Vector2(cam + 640.0, 330.0), Color(1, 0.95, 0.7))
	popup("Ache o bebê!", Vector2(cam + 640.0, 372.0), Color(1, 0.8, 0.9))


func _build_statics() -> void:
	statics.clear()
	var count := 8 + 2 * level
	for f in 3:
		var xs: Array[float] = []
		for i in count:
			for attempt in 25:
				var x := randf_range(450.0, WORLD_W - 450.0)
				var ok := true
				for s in stairs:
					if int(s["floor"]) == f and absf(x - float(s["x"])) < 130.0:
						ok = false
				for ox in xs:
					if absf(x - ox) < 260.0:
						ok = false
				if f == 0 and absf(x - m.x) < 200.0:
					ok = false
				if ok:
					xs.append(x)
					statics.append({"x": x, "floor": f, "kind": randi() % 4})
					break


func _build_items() -> void:
	for i in 18:
		items.append({
			"x": randf_range(200.0, WORLD_W - 200.0),
			"floor": randi() % 3,
			"kind": "coffee" if i % 6 == 5 else "bag",
			"life": 99999.0,
		})


# --------------------------------------------------------------------- lógica

func tick(delta: float) -> void:
	if caught_t > 0.0:
		caught_t -= delta
		if caught_t <= 0.0:
			level += 1
			start_level()
		return
	time_left -= delta
	if time_left <= 0.0:
		end_game("O BEBÊ ESCAPOU!", "Você chegou até a fase %d" % level)
		return
	_update_mother(delta)
	_update_baby(delta)
	_update_obstacles(delta)
	_check_catch()
	var target := clampf(m.x - 640.0 + m.facing * 90.0, 0.0, WORLD_W - 1280.0)
	cam = lerpf(cam, target, 1.0 - exp(-6.0 * delta))
	position.x = -roundf(cam)
	info_text = "Fase %d     Tempo %d" % [level, ceili(time_left)]


func _begin_ride(r: Runner, s: Dictionary) -> void:
	var f: int = s["floor"]
	var tf: int = s["to_floor"]
	r.riding = true
	r.ride_t = 0.0
	r.ride_dur = LIFT_TIME if str(s["kind"]) == "lift" else ESC_TIME
	r.ride_from = Vector2(float(s["x"]), FLOORS[f])
	r.ride_to = Vector2(float(s["to_x"]), FLOORS[tf])
	r.ride_floor = tf
	r.x = r.ride_from.x
	var dx := signf(r.ride_to.x - r.ride_from.x)
	if dx != 0.0:
		r.facing = dx


func _update_ride(r: Runner, delta: float) -> void:
	r.moving = false
	r.ride_t += delta
	var k := minf(r.ride_t / r.ride_dur, 1.0)
	var p := r.ride_from.lerp(r.ride_to, k)
	r.x = p.x
	r.y = p.y
	if k >= 1.0:
		r.riding = false
		r.floor_i = r.ride_floor
		r.y = FLOORS[r.floor_i]


func _update_mother(delta: float) -> void:
	m_inv = maxf(0.0, m_inv - delta)
	m_boost = maxf(0.0, m_boost - delta)
	if m.riding:
		_update_ride(m, delta)
		return
	if m_jh > 0.0 or m_jv > 0.0:
		m_jv -= GRAVITY * delta
		m_jh += m_jv * delta
		if m_jh <= 0.0:
			m_jh = 0.0
			m_jv = 0.0
			Game.sfx("land")
	if m_stun > 0.0:
		m_stun -= delta
		m.moving = false
		return
	if Input.is_action_just_pressed("action") and m_jh == 0.0:
		m_jv = JUMP_SPEED
		Game.sfx("jump")
	var dir := Input.get_axis("left", "right")
	var speed := MOTHER_SPEED * (1.4 if m_boost > 0.0 else 1.0)
	var old_x := m.x
	m.x = clampf(m.x + dir * speed * delta, X_MIN, X_MAX)
	m.moving = dir != 0.0
	if dir != 0.0:
		m.facing = signf(dir)
		var old_anim := m.anim
		m.anim += delta * (1.4 if m_boost > 0.0 else 1.0)
		# um passo a cada vez que um pé toca o chão (meia volta do balanço das pernas)
		if m_jh == 0.0 and m.x != old_x and _step_count(m.anim) != _step_count(old_anim):
			Game.sfx("footstep")
	if m_jh == 0.0:
		for s in stairs:
			if int(s["floor"]) != m.floor_i or absf(m.x - float(s["x"])) > 34.0:
				continue
			var wants_up: bool = int(s["dir"]) == 1 and Input.is_action_pressed("up")
			var wants_down: bool = int(s["dir"]) == -1 and Input.is_action_pressed("down")
			if wants_up or wants_down:
				_begin_ride(m, s)
				if str(s["kind"]) == "lift":
					lift_y = FLOORS[m.ride_floor]
				Game.sfx("step")
				break


## Quantos pés já tocaram o chão no ciclo da animação (as pernas usam sin(anim * 14)).
func _step_count(anim: float) -> int:
	return int(floor(anim * 14.0 / PI))


func _stairs_on(floor_i: int) -> Array[int]:
	var out: Array[int] = []
	for i in stairs.size():
		if int(stairs[i]["floor"]) == floor_i:
			out.append(i)
	return out


func _update_baby(delta: float) -> void:
	b_cool = maxf(0.0, b_cool - delta)
	if b.riding:
		_update_ride(b, delta)
		if not b.riding:
			b_cool = 1.0
			b_wander = signf(m.x - b.x) * -1.0
			if b_wander == 0.0:
				b_wander = 1.0
			b_goal_x = -1.0
			b_goal_stair = -1
		return
	if b_pause > 0.0:
		b_pause -= delta
		b.moving = false
		return
	var dir := 0.0
	var ride_idx := -1
	var near := m.floor_i == b.floor_i and not m.riding and absf(m.x - b.x) < FLEE_RANGE
	b_dash_cd = maxf(0.0, b_dash_cd - delta)
	if b_dash > 0.0:
		b_dash -= delta
		dir = b_dash_dir
	elif b_cool > 0.0:
		dir = b_wander
	elif near:
		b_goal_x = -1.0
		var away := signf(b.x - m.x)
		if away == 0.0:
			away = 1.0
		var best := -1
		var best_d := 1.0e9
		for i in _stairs_on(b.floor_i):
			var sx: float = stairs[i]["x"]
			var d := absf(sx - b.x)
			var on_away_side := signf(sx - b.x) == away or d < 6.0
			if on_away_side and d < best_d:
				best = i
				best_d = d
		if best >= 0:
			var tx: float = stairs[best]["x"]
			if absf(tx - b.x) < 8.0:
				ride_idx = best
			else:
				dir = signf(tx - b.x)
		else:
			dir = away
			# encurralado na parede: pique para o outro lado, escapando pela mãe
			var cornered := (b.x <= X_MIN + 6.0 and away < 0.0) or (b.x >= X_MAX - 6.0 and away > 0.0)
			if cornered and b_dash_cd <= 0.0 and absf(m.x - b.x) < 320.0:
				b_dash = 0.75
				b_dash_cd = 2.5
				b_dash_dir = -away
				dir = b_dash_dir
				popup("Escapou!", Vector2(b.x, b.y - 90.0), Color(0.6, 0.85, 1.0))
	else:
		# No mesmo andar que a mãe (mesmo longe), o bebê nunca vai na direção dela.
		var same_floor := m.floor_i == b.floor_i and not m.riding
		var away2 := signf(b.x - m.x)
		if away2 == 0.0:
			away2 = 1.0
		if b_goal_x >= 0.0 and same_floor and signf(b_goal_x - b.x) == -away2:
			b_goal_x = -1.0
			b_goal_stair = -1
		if b_goal_x < 0.0:
			var opts: Array[int] = []
			for i in _stairs_on(b.floor_i):
				var sx2: float = stairs[i]["x"]
				if not same_floor or signf(sx2 - b.x) == away2 or absf(sx2 - b.x) < 6.0:
					opts.append(i)
			if not opts.is_empty() and randf() < 0.45:
				b_goal_stair = opts[randi() % opts.size()]
				b_goal_x = stairs[b_goal_stair]["x"]
			else:
				b_goal_stair = -1
				var span := randf_range(100.0, 700.0)
				if same_floor:
					b_goal_x = clampf(b.x + away2 * span, X_MIN, X_MAX)
				else:
					b_goal_x = clampf(b.x + randf_range(-700.0, 700.0), X_MIN, X_MAX)
		var dx := b_goal_x - b.x
		if absf(dx) < 8.0:
			if b_goal_stair >= 0:
				ride_idx = b_goal_stair
			else:
				b_pause = randf_range(0.5, 1.4)
			b_goal_x = -1.0
			b_goal_stair = -1
		else:
			dir = signf(dx)
	if ride_idx >= 0:
		_begin_ride(b, stairs[ride_idx])
		return
	if dir != 0.0:
		b.facing = dir
	var nx := clampf(b.x + dir * baby_speed * (1.8 if b_dash > 0.0 else 1.0) * delta, X_MIN, X_MAX)
	b.moving = absf(nx - b.x) > 0.01
	b.x = nx
	if b.moving:
		b.anim += delta


func _check_catch() -> void:
	if m.riding or b.riding or m.floor_i != b.floor_i or b_dash > 0.0:
		return
	if absf(m.x - b.x) < 36.0 and m_jh < 45.0:
		var bonus := 500 + ceili(time_left) * 10
		add_score(bonus)
		caught_t = 1.5
		var p := Vector2(b.x, b.y - 70.0)
		popup("Peguei! +%d" % bonus, p + Vector2(0, -30), Color(1, 0.9, 0.4))
		burst(p, Color(1.0, 0.45, 0.6), 22, 260.0, 200.0)
		burst(p, Color(1.0, 0.9, 0.4), 14, 200.0, 200.0)
		Game.sfx("win")


func _update_obstacles(delta: float) -> void:
	cart_t -= delta
	if cart_t <= 0.0:
		cart_t = maxf(1.2, 3.0 - 0.25 * level)
		var d := 1.0 if randf() < 0.5 else -1.0
		carts.append({
			"x": cam - 60.0 if d > 0.0 else cam + 1340.0,
			"floor": randi() % 3,
			"dir": d,
			"spd": 130.0 + 12.0 * level,
		})
	if level >= 2:
		ball_t -= delta
		if ball_t <= 0.0:
			ball_t = maxf(1.8, 4.5 - 0.4 * level)
			var d2 := 1.0 if randf() < 0.5 else -1.0
			balls.append({
				"x": cam - 40.0 if d2 > 0.0 else cam + 1320.0,
				"floor": randi() % 3,
				"dir": d2,
				"h": 0.0,
				"v": 420.0,
			})
	item_t -= delta
	if item_t <= 0.0:
		item_t = 5.0
		if items.size() < 30:
			items.append({
				"x": cam + randf_range(100.0, 1180.0),
				"floor": randi() % 3,
				"kind": "coffee" if randf() < 0.15 else "bag",
				"life": 14.0,
			})
	for st in statics:
		var size := STATIC_SIZES[int(st["kind"])]
		if _touches_floor_hit(int(st["floor"]), float(st["x"]), size.x * 0.5 + 12.0, 0.0, size.y):
			_hit_mother()
	for i in range(carts.size() - 1, -1, -1):
		var c := carts[i]
		c["x"] = float(c["x"]) + float(c["dir"]) * float(c["spd"]) * delta
		if float(c["x"]) < cam - 200.0 or float(c["x"]) > cam + 1500.0:
			carts.remove_at(i)
			continue
		if _touches_floor_hit(int(c["floor"]), float(c["x"]), 42.0, 0.0, 36.0):
			_hit_mother()
	for i in range(balls.size() - 1, -1, -1):
		var bl := balls[i]
		bl["x"] = float(bl["x"]) + float(bl["dir"]) * 130.0 * delta
		bl["v"] = float(bl["v"]) - 1100.0 * delta
		bl["h"] = float(bl["h"]) + float(bl["v"]) * delta
		if float(bl["h"]) <= 0.0:
			bl["h"] = 0.0
			bl["v"] = 420.0
		if float(bl["x"]) < cam - 200.0 or float(bl["x"]) > cam + 1500.0:
			balls.remove_at(i)
			continue
		var h := float(bl["h"])
		if _touches_floor_hit(int(bl["floor"]), float(bl["x"]), 30.0, h, h + 32.0):
			_hit_mother()
	for i in range(items.size() - 1, -1, -1):
		var it := items[i]
		it["life"] = float(it["life"]) - delta
		if float(it["life"]) <= 0.0:
			items.remove_at(i)
			continue
		if m.riding or int(it["floor"]) != m.floor_i or m_jh > 50.0:
			continue
		if absf(float(it["x"]) - m.x) < 34.0:
			var pos := Vector2(float(it["x"]), FLOORS[m.floor_i] - 50.0)
			if str(it["kind"]) == "coffee":
				m_boost = 6.0
				popup("Turbo!", pos, Color(0.6, 1.0, 0.85))
				burst(pos, Color(0.6, 1.0, 0.85), 12, 180.0, 100.0)
			else:
				add_score(50)
				popup("+50", pos, Color(1, 0.8, 0.9))
				burst(pos, Color(1.0, 0.6, 0.8), 10, 160.0, 150.0)
			Game.sfx("coin")
			items.remove_at(i)


## A mãe está no mesmo andar e o obstáculo ocupa a faixa vertical [lo, hi] acima do chão?
func _touches_floor_hit(f: int, x: float, half_w: float, lo: float, hi: float) -> bool:
	if m.riding or f != m.floor_i or m_inv > 0.0:
		return false
	if absf(x - m.x) > half_w:
		return false
	return lo < m_jh + 70.0 and hi > m_jh


func _hit_mother() -> void:
	m_stun = 0.9
	m_inv = 2.0
	Game.sfx("hit")
	var p := Vector2(m.x, m.y - m_jh - 80.0)
	popup("Ai!", p, Color(1, 0.6, 0.5))
	burst(p, Color(1.0, 0.9, 0.3), 12, 200.0, 300.0)


# ------------------------------------------------------------------- desenho

func _in_view(x: float, margin: float = 120.0) -> bool:
	return x > cam - margin and x < cam + 1280.0 + margin


func _draw() -> void:
	for metade in fundos.size():
		draw_texture(fundos[metade].get_texture(), Vector2(metade * WORLD_W * 0.5, 0), Color(0.72, 0.68, 0.82))
	_draw_elevator()
	for s in stairs:
		if int(s["dir"]) == 1 and str(s["kind"]) == "esc":
			if _in_view(float(s["x"]), 260.0) or _in_view(float(s["to_x"]), 260.0):
				_draw_escalator(s)
	for st in statics:
		if _in_view(float(st["x"])):
			_draw_static(st)
	for it in items:
		if _in_view(float(it["x"])):
			_draw_item(it)
	for c in carts:
		_draw_cart(c)
	for bl in balls:
		_draw_ball(bl)
	_draw_hints()
	_draw_characters()
	_draw_offscreen_arrow()
	_draw_time_bar()
	_draw_minimap()


## Paredes, vitrines e piso são pintados uma vez só, em duas metades do shopping.
func _assar_shopping() -> void:
	for metade in 2:
		var vp := Arte.assar(self, _pintar_shopping, Vector2i(int(WORLD_W * 0.5), 720))
		(vp.get_child(0) as Node2D).position.x = -metade * WORLD_W * 0.5
		fundos.append(vp)


func _pintar_shopping(ci: CanvasItem) -> void:
	Gfx.vgrad(ci, Rect2(0, 0, WORLD_W, 720), Color(0.34, 0.24, 0.45), Color(0.58, 0.40, 0.55))
	Arte.textura(ci, Rect2(0, 0, WORLD_W, 720), "pedra", 0.12)
	for i in 3:
		_draw_floor_wall(ci, i)


func _draw_floor_wall(ci: CanvasItem, i: int) -> void:
	var fy: float = FLOORS[i]
	var top := fy - WALL_H
	Arte.caixa(ci, Rect2(0, top, WORLD_W, 14), Color(0.55, 0.42, 0.5))
	for k in int(WORLD_W / 160.0):
		Gfx.panel(ci, Rect2(80 + k * 160, top + 14, 70, 7), Color(1, 0.98, 0.8), 3.0)
	# luminárias
	for k in int(WORLD_W / 320.0):
		var lx := 160.0 + k * 320.0
		RioArte.brilho(ci, Vector2(lx, top + 20), 18.0, Color(1.0, 0.92, 0.6, 0.6))
	var names: Array = SHOPS[i]
	for k in int(WORLD_W / 250.0):
		var x := 30.0 + k * 250.0
		if x > WORLD_W - 250.0:
			break
		if absf(x + 110.0 - CENTER_X) < 150.0:
			continue
		var col := SHOP_COLORS[(k + i * 2) % SHOP_COLORS.size()]
		Gfx.panel(ci, Rect2(x, top + 44, 220, 100), Color(0.62, 0.85, 0.95), 8.0, 3.0, col.darkened(0.2), 6.0)
		# vitrine acesa, com reflexo no vidro
		RioArte.brilho(ci, Vector2(x + 110, top + 96), 104.0, Color(1.0, 0.9, 0.6, 0.25))
		Gfx.vgrad(ci, Rect2(x + 6, top + 50, 208, 40), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0.0))
		# prateleiras discretas: nada na vitrine pode parecer obstáculo
		for j in 2:
			ci.draw_rect(Rect2(x + 18, top + 88 + j * 34.0, 184, 3), Color(col.r, col.g, col.b, 0.3))
		for j in 8:
			var sc := col if j % 2 == 0 else Color(1, 1, 1)
			Arte.caixa(ci, Rect2(x - 6 + j * 29.0, top + 24, 29, 22), sc)
		Gfx.text(ci, str(names[(k * 3 + i) % names.size()]), Vector2(x + 110, top + 41), 15, Color(0.15, 0.1, 0.2), HORIZONTAL_ALIGNMENT_CENTER, 3, Color(1, 1, 1, 0.8))
	# piso
	if i == 0:
		Gfx.vgrad(ci, Rect2(0, fy, WORLD_W, 720 - fy), Color(0.62, 0.45, 0.5), Color(0.32, 0.22, 0.3))
	else:
		Arte.caixa(ci, Rect2(0, fy, WORLD_W, 26), Color(0.5, 0.36, 0.44))
	Arte.caixa(ci, Rect2(0, fy, WORLD_W, 6), Color(0.88, 0.72, 0.68))
	for k in int(WORLD_W / 50.0):
		Arte.linha(ci, Vector2(k * 50.0 + 20.0, fy + 6), Vector2(k * 50.0, fy + 26 if i > 0 else fy + 40), Color(0, 0, 0, 0.1), 2.0)
	# piso de mármore encerado
	Arte.textura(ci, Rect2(0, fy + 6, WORLD_W, 720 - fy - 6 if i == 0 else 20), "pedra", 0.3, Vector2(0, fy))
	for k in int(WORLD_W / 320.0):
		RioArte.brilho(ci, Vector2(160.0 + k * 320.0, fy + 18), 70.0, Color(1, 0.92, 0.75, 0.3))
	# paredes das pontas
	Arte.caixa(ci, Rect2(0, top, 40, WALL_H), Color(0.4, 0.3, 0.4))
	Arte.caixa(ci, Rect2(WORLD_W - 40.0, top, 40, WALL_H), Color(0.4, 0.3, 0.4))


func _draw_elevator() -> void:
	if not _in_view(CENTER_X, 200.0):
		return
	var top := FLOORS[2] - WALL_H + 14.0
	var h := FLOORS[0] - top
	Gfx.panel(self, Rect2(CENTER_X - 50, top, 100, h), Color(0.75, 0.9, 1.0, 0.25), 6.0, 4.0, Color(0.35, 0.38, 0.5), 10.0)
	Arte.linha(self, Vector2(CENTER_X, top), Vector2(CENTER_X, FLOORS[0]), Color(0.35, 0.38, 0.5, 0.5), 2.0)
	for f in 3:
		Gfx.panel(self, Rect2(CENTER_X - 50, FLOORS[f] - 6, 100, 10), Color(0.35, 0.38, 0.5), 2.0)
		Gfx.text(self, "ELEVADOR", Vector2(CENTER_X, FLOORS[f] - WALL_H + 36.0), 14, Color(1, 1, 1, 0.9), HORIZONTAL_ALIGNMENT_CENTER, 3)
	var cy := lift_y
	if m.riding and m.ride_from.x == CENTER_X and m.ride_to.x == CENTER_X:
		cy = lerpf(m.ride_from.y, m.ride_to.y, minf(m.ride_t / m.ride_dur, 1.0))
	Gfx.panel(self, Rect2(CENTER_X - 38, cy - 130, 76, 130), Color(0.85, 0.9, 0.98, 0.9), 6.0, 3.0, Color(0.5, 0.55, 0.7), 8.0)
	Gfx.vgrad(self, Rect2(CENTER_X - 32, cy - 124, 64, 50), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0.0))
	Arte.bola(self, Vector2(CENTER_X, cy - 142), 5.0, Color(1.0, 0.8, 0.3))


func _draw_escalator(s: Dictionary) -> void:
	var a := Vector2(float(s["x"]), FLOORS[int(s["floor"])])
	var bb := Vector2(float(s["to_x"]), FLOORS[int(s["to_floor"])])
	Arte.poli(self, PackedVector2Array([a, bb, bb + Vector2(0, 26), a + Vector2(0, 26)]), Color(0.3, 0.32, 0.42))
	var rail := Vector2(0, -78)
	Arte.poli(self, PackedVector2Array([a + rail, bb + rail, bb, a]), Color(0.75, 0.9, 1.0, 0.22))
	Arte.linha(self, a + rail, bb + rail, Color(0.2, 0.22, 0.3), 5.0, true)
	Arte.linha(self, a + rail, bb + rail + Vector2(0, -1), Color(0.8, 0.85, 1.0, 0.7), 2.0, true)
	for k in 9:
		var t := fmod(k / 9.0 + time * 0.25, 1.0)
		var p := a.lerp(bb, t)
		Arte.linha(self, p, p + Vector2(0, 11), Color(0.85, 0.88, 1.0, 0.8), 3.0)
	Arte.linha(self, a, bb, Color(1, 1, 1, 0.8), 2.0)
	Gfx.glow(self, a + Vector2(0, -6), 34.0, Color(1.0, 0.9, 0.5, 0.35), 4)


## Triângulo vermelho de perigo, pulsando acima dos obstáculos.
func _warn(x: float, y: float) -> void:
	var yy := y + sin(time * 7.0 + x) * 3.0
	var pulse := 0.9 + 0.1 * sin(time * 9.0)
	Gfx.glow(self, Vector2(x, yy), 30.0, Color(1.0, 0.1, 0.15, 0.35), 4)
	Arte.poli(self, 
		PackedVector2Array([Vector2(x - 14 * pulse, yy + 11), Vector2(x + 14 * pulse, yy + 11), Vector2(x, yy - 15 * pulse)]),
		Color(0.92, 0.12, 0.2)
	)
	draw_polyline(
		PackedVector2Array([Vector2(x - 14 * pulse, yy + 11), Vector2(x + 14 * pulse, yy + 11), Vector2(x, yy - 15 * pulse), Vector2(x - 14 * pulse, yy + 11)]),
		Color.WHITE, 2.0
	)
	Gfx.text(self, "!", Vector2(x, yy + 8), 16, Color.WHITE)


## Fita de perigo (listras vermelhas e brancas) no chão, sob o obstáculo.
func _hazard_tape(x: float, fy: float, w: float) -> void:
	var x0 := x - w * 0.5
	Arte.caixa(self, Rect2(x0, fy - 4, w, 6), Color(0.92, 0.12, 0.2))
	var n := int(w / 12.0)
	for k in n:
		if k % 2 == 0:
			Arte.caixa(self, Rect2(x0 + k * 12.0, fy - 4, 7, 6), Color(1, 1, 1, 0.9))


func _draw_static(st: Dictionary) -> void:
	var fy: float = FLOORS[int(st["floor"])]
	var x := float(st["x"])
	var size := STATIC_SIZES[int(st["kind"])]
	Arte.bola(self, Vector2(x, fy + 2.0), 22.0, Color(0, 0, 0, 0.1))
	Gfx.glow(self, Vector2(x, fy - size.y * 0.5), size.x * 0.9, Color(1.0, 0.1, 0.15, 0.22), 4)
	_hazard_tape(x, fy, size.x + 30.0)
	_warn(x, fy - size.y - 30.0)
	match int(st["kind"]):
		0:  # banco
			Gfx.panel(self, Rect2(x - 45, fy - 32, 90, 12), Color(0.55, 0.36, 0.22), 4.0)
			Gfx.panel(self, Rect2(x - 45, fy - 22, 90, 10), Color(0.7, 0.48, 0.3), 4.0)
			Arte.caixa(self, Rect2(x - 40, fy - 14, 8, 14), Color(0.3, 0.3, 0.38))
			Arte.caixa(self, Rect2(x + 32, fy - 14, 8, 14), Color(0.3, 0.3, 0.38))
		1:  # planta
			Gfx.panel(self, Rect2(x - 16, fy - 20, 32, 20), Color(0.8, 0.45, 0.3), 5.0)
			for k in 5:
				var a := -PI / 2.0 + (k - 2) * 0.5
				Arte.bola(self, Vector2(x, fy - 24) + Vector2(cos(a), sin(a)) * 18.0, 11.0, Color(0.3, 0.7, 0.35))
			Arte.bola(self, Vector2(x, fy - 34), 12.0, Color(0.4, 0.8, 0.4))
		2:  # placa de piso molhado
			Arte.poli(self, PackedVector2Array([Vector2(x - 18, fy), Vector2(x + 18, fy), Vector2(x + 8, fy - 40), Vector2(x - 8, fy - 40)]), Color(1.0, 0.85, 0.2))
			Arte.linha(self, Vector2(x - 8, fy - 22), Vector2(x + 8, fy - 22), Color(0.2, 0.15, 0.1), 3.0)
		_:  # lixeira
			Gfx.panel(self, Rect2(x - 17, fy - 44, 34, 44), Color(0.4, 0.6, 0.5), 6.0, 2.0, Color(0.25, 0.4, 0.33))
			Arte.caixa(self, Rect2(x - 20, fy - 48, 40, 6), Color(0.3, 0.48, 0.4))


func _draw_item(it: Dictionary) -> void:
	var f: int = it["floor"]
	var bob := sin(time * 4.0 + float(it["x"])) * 4.0
	var p := Vector2(float(it["x"]), FLOORS[f] - 22.0 + bob)
	if float(it["life"]) < 3.0 and fmod(time * 8.0, 2.0) < 1.0:
		return
	var coffee := str(it["kind"]) == "coffee"
	var halo := Color(0.3, 0.9, 1.0) if coffee else Color(1.0, 0.85, 0.2)
	# halo dourado/azul com raios girando: tudo que brilha é prêmio
	Gfx.glow(self, p + Vector2(0, -8), 44.0, Color(halo.r, halo.g, halo.b, 0.5), 5)
	for k in 8:
		var a := time * 1.5 + k * TAU / 8.0
		Arte.linha(self, p + Vector2(0, -8) + Vector2(cos(a), sin(a)) * 26.0, p + Vector2(0, -8) + Vector2(cos(a), sin(a)) * 36.0, Color(halo.r, halo.g, halo.b, 0.8), 3.0, true)
	if coffee:
		Gfx.panel(self, Rect2(p.x - 11, p.y - 16, 22, 26), Color(1, 1, 1), 5.0, 3.0, Color(0.15, 0.7, 0.9))
		Arte.caixa(self, Rect2(p.x - 11, p.y - 6, 22, 9), Color(0.15, 0.7, 0.9))
		Gfx.text(self, "TURBO", p + Vector2(0, -34), 13, Color(0.1, 0.5, 0.7), HORIZONTAL_ALIGNMENT_CENTER, 3, Color(1, 1, 1, 0.9))
	else:
		draw_arc(p + Vector2(0, -12), 8.0, PI, TAU, 8, Color(0.8, 0.55, 0.0), 3.0)
		Gfx.panel(self, Rect2(p.x - 14, p.y - 12, 28, 30), Color(1.0, 0.85, 0.2), 4.0, 3.0, Color(0.85, 0.55, 0.05))
		Gfx.text(self, "$", p + Vector2(0, 11), 20, Color(0.7, 0.4, 0.0))
	# brilhinhos
	for k in 3:
		var sp := p + Vector2(cos(time * 2.0 + k * 2.1) * 22.0, -8.0 + sin(time * 2.6 + k * 1.7) * 18.0)
		var sz := 3.0 + sin(time * 6.0 + k) * 1.5
		Arte.linha(self, sp + Vector2(-sz, 0), sp + Vector2(sz, 0), Color.WHITE, 2.0)
		Arte.linha(self, sp + Vector2(0, -sz), sp + Vector2(0, sz), Color.WHITE, 2.0)


func _draw_cart(c: Dictionary) -> void:
	var fy: float = FLOORS[int(c["floor"])]
	var x := float(c["x"])
	var d := float(c["dir"])
	Gfx.glow(self, Vector2(x, fy - 30.0), 60.0, Color(1.0, 0.1, 0.15, 0.25), 4)
	_warn(x, fy - 92.0)
	Arte.bola(self, Vector2(x, fy), 30.0, Color(0, 0, 0, 0.1))
	Gfx.panel(self, Rect2(x - 32, fy - 48, 64, 26), Color(0.78, 0.8, 0.88), 5.0, 2.0, Color(0.45, 0.48, 0.6))
	for k in 5:
		Arte.linha(self, Vector2(x - 26 + k * 13, fy - 46), Vector2(x - 26 + k * 13, fy - 24), Color(0.5, 0.52, 0.65), 1.5)
	Arte.linha(self, Vector2(x - d * 32, fy - 48), Vector2(x - d * 42, fy - 66), Color(0.4, 0.42, 0.55), 4.0, true)
	Arte.linha(self, Vector2(x - d * 42, fy - 66), Vector2(x - d * 30, fy - 68), Color(0.4, 0.42, 0.55), 4.0, true)
	Arte.bola(self, Vector2(x - 18, fy - 12), 8.0, Color(0.2, 0.2, 0.28))
	Arte.bola(self, Vector2(x + 18, fy - 12), 8.0, Color(0.2, 0.2, 0.28))
	Arte.bola(self, Vector2(x - 18, fy - 12), 3.0, Color(0.8, 0.8, 0.85))
	Arte.bola(self, Vector2(x + 18, fy - 12), 3.0, Color(0.8, 0.8, 0.85))
	Arte.bola(self, Vector2(x - 8, fy - 54), 9.0, Color(1.0, 0.6, 0.2))
	Arte.bola(self, Vector2(x + 12, fy - 52), 8.0, Color(0.4, 0.8, 0.5))


func _draw_ball(bl: Dictionary) -> void:
	var fy: float = FLOORS[int(bl["floor"])]
	var h := float(bl["h"])
	var p := Vector2(float(bl["x"]), fy - 16.0 - h)
	Gfx.glow(self, p, 40.0, Color(1.0, 0.1, 0.15, 0.3), 4)
	_warn(p.x, minf(p.y - 36.0, fy - 120.0))
	Arte.bola(self, Vector2(p.x, fy), maxf(4.0, 16.0 - h * 0.05), Color(0, 0, 0, 0.15))
	Arte.bola(self, p, 16.0, Color(1.0, 0.95, 0.9))
	var rot := time * 6.0 * float(bl["dir"])
	var cols := [Color(1.0, 0.35, 0.4), Color(0.3, 0.7, 1.0), Color(1.0, 0.85, 0.3)]
	for k in 3:
		var pts := PackedVector2Array([p])
		for j in 7:
			var a := rot + k * TAU / 3.0 + j * (PI / 3.0 / 6.0)
			pts.append(p + Vector2(cos(a), sin(a)) * 16.0)
		Arte.poli(self, pts, cols[k])
	Arte.bola(self, p + Vector2(-5, -6), 4.0, Color(1, 1, 1, 0.6))


func _draw_hints() -> void:
	if m.riding or caught_t > 0.0:
		return
	for s in stairs:
		if int(s["floor"]) != m.floor_i or absf(m.x - float(s["x"])) > 150.0:
			continue
		var x := float(s["x"])
		var dir := float(s["dir"])
		var y := FLOORS[m.floor_i] - 150.0 + (0.0 if dir > 0.0 else 40.0) + sin(time * 6.0) * 5.0
		var pts := PackedVector2Array([
			Vector2(x, y - 14 * dir), Vector2(x - 16, y + 8 * dir), Vector2(x + 16, y + 8 * dir)
		])
		Arte.poli(self, pts, Color(1.0, 0.35, 0.5, 0.9))


func _draw_characters() -> void:
	var bp := Vector2(b.x, b.y)
	if b_dash > 0.0:
		for k in 3:
			var ly := b.y - 14.0 - k * 14.0
			Arte.linha(self, Vector2(b.x - b_dash_dir * 24.0, ly), Vector2(b.x - b_dash_dir * (60.0 + k * 10.0), ly), Color(1, 1, 1, 0.7), 3.0, true)
	Chars.baby(self, bp, b.facing, b.anim + time * (4.0 if caught_t > 0.0 else 0.0), 1.0, b.moving)
	var visible_now := m_inv <= 0.0 or fmod(time * 12.0, 2.0) < 1.0
	if visible_now:
		var mp := Vector2(m.x, m.y - m_jh)
		Chars.mother(self, mp, m.facing, m.anim, 1.0, m.moving or m_jh > 0.0)
		if m_boost > 0.0:
			Gfx.glow(self, mp + Vector2(0, -50), 60.0, Color(0.5, 1.0, 0.8, 0.3), 4)
	if m_stun > 0.0:
		for k in 3:
			var a := time * 6.0 + k * TAU / 3.0
			var sp := Vector2(m.x, m.y - m_jh - 130.0) + Vector2(cos(a) * 22.0, sin(a) * 6.0)
			Arte.bola(self, sp, 4.5, Color(1.0, 0.9, 0.3))
	if caught_t > 0.0:
		var hp := Vector2((m.x + b.x) * 0.5, b.y - 150.0 + sin(time * 8.0) * 4.0)
		Arte.bola(self, hp + Vector2(-6, 0), 8.0, Color(1.0, 0.35, 0.5))
		Arte.bola(self, hp + Vector2(6, 0), 8.0, Color(1.0, 0.35, 0.5))
		Arte.poli(self, PackedVector2Array([hp + Vector2(-13, 4), hp + Vector2(13, 4), hp + Vector2(0, 22)]), Color(1.0, 0.35, 0.5))


## Seta na borda da tela apontando para o lado onde o bebê está.
func _draw_offscreen_arrow() -> void:
	if b.x >= cam - 10.0 and b.x <= cam + 1290.0:
		return
	var left := b.x < cam
	var x := cam + (62.0 if left else 1218.0)
	var y := FLOORS[b.floor_i] - 80.0
	var d := -1.0 if left else 1.0
	var pulse := 1.0 + sin(time * 6.0) * 0.08
	Gfx.glow(self, Vector2(x, y), 56.0, Color(1.0, 0.45, 0.6, 0.35), 4)
	Arte.bola(self, Vector2(x, y), 34.0 * pulse, Color(1, 1, 1, 0.92))
	draw_arc(Vector2(x, y), 34.0 * pulse, 0.0, TAU, 28, Color(1.0, 0.45, 0.6), 4.0)
	Chars.baby(self, Vector2(x, y + 24.0), 1.0, 0.0, 0.7, false)
	Arte.poli(self, 
		PackedVector2Array([Vector2(x + d * 54.0, y), Vector2(x + d * 38.0, y - 12.0), Vector2(x + d * 38.0, y + 12.0)]),
		Color(1.0, 0.45, 0.6)
	)


func _draw_time_bar() -> void:
	var frac := clampf(time_left / level_total, 0.0, 1.0)
	var r := Rect2(cam + 440.0, 54, 400, 10)
	Gfx.panel(self, r, Color(0, 0, 0, 0.35), 5.0)
	var col := Color(0.4, 0.9, 0.5).lerp(Color(1.0, 0.3, 0.3), 1.0 - frac)
	if frac > 0.0:
		Gfx.panel(self, Rect2(r.position, Vector2(r.size.x * frac, r.size.y)), col, 5.0)


## Minimapa dos 3 andares com a posição da mãe e do bebê.
func _draw_minimap() -> void:
	var r := Rect2(cam + 440.0, 72, 400, 40)
	Gfx.panel(self, r, Color(0, 0, 0, 0.45), 8.0, 1.0, Color(1, 1, 1, 0.3))
	var sx := (r.size.x - 16.0) / WORLD_W
	for f in 3:
		var y := r.position.y + 9.0 + (2 - f) * 11.0
		Arte.linha(self, Vector2(r.position.x + 8, y), Vector2(r.end.x - 8, y), Color(1, 1, 1, 0.25), 1.0)
	# janela visível
	Arte.caixa(self, Rect2(r.position.x + 8 + cam * sx, r.position.y + 2, 1280.0 * sx, r.size.y - 4), Color(1, 1, 1, 0.12))
	Arte.bola(self, Vector2(r.position.x + 8 + CENTER_X * sx, r.position.y + 20), 2.5, Color(0.7, 0.9, 1.0))
	var by := r.position.y + 9.0 + (2 - b.floor_i) * 11.0
	if b.riding:
		by = r.position.y + 9.0 + (2 - (b.y - FLOORS[0]) / (FLOORS[2] - FLOORS[0]) * 2.0) * 11.0
	Arte.bola(self, Vector2(r.position.x + 8 + b.x * sx, by), 4.5, Color(0.45, 0.75, 1.0))
	var my := r.position.y + 9.0 + (2 - m.floor_i) * 11.0
	Arte.bola(self, Vector2(r.position.x + 8 + m.x * sx, my), 4.5, Color(1.0, 0.4, 0.55))
