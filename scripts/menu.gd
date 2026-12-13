extends Node2D
## Menu principal: um cartão por jogo com recorde de cada um.

const CARD_SIZE := Vector2(234, 440)
const CARD_GAP := 14.0
## Escala dos desenhos dos cartões (foram pensados para uma área de 328 px de largura).
const ART_K := (CARD_SIZE.x - 24.0) / 270.0
const CARD_TOP := 190.0

var _selected: int = 0
var _time: float = 0.0


func _ready() -> void:
	set_process(true)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _card_rect(i: int) -> Rect2:
	var total := Game.games.size() * CARD_SIZE.x + (Game.games.size() - 1) * CARD_GAP
	var x0 := (1280.0 - total) * 0.5
	return Rect2(x0 + i * (CARD_SIZE.x + CARD_GAP), CARD_TOP, CARD_SIZE.x, CARD_SIZE.y)


func _input(event: InputEvent) -> void:
	var n := Game.games.size()
	if event is InputEventKey and event.pressed and not event.echo:
		var key: int = event.physical_keycode
		if key in [KEY_LEFT, KEY_A]:
			_selected = (_selected + n - 1) % n
		elif key in [KEY_RIGHT, KEY_D]:
			_selected = (_selected + 1) % n
		elif key in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			Game.play(_selected)
		elif key in [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5] and key - KEY_1 < n:
			Game.play(key - KEY_1)
	elif event is InputEventMouseMotion:
		for i in n:
			if _card_rect(i).has_point(event.position):
				_selected = i
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		for i in n:
			if _card_rect(i).has_point(event.position):
				_selected = i
				Game.play(i)


func _draw() -> void:
	Gfx.vgrad(self, Rect2(0, 0, 1280, 720), Color(0.12, 0.10, 0.26), Color(0.03, 0.03, 0.10))
	_draw_bubbles()
	Gfx.text(self, "OLDGAMES", Vector2(640, 108), 72, Color(1, 0.95, 0.8), HORIZONTAL_ALIGNMENT_CENTER, 10)
	Gfx.text(self, "clássicos reinventados", Vector2(640, 148), 24, Color(0.75, 0.8, 1.0))
	for i in Game.games.size():
		_draw_card(i)
	var hint := "Toque num jogo para começar" if Game.touch_mode else "← →  escolher     Enter  jogar     Esc  voltar ao menu"
	Gfx.text(self, hint, Vector2(640, 680), 20, Color(1, 1, 1, 0.6))
	var ver := str(ProjectSettings.get_setting("application/config/version", ""))
	if ver != "":
		Gfx.text(self, "v" + ver, Vector2(1260, 708), 16, Color(1, 1, 1, 0.35), HORIZONTAL_ALIGNMENT_RIGHT)


func _draw_bubbles() -> void:
	for i in 16:
		var g: Dictionary = Game.games[i % Game.games.size()]
		var col: Color = g["color"]
		col.a = 0.07
		var x := fmod(i * 173.0 + _time * (8.0 + (i % 5) * 3.0), 1400.0) - 60.0
		var y := 90.0 + fmod(i * 97.0, 560.0) + sin(_time * 0.5 + i) * 20.0
		draw_circle(Vector2(x, y), 22.0 + (i % 4) * 14.0, col)


func _draw_card(i: int) -> void:
	var g: Dictionary = Game.games[i]
	var col: Color = g["color"]
	var sel := i == _selected
	var r := _card_rect(i)
	if sel:
		r.position.y -= 12.0 + sin(_time * 4.0) * 3.0
		Gfx.glow(self, r.get_center(), 330.0, Color(col.r, col.g, col.b, 0.22), 6)
	Gfx.panel(self, r, Color(0.14, 0.13, 0.28), 28.0, 3.0, col if sel else Color(col.r, col.g, col.b, 0.4), 26.0)
	var art := Rect2(r.position + Vector2(12, 16), Vector2(CARD_SIZE.x - 24.0, 190))
	Gfx.panel(self, art, col.darkened(0.35), 20.0)
	Gfx.vgrad(self, Rect2(art.position + Vector2(8, 8), Vector2(art.size.x - 16.0, 90)), Color(1, 1, 1, 0.14), Color(1, 1, 1, 0.0))
	_draw_icon(str(g["id"]), art)
	Gfx.text(self, str(g["title"]), r.position + Vector2(CARD_SIZE.x * 0.5, 248), 18, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 5)
	Gfx.paragraph(self, str(g["desc"]), r.position + Vector2(14, 282), CARD_SIZE.x - 28.0, 16, Color(1, 1, 1, 0.78))
	Gfx.text(self, "Recorde: %d" % Game.get_best(str(g["id"])), r.position + Vector2(CARD_SIZE.x * 0.5, 376), 22, Color(1, 0.9, 0.5))
	var pill := Rect2(r.position + Vector2(CARD_SIZE.x * 0.5 - 90.0, 388), Vector2(180, 40))
	Gfx.panel(self, pill, col if sel else Color(col.r, col.g, col.b, 0.5), 20.0)
	Gfx.text(self, "JOGAR", pill.position + Vector2(90, 28), 22, Color(0.1, 0.08, 0.18))


func _draw_icon(id: String, art: Rect2) -> void:
	var c := art.get_center()
	var k := ART_K
	match id:
		"bebe":
			draw_rect(Rect2(art.position.x + 8, art.end.y - 40, art.size.x - 16, 32), Color(0, 0, 0, 0.25))
			Chars.mother(self, c + Vector2(-55, 62) * k, 1.0, _time, 0.95 * k)
			Chars.baby(self, c + Vector2(60, 62) * k, 1.0, _time + 0.5, 1.15 * k)
		"sorvete":
			draw_rect(Rect2(art.position.x + 8, art.end.y - 50, art.size.x - 16, 42), Color(0.7, 0.95, 1.0, 0.35))
			Gfx.panel(self, Rect2(c + Vector2(-118, 38) * k, Vector2(80, 26) * k), Color(0.85, 0.97, 1.0), 10.0)
			Chars.scooper(self, c + Vector2(-85, 40) * k, 1.0, _time, 0.85 * k)
			draw_colored_polygon(PackedVector2Array([c + Vector2(40, -10) * k, c + Vector2(100, -10) * k, c + Vector2(70, 70) * k]), Color(0.85, 0.6, 0.3))
			draw_circle(c + Vector2(70, -18) * k, 28.0 * k, Color(1.0, 0.6, 0.75))
			draw_circle(c + Vector2(70, -50) * k, 24.0 * k, Color(0.7, 0.95, 0.85))
			draw_circle(c + Vector2(70, -78) * k, 18.0 * k, Color(1.0, 0.95, 0.7))
		"brinquedos":
			Chars.duck(self, c + Vector2(-90, -35 + sin(_time * 2.0) * 4.0) * k, 1.2 * k, _time)
			Chars.robot(self, c + Vector2(0, -35 + sin(_time * 2.0 + 1.0) * 4.0) * k, 1.3 * k, _time)
			Chars.teddy(self, c + Vector2(90, -35 + sin(_time * 2.0 + 2.0) * 4.0) * k, 1.2 * k, _time)
			Gfx.panel(self, Rect2(c.x - 22, c.y + 52, 44, 18), Color(0.9, 0.9, 1.0), 8.0)
			Chars.ball(self, c + Vector2(0, 30 - fmod(_time * 90.0, 70.0)), 6.0, Color(1.0, 0.85, 0.3))
		"ratinho":
			# queijo, gato espiando e o ratinho
			draw_rect(Rect2(art.position.x + 8, art.end.y - 40, art.size.x - 16, 32), Color(0, 0, 0, 0.25))
			draw_set_transform(c * (1.0 - k), 0.0, Vector2(k, k))
			var cat := c + Vector2(62, 8 + sin(_time * 2.0) * 4.0)
			var orange := Color(0.95, 0.55, 0.2)
			for side in [-1.0, 1.0]:
				draw_colored_polygon(PackedVector2Array([cat + Vector2(side * 46, -14), cat + Vector2(side * 38, -68), cat + Vector2(side * 8, -38)]), orange.darkened(0.3))
			draw_circle(cat, 46.0, orange)
			for side in [-1.0, 1.0]:
				draw_circle(cat + Vector2(side * 18, -8), 12.0, Color(0.75, 1.0, 0.3))
				draw_line(cat + Vector2(side * 18, -18), cat + Vector2(side * 18, 2), Color(0.1, 0.1, 0.1), 4.0)
				draw_line(cat + Vector2(side * 20, 16), cat + Vector2(side * 66, 10), Color(1, 1, 1, 0.7), 1.5)
			draw_circle(cat + Vector2(0, 12), 6.0, Color(1.0, 0.5, 0.6))
			var m := c + Vector2(-55, 42)
			var fur := Color(0.78, 0.76, 0.82)
			draw_arc(m + Vector2(-30, -6), 16.0, 0.4, PI, 10, Color(1.0, 0.65, 0.72), 3.0)
			draw_circle(m, 22.0, fur)
			draw_circle(m + Vector2(12, -30), 12.0, fur)
			draw_circle(m + Vector2(12, -30), 7.0, Color(1.0, 0.65, 0.72))
			draw_circle(m + Vector2(20, -10), 17.0, fur)
			draw_circle(m + Vector2(38, -6), 4.0, Color(1.0, 0.65, 0.72))
			draw_circle(m + Vector2(26, -15), 3.0, Color(0.1, 0.08, 0.1))
			draw_colored_polygon(PackedVector2Array([m + Vector2(-70, 24), m + Vector2(-32, 24), m + Vector2(-32, -6)]), Color(1.0, 0.82, 0.25))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"entrega":
			draw_set_transform(c * (1.0 - k), 0.0, Vector2(k, k))
			draw_colored_polygon(PackedVector2Array([c + Vector2(-30, -20), c + Vector2(30, -20), c + Vector2(120, 80), c + Vector2(-120, 80)]), Color(0.28, 0.29, 0.33))
			for n in 3:
				var y := -12.0 + fposmod(_time * 70.0 + n * 30.0, 90.0)
				draw_rect(Rect2(c + Vector2(-3, y), Vector2(6, 12)), Color(1.0, 0.9, 0.5))
			Gfx.panel(self, Rect2(c + Vector2(-12, 30), Vector2(24, 50)), Color(0.07, 0.07, 0.09), 11.0)
			Gfx.panel(self, Rect2(c + Vector2(-28, 16), Vector2(56, 28)), Color(0.85, 0.18, 0.15), 11.0)
			Gfx.panel(self, Rect2(c + Vector2(-27, -54), Vector2(54, 62)), Color(1.0, 0.62, 0.18), 16.0)
			draw_circle(c + Vector2(0, -70), 24.0, Color(0.95, 0.95, 0.98))
			Gfx.panel(self, Rect2(c + Vector2(-36, -40), Vector2(72, 52)), Color(0.86, 0.14, 0.14), 8.0, 3.0, Color(0.55, 0.06, 0.06))
			draw_circle(c + Vector2(0, -14), 16.0, Color(1.0, 0.82, 0.35))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
