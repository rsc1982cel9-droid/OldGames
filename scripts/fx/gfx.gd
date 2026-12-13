class_name Gfx
## Helpers de desenho 2D: painéis arredondados com sombra, gradientes, brilho e texto.

static var _sb: StyleBoxFlat = StyleBoxFlat.new()
static var _luz: StyleBoxFlat = StyleBoxFlat.new()


static func font() -> Font:
	return ThemeDB.fallback_font


static func panel(
	ci: CanvasItem,
	rect: Rect2,
	color: Color,
	radius: float = 12.0,
	border_w: float = 0.0,
	border_col: Color = Color.WHITE,
	shadow: float = 0.0
) -> void:
	_sb.bg_color = color
	_sb.set_corner_radius_all(int(radius))
	_sb.set_border_width_all(int(border_w))
	_sb.border_color = border_col
	_sb.shadow_size = int(shadow)
	_sb.shadow_color = Color(0, 0, 0, 0.35)
	_sb.shadow_offset = Vector2(0, shadow * 0.4)
	_sb.anti_aliasing = true
	ci.draw_style_box(_sb, rect)
	if color.a < 0.85 or rect.size.x < 14.0 or rect.size.y < 14.0:
		return
	var borda := border_w + 1.0
	_luz.anti_aliasing = true
	_luz.set_corner_radius_all(int(maxf(0.0, radius - borda)))
	_luz.bg_color = Color(1, 1, 1, 0.17)
	ci.draw_style_box(_luz, Rect2(rect.position + Vector2(borda + 1.0, borda), Vector2(rect.size.x - borda * 2.0 - 2.0, rect.size.y * 0.34)))
	_luz.bg_color = Color(0, 0, 0, 0.12)
	var h := rect.size.y * 0.28
	ci.draw_style_box(_luz, Rect2(rect.position + Vector2(borda, rect.size.y - h - borda), Vector2(rect.size.x - borda * 2.0, h)))


static func vgrad(ci: CanvasItem, rect: Rect2, top: Color, bottom: Color) -> void:
	var pts := PackedVector2Array([
		rect.position,
		Vector2(rect.end.x, rect.position.y),
		rect.end,
		Vector2(rect.position.x, rect.end.y),
	])
	ci.draw_polygon(pts, PackedColorArray([top, top, bottom, bottom]))


static func hgrad(ci: CanvasItem, rect: Rect2, left: Color, right: Color) -> void:
	var pts := PackedVector2Array([
		rect.position,
		Vector2(rect.end.x, rect.position.y),
		rect.end,
		Vector2(rect.position.x, rect.end.y),
	])
	ci.draw_polygon(pts, PackedColorArray([left, right, right, left]))


## Brilho suave: círculos concêntricos com pouca opacidade.
static func glow(ci: CanvasItem, pos: Vector2, radius: float, color: Color, steps: int = 6) -> void:
	for i in steps:
		var k := float(i) / steps
		var c := color
		c.a = color.a / steps * 1.6
		ci.draw_circle(pos, radius * (1.0 - k * 0.85), c)


## Texto com alinhamento horizontal em torno de pos.x e contorno opcional.
static func text(
	ci: CanvasItem,
	s: String,
	pos: Vector2,
	size: int,
	color: Color = Color.WHITE,
	align: int = HORIZONTAL_ALIGNMENT_CENTER,
	outline: int = 0,
	outline_color: Color = Color(0, 0, 0, 0.6)
) -> void:
	var p := pos
	var w := 2000.0
	var a := align as HorizontalAlignment
	if align == HORIZONTAL_ALIGNMENT_CENTER:
		p.x -= w * 0.5
	elif align == HORIZONTAL_ALIGNMENT_RIGHT:
		p.x -= w
	if outline > 0:
		ci.draw_string_outline(font(), p, s, a, w, size, outline, outline_color)
	ci.draw_string(font(), p, s, a, w, size, color)


## Coração de vidas, centrado em pos; s = tamanho aproximado.
static func heart(ci: CanvasItem, pos: Vector2, s: float, color: Color) -> void:
	var r := s * 0.28
	ci.draw_circle(pos + Vector2(-r, -r * 0.5), r * 1.1, color)
	ci.draw_circle(pos + Vector2(r, -r * 0.5), r * 1.1, color)
	ci.draw_colored_polygon(
		PackedVector2Array([
			pos + Vector2(-r * 2.05, -r * 0.2),
			pos + Vector2(r * 2.05, -r * 0.2),
			pos + Vector2(0, s * 0.75),
		]),
		color
	)


static func paragraph(
	ci: CanvasItem, s: String, pos: Vector2, width: float, size: int, color: Color = Color.WHITE
) -> void:
	ci.draw_multiline_string(
		font(), pos, s, HORIZONTAL_ALIGNMENT_CENTER, width, size, -1, color
	)
