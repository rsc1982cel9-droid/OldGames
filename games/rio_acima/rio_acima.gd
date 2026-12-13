extends Minigame
## Rio Acima — a Grande Seca chegou, e o tucano Pipo sobe o rio para acordar a chuva.
## Ele atira sementes pelo bico, mata a sede nas vitórias-régias, faz ipês secos florirem,
## resgata filhotes e, quando o Canto da Chuva está cheio, chama um temporal.
##
## São sete regiões, cada uma fechada por uma represa; a 4ª e a 7ª têm chefes.

enum State { READY, PLAY, DEAD }

const ZLEN := 6000.0
const PY := 575.0
const BASE_SPEED := 210.0
const MIN_SPEED := 130.0
const MAX_SPEED := 345.0
const SEED_SPEED := 920.0
const BIRD_R := 16.0
const SCALE_NOTES: Array[float] = [262.0, 294.0, 330.0, 392.0, 440.0, 523.0, 587.0, 659.0, 784.0]
const MELODY: Array[int] = [0, 2, 4, 3, 5, -1, 4, 2, 3, 5, 6, 4, 7, -1, 5, 3, 1, 3, 4, 2, 0, -1, 2, 4, 5, 7, 8, 6, 5, -1, 3, 2]

## Nome, cores, forma do rio e bichos de cada região.
const ZONES: Array[Dictionary] = [
	{
		"name": "Mata da Alvorada", "sub": "O sol nasce sobre um rio que está baixando...",
		"deep": Color(0.04, 0.30, 0.42), "shallow": Color(0.14, 0.60, 0.62), "shine": Color(1.0, 0.95, 0.80),
		"land": Color(0.16, 0.36, 0.15), "tree": Color(0.36, 0.74, 0.30), "sand": Color(0.90, 0.78, 0.52),
		"half": 300.0, "amp": 210.0, "dense": 0.93, "night": 0.0, "isle": 0.25, "gap": 235.0,
		"sky": Color(1.0, 0.75, 0.45), "foes": ["jacare", "peixe", "tora", "peixe", "jacare"],
	},
	{
		"name": "Pantanal", "sub": "Jacarés de sobra e água que ferve de peixe.",
		"deep": Color(0.06, 0.26, 0.30), "shallow": Color(0.24, 0.55, 0.45), "shine": Color(0.90, 1.0, 0.85),
		"land": Color(0.25, 0.45, 0.14), "tree": Color(0.62, 0.84, 0.28), "sand": Color(0.76, 0.70, 0.42),
		"half": 370.0, "amp": 140.0, "dense": 0.62, "night": 0.0, "isle": 0.75, "gap": 200.0,
		"sky": Color(1.0, 1.0, 0.8), "foes": ["jacare", "jacare", "peixe", "vespa", "gaviao", "tora"],
	},
	{
		"name": "Cânion do Poente", "sub": "Os gaviões vigiam do alto das pedras.",
		"deep": Color(0.20, 0.14, 0.36), "shallow": Color(0.72, 0.38, 0.40), "shine": Color(1.0, 0.85, 0.55),
		"land": Color(0.50, 0.23, 0.14), "tree": Color(0.90, 0.48, 0.26), "sand": Color(0.96, 0.66, 0.38),
		"half": 215.0, "amp": 300.0, "dense": 0.80, "rock": true, "night": 0.08, "isle": 0.0, "gap": 215.0,
		"sky": Color(1.0, 0.45, 0.25), "foes": ["gaviao", "gaviao", "tora", "peixe", "morcego"],
	},
	{
		"name": "A Queimada", "sub": "A fumaça cobre tudo. Alguém anda derrubando a mata.",
		"deep": Color(0.12, 0.16, 0.20), "shallow": Color(0.34, 0.34, 0.34), "shine": Color(1.0, 0.65, 0.30),
		"land": Color(0.19, 0.13, 0.11), "tree": Color(0.42, 0.30, 0.26), "sand": Color(0.42, 0.32, 0.26),
		"half": 300.0, "amp": 180.0, "dense": 0.55, "night": 0.18, "isle": 0.35, "gap": 200.0,
		"sky": Color(1.0, 0.35, 0.1), "foes": ["nuvem", "barca", "tora", "gaviao", "nuvem", "barca"],
		"boss": "serradeira",
	},
	{
		"name": "Noite dos Vaga-lumes", "sub": "Siga o brilho da água. Os morcegos já acordaram.",
		"deep": Color(0.02, 0.08, 0.24), "shallow": Color(0.06, 0.28, 0.46), "shine": Color(0.55, 0.95, 1.0),
		"land": Color(0.07, 0.17, 0.22), "tree": Color(0.20, 0.46, 0.50), "sand": Color(0.30, 0.42, 0.52),
		"half": 265.0, "amp": 260.0, "dense": 0.90, "night": 0.45, "isle": 0.35, "gap": 185.0,
		"sky": Color(0.4, 0.6, 1.0), "foes": ["morcego", "morcego", "jacare", "peixe", "vespa"],
	},
	{
		"name": "A Tempestade", "sub": "Muito trovão e nenhuma gota. Cuidado com os raios!",
		"deep": Color(0.07, 0.14, 0.24), "shallow": Color(0.22, 0.38, 0.48), "shine": Color(0.85, 0.92, 1.0),
		"land": Color(0.12, 0.24, 0.20), "tree": Color(0.30, 0.54, 0.42), "sand": Color(0.45, 0.48, 0.46),
		"half": 280.0, "amp": 250.0, "dense": 0.90, "night": 0.30, "isle": 0.45, "gap": 180.0,
		"sky": Color(0.6, 0.7, 1.0), "foes": ["barca", "gaviao", "tora", "peixe", "nuvem", "morcego"],
	},
	{
		"name": "A Nascente", "sub": "O Rei Fumaça prendeu a chuva aqui. É agora, Pipo!",
		"deep": Color(0.03, 0.24, 0.40), "shallow": Color(0.10, 0.68, 0.74), "shine": Color(1.0, 1.0, 0.92),
		"land": Color(0.22, 0.30, 0.32), "tree": Color(0.52, 0.72, 0.66), "sand": Color(0.80, 0.82, 0.76),
		"half": 260.0, "amp": 230.0, "dense": 0.80, "night": 0.12, "isle": 0.3, "gap": 170.0,
		"sky": Color(0.8, 0.9, 1.0), "foes": ["gaviao", "nuvem", "morcego", "vespa", "jacare", "barca"],
		"boss": "rei",
	},
]

## Vida, pontos e raio de cada bicho.
const FOES: Dictionary = {
	"jacare": {"hp": 2, "pts": 60, "r": 27.0},
	"peixe": {"hp": 1, "pts": 50, "r": 19.0},
	"gaviao": {"hp": 1, "pts": 80, "r": 24.0},
	"morcego": {"hp": 1, "pts": 70, "r": 19.0},
	"vespa": {"hp": 1, "pts": 30, "r": 12.0},
	"tora": {"hp": 3, "pts": 40, "r": 24.0},
	"barca": {"hp": 3, "pts": 150, "r": 34.0},
	"nuvem": {"hp": 4, "pts": 120, "r": 38.0},
}

var state: State = State.READY
var state_t: float = 0.0
var dist: float = 0.0
var flow: float = 0.0
var speed: float = BASE_SPEED
var zone_n: int = 0
var checkpoint: float = 0.0
var bx: float = 640.0
var tilt: float = 0.0
var flap: float = 0.0
var lives: int = 3
var next_life: int = 10000
var water: float = 100.0
var rain: float = 0.0
var rain_t: float = 0.0
var inv: float = 0.0
var shield: bool = false
var triple_t: float = 0.0
var rapid_t: float = 0.0
var fire_cd: float = 0.0
var chicks: int = 0
var shake: float = 0.0
var banner_t: float = 0.0
var bolt_t: float = 3.0
var warn_t: float = 0.0
var note_t: float = 0.0
var note_i: int = 0

var ents: Array[Dictionary] = []
var seeds: Array[Dictionary] = []
var shots: Array[Dictionary] = []
var bolts: Array[Dictionary] = []
var boss: Dictionary = {}
var boss_done: bool = false

var foe_s: float = 0.0
var font_s: float = 0.0
var dry_s: float = 0.0
var nest_s: float = 0.0
var fruit_s: float = 0.0

var _water_rect: ColorRect
var _water_mat: ShaderMaterial
var _glow: Node2D
var _trees: Array[ImageTexture] = []
var _blooms: Array[ImageTexture] = []
var _rocks: Array[ImageTexture] = []


func configure() -> void:
	game_id = "rio"
	accent = Color(1.0, 0.65, 0.15)
	touch_actions = ["left", "right", "up", "down", "action", "special"]
	touch_labels = {"action": "ATIRAR", "special": "CHUVA"}
	musica = "propria"
	vinheta = 0.3
	luz_cor = Color(1, 1, 1, 0)
	particulas = ""


func setup() -> void:
	_trees = RioArte.copas()
	_blooms = RioArte.flores()
	_rocks = RioArte.rochas()
	_water_mat = ShaderMaterial.new()
	_water_mat.shader = preload("res://games/rio_acima/agua.gdshader")
	_water_rect = ColorRect.new()
	_water_rect.position = Vector2(-20, -20)
	_water_rect.size = Vector2(1320, 760)
	_water_rect.material = _water_mat
	_water_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_water_rect.show_behind_parent = true
	add_child(_water_rect)
	# camada de luzes, somadas sobre a cena
	_glow = Node2D.new()
	_glow.z_index = 2
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = add_mat
	add_child(_glow)
	_glow.draw.connect(_draw_glow)
	_restart_from(0.0)
	state = State.READY
	state_t = 0.0
	_update_water()


func _process(delta: float) -> void:
	super(delta)
	shake = maxf(0.0, shake - delta * 24.0)
	position = Vector2(randf_range(-shake, shake), randf_range(-shake, shake))
	_glow.queue_redraw()


## Limpa a cena e põe Pipo no ponto `s` do rio.
func _restart_from(s: float) -> void:
	dist = s
	checkpoint = s
	zone_n = int(s / ZLEN)
	ents.clear()
	seeds.clear()
	shots.clear()
	bolts.clear()
	boss = {}
	boss_done = false
	bx = _river(dist).x
	speed = BASE_SPEED
	water = 100.0
	inv = 2.2
	triple_t = 0.0
	rapid_t = 0.0
	foe_s = dist + 620.0
	font_s = dist + 900.0
	dry_s = dist + 300.0
	nest_s = dist + 1700.0
	fruit_s = dist + 2100.0
	banner_t = 3.6
	_add_dam()
	_spawn_ahead()


func _zone() -> Dictionary:
	return ZONES[zone_n % ZONES.size()]


func _cycle() -> int:
	return zone_n / ZONES.size()


func _add_dam() -> void:
	if not _zone().has("boss"):
		var hp := 6 + (zone_n % ZONES.size()) / 2 + 2 * _cycle()
		ents.append({"k": "dam", "s": (zone_n + 1) * ZLEN, "x": 640.0, "hp": hp, "max": hp, "flash": 0.0})


# -------------------------------------------------------------------- o rio

func _zi(s: float) -> int:
	return int(maxf(0.0, s) / ZLEN) % ZONES.size()


## Mistura suave de um valor da região na altura `s` (as cores mudam aos poucos).
func _mix(s: float, key: String) -> Variant:
	var i := int(floorf(maxf(0.0, s) / ZLEN))
	var d := maxf(0.0, s) - i * ZLEN
	var a := i
	var b := i
	var t := 0.0
	if d < 500.0 and i > 0:
		a = i - 1
		t = 0.5 + d / 1000.0
	elif d > ZLEN - 500.0:
		b = i + 1
		t = (d - ZLEN + 500.0) / 1000.0
	var va: Variant = ZONES[a % ZONES.size()][key]
	if a == b:
		return va
	return lerp(va, ZONES[b % ZONES.size()][key], t)


## Centro (x) e meia largura (y) do rio na altura `s`.
func _river(s: float) -> Vector2:
	var z: Dictionary = ZONES[_zi(s)]
	var d := fposmod(s, ZLEN)
	var k := smoothstep(80.0, 850.0, minf(d, ZLEN - d))
	var c := 640.0 + (sin(s * 0.0019) * 0.72 + sin(s * 0.0047 + 2.0) * 0.28) * float(z["amp"]) * k
	var half := lerpf(185.0, float(z["half"]) + sin(s * 0.0027 + 1.0) * 55.0, k)
	if z.has("boss"):
		var w := smoothstep(ZLEN - 1700.0, ZLEN - 1200.0, d) * (1.0 - smoothstep(ZLEN - 250.0, ZLEN - 40.0, d))
		c = lerpf(c, 640.0, w)
		half = lerpf(half, 400.0, w)
	half = minf(half, minf(c - 50.0, 1230.0 - c))
	return Vector2(c, half)


## Meia largura da ilha que divide o rio na altura `s` (0 = sem ilha).
func _isle(s: float) -> float:
	var cell := int(floorf(s / 1500.0))
	var start := cell * 1500.0 + 350.0
	var length := 750.0
	if s <= start or s >= start + length:
		return 0.0
	var z: Dictionary = ZONES[_zi(start)]
	if _hash(cell, 77) >= float(z["isle"]):
		return 0.0
	var d := fposmod(start, ZLEN)
	var limit := ZLEN - (2500.0 if z.has("boss") else 1700.0)
	if d < 700.0 or d > limit:
		return 0.0
	var room := _river(s).y - 150.0
	return maxf(0.0, minf(room, 105.0)) * sin(PI * (s - start) / length)


func _hash(a: int, b: int) -> float:
	var h := (a * 374761393 + b * 668265263) & 0x7fffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	return float(h % 10007) / 10007.0


func _y(s: float) -> float:
	return PY - (s - dist)


## Faixa de água [esquerda, direita] onde está `x` na altura `s`.
func _lane(s: float, x: float) -> Vector2:
	var r := _river(s)
	var w := _isle(s)
	if w <= 0.0:
		return Vector2(r.x - r.y, r.x + r.y)
	if x < r.x:
		return Vector2(r.x - r.y, r.x - w)
	return Vector2(r.x + w, r.x + r.y)


# ------------------------------------------------------------------- surgimento

func _free_x(s: float, margin: float) -> float:
	var r := _river(s)
	var side := r.x - 1.0 if randf() < 0.5 else r.x + 1.0
	var lane := _lane(s, side)
	return randf_range(lane.x + margin, maxf(lane.x + margin, lane.y - margin))


## Trechos calmos: começo e fim de cada região, e a arena dos chefes.
func _quiet(s: float) -> bool:
	var d := fposmod(s, ZLEN)
	var z: Dictionary = ZONES[_zi(s)]
	return d < 450.0 or d > ZLEN - (1700.0 if z.has("boss") else 420.0)


func _spawn_ahead() -> void:
	var limit := dist + PY + 180.0
	while foe_s < limit:
		if not _quiet(foe_s):
			_spawn_foe(foe_s)
		var gap: float = ZONES[_zi(foe_s)]["gap"]
		foe_s += maxf(150.0, gap - 30.0 * _cycle()) * randf_range(0.75, 1.25)
	while font_s < limit:
		var d := fposmod(font_s, ZLEN)
		if d > 250.0 and d < ZLEN - 250.0:
			ents.append({"k": "fonte", "s": font_s, "x": _free_x(font_s, 55.0)})
		font_s += randf_range(1150.0, 1450.0)
	while dry_s < limit:
		if not _quiet(dry_s):
			var r := _river(dry_s)
			var side := -1.0 if randf() < 0.5 else 1.0
			ents.append({"k": "seca", "s": dry_s, "x": r.x + side * (r.y + 14.0), "bloom": 0.0, "live": false, "tone": randi() % 3})
		dry_s += randf_range(170.0, 320.0)
	while nest_s < limit:
		if not _quiet(nest_s):
			ents.append({"k": "ninho", "s": nest_s, "x": _free_x(nest_s, 40.0)})
		nest_s += randf_range(1900.0, 2700.0)
	while fruit_s < limit:
		if not _quiet(fruit_s):
			ents.append({"k": "fruta", "s": fruit_s, "x": _free_x(fruit_s, 45.0), "tipo": randi() % 3})
		fruit_s += randf_range(2200.0, 3000.0)


func _foe(kind: String, s: float, x: float) -> Dictionary:
	var info: Dictionary = FOES[kind]
	return {
		"k": kind, "s": s, "x": x, "x0": x, "hp": int(info["hp"]), "r": float(info["r"]), "pts": int(info["pts"]),
		"t": randf() * 5.0, "vx": 0.0, "flash": 0.0, "cd": randf_range(0.6, 1.6),
	}


func _spawn_foe(s: float) -> void:
	var list: Array = ZONES[_zi(s)]["foes"]
	var kind: String = list.pick_random()
	var side := -1.0 if randf() < 0.5 else 1.0
	match kind:
		"vespa":
			var center := _free_x(s, 90.0)
			for i in 6:
				var e := _foe("vespa", s, center)
				e["t"] = i * TAU / 6.0
				ents.append(e)
		"tora":
			var e := _foe(kind, s, _free_x(s, 70.0))
			e["vx"] = side * randf_range(0.0, 35.0)
			e["half"] = randf_range(48.0, 74.0)
			ents.append(e)
		"peixe":
			for i in 1 + randi() % 3:
				var at := s + i * 75.0
				var e := _foe(kind, at, _free_x(at, 40.0))
				e["x1"] = _free_x(at, 40.0)
				e["t"] = i * 0.45
				ents.append(e)
		_:
			var e := _foe(kind, s, _free_x(s, 50.0))
			if kind == "jacare":
				e["vx"] = side * (randf_range(25.0, 80.0) if randf() < 0.7 else 0.0)
			elif kind == "barca":
				e["vx"] = side * randf_range(60.0, 110.0)
			ents.append(e)


# --------------------------------------------------------------------- lógica

func tick(delta: float) -> void:
	banner_t = maxf(0.0, banner_t - delta)
	flap += delta * (8.0 + speed * 0.03)
	_play_music(delta)
	match state:
		State.READY:
			state_t += delta
			flow += 90.0 * delta
			bx = _river(dist).x + sin(time * 1.4) * 14.0
			if state_t > 0.7 and (Input.is_action_just_pressed("action") or shooting() and state_t > 1.0) or state_t > 9.0:
				state = State.PLAY
				banner_t = 3.2
		State.PLAY:
			_play(delta)
		State.DEAD:
			state_t -= delta
			flow += 40.0 * delta
			if state_t <= 0.0:
				if lives <= 0:
					end_game("A SECA VENCEU...", "Pipo chegou à região %d: %s" % [zone_n + 1, _zone()["name"]])
				else:
					_restart_from(checkpoint)
					state = State.PLAY
	_update_water()
	info_text = "Região %d  •  %s" % [zone_n + 1, _zone()["name"]]


func _update_water() -> void:
	var at := dist + 250.0
	_water_mat.set_shader_parameter("fundo", _mix(at, "deep"))
	_water_mat.set_shader_parameter("raso", _mix(at, "shallow"))
	_water_mat.set_shader_parameter("brilho", _mix(at, "shine"))
	_water_mat.set_shader_parameter("correnteza", fposmod(flow, 100000.0))


## Melodia suave de fundo, mais aguda ou grave conforme a região.
func _play_music(delta: float) -> void:
	note_t -= delta
	if not Game.musica_ligada or note_t > 0.0:
		return
	var fighting := not boss.is_empty()
	note_t = 0.17 if fighting else 0.27
	var n := MELODY[(note_i + (zone_n % ZONES.size()) * 5) % MELODY.size()]
	var pitch: float = [1.0, 1.125, 0.89, 0.75, 0.84, 0.79, 1.19][zone_n % ZONES.size()]
	if n >= 0:
		Game.note(SCALE_NOTES[n] * pitch, 0.22, 0.05)
	if note_i % 4 == 0:
		Game.note(SCALE_NOTES[0 if note_i % 16 < 8 else 3] * pitch * 0.5, 0.5, 0.07)
	note_i += 1


func _play(delta: float) -> void:
	inv = maxf(0.0, inv - delta)
	triple_t = maxf(0.0, triple_t - delta)
	rapid_t = maxf(0.0, rapid_t - delta)
	_move_bird(delta)
	var boundary := (zone_n + 1) * ZLEN
	var fighting := not boss.is_empty()
	if _zone().has("boss") and not boss_done and not fighting and dist >= boundary - 800.0:
		_start_boss()
		fighting = true
	if not fighting:
		dist += speed * delta
	flow += (speed if not fighting else 90.0) * delta
	if dist >= boundary:
		_next_zone()
	_spawn_ahead()
	_update_fire(delta)
	_update_seeds(delta)
	_update_ents(delta)
	if state != State.PLAY:
		return
	_update_boss(delta)
	_update_shots(delta)
	_update_bolts(delta)
	_update_rain(delta)
	_check_banks()
	if state != State.PLAY:
		return
	water -= (2.3 + 0.12 * (zone_n % ZONES.size()) + 0.4 * _cycle()) * sqrt(speed / BASE_SPEED) * delta
	if water <= 0.0:
		water = 0.0
		_die("Pipo ficou com sede!", true)
	elif water < 25.0:
		warn_t -= delta
		if warn_t <= 0.0:
			warn_t = 0.9
			Game.note(880.0, 0.12, 0.12)


func _move_bird(delta: float) -> void:
	var axis := Input.get_axis("left", "right")
	bx = clampf(bx + axis * 430.0 * delta, 30.0, 1250.0)
	tilt = move_toward(tilt, axis, delta * 7.0)
	var want := BASE_SPEED
	if Input.is_action_pressed("up"):
		want = MAX_SPEED
	elif Input.is_action_pressed("down"):
		want = MIN_SPEED
	speed = move_toward(speed, want, 320.0 * delta)


func _next_zone() -> void:
	zone_n += 1
	checkpoint = zone_n * ZLEN + 30.0
	boss_done = false
	banner_t = 3.6
	_add_dam()
	Game.sfx("ready")
	if zone_n % ZONES.size() == 0:
		popup("Uma nova seca, mais forte, vem chegando!", Vector2(640, 250), Color(1.0, 0.8, 0.5))


# ---------------------------------------------------------------------- tiro

func _update_fire(delta: float) -> void:
	fire_cd = maxf(0.0, fire_cd - delta)
	if shooting() and fire_cd <= 0.0:
		fire_cd = 0.09 if rapid_t > 0.0 else 0.18
		var tip := Vector2(bx + tilt * 12.0, PY - 58.0)
		seeds.append({"x": tip.x, "y": tip.y, "vx": 0.0})
		if triple_t > 0.0:
			for side: float in [-1.0, 1.0]:
				seeds.append({"x": tip.x, "y": tip.y, "vx": side * 210.0})
		Game.sfx("seed")
	var special := Input.is_action_just_pressed("special")
	if special and rain >= 100.0 and rain_t <= 0.0:
		_call_rain()


func _update_seeds(delta: float) -> void:
	for i in range(seeds.size() - 1, -1, -1):
		var b := seeds[i]
		b["x"] = float(b["x"]) + float(b["vx"]) * delta
		b["y"] = float(b["y"]) - SEED_SPEED * delta
		var p := Vector2(float(b["x"]), float(b["y"]))
		if p.y < -20.0 or _seed_hit(p):
			seeds.remove_at(i)


## Confere o que a semente acertou; devolve true se ela deve sumir.
func _seed_hit(p: Vector2) -> bool:
	if not boss.is_empty() and p.distance_to(boss["pos"]) < float(boss["r"]):
		_hurt_boss(1, p)
		return true
	for j in range(ents.size() - 1, -1, -1):
		var e := ents[j]
		var kind: String = e["k"]
		var q := Vector2(float(e["x"]), _y(float(e["s"])))
		match kind:
			"dam":
				var half := _river(float(e["s"])).y
				if absf(p.y - q.y) < 30.0 and absf(p.x - q.x) < half + 20.0:
					_hurt_dam(j, p)
					return true
			"seca":
				if not e["live"] and p.distance_to(q) < 44.0:
					_bloom(e)
					return true
			"fonte":
				if p.distance_to(q) < 34.0:
					ents.remove_at(j)
					add_score(80)
					popup("+80", q, Color(0.6, 0.9, 1.0))
					burst(q, Color(0.45, 0.85, 1.0), 20, 240.0, 250.0)
					Game.sfx("splash")
					return true
			"ninho", "fruta":
				pass
			_:
				if _solid(e) and _touches(e, p, 5.0):
					e["hp"] = int(e["hp"]) - 1
					e["flash"] = 0.1
					if int(e["hp"]) <= 0:
						_kill(j)
					else:
						burst(p, Color(1.0, 0.9, 0.6), 5, 150.0, 100.0)
						Game.sfx("land")
					return true
	return false


func _solid(e: Dictionary) -> bool:
	if e["k"] != "peixe":
		return true
	return fposmod(float(e["t"]), 2.4) < 1.25


func _touches(e: Dictionary, p: Vector2, pad: float) -> bool:
	var q := _pos(e)
	if e["k"] == "tora":
		return absf(p.x - q.x) < float(e["half"]) + pad and absf(p.y - q.y) < 16.0 + pad
	if e["k"] == "barca":
		return absf(p.x - q.x) < 46.0 + pad and absf(p.y - q.y) < 17.0 + pad
	return p.distance_to(q) < float(e["r"]) + pad


## Posição do bicho na tela.
func _pos(e: Dictionary) -> Vector2:
	var p := Vector2(float(e["x"]), _y(float(e["s"])))
	match String(e["k"]):
		"vespa":
			p += Vector2(cos(float(e["t"]) * 2.6), sin(float(e["t"]) * 2.6)) * 46.0
		"peixe":
			var k := fposmod(float(e["t"]), 2.4) / 1.25
			if k < 1.0:
				p.y -= sin(k * PI) * 42.0
	return p


func _bloom(e: Dictionary) -> void:
	e["live"] = true
	var q := Vector2(float(e["x"]), _y(float(e["s"])))
	add_score(100)
	rain = minf(100.0, rain + 9.0)
	popup("Ipê! +100", q + Vector2(0, -30), Color(1.0, 0.85, 0.4))
	burst(q, [Color(1.0, 0.85, 0.15), Color(1.0, 0.5, 0.75), Color(0.75, 0.5, 1.0)][int(e["tone"])], 26, 210.0, 90.0)
	Game.sfx("coin")


func _kill(j: int) -> void:
	var e := ents[j]
	var q := _pos(e)
	var kind: String = e["k"]
	var colors: Dictionary = {
		"jacare": Color(0.35, 0.65, 0.25), "peixe": Color(1.0, 0.45, 0.3), "gaviao": Color(0.6, 0.35, 0.18),
		"morcego": Color(0.5, 0.3, 0.75), "vespa": Color(1.0, 0.8, 0.15), "tora": Color(0.65, 0.42, 0.2),
		"barca": Color(0.8, 0.5, 0.3), "nuvem": Color(0.6, 0.58, 0.66),
	}
	add_score(int(e["pts"]))
	rain = minf(100.0, rain + (2.0 if kind == "vespa" else 5.0))
	burst(q, colors[kind], 18, 260.0, 260.0)
	burst(q, Color(1, 1, 1), 7, 170.0, 60.0)
	popup("+%d" % int(e["pts"]), q + Vector2(0, -26), Color(1.0, 0.95, 0.7))
	if kind == "barca" or kind == "nuvem":
		shake = maxf(shake, 6.0)
	Game.sfx("boom")
	ents.remove_at(j)


func _hurt_dam(j: int, p: Vector2) -> void:
	var e := ents[j]
	e["hp"] = int(e["hp"]) - 1
	e["flash"] = 0.1
	burst(p, Color(0.8, 0.6, 0.35), 8, 200.0, 300.0)
	Game.sfx("land")
	if int(e["hp"]) > 0:
		return
	var y := _y(float(e["s"]))
	var half := _river(float(e["s"])).y
	ents.remove_at(j)
	for i in 14:
		var at := Vector2(640.0 - half + i * half / 6.5, y)
		burst(at, Color(0.6, 0.38, 0.18), 7, 320.0, 420.0)
		burst(at, Color(0.55, 0.85, 1.0), 9, 280.0, 300.0)
	shake = 16.0
	var bonus := 500 + 500 * chicks
	add_score(bonus)
	popup("Represa rompida! +%d" % bonus, Vector2(640, 300), Color(1.0, 0.92, 0.5))
	if chicks > 0:
		popup("%d filhote(s) a salvo!" % chicks, Vector2(640, 345), Color(1.0, 0.75, 0.55))
	chicks = 0
	water = 100.0
	checkpoint = (zone_n + 1) * ZLEN + 30.0
	Game.sfx("success")


# -------------------------------------------------------------------- bichos

func _update_ents(delta: float) -> void:
	var bird := Vector2(bx, PY - 8.0)
	var fighting := not boss.is_empty()
	for i in range(ents.size() - 1, -1, -1):
		if i >= ents.size():
			continue
		var e := ents[i]
		var kind: String = e["k"]
		if fighting and kind != "dam":
			# com o chefe na frente o voo para: o que boia desce com a correnteza
			e["s"] = float(e["s"]) - 150.0 * delta
		var y := _y(float(e["s"]))
		if y > 800.0:
			ents.remove_at(i)
			continue
		if FOES.has(kind):
			_move_foe(e, delta, y)
		match kind:
			"dam":
				e["flash"] = maxf(0.0, float(e["flash"]) - delta)
				if absf(y - PY) < 46.0:
					_die("Bateu na represa! Atire para rompê-la.", true)
					return
			"seca":
				if e["live"]:
					e["bloom"] = minf(1.0, float(e["bloom"]) + delta * 2.2)
			"fonte":
				if absf(float(e["x"]) - bx) < 48.0 and absf(y - PY) < 52.0:
					water = minf(100.0, water + 115.0 * delta)
					if randf() < delta * 30.0:
						burst(Vector2(bx, PY + 6.0), Color(0.55, 0.88, 1.0), 2, 150.0, 250.0)
					if not e.has("sip"):
						e["sip"] = true
						Game.sfx("splash")
			"ninho":
				if Vector2(float(e["x"]), y).distance_to(bird) < 40.0:
					ents.remove_at(i)
					chicks += 1
					add_score(200)
					rain = minf(100.0, rain + 12.0)
					popup("Filhote resgatado!", bird + Vector2(0, -60), Color(1.0, 0.85, 0.4))
					Game.sfx("coin")
			"fruta":
				if Vector2(float(e["x"]), y).distance_to(bird) < 40.0:
					_eat(int(e["tipo"]))
					ents.remove_at(i)
			_:
				if inv <= 0.0 and rain_t <= 0.0 and _solid(e) and _touches(e, bird, BIRD_R):
					var names: Dictionary = {
						"jacare": "Abocanhado pelo jacaré!", "peixe": "Trombada com um peixe!", "gaviao": "O gavião pegou Pipo!",
						"morcego": "Morcego na cara!", "vespa": "Ferroada!", "tora": "Bateu no tronco!",
						"barca": "Trombou na barcaça!", "nuvem": "Engolido pela fumaça!",
					}
					ents.remove_at(i)
					_die(names[kind], false)
					return


func _move_foe(e: Dictionary, delta: float, y: float) -> void:
	e["t"] = float(e["t"]) + delta
	e["flash"] = maxf(0.0, float(e["flash"]) - delta)
	var on_screen := y > 30.0 and y < PY - 90.0
	match String(e["k"]):
		"jacare", "barca", "tora":
			var x := float(e["x"]) + float(e["vx"]) * delta
			var lane := _lane(float(e["s"]), float(e["x"]))
			var margin := 40.0
			if x < lane.x + margin or x > lane.y - margin:
				e["vx"] = -float(e["vx"])
				x = clampf(x, lane.x + margin, maxf(lane.x + margin, lane.y - margin))
			e["x"] = x
			if e["k"] == "barca" and on_screen:
				e["cd"] = float(e["cd"]) - delta
				if float(e["cd"]) <= 0.0:
					e["cd"] = 2.1
					_shoot_at(Vector2(x, y + 14.0), 250.0, "brasa")
		"peixe":
			var cycle := fposmod(float(e["t"]), 2.4)
			var k := cycle / 1.25
			var from: float = e["x0"]
			var to: float = e["x1"]
			var odd := int(float(e["t"]) / 2.4) % 2 == 1
			if odd:
				from = e["x1"]
				to = e["x0"]
			e["x"] = lerpf(from, to, minf(1.0, k))
			e["vx"] = signf(to - from)
		"gaviao":
			if y > 40.0:
				e["s"] = float(e["s"]) - 130.0 * delta
				var turn := clampf((bx - float(e["x"])) * 1.6, -150.0, 150.0) if y < PY - 160.0 else float(e["vx"])
				e["vx"] = turn
				e["x"] = float(e["x"]) + turn * delta
		"morcego":
			e["s"] = float(e["s"]) - 45.0 * delta
			var lane := _lane(float(e["s"]), float(e["x0"]))
			e["x"] = clampf(float(e["x0"]) + sin(float(e["t"]) * 3.4) * 130.0, lane.x + 20.0, maxf(lane.x + 20.0, lane.y - 20.0))
		"vespa":
			e["x"] = move_toward(float(e["x"]), bx, 34.0 * delta)
		"nuvem":
			if on_screen:
				e["x"] = move_toward(float(e["x"]), bx, 55.0 * delta)


func _eat(tipo: int) -> void:
	var msg := ""
	match tipo:
		0:
			triple_t = 11.0
			msg = "Açaí: tiro triplo!"
		1:
			shield = true
			msg = "Pena dourada: escudo!"
		_:
			rapid_t = 11.0
			msg = "Pimenta: tiro rápido!"
	popup(msg, Vector2(bx, PY - 80.0), Color(1.0, 0.85, 0.4))
	burst(Vector2(bx, PY - 10.0), Color(1.0, 0.85, 0.4), 22, 220.0, 0.0)
	Game.sfx("ready")


func _shoot_at(from: Vector2, spd: float, kind: String, turn: float = 0.0) -> void:
	var v := (Vector2(bx, PY) - from).normalized().rotated(turn) * spd
	shots.append({"p": from, "v": v, "k": kind})


func _update_shots(delta: float) -> void:
	var bird := Vector2(bx, PY - 8.0)
	for i in range(shots.size() - 1, -1, -1):
		var b := shots[i]
		var p: Vector2 = b["p"] + Vector2(b["v"]) * delta
		b["p"] = p
		if p.y > 740.0 or p.y < -60.0 or p.x < -40.0 or p.x > 1320.0:
			shots.remove_at(i)
			continue
		if inv <= 0.0 and rain_t <= 0.0 and p.distance_to(bird) < BIRD_R + 11.0:
			shots.remove_at(i)
			_die("Atingido em pleno voo!", false)
			return


## Raios da tempestade: um aviso no chão e, um instante depois, a descarga.
func _update_bolts(delta: float) -> void:
	if zone_n % ZONES.size() == 5 and boss.is_empty() and not _quiet(dist + 300.0):
		bolt_t -= delta
		if bolt_t <= 0.0:
			bolt_t = randf_range(1.6, 3.2)
			bolts.append({"x": clampf(bx + randf_range(-140.0, 140.0), 80.0, 1200.0), "t": 1.1, "hit": false})
	for i in range(bolts.size() - 1, -1, -1):
		var b := bolts[i]
		b["t"] = float(b["t"]) - delta
		if not b["hit"] and float(b["t"]) <= 0.0:
			b["hit"] = true
			shake = 9.0
			Game.sfx("thunder")
		if float(b["t"]) < -0.25:
			bolts.remove_at(i)
		elif b["hit"] and inv <= 0.0 and absf(float(b["x"]) - bx) < 34.0:
			_die("Um raio acertou Pipo!", false)
			return


func _check_banks() -> void:
	if inv > 0.0:
		var lane := _lane(dist, bx)
		bx = clampf(bx, lane.x + 22.0, maxf(lane.x + 22.0, lane.y - 22.0))
		return
	for off: float in [-14.0, 24.0]:
		var r := _river(dist + off)
		var w := _isle(dist + off)
		var out := bx - BIRD_R < r.x - r.y or bx + BIRD_R > r.x + r.y
		var on_isle := w > 4.0 and absf(bx - r.x) < w + BIRD_R * 0.6
		if out or on_isle:
			_die("Pipo se enroscou nos galhos!", false)
			return


# --------------------------------------------------------------------- chuva

func _call_rain() -> void:
	rain = 0.0
	rain_t = 3.0
	shake = 10.0
	water = minf(100.0, water + 40.0)
	popup("CANTO DA CHUVA!", Vector2(640, 420), Color(0.65, 0.92, 1.0))
	Game.sfx("thunder")
	Game.sfx("success")
	for j in range(ents.size() - 1, -1, -1):
		if j >= ents.size():
			continue
		var e := ents[j]
		var y := _y(float(e["s"]))
		if y < -30.0 or y > 740.0:
			continue
		if FOES.has(e["k"]):
			_kill(j)
		elif e["k"] == "seca" and not e["live"]:
			_bloom(e)
	shots.clear()
	bolts.clear()
	if not boss.is_empty():
		_hurt_boss(14, boss["pos"])


func _update_rain(delta: float) -> void:
	rain_t = maxf(0.0, rain_t - delta)


# --------------------------------------------------------------------- chefes

func _start_boss() -> void:
	var kind: String = _zone()["boss"]
	var hp := (45 if kind == "serradeira" else 80) + 20 * _cycle()
	boss = {
		"k": kind, "hp": hp, "max": hp, "pos": Vector2(640, -140), "r": 100.0 if kind == "serradeira" else 90.0,
		"t": 0.0, "cd": 2.0, "n": 0, "flash": 0.0, "drink": 3.0,
	}
	var title := "A BALSA SERRADEIRA!" if kind == "serradeira" else "O REI FUMAÇA!"
	popup(title, Vector2(640, 330), Color(1.0, 0.55, 0.35))
	Game.sfx("thunder")


func _update_boss(delta: float) -> void:
	if boss.is_empty():
		return
	boss["t"] = float(boss["t"]) + delta
	boss["flash"] = maxf(0.0, float(boss["flash"]) - delta)
	var t: float = boss["t"]
	var rage := float(boss["hp"]) < float(boss["max"]) * 0.5
	var target := Vector2(640.0 + sin(t * (1.1 if rage else 0.75)) * 270.0, 170.0 + sin(t * 1.9) * 28.0)
	var pos: Vector2 = boss["pos"]
	boss["pos"] = pos.move_toward(target, 260.0 * delta)
	# a correnteza traz água para Pipo aguentar a luta
	boss["drink"] = float(boss["drink"]) - delta
	if float(boss["drink"]) <= 0.0:
		boss["drink"] = 5.5
		ents.append({"k": "fonte", "s": dist + PY + 60.0, "x": randf_range(360.0, 920.0)})
	if t < 1.6:
		return
	boss["cd"] = float(boss["cd"]) - delta
	if float(boss["cd"]) > 0.0:
		return
	var n: int = boss["n"]
	boss["n"] = n + 1
	var from: Vector2 = Vector2(boss["pos"]) + Vector2(0, 55)
	if boss["k"] == "serradeira":
		boss["cd"] = 1.0 if rage else 1.45
		var spread := 2 if rage or n % 3 == 2 else 1
		for k in range(-spread, spread + 1):
			_shoot_at(from, 290.0, "serra", k * 0.24)
		if n % 4 == 3:
			var log_e := _foe("tora", dist + PY - from.y, randf_range(340.0, 940.0))
			log_e["half"] = 60.0
			ents.append(log_e)
	else:
		boss["cd"] = 0.95 if rage else 1.35
		match n % 3:
			0:
				for k in range(-3, 4):
					_shoot_at(from, 250.0, "brasa", k * 0.27)
			1:
				for side: float in [-1.0, 1.0]:
					var puff := _foe("nuvem", dist + PY - from.y, from.x + side * 130.0)
					puff["hp"] = 2
					ents.append(puff)
			_:
				for k in 14:
					var a := k * TAU / 14.0 + n * 0.2
					shots.append({"p": from, "v": Vector2(cos(a), sin(a)) * 210.0, "k": "brasa"})
	Game.sfx("snap")
	if inv <= 0.0 and Vector2(boss["pos"]).distance_to(Vector2(bx, PY)) < float(boss["r"]):
		_die("Perto demais do chefe!", false)


func _hurt_boss(dmg: int, p: Vector2) -> void:
	if float(boss["t"]) < 1.0:
		return
	boss["hp"] = int(boss["hp"]) - dmg
	boss["flash"] = 0.06
	add_score(10 * dmg)
	burst(p, Color(1.0, 0.85, 0.5), 5, 180.0, 150.0)
	Game.sfx("land")
	if int(boss["hp"]) > 0:
		return
	var at: Vector2 = boss["pos"]
	var final_boss: bool = boss["k"] == "rei"
	for i in 16:
		var q := at + Vector2(randf_range(-100, 100), randf_range(-70, 70))
		burst(q, [Color(1.0, 0.5, 0.2), Color(1.0, 0.9, 0.4), Color(0.55, 0.85, 1.0)].pick_random(), 18, 360.0, 200.0)
	boss = {}
	boss_done = true
	checkpoint = (zone_n + 1) * ZLEN + 30.0
	shots.clear()
	shake = 22.0
	var bonus := (8000 if final_boss else 3000) + 500 * chicks
	add_score(bonus)
	chicks = 0
	water = 100.0
	lives = mini(5, lives + 1)
	popup("Chefe derrotado! +%d" % bonus, Vector2(640, 280), Color(1.0, 0.92, 0.5))
	popup("Vida extra!", Vector2(640, 325), Color(1.0, 0.65, 0.7))
	if final_boss:
		rain_t = 6.0
		popup("A CHUVA VOLTOU! O rio está salvo!", Vector2(640, 380), Color(0.65, 0.92, 1.0))
	Game.sfx("success")


func _die(msg: String, ignore_shield: bool) -> void:
	if shield and not ignore_shield:
		shield = false
		inv = 1.8
		popup("O escudo salvou!", Vector2(bx, PY - 80.0), Color(1.0, 0.85, 0.4))
		burst(Vector2(bx, PY), Color(1.0, 0.82, 0.2), 30, 260.0, 100.0)
		Game.sfx("snap")
		return
	state = State.DEAD
	state_t = 1.7
	lives -= 1
	shake = 14.0
	popup(msg, Vector2(640, 340), Color(1.0, 0.65, 0.55))
	var p := Vector2(bx, PY - 10.0)
	burst(p, Color(0.1, 0.1, 0.16), 26, 260.0, 180.0)
	burst(p, Color(1.0, 0.55, 0.1), 12, 220.0, 180.0)
	burst(p, Color(1.0, 0.97, 0.86), 14, 180.0, 160.0)
	Game.sfx("hit")


func add_score(n: int) -> void:
	super(n)
	if score >= next_life:
		next_life += 10000
		lives = mini(5, lives + 1)
		popup("Vida extra!", Vector2(640, 420), Color(1.0, 0.65, 0.7))
		Game.sfx("ready")


# ------------------------------------------------------------------- desenho

func _draw() -> void:
	_draw_land()
	_draw_forest()
	_draw_things()
	if state != State.DEAD and not over:
		_draw_bird()
	_draw_flying()
	_draw_boss()
	for b in seeds:
		RioArte.semente(self, Vector2(float(b["x"]), float(b["y"])), float(b["vx"]) / SEED_SPEED)
	for b in shots:
		if b["k"] == "serra":
			RioArte.serra(self, b["p"], time)
		else:
			RioArte.brasa(self, b["p"], time)
	_draw_weather()
	_draw_bolts()
	_draw_status()


func _draw_land() -> void:
	const STEP := 24.0
	var first := int(floorf((dist + PY - 744.0) / STEP))
	var last := int(ceilf((dist + PY + 48.0) / STEP))
	var prev_s := first * STEP
	var prev := _river(prev_s)
	var prev_w := _isle(prev_s)
	for i in range(first + 1, last + 1):
		var s := i * STEP
		var r := _river(s)
		var w := _isle(s)
		var y0 := _y(prev_s)
		var y1 := _y(s)
		var land: Color = _mix(s, "land")
		var sand: Color = _mix(s, "sand")
		var l0 := prev.x - prev.y
		var l1 := r.x - r.y
		var r0 := prev.x + prev.y
		var r1 := r.x + r.y
		var foam := Color(1, 1, 1, 0.5 + 0.25 * sin(time * 3.0 + i * 0.7))
		var wob := sin(time * 2.4 + i * 0.9) * 3.0
		# margens: sombra na água, areia, mata e espuma
		draw_primitive(PackedVector2Array([Vector2(l0, y0), Vector2(l0 + 26, y0), Vector2(l1 + 26, y1), Vector2(l1, y1)]),
			PackedColorArray([Color(0, 0, 0, 0.3), Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.3)]), PackedVector2Array())
		_quad(Vector2(-30, y0), Vector2(l0, y0), Vector2(l1, y1), Vector2(-30, y1), land)
		_quad(Vector2(r0, y0), Vector2(1310, y0), Vector2(1310, y1), Vector2(r1, y1), land)
		_quad(Vector2(l0 - 16, y0), Vector2(l0, y0), Vector2(l1, y1), Vector2(l1 - 16, y1), sand)
		_quad(Vector2(r0, y0), Vector2(r0 + 16, y0), Vector2(r1 + 16, y1), Vector2(r1, y1), sand)
		draw_line(Vector2(l0 + 4 + wob, y0), Vector2(l1 + 4 + wob, y1), foam, 3.0, true)
		draw_line(Vector2(r0 - 4 - wob, y0), Vector2(r1 - 4 - wob, y1), foam, 3.0, true)
		if w > 0.0 or prev_w > 0.0:
			var a := Vector2(prev.x - prev_w, y0)
			var b := Vector2(prev.x + prev_w, y0)
			var c := Vector2(r.x + w, y1)
			var d := Vector2(r.x - w, y1)
			_quad(a, b, c, d, sand)
			var k0 := maxf(0.0, prev_w - 16.0)
			var k1 := maxf(0.0, w - 16.0)
			_quad(Vector2(prev.x - k0, y0), Vector2(prev.x + k0, y0), Vector2(r.x + k1, y1), Vector2(r.x - k1, y1), land)
			draw_line(a + Vector2(-4 - wob, 0), d + Vector2(-4 - wob, 0), foam, 3.0, true)
			draw_line(b + Vector2(4 + wob, 0), c + Vector2(4 + wob, 0), foam, 3.0, true)
		prev_s = s
		prev = r
		prev_w = w


func _quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, col: Color) -> void:
	draw_primitive(PackedVector2Array([a, b, c, d]), PackedColorArray([col, col, col, col]), PackedVector2Array())


## Árvores das margens e das ilhas, sempre nos mesmos lugares do mundo.
func _draw_forest() -> void:
	const ROW := 50.0
	var list: Array[Dictionary] = []
	var first := int(floorf((dist - 200.0) / ROW))
	var last := int(ceilf((dist + PY + 90.0) / ROW))
	for row in range(last, first - 1, -1):
		var s := row * ROW
		var r := _river(s)
		var w := _isle(s)
		var tint: Color = _mix(s, "tree")
		var dense: float = _mix(s, "dense")
		for col in 23:
			if _hash(row, col) > dense:
				continue
			var x := col * 60.0 - 20.0 + (row % 2) * 30.0 + _hash(row, col + 100) * 24.0
			var size := 62.0 + _hash(row, col + 200) * 44.0
			var reach := size * 0.36
			var on_bank := x + reach < r.x - r.y - 6.0 or x - reach > r.x + r.y + 6.0
			var on_isle := w > 40.0 and absf(x - r.x) + reach < w - 6.0
			if not on_bank and not on_isle:
				continue
			var shade := 0.8 + _hash(row, col + 300) * 0.35
			var color := Color(tint.r * shade, tint.g * shade, tint.b * shade)
			var rocky: bool = ZONES[_zi(s)].has("rock")
			var flowered := _hash(row, col + 400) < 0.035 and _zi(s) != 3 and not rocky
			if flowered:
				color = [Color(1.0, 0.82, 0.2), Color(1.0, 0.5, 0.7), Color(0.72, 0.5, 1.0)][col % 3]
			var y := _y(s) + _hash(row, col + 500) * 26.0 - 13.0
			list.append({"p": Vector2(x, y), "size": size, "c": color, "tex": _rocks[(row + col) % 3] if rocky else (_blooms[col % 3] if flowered else _trees[(row + col * 3) % 5]), "rock": rocky})
	for t in list:
		var size: float = t["size"]
		draw_texture_rect(t["tex"], Rect2(Vector2(t["p"]) - Vector2(size, size) * 0.5 + Vector2(12, 18), Vector2(size, size)), false, Color(0, 0, 0, 0.32))
	for t in list:
		var size: float = t["size"]
		var sway := 0.0 if t["rock"] else sin(time * 1.3 + Vector2(t["p"]).x * 0.05) * 1.5
		draw_texture_rect(t["tex"], Rect2(Vector2(t["p"]) - Vector2(size, size) * 0.5 + Vector2(sway, 0), Vector2(size, size)), false, t["c"])


## O que está na água ou nas margens.
func _draw_things() -> void:
	for e in ents:
		var y := _y(float(e["s"]))
		if y < -90.0 or y > 790.0:
			continue
		var p := Vector2(float(e["x"]), y)
		match String(e["k"]):
			"seca":
				_draw_dry(p, e)
			"fonte":
				RioArte.fonte(self, p, time)
			"ninho":
				RioArte.ninho(self, p, time)
			"tora":
				RioArte.tora(self, p, e["half"], sin(float(e["t"]) * 1.4) * 0.07)
			"jacare":
				RioArte.jacare(self, p, signf(float(e["vx"]) + 0.001), e["t"])
			"barca":
				RioArte.barca(self, p, signf(float(e["vx"]) + 0.001), e["t"])
			"peixe":
				if not _solid(e):
					RioArte.elipse(self, p, 17.0, 8.0, Color(0, 0.05, 0.1, 0.35))
					draw_arc(p, 12.0 + fposmod(float(e["t"]) * 22.0, 14.0), 0.0, TAU, 18, Color(1, 1, 1, 0.25), 1.5)
			"dam":
				var dam_half := _river(float(e["s"])).y
				RioArte.represa(self, p, dam_half, 1.0 - float(e["hp"]) / float(e["max"]), time)
				if float(e["flash"]) > 0.0:
					draw_rect(Rect2(p.x - dam_half, y - 28, dam_half * 2.0, 56), Color(1, 1, 1, 0.3))
				Gfx.panel(self, Rect2(p.x - 80, y - 52, 160, 10), Color(0, 0, 0, 0.5), 5.0)
				Gfx.panel(self, Rect2(p.x - 80, y - 52, 160.0 * float(e["hp"]) / float(e["max"]), 10), Color(1.0, 0.65, 0.2), 5.0)


func _draw_dry(p: Vector2, e: Dictionary) -> void:
	var grow: float = e["bloom"]
	var tone: int = e["tone"]
	draw_circle(p + Vector2(10, 14), 22.0, Color(0, 0, 0, 0.22))
	var color: Color = [Color(1.0, 0.85, 0.15), Color(1.0, 0.52, 0.76), Color(0.74, 0.52, 1.0)][tone]
	if grow < 1.0:
		# galhos secos e bifurcados, sobre uma copa rala
		draw_circle(p, 27.0, Color(0.55, 0.42, 0.30, 0.5))
		var wood := Color(0.34, 0.24, 0.18)
		for k in 5:
			var a := k * TAU / 5.0 + tone * 0.9 + 0.3
			var mid := p + Vector2.from_angle(a) * 17.0
			draw_line(p, mid, wood, 6.0, true)
			for side: float in [-0.6, 0.55]:
				var tip := mid + Vector2.from_angle(a + side) * 15.0
				draw_line(mid, tip, wood, 3.5, true)
				draw_line(mid, tip, Color(0.78, 0.66, 0.52), 1.2, true)
		draw_circle(p, 6.0, wood)
		# anel pulsante convidando a atirar
		var pulse := fposmod(time * 0.9 + tone * 0.3, 1.0)
		draw_arc(p, 20.0 + pulse * 22.0, 0.0, TAU, 28, Color(color.r, color.g, color.b, 0.8 * (1.0 - pulse)), 2.5, true)
	if grow > 0.0:
		var size := 100.0 * grow
		draw_texture_rect(_blooms[tone], Rect2(p - Vector2(size, size) * 0.5, Vector2(size, size)), false, color)


func _draw_bird() -> void:
	var p := Vector2(bx, PY)
	RioArte.tucano(self, p + Vector2(34, 46), flap, tilt, 0.95, true)
	if inv > 0.0 and state == State.PLAY and fmod(time * 12.0, 2.0) < 0.8:
		return
	if shield:
		draw_arc(p + Vector2(0, -6), 62.0 + sin(time * 6.0) * 2.0, 0.0, TAU, 40, Color(1.0, 0.85, 0.3, 0.85), 3.0, true)
	RioArte.tucano(self, p, flap, tilt, 1.15)
	# os filhotes resgatados voam atrás
	for i in mini(chicks, 4):
		var q := p + Vector2((i % 2 * 2 - 1) * (38.0 + i * 9.0), 46.0 + i * 16.0 + sin(time * 7.0 + i) * 4.0)
		draw_circle(q, 8.0, Color(1.0, 0.88, 0.35))
		for side: float in [-1.0, 1.0]:
			draw_line(q, q + Vector2(side * 13.0, sin(time * 20.0 + i) * 6.0), Color(1.0, 0.75, 0.25), 4.0, true)


func _draw_flying() -> void:
	for e in ents:
		var kind: String = e["k"]
		var y := _y(float(e["s"]))
		if y < -90.0 or y > 790.0:
			continue
		if kind == "fruta":
			RioArte.fruta(self, Vector2(float(e["x"]), y), e["tipo"], time)
			continue
		if not FOES.has(kind):
			continue
		var p := _pos(e)
		match kind:
			"peixe":
				if _solid(e):
					var k := fposmod(float(e["t"]), 2.4) / 1.25
					draw_arc(Vector2(float(e["x"]), y), 8.0 + k * 20.0, 0.0, TAU, 18, Color(1, 1, 1, 0.4 * (1.0 - k)), 2.0)
					RioArte.peixe(self, p, signf(float(e["vx"]) + 0.001), (k - 0.5) * 1.5, 1.0 + sin(k * PI) * 0.25)
			"gaviao":
				RioArte.elipse(self, p + Vector2(28, 40), 22.0, 10.0, Color(0, 0, 0, 0.2))
				RioArte.gaviao(self, p, e["t"], -float(e["vx"]) * 0.002)
			"morcego":
				RioArte.elipse(self, p + Vector2(22, 32), 18.0, 7.0, Color(0, 0, 0, 0.2))
				RioArte.morcego(self, p, e["t"])
			"vespa":
				RioArte.vespa(self, p, e["t"])
			"nuvem":
				RioArte.fumaca(self, p, 36.0, e["t"], float(e["flash"]) > 0.0)
		if float(e["flash"]) > 0.0 and kind != "nuvem":
			draw_circle(p, float(e["r"]), Color(1, 1, 1, 0.45))


func _draw_boss() -> void:
	if boss.is_empty():
		return
	var p: Vector2 = boss["pos"]
	RioArte.elipse(self, p + Vector2(30, 70), 100.0, 34.0, Color(0, 0, 0, 0.25))
	if boss["k"] == "serradeira":
		RioArte.serradeira(self, p, time, float(boss["flash"]) > 0.0)
	else:
		RioArte.rei_fumaca(self, p, time, float(boss["flash"]) > 0.0)


## Sombras de nuvem, noite, folhas, cinzas e chuva.
func _draw_weather() -> void:
	var tex := RioArte.luz()
	for i in 3:
		var y := fposmod(i * 370.0 + flow * 0.35, 1300.0) - 350.0
		var x := fposmod(i * 530.0 + time * 14.0, 1700.0) - 400.0
		draw_texture_rect(tex, Rect2(x, y, 620, 360), false, Color(0, 0.02, 0.08, 0.24))
	var night: float = _mix(dist + 300.0, "night")
	if night > 0.0:
		draw_rect(Rect2(-30, -30, 1340, 780), Color(0.01, 0.02, 0.12, night * 0.75))
	var zi := _zi(dist + 300.0)
	if zi == 3:
		draw_rect(Rect2(-30, -30, 1340, 780), Color(0.45, 0.2, 0.08, 0.14))
		for i in 7:
			var y := fposmod(i * 210.0 + flow * 0.6 + time * 20.0, 1100.0) - 200.0
			var x := fposmod(i * 317.0 - time * 45.0, 1600.0) - 200.0
			draw_texture_rect(tex, Rect2(x, y, 420, 220), false, Color(0.55, 0.45, 0.42, 0.22))
		for i in 60:
			var q := Vector2(fposmod(i * 131.0 + sin(time + i) * 30.0, 1280.0), fposmod(i * 67.0 - time * 60.0, 720.0))
			draw_rect(Rect2(q, Vector2(3, 3)), Color(1.0, 0.6, 0.2, 0.8) if i % 3 == 0 else Color(0.7, 0.68, 0.66, 0.6))
	elif zi == 0 or zi == 1:
		for i in 26:
			var q := Vector2(fposmod(i * 197.0 + time * 34.0 + sin(time * 2.0 + i) * 24.0, 1340.0) - 30.0, fposmod(i * 89.0 + flow * 0.9, 760.0) - 20.0)
			draw_set_transform(q, time * 2.0 + i, Vector2.ONE)
			RioArte.elipse(self, Vector2.ZERO, 6.0, 2.8, Color(1.0, 0.8, 0.3, 0.85) if zi == 0 else Color(0.8, 0.95, 0.35, 0.85))
			draw_set_transform(Vector2.ZERO)
	var storm := 1.0 if zi == 5 else 0.0
	if rain_t > 0.0 or storm > 0.0:
		var drops := 240 if rain_t > 0.0 else 120
		var lines := PackedVector2Array()
		for i in drops:
			var q := Vector2(fposmod(i * 97.0 - time * 180.0, 1400.0) - 60.0, fposmod(i * 53.0 + time * (900.0 + i % 7 * 60.0), 780.0) - 40.0)
			lines.append(q)
			lines.append(q + Vector2(-6, 26))
		draw_multiline(lines, Color(0.75, 0.9, 1.0, 0.65 if rain_t > 0.0 else 0.35), 2.0)


func _draw_bolts() -> void:
	for b in bolts:
		var x: float = b["x"]
		var t: float = b["t"]
		if not b["hit"]:
			var a := 0.25 + 0.35 * absf(sin(t * 18.0))
			draw_rect(Rect2(x - 30, 0, 60, 720), Color(1.0, 1.0, 0.6, a * 0.3))
			Gfx.text(self, "!", Vector2(x, 120), 56, Color(1.0, 0.95, 0.3), HORIZONTAL_ALIGNMENT_CENTER, 8)
			continue
		var pts := PackedVector2Array()
		for i in 13:
			pts.append(Vector2(x + (randf_range(-26.0, 26.0) if i > 0 else 0.0), i * 60.0))
		draw_polyline(pts, Color(0.6, 0.75, 1.0, 0.6), 22.0, true)
		draw_polyline(pts, Color.WHITE, 6.0, true)
		draw_rect(Rect2(-30, -30, 1340, 780), Color(0.85, 0.9, 1.0, 0.22))


## Luzes somadas por cima: sol, vaga-lumes, brilho dos itens, olhos e brasas.
func _draw_glow() -> void:
	var sky: Color = _mix(dist + 300.0, "sky")
	var night: float = _mix(dist + 300.0, "night")
	RioArte.brilho(_glow, Vector2(130, 40), 620.0, Color(sky.r, sky.g, sky.b, 0.16))
	for e in ents:
		var y := _y(float(e["s"]))
		if y < -60.0 or y > 780.0:
			continue
		var p := Vector2(float(e["x"]), y)
		match String(e["k"]):
			"fonte":
				RioArte.brilho(_glow, p, 70.0, Color(0.2, 0.7, 1.0, 0.3 + 0.12 * sin(time * 5.0)))
			"fruta":
				RioArte.brilho(_glow, p, 58.0, Color(1.0, 0.8, 0.3, 0.45))
			"ninho":
				RioArte.brilho(_glow, p, 48.0, Color(1.0, 0.75, 0.2, 0.25))
			"gaviao", "morcego", "jacare":
				if night > 0.15:
					RioArte.brilho(_glow, _pos(e), 34.0, Color(1.0, 0.35, 0.1, 0.55))
	for b in seeds:
		RioArte.brilho(_glow, Vector2(float(b["x"]), float(b["y"])), 18.0 + night * 30.0, Color(1.0, 0.7, 0.2, 0.4))
	for b in shots:
		RioArte.brilho(_glow, b["p"], 40.0, Color(1.0, 0.4, 0.1, 0.55))
	if night > 0.15:
		if state != State.DEAD:
			RioArte.brilho(_glow, Vector2(bx, PY - 30.0), 200.0, Color(0.45, 0.65, 1.0, night * 0.9))
		for i in 34:
			var q := Vector2(
				fposmod(i * 211.0 + sin(time * 0.7 + i) * 60.0, 1280.0),
				fposmod(i * 97.0 + flow * 0.8 + cos(time * 0.9 + i * 2.0) * 40.0, 760.0) - 20.0
			)
			var a := 0.35 + 0.65 * maxf(0.0, sin(time * 2.5 + i * 1.7))
			RioArte.brilho(_glow, q, 16.0, Color(0.75, 1.0, 0.3, a * minf(1.0, night * 2.0)))
			_glow.draw_circle(q, 1.8, Color(0.9, 1.0, 0.6, a))
	if not boss.is_empty():
		RioArte.brilho(_glow, boss["pos"], 210.0, Color(1.0, 0.35, 0.1, 0.22))


# ----------------------------------------------------------------------- painel

func _draw_status() -> void:
	for i in lives:
		draw_circle(Vector2(38 + i * 40.0, 92), 18.0, Color(0.6, 0.85, 1.0, 0.85))
		RioArte.tucano(self, Vector2(38 + i * 40.0, 92), 1.6, 0.0, 0.36)
	# água, no lugar do combustível
	var bar := Rect2(430, 680, 420, 22)
	Gfx.panel(self, bar.grow(6), Color(0.03, 0.07, 0.14, 0.75), 17.0, 2.0, Color(0.6, 0.85, 1.0, 0.7))
	var frac := clampf(water / 100.0, 0.0, 1.0)
	var low := water < 25.0 and int(time * 6.0) % 2 == 0
	var col := Color(1.0, 0.4, 0.3) if low else Color(0.2, 0.7, 1.0)
	if frac > 0.02:
		Gfx.panel(self, Rect2(bar.position, Vector2(bar.size.x * frac, bar.size.y)), col, 11.0)
		draw_rect(Rect2(bar.position + Vector2(8, 4), Vector2(maxf(0.0, bar.size.x * frac - 16.0), 4)), Color(1, 1, 1, 0.4))
	Gfx.text(self, "ÁGUA", Vector2(640, 698), 18, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 5)
	# canto da chuva
	var c := Vector2(894, 691)
	var full := rain >= 100.0
	draw_circle(c, 25.0, Color(0.03, 0.07, 0.14, 0.8))
	draw_arc(c, 22.0, -PI * 0.5, -PI * 0.5 + TAU * rain / 100.0, 40, Color(0.65, 0.92, 1.0) if not full else Color(1.0, 0.9, 0.4), 6.0, true)
	RioArte.elipse(self, c + Vector2(-6, 0), 8.0, 6.0, Color.WHITE)
	RioArte.elipse(self, c + Vector2(5, -2), 10.0, 8.0, Color.WHITE)
	if full:
		var pulse := 1.0 + sin(time * 7.0) * 0.06
		Gfx.text(self, "CANTO PRONTO!  (C)", Vector2(1010, 697), int(18 * pulse), Color(1.0, 0.92, 0.45), HORIZONTAL_ALIGNMENT_CENTER, 5)
	var powers := ""
	if triple_t > 0.0:
		powers += "Tiro triplo %ds   " % ceili(triple_t)
	if rapid_t > 0.0:
		powers += "Tiro rápido %ds" % ceili(rapid_t)
	if powers != "":
		Gfx.text(self, powers, Vector2(640, 662), 18, Color(1.0, 0.85, 0.4), HORIZONTAL_ALIGNMENT_CENTER, 5)
	if state == State.READY:
		_draw_story()
	elif banner_t > 0.0 and state == State.PLAY:
		var a := clampf(minf(banner_t, 3.6 - banner_t) * 2.0, 0.0, 1.0)
		var z := _zone()
		Gfx.text(self, z["name"], Vector2(640, 215), 50, Color(1.0, 0.93, 0.7, a), HORIZONTAL_ALIGNMENT_CENTER, 12, Color(0, 0, 0, 0.7 * a))
		Gfx.text(self, z["sub"], Vector2(640, 255), 22, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_CENTER, 6, Color(0, 0, 0, 0.7 * a))


func _draw_story() -> void:
	Gfx.panel(self, Rect2(260, 120, 760, 330), Color(0.05, 0.08, 0.16, 0.86), 30.0, 3.0, Color(1.0, 0.65, 0.15), 24.0)
	Gfx.text(self, "RIO ACIMA", Vector2(640, 190), 62, Color(1.0, 0.72, 0.2), HORIZONTAL_ALIGNMENT_CENTER, 12)
	var lines: Array[String] = [
		"A Grande Seca chegou e o rio está sumindo.",
		"Pipo, o tucano, vai subi-lo até a nascente para acordar a chuva.",
	]
	for i in lines.size():
		Gfx.text(self, lines[i], Vector2(640, 232 + i * 30), 22, Color.WHITE)
	Gfx.text(self, "← → voa   ↑ ↓ velocidade   Espaço ou clique: sementes", Vector2(640, 316), 20, Color(0.7, 0.9, 1.0))
	Gfx.text(self, "C ou botão direito: Canto da Chuva, quando a nuvem encher", Vector2(640, 344), 20, Color(0.7, 0.9, 1.0))
	Gfx.text(self, "Beba nas vitórias-régias • atire nas árvores secas • resgate os filhotes", Vector2(640, 376), 19, Color(0.75, 1.0, 0.65))
	if state_t > 0.7:
		var a := 0.6 + 0.4 * sin(time * 5.0)
		Gfx.text(self, "Atire para começar", Vector2(640, 422), 26, Color(1.0, 0.92, 0.45, a))
