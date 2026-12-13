class_name TouchControls
extends CanvasLayer
## Botões na tela para celular. Multitoque; injeta as ações left/right/up/down/action via Input.

const RECTS := {
	"left": Rect2(30, 570, 130, 120),
	"right": Rect2(180, 570, 130, 120),
	"up": Rect2(1130, 430, 120, 120),
	"down": Rect2(1130, 570, 120, 120),
	"action": Rect2(960, 570, 150, 120),
	"special": Rect2(960, 440, 150, 110),
}

var _actions: Array[String] = []
var _labels: Dictionary = {}
var _touches: Dictionary = {}
var _canvas: Control


func setup(actions: Array[String], labels: Dictionary = {}) -> void:
	_actions = actions
	_labels = labels


func _ready() -> void:
	layer = 8
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_canvas)
	_canvas.draw.connect(_on_draw)
	visible = Game.touch_mode
	Game.touch_mode_enabled.connect(_show)


func _show() -> void:
	visible = true


func _exit_tree() -> void:
	for a in _actions:
		Input.action_release(a)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_press(event.index, event.position)
		else:
			_release(event.index)
	elif event is InputEventScreenDrag:
		_slide(event.index, event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press(-1, event.position)
		else:
			_release(-1)
	elif event is InputEventMouseMotion and _touches.has(-1):
		_slide(-1, event.position)


func _action_at(p: Vector2) -> String:
	for a in _actions:
		if RECTS[a].grow(14).has_point(p):
			return a
	return ""


func _press(index: int, p: Vector2) -> void:
	var a := _action_at(p)
	if a == "":
		return
	_touches[index] = a
	Input.action_press(a)
	_canvas.queue_redraw()


func _release(index: int) -> void:
	if not _touches.has(index):
		return
	var a: String = _touches[index]
	_touches.erase(index)
	if not _touches.values().has(a):
		Input.action_release(a)
	_canvas.queue_redraw()


func _slide(index: int, p: Vector2) -> void:
	if not _touches.has(index):
		return
	if _action_at(p) != _touches[index]:
		_release(index)
		_press(index, p)


func _on_draw() -> void:
	for a in _actions:
		var r: Rect2 = RECTS[a]
		var down := _touches.values().has(a)
		var fill := Color(1, 1, 1, 0.34 if down else 0.16)
		Gfx.panel(_canvas, r, fill, 28.0, 3.0, Color(1, 1, 1, 0.6))
		var c := r.get_center()
		var col := Color(1, 1, 1, 0.9)
		match a:
			"left":
				_canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(-26, 0), c + Vector2(18, -28), c + Vector2(18, 28)]), col)
			"right":
				_canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(26, 0), c + Vector2(-18, -28), c + Vector2(-18, 28)]), col)
			"up":
				_canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -26), c + Vector2(-28, 18), c + Vector2(28, 18)]), col)
			"down":
				_canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(0, 26), c + Vector2(-28, -18), c + Vector2(28, -18)]), col)
			_:
				Gfx.text(_canvas, str(_labels.get(a, "AÇÃO")), c + Vector2(0, 9), 26, col)
