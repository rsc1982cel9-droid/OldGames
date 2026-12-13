extends Minigame
## Invasão dos Brinquedos — inspirado em Megamania.
## À noite, os brinquedos do quarto ganharam vida! Defenda-se com seu lança-bolinhas,
## elimine cada onda e não deixe as pilhas acabarem.
##
## São dezesseis fases, com um chefe na 8ª (Caixa Surpresa) e outro na 16ª (Robô Gigante).
## Depois da última o ciclo recomeça mais rápido.

enum Pat { STREAM, MARCH, ZIGZAG, RAIN, TOPS, PLANES, BOUNCE, BOSS, TRAIN, YOYO, BALLOONS, ROCKETS, GHOSTS, FROGS, MESS, GIANT }

const PLAYER_Y := 650.0
const PLAYER_SPEED := 440.0
const BALL_SPEED := 720.0
const MAX_BALLS := 4
const FIRE_CD := 0.17
const WAVE_NAMES: Array[String] = [
	"Patinhos de borracha", "Robôs marchando", "Carrinhos malucos", "Chuva de ursinhos",
	"Piões rodopiantes", "Aviõezinhos de papel", "Bolas pula-pula", "A Caixa Surpresa",
	"O trenzinho fujão", "Ioiôs do teto", "Balões de festa", "Foguetes de brinquedo",
	"Meias fantasmas", "Sapos de corda", "Bagunça geral", "O Robô Gigante",
]
## Uma cor por tipo de brinquedo, para os estilhaços.
const TOY_COLORS: Array[Color] = [
	Color(1.0, 0.85, 0.2), Color(0.5, 0.7, 1.0), Color(1.0, 0.4, 0.4), Color(0.8, 0.55, 0.35),
	Color(0.4, 0.9, 0.6), Color(0.95, 0.97, 1.0), Color(1.0, 0.55, 0.8), Color(0.7, 0.45, 0.95),
	Color(0.35, 0.8, 0.5), Color(1.0, 0.35, 0.35), Color(0.45, 0.75, 1.0), Color(1.0, 0.6, 0.2),
	Color(0.85, 0.9, 1.0), Color(0.45, 0.85, 0.35), Color(0.6, 0.65, 0.8), Color(0.75, 0.75, 0.82),
]
## Trenzinho: largura de um trilho e altura entre um trilho e o de baixo.
const RAIL := 1160.0
const RAIL_DROP := 62.0
const BOUNCE_FLOOR := 655.0
const BOUNCE_GRAVITY := 420.0
const BALL_COLORS: Array[Color] = [Color(1.0, 0.85, 0.3), Color(0.5, 0.9, 1.0), Color(1.0, 0.55, 0.7)]

var wave: int = 0
var pat: int = Pat.STREAM
var wave_spd: float = 1.0
var enemies: Array[Dictionary] = []
var balls: Array[Dictionary] = []
var px: float = 640.0
var lives: int = 3
var energy: float = 100.0
var fire_cd: float = 0.0
var inv: float = 0.0
var fundo: SubViewport
var dead_t: float = 0.0
var clear_t: float = 0.0
var march_x: float = 250.0
var march_y: float = 110.0
var march_dir: float = 1.0
var shot_color: int = 0
## Tempo desde o começo da fase (piões) e até o próximo mergulho ou brinquedo lançado.
var wave_t: float = 0.0
var spawn_t: float = 0.0
var boss_max: int = 1


func configure() -> void:
	luz_cor = Color(0.55, 0.65, 1.0, 0.11)
	game_id = "brinquedos"
	accent = Color(1.0, 0.8, 0.25)
	touch_actions = ["left", "right", "action"]
	touch_labels = {"action": "ATIRAR"}


func setup() -> void:
	fundo = Arte.assar(self, _draw_room)
	start_wave()


func start_wave() -> void:
	wave += 1
	var count := WAVE_NAMES.size()
	pat = (wave - 1) % count
	var cycle := (wave - 1) / count
	wave_spd = 1.0 + 0.14 * pat / count + 0.2 * cycle + (0.12 if pat >= Pat.TRAIN else 0.0)
	wave_t = 0.0
	spawn_t = 1.5
	energy = 100.0
	enemies.clear()
	balls.clear()
	clear_t = 0.0
	match pat:
		Pat.STREAM:
			for i in 24:
				var base := 130.0 if i % 2 == 0 else 260.0
				enemies.append({"kind": 0, "x": -60.0 - i * 70.0, "y": base, "base": base, "pts": 30})
		Pat.MARCH:
			march_x = 250.0
			march_y = 110.0
			march_dir = 1.0
			for r in 4:
				for c in 8:
					enemies.append({"kind": 1, "gx": c * 90.0, "gy": r * 64.0, "x": march_x + c * 90.0, "y": march_y + r * 64.0, "pts": 20})
		Pat.ZIGZAG:
			for i in 18:
				var d := 1.0 if randf() < 0.5 else -1.0
				enemies.append({
					"kind": 2, "x": randf_range(60.0, 1220.0), "y": randf_range(90.0, 330.0),
					"vx": d * randf_range(110.0, 210.0), "vy": randf_range(20.0, 40.0), "pts": 40,
				})
		Pat.RAIN:
			for i in 24:
				enemies.append({
					"kind": 3, "x": 50.0 + i * 51.0, "y": -randf() * 900.0 - 40.0,
					"vy": randf_range(70.0, 130.0), "ph": randf() * TAU, "pts": 30,
				})
		Pat.TOPS:
			# duas rodas de piões girando em sentidos contrários
			for i in 8:
				enemies.append({"kind": 4, "radius": 85.0, "ph": i * TAU / 8.0, "turn": 1.0, "x": -100.0, "y": -100.0, "pts": 40})
			for i in 14:
				enemies.append({"kind": 4, "radius": 170.0, "ph": i * TAU / 14.0, "turn": -0.6, "x": -100.0, "y": -100.0, "pts": 30})
			_update_enemies(0.0)
		Pat.PLANES:
			for r in 3:
				for c in 7:
					var home := Vector2(280.0 + c * 120.0, 110.0 + r * 62.0)
					enemies.append({"kind": 5, "hx": home.x, "hy": home.y, "x": home.x, "y": home.y, "dive": false, "vx": 0.0, "pts": 50})
		Pat.BOUNCE:
			for i in 14:
				var d := 1.0 if i % 2 == 0 else -1.0
				enemies.append({
					"kind": 6, "x": 70.0 + i * 87.0, "y": randf_range(90.0, 260.0),
					"vx": d * randf_range(60.0, 130.0), "vy": 0.0, "pts": 40,
				})
		Pat.BOSS:
			boss_max = 30 + 12 * cycle
			enemies.append({"kind": 7, "boss": true, "x": 640.0, "y": 195.0, "vx": 150.0, "hp": boss_max, "r": 62.0, "pts": 1000, "flash": 0.0})
		Pat.TRAIN:
			# dois trens: o vagão "d" é quanto ele já andou pelos trilhos
			for t in 3:
				for i in 14:
					enemies.append({"kind": 8, "d": -i * 50.0 - t * 950.0, "engine": i == 0, "tone": i % 4, "x": -100.0, "y": 100.0, "pts": 30})
			_update_enemies(0.0)
		Pat.YOYO:
			for i in 28:
				var hx := 80.0 + (i / 2) * 85.0 + (i % 2) * 42.0
				enemies.append({"kind": 9, "hx": hx, "ph": (i / 2) * 0.75 + (i % 2) * PI, "x": hx, "y": 90.0, "pts": 40})
			_update_enemies(0.0)
		Pat.BALLOONS:
			for i in 16:
				var d := 1.0 if i % 2 == 0 else -1.0
				enemies.append({
					"kind": 10, "x": 100.0 + (i % 8) * 150.0, "y": 110.0 + (i / 8) * 120.0 + (i % 2) * 55.0, "vx": d * randf_range(50.0, 90.0),
					"ph": randf() * TAU, "r": 36.0, "big": true, "tone": i % 4, "pts": 30,
				})
		Pat.ROCKETS:
			for r in 3:
				for c in 11:
					var home := Vector2(140.0 + c * 100.0, 110.0 + r * 68.0)
					enemies.append({"kind": 11, "hx": home.x, "hy": home.y, "x": home.x, "y": home.y, "arm": 0.0, "fly": false, "pts": 50})
		Pat.GHOSTS:
			for i in 36:
				var d := 1.0 if i % 2 == 0 else -1.0
				enemies.append({
					"kind": 12, "x": randf_range(60.0, 1220.0), "y": 100.0 + (i % 5) * 60.0,
					"vx": d * randf_range(40.0, 100.0), "ph": i * 1.3, "alpha": 1.0, "pts": 60,
				})
		Pat.FROGS:
			for r in 3:
				for c in 11:
					var at := Vector2(100.0 + c * 108.0, 100.0 + r * 75.0)
					enemies.append({"kind": 13, "x": at.x, "y": at.y, "from": at, "to": at, "jump": 1.0, "wait": randf_range(0.3, 2.5), "pts": 40})
		Pat.MESS:
			# um pouco de cada brinquedo, batendo nas paredes
			for i in 52:
				var d := 1.0 if randf() < 0.5 else -1.0
				enemies.append({
					"kind": [0, 1, 2, 3, 4, 6][i % 6], "x": randf_range(60.0, 1220.0), "y": randf_range(90.0, 340.0),
					"vx": d * randf_range(70.0, 170.0), "vy": randf_range(40.0, 100.0) * (1.0 if i % 2 == 0 else -1.0),
					"ph": randf() * TAU, "pts": 30,
				})
		Pat.GIANT:
			boss_max = 70 + 20 * cycle
			enemies.append({"kind": 14, "boss": true, "x": 640.0, "y": 185.0, "vx": 120.0, "hp": boss_max, "r": 70.0, "pts": 2000, "flash": 0.0})
			# escolta de robozinhos que entram na frente das bolinhas
			for r in 2:
				for c in 10:
					var d := 1.0 if r == 0 else -1.0
					enemies.append({"kind": 1, "guard": true, "x": 100.0 + c * 115.0 + r * 55.0, "y": 300.0 + r * 70.0, "vx": d * 90.0, "pts": 20})
	popup("Fase %d" % wave, Vector2(640, 300), Color(1, 0.95, 0.7))
	popup(WAVE_NAMES[pat], Vector2(640, 340), accent.lightened(0.3))


# --------------------------------------------------------------------- lógica

func tick(delta: float) -> void:
	fire_cd = maxf(0.0, fire_cd - delta)
	inv = maxf(0.0, inv - delta)
	_update_enemies(delta)
	_update_balls(delta)
	if dead_t > 0.0:
		dead_t -= delta
		info_text = "Fase %d  •  %s" % [wave, WAVE_NAMES[pat]]
		return
	if clear_t > 0.0:
		clear_t -= delta
		if clear_t <= 0.0:
			start_wave()
		return
	_update_player(delta)
	energy -= minf(1.8, 1.0 + 0.04 * wave) * (0.6 if pat == Pat.GIANT else 1.0) * delta
	if energy <= 0.0:
		_lose_life("Acabaram as pilhas!")
	_check_player_hit()
	info_text = "Fase %d  •  %s" % [wave, WAVE_NAMES[pat]]


func _update_player(delta: float) -> void:
	px = clampf(px + Input.get_axis("left", "right") * PLAYER_SPEED * delta, 40.0, 1240.0)
	if shooting() and fire_cd <= 0.0 and balls.size() < MAX_BALLS:
		balls.append({"x": px, "y": PLAYER_Y - 56.0, "c": shot_color % BALL_COLORS.size()})
		shot_color += 1
		fire_cd = FIRE_CD
		Game.sfx("shoot")


func _update_enemies(delta: float) -> void:
	wave_t += delta
	match pat:
		Pat.STREAM:
			for e in enemies:
				e["x"] = float(e["x"]) + 150.0 * wave_spd * delta
				if float(e["x"]) > 1340.0:
					e["x"] = -60.0
					e["base"] = minf(float(e["base"]) + 55.0, 520.0)
				e["y"] = float(e["base"]) + 60.0 * sin(float(e["x"]) * 0.012)
		Pat.MARCH:
			march_x += march_dir * 70.0 * wave_spd * delta
			if march_x > 610.0 or march_x < 40.0:
				march_dir = -march_dir
				march_x = clampf(march_x, 40.0, 610.0)
				march_y = minf(march_y + 26.0, 398.0)
			for e in enemies:
				e["x"] = march_x + float(e["gx"])
				e["y"] = march_y + float(e["gy"]) + sin(time * 3.0 + float(e["gx"])) * 4.0
		Pat.ZIGZAG:
			for e in enemies:
				e["x"] = float(e["x"]) + float(e["vx"]) * wave_spd * delta
				if float(e["x"]) < 40.0 or float(e["x"]) > 1240.0:
					e["vx"] = -float(e["vx"])
					e["x"] = clampf(float(e["x"]), 40.0, 1240.0)
				e["y"] = float(e["y"]) + float(e["vy"]) * wave_spd * delta
				if float(e["y"]) > 590.0:
					e["y"] = 90.0
		Pat.RAIN:
			for e in enemies:
				e["y"] = float(e["y"]) + float(e["vy"]) * wave_spd * delta
				e["x"] = float(e["x"]) + sin(time * 2.0 + float(e["ph"])) * 30.0 * delta
				if float(e["y"]) > 700.0:
					e["y"] = -40.0
					e["x"] = randf_range(60.0, 1220.0)
		Pat.TOPS:
			var mid := Vector2(640.0 + sin(wave_t * 0.45 * wave_spd) * 300.0, minf(250.0 + wave_t * 5.0 * wave_spd, 420.0))
			for e in enemies:
				var a := float(e["ph"]) + wave_t * 1.3 * wave_spd * float(e["turn"])
				var p := mid + Vector2(cos(a), sin(a)) * float(e["radius"])
				e["x"] = p.x
				e["y"] = p.y
		Pat.PLANES:
			_update_planes(delta)
		Pat.BOUNCE:
			for e in enemies:
				e["x"] = float(e["x"]) + float(e["vx"]) * wave_spd * delta
				if float(e["x"]) < 40.0 or float(e["x"]) > 1240.0:
					e["vx"] = -float(e["vx"])
					e["x"] = clampf(float(e["x"]), 40.0, 1240.0)
				e["vy"] = float(e["vy"]) + BOUNCE_GRAVITY * delta
				e["y"] = float(e["y"]) + float(e["vy"]) * delta
				if float(e["y"]) > BOUNCE_FLOOR:
					e["y"] = BOUNCE_FLOOR
					e["vy"] = -randf_range(540.0, 650.0)
		Pat.BOSS, Pat.GIANT:
			_update_boss(delta)
		Pat.TRAIN:
			for e in enemies:
				e["d"] = float(e["d"]) + 185.0 * wave_spd * delta
				var at := _rail(float(e["d"]))
				e["x"] = at.x
				e["y"] = at.y
		Pat.YOYO:
			# o barbante vai ficando mais comprido com o tempo
			var reach := minf(260.0 + wave_t * 9.0, 540.0)
			for e in enemies:
				var swing := 0.5 - 0.5 * cos(wave_t * 1.7 * wave_spd + float(e["ph"]))
				e["x"] = float(e["hx"]) + sin(wave_t * 0.6) * 45.0
				e["y"] = 90.0 + swing * reach
		Pat.BALLOONS:
			for e in enemies:
				_bounce_x(e, delta)
				var sink := 16.0 if e["big"] else 30.0
				e["y"] = float(e["y"]) + (sink + sin(time * 2.5 + float(e["ph"])) * 45.0) * wave_spd * delta
				if float(e["y"]) > 640.0:
					e["y"] = 90.0
		Pat.ROCKETS:
			_update_rockets(delta)
		Pat.GHOSTS:
			for e in enemies:
				_bounce_x(e, delta)
				e["y"] = float(e["y"]) + (14.0 + sin(time * 1.5 + float(e["ph"])) * 40.0) * wave_spd * delta
				if float(e["y"]) > 640.0:
					e["y"] = 90.0
				e["alpha"] = clampf(0.55 + sin(wave_t * 1.6 + float(e["ph"])) * 0.9, 0.08, 1.0)
		Pat.FROGS:
			_update_frogs(delta)
		Pat.MESS:
			var floor_y := minf(430.0 + wave_t * 7.0, 640.0)
			for e in enemies:
				_bounce_x(e, delta)
				e["y"] = float(e["y"]) + float(e["vy"]) * wave_spd * delta
				if float(e["y"]) < 90.0 or float(e["y"]) > floor_y:
					e["vy"] = -float(e["vy"])
					e["y"] = clampf(float(e["y"]), 90.0, floor_y)


func _bounce_x(e: Dictionary, delta: float) -> void:
	e["x"] = float(e["x"]) + float(e["vx"]) * wave_spd * delta
	if float(e["x"]) < 40.0 or float(e["x"]) > 1240.0:
		e["vx"] = -float(e["vx"])
		e["x"] = clampf(float(e["x"]), 40.0, 1240.0)


## Ponto do trilho em zigue-zague depois de `d` pixels; ao chegar embaixo, o trem volta ao alto.
func _rail(d: float) -> Vector2:
	if d < 0.0:
		return Vector2(60.0 + d, 100.0)
	var leg := RAIL + RAIL_DROP
	var row := int(d / leg) % 9
	var f := fmod(d, leg)
	var along := minf(f, RAIL)
	var x := 60.0 + along if row % 2 == 0 else 1220.0 - along
	return Vector2(x, 100.0 + row * RAIL_DROP + maxf(0.0, f - RAIL))


## Um foguete por vez pisca, mira no jogador e dispara em linha reta.
func _update_rockets(delta: float) -> void:
	spawn_t -= delta
	if spawn_t <= 0.0:
		spawn_t = 0.75 / wave_spd
		var parked := enemies.filter(func(e: Dictionary) -> bool: return not e["fly"] and float(e["arm"]) <= 0.0)
		if not parked.is_empty() and dead_t <= 0.0:
			parked.shuffle()
			for chosen: Dictionary in parked.slice(0, 2):
				chosen["arm"] = 0.9
	for e in enemies:
		if e["fly"]:
			e["y"] = float(e["y"]) + 540.0 * wave_spd * delta
			if float(e["y"]) > 740.0:
				e["fly"] = false
				e["x"] = e["hx"]
				e["y"] = -50.0
		elif float(e["arm"]) > 0.0:
			e["arm"] = float(e["arm"]) - delta
			e["x"] = move_toward(float(e["x"]), px, 330.0 * delta)
			if float(e["arm"]) <= 0.0:
				e["fly"] = true
		else:
			e["x"] = move_toward(float(e["x"]), float(e["hx"]), 300.0 * delta)
			e["y"] = move_toward(float(e["y"]), float(e["hy"]), 240.0 * delta)


## Os sapos esperam um pouco e pulam na direção do jogador, descendo aos poucos.
func _update_frogs(delta: float) -> void:
	for e in enemies:
		if float(e["jump"]) >= 1.0:
			e["wait"] = float(e["wait"]) - delta
			if float(e["wait"]) <= 0.0:
				var from := Vector2(float(e["x"]), float(e["y"]))
				var hop := signf(px - from.x) * randf_range(-40.0, 150.0) + randf_range(-110.0, 110.0)
				var to := Vector2(clampf(from.x + hop, 50.0, 1230.0), from.y + randf_range(20.0, 75.0))
				if to.y > 630.0:
					to.y = 100.0
				e["from"] = from
				e["to"] = to
				e["jump"] = 0.0
		else:
			e["jump"] = minf(1.0, float(e["jump"]) + delta * 1.5 * wave_spd)
			var k := float(e["jump"])
			var at: Vector2 = Vector2(e["from"]).lerp(e["to"], k)
			e["x"] = at.x
			e["y"] = at.y - sin(k * PI) * 80.0
			if k >= 1.0:
				e["wait"] = randf_range(0.5, 2.0) / wave_spd


## Os aviõezinhos esperam em formação e, de tempos em tempos, um mergulha em direção ao jogador.
func _update_planes(delta: float) -> void:
	var sway := sin(wave_t * 0.9) * 150.0
	spawn_t -= delta
	if spawn_t <= 0.0:
		spawn_t = 1.1 / wave_spd
		var waiting := enemies.filter(func(e: Dictionary) -> bool: return not e["dive"])
		if not waiting.is_empty() and dead_t <= 0.0:
			var diver: Dictionary = waiting.pick_random()
			diver["dive"] = true
			diver["vx"] = clampf((px - float(diver["x"])) / 1.4, -300.0, 300.0)
	for e in enemies:
		if e["dive"]:
			e["x"] = float(e["x"]) + float(e["vx"]) * delta
			e["y"] = float(e["y"]) + 320.0 * wave_spd * delta
			if float(e["y"]) > 730.0:
				e["dive"] = false
				e["y"] = -40.0
		else:
			# quem voltou de um mergulho desce do teto até o seu lugar
			e["x"] = move_toward(float(e["x"]), float(e["hx"]) + sway, 420.0 * delta)
			e["y"] = move_toward(float(e["y"]), float(e["hy"]), 260.0 * delta)


## Os chefes andam de um lado ao outro atacando: a Caixa lança brinquedos, o Robô atira engrenagens.
func _update_boss(delta: float) -> void:
	spawn_t -= delta
	var launch := spawn_t <= 0.0 and dead_t <= 0.0
	var boss := {}
	for i in range(enemies.size() - 1, -1, -1):
		var e := enemies[i]
		if e.has("boss"):
			boss = e
			e["flash"] = maxf(0.0, float(e["flash"]) - delta)
			# com metade da resistência o chefe fica nervoso
			var rage := 1.5 if float(e["hp"]) < boss_max * 0.5 else 1.0
			e["x"] = float(e["x"]) + float(e["vx"]) * wave_spd * rage * delta
			if float(e["x"]) < 100.0 or float(e["x"]) > 1180.0:
				e["vx"] = -float(e["vx"])
				e["x"] = clampf(float(e["x"]), 100.0, 1180.0)
		elif e.has("guard"):
			_bounce_x(e, delta)
			e["y"] = minf(float(e["y"]) + 4.0 * delta, 520.0)
		else:
			e["x"] = float(e["x"]) + float(e["vx"]) * delta
			e["y"] = float(e["y"]) + float(e["vy"]) * wave_spd * delta
			if float(e["y"]) > 730.0:
				enemies.remove_at(i)
	if not launch or boss.is_empty():
		return
	var giant := int(boss["kind"]) == 14
	spawn_t = (1.4 if giant else 1.3) / wave_spd
	if enemies.filter(func(e: Dictionary) -> bool: return not e.has("guard")).size() > 14:
		return
	var from := Vector2(float(boss["x"]), float(boss["y"]) + 50.0)
	var aim := clampf((px - from.x) / 2.0, -260.0, 260.0)
	if giant:
		var spread := 3 if float(boss["hp"]) < boss_max * 0.5 else 2
		for k in range(-spread, spread + 1):
			enemies.append({"kind": 15, "x": from.x, "y": from.y, "vx": aim + k * 120.0, "vy": 250.0, "r": 20.0, "pts": 10})
		Game.sfx("snap")
	else:
		enemies.append({
			"kind": [0, 1, 2, 3].pick_random(), "x": from.x, "y": from.y,
			"vx": aim * 0.8 + randf_range(-60.0, 60.0), "vy": randf_range(160.0, 220.0), "pts": 15,
		})
		Game.sfx("jump")


func _update_balls(delta: float) -> void:
	for i in range(balls.size() - 1, -1, -1):
		var bl := balls[i]
		bl["y"] = float(bl["y"]) - BALL_SPEED * delta
		if float(bl["y"]) < -20.0:
			balls.remove_at(i)
			continue
		var bpos := Vector2(float(bl["x"]), float(bl["y"]))
		for j in range(enemies.size() - 1, -1, -1):
			var e := enemies[j]
			if _solid(e) and bpos.distance_to(Vector2(float(e["x"]), float(e["y"]))) < float(e.get("r", 28.0)):
				_hit_enemy(j)
				balls.remove_at(i)
				break


## Uma meia fantasma quase invisível não pode ser acertada nem machuca.
func _solid(e: Dictionary) -> bool:
	return float(e.get("alpha", 1.0)) > 0.4


## Os chefes aguentam várias bolinhas; os outros caem com uma.
func _hit_enemy(j: int) -> void:
	var e := enemies[j]
	if int(e.get("hp", 1)) > 1:
		e["hp"] = int(e["hp"]) - 1
		e["flash"] = 0.1
		add_score(10)
		burst(Vector2(float(e["x"]), float(e["y"]) + 40.0), Color(1, 1, 1), 5, 180.0, 200.0)
		Game.sfx("land")
		return
	_kill_enemy(j)


func _kill_enemy(j: int) -> void:
	var e := enemies[j]
	var pos := Vector2(float(e["x"]), float(e["y"]))
	var pts := int(e["pts"]) + wave * 2
	add_score(pts)
	popup("+%d" % pts, pos + Vector2(0, -24), Color(1, 0.95, 0.6))
	var col: Color = TOY_COLORS[int(e["kind"])]
	burst(pos, col, 14, 240.0, 300.0)
	burst(pos, Color(1, 1, 1), 6, 160.0, 100.0)
	Game.sfx("boom")
	enemies.remove_at(j)
	if e.get("big", false):
		# balão grande estoura em dois pequenos e rápidos
		for side: float in [-1.0, 1.0]:
			enemies.append({
				"kind": 10, "x": pos.x + side * 24.0, "y": pos.y, "vx": side * randf_range(130.0, 190.0),
				"ph": randf() * TAU, "r": 24.0, "big": false, "tone": e["tone"], "pts": 40,
			})
	if e.has("boss"):
		# derrotado o chefe, o que ele lançou desmorona junto e sobra uma vida de presente
		for m in enemies:
			burst(Vector2(float(m["x"]), float(m["y"])), TOY_COLORS[int(m["kind"])], 10, 200.0, 300.0)
		enemies.clear()
		for i in 5:
			burst(pos + Vector2(randf_range(-60, 60), randf_range(-60, 60)), TOY_COLORS.pick_random(), 24, 320.0, 250.0)
		if lives < 3:
			lives += 1
			popup("Vida extra!", pos + Vector2(0, 40), Color(1.0, 0.6, 0.7))
	if enemies.is_empty():
		var bonus := 100 * wave + int(energy) * 10
		add_score(bonus)
		clear_t = 2.0
		popup("Fase completa! +%d" % bonus, Vector2(640, 320), Color(1, 0.9, 0.4))
		Game.sfx("win")


func _check_player_hit() -> void:
	if inv > 0.0:
		return
	var body := Vector2(px, PLAYER_Y - 20.0)
	for e in enemies:
		if _solid(e) and body.distance_to(Vector2(float(e["x"]), float(e["y"]))) < float(e.get("r", 28.0)) + 8.0:
			_lose_life("Pego pelos brinquedos!")
			return


func _lose_life(msg: String) -> void:
	lives -= 1
	var pos := Vector2(px, PLAYER_Y - 30.0)
	burst(pos, Color(1.0, 0.6, 0.2), 26, 300.0, 300.0)
	burst(pos, Color(1.0, 1.0, 0.6), 14, 200.0, 100.0)
	Game.sfx("hit")
	if lives <= 0:
		end_game("FIM DA BRINCADEIRA!", "Chegou até a fase %d" % wave)
		return
	popup(msg, Vector2(640, 320), Color(1, 0.6, 0.55))
	dead_t = 1.1
	inv = 3.0
	px = 640.0
	energy = maxf(energy, 70.0)
	balls.clear()


# ------------------------------------------------------------------- desenho

func _draw() -> void:
	draw_texture(fundo.get_texture(), Vector2.ZERO)
	for k in 7:
		var tw := 0.5 + 0.5 * sin(time * 2.0 + k)
		draw_circle(Vector2(930 + k * 31.0, 150 + (k * 47) % 190), 1.5 + tw, Color(1, 1, 1, 0.8))
	_draw_varal()
	if pat == Pat.TRAIN:
		for row in 9:
			var y := 118.0 + row * RAIL_DROP
			Arte.linha(self, Vector2(30, y), Vector2(1250, y), Color(0.8, 0.65, 0.45, 0.22), 4.0)
	for e in enemies:
		if int(e["kind"]) == 9:
			Arte.linha(self, Vector2(float(e["x"]), 0), Vector2(float(e["x"]), float(e["y"])), Color(1, 1, 1, 0.4), 2.0)
	for e in enemies:
		_draw_enemy(e)
	for bl in balls:
		Chars.ball(self, Vector2(float(bl["x"]), float(bl["y"])), 8.0, BALL_COLORS[int(bl["c"])])
	if dead_t <= 0.0 and not over:
		_draw_player()
	_draw_status()


func _draw_room(ci: CanvasItem) -> void:
	Gfx.vgrad(ci, Rect2(0, 0, 1280, 700), Color(0.2, 0.15, 0.4), Color(0.38, 0.25, 0.5))
	# papel de parede listrado, com estrelinhas
	for k in 16:
		ci.draw_rect(Rect2(k * 82.0, 0, 38, 690), Color(0.55, 0.4, 0.85, 0.09))
	Arte.textura(ci, Rect2(0, 0, 1280, 690), "tecido", 0.22)
	for k in 46:
		var e := Vector2(fposmod(k * 283.0, 1260.0) + 10.0, fposmod(k * 157.0, 520.0) + 60.0)
		var pts := PackedVector2Array()
		for i in 10:
			pts.append(e + Vector2.from_angle(i * TAU / 10.0 - PI / 2.0) * (7.0 if i % 2 == 0 else 3.0))
		ci.draw_colored_polygon(pts, Color(1.0, 0.9, 0.6, 0.13))
	# armário e estante na penumbra
	Gfx.panel(ci, Rect2(190, 540, 210, 150), Color(0.17, 0.11, 0.3), 10.0, 3.0, Color(0.26, 0.18, 0.42), 12.0)
	for k in 2:
		Gfx.panel(ci, Rect2(204, 556 + k * 66, 182, 54), Color(0.21, 0.14, 0.36), 7.0)
		ci.draw_circle(Vector2(295, 583 + k * 66), 6.0, Color(0.6, 0.5, 0.35))
	Gfx.panel(ci, Rect2(820, 590, 300, 14), Color(0.3, 0.2, 0.34), 4.0, 0.0, Color.WHITE, 10.0)
	for k in 11:
		var h := 40.0 + float((k * 37) % 34)
		var cor := Color.from_hsv(fposmod(k * 0.17, 1.0), 0.45, 0.42)
		Gfx.panel(ci, Rect2(836 + k * 25.0, 590 - h, 20, h), cor, 3.0)
	# papel de parede de bolinhas
	for r in 8:
		for c in 14:
			var o := 45.0 if r % 2 == 0 else 0.0
			Arte.bola(ci, Vector2(c * 100.0 + o, 60.0 + r * 85.0), 5.0, Color(1, 1, 1, 0.05))
	# luar entrando pela janela
	Arte.facho(ci, Vector2(1020, 250), 100.0, Vector2(720, 700), 230.0, Color(0.7, 0.78, 1.0, 0.2))
	# janela com lua
	Gfx.panel(ci, Rect2(900, 120, 240, 260), Color(0.08, 0.1, 0.3), 14.0, 8.0, Color(0.9, 0.8, 0.65), 14.0)
	Gfx.glow(ci, Vector2(1000, 210), 70.0, Color(1.0, 0.97, 0.8, 0.3), 5)
	Arte.bola(ci, Vector2(1000, 210), 30.0, Color(1.0, 0.97, 0.82))
	Arte.bola(ci, Vector2(990, 200), 8.0, Color(0.9, 0.88, 0.7))
	Arte.linha(ci, Vector2(1020, 120), Vector2(1020, 380), Color(0.9, 0.8, 0.65), 6.0)
	Arte.linha(ci, Vector2(900, 250), Vector2(1140, 250), Color(0.9, 0.8, 0.65), 6.0)
	# cortinas
	for lado: float in [-1.0, 1.0]:
		var x := 1020.0 + lado * 132.0
		for k in 3:
			var dx := lado * k * 15.0
			Arte.linha(ci, Vector2(x + dx, 104), Vector2(x + dx + lado * (8.0 + k * 6.0), 400), Color(0.66, 0.2, 0.36), 22.0)
		Arte.linha(ci, Vector2(x - lado * 4.0, 300), Vector2(x + lado * 40.0, 296), Color(1.0, 0.82, 0.4), 8.0)
	Arte.linha(ci, Vector2(860, 102), Vector2(1180, 102), Color(0.75, 0.55, 0.32), 10.0)
	# chão de madeira
	Gfx.vgrad(ci, Rect2(0, 690, 1280, 30), Color(0.62, 0.4, 0.25), Color(0.42, 0.26, 0.17))
	Arte.textura(ci, Rect2(0, 690, 1280, 30), "madeira", 0.9)
	Arte.caixa(ci, Rect2(0, 688, 1280, 4), Color(0.8, 0.6, 0.4))
	for k in 12:
		Arte.linha(ci, Vector2(k * 110.0, 692), Vector2(k * 110.0 + 20.0, 720), Color(0, 0, 0, 0.25), 2.0)
	# blocos de brinquedo
	_draw_block(ci, Vector2(70, 688), "A", Color(1.0, 0.45, 0.5))
	_draw_block(ci, Vector2(122, 688), "B", Color(0.4, 0.75, 1.0))
	_draw_block(ci, Vector2(96, 636), "C", Color(1.0, 0.85, 0.35))
	_draw_block(ci, Vector2(1190, 688), "1", Color(0.5, 0.85, 0.55))


## Varal de luzinhas piscando no alto do quarto.
func _draw_varal() -> void:
	var fio := PackedVector2Array()
	for i in 65:
		var x := i * 20.0
		fio.append(Vector2(x, 100.0 + absf(sin(x * PI / 320.0)) * 18.0))
	draw_polyline(fio, Color(0.1, 0.07, 0.18, 0.8), 2.0, true)
	for i in range(2, 64, 4):
		var p := fio[i] + Vector2(0, 7)
		var cor := Color.from_hsv(fposmod(i * 0.11, 1.0), 0.45, 1.0)
		var a := 0.55 + 0.45 * sin(time * 2.0 + i)
		RioArte.brilho(self, p, 22.0, Color(cor.r, cor.g, cor.b, 0.45 * a))
		RioArte.elipse(self, p, 3.5, 5.5, cor.darkened(0.35 * (1.0 - a)))


func _draw_block(ci: CanvasItem, base: Vector2, letter: String, col: Color) -> void:
	Gfx.panel(ci, Rect2(base.x - 24, base.y - 48, 48, 48), col, 6.0, 2.0, col.darkened(0.3), 6.0)
	Gfx.text(ci, letter, base + Vector2(0, -14), 30, Color(1, 1, 1, 0.9))


func _draw_enemy(e: Dictionary) -> void:
	var p := Vector2(float(e["x"]), float(e["y"]))
	if _solid(e):
		Gfx.glow(self, p, 34.0, Color(1, 1, 1, 0.12), 3)
	match int(e["kind"]):
		0:
			Chars.duck(self, p, 1.1, time)
		1:
			Chars.robot(self, p + Vector2(0, -2), 1.1, time)
		2:
			Chars.toy_car(self, p, 1.2, time)
		3:
			Chars.teddy(self, p, 1.15, time)
		4:
			Chars.spin_top(self, p, 1.1, time + float(e["ph"]))
		5:
			# o avião aponta para onde voa
			var angle := atan2(320.0, float(e["vx"])) if e.get("dive", false) else -PI * 0.5
			Chars.paper_plane(self, p, 1.15, angle)
		6:
			Chars.bouncy_ball(self, p, 22.0, float(e["x"]) * 0.03)
		7:
			Chars.jack_box(self, p, 1.0, time, float(e["flash"]) > 0.0)
		8:
			var row := int(float(e["d"]) / (RAIL + RAIL_DROP))
			Chars.wagon(self, p, 1.0, 1.0 if row % 2 == 0 else -1.0, e["engine"], int(e["tone"]), time)
		9:
			Chars.yoyo(self, p, 1.0, p.y * 0.05)
		10:
			Chars.balloon(self, p, float(e["r"]), int(e["tone"]))
		11:
			var blink := float(e["arm"]) > 0.0 and int(time * 14.0) % 2 == 0
			Chars.rocket(self, p, 1.0, e["fly"] or float(e["arm"]) > 0.0, blink, time)
		12:
			Chars.sock_ghost(self, p, 1.0, float(e["alpha"]), time + float(e["ph"]))
		13:
			Chars.frog(self, p, 1.1, float(e["jump"]) < 1.0)
		14:
			Chars.giant_robot(self, p, 1.0, time, float(e["flash"]) > 0.0)
		15:
			Chars.gear(self, p, 18.0, time * 8.0)


func _draw_player() -> void:
	if inv > 0.0 and fmod(time * 12.0, 2.0) < 1.0:
		return
	var y := PLAYER_Y
	Arte.bola(self, Vector2(px, y + 12.0), 34.0, Color(0, 0, 0, 0.18))
	Gfx.panel(self, Rect2(px - 11, y - 52, 22, 28), Color(0.95, 0.4, 0.45), 6.0, 2.0, Color(0.7, 0.2, 0.3))
	Arte.bola(self, Vector2(px, y - 54), 8.0, Color(1.0, 0.85, 0.3))
	Gfx.panel(self, Rect2(px - 36, y - 28, 72, 30), Color(0.35, 0.6, 1.0), 10.0, 3.0, Color(0.2, 0.35, 0.75), 8.0)
	Gfx.vgrad(self, Rect2(px - 30, y - 25, 60, 10), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0.0))
	Arte.bola(self, Vector2(px, y - 12), 6.0, Color(1.0, 0.85, 0.3))
	for s in [-1.0, 1.0]:
		var wp := Vector2(px + s * 24.0, y + 4.0)
		Arte.bola(self, wp, 11.0, Color(0.15, 0.15, 0.22))
		Arte.bola(self, wp, 5.0, Color(0.85, 0.85, 0.9))
	Gfx.glow(self, Vector2(px, y - 56), 30.0, Color(1.0, 0.9, 0.4, 0.25), 3)


func _draw_status() -> void:
	for i in 3:
		var col := Color(1.0, 0.35, 0.5) if i < lives else Color(1, 1, 1, 0.25)
		Gfx.heart(self, Vector2(40 + i * 38.0, 78), 30.0, col)
	var r := Rect2(440, 54, 400, 10)
	Gfx.panel(self, r, Color(0, 0, 0, 0.35), 5.0)
	var frac := clampf(energy / 100.0, 0.0, 1.0)
	var col2 := Color(0.45, 0.95, 0.4).lerp(Color(1.0, 0.3, 0.3), 1.0 - frac)
	if frac > 0.0:
		Gfx.panel(self, Rect2(r.position, Vector2(r.size.x * frac, r.size.y)), col2, 5.0)
	Gfx.text(self, "PILHAS", Vector2(430, 64), 14, Color(1, 1, 1, 0.8), HORIZONTAL_ALIGNMENT_RIGHT, 3)
	for e in enemies:
		if e.has("boss"):
			Gfx.panel(self, Rect2(440, 72, 400, 10), Color(0, 0, 0, 0.35), 5.0)
			Gfx.panel(self, Rect2(440, 72, 400.0 * float(e["hp"]) / boss_max, 10), TOY_COLORS[int(e["kind"])], 5.0)
			Gfx.text(self, "CHEFE", Vector2(430, 82), 14, Color(1, 1, 1, 0.8), HORIZONTAL_ALIGNMENT_RIGHT, 3)
