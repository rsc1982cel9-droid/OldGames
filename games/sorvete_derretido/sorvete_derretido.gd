extends Minigame
## Sorvete Derretido — inspirado em Frostbite.
## Um sorveteiro pula entre blocos de gelo flutuantes. Cada bloco novo vira uma bola de sorvete;
## com bolas suficientes, chegue à praia para montar o sorvete antes que o sol derreta tudo.

enum State { PLAY, DEAD, WON }

const LANE_Y: Array[float] = [650.0, 560.0, 470.0, 380.0, 290.0, 200.0]
const TOP_LANE := 5
const HOP_TIME := 0.24
const PLAYER_SPEED := 210.0
const WRAP_MIN := -100.0
const WRAP_LEN := 1480.0
const CONE_X := 150.0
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
var stand: Dictionary = {}
## Praia que reativa os blocos: a do lado oposto ao de onde a travessia começou.
var refresh_lane: int = TOP_LANE
var dead_msg: String = ""

var floes: Array[Dictionary] = []
var gulls: Array[Dictionary] = []
var gull_t: float = 4.0


func configure() -> void:
	game_id = "sorvete"
	accent = Color(0.35, 0.8, 1.0)
	touch_actions = ["left", "right", "up", "down"]


func setup() -> void:
	new_level()


func new_level() -> void:
	need = mini(8, 4 + level)
	scoops = 0
	build_floes()
	start_life()
	popup("Fase %d" % level, Vector2(640, 330), Color(1, 0.95, 0.7))


func build_floes() -> void:
	floes.clear()
	var width := maxf(110.0, 175.0 - 8.0 * level)
	for l in range(1, TOP_LANE):
		var dir := 1.0 if l % 2 == 0 else -1.0
		var spd := (60.0 + 16.0 * l + 8.0 * level) * dir
		var off := randf() * 370.0
		for k in 4:
			floes.append({
				"lane": l,
				"x": WRAP_MIN + off + k * 370.0,
				"w": width + randf_range(-10.0, 10.0),
				"vx": spd,
				"fresh": true,
			})


func start_life() -> void:
	state = State.PLAY
	lane = 0
	px = 640.0
	hopping = false
	stand = {}
	refresh_lane = TOP_LANE
	melt = 1.0
	gulls.clear()
	gull_t = 3.0
	_reset_floes()


# --------------------------------------------------------------------- lógica

func tick(delta: float) -> void:
	_move_floes(delta)
	_update_gulls(delta)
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
			facing = -1.0
			if int(state_t * 10.0) % 4 == 0:
				burst(Vector2(CONE_X, 120.0), SCOOP_COLORS[randi() % SCOOP_COLORS.size()], 4, 220.0, 260.0)
			if state_t <= 0.0:
				level += 1
				new_level()
	info_text = "Fase %d     Bolas %d / %d" % [level, scoops, need]


func _move_floes(delta: float) -> void:
	for f in floes:
		f["x"] = float(f["x"]) + float(f["vx"]) * delta
		if float(f["vx"]) > 0.0 and float(f["x"]) > WRAP_MIN + WRAP_LEN:
			f["x"] = float(f["x"]) - WRAP_LEN
		elif float(f["vx"]) < 0.0 and float(f["x"]) < WRAP_MIN:
			f["x"] = float(f["x"]) + WRAP_LEN


## Ao chegar na praia oposta à de partida, os blocos voltam a valer bola e o alvo inverte.
## Voltar para a mesma praia de onde saiu não reativa nada.
func _try_refresh() -> void:
	if lane != refresh_lane:
		return
	_reset_floes()
	refresh_lane = 0 if lane == TOP_LANE else TOP_LANE


## Todos os blocos voltam a valer bola de sorvete.
func _reset_floes() -> void:
	for f in floes:
		f["fresh"] = true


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
	if not stand.is_empty():
		px += float(stand["vx"]) * delta
	px += dir * PLAYER_SPEED * delta
	if not stand.is_empty():
		var half := float(stand["w"]) * 0.5 - 12.0
		px = clampf(px, float(stand["x"]) - half, float(stand["x"]) + half)
		if px < -8.0 or px > 1288.0:
			_lose("A correnteza levou você!", true)
			return
	else:
		px = clampf(px, 30.0, 1250.0)
	if Input.is_action_just_pressed("up") and lane < TOP_LANE:
		_start_hop(lane + 1)
	elif Input.is_action_just_pressed("down") and lane > 0:
		_start_hop(lane - 1)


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
		_try_refresh()
		if scoops >= need:
			state = State.WON
			state_t = 2.2
			var bonus := 300 + int(melt * 200.0)
			add_score(bonus)
			popup("Sorvete pronto! +%d" % bonus, Vector2(640, 300), Color(1, 0.9, 0.4))
			Game.sfx("win")
		else:
			popup("Faltam %d bolas!" % (need - scoops), pos + Vector2(0, -90), Color(1, 0.85, 0.5))
		return
	for f in floes:
		if int(f["lane"]) == lane and absf(px - float(f["x"])) <= float(f["w"]) * 0.5 + 4.0:
			stand = f
			if bool(f["fresh"]):
				# pisar num bloco gasta todos os blocos deste andar
				for g in floes:
					if int(g["lane"]) == lane:
						g["fresh"] = false
				if scoops < need:
					scoops += 1
					add_score(10)
					popup("+1 bola", pos + Vector2(0, -80), SCOOP_COLORS[(scoops - 1) % SCOOP_COLORS.size()])
					burst(pos, SCOOP_COLORS[(scoops - 1) % SCOOP_COLORS.size()], 10, 160.0, 200.0)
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


# ------------------------------------------------------------------- desenho

func _draw() -> void:
	_draw_background()
	_draw_waves_and_floes()
	_draw_shore()
	for g in gulls:
		_draw_gull(g)
	_draw_player()
	_draw_status()


func _draw_background() -> void:
	Gfx.vgrad(self, Rect2(0, 0, 1280, 190), Color(0.4, 0.75, 1.0), Color(0.85, 0.95, 1.0))
	# sol que esquenta conforme o sorvete derrete
	var heat := 1.0 - melt
	var sp := Vector2(1010, 100)
	Gfx.glow(self, sp, 150.0 + heat * 60.0, Color(1.0, 0.85, 0.3, 0.3 + heat * 0.3), 6)
	for k in 14:
		var a := time * 0.3 + k * TAU / 14.0
		draw_line(sp + Vector2(cos(a), sin(a)) * 52.0, sp + Vector2(cos(a), sin(a)) * (70.0 + heat * 14.0), Color(1.0, 0.9, 0.4, 0.8), 4.0, true)
	draw_circle(sp, 46.0, Color(1.0, 0.9, 0.35).lerp(Color(1.0, 0.55, 0.25), heat))
	draw_circle(sp + Vector2(-14, -14), 14.0, Color(1, 1, 1, 0.35))
	# nuvens
	for k in 3:
		var cx := fmod(k * 470.0 + time * (10.0 + k * 4.0), 1500.0) - 110.0
		var cy := 70.0 + k * 34.0
		draw_circle(Vector2(cx, cy), 26.0, Color(1, 1, 1, 0.85))
		draw_circle(Vector2(cx + 28, cy + 6), 22.0, Color(1, 1, 1, 0.85))
		draw_circle(Vector2(cx - 28, cy + 8), 20.0, Color(1, 1, 1, 0.85))
	# água
	Gfx.vgrad(self, Rect2(0, 190, 1280, 470), Color(0.25, 0.78, 0.92), Color(0.06, 0.4, 0.65))


func _draw_waves_and_floes() -> void:
	for l in range(1, TOP_LANE):
		var y := LANE_Y[l] + 26.0
		var pts := PackedVector2Array()
		for i in 42:
			pts.append(Vector2(i * 32.0, y + sin(time * 2.0 + i * 0.6 + l) * 3.0))
		draw_polyline(pts, Color(1, 1, 1, 0.22), 2.0)
	for f in floes:
		var x := float(f["x"])
		var w := float(f["w"])
		var y := LANE_Y[int(f["lane"])]
		var fresh := bool(f["fresh"])
		var top := Color(0.9, 0.98, 1.0) if fresh else Color(1.0, 0.72, 0.82)
		var side := Color(0.55, 0.82, 0.98) if fresh else Color(0.92, 0.5, 0.65)
		Gfx.panel(self, Rect2(x - w * 0.5 + 4, y + 8, w - 8, 24), Color(side.r, side.g, side.b, 0.55), 12.0)
		Gfx.panel(self, Rect2(x - w * 0.5, y - 3, w, 24), top, 12.0, 2.0, side, 8.0)
		Gfx.vgrad(self, Rect2(x - w * 0.5 + 8, y - 1, w - 16, 8), Color(1, 1, 1, 0.8), Color(1, 1, 1, 0.0))
		if fresh:
			var tw := 0.5 + 0.5 * sin(time * 4.0 + x * 0.05)
			draw_circle(Vector2(x + w * 0.25, y + 6), 2.5 * tw + 1.0, Color(1, 1, 1, 0.9))


func _draw_shore() -> void:
	# praia de cima (com o carrinho de sorvete)
	var top_y := LANE_Y[TOP_LANE]
	Gfx.vgrad(self, Rect2(0, top_y - 70, 1280, 100), Color(1.0, 0.9, 0.62), Color(0.93, 0.76, 0.5))
	draw_rect(Rect2(0, top_y + 26, 1280, 8), Color(1, 1, 1, 0.6))
	# guarda-sol
	draw_line(Vector2(560, top_y + 10), Vector2(560, top_y - 100), Color(0.85, 0.85, 0.9), 5.0)
	draw_colored_polygon(
		PackedVector2Array([Vector2(480, top_y - 90), Vector2(640, top_y - 90), Vector2(560, top_y - 135)]),
		Color(1.0, 0.45, 0.5)
	)
	draw_colored_polygon(
		PackedVector2Array([Vector2(533, top_y - 90), Vector2(587, top_y - 90), Vector2(560, top_y - 135)]),
		Color(1, 1, 1)
	)
	# sorvete em construção
	_draw_cone(Vector2(CONE_X, top_y + 8.0))
	# praia de baixo
	var by := LANE_Y[0]
	Gfx.vgrad(self, Rect2(0, by - 12, 1280, 90), Color(1.0, 0.9, 0.62), Color(0.88, 0.7, 0.45))
	draw_rect(Rect2(0, by - 16, 1280, 6), Color(1, 1, 1, 0.6))
	for k in 9:
		draw_circle(Vector2(90 + k * 150.0, by + 40 + (k % 3) * 8.0), 4.0, Color(1.0, 0.6, 0.6, 0.8))


func _draw_cone(base: Vector2) -> void:
	var tilt := 0.0
	if melt < 0.35:
		tilt = sin(time * 6.0) * (0.35 - melt) * 4.0
	draw_colored_polygon(
		PackedVector2Array([base + Vector2(-20, -52), base + Vector2(20, -52), base]), Color(0.9, 0.65, 0.32)
	)
	for k in 4:
		draw_line(base + Vector2(-16 + k * 9.0, -50), base + Vector2(-4 + k * 3.0, -6), Color(0.65, 0.42, 0.2), 1.5)
	var step := 64.0 / need
	for i in scoops:
		var c := base + Vector2(tilt * i * 0.5, -56.0 - i * step)
		var col := SCOOP_COLORS[i % SCOOP_COLORS.size()]
		draw_circle(c, 19.0, col)
		draw_circle(c + Vector2(-6, -6), 6.0, Color(1, 1, 1, 0.5))
		if melt < 0.4:
			draw_circle(c + Vector2(16, 14 + fmod(time * 40.0 + i * 9.0, 20.0)), 3.0, col)
	if scoops >= need:
		var top := base + Vector2(0, -56.0 - (need - 1) * step - 20.0)
		draw_circle(top, 6.5, Color(0.9, 0.15, 0.25))
		draw_line(top, top + Vector2(8, -14), Color(0.35, 0.55, 0.2), 2.0)
		Gfx.glow(self, top, 40.0, Color(1, 1, 0.6, 0.4), 4)


func _draw_gull(g: Dictionary) -> void:
	var p := Vector2(float(g["x"]), float(g["y"]))
	var d := float(g["dir"])
	var flap := sin(time * 12.0 + p.x * 0.02) * 20.0
	for side in [-1.0, 1.0]:
		draw_colored_polygon(
			PackedVector2Array([p + Vector2(-8, 0), p + Vector2(8, 0), p + Vector2(-d * 8.0 + side * 6.0, side * (14.0 + flap) - 18.0 * (1.0 if flap > 0 else 0.5))]),
			Color(0.96, 0.96, 0.98)
		)
	draw_circle(p, 13.0, Color(1, 1, 1))
	draw_circle(p + Vector2(d * 14.0, -4.0), 8.0, Color(1, 1, 1))
	draw_colored_polygon(
		PackedVector2Array([p + Vector2(d * 20.0, -6.0), p + Vector2(d * 31.0, -3.0), p + Vector2(d * 20.0, -1.0)]),
		Color(1.0, 0.6, 0.15)
	)
	draw_circle(p + Vector2(d * 16.0, -6.0), 1.8, Color(0.1, 0.1, 0.15))


func _draw_player() -> void:
	if state == State.DEAD:
		return
	var p := Vector2(px, _py())
	var arc := sin(hop_t * PI) if hopping else 0.0
	draw_circle(Vector2(px, LANE_Y[lane] + 4.0), 18.0 - arc * 6.0, Color(0, 0, 0, 0.18))
	Chars.scooper(self, p, facing, time, 0.75, arc)


func _draw_status() -> void:
	for i in 3:
		var col := Color(1.0, 0.35, 0.5) if i < lives else Color(1, 1, 1, 0.25)
		Gfx.heart(self, Vector2(40 + i * 38.0, 78), 30.0, col)
	var r := Rect2(440, 54, 400, 10)
	Gfx.panel(self, r, Color(0, 0, 0, 0.35), 5.0)
	var col2 := Color(1.0, 0.75, 0.3).lerp(Color(1.0, 0.25, 0.25), 1.0 - clampf(melt, 0.0, 1.0))
	if melt > 0.0:
		Gfx.panel(self, Rect2(r.position, Vector2(r.size.x * melt, r.size.y)), col2, 5.0)
