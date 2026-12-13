extends Node2D
## Menu principal: um cartão por jogo (cinco por fileira) com o recorde de cada um.

const COLS := 5
const CARD_SIZE := Vector2(240, 262)
const CARD_GAP := Vector2(12, 14)
const CARD_TOP := 152.0
const ART_HEIGHT := 122.0
## Escala dos desenhos dos cartões (foram pensados para uma área de uns 270 px de largura).
const ART_K := 0.43

var _selected: int = 0
var _time: float = 0.0


func _ready() -> void:
	set_process(true)
	Game.tocar_musica("menu")


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _card_rect(i: int) -> Rect2:
	var total := COLS * CARD_SIZE.x + (COLS - 1) * CARD_GAP.x
	var x0 := (1280.0 - total) * 0.5
	var cell := Vector2(i % COLS, i / COLS)
	# uma última fileira incompleta fica centralizada
	var row_count := mini(COLS, Game.games.size() - int(cell.y) * COLS)
	x0 += (COLS - row_count) * (CARD_SIZE.x + CARD_GAP.x) * 0.5
	return Rect2(Vector2(x0, CARD_TOP) + cell * (CARD_SIZE + CARD_GAP), CARD_SIZE)


func _input(event: InputEvent) -> void:
	var n := Game.games.size()
	if event is InputEventKey and event.pressed and not event.echo:
		var key: int = event.physical_keycode
		if key in [KEY_LEFT, KEY_A]:
			_selected = (_selected + n - 1) % n
		elif key in [KEY_RIGHT, KEY_D]:
			_selected = (_selected + 1) % n
		elif key in [KEY_UP, KEY_W] and _selected - COLS >= 0:
			_selected -= COLS
		elif key in [KEY_DOWN, KEY_S] and _selected / COLS < (n - 1) / COLS:
			_selected = mini(_selected + COLS, n - 1)
		elif key in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			Game.play(_selected)
		elif key >= KEY_1 and key <= KEY_9 and key - KEY_1 < n:
			Game.play(key - KEY_1)
		elif key == KEY_0 and n >= 10:
			Game.play(9)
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
	Gfx.text(self, "OLDGAMES", Vector2(640, 96), 68, Color(1, 0.95, 0.8), HORIZONTAL_ALIGNMENT_CENTER, 10)
	Gfx.text(self, "clássicos reinventados", Vector2(640, 134), 22, Color(0.75, 0.8, 1.0))
	for i in Game.games.size():
		_draw_card(i)
	var hint := "Toque num jogo para começar" if Game.touch_mode else "← → ↑ ↓  escolher     Enter  jogar     Esc  voltar ao menu     M  música"
	Gfx.text(self, hint, Vector2(640, 706), 18, Color(1, 1, 1, 0.6))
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
		Arte.bola(self, Vector2(x, y), 22.0 + (i % 4) * 14.0, col)


func _draw_card(i: int) -> void:
	var g: Dictionary = Game.games[i]
	var col: Color = g["color"]
	var sel := i == _selected
	var r := _card_rect(i)
	if sel:
		r.position.y -= 5.0 + sin(_time * 4.0) * 2.0
		Gfx.glow(self, r.get_center(), 250.0, Color(col.r, col.g, col.b, 0.22), 6)
	Gfx.panel(self, r, Color(0.14, 0.13, 0.28), 22.0, 3.0, col if sel else Color(col.r, col.g, col.b, 0.4), 18.0)
	var art := Rect2(r.position + Vector2(10, 10), Vector2(CARD_SIZE.x - 20.0, ART_HEIGHT))
	Gfx.panel(self, art, col.darkened(0.35), 16.0)
	Gfx.vgrad(self, Rect2(art.position + Vector2(8, 8), Vector2(art.size.x - 16.0, 56)), Color(1, 1, 1, 0.14), Color(1, 1, 1, 0.0))
	_draw_icon(str(g["id"]), art)
	var mid := r.position.x + CARD_SIZE.x * 0.5
	var title := str(g["title"])
	Gfx.text(self, title, Vector2(mid, r.position.y + 156), 15 if title.length() > 21 else 18, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 5)
	Gfx.paragraph(self, str(g["desc"]), Vector2(r.position.x + 12, r.position.y + 176), CARD_SIZE.x - 24.0, 13, Color(1, 1, 1, 0.78))
	var pill := Rect2(mid - 80.0, r.position.y + 232, 160, 24)
	Gfx.panel(self, pill, col if sel else Color(col.r, col.g, col.b, 0.45), 12.0)
	Gfx.text(self, "Recorde: %d" % Game.get_best(str(g["id"])), pill.position + Vector2(80, 17), 15, Color(0.08, 0.06, 0.14) if sel else Color.WHITE)


func _draw_icon(id: String, art: Rect2) -> void:
	var c := art.get_center()
	var k := ART_K
	match id:
		"bebe":
			Arte.caixa(self, Rect2(art.position.x + 8, art.end.y - 40, art.size.x - 16, 32), Color(0, 0, 0, 0.25))
			Chars.mother(self, c + Vector2(-55, 62) * k, 1.0, _time, 0.95 * k)
			Chars.baby(self, c + Vector2(60, 62) * k, 1.0, _time + 0.5, 1.15 * k)
		"sorvete":
			Arte.caixa(self, Rect2(art.position.x + 8, art.end.y - 50, art.size.x - 16, 42), Color(0.7, 0.95, 1.0, 0.35))
			Gfx.panel(self, Rect2(c + Vector2(-118, 38) * k, Vector2(80, 26) * k), Color(0.85, 0.97, 1.0), 10.0)
			Chars.scooper(self, c + Vector2(-85, 40) * k, 1.0, _time, 0.85 * k)
			Arte.poli(self, PackedVector2Array([c + Vector2(40, -10) * k, c + Vector2(100, -10) * k, c + Vector2(70, 70) * k]), Color(0.85, 0.6, 0.3))
			Arte.bola(self, c + Vector2(70, -18) * k, 28.0 * k, Color(1.0, 0.6, 0.75))
			Arte.bola(self, c + Vector2(70, -50) * k, 24.0 * k, Color(0.7, 0.95, 0.85))
			Arte.bola(self, c + Vector2(70, -78) * k, 18.0 * k, Color(1.0, 0.95, 0.7))
		"brinquedos":
			Chars.duck(self, c + Vector2(-90, -35 + sin(_time * 2.0) * 4.0) * k, 1.2 * k, _time)
			Chars.robot(self, c + Vector2(0, -35 + sin(_time * 2.0 + 1.0) * 4.0) * k, 1.3 * k, _time)
			Chars.teddy(self, c + Vector2(90, -35 + sin(_time * 2.0 + 2.0) * 4.0) * k, 1.2 * k, _time)
			Gfx.panel(self, Rect2(c.x - 22, c.y + 52, 44, 18), Color(0.9, 0.9, 1.0), 8.0)
			Chars.ball(self, c + Vector2(0, 30 - fmod(_time * 90.0, 70.0)), 6.0, Color(1.0, 0.85, 0.3))
		"ratinho":
			# queijo, gato espiando e o ratinho
			Arte.caixa(self, Rect2(art.position.x + 8, art.end.y - 40, art.size.x - 16, 32), Color(0, 0, 0, 0.25))
			draw_set_transform(c * (1.0 - k), 0.0, Vector2(k, k))
			var cat := c + Vector2(62, 8 + sin(_time * 2.0) * 4.0)
			var orange := Color(0.95, 0.55, 0.2)
			for side in [-1.0, 1.0]:
				Arte.poli(self, PackedVector2Array([cat + Vector2(side * 46, -14), cat + Vector2(side * 38, -68), cat + Vector2(side * 8, -38)]), orange.darkened(0.3))
			Arte.bola(self, cat, 46.0, orange)
			for side in [-1.0, 1.0]:
				Arte.bola(self, cat + Vector2(side * 18, -8), 12.0, Color(0.75, 1.0, 0.3))
				Arte.linha(self, cat + Vector2(side * 18, -18), cat + Vector2(side * 18, 2), Color(0.1, 0.1, 0.1), 4.0)
				Arte.linha(self, cat + Vector2(side * 20, 16), cat + Vector2(side * 66, 10), Color(1, 1, 1, 0.7), 1.5)
			Arte.bola(self, cat + Vector2(0, 12), 6.0, Color(1.0, 0.5, 0.6))
			var m := c + Vector2(-55, 42)
			var fur := Color(0.78, 0.76, 0.82)
			draw_arc(m + Vector2(-30, -6), 16.0, 0.4, PI, 10, Color(1.0, 0.65, 0.72), 3.0)
			Arte.bola(self, m, 22.0, fur)
			Arte.bola(self, m + Vector2(12, -30), 12.0, fur)
			Arte.bola(self, m + Vector2(12, -30), 7.0, Color(1.0, 0.65, 0.72))
			Arte.bola(self, m + Vector2(20, -10), 17.0, fur)
			Arte.bola(self, m + Vector2(38, -6), 4.0, Color(1.0, 0.65, 0.72))
			Arte.bola(self, m + Vector2(26, -15), 3.0, Color(0.1, 0.08, 0.1))
			Arte.poli(self, PackedVector2Array([m + Vector2(-70, 24), m + Vector2(-32, 24), m + Vector2(-32, -6)]), Color(1.0, 0.82, 0.25))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"entrega":
			draw_set_transform(c * (1.0 - k), 0.0, Vector2(k, k))
			Arte.poli(self, PackedVector2Array([c + Vector2(-30, -20), c + Vector2(30, -20), c + Vector2(120, 80), c + Vector2(-120, 80)]), Color(0.28, 0.29, 0.33))
			for n in 3:
				var y := -12.0 + fposmod(_time * 70.0 + n * 30.0, 90.0)
				Arte.caixa(self, Rect2(c + Vector2(-3, y), Vector2(6, 12)), Color(1.0, 0.9, 0.5))
			Gfx.panel(self, Rect2(c + Vector2(-12, 30), Vector2(24, 50)), Color(0.07, 0.07, 0.09), 11.0)
			Gfx.panel(self, Rect2(c + Vector2(-28, 16), Vector2(56, 28)), Color(0.85, 0.18, 0.15), 11.0)
			Gfx.panel(self, Rect2(c + Vector2(-27, -54), Vector2(54, 62)), Color(1.0, 0.62, 0.18), 16.0)
			Arte.bola(self, c + Vector2(0, -70), 24.0, Color(0.95, 0.95, 0.98))
			Gfx.panel(self, Rect2(c + Vector2(-36, -40), Vector2(72, 52)), Color(0.86, 0.14, 0.14), 8.0, 3.0, Color(0.55, 0.06, 0.06))
			Arte.bola(self, c + Vector2(0, -14), 16.0, Color(1.0, 0.82, 0.35))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"tesouro":
			Arte.caixa(self, Rect2(art.position.x + 8, art.end.y - 46, art.size.x - 16, 38), Color(0.3, 0.2, 0.1, 0.6))
			draw_set_transform(c * (1.0 - k), 0.0, Vector2(k, k))
			# cipó, baú e a menina
			var sway := sin(_time * 2.0) * 24.0
			Arte.linha(self, c + Vector2(0, -170), c + Vector2(sway, -60), Color(0.3, 0.55, 0.2), 7.0)
			Gfx.panel(self, Rect2(c + Vector2(20, 30), Vector2(100, 56)), Color(0.6, 0.35, 0.16), 8.0, 4.0, Color(0.95, 0.75, 0.25))
			Gfx.panel(self, Rect2(c + Vector2(16, 6), Vector2(108, 30)), Color(0.7, 0.42, 0.2), 12.0, 4.0, Color(0.95, 0.75, 0.25))
			var p := c + Vector2(-62, 40)
			for side in [-1.0, 1.0]:
				Arte.linha(self, p + Vector2(side * 10, 0), p + Vector2(side * 10, 46), Color(0.98, 0.76, 0.58), 11.0)
			Gfx.panel(self, Rect2(p + Vector2(-34, -44), Vector2(30, 40)), Color(0.85, 0.3, 0.25), 10.0)
			Gfx.panel(self, Rect2(p + Vector2(-18, -48), Vector2(36, 54)), Color(0.98, 0.82, 0.25), 10.0)
			Arte.bola(self, p + Vector2(0, -68), 23.0, Color(0.35, 0.18, 0.1))
			Arte.bola(self, p + Vector2(5, -64), 19.0, Color(0.98, 0.76, 0.58))
			Arte.bola(self, p + Vector2(12, -67), 3.5, Color(0.15, 0.1, 0.08))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"robo":
			# tapete quadrado, o robô Bolota e o cachorro Biscoito
			draw_set_transform(c, 0.0, Vector2(k, k))
			Arte.caixa(self, Rect2(-118, -74, 236, 148), Color(0.93, 0.85, 0.68))
			Arte.caixa(self, Rect2(-90, -55, 180, 110), Color(0.55, 0.2, 0.28), false, 9.0)
			Arte.caixa(self, Rect2(-46, -28, 92, 56), Color(0.66, 0.24, 0.3))
			var a := _time * 1.6
			var bot := Vector2(clampf(cos(-a) * 1.4, -1.0, 1.0) * 90.0, clampf(sin(-a) * 1.4, -1.0, 1.0) * 55.0)
			Arte.bola(self, bot, 24.0, Color(0.16, 0.55, 0.52))
			Arte.bola(self, bot, 18.0, Color(0.3, 0.9, 0.8))
			for side in [-1.0, 1.0]:
				Arte.bola(self, bot + Vector2(side * 7.0, -3.0), 4.0, Color(0.08, 0.1, 0.18))
			var pup := Vector2(clampf(cos(a + PI) * 1.4, -1.0, 1.0) * 90.0, clampf(sin(a + PI) * 1.4, -1.0, 1.0) * 55.0)
			for side in [-1.0, 1.0]:
				Arte.bola(self, pup + Vector2(side * 19.0, -4.0), 11.0, Color(0.4, 0.23, 0.12))
			Arte.bola(self, pup, 21.0, Color(0.72, 0.46, 0.22))
			for side in [-1.0, 1.0]:
				Arte.bola(self, pup + Vector2(side * 8.0, -5.0), 3.5, Color(0.08, 0.05, 0.03))
			Arte.bola(self, pup + Vector2(0, 7), 6.0, Color(0.12, 0.08, 0.06))
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"rolima":
			# pista vista de cima e dois carrinhos disputando
			var meio := art.get_center()
			Gfx.panel(self, Rect2(art.position + Vector2(8, 8), art.size - Vector2(16, 16)), Color(0.3, 0.6, 0.25), 14.0)
			Gfx.panel(self, Rect2(meio - Vector2(58, 56), Vector2(116, 112)), Color(0.24, 0.25, 0.3), 46.0, 4.0, Color(0.95, 0.92, 0.88))
			Gfx.panel(self, Rect2(meio - Vector2(30, 28), Vector2(60, 56)), Color(0.36, 0.68, 0.3), 24.0, 4.0, Color(0.9, 0.2, 0.2))
			for n in 2:
				var a := _time * 2.2 - n * 0.9
				var p := meio + Vector2(cos(a) * 44.0, sin(a) * 42.0)
				draw_set_transform(p, a + PI * 0.5, Vector2.ONE)
				var cor: Color = [Color(0.93, 0.16, 0.16), Color(0.12, 0.46, 0.95)][n]
				for side: float in [-1.0, 1.0]:
					Arte.caixa(self, Rect2(-10, side * 9.0 - 3.0, 8, 6), Color(0.08, 0.08, 0.1))
					Arte.caixa(self, Rect2(4, side * 9.0 - 3.0, 8, 6), Color(0.08, 0.08, 0.1))
				Gfx.panel(self, Rect2(-13, -7, 28, 14), cor, 6.0)
				Arte.bola(self, Vector2(-2, 0), 6.5, Color(1.0, 0.85, 0.15) if n == 0 else Color.WHITE)
				draw_set_transform(Vector2.ZERO)
		"arraia":
			# mesa inclinada, balões, bola e palhetas
			var meio := art.get_center()
			Arte.poli(self, PackedVector2Array([meio + Vector2(-40, -60), meio + Vector2(40, -60), meio + Vector2(62, 62), meio + Vector2(-62, 62)]), Color(0.22, 0.1, 0.34))
			var cores: Array[Color] = [Color(1.0, 0.3, 0.35), Color(0.3, 0.65, 1.0), Color(1.0, 0.8, 0.2)]
			var onde: Array[Vector2] = [Vector2(-18, -34), Vector2(18, -38), Vector2(0, -10)]
			for n in 3:
				var pulso := 1.0 + maxf(0.0, sin(_time * 4.0 + n * 2.1)) * 0.2
				Arte.bola(self, meio + onde[n], 11.0 * pulso, cores[n])
			for side: float in [-1.0, 1.0]:
				var sobe := maxf(0.0, sin(_time * 3.0 + side)) * 16.0
				Arte.linha(self, meio + Vector2(side * 40.0, 36), meio + Vector2(side * 9.0, 50.0 - sobe), Color(0.95, 0.93, 0.85), 9.0, true)
			Arte.bola(self, meio + Vector2(sin(_time * 1.7) * 30.0, 30.0 - absf(sin(_time * 3.0)) * 22.0), 8.0, Color(0.88, 0.92, 1.0))
			for n in 9:
				var x := art.position.x + 14.0 + n * (art.size.x - 28.0) / 9.0
				draw_colored_polygon(PackedVector2Array([Vector2(x, art.position.y + 6), Vector2(x + 16, art.position.y + 6), Vector2(x + 8, art.position.y + 22)]), cores[n % 3])
		"rio":
			# o rio entre a mata e o tucano Pipo batendo as asas
			var x := art.position.x + 8.0
			var y := art.position.y + 8.0
			var h := art.size.y - 16.0
			Arte.caixa(self, Rect2(x, y, art.size.x - 16.0, h), Color(0.12, 0.42, 0.2))
			Arte.caixa(self, Rect2(c.x - 36.0, y, 72.0, h), Color(0.1, 0.55, 0.68))
			for n in 5:
				var wy := y + fposmod(_time * 45.0 + n * h / 5.0, h - 4.0)
				Arte.linha(self, Vector2(c.x - 26.0 + (n % 3) * 9.0, wy), Vector2(c.x - 4.0 + (n % 3) * 9.0, wy), Color(1, 1, 1, 0.5), 2.0)
			RioArte.tucano(self, c + Vector2(0, 12), _time * 9.0, sin(_time * 1.5) * 0.6, 0.85)
