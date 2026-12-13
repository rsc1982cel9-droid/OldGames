extends Minigame
## Robô Faxineiro — as visitas estão chegando e o robô Bolota precisa aspirar o tapete da sala,
## desviando do cachorro Biscoito, que corre no sentido contrário querendo brincar.
##
## O tapete tem quatro voltas. Só dá para trocar de volta nas quatro passagens (cima, baixo,
## esquerda e direita): aperte a seta para o lado em que quer ir antes de chegar nela.
## Fase 2: Biscoito fica esperto e troca de volta. Fase 3: o gato Mingau cochila no caminho.

enum State { READY, PLAY, DEAD, WON }

const CENTER := Vector2(640, 388)
const LANES := 4
## Meio tamanho da volta mais interna e distância entre voltas (0 = dentro, 3 = fora).
const HALF0 := Vector2(170, 106)
const HALF_STEP := Vector2(92, 58)
## Meia largura de cada passagem, em pixels.
const GAP_HALF := 46.0
const ACTIONS: Array[String] = ["left", "right", "up", "down"]
## Direção de cada ação, para saber se aponta para fora ou para dentro na passagem.
const DIRS: Array[Vector2] = [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]
const WANT_TIME := 0.7
const LANE_SPEED := 4.5
const ROBOT_SPEED := 175.0
const TURBO_SPEED := 285.0
const HIT_DIST := 34.0
const DUST_SPACING := 48.0


## Quem anda pelo tapete. `angle` é a posição na volta: cada quarto de TAU vai do meio de um lado
## ao meio do seguinte (0 = direita, depois baixo, esquerda e cima). `lane` é a volta atual (fracionária durante a troca).
class Runner:
	var angle: float = 0.0
	var lane: float = 3.0
	var goal: int = 3
	var spin: float = -1.0


var state: State = State.READY
var state_t: float = 2.6
var level: int = 1
var lives: int = 3
## Sujeirinhas: {"lane": int, "angle": float}
var dust: Array[Dictionary] = []
var fundo: SubViewport
var robot: Runner = Runner.new()
var dog: Runner = Runner.new()
var want: int = -1
var want_t: float = 0.0
var turbo: bool = false
var visit_t: float = 60.0
var bark_t: float = 2.0
var crumb_alt: bool = false
var cat_on: bool = false
var cat_lane: int = 0
var cat_angle: float = 0.0
var cat_t: float = 4.0


func configure() -> void:
	luz_cor = Color(1.0, 0.88, 0.6, 0.12)
	game_id = "robo"
	accent = Color(0.3, 0.9, 0.8)
	touch_actions = ["left", "right", "up", "down", "action"]
	touch_labels = {"action": "TURBO"}


func setup() -> void:
	fundo = Arte.assar(self, func(ci: CanvasItem) -> void:
		_draw_floor(ci)
		_draw_rug(ci))
	new_level()


func new_level() -> void:
	dust.clear()
	for lane in LANES:
		var count := int(_perimeter(lane) / DUST_SPACING)
		for i in count:
			dust.append({"lane": lane, "angle": TAU * (i + 0.5) / count})
	visit_t = 60.0
	start_life()
	popup("Fase %d" % level, Vector2(640, 330), Color(1, 0.95, 0.7))


func start_life() -> void:
	state = State.READY
	state_t = 2.6 if level == 1 and lives == 3 else 1.6
	# o robô começa embaixo e o cachorro em cima, correndo um na direção do outro
	robot.angle = PI * 0.5 + 0.4
	robot.lane = LANES - 1
	robot.goal = LANES - 1
	robot.spin = -1.0
	dog.angle = PI * 1.5 + 0.4
	dog.lane = LANES - 1
	dog.goal = LANES - 1
	dog.spin = 1.0
	want = -1
	want_t = 0.0
	turbo = false
	bark_t = 1.5
	cat_on = false
	cat_t = 5.0


# -------------------------------------------------------------------- tapete

func _half(lane: float) -> Vector2:
	return HALF0 + HALF_STEP * lane


## Trecho reto em que `angle` está: [início, fim, fração já percorrida].
func _leg(lane: float, angle: float) -> Array:
	var h := _half(lane)
	var d := fposmod(angle / (PI * 0.5), 4.0)
	var q := int(d) % 4
	var mids: Array[Vector2] = [Vector2(h.x, 0), Vector2(0, h.y), Vector2(-h.x, 0), Vector2(0, -h.y)]
	var corners: Array[Vector2] = [Vector2(h.x, h.y), Vector2(-h.x, h.y), Vector2(-h.x, -h.y), Vector2(h.x, -h.y)]
	var s := (d - floorf(d)) * (h.x + h.y)
	var first := h.y if q % 2 == 0 else h.x
	if s < first:
		return [mids[q], corners[q], s / first]
	return [corners[q], mids[(q + 1) % 4], (s - first) / (h.x + h.y - first)]


func _at(lane: float, angle: float) -> Vector2:
	var leg := _leg(lane, angle)
	return CENTER + Vector2(leg[0]).lerp(leg[1], leg[2])


func _perimeter(lane: float) -> float:
	var h := _half(lane)
	return 4.0 * (h.x + h.y)


## Avança `dist` pixels ao longo da volta. Devolve a passagem cruzada (0 a 3) ou -1.
func _advance(r: Runner, dist: float) -> int:
	var before := r.angle
	var after := before + r.spin * dist * TAU / _perimeter(r.lane)
	r.angle = fposmod(after, TAU)
	r.lane = move_toward(r.lane, float(r.goal), LANE_SPEED * dist / ROBOT_SPEED)
	var qa := floori(before / (PI * 0.5))
	var qb := floori(after / (PI * 0.5))
	if qa == qb:
		return -1
	return posmod(maxi(qa, qb), 4)


## Distância angular que `a` ainda precisa andar para chegar onde `b` está.
func _ahead(a: Runner, angle: float) -> float:
	return fposmod((angle - a.angle) * a.spin, TAU)


# --------------------------------------------------------------------- lógica

func tick(delta: float) -> void:
	match state:
		State.READY:
			state_t -= delta
			_read_input(delta)
			if state_t <= 0.0:
				state = State.PLAY
		State.PLAY:
			_play(delta)
		State.DEAD:
			state_t -= delta
			if state_t <= 0.0:
				if lives <= 0:
					end_game("A CASA VIROU BAGUNÇA!", "Fase %d  •  faltaram %d sujeirinhas" % [level, dust.size()])
				else:
					start_life()
		State.WON:
			state_t -= delta
			if state_t <= 0.0:
				level += 1
				new_level()
	info_text = "Fase %d     Visitas em %ds" % [level, ceili(visit_t)]


func _read_input(delta: float) -> void:
	want_t = maxf(0.0, want_t - delta)
	for i in 4:
		if Input.is_action_just_pressed(ACTIONS[i]) or Input.is_action_pressed(ACTIONS[i]):
			want = i
			want_t = WANT_TIME
			if Input.is_action_just_pressed(ACTIONS[i]):
				return


func _play(delta: float) -> void:
	_read_input(delta)
	visit_t = maxf(0.0, visit_t - delta)
	turbo = Input.is_action_pressed("action")
	var gate := _advance(robot, (TURBO_SPEED if turbo else ROBOT_SPEED) * delta)
	if gate >= 0:
		_robot_gate(gate)
	gate = _advance(dog, minf(225.0, 138.0 + 14.0 * level) * delta)
	if gate >= 0:
		_dog_gate()
	_collect()
	if state != State.PLAY:
		return
	_update_cat(delta)
	_check_hits()
	bark_t -= delta
	if bark_t <= 0.0:
		bark_t = randf_range(2.5, 4.5)
		Game.sfx("bark")


func _robot_gate(gate: int) -> void:
	if want_t <= 0.0:
		return
	var outward := Vector2.from_angle(gate * PI * 0.5)
	var side := int(roundf(DIRS[want].dot(outward)))
	var next := clampi(robot.goal + side, 0, LANES - 1)
	if side == 0 or next == robot.goal:
		return
	robot.goal = next
	want_t = 0.0
	Game.sfx("step")


## Biscoito só troca de volta quando o robô ainda está longe, para sempre dar tempo de reagir.
func _dog_gate() -> void:
	if level < 2 or _ahead(dog, robot.angle) < PI * 0.6:
		return
	var side := signi(robot.goal - dog.goal)
	if side != 0 and randf() < minf(0.85, 0.3 + 0.15 * level):
		dog.goal += side


func _collect() -> void:
	var rp := _at(robot.lane, robot.angle)
	for i in range(dust.size() - 1, -1, -1):
		var d: Dictionary = dust[i]
		if rp.distance_to(_at(float(d["lane"]), float(d["angle"]))) < 22.0:
			dust.remove_at(i)
			add_score(10)
			crumb_alt = not crumb_alt
			Game.sfx("crumb_a" if crumb_alt else "crumb_b")
	if dust.is_empty():
		state = State.WON
		state_t = 2.6
		var bonus := 200 + 100 * level + 10 * ceili(visit_t)
		add_score(bonus)
		popup("Tapete brilhando! +%d" % bonus, Vector2(640, 388), Color(1, 0.9, 0.4))
		Game.sfx("success")


func _update_cat(delta: float) -> void:
	if level < 3:
		return
	cat_t -= delta
	if cat_t > 0.0:
		return
	if cat_on:
		cat_on = false
		cat_t = 3.0
		return
	# escolhe um canto entre duas passagens, longe do robô
	var angle := PI * 0.25 + PI * 0.5 * (randi() % 4)
	var lane := randi() % LANES
	if _at(lane, angle).distance_to(_at(robot.lane, robot.angle)) < 260.0:
		cat_t = 0.3
		return
	cat_on = true
	cat_lane = lane
	cat_angle = angle
	cat_t = 8.0
	Game.sfx("meow")


## O gato pisca por um instante antes de deitar de vez; só então atrapalha.
func _cat_solid() -> bool:
	return cat_on and cat_t < 6.8


func _check_hits() -> void:
	var rp := _at(robot.lane, robot.angle)
	if rp.distance_to(_at(dog.lane, dog.angle)) < HIT_DIST:
		Game.sfx("bark")
		_lose("Biscoito virou o robô!")
	elif _cat_solid() and rp.distance_to(_at(cat_lane, cat_angle)) < HIT_DIST:
		Game.sfx("meow")
		_lose("Você acordou o Mingau!")


func _lose(msg: String) -> void:
	state = State.DEAD
	state_t = 1.6
	lives -= 1
	popup(msg, Vector2(640, 388), Color(1, 0.6, 0.55))
	burst(_at(robot.lane, robot.angle), Color(0.75, 0.68, 0.6), 30, 240.0, 120.0)
	Game.sfx("hit")


# ------------------------------------------------------------------- desenho

func _draw() -> void:
	draw_texture(fundo.get_texture(), Vector2.ZERO)
	# sol da janela entrando na sala
	var sol := 0.09 + sin(time * 0.5) * 0.02
	Arte.facho(self, Vector2(230, 0), 90.0, Vector2(560, 720), 190.0, Color(1.0, 0.93, 0.65, sol))
	Arte.facho(self, Vector2(470, 0), 40.0, Vector2(830, 720), 90.0, Color(1.0, 0.93, 0.65, sol * 0.8))
	for d in dust:
		var p := _at(float(d["lane"]), float(d["angle"]))
		Arte.bola(self, p, 4.5, Color(0.45, 0.36, 0.3))
		Arte.bola(self, p + Vector2(4, -3), 2.5, Color(0.55, 0.47, 0.4))
	if cat_on and (_cat_solid() or int(time * 8.0) % 2 == 0):
		_draw_cat(_at(cat_lane, cat_angle))
	_draw_dog()
	_draw_robot()
	_draw_status()


## Assoalho de tábuas com um sofá e um vaso nos cantos.
func _draw_floor(ci: CanvasItem) -> void:
	Arte.caixa(ci, Rect2(Vector2.ZERO, SCREEN), Color(0.66, 0.45, 0.26))
	for row in 15:
		for k in 6:
			var x := fposmod(k * 290.0 + row * 137.0, 1400.0) - 60.0
			var tom := float((row * 3 + k * 5) % 7) / 7.0
			ci.draw_rect(Rect2(x - 290.0, row * 48.0, 290, 48), Color(0.3, 0.14, 0.04, tom * 0.28))
	Arte.textura(ci, Rect2(Vector2.ZERO, SCREEN), "madeira", 0.85)
	for row in 15:
		var y := row * 48.0
		Arte.linha(ci, Vector2(0, y), Vector2(1280, y), Color(0.45, 0.29, 0.16), 2.0)
		for k in 5:
			var x := fposmod(k * 290.0 + row * 137.0, 1400.0) - 60.0
			Arte.linha(ci, Vector2(x, y), Vector2(x, y + 48.0), Color(0.45, 0.29, 0.16), 2.0)
	Gfx.panel(ci, Rect2(-30, 80, 150, 170), Color(0.25, 0.42, 0.62), 30.0, 0.0, Color.WHITE, 14.0)
	Gfx.panel(ci, Rect2(-20, 100, 105, 60), Color(0.34, 0.53, 0.74), 18.0)
	Gfx.panel(ci, Rect2(-20, 170, 105, 60), Color(0.34, 0.53, 0.74), 18.0)
	var pot := Vector2(1205, 140)
	for i in 7:
		var a := i * TAU / 7.0 + sin(time) * 0.05
		Arte.bola(ci, pot + Vector2(cos(a), sin(a)) * 40.0, 24.0, Color(0.2, 0.52, 0.28))
	Arte.bola(ci, pot, 34.0, Color(0.78, 0.4, 0.24))
	Arte.bola(ci, pot, 24.0, Color(0.3, 0.18, 0.1))


func _rug_rect(half: Vector2) -> Rect2:
	return Rect2(CENTER - half, half * 2.0)


## Tapete trançado: uma faixa por volta e cordões entre elas, abertos nas quatro passagens.
func _draw_rug(ci: CanvasItem) -> void:
	var outer := _rug_rect(_half(LANES - 0.45))
	var cream := Color(0.93, 0.85, 0.68)
	var wine := Color(0.55, 0.2, 0.28)
	# franjas nas pontas
	for i in 39:
		var y := outer.position.y + 8.0 + i * (outer.size.y - 16.0) / 38.0
		Arte.linha(ci, Vector2(outer.position.x - 14.0, y), Vector2(outer.position.x, y), cream, 4.0)
		Arte.linha(ci, Vector2(outer.end.x, y), Vector2(outer.end.x + 14.0, y), cream, 4.0)
	Arte.caixa(ci, Rect2(outer.position + Vector2(6, 10), outer.size), Color(0, 0, 0, 0.25))
	Arte.caixa(ci, outer, cream)
	var tones: Array[Color] = [Color(0.72, 0.86, 0.8), Color(0.95, 0.76, 0.66), Color(0.76, 0.82, 0.93), Color(0.96, 0.86, 0.58)]
	for lane in range(LANES - 1, -1, -1):
		Arte.caixa(ci, _rug_rect(_half(lane + 0.47)), tones[lane])
	Arte.caixa(ci, _rug_rect(_half(-0.5)), Color(0.66, 0.24, 0.3))
	for i in range(0, LANES - 1):
		var h := _half(i + 0.5)
		for sx: float in [-1.0, 1.0]:
			for sy: float in [-1.0, 1.0]:
				var cord := PackedVector2Array([
					CENTER + Vector2(sx * h.x, sy * GAP_HALF),
					CENTER + Vector2(sx * h.x, sy * h.y),
					CENTER + Vector2(sx * GAP_HALF, sy * h.y),
				])
				ci.draw_polyline(cord, wine, 8.0)
				Arte.bola(ci, cord[1], 4.0, wine)
	Arte.textura(ci, outer, "tecido", 0.55)
	Arte.textura(ci, outer, "grao", 0.3)
	RioArte.brilho(ci, CENTER, 150.0, Color(1.0, 0.92, 0.7, 0.18))
	Arte.caixa(ci, _rug_rect(_half(-0.5)), cream, false, 6.0)
	Arte.caixa(ci, outer, wine, false, 8.0)
	Gfx.text(ci, "LAR DOCE LAR", CENTER + Vector2(0, 8), 26, Color(0.98, 0.9, 0.72))


## Direção para onde o personagem está indo na tela.
func _heading(r: Runner) -> Vector2:
	var leg := _leg(r.lane, r.angle)
	return (Vector2(leg[1]) - Vector2(leg[0])).normalized() * r.spin


func _draw_robot() -> void:
	var p := _at(robot.lane, robot.angle)
	var f := _heading(robot)
	var tipped := state == State.DEAD
	Arte.bola(self, p + Vector2(2, 5), 19.0, Color(0, 0, 0, 0.25))
	if turbo and state == State.PLAY:
		for k in 3:
			Arte.bola(self, p - f * (24.0 + k * 10.0), 7.0 - k * 1.8, Color(1, 1, 1, 0.5 - k * 0.12))
	# escovas girando na frente
	for side: float in [-1.0, 1.0]:
		var hub := p + f * 12.0 + f.orthogonal() * side * 15.0
		for k in 3:
			var a := time * 14.0 * side + k * TAU / 3.0
			Arte.linha(self, hub, hub + Vector2(cos(a), sin(a)) * 9.0, Color(0.2, 0.22, 0.28), 2.0, true)
	Arte.bola(self, p, 18.0, Color(0.16, 0.55, 0.52))
	Arte.bola(self, p, 14.0, Color(0.3, 0.9, 0.8) if not tipped else Color(0.5, 0.55, 0.58))
	for side: float in [-1.0, 1.0]:
		var eye := p + f * 6.0 + f.orthogonal() * side * 5.0
		if tipped:
			Arte.linha(self, eye + Vector2(-3, -3), eye + Vector2(3, 3), Color(0.1, 0.1, 0.15), 2.0)
			Arte.linha(self, eye + Vector2(3, -3), eye + Vector2(-3, 3), Color(0.1, 0.1, 0.15), 2.0)
		else:
			Arte.bola(self, eye, 3.2, Color(0.08, 0.1, 0.18))
			Arte.bola(self, eye + f, 1.1, Color.WHITE)
	Arte.bola(self, p - f * 6.0, 3.0, Color(1.0, 0.45, 0.4))


func _draw_dog() -> void:
	var p := _at(dog.lane, dog.angle)
	var f := _heading(dog)
	var side_v := f.orthogonal()
	var run := sin(time * 16.0) if state == State.PLAY else 0.0
	var fur := Color(0.72, 0.46, 0.22)
	var dark := Color(0.4, 0.23, 0.12)
	Arte.bola(self, p + Vector2(2, 6), 18.0, Color(0, 0, 0, 0.22))
	for side: float in [-1.0, 1.0]:
		for end: float in [-1.0, 1.0]:
			Arte.bola(self, p + side_v * side * 12.0 + f * (end * 10.0 + run * 5.0 * side * end), 5.0, dark)
	var wag := side_v * sin(time * 12.0) * 8.0
	Arte.linha(self, p - f * 14.0, p - f * 28.0 + wag, fur, 6.0, true)
	Arte.bola(self, p - f * 7.0, 13.0, fur)
	Arte.bola(self, p + f * 2.0, 12.0, fur)
	var head := p + f * 15.0
	Arte.bola(self, head, 11.0, fur)
	for side: float in [-1.0, 1.0]:
		Arte.bola(self, head + side_v * side * 11.0 - f * 3.0, 6.0, dark)
		Arte.bola(self, head + side_v * side * 4.0 + f * 3.0, 2.3, Color(0.08, 0.05, 0.03))
	Arte.bola(self, head + f * 10.0, 4.0, Color(0.12, 0.08, 0.06))
	Arte.bola(self, p - f * 3.0 + side_v * 4.0, 5.0, Color(0.95, 0.9, 0.8))


func _draw_cat(p: Vector2) -> void:
	var fur := Color(0.62, 0.64, 0.72)
	var dark := fur.darkened(0.3)
	Arte.bola(self, p + Vector2(2, 4), 19.0, Color(0, 0, 0, 0.22))
	Arte.bola(self, p, 17.0 + sin(time * 3.0), fur)
	draw_arc(p, 17.0, 0.2, 2.6, 16, dark, 6.0, true)
	var head := p + Vector2(-7, -3)
	for side: float in [-1.0, 1.0]:
		Arte.poli(self, 
			PackedVector2Array([head + Vector2(side * 10.0, -2.0), head + Vector2(side * 9.0, -14.0), head + Vector2(side * 2.0, -8.0)]), dark
		)
	Arte.bola(self, head, 10.0, fur)
	for side: float in [-1.0, 1.0]:
		draw_arc(head + Vector2(side * 4.0, -1.0), 2.6, 0.2, PI - 0.2, 6, Color(0.1, 0.1, 0.15), 1.6)
	Arte.bola(self, head + Vector2(0, 3), 1.6, Color(1.0, 0.5, 0.6))
	Gfx.text(self, "z", p + Vector2(14, -18 - fposmod(time * 10.0, 14.0)), 18, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 4)


func _draw_status() -> void:
	for i in 3:
		var col := Color(1.0, 0.35, 0.5) if i < lives else Color(1, 1, 1, 0.25)
		Gfx.heart(self, Vector2(250 + i * 34.0, 32), 26.0, col)
	if state != State.READY:
		return
	var msg := "Prepare-se!"
	if lives == 3:
		match level:
			1:
				msg = "As visitas vêm aí! Aspire o tapete sem trombar no Biscoito."
			2:
				msg = "Biscoito aprendeu a trocar de volta!"
			3:
				msg = "O gato Mingau resolveu cochilar no tapete..."
	Gfx.text(self, msg, Vector2(640, 232), 28, Color(1, 0.97, 0.85), HORIZONTAL_ALIGNMENT_CENTER, 10)
	Gfx.text(self, "Nas passagens, aperte a seta para trocar de volta.  Espaço = turbo", Vector2(640, 544), 20, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 8)
