extends Node
## Autoload "Game": navegação entre cenas, recordes, ações de entrada e sons sintéticos.

signal touch_mode_enabled

const SAVE_PATH := "user://oldgames.cfg"
const MENU_SCENE := "res://scenes/menu.tscn"
const MIX_RATE := 22050.0

var games: Array[Dictionary] = [
	{
		"id": "bebe",
		"title": "Pegue seu Bebê",
		"desc": "Corra pelo shopping atrás do pequeno fugitivo antes que o tempo acabe!",
		"scene": "res://games/pegue_seu_bebe/pegue_seu_bebe.tscn",
		"color": Color(1.0, 0.45, 0.55),
	},
	{
		"id": "sorvete",
		"title": "Sorvete Derretido",
		"desc": "Pule nos blocos de gelo e monte o sorvete antes que o sol derreta tudo!",
		"scene": "res://games/sorvete_derretido/sorvete_derretido.tscn",
		"color": Color(0.35, 0.8, 1.0),
	},
	{
		"id": "brinquedos",
		"title": "Invasão dos Brinquedos",
		"desc": "Defenda o quarto das ondas de brinquedos malucos!",
		"scene": "res://games/invasao_brinquedos/invasao_brinquedos.tscn",
		"color": Color(1.0, 0.8, 0.25),
	},
	{
		"id": "ratinho",
		"title": "Ratinho na Despensa",
		"desc": "Junte as migalhas entre as prateleiras e fuja dos gatos!",
		"scene": "res://games/ratinho_despensa/ratinho_despensa.tscn",
		"color": Color(0.75, 0.55, 1.0),
	},
	{
		"id": "entrega",
		"title": "Entrega Expressa",
		"desc": "Acelere no trânsito e entregue a pizza antes que esfrie!",
		"scene": "res://games/entrega_expressa/entrega_expressa.tscn",
		"color": Color(1.0, 0.5, 0.2),
	},
	{
		"id": "tesouro",
		"title": "Caça ao Tesouro da Vovó",
		"desc": "Atravesse a floresta, junte o mapa e ache o baú antes do pôr do sol!",
		"scene": "res://games/tesouro_vovo/tesouro_vovo.tscn",
		"color": Color(0.45, 0.85, 0.4),
	},
	{
		"id": "robo",
		"title": "Robô Faxineiro",
		"desc": "Aspire o tapete antes das visitas e desvie do cachorro Biscoito!",
		"scene": "res://games/robo_faxineiro/robo_faxineiro.tscn",
		"color": Color(0.3, 0.9, 0.8),
	},
	{
		"id": "rio",
		"title": "Rio Acima",
		"desc": "Voe com o tucano Pipo até a nascente e traga a chuva de volta!",
		"scene": "res://games/rio_acima/rio_acima.tscn",
		"color": Color(1.0, 0.65, 0.15),
	},
	{
		"id": "rolima",
		"title": "Grande Prêmio Rolimã",
		"desc": "Oito corridas de carrinho de rolimã, com turbo de garrafa e oficina!",
		"scene": "res://games/gp_rolima/gp_rolima.tscn",
		"color": Color(1.0, 0.75, 0.2),
	},
	{
		"id": "arraia",
		"title": "Arraiá do Pinball",
		"desc": "Pinball de festa junina: complete as missões e acenda a fogueira!",
		"scene": "res://games/arraia/arraia.tscn",
		"color": Color(0.95, 0.35, 0.4),
	},
]

var touch_mode: bool = false

var _scores: Dictionary = {}
var _player: AudioStreamPlayer
var _playback: AudioStreamGeneratorPlayback
## Sons tocando ao mesmo tempo: {"buf": PackedFloat32Array, "pos": int}. Misturados a cada quadro.
var _voices: Array[Dictionary] = []
## Música de fundo: tema atual, tempo até a próxima nota e posição na melodia.
var musica_ligada: bool = true
var musica_ritmo: float = 1.0
var _tema: String = ""
var _nota_t: float = 0.0
var _nota_i: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	touch_mode = (
		DisplayServer.is_touchscreen_available()
		or OS.has_feature("web_android")
		or OS.has_feature("web_ios")
	)
	_setup_input()
	_load_scores()
	_setup_audio()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_M:
		musica_ligada = not musica_ligada
		_save_scores()
	if not touch_mode and event is InputEventScreenTouch:
		touch_mode = true
		touch_mode_enabled.emit()


# ---------------------------------------------------------------- navegação

func go_menu() -> void:
	get_tree().change_scene_to_file(MENU_SCENE)


func play(index: int) -> void:
	get_tree().change_scene_to_file(games[index]["scene"])


# ----------------------------------------------------------------- recordes

func get_best(id: String) -> int:
	return int(_scores.get(id, 0))


## Registra a pontuação; devolve true se for um novo recorde.
func submit_score(id: String, score: int) -> bool:
	if score > get_best(id):
		_scores[id] = score
		_save_scores()
		return true
	return false


func _load_scores() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	musica_ligada = bool(cfg.get_value("opcoes", "musica", true))
	if not cfg.has_section("scores"):
		return
	for key in cfg.get_section_keys("scores"):
		_scores[key] = int(cfg.get_value("scores", key, 0))


func _save_scores() -> void:
	var cfg := ConfigFile.new()
	for key in _scores:
		cfg.set_value("scores", key, _scores[key])
	cfg.set_value("opcoes", "musica", musica_ligada)
	cfg.save(SAVE_PATH)


# ------------------------------------------------------------------ entrada

func _setup_input() -> void:
	var map := {
		"left": [KEY_LEFT, KEY_A],
		"right": [KEY_RIGHT, KEY_D],
		"up": [KEY_UP, KEY_W],
		"down": [KEY_DOWN, KEY_S],
		"action": [KEY_SPACE, KEY_Z, KEY_X],
		"special": [KEY_C, KEY_SHIFT, KEY_V],
	}
	for action: String in map:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for key: int in map[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key as Key
			InputMap.action_add_event(action, ev)
	var right_click := InputEventMouseButton.new()
	right_click.button_index = MOUSE_BUTTON_RIGHT
	InputMap.action_add_event("special", right_click)


# --------------------------------------------------------------------- som

func _setup_audio() -> void:
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = MIX_RATE
	gen.buffer_length = 0.15
	_player = AudioStreamPlayer.new()
	_player.stream = gen
	_player.volume_db = 0.0
	# O gerador de áudio não pode ser "sampled" na web: força reprodução por stream.
	_player.playback_type = AudioServer.PLAYBACK_TYPE_STREAM
	add_child(_player)
	_player.play()
	_playback = _player.get_stream_playback() as AudioStreamGeneratorPlayback


## Efeitos sonoros sintetizados (sem arquivos de áudio).
func sfx(kind: String) -> void:
	match kind:
		"coin":
			_tones([[880.0, 880.0, 0.06, 1], [1320.0, 1320.0, 0.10, 1]])
		"jump":
			_tones([[260.0, 520.0, 0.07, 1], [520.0, 900.0, 0.11, 0]])
		"land":
			_tones([[160.0, 60.0, 0.07, 0], [0.0, 0.0, 0.04, 2]])
		"hit":
			_tones([[200.0, 80.0, 0.22, 2]])
		"win":
			_tones([[523.0, 523.0, 0.09, 1], [659.0, 659.0, 0.09, 1], [784.0, 784.0, 0.09, 1], [1046.0, 1046.0, 0.16, 1]])
		"lose":
			_tones([[440.0, 440.0, 0.14, 1], [330.0, 330.0, 0.14, 1], [220.0, 160.0, 0.28, 1]])
		"shoot":
			_tones([[1100.0, 300.0, 0.10, 1]])
		"boom":
			_tones([[300.0, 60.0, 0.20, 2]])
		"seed":
			_tones([[760.0, 420.0, 0.06, 0]], 0.13)
		"thunder":
			_tones([[0.0, 0.0, 0.5, 2], [90.0, 40.0, 0.3, 0]], 0.2)
		"step":
			_tones([[500.0, 380.0, 0.05, 0]])
		"ready":
			# última bola: sorvete completo
			_tones([[784.0, 784.0, 0.07, 0], [988.0, 988.0, 0.07, 0], [1175.0, 1175.0, 0.07, 0], [1568.0, 1568.0, 0.22, 0]])
		"success":
			# fanfarra de vitória: melodia + acompanhamento tocando juntos
			_tones([
				[523.0, 523.0, 0.11, 1], [659.0, 659.0, 0.11, 1], [784.0, 784.0, 0.11, 1],
				[1046.0, 1046.0, 0.16, 1], [0.0, 0.0, 0.05, 0], [784.0, 784.0, 0.09, 1],
				[1046.0, 1046.0, 0.45, 1],
			], 0.16)
			_tones([
				[262.0, 262.0, 0.33, 0], [392.0, 392.0, 0.21, 0], [0.0, 0.0, 0.05, 0],
				[523.0, 523.0, 0.09, 0], [659.0, 659.0, 0.45, 0],
			], 0.22)
		"footstep":
			# passo curto e abafado, com um pouco de variação para não soar repetido
			var f := randf_range(150.0, 185.0)
			_tones([[f, f * 0.55, 0.035, 0], [0.0, 0.0, 0.012, 2]], 0.2)
		"crumb_a":
			_tones([[900.0, 1100.0, 0.035, 0]], 0.14)
		"crumb_b":
			_tones([[1100.0, 900.0, 0.035, 0]], 0.14)
		"meow":
			_tones([[500.0, 820.0, 0.12, 1], [820.0, 420.0, 0.26, 1]], 0.09)
		"snap":
			_tones([[900.0, 900.0, 0.03, 2], [240.0, 90.0, 0.09, 1]], 0.25)
		"skid":
			_tones([[0.0, 0.0, 0.28, 2], [700.0, 420.0, 0.12, 0]], 0.14)
		"splash":
			_tones([[0.0, 0.0, 0.3, 2], [320.0, 90.0, 0.16, 0]], 0.18)
		"swing":
			_tones([[220.0, 560.0, 0.22, 0]], 0.18)
		"monkey":
			_tones([[600.0, 950.0, 0.07, 1], [0.0, 0.0, 0.05, 0], [650.0, 1000.0, 0.08, 1]], 0.08)
		"bark":
			# "au-au": dois latidos curtos com uma pausa
			_tones([[620.0, 260.0, 0.08, 1], [0.0, 0.0, 0.06, 0], [560.0, 240.0, 0.09, 1]])


## Uma nota suave, usada nas músicas de fundo.
func note(freq: float, dur: float, volume: float) -> void:
	_tones([[freq, freq, dur, 0]], volume)


## Ronco curto do motor; chamado repetidamente enquanto a moto roda.
func engine(freq: float) -> void:
	_tones([[freq, freq * 1.03, 0.1, 1]], 0.035)


## Gera uma sequência de notas [freq_inicial, freq_final, duração, onda] e põe para tocar.
## Onda: 0 = seno, 1 = quadrada, 2 = ruído. Cada chamada vira uma voz misturada com as outras.
func _tones(list: Array, volume: float = 0.22) -> void:
	if _playback == null:
		return
	var buf := PackedFloat32Array()
	for t: Array in list:
		var f0: float = t[0]
		var f1: float = t[1]
		var dur: float = t[2]
		var wave: int = t[3]
		var n := int(dur * MIX_RATE)
		var start := buf.size()
		buf.resize(start + n)
		var phase := 0.0
		for i in n:
			var k := float(i) / n
			phase += lerpf(f0, f1, k) / MIX_RATE
			var s := 0.0
			if f0 <= 0.0 and wave != 2:
				s = 0.0
			elif wave == 0:
				s = sin(phase * TAU)
			elif wave == 1:
				s = 1.0 if fmod(phase, 1.0) < 0.5 else -1.0
			else:
				s = randf() * 2.0 - 1.0
			# ataque curto evita estalos; depois a nota some aos poucos
			var env := minf(1.0, i / 60.0) * (1.0 - k * 0.85)
			buf[start + i] = s * env * volume
	if _voices.size() >= 14:
		_voices.pop_front()
	_voices.append({"buf": buf, "pos": 0})


func _process(delta: float) -> void:
	_tocar_tema(delta)
	_mix()


## Troca o tema de fundo ("" = silêncio). Chamar de novo com o mesmo tema não reinicia.
func tocar_musica(tema: String) -> void:
	musica_ritmo = 1.0
	if tema == _tema:
		return
	_tema = tema
	_nota_i = 0
	_nota_t = 0.3


func _tocar_tema(delta: float) -> void:
	if not musica_ligada or not Musica.TEMAS.has(_tema):
		return
	_nota_t -= delta
	if _nota_t > 0.0:
		return
	var tema: Dictionary = Musica.TEMAS[_tema]
	var passo: float = float(tema["passo"]) / musica_ritmo
	_nota_t += passo
	var melodia: Array = tema["melodia"]
	var grau: int = melodia[_nota_i % melodia.size()]
	if grau >= 0:
		var f := Musica.frequencia(tema, grau)
		_tones([[f, f, minf(0.34, passo * 1.5), int(tema["onda"])]], float(tema["volume"]))
	if _nota_i % 4 == 0:
		var baixo: Array = tema["baixo"]
		var b := Musica.frequencia(tema, int(baixo[(_nota_i / 4) % baixo.size()])) * 0.25
		_tones([[b, b, passo * 3.0, 0]], 0.09)
	elif _nota_i % 2 == 0:
		# chocalho bem baixinho marcando o tempo
		_tones([[0.0, 0.0, 0.025, 2]], 0.025)
	_nota_i += 1


## Soma as vozes ativas e entrega ao gerador só o que cabe no buffer (baixa latência).
func _mix() -> void:
	if _playback == null:
		return
	var n := _playback.get_frames_available()
	if n <= 0:
		return
	var out := PackedFloat32Array()
	out.resize(n)
	for vi in range(_voices.size() - 1, -1, -1):
		var v := _voices[vi]
		var buf: PackedFloat32Array = v["buf"]
		var pos: int = v["pos"]
		var m := mini(n, buf.size() - pos)
		for i in m:
			out[i] += buf[pos + i]
		pos += m
		if pos >= buf.size():
			_voices.remove_at(vi)
		else:
			v["pos"] = pos
	var frames := PackedVector2Array()
	frames.resize(n)
	for i in n:
		var x := clampf(out[i], -1.0, 1.0)
		frames[i] = Vector2(x, x)
	_playback.push_buffer(frames)
