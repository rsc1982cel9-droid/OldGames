extends Minigame
## Ratinho na Despensa — um ratinho junta migalhas entre as prateleiras, fugindo dos gatos.
## O queijo fedido assusta os gatos por alguns segundos; encostar num gato assustado o manda para o cesto.
##
## Dificuldade por fase: fase 1 tem 2 gatos, fase 2 tem 3, da fase 3 em diante são 4 gatos
## e aparecem ratoeiras (pule com Espaço). Os gatos ficam mais rápidos e o queijo dura menos.

enum State { READY, PLAY, DEAD, WON }

const COLS := 31
const ROWS := 15
const TILE := 40.0
const ORIGIN := Vector2(20, 96)
const HOME := Vector2i(15, 7)
const START := Vector2i(1, 13)
const DIRS: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
const ACTIONS: Array[String] = ["left", "right", "up", "down"]
const MOUSE_SPEED := 165.0
const JUMP_TIME := 0.5
const CHEESE_SPOTS: Array[Vector2i] = [Vector2i(1, 1), Vector2i(29, 1), Vector2i(29, 13), Vector2i(1, 7)]


## Personagem que anda de casa em casa no labirinto.
class Actor:
	var cell: Vector2i = Vector2i.ZERO
	var dir: Vector2i = Vector2i.ZERO
	var t: float = 0.0
	var face: float = 1.0

	func pos() -> Vector2:
		return ORIGIN + (Vector2(cell) + Vector2(dir) * t + Vector2(0.5, 0.5)) * TILE


class Cat extends Actor:
	var kind: int = 0
	var wait: float = 0.0
	var scared: bool = false
	var home_bound: bool = false


var state: State = State.READY
var state_t: float = 1.5
var level: int = 1
var lives: int = 3
var walls: PackedByteArray = PackedByteArray()
var crumbs: Dictionary = {}
var cheeses: Dictionary = {}
var traps: Array[Vector2i] = []
var crumbs_left: int = 0

var mouse: Actor = Actor.new()
var want: Vector2i = Vector2i.ZERO
var jump_t: float = 0.0
var walk_phase: float = 0.0
var cats: Array[Cat] = []
var power_t: float = 0.0
var eaten_chain: int = 0
var meow_t: float = 3.0
var crumb_alt: bool = false
var fundo: SubViewport


func configure() -> void:
	luz_cor = Color(1.0, 0.8, 0.45, 0.10)
	vinheta = 0.55
	game_id = "ratinho"
	accent = Color(1.0, 0.75, 0.25)
	touch_actions = ["left", "right", "up", "down", "action"]
	touch_labels = {"action": "PULAR"}


func setup() -> void:
	new_level()


# ------------------------------------------------------------------ labirinto

func _idx(c: Vector2i) -> int:
	return c.y * COLS + c.x


func _open(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < COLS and c.y < ROWS and walls[_idx(c)] == 0


func _inside(c: Vector2i) -> bool:
	return c.x > 0 and c.y > 0 and c.x < COLS - 1 and c.y < ROWS - 1


func _in_home(c: Vector2i) -> bool:
	return absi(c.x - HOME.x) <= 2 and absi(c.y - HOME.y) <= 1


## Sorteia um labirinto novo: corredores escavados e depois sem becos sem saída.
func _build_maze() -> void:
	walls.resize(COLS * ROWS)
	walls.fill(1)
	var stack: Array[Vector2i] = [START]
	walls[_idx(START)] = 0
	while not stack.is_empty():
		var c: Vector2i = stack.back()
		var opts: Array[Vector2i] = []
		for d in DIRS:
			var n := c + d * 2
			if _inside(n) and not _open(n):
				opts.append(d)
		if opts.is_empty():
			stack.pop_back()
			continue
		var pick: Vector2i = opts[randi() % opts.size()]
		walls[_idx(c + pick)] = 0
		walls[_idx(c + pick * 2)] = 0
		stack.append(c + pick * 2)
	for y in range(1, ROWS, 2):
		for x in range(1, COLS, 2):
			var c := Vector2i(x, y)
			var exits := 0
			var closed: Array[Vector2i] = []
			for d in DIRS:
				if _open(c + d):
					exits += 1
				elif _inside(c + d * 2):
					closed.append(d)
			if not closed.is_empty() and (exits < 2 or randf() < 0.12):
				walls[_idx(c + closed[randi() % closed.size()])] = 0
	for y in range(HOME.y - 1, HOME.y + 2):
		for x in range(HOME.x - 2, HOME.x + 3):
			walls[_idx(Vector2i(x, y))] = 0
	if fundo == null:
		fundo = Arte.assar(self, _draw_maze)
	else:
		Arte.reassar(fundo)


func new_level() -> void:
	_build_maze()
	crumbs.clear()
	cheeses.clear()
	traps.clear()
	for s in CHEESE_SPOTS:
		cheeses[s] = true
	var free: Array[Vector2i] = []
	for y in ROWS:
		for x in COLS:
			var c := Vector2i(x, y)
			if _open(c) and not _in_home(c) and not cheeses.has(c) and c != START:
				crumbs[c] = true
				free.append(c)
	if level >= 3:
		free.shuffle()
		var wanted := mini(8, level)
		for c in free:
			if traps.size() >= wanted:
				break
			var ok := (c - START).length() > 5.0
			for other in traps:
				if (c - other).length() < 5.0:
					ok = false
			if ok:
				traps.append(c)
				crumbs.erase(c)
	crumbs_left = crumbs.size()
	start_life()
	popup("Fase %d" % level, Vector2(640, 250), Color(1, 0.95, 0.7))
	var news := ""
	match level:
		2:
			news = "Chegou mais um gato!"
		3:
			news = "Cuidado com as ratoeiras! Pule com Espaço."
	if news != "":
		popup(news, Vector2(640, 300), Color(1.0, 0.8, 0.6))


func start_life() -> void:
	state = State.READY
	state_t = 1.6
	mouse.cell = START
	mouse.dir = Vector2i.ZERO
	mouse.t = 0.0
	mouse.face = 1.0
	want = Vector2i.ZERO
	jump_t = 0.0
	power_t = 0.0
	eaten_chain = 0
	meow_t = 2.0
	cats.clear()
	var count := clampi(level + 1, 2, 4)
	for i in count:
		var c := Cat.new()
		c.kind = i
		c.cell = HOME + Vector2i([0, -2, 2, -1][i], 0)
		c.wait = 1.0 + i * 3.0
		cats.append(c)


# --------------------------------------------------------------------- lógica

func tick(delta: float) -> void:
	match state:
		State.READY:
			state_t -= delta
			_read_input()
			if state_t <= 0.0:
				state = State.PLAY
		State.PLAY:
			_play(delta)
		State.DEAD:
			state_t -= delta
			if state_t <= 0.0:
				if lives <= 0:
					end_game("OS GATOS VENCERAM!", "Fase %d  •  %d migalhas restantes" % [level, crumbs_left])
				else:
					start_life()
		State.WON:
			state_t -= delta
			if state_t <= 0.0:
				level += 1
				new_level()
	info_text = "Fase %d     Migalhas %d" % [level, crumbs_left]


func _read_input() -> void:
	for i in 4:
		if Input.is_action_just_pressed(ACTIONS[i]):
			want = DIRS[i]
			return
	var held := DIRS.find(want)
	if held >= 0 and Input.is_action_pressed(ACTIONS[held]):
		return
	for i in 4:
		if Input.is_action_pressed(ACTIONS[i]):
			want = DIRS[i]
			return


func _play(delta: float) -> void:
	_read_input()
	if jump_t > 0.0:
		jump_t = maxf(0.0, jump_t - delta)
	elif Input.is_action_just_pressed("action"):
		jump_t = JUMP_TIME
		Game.sfx("jump")
	_move_mouse(MOUSE_SPEED * delta / TILE)
	if state != State.PLAY:
		return
	if power_t > 0.0:
		power_t -= delta
		if power_t <= 0.0:
			for c in cats:
				c.scared = false
	for c in cats:
		_move_cat(c, delta)
	_check_hits()
	meow_t -= delta
	if meow_t <= 0.0:
		meow_t = randf_range(2.5, 5.0)
		if power_t <= 0.0:
			Game.sfx("meow")


func _move_mouse(step: float) -> void:
	# dar meia-volta vale a qualquer momento, mesmo no meio do corredor
	if mouse.dir != Vector2i.ZERO and want == -mouse.dir:
		mouse.cell += mouse.dir
		mouse.dir = want
		mouse.t = 1.0 - mouse.t
	var guard := 0
	while step > 0.0 and guard < 4:
		guard += 1
		if mouse.t == 0.0:
			if want != Vector2i.ZERO and _open(mouse.cell + want):
				mouse.dir = want
			if mouse.dir == Vector2i.ZERO or not _open(mouse.cell + mouse.dir):
				mouse.dir = Vector2i.ZERO
				return
		if mouse.dir.x != 0:
			mouse.face = float(mouse.dir.x)
		var move := minf(step, 1.0 - mouse.t)
		mouse.t += move
		step -= move
		walk_phase += move * 7.0
		if mouse.t >= 0.999:
			mouse.cell += mouse.dir
			mouse.t = 0.0
			_enter(mouse.cell)
			if state != State.PLAY:
				return


func _enter(c: Vector2i) -> void:
	var p := ORIGIN + (Vector2(c) + Vector2(0.5, 0.5)) * TILE
	if crumbs.has(c):
		crumbs.erase(c)
		crumbs_left -= 1
		add_score(10)
		crumb_alt = not crumb_alt
		Game.sfx("crumb_a" if crumb_alt else "crumb_b")
	if cheeses.has(c):
		cheeses.erase(c)
		add_score(50)
		power_t = maxf(3.0, 8.0 - 0.6 * level)
		eaten_chain = 0
		for cat in cats:
			if not cat.home_bound:
				cat.scared = true
		popup("Queijo fedido!", Vector2(clampf(p.x, 130.0, 1150.0), p.y - 30.0), Color(1, 0.9, 0.35))
		Game.sfx("ready")
	if crumbs_left <= 0:
		state = State.WON
		state_t = 2.4
		var bonus := 200 + 100 * level
		add_score(bonus)
		popup("Despensa limpinha! +%d" % bonus, Vector2(640, 360), Color(1, 0.9, 0.4))
		Game.sfx("success")


## Distâncias em casas, a partir de `from`, para cada ponto do labirinto.
func _distances(from: Vector2i) -> PackedInt32Array:
	var dist := PackedInt32Array()
	dist.resize(COLS * ROWS)
	dist.fill(9999)
	if not _open(from):
		return dist
	dist[_idx(from)] = 0
	var queue: Array[Vector2i] = [from]
	var head := 0
	while head < queue.size():
		var c: Vector2i = queue[head]
		head += 1
		for d in DIRS:
			var n := c + d
			if _open(n) and dist[_idx(n)] > dist[_idx(c)] + 1:
				dist[_idx(n)] = dist[_idx(c)] + 1
				queue.append(n)
	return dist


## Cada gato caça de um jeito: o laranja vai direto, o cinza tenta chegar na frente,
## o preto só persegue de perto e o siamês guarda o queijo mais próximo do ratinho.
func _target_for(c: Cat) -> Vector2i:
	var prey := mouse.cell
	match c.kind:
		1:
			var ahead := prey
			for i in 4:
				if not _open(ahead + mouse.dir) or mouse.dir == Vector2i.ZERO:
					break
				ahead += mouse.dir
			return ahead
		2:
			if (prey - c.cell).length() > 8.0:
				var x := 1 + 2 * (randi() % 15)
				var y := 1 + 2 * (randi() % 7)
				return Vector2i(x, y)
		3:
			var best := prey
			var best_d := 1.0e9
			for spot: Vector2i in cheeses:
				var d := (spot - prey).length()
				if d < best_d:
					best_d = d
					best = spot
			if (prey - c.cell).length() > 6.0:
				return best
	return prey


func _choose_dir(c: Cat) -> void:
	var opts: Array[Vector2i] = []
	for d in DIRS:
		if _open(c.cell + d) and (c.home_bound or d != -c.dir):
			opts.append(d)
	if opts.is_empty():
		c.dir = -c.dir
		return
	var sloppy := maxf(0.05, 0.3 - 0.05 * level)
	if not c.home_bound and randf() < sloppy:
		c.dir = opts[randi() % opts.size()]
		return
	var flee := c.scared and not c.home_bound
	var goal := HOME if c.home_bound else (mouse.cell if flee else _target_for(c))
	var dist := _distances(goal)
	var best: Vector2i = opts[0]
	for d in opts:
		var here := dist[_idx(c.cell + d)]
		var there := dist[_idx(c.cell + best)]
		if (flee and here > there) or (not flee and here < there):
			best = d
	c.dir = best


func _cat_speed(c: Cat) -> float:
	if c.home_bound:
		return 320.0
	if c.scared:
		return 80.0
	return minf(155.0, 104.0 + 9.0 * level - 4.0 * c.kind)


func _move_cat(c: Cat, delta: float) -> void:
	if c.wait > 0.0:
		c.wait -= delta
		return
	var step := _cat_speed(c) * delta / TILE
	var guard := 0
	while step > 0.0 and guard < 4:
		guard += 1
		if c.t == 0.0:
			if c.home_bound and c.cell == HOME:
				c.home_bound = false
				c.scared = false
				c.dir = Vector2i.ZERO
				c.wait = 2.0
				return
			_choose_dir(c)
		if c.dir.x != 0:
			c.face = float(c.dir.x)
		var move := minf(step, 1.0 - c.t)
		c.t += move
		step -= move
		if c.t >= 0.999:
			c.cell += c.dir
			c.t = 0.0


func _check_hits() -> void:
	var mp := mouse.pos()
	if jump_t <= 0.0:
		for trap in traps:
			if mp.distance_to(ORIGIN + (Vector2(trap) + Vector2(0.5, 0.5)) * TILE) < 16.0:
				Game.sfx("snap")
				_lose("Pegou na ratoeira!")
				return
	for c in cats:
		if c.home_bound or mp.distance_to(c.pos()) > 26.0:
			continue
		if c.scared:
			c.scared = false
			c.home_bound = true
			eaten_chain += 1
			var pts := 150 * eaten_chain
			add_score(pts)
			popup("+%d" % pts, c.pos() + Vector2(0, -30), Color(0.6, 0.9, 1.0))
			Game.sfx("coin")
		else:
			Game.sfx("meow")
			_lose("O gato pegou você!")
			return


func _lose(msg: String) -> void:
	state = State.DEAD
	state_t = 1.5
	lives -= 1
	popup(msg, Vector2(640, 360), Color(1, 0.6, 0.55))
	burst(mouse.pos(), Color(0.8, 0.8, 0.85), 18, 220.0, 200.0)
	Game.sfx("hit")


# ------------------------------------------------------------------- desenho

func _draw() -> void:
	draw_texture(fundo.get_texture(), Vector2.ZERO)
	if state != State.DEAD:
		# lampião que acompanha o ratinho
		RioArte.brilho(self, mouse.pos(), 150.0 + sin(time * 7.0) * 5.0, Color(1.0, 0.82, 0.45, 0.26))
	for trap in traps:
		_draw_trap(ORIGIN + (Vector2(trap) + Vector2(0.5, 0.5)) * TILE)
	_draw_food()
	_draw_basket(ORIGIN + (Vector2(HOME) + Vector2(0.5, 0.5)) * TILE)
	for c in cats:
		_draw_cat(c)
	if state != State.DEAD:
		_draw_mouse()
	_draw_status()


func _draw_maze(ci: CanvasItem) -> void:
	Gfx.vgrad(ci, Rect2(0, 0, 1280, 720), Color(0.22, 0.14, 0.09), Color(0.11, 0.07, 0.06))
	Arte.textura(ci, Rect2(0, 0, 1280, 720), "madeira", 0.5)
	for y in ROWS:
		for x in COLS:
			var c := Vector2i(x, y)
			var r := Rect2(ORIGIN + Vector2(c) * TILE, Vector2(TILE, TILE))
			var p := r.position
			if _open(c):
				# ladrilhos de barro
				var tone := Color(0.60, 0.45, 0.31) if (x + y) % 2 == 0 else Color(0.55, 0.41, 0.28)
				ci.draw_rect(r, tone)
				Arte.textura(ci, r, "grao", 0.45, p)
				ci.draw_rect(r, Color(0, 0, 0, 0.14), false, 1.0)
				continue
			# prateleira de madeira com um pote, lata ou caixa
			ci.draw_rect(r, Color(0.50, 0.31, 0.15))
			Arte.textura(ci, r, "madeira", 0.9, p)
			Gfx.vgrad(ci, Rect2(p + Vector2(3, 3), Vector2(TILE - 6, TILE - 10)), Color(0.14, 0.07, 0.03, 0.75), Color(0.24, 0.13, 0.06, 0.45))
			ci.draw_rect(Rect2(p, Vector2(TILE, 2)), Color(1.0, 0.85, 0.6, 0.35))
			Gfx.vgrad(ci, Rect2(p + Vector2(0, TILE - 8), Vector2(TILE, 8)), Color(0.85, 0.6, 0.33), Color(0.5, 0.31, 0.15))
			var seed_v := (x * 7 + y * 13) % 5
			if seed_v < 4:
				RioArte.brilho(ci, p + Vector2(21, 31), 17.0, Color(0, 0, 0, 0.7))
			match seed_v:
				0:  # pote de geleia
					Gfx.panel(ci, Rect2(p + Vector2(10, 12), Vector2(20, 21)), Color(0.85, 0.24, 0.3), 6.0)
					Arte.caixa(ci, Rect2(p + Vector2(12, 7), Vector2(16, 6)), Color(0.95, 0.9, 0.78))
					ci.draw_rect(Rect2(p + Vector2(13, 19), Vector2(14, 8)), Color(0.97, 0.93, 0.8))
				1:  # lata
					Gfx.panel(ci, Rect2(p + Vector2(10, 13), Vector2(20, 20)), Color(0.6, 0.7, 0.82), 4.0)
					Arte.caixa(ci, Rect2(p + Vector2(10, 18), Vector2(20, 10)), Color(0.98, 0.76, 0.28))
					ci.draw_line(p + Vector2(14, 14), p + Vector2(14, 32), Color(1, 1, 1, 0.45), 2.0)
				2:  # garrafa e caixa de cereal
					Gfx.panel(ci, Rect2(p + Vector2(7, 14), Vector2(13, 19)), Color(0.28, 0.62, 0.42), 5.0)
					Arte.caixa(ci, Rect2(p + Vector2(11, 7), Vector2(5, 8)), Color(0.28, 0.6, 0.4))
					Gfx.panel(ci, Rect2(p + Vector2(22, 13), Vector2(12, 20)), Color(0.86, 0.5, 0.76), 2.0)
				3:  # cebola em cesto
					Arte.bola(ci, p + Vector2(20, 23), 11.0, Color(0.95, 0.78, 0.5))
					Arte.caixa(ci, Rect2(p + Vector2(8, 26), Vector2(24, 7)), Color(0.62, 0.44, 0.24))
	# sombra das prateleiras sobre o piso
	for y in ROWS:
		for x in COLS:
			var c := Vector2i(x, y)
			if not _open(c):
				continue
			var p := ORIGIN + Vector2(c) * TILE
			if not _open(c + Vector2i.UP):
				Gfx.vgrad(ci, Rect2(p, Vector2(TILE, 13)), Color(0, 0, 0, 0.45), Color(0, 0, 0, 0))
			if not _open(c + Vector2i.LEFT):
				Gfx.hgrad(ci, Rect2(p, Vector2(10, TILE)), Color(0, 0, 0, 0.35), Color(0, 0, 0, 0))


func _draw_food() -> void:
	for c: Vector2i in crumbs:
		var p := ORIGIN + (Vector2(c) + Vector2(0.5, 0.5)) * TILE
		var k := float((c.x * 5 + c.y * 3) % 4)
		Arte.bola(self, p + Vector2(k - 1.5, 1.5 - k), 4.0, Color(0.98, 0.83, 0.5))
		Arte.bola(self, p + Vector2(k - 3.0, 2.0 - k), 2.0, Color(0.85, 0.62, 0.3))
	for c: Vector2i in cheeses:
		var p := ORIGIN + (Vector2(c) + Vector2(0.5, 0.5)) * TILE
		var pulse := 1.0 + sin(time * 5.0) * 0.1
		Gfx.glow(self, p, 30.0 * pulse, Color(1.0, 0.85, 0.2, 0.45), 4)
		Arte.poli(self, 
			PackedVector2Array([p + Vector2(-14, 9) * pulse, p + Vector2(14, 9) * pulse, p + Vector2(14, -3) * pulse, p + Vector2(-14, 3) * pulse]),
			Color(1.0, 0.8, 0.2)
		)
		Arte.poli(self, 
			PackedVector2Array([p + Vector2(-14, 3) * pulse, p + Vector2(14, -3) * pulse, p + Vector2(6, -12) * pulse]), Color(1.0, 0.9, 0.45)
		)
		Arte.bola(self, p + Vector2(-5, 5), 2.5, Color(0.85, 0.6, 0.1))
		Arte.bola(self, p + Vector2(7, 3), 2.0, Color(0.85, 0.6, 0.1))


func _draw_basket(p: Vector2) -> void:
	Gfx.panel(self, Rect2(p + Vector2(-70, -4), Vector2(140, 30)), Color(0.6, 0.45, 0.2, 0.85), 14.0)
	Gfx.panel(self, Rect2(p + Vector2(-60, 0), Vector2(120, 14)), Color(0.75, 0.3, 0.35, 0.85), 7.0)


func _draw_trap(p: Vector2) -> void:
	Arte.caixa(self, Rect2(p + Vector2(-15, -10), Vector2(30, 20)), Color(0.82, 0.66, 0.4))
	Arte.caixa(self, Rect2(p + Vector2(-15, -10), Vector2(30, 20)), Color(0.45, 0.3, 0.15), false, 2.0)
	Arte.linha(self, p + Vector2(-11, -6), p + Vector2(11, -6), Color(0.8, 0.82, 0.88), 3.0)
	Arte.linha(self, p + Vector2(-11, -6), p + Vector2(-11, 3), Color(0.8, 0.82, 0.88), 2.0)
	Arte.linha(self, p + Vector2(11, -6), p + Vector2(11, 3), Color(0.8, 0.82, 0.88), 2.0)
	Arte.bola(self, p + Vector2(0, 3), 4.0, Color(1.0, 0.8, 0.2))


func _draw_cat(c: Cat) -> void:
	var p := c.pos()
	var colors: Array[Color] = [Color(0.95, 0.55, 0.2), Color(0.62, 0.64, 0.7), Color(0.18, 0.17, 0.22), Color(0.93, 0.85, 0.72)]
	var fur: Color = colors[c.kind]
	var dark := Color(0.35, 0.22, 0.16) if c.kind == 3 else fur.darkened(0.3)
	if c.scared:
		# nos últimos segundos o gato pisca, avisando que o medo está passando
		var blink := power_t < 2.0 and int(time * 8.0) % 2 == 0
		fur = Color(0.9, 0.95, 1.0) if blink else Color(0.45, 0.6, 0.95)
		dark = fur.darkened(0.25)
	var f := c.face
	if c.home_bound:
		# voltando para o cesto: só os olhos
		for side in [-1.0, 1.0]:
			Arte.bola(self, p + Vector2(side * 6.0, -3.0), 5.0, Color(1, 1, 1, 0.9))
			Arte.bola(self, p + Vector2(side * 6.0 + f * 2.0, -3.0), 2.0, Color(0.1, 0.1, 0.15))
		return
	var moving := c.wait <= 0.0
	var sw := sin(time * 14.0 + c.kind) * 4.0 if moving else 0.0
	Arte.bola(self, p + Vector2(0, 14), 13.0, Color(0, 0, 0, 0.18))
	var tail := p + Vector2(-f * 11.0, 6.0)
	Arte.linha(self, tail, tail + Vector2(-f * 8.0, -12.0 + sin(time * 5.0 + c.kind) * 4.0), dark, 4.0, true)
	for side in [-1.0, 1.0]:
		Arte.linha(self, p + Vector2(side * 7.0, 8.0), p + Vector2(side * 7.0 + sw * side, 16.0), dark, 5.0, true)
	Arte.bola(self, p + Vector2(0, 5), 12.0, fur)
	var head := p + Vector2(f * 3.0, -5.0)
	for side in [-1.0, 1.0]:
		Arte.poli(self, 
			PackedVector2Array([head + Vector2(side * 12.0, -3.0), head + Vector2(side * 10.0, -17.0), head + Vector2(side * 2.0, -9.0)]), dark
		)
	Arte.bola(self, head, 12.0, fur)
	for side in [-1.0, 1.0]:
		var eye := head + Vector2(side * 5.0, -2.0)
		if c.scared:
			Arte.bola(self, eye, 3.5, Color(1, 1, 1))
			Arte.bola(self, eye, 1.5, Color(0.1, 0.1, 0.15))
		else:
			Arte.bola(self, eye, 3.5, Color(0.75, 1.0, 0.3))
			Arte.linha(self, eye + Vector2(0, -3), eye + Vector2(0, 3), Color(0.1, 0.1, 0.1), 1.6)
		for k in 2:
			Arte.linha(self, head + Vector2(side * 6.0, 4.0 + k * 2.0), head + Vector2(side * 18.0, 2.0 + k * 5.0), Color(1, 1, 1, 0.6), 1.0, true)
	Arte.bola(self, head + Vector2(0, 3), 2.0, Color(1.0, 0.5, 0.6))
	if c.scared:
		draw_arc(head + Vector2(0, 8), 3.0, PI + 0.3, TAU - 0.3, 6, Color(0.1, 0.1, 0.2), 1.5)


func _draw_mouse() -> void:
	var p := mouse.pos()
	var f := mouse.face
	var arc := sin((1.0 - jump_t / JUMP_TIME) * PI) if jump_t > 0.0 else 0.0
	Arte.bola(self, p + Vector2(0, 13), 11.0 - arc * 4.0, Color(0, 0, 0, 0.22))
	p.y -= arc * 18.0
	var s := 1.0 + arc * 0.2
	var fur := Color(0.78, 0.76, 0.82)
	var pink := Color(1.0, 0.65, 0.72)
	var moving := mouse.dir != Vector2i.ZERO and state == State.PLAY
	var sw := sin(walk_phase * 2.0) * 4.0 if moving else 0.0
	# rabo ondulando
	var tail := PackedVector2Array()
	for i in 7:
		tail.append(p + Vector2(-f * (10.0 + i * 3.5), 7.0 + sin(walk_phase + i * 0.9) * 3.0) * s)
	draw_polyline(tail, pink, 2.5, true)
	for side in [-1.0, 1.0]:
		Arte.bola(self, p + Vector2(side * 6.0 + sw * side, 11.0) * s, 3.0, pink)
	Arte.bola(self, p + Vector2(-f * 3.0, 3.0) * s, 10.0 * s, fur)
	var head := p + Vector2(f * 6.0, -3.0) * s
	Arte.bola(self, head + Vector2(-f * 6.0, -9.0) * s, 6.5 * s, fur)
	Arte.bola(self, head + Vector2(-f * 6.0, -9.0) * s, 3.8 * s, pink)
	Arte.bola(self, head + Vector2(f * 3.0, -9.0) * s, 5.5 * s, fur)
	Arte.bola(self, head + Vector2(f * 3.0, -9.0) * s, 3.0 * s, pink)
	Arte.bola(self, head, 8.5 * s, fur)
	Arte.poli(self, 
		PackedVector2Array([head + Vector2(f * 5.0, -5.0) * s, head + Vector2(f * 14.0, 2.0) * s, head + Vector2(f * 4.0, 6.0) * s]), fur
	)
	Arte.bola(self, head + Vector2(f * 14.0, 2.0) * s, 2.5 * s, pink)
	Arte.bola(self, head + Vector2(f * 4.0, -2.0) * s, 2.0 * s, Color(0.1, 0.08, 0.1))


func _draw_status() -> void:
	for i in 3:
		var col := Color(1.0, 0.35, 0.5) if i < lives else Color(1, 1, 1, 0.25)
		Gfx.heart(self, Vector2(250 + i * 34.0, 32), 26.0, col)
	if power_t > 0.0 and state == State.PLAY:
		var full := maxf(3.0, 8.0 - 0.6 * level)
		Gfx.panel(self, Rect2(540, 72, 200, 10), Color(0, 0, 0, 0.45), 5.0)
		Gfx.panel(self, Rect2(540, 72, 200.0 * clampf(power_t / full, 0.0, 1.0), 10), Color(1.0, 0.82, 0.2), 5.0)
	if state == State.READY:
		Gfx.text(self, "Prepare-se!", Vector2(640, 500), 34, Color(1, 0.95, 0.75), HORIZONTAL_ALIGNMENT_CENTER, 8)
