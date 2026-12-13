class_name Minigame
extends Node2D
## Classe base dos minijogos: HUD (pontos, recorde, menu), tela de fim, partículas, popups e controles de toque.
##
## Subclasses sobrescrevem:
##   configure() – define game_id, accent, touch_actions...
##   setup()     – prepara o jogo
##   tick(delta) – lógica por frame (não roda após o fim do jogo)
## e desenham o cenário em _draw().

const SCREEN := Vector2(1280, 720)
const MENU_PILL := Rect2(1160, 10, 100, 38)
const AGAIN_BTN := Rect2(380, 430, 260, 64)
const MENU_BTN := Rect2(660, 430, 240, 64)
const RESTART_DELAY := 0.9

var game_id: String = ""
var accent: Color = Color(1, 1, 1)
var score: int = 0
var over: bool = false
var over_title: String = "FIM DE JOGO"
var over_sub: String = ""
var new_record: bool = false
var info_text: String = ""
var touch_actions: Array[String] = ["left", "right", "action"]
var touch_labels: Dictionary = {}
var time: float = 0.0

var _hud_canvas: Control
var _fx_canvas: Node2D
var _over_time: float = 0.0
var _mouse_fire: bool = false
var _parts: Array[Dictionary] = []
var _pops: Array[Dictionary] = []


# ------------------------------------------------------------ para sobrescrever

func configure() -> void:
	pass


func setup() -> void:
	pass


func tick(_delta: float) -> void:
	pass


# ---------------------------------------------------------------------- ciclo

func _ready() -> void:
	configure()
	_fx_canvas = Node2D.new()
	_fx_canvas.z_index = 100
	add_child(_fx_canvas)
	_fx_canvas.draw.connect(_draw_fx)

	var hud := CanvasLayer.new()
	hud.layer = 5
	add_child(hud)
	_hud_canvas = Control.new()
	_hud_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(_hud_canvas)
	_hud_canvas.draw.connect(_draw_hud)

	var touch := TouchControls.new()
	touch.setup(touch_actions, touch_labels)
	add_child(touch)

	setup()


func _process(delta: float) -> void:
	time += delta
	if over:
		_over_time += delta
	else:
		tick(delta)
	_update_fx(delta)
	queue_redraw()
	_fx_canvas.queue_redraw()
	_hud_canvas.queue_redraw()


## Atirar: tecla de ação, botão na tela ou botão esquerdo do mouse.
func shooting() -> bool:
	return Input.is_action_pressed("action") or (_mouse_fire and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))


func _input(event: InputEvent) -> void:
	# cliques "imitados" por toque na tela não contam como mouse
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.device != InputEvent.DEVICE_ID_EMULATION:
		_mouse_fire = event.pressed and not MENU_PILL.has_point(event.position)
	if event is InputEventKey and event.pressed and not event.echo:
		var key: int = event.physical_keycode
		if key == KEY_ESCAPE:
			Game.go_menu()
		elif over and _over_time > RESTART_DELAY and key in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			restart()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var p: Vector2 = event.position
		if MENU_PILL.has_point(p):
			Game.go_menu()
		elif over and _over_time > RESTART_DELAY:
			if AGAIN_BTN.has_point(p):
				restart()
			elif MENU_BTN.has_point(p):
				Game.go_menu()


func restart() -> void:
	get_tree().reload_current_scene()


# ------------------------------------------------------------------ utilidades

func add_score(n: int) -> void:
	score += n


func end_game(title: String = "FIM DE JOGO", sub: String = "") -> void:
	if over:
		return
	over = true
	over_title = title
	over_sub = sub
	new_record = Game.submit_score(game_id, score)
	Game.sfx("lose")


## Explosão de partículas coloridas.
func burst(pos: Vector2, color: Color, count: int = 14, speed: float = 220.0, grav: float = 400.0) -> void:
	for i in count:
		var a := randf() * TAU
		var sp := speed * randf_range(0.3, 1.0)
		_parts.append({
			"p": pos,
			"v": Vector2(cos(a), sin(a)) * sp,
			"life": randf_range(0.4, 0.9),
			"max": 0.9,
			"c": color,
			"r": randf_range(2.5, 5.5),
			"g": grav,
		})


## Texto flutuante que sobe e some.
func popup(text: String, pos: Vector2, color: Color = Color.WHITE) -> void:
	_pops.append({"t": text, "p": pos, "life": 1.1, "c": color})


func _update_fx(delta: float) -> void:
	for i in range(_parts.size() - 1, -1, -1):
		var q: Dictionary = _parts[i]
		q["life"] = float(q["life"]) - delta
		if float(q["life"]) <= 0.0:
			_parts.remove_at(i)
			continue
		q["v"] = Vector2(q["v"]) + Vector2(0, float(q["g"])) * delta
		q["p"] = Vector2(q["p"]) + Vector2(q["v"]) * delta
	for i in range(_pops.size() - 1, -1, -1):
		var q: Dictionary = _pops[i]
		q["life"] = float(q["life"]) - delta
		if float(q["life"]) <= 0.0:
			_pops.remove_at(i)
			continue
		q["p"] = Vector2(q["p"]) + Vector2(0, -50) * delta


func _draw_fx() -> void:
	for q in _parts:
		var c: Color = q["c"]
		c.a = clampf(float(q["life"]) / float(q["max"]), 0.0, 1.0)
		_fx_canvas.draw_circle(q["p"], float(q["r"]), c)
	for q in _pops:
		var c: Color = q["c"]
		c.a = clampf(float(q["life"]) * 2.0, 0.0, 1.0)
		Gfx.text(_fx_canvas, q["t"], q["p"], 28, c, HORIZONTAL_ALIGNMENT_CENTER, 6)


# ------------------------------------------------------------------------ HUD

func _draw_hud() -> void:
	var c := _hud_canvas
	Gfx.vgrad(c, Rect2(0, 0, SCREEN.x, 64), Color(0, 0, 0, 0.5), Color(0, 0, 0, 0))
	Gfx.text(c, "PONTOS  %d" % score, Vector2(24, 38), 26, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, 5)
	if info_text != "":
		Gfx.text(c, info_text, Vector2(640, 38), 24, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 6)
	var best := maxi(Game.get_best(game_id), score)
	Gfx.text(c, "RECORDE  %d" % best, Vector2(1140, 38), 22, Color(1, 0.9, 0.5), HORIZONTAL_ALIGNMENT_RIGHT, 5)
	Gfx.panel(c, MENU_PILL, Color(1, 1, 1, 0.18), 19.0, 2.0, Color(1, 1, 1, 0.5))
	Gfx.text(c, "MENU", MENU_PILL.position + Vector2(50, 26), 20, Color.WHITE)
	if over:
		_draw_over(c)


func _draw_over(c: Control) -> void:
	c.draw_rect(Rect2(Vector2.ZERO, SCREEN), Color(0, 0, 0, 0.62))
	var panel := Rect2(340, 170, 600, 360)
	Gfx.panel(c, panel, Color(0.12, 0.11, 0.24, 0.96), 32.0, 3.0, accent, 30.0)
	Gfx.text(c, over_title, Vector2(640, 250), 54, accent.lightened(0.25), HORIZONTAL_ALIGNMENT_CENTER, 8)
	if over_sub != "":
		Gfx.text(c, over_sub, Vector2(640, 292), 24, Color(1, 1, 1, 0.85))
	Gfx.text(c, "%d pontos" % score, Vector2(640, 350), 40, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 6)
	if new_record:
		var pulse := 1.0 + sin(time * 8.0) * 0.06
		Gfx.text(c, "NOVO RECORDE!", Vector2(640, 396), int(32 * pulse), Color(1, 0.88, 0.3), HORIZONTAL_ALIGNMENT_CENTER, 6)
	var ready := _over_time > RESTART_DELAY
	var a := 1.0 if ready else 0.45
	Gfx.panel(c, AGAIN_BTN, Color(accent.r, accent.g, accent.b, a), 32.0, 0.0, Color.WHITE, 10.0)
	Gfx.text(c, "Jogar de novo", AGAIN_BTN.position + Vector2(130, 41), 26, Color(0.1, 0.08, 0.18, a))
	Gfx.panel(c, MENU_BTN, Color(1, 1, 1, 0.16 * a), 32.0, 2.0, Color(1, 1, 1, 0.6 * a))
	Gfx.text(c, "Menu", MENU_BTN.position + Vector2(120, 41), 26, Color(1, 1, 1, a))
