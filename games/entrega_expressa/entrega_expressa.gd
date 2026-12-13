extends Minigame
## Entrega Expressa — um motoboy leva a pizza até o cliente antes que ela esfrie.
## Cada fase pede um número de ultrapassagens; depois aparece a casa do cliente.
## Os cenários se revezam: centro (dia), chuva, noite com farol e serra com neblina.
## Cachorros (fase 2+) correm atrás de quem anda devagar; poças (fase 2+) fazem derrapar.

enum State { PLAY, DEAD, WON }
enum Scene { CITY, RAIN, NIGHT, HILLS }

const HORIZON := 260.0
const PLAYER_P := 0.82
const ZP := 12.0
const FAR := 220.0
const MAX_SPEED := 62.0
const CRUISE := 26.0
const LANES: Array[float] = [-0.64, 0.0, 0.64]
const SCENE_NAMES: Array[String] = ["Centro da cidade", "Chuva na avenida", "Entrega noturna", "Serra com neblina"]
const CAR_COLORS: Array[Color] = [
	Color(0.9, 0.25, 0.25), Color(0.25, 0.5, 0.95), Color(0.95, 0.85, 0.25),
	Color(0.3, 0.75, 0.4), Color(0.92, 0.92, 0.95), Color(0.7, 0.4, 0.85),
]

var state: State = State.PLAY
var state_t: float = 0.0
var level: int = 1
var lives: int = 3
var scenery: Scene = Scene.CITY

var px: float = 0.0
var speed: float = 0.0
var heat: float = 1.0
var passed: int = 0
var goal: int = 20
var hurt_t: float = 0.0
var skid_t: float = 0.0
var skid_dir: float = 1.0
var travelled: float = 0.0
var curve: float = 0.0
var curve_target: float = 0.0
var curve_t: float = 3.0

## Veículos: {kind, lane, d, v, color}. d = metros à frente da moto.
var cars: Array[Dictionary] = []
## Buracos e poças: {kind, lane, d}.
var hazards: Array[Dictionary] = []
## Cenário da beira da pista: {side, off, d, kind, seed}.
var props: Array[Dictionary] = []
var spawn_m: float = 0.0
var hazard_m: float = 60.0
var prop_m: float = 0.0
var house_d: float = -1.0

var dog_active: bool = false
var dog_d: float = 0.0
var dog_side: float = 1.0
var dog_t: float = 12.0
var bark_t: float = 0.0
var engine_t: float = 0.0


func configure() -> void:
	particulas = ""
	vinheta = 0.4
	game_id = "entrega"
	accent = Color(1.0, 0.45, 0.2)
	touch_actions = ["left", "right", "up", "down"]


func setup() -> void:
	new_level()


func new_level() -> void:
	scenery = ((level - 1) % 4) as Scene
	goal = mini(15 + 5 * level, 35)
	passed = 0
	start_life()
	popup("Fase %d — %s" % [level, SCENE_NAMES[scenery]], Vector2(640, 220), Color(1, 0.95, 0.75))
	var news := ""
	match level:
		1:
			news = "Segure ↑ para acelerar e ultrapasse os carros!"
		2:
			news = "Poças escorregam e cachorros correm atrás!"
	if news != "":
		popup(news, Vector2(640, 265), Color(1.0, 0.85, 0.6))


func start_life() -> void:
	state = State.PLAY
	px = 0.0
	speed = 0.0
	heat = 1.0
	hurt_t = 0.0
	skid_t = 0.0
	curve = 0.0
	curve_target = 0.0
	curve_t = 3.0
	cars.clear()
	hazards.clear()
	props.clear()
	for i in 14:
		_add_prop(15.0 + i * 15.0)
	spawn_m = 0.0
	hazard_m = 120.0
	house_d = -1.0
	dog_active = false
	dog_t = 9.0
	_add_car(70.0, 1)
	_add_car(125.0, 0)
	_add_car(175.0, 2)


# --------------------------------------------------------------------- lógica

func tick(delta: float) -> void:
	match state:
		State.PLAY:
			_play(delta)
		State.DEAD:
			speed = move_toward(speed, 0.0, 50.0 * delta)
			_scroll(delta)
			state_t -= delta
			if state_t <= 0.0:
				if lives <= 0:
					end_game("PIZZA FRIA!", "Fase %d  •  %d ultrapassagens" % [level, passed])
				else:
					start_life()
		State.WON:
			speed = move_toward(speed, 0.0, 40.0 * delta)
			state_t -= delta
			if state_t <= 0.0:
				level += 1
				new_level()
	if passed >= goal:
		info_text = "Fase %d     Chegando no cliente!" % level
	else:
		info_text = "Fase %d     Ultrapassagens %d / %d" % [level, passed, goal]


func _play(delta: float) -> void:
	heat -= delta / maxf(85.0, 115.0 - 5.0 * level)
	if heat <= 0.0:
		_lose("A pizza esfriou!")
		return
	hurt_t = maxf(0.0, hurt_t - delta)
	skid_t = maxf(0.0, skid_t - delta)
	if Input.is_action_pressed("up"):
		speed = move_toward(speed, MAX_SPEED, 24.0 * delta)
	elif Input.is_action_pressed("down"):
		speed = move_toward(speed, 8.0, 55.0 * delta)
	else:
		speed = move_toward(speed, CRUISE, 10.0 * delta)
	var steer := Input.get_axis("left", "right")
	var grip := clampf(speed / 25.0, 0.3, 1.0)
	px += steer * 1.5 * grip * delta
	px -= curve * pow(speed / MAX_SPEED, 2.0) * 0.85 * delta
	if skid_t > 0.0:
		px += skid_dir * 0.9 * delta
	px = clampf(px, -1.35, 1.35)
	if absf(px) > 1.02 and speed > 22.0:
		speed = move_toward(speed, 22.0, 60.0 * delta)
	_update_curve(delta)
	_scroll(delta)
	_update_cars(delta)
	_update_hazards()
	_update_dog(delta)
	_update_house(delta)
	engine_t -= delta
	if engine_t <= 0.0:
		engine_t = 0.09
		Game.engine(70.0 + speed * 2.6)


func _update_curve(delta: float) -> void:
	curve_t -= delta
	if curve_t <= 0.0:
		curve_t = randf_range(3.0, 6.0)
		var sharp := 1.0 if scenery == Scene.HILLS else minf(0.9, 0.45 + 0.1 * level)
		curve_target = 0.0 if randf() < 0.3 else randf_range(-sharp, sharp)
	curve = move_toward(curve, curve_target, 0.5 * delta)


## Move o cenário parado (beira da pista, buracos) em direção à moto.
func _scroll(delta: float) -> void:
	var m := speed * delta
	travelled += m
	for p in props:
		p["d"] = float(p["d"]) - m
	for h in hazards:
		h["d"] = float(h["d"]) - m
	for i in range(props.size() - 1, -1, -1):
		if float(props[i]["d"]) < -4.0:
			props.remove_at(i)
	prop_m += m
	while prop_m >= 15.0:
		prop_m -= 15.0
		_add_prop(FAR)


func _add_prop(d: float) -> void:
	for side in [-1.0, 1.0]:
		var kind := "building" if scenery == Scene.CITY or scenery == Scene.RAIN else "tree"
		if scenery == Scene.NIGHT:
			kind = "lamp" if randf() < 0.5 else "building"
		props.append({"side": side, "off": randf_range(1.55, 2.3), "d": d + randf_range(-5.0, 5.0), "kind": kind, "seed": randi() % 100})


func _add_car(d: float, lane: int) -> void:
	var roll := randf()
	var kind := "car"
	var v := randf_range(19.0, 25.0)
	if roll > 0.82:
		kind = "bus"
		v = randf_range(14.0, 18.0)
	elif roll > 0.66:
		kind = "truck"
		v = randf_range(15.0, 20.0)
	cars.append({"kind": kind, "lane": lane, "d": d, "v": v + minf(level, 6), "color": CAR_COLORS[randi() % CAR_COLORS.size()]})


func _update_cars(delta: float) -> void:
	# carros novos aparecem lá na frente conforme a moto anda mais que o trânsito
	spawn_m += maxf(0.0, speed - 20.0) * delta
	var every := maxf(30.0, 58.0 - 4.0 * level)
	if spawn_m >= every and house_d < 0.0:
		spawn_m = 0.0
		var lane := randi() % 3
		var near := {}
		for c in cars:
			if absf(float(c["d"]) - FAR) < 40.0:
				near[int(c["lane"])] = true
		# sempre sobra uma faixa livre
		if not near.has(lane) and near.size() < 2:
			_add_car(FAR, lane)
	for i in range(cars.size() - 1, -1, -1):
		var c := cars[i]
		var before := float(c["d"])
		var after := before + (float(c["v"]) - speed) * delta
		# um veículo nunca atravessa o que está na frente, na mesma faixa
		for o in cars:
			if o != c and o["lane"] == c["lane"] and float(o["d"]) > before and float(o["d"]) - after < 14.0:
				c["v"] = minf(float(c["v"]), float(o["v"]))
		c["d"] = after
		if before > 0.0 and after <= 0.0:
			passed = mini(passed + 1, goal)
			add_score(10)
			if passed == goal:
				_call_house()
		elif before < 0.0 and after >= 0.0 and passed > 0 and passed < goal:
			passed -= 1
		if after < -40.0 or after > FAR + 30.0:
			cars.remove_at(i)
			continue
		var half := 0.30 if str(c["kind"]) == "car" else 0.34
		if hurt_t <= 0.0 and after < 3.0 and after > -2.5 and absf(px - LANES[int(c["lane"])]) < half:
			_crash("Bateu!", 0.13)
			# o carro se afasta para a moto se recuperar
			c["d"] = 9.0
			speed = minf(speed, float(c["v"]) * 0.6)


func _update_hazards() -> void:
	var m := travelled
	if m >= hazard_m and house_d < 0.0:
		hazard_m = m + randf_range(90.0, 170.0) - 5.0 * minf(level, 8)
		var kind := "puddle" if level >= 2 and randf() < 0.45 else "hole"
		hazards.append({"kind": kind, "lane": randf_range(-0.75, 0.75), "d": FAR})
	for i in range(hazards.size() - 1, -1, -1):
		var h := hazards[i]
		var d := float(h["d"])
		if d < -4.0:
			hazards.remove_at(i)
			continue
		if d < 2.0 and d > -2.0 and absf(px - float(h["lane"])) < 0.2:
			if str(h["kind"]) == "puddle":
				skid_t = 0.7
				skid_dir = 1.0 if randf() < 0.5 else -1.0
				popup("Derrapou!", Vector2(640, 470), Color(0.7, 0.9, 1.0))
				Game.sfx("skid")
				hazards.remove_at(i)
			elif hurt_t <= 0.0:
				_crash("Buraco!", 0.07)
				hazards.remove_at(i)


func _update_dog(delta: float) -> void:
	if level < 2 or house_d >= 0.0:
		dog_active = false
		return
	if not dog_active:
		dog_t -= delta
		if dog_t <= 0.0:
			dog_active = true
			dog_d = -7.0
			dog_side = 1.0 if randf() < 0.5 else -1.0
			bark_t = 0.0
		return
	# o cachorro corre a 40 m/s: quem acelera escapa
	dog_d += (40.0 - speed) * delta
	bark_t -= delta
	if bark_t <= 0.0:
		bark_t = 0.7
		Game.sfx("bark")
	if dog_d > -0.8:
		dog_active = false
		dog_t = randf_range(10.0, 16.0)
		_crash("O cachorro mordeu a caixa!", 0.12)
	elif dog_d < -12.0:
		dog_active = false
		dog_t = randf_range(10.0, 16.0)
		add_score(50)
		popup("Fugiu do cachorro! +50", Vector2(640, 470), Color(1, 0.9, 0.5))


func _call_house() -> void:
	house_d = 190.0
	popup("Quase lá! Leve até a casa!", Vector2(640, 330), Color(1, 0.9, 0.4))
	Game.sfx("ready")


func _update_house(delta: float) -> void:
	if house_d < 0.0:
		return
	house_d -= speed * delta
	if house_d <= 4.0:
		house_d = 4.0
		state = State.WON
		state_t = 2.8
		var bonus := 200 + int(heat * 400.0)
		add_score(bonus)
		popup("Pizza entregue quentinha! +%d" % bonus, Vector2(640, 330), Color(1, 0.9, 0.4))
		Game.sfx("success")


func _crash(msg: String, cost: float) -> void:
	hurt_t = 1.4
	heat -= cost
	speed *= 0.45
	popup(msg, Vector2(640, 440), Color(1, 0.6, 0.5))
	burst(Vector2(640, 620), Color(1.0, 0.8, 0.4), 14, 240.0, 500.0)
	Game.sfx("hit")


func _lose(msg: String) -> void:
	state = State.DEAD
	state_t = 1.8
	lives -= 1
	heat = 0.0
	popup(msg, Vector2(640, 330), Color(0.7, 0.85, 1.0))


# ------------------------------------------------------------------ projeção

## Fator de perspectiva (1 = base da tela) de algo a `d` metros da moto.
func _persp(d: float) -> float:
	return PLAYER_P * ZP / maxf(1.0, ZP + d)


func _sy(p: float) -> float:
	return HORIZON + p * (720.0 - HORIZON)


func _half(p: float) -> float:
	return 24.0 + p * 560.0


func _cx(p: float) -> float:
	var far := clampf(1.0 - p, 0.0, 1.0)
	return 640.0 + curve * far * far * 520.0 - px * _half(p) * 0.85


func _spot(d: float, lane: float) -> Vector2:
	var p := _persp(d)
	return Vector2(_cx(p) + lane * _half(p), _sy(p))


# ------------------------------------------------------------------- desenho

func _draw() -> void:
	_draw_sky()
	_draw_road()
	_draw_world()
	if scenery == Scene.NIGHT:
		_draw_night()
	_draw_player()
	_draw_weather()
	_draw_status()


func _draw_sky() -> void:
	var top := Color(0.4, 0.7, 1.0)
	var low := Color(0.85, 0.93, 1.0)
	match scenery:
		Scene.RAIN:
			top = Color(0.28, 0.32, 0.42)
			low = Color(0.55, 0.6, 0.68)
		Scene.NIGHT:
			top = Color(0.03, 0.04, 0.12)
			low = Color(0.18, 0.14, 0.34)
		Scene.HILLS:
			top = Color(0.55, 0.65, 0.78)
			low = Color(0.87, 0.89, 0.9)
	Gfx.vgrad(self, Rect2(0, 0, 1280, HORIZON + 2), top, low)
	var drift := -curve * 120.0 - fmod(travelled * 0.02, 1.0)
	RioArte.brilho(self, Vector2(640 + drift, HORIZON), 420.0, Color(1.0, 0.75, 0.55, 0.0 if scenery == Scene.NIGHT else 0.5))
	if scenery == Scene.NIGHT:
		for k in 60:
			draw_circle(Vector2(fposmod(k * 211.0, 1280.0), fposmod(k * 67.0, 200.0) + 20.0), 1.0 + 0.6 * sin(time * 2.0 + k), Color(1, 1, 1, 0.75))
	else:
		var cinza := scenery == Scene.RAIN or scenery == Scene.HILLS
		for k in 4:
			var nx := fposmod(k * 390.0 + time * (6.0 + k) + drift, 1560.0) - 140.0
			Arte.nuvem(self, Vector2(nx, 90.0 + (k % 3) * 34.0), 0.8, Color(0.75, 0.78, 0.85, 0.8) if cinza else Color(1, 1, 1, 0.85))
	# serra azulada bem ao fundo
	var serra := PackedVector2Array([Vector2(-20, HORIZON)])
	for k in 15:
		serra.append(Vector2(k * 96.0 - 20.0 + drift * 0.4, HORIZON - 70.0 - 34.0 * sin(k * 1.7) - 18.0 * sin(k * 0.6)))
	serra.append(Vector2(1300, HORIZON))
	draw_colored_polygon(serra, top.lerp(low, 0.45).darkened(0.16))
	if scenery == Scene.HILLS:
		for k in 6:
			var x := k * 270.0 - 80.0 + drift
			Arte.poli(self, 
				PackedVector2Array([Vector2(x - 200, HORIZON), Vector2(x, HORIZON - 90 - (k % 3) * 30), Vector2(x + 200, HORIZON)]),
				Color(0.4, 0.55, 0.52)
			)
	else:
		for k in 18:
			var h := 36.0 + float((k * 37) % 80)
			var x := k * 76.0 - 40.0 + drift
			Arte.caixa(self, Rect2(x, HORIZON - h, 62, h), Color(0.2, 0.22, 0.38) if scenery == Scene.NIGHT else Color(0.55, 0.62, 0.78))
			if scenery == Scene.NIGHT:
				for w in 3:
					Arte.caixa(self, Rect2(x + 9 + w * 18, HORIZON - h + 10 + ((k + w) % 3) * 9, 7, 8), Color(1.0, 0.85, 0.4))
	if scenery == Scene.CITY:
		Gfx.glow(self, Vector2(1080, 120), 100.0, Color(1.0, 0.85, 0.3, 0.35), 5)
		draw_circle(Vector2(1080, 120), 34.0, Color(1.0, 0.92, 0.45))
		RioArte.brilho(self, Vector2(1071, 111), 26.0, Color(1, 1, 0.92, 0.9))
	elif scenery == Scene.NIGHT:
		RioArte.brilho(self, Vector2(1060, 112), 80.0, Color(0.7, 0.75, 1.0, 0.35))
		draw_circle(Vector2(1060, 112), 30.0, Color(0.95, 0.95, 0.85))
		draw_circle(Vector2(1048, 104), 27.0, top)


func _draw_road() -> void:
	var ground := Color(0.42, 0.7, 0.35)
	match scenery:
		Scene.CITY:
			ground = Color(0.62, 0.64, 0.66)
		Scene.RAIN:
			ground = Color(0.34, 0.37, 0.42)
		Scene.NIGHT:
			ground = Color(0.1, 0.13, 0.17)
		Scene.HILLS:
			ground = Color(0.33, 0.52, 0.32)
	Arte.caixa(self, Rect2(0, HORIZON, 1280, 720 - HORIZON), ground)
	var steps := 64
	var faixas := ground.darkened(0.09)
	for i in steps:
		var p0 := pow(float(i) / steps, 1.6) * 1.0
		var p1 := pow(float(i + 1) / steps, 1.6) * 1.0
		var y0 := _sy(p0)
		var y1 := _sy(p1) + 1.0
		var mid := (p0 + p1) * 0.5
		# distância do trecho, para as listras andarem com a moto
		var d := PLAYER_P * ZP / maxf(0.012, mid) - ZP
		var band := fposmod(d + travelled, 12.0) < 6.0
		var c0 := _cx(p0)
		var c1 := _cx(p1)
		var w0 := _half(p0)
		var w1 := _half(p1)
		var road := Color(0.3, 0.31, 0.34) if band else Color(0.28, 0.29, 0.32)
		if band:
			draw_rect(Rect2(0, y0, 1280, y1 - y0), faixas)
		if scenery == Scene.RAIN:
			road = road.darkened(0.2)
		_quad(c0, c1, y0, y1, w0 * 1.1, w1 * 1.1, Color(0.9, 0.9, 0.9) if band else Color(0.85, 0.25, 0.2))
		_quad(c0, c1, y0, y1, w0, w1, road)
		if band:
			for off: float in [-0.32, 0.32]:
				_quad(c0 + off * w0, c1 + off * w1, y0, y1, w0 * 0.012, w1 * 0.012, Color(1.0, 0.9, 0.5))
	# brilho gasto no meio do asfalto e pedrinhas passando
	var gasto := Color(0.75, 0.82, 1.0, 0.16 if scenery == Scene.RAIN else 0.07)
	draw_polygon(
		PackedVector2Array([Vector2(_cx(0.0), HORIZON), Vector2(_cx(1.0) + _half(1.0) * 0.45, 720), Vector2(_cx(1.0) - _half(1.0) * 0.45, 720)]),
		PackedColorArray([Color(gasto.r, gasto.g, gasto.b, 0.0), gasto, gasto])
	)
	for k in 90:
		var p := pow(fposmod(k * 0.0618 + travelled * (0.011 + (k % 3) * 0.0004), 1.0), 1.9)
		var q := Vector2(_cx(p) + (fposmod(k * 0.377, 1.0) * 1.8 - 0.9) * _half(p), _sy(p))
		draw_rect(Rect2(q, Vector2(2.0 + p * 7.0, 1.0 + p * 3.0)), Color(1, 1, 1, 0.09) if k % 2 == 0 else Color(0, 0, 0, 0.16))


func _quad(c0: float, c1: float, y0: float, y1: float, w0: float, w1: float, color: Color) -> void:
	draw_colored_polygon(
		PackedVector2Array([Vector2(c0 - w0, y0), Vector2(c0 + w0, y0), Vector2(c1 + w1, y1), Vector2(c1 - w1, y1)]), color
	)


## Desenha tudo que está na pista e na beira, do mais longe para o mais perto.
func _draw_world() -> void:
	var list: Array[Dictionary] = []
	for p in props:
		list.append({"d": float(p["d"]), "t": "prop", "o": p})
	for h in hazards:
		list.append({"d": float(h["d"]), "t": "hazard", "o": h})
	for c in cars:
		list.append({"d": float(c["d"]), "t": "car", "o": c})
	if house_d >= 0.0:
		list.append({"d": house_d, "t": "house", "o": {}})
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["d"]) > float(b["d"]))
	for item in list:
		var d := float(item["d"])
		if d > FAR or d < -3.5:
			continue
		var o: Dictionary = item["o"]
		match str(item["t"]):
			"prop":
				_draw_prop(o)
			"hazard":
				_draw_hazard(o)
			"car":
				_draw_vehicle(o)
			"house":
				_draw_house()


func _draw_prop(o: Dictionary) -> void:
	var p := _persp(float(o["d"]))
	var at := Vector2(_cx(p) + float(o["side"]) * float(o["off"]) * _half(p), _sy(p))
	var s := p * 1.25
	var seed_v := int(o["seed"])
	match str(o["kind"]):
		"building":
			var h := (180.0 + (seed_v % 5) * 50.0) * s
			var w := 150.0 * s
			var tones: Array[Color] = [Color(0.85, 0.55, 0.4), Color(0.55, 0.65, 0.85), Color(0.9, 0.82, 0.6), Color(0.65, 0.8, 0.7)]
			var tone: Color = tones[seed_v % 4]
			if scenery == Scene.NIGHT:
				tone = tone.darkened(0.6)
			elif scenery == Scene.RAIN:
				tone = tone.darkened(0.3)
			Arte.caixa(self, Rect2(at.x - w * 0.5, at.y - h, w, h), tone)
			var win := Color(1.0, 0.85, 0.4) if scenery == Scene.NIGHT else Color(0.3, 0.45, 0.65)
			Arte.caixa(self, Rect2(at.x - w * 0.56, at.y - h - 10.0 * s, w * 1.12, 14.0 * s), tone.darkened(0.25))
			draw_rect(Rect2(at.x + w * 0.32, at.y - h, w * 0.18, h), Color(0, 0, 0, 0.18))
			if scenery == Scene.NIGHT:
				RioArte.brilho(self, at + Vector2(0, -h * 0.5), w * 0.8, Color(1.0, 0.8, 0.35, 0.22))
			for row in 4:
				for col in 3:
					Arte.caixa(self, Rect2(at.x - w * 0.36 + col * w * 0.27, at.y - h * 0.9 + row * h * 0.2, w * 0.16, h * 0.1), win)
		"tree":
			RioArte.brilho(self, at, 90.0 * s, Color(0, 0, 0, 0.55))
			draw_rect(Rect2(at.x - 9.0 * s, at.y - 110.0 * s, 18.0 * s, 110.0 * s), Color(0.4, 0.27, 0.18))
			var verde := Color(0.3, 0.68, 0.36)
			if scenery == Scene.NIGHT:
				verde = verde.darkened(0.6)
			elif scenery == Scene.RAIN:
				verde = verde.darkened(0.3)
			Arte.copa(self, at + Vector2(-34, -125) * s, 140.0 * s, verde.darkened(0.15), seed_v, 0.0)
			Arte.copa(self, at + Vector2(36, -135) * s, 140.0 * s, verde, seed_v + 1, 0.0)
			Arte.copa(self, at + Vector2(0, -190) * s, 160.0 * s, verde.lightened(0.14), seed_v + 2, 0.0)
		"lamp":
			var top := at + Vector2(0, -260.0 * s)
			Arte.linha(self, at, top, Color(0.45, 0.47, 0.55), maxf(1.0, 9.0 * s))
			var arm := top + Vector2(-float(o["side"]) * 55.0 * s, 0)
			Arte.linha(self, top, arm, Color(0.45, 0.47, 0.55), maxf(1.0, 7.0 * s))
			Arte.bola(self, arm, 13.0 * s, Color(1.0, 0.92, 0.6))
			Arte.bola(self, arm, 40.0 * s, Color(1.0, 0.85, 0.4, 0.18))


func _draw_hazard(o: Dictionary) -> void:
	var at := _spot(float(o["d"]), float(o["lane"]))
	var s := _persp(float(o["d"]))
	draw_set_transform(at, 0.0, Vector2(s, s * 0.32))
	if str(o["kind"]) == "puddle":
		Arte.bola(self, Vector2.ZERO, 85.0, Color(0.45, 0.65, 0.9, 0.85))
		Arte.bola(self, Vector2(-18, -12), 40.0, Color(0.75, 0.88, 1.0, 0.7))
	else:
		Arte.bola(self, Vector2.ZERO, 70.0, Color(0.45, 0.42, 0.38))
		Arte.bola(self, Vector2(0, 8), 54.0, Color(0.08, 0.07, 0.07))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_vehicle(o: Dictionary) -> void:
	var d := float(o["d"])
	var at := _spot(d, LANES[int(o["lane"])])
	var s := _persp(d) * 1.18
	var col: Color = o["color"]
	var kind := str(o["kind"])
	var w := 190.0 * s
	var h := 120.0 * s
	if kind == "bus":
		w = 220.0 * s
		h = 250.0 * s
	elif kind == "truck":
		w = 215.0 * s
		h = 215.0 * s
	Arte.caixa(self, Rect2(at.x - w * 0.55, at.y - 8.0 * s, w * 1.1, 14.0 * s), Color(0, 0, 0, 0.3))
	for side: float in [-1.0, 1.0]:
		Arte.caixa(self, Rect2(at.x + side * w * 0.38 - 17.0 * s, at.y - 34.0 * s, 34.0 * s, 34.0 * s), Color(0.08, 0.08, 0.1))
	var body := Rect2(at.x - w * 0.5, at.y - h - 14.0 * s, w, h)
	match kind:
		"bus":
			Arte.caixa(self, body, col)
			Arte.caixa(self, Rect2(body.position + Vector2(w * 0.08, h * 0.1), Vector2(w * 0.84, h * 0.3)), Color(0.55, 0.75, 0.9))
			Arte.caixa(self, Rect2(body.position + Vector2(w * 0.08, h * 0.55), Vector2(w * 0.84, h * 0.06)), col.darkened(0.3))
		"truck":
			Arte.caixa(self, body, Color(0.88, 0.88, 0.9))
			Arte.caixa(self, Rect2(body.position + Vector2(w * 0.49, 0), Vector2(w * 0.02, h)), Color(0.6, 0.6, 0.65))
			Arte.caixa(self, Rect2(body.position + Vector2(0, h * 0.82), Vector2(w, h * 0.18)), col)
		_:
			Arte.caixa(self, Rect2(body.position + Vector2(0, h * 0.45), Vector2(w, h * 0.55)), col)
			Arte.poli(self, 
				PackedVector2Array([
					body.position + Vector2(w * 0.12, h * 0.46), body.position + Vector2(w * 0.24, 0),
					body.position + Vector2(w * 0.76, 0), body.position + Vector2(w * 0.88, h * 0.46),
				]), col.darkened(0.12)
			)
			Arte.caixa(self, Rect2(body.position + Vector2(w * 0.27, h * 0.08), Vector2(w * 0.46, h * 0.32)), Color(0.55, 0.75, 0.9))
	var light_y := body.end.y - h * 0.16 if kind == "car" else body.end.y - 26.0 * s
	for side: float in [-1.0, 1.0]:
		var lp := Vector2(at.x + side * w * 0.38, light_y)
		RioArte.brilho(self, lp, 30.0 * s, Color(1.0, 0.25, 0.15, 0.55))
		Arte.caixa(self, Rect2(lp.x - 14.0 * s, lp.y - 7.0 * s, 28.0 * s, 14.0 * s), Color(1.0, 0.2, 0.15))
		if scenery == Scene.NIGHT or scenery == Scene.HILLS:
			Arte.bola(self, lp, 26.0 * s, Color(1.0, 0.2, 0.15, 0.3))


func _draw_house() -> void:
	var p := _persp(house_d)
	var at := Vector2(_cx(p) + 1.45 * _half(p), _sy(p))
	var s := p * 1.3
	Arte.caixa(self, Rect2(at.x - 120.0 * s, at.y - 190.0 * s, 240.0 * s, 190.0 * s), Color(1.0, 0.85, 0.55))
	Arte.poli(self, 
		PackedVector2Array([at + Vector2(-145, -185) * s, at + Vector2(0, -300) * s, at + Vector2(145, -185) * s]), Color(0.8, 0.3, 0.25)
	)
	Arte.caixa(self, Rect2(at.x - 35.0 * s, at.y - 105.0 * s, 70.0 * s, 105.0 * s), Color(0.5, 0.3, 0.2))
	Arte.caixa(self, Rect2(at.x + 50.0 * s, at.y - 140.0 * s, 50.0 * s, 45.0 * s), Color(1.0, 0.95, 0.6))
	# cliente acenando
	var c := at + Vector2(-85, 0) * s
	Arte.linha(self, c + Vector2(0, -65) * s, c, Color(0.25, 0.3, 0.6), 14.0 * s)
	Arte.bola(self, c + Vector2(0, -80) * s, 24.0 * s, Color(0.3, 0.75, 0.45))
	Arte.bola(self, c + Vector2(0, -122) * s, 18.0 * s, Color(1.0, 0.8, 0.65))
	Arte.linha(self, c + Vector2(-12, -90) * s, c + Vector2(-42 + sin(time * 9.0) * 12.0, -130) * s, Color(1.0, 0.8, 0.65), 9.0 * s)
	Gfx.panel(self, Rect2(at.x - 70.0 * s, at.y - 370.0 * s, 140.0 * s, 56.0 * s), Color(1.0, 0.45, 0.2), 12.0 * s)
	if s > 0.25:
		Gfx.text(self, "AQUI!", Vector2(at.x, at.y - 330.0 * s), int(36.0 * s), Color.WHITE)


func _draw_player() -> void:
	if state == State.PLAY and hurt_t > 0.0 and int(time * 14.0) % 2 == 0:
		return
	var at := Vector2(640, _sy(PLAYER_P) + 10.0)
	var lean := Input.get_axis("left", "right") if state == State.PLAY else 0.0
	if skid_t > 0.0:
		lean = sin(time * 22.0)
	var shake := sin(time * 40.0) * (3.0 if absf(px) > 1.02 and speed > 5.0 else 0.6 * speed / MAX_SPEED)
	at.x += shake
	if dog_active:
		_draw_dog()
	draw_set_transform(at, lean * 0.16, Vector2.ONE)
	Arte.bola(self, Vector2(0, 4), 34.0, Color(0, 0, 0, 0.25))
	# roda traseira e moto
	Gfx.panel(self, Rect2(-13, -48, 26, 56), Color(0.07, 0.07, 0.09), 12.0)
	Gfx.panel(self, Rect2(-30, -66, 60, 30), Color(0.85, 0.18, 0.15), 12.0)
	Arte.caixa(self, Rect2(-10, -50, 20, 9), Color(1.0, 0.3, 0.2))
	for side: float in [-1.0, 1.0]:
		Arte.linha(self, Vector2(side * 18, -84), Vector2(side * 32, -34), Color(0.2, 0.28, 0.55), 15.0)
		Arte.bola(self, Vector2(side * 33, -30), 10.0, Color(0.12, 0.1, 0.1))
		Arte.linha(self, Vector2(side * 26, -134), Vector2(side * 45, -100), Color(1.0, 0.6, 0.15), 13.0)
		Arte.linha(self, Vector2(side * 45, -100), Vector2(side * 56, -102), Color(0.7, 0.72, 0.78), 7.0)
	# tronco, capacete e caixa de pizza
	Gfx.panel(self, Rect2(-30, -146, 60, 70), Color(1.0, 0.62, 0.18), 18.0)
	Arte.bola(self, Vector2(0, -164), 27.0, Color(0.95, 0.95, 0.98))
	Arte.caixa(self, Rect2(-27, -168, 54, 7), Color(1.0, 0.45, 0.2))
	Gfx.panel(self, Rect2(-40, -130, 80, 58), Color(0.86, 0.14, 0.14), 8.0, 3.0, Color(0.55, 0.06, 0.06))
	Arte.bola(self, Vector2(0, -101), 18.0, Color(1.0, 0.82, 0.35))
	for k in 3:
		Arte.bola(self, Vector2(0, -101) + Vector2.from_angle(k * TAU / 3.0 + 0.5) * 8.0, 4.0, Color(0.85, 0.2, 0.15))
	# vapor enquanto a pizza está quente
	for k in 3:
		if heat > 0.25 + k * 0.2:
			var rise := fmod(time * 30.0 + k * 13.0, 36.0)
			Arte.bola(self, Vector2(-18 + k * 18 + sin(time * 4.0 + k) * 4.0, -134.0 - rise), 5.0 - rise * 0.1, Color(1, 1, 1, 0.55 - rise / 80.0))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_dog() -> void:
	var near := clampf(1.0 + dog_d / 12.0, 0.0, 1.0)
	var at := Vector2(640 + dog_side * (105.0 + (1.0 - near) * 90.0), 725.0 - near * 75.0)
	var bob := absf(sin(time * 16.0)) * 8.0
	var body := at + Vector2(0, -30.0 - bob)
	var fur := Color(0.76, 0.52, 0.3)
	var dark := Color(0.48, 0.3, 0.17)
	for k in 4:
		var lx := -24.0 + k * 16.0
		Arte.linha(self, body + Vector2(lx, 8), at + Vector2(lx + sin(time * 16.0 + k * 1.6) * 10.0, 0), dark, 8.0, true)
	Arte.bola(self, body, 26.0, fur)
	var head := body + Vector2(-dog_side * 20.0, -28.0)
	Arte.bola(self, head, 19.0, fur)
	for side: float in [-1.0, 1.0]:
		Arte.bola(self, head + Vector2(side * 18.0, -6.0), 9.0, dark)
		Arte.bola(self, head + Vector2(side * 7.0, -5.0), 3.0, Color(0.1, 0.08, 0.08))
	Arte.bola(self, head + Vector2(0, 7.0), 8.0, Color(0.92, 0.76, 0.56))
	Arte.bola(self, head + Vector2(0, 3.0), 4.0, Color(0.1, 0.08, 0.08))
	Gfx.text(self, "AU! AU!", head + Vector2(0, -32), 22, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 5)


## Escuridão com o cone do farol à frente da moto.
func _draw_night() -> void:
	var dark := Color(0.0, 0.01, 0.06, 0.62)
	var far_y := HORIZON + 40.0
	var fx := _cx(0.1)
	Arte.poli(self, PackedVector2Array([Vector2(0, HORIZON), Vector2(fx - 150, far_y), Vector2(510, 640), Vector2(440, 720), Vector2(0, 720)]), dark)
	Arte.poli(self, PackedVector2Array([Vector2(1280, HORIZON), Vector2(1280, 720), Vector2(840, 720), Vector2(770, 640), Vector2(fx + 150, far_y)]), dark)
	Arte.poli(self, PackedVector2Array([Vector2(0, HORIZON), Vector2(1280, HORIZON), Vector2(fx + 150, far_y), Vector2(fx - 150, far_y)]), dark)
	Arte.poli(self, 
		PackedVector2Array([Vector2(fx - 150, far_y), Vector2(fx + 150, far_y), Vector2(770, 640), Vector2(510, 640)]), Color(1.0, 0.95, 0.7, 0.08)
	)


func _draw_weather() -> void:
	if scenery == Scene.RAIN:
		for i in 110:
			var x := fposmod(i * 137.0 - time * 180.0, 1340.0) - 30.0
			var y := fposmod(i * 89.0 + time * (720.0 + i % 5 * 60.0), 760.0) - 20.0
			Arte.linha(self, Vector2(x, y), Vector2(x - 7, y + 24), Color(0.8, 0.88, 1.0, 0.45), 2.0)
	elif scenery == Scene.HILLS:
		var thick := Color(0.86, 0.88, 0.9, 0.95)
		var none := Color(0.86, 0.88, 0.9, 0.0)
		Gfx.vgrad(self, Rect2(0, HORIZON - 70, 1280, 70), none, thick)
		Gfx.vgrad(self, Rect2(0, HORIZON, 1280, 150), thick, none)


func _draw_status() -> void:
	for i in 3:
		var col := Color(1.0, 0.35, 0.5) if i < lives else Color(1, 1, 1, 0.25)
		Gfx.heart(self, Vector2(250 + i * 34.0, 32), 26.0, col)
	var r := Rect2(440, 58, 400, 12)
	Gfx.panel(self, r, Color(0, 0, 0, 0.45), 6.0)
	var col2 := Color(0.45, 0.7, 1.0).lerp(Color(1.0, 0.5, 0.15), clampf(heat, 0.0, 1.0))
	if heat > 0.0:
		Gfx.panel(self, Rect2(r.position, Vector2(r.size.x * heat, r.size.y)), col2, 6.0)
	Gfx.text(self, "CALOR DA PIZZA", Vector2(640, 90), 16, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 4)
	Gfx.text(self, "%d km/h" % int(speed * 2.2), Vector2(640, 708), 24, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 6)
