extends Minigame
## Invasão dos Brinquedos — inspirado em Megamania.
## À noite, os brinquedos do quarto ganharam vida! Defenda-se com seu lança-bolinhas,
## elimine cada onda e não deixe as pilhas acabarem.

enum Pat { STREAM, MARCH, ZIGZAG, RAIN }

const PLAYER_Y := 650.0
const PLAYER_SPEED := 440.0
const BALL_SPEED := 720.0
const MAX_BALLS := 2
const FIRE_CD := 0.2
const WAVE_NAMES: Array[String] = ["Patinhos de borracha", "Robôs marchando", "Carrinhos malucos", "Chuva de ursinhos"]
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
var dead_t: float = 0.0
var clear_t: float = 0.0
var march_x: float = 250.0
var march_y: float = 110.0
var march_dir: float = 1.0
var shot_color: int = 0


func configure() -> void:
	game_id = "brinquedos"
	accent = Color(1.0, 0.8, 0.25)
	touch_actions = ["left", "right", "action"]
	touch_labels = {"action": "ATIRAR"}


func setup() -> void:
	start_wave()


func start_wave() -> void:
	wave += 1
	pat = (wave - 1) % 4
	wave_spd = 1.0 + 0.1 * floorf((wave - 1) / 4.0)
	energy = 100.0
	enemies.clear()
	balls.clear()
	clear_t = 0.0
	match pat:
		Pat.STREAM:
			for i in 12:
				enemies.append({"kind": 0, "x": -60.0 - i * 85.0, "y": 150.0, "base": 150.0, "pts": 30})
		Pat.MARCH:
			march_x = 250.0
			march_y = 110.0
			march_dir = 1.0
			for r in 3:
				for c in 5:
					enemies.append({"kind": 1, "gx": c * 110.0, "gy": r * 80.0, "x": 0.0, "y": 0.0, "pts": 20})
		Pat.ZIGZAG:
			for i in 10:
				var d := 1.0 if randf() < 0.5 else -1.0
				enemies.append({
					"kind": 2, "x": randf_range(60.0, 1220.0), "y": randf_range(100.0, 300.0),
					"vx": d * randf_range(120.0, 220.0), "vy": randf_range(25.0, 45.0), "pts": 40,
				})
		Pat.RAIN:
			for i in 12:
				enemies.append({
					"kind": 3, "x": 60.0 + i * 100.0, "y": -randf() * 500.0 - 40.0,
					"vy": randf_range(70.0, 140.0), "ph": randf() * TAU, "pts": 30,
				})
	popup("Onda %d" % wave, Vector2(640, 300), Color(1, 0.95, 0.7))
	popup(WAVE_NAMES[pat], Vector2(640, 340), accent.lightened(0.3))


# --------------------------------------------------------------------- lógica

func tick(delta: float) -> void:
	fire_cd = maxf(0.0, fire_cd - delta)
	inv = maxf(0.0, inv - delta)
	_update_enemies(delta)
	_update_balls(delta)
	if dead_t > 0.0:
		dead_t -= delta
		info_text = "Onda %d  •  %s" % [wave, WAVE_NAMES[pat]]
		return
	if clear_t > 0.0:
		clear_t -= delta
		if clear_t <= 0.0:
			start_wave()
		return
	_update_player(delta)
	energy -= (1.4 + 0.06 * wave) * delta
	if energy <= 0.0:
		_lose_life("Acabaram as pilhas!")
	_check_player_hit()
	info_text = "Onda %d  •  %s" % [wave, WAVE_NAMES[pat]]


func _update_player(delta: float) -> void:
	px = clampf(px + Input.get_axis("left", "right") * PLAYER_SPEED * delta, 40.0, 1240.0)
	if Input.is_action_pressed("action") and fire_cd <= 0.0 and balls.size() < MAX_BALLS:
		balls.append({"x": px, "y": PLAYER_Y - 56.0, "c": shot_color % BALL_COLORS.size()})
		shot_color += 1
		fire_cd = FIRE_CD
		Game.sfx("shoot")


func _update_enemies(delta: float) -> void:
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
			if march_x > 790.0 or march_x < 40.0:
				march_dir = -march_dir
				march_x = clampf(march_x, 40.0, 790.0)
				march_y = minf(march_y + 28.0, 430.0)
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
			if bpos.distance_to(Vector2(float(e["x"]), float(e["y"]))) < 28.0:
				_kill_enemy(j)
				balls.remove_at(i)
				break


func _kill_enemy(j: int) -> void:
	var e := enemies[j]
	var pos := Vector2(float(e["x"]), float(e["y"]))
	var pts := int(e["pts"]) + wave * 2
	add_score(pts)
	popup("+%d" % pts, pos + Vector2(0, -24), Color(1, 0.95, 0.6))
	var col: Color = [Color(1.0, 0.85, 0.2), Color(0.5, 0.7, 1.0), Color(1.0, 0.4, 0.4), Color(0.8, 0.55, 0.35)][int(e["kind"])]
	burst(pos, col, 14, 240.0, 300.0)
	burst(pos, Color(1, 1, 1), 6, 160.0, 100.0)
	Game.sfx("boom")
	enemies.remove_at(j)
	if enemies.is_empty():
		var bonus := 100 * wave + int(energy) * 10
		add_score(bonus)
		clear_t = 2.0
		popup("Onda limpa! +%d" % bonus, Vector2(640, 320), Color(1, 0.9, 0.4))
		Game.sfx("win")


func _check_player_hit() -> void:
	if inv > 0.0:
		return
	var body := Vector2(px, PLAYER_Y - 20.0)
	for e in enemies:
		if body.distance_to(Vector2(float(e["x"]), float(e["y"]))) < 36.0:
			_lose_life("Pego pelos brinquedos!")
			return


func _lose_life(msg: String) -> void:
	lives -= 1
	var pos := Vector2(px, PLAYER_Y - 30.0)
	burst(pos, Color(1.0, 0.6, 0.2), 26, 300.0, 300.0)
	burst(pos, Color(1.0, 1.0, 0.6), 14, 200.0, 100.0)
	Game.sfx("hit")
	if lives <= 0:
		end_game("FIM DA BRINCADEIRA!", "Chegou até a onda %d" % wave)
		return
	popup(msg, Vector2(640, 320), Color(1, 0.6, 0.55))
	dead_t = 1.1
	inv = 3.0
	px = 640.0
	energy = maxf(energy, 70.0)
	balls.clear()


# ------------------------------------------------------------------- desenho

func _draw() -> void:
	_draw_room()
	for e in enemies:
		_draw_enemy(e)
	for bl in balls:
		Chars.ball(self, Vector2(float(bl["x"]), float(bl["y"])), 8.0, BALL_COLORS[int(bl["c"])])
	if dead_t <= 0.0 and not over:
		_draw_player()
	_draw_status()


func _draw_room() -> void:
	Gfx.vgrad(self, Rect2(0, 0, 1280, 700), Color(0.2, 0.15, 0.4), Color(0.38, 0.25, 0.5))
	# papel de parede de bolinhas
	for r in 8:
		for c in 14:
			var o := 45.0 if r % 2 == 0 else 0.0
			draw_circle(Vector2(c * 100.0 + o, 60.0 + r * 85.0), 5.0, Color(1, 1, 1, 0.05))
	# janela com lua
	Gfx.panel(self, Rect2(900, 120, 240, 260), Color(0.08, 0.1, 0.3), 14.0, 8.0, Color(0.9, 0.8, 0.65), 14.0)
	Gfx.glow(self, Vector2(1000, 210), 70.0, Color(1.0, 0.97, 0.8, 0.3), 5)
	draw_circle(Vector2(1000, 210), 30.0, Color(1.0, 0.97, 0.82))
	draw_circle(Vector2(990, 200), 8.0, Color(0.9, 0.88, 0.7))
	for k in 7:
		var tw := 0.5 + 0.5 * sin(time * 2.0 + k)
		draw_circle(Vector2(930 + k * 31.0, 150 + (k * 47) % 190), 1.5 + tw, Color(1, 1, 1, 0.8))
	draw_line(Vector2(1020, 120), Vector2(1020, 380), Color(0.9, 0.8, 0.65), 6.0)
	draw_line(Vector2(900, 250), Vector2(1140, 250), Color(0.9, 0.8, 0.65), 6.0)
	# chão de madeira
	Gfx.vgrad(self, Rect2(0, 690, 1280, 30), Color(0.62, 0.4, 0.25), Color(0.42, 0.26, 0.17))
	draw_rect(Rect2(0, 688, 1280, 4), Color(0.8, 0.6, 0.4))
	for k in 12:
		draw_line(Vector2(k * 110.0, 692), Vector2(k * 110.0 + 20.0, 720), Color(0, 0, 0, 0.25), 2.0)
	# blocos de brinquedo
	_draw_block(Vector2(70, 688), "A", Color(1.0, 0.45, 0.5))
	_draw_block(Vector2(122, 688), "B", Color(0.4, 0.75, 1.0))
	_draw_block(Vector2(96, 636), "C", Color(1.0, 0.85, 0.35))
	_draw_block(Vector2(1190, 688), "1", Color(0.5, 0.85, 0.55))


func _draw_block(base: Vector2, letter: String, col: Color) -> void:
	Gfx.panel(self, Rect2(base.x - 24, base.y - 48, 48, 48), col, 6.0, 2.0, col.darkened(0.3), 6.0)
	Gfx.text(self, letter, base + Vector2(0, -14), 30, Color(1, 1, 1, 0.9))


func _draw_enemy(e: Dictionary) -> void:
	var p := Vector2(float(e["x"]), float(e["y"]))
	Gfx.glow(self, p, 34.0, Color(1, 1, 1, 0.12), 3)
	match int(e["kind"]):
		0:
			Chars.duck(self, p, 1.1, time)
		1:
			Chars.robot(self, p + Vector2(0, -2), 1.1, time)
		2:
			Chars.toy_car(self, p, 1.2, time)
		_:
			Chars.teddy(self, p, 1.15, time)


func _draw_player() -> void:
	if inv > 0.0 and fmod(time * 12.0, 2.0) < 1.0:
		return
	var y := PLAYER_Y
	draw_circle(Vector2(px, y + 12.0), 34.0, Color(0, 0, 0, 0.18))
	Gfx.panel(self, Rect2(px - 11, y - 52, 22, 28), Color(0.95, 0.4, 0.45), 6.0, 2.0, Color(0.7, 0.2, 0.3))
	draw_circle(Vector2(px, y - 54), 8.0, Color(1.0, 0.85, 0.3))
	Gfx.panel(self, Rect2(px - 36, y - 28, 72, 30), Color(0.35, 0.6, 1.0), 10.0, 3.0, Color(0.2, 0.35, 0.75), 8.0)
	Gfx.vgrad(self, Rect2(px - 30, y - 25, 60, 10), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0.0))
	draw_circle(Vector2(px, y - 12), 6.0, Color(1.0, 0.85, 0.3))
	for s in [-1.0, 1.0]:
		var wp := Vector2(px + s * 24.0, y + 4.0)
		draw_circle(wp, 11.0, Color(0.15, 0.15, 0.22))
		draw_circle(wp, 5.0, Color(0.85, 0.85, 0.9))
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
