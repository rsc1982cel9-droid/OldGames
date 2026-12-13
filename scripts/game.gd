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
]

var touch_mode: bool = false

var _scores: Dictionary = {}
var _player: AudioStreamPlayer
var _playback: AudioStreamGeneratorPlayback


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
	for key in cfg.get_section_keys("scores"):
		_scores[key] = int(cfg.get_value("scores", key, 0))


func _save_scores() -> void:
	var cfg := ConfigFile.new()
	for key in _scores:
		cfg.set_value("scores", key, _scores[key])
	cfg.save(SAVE_PATH)


# ------------------------------------------------------------------ entrada

func _setup_input() -> void:
	var map := {
		"left": [KEY_LEFT, KEY_A],
		"right": [KEY_RIGHT, KEY_D],
		"up": [KEY_UP, KEY_W],
		"down": [KEY_DOWN, KEY_S],
		"action": [KEY_SPACE, KEY_Z, KEY_X],
	}
	for action: String in map:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for key: int in map[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key as Key
			InputMap.action_add_event(action, ev)


# --------------------------------------------------------------------- som

func _setup_audio() -> void:
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = MIX_RATE
	gen.buffer_length = 0.4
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
		"step":
			_tones([[500.0, 380.0, 0.05, 0]])
		"bark":
			# "au-au": dois latidos curtos com uma pausa
			_tones([[620.0, 260.0, 0.08, 1], [0.0, 0.0, 0.06, 0], [560.0, 240.0, 0.09, 1]])


func _tones(list: Array) -> void:
	if _playback == null:
		return
	for t: Array in list:
		var f0: float = t[0]
		var f1: float = t[1]
		var dur: float = t[2]
		var wave: int = t[3]
		var n := int(dur * MIX_RATE)
		if _playback.get_frames_available() < n:
			return
		var buf := PackedVector2Array()
		buf.resize(n)
		var phase := 0.0
		for i in n:
			var k := float(i) / n
			phase += lerpf(f0, f1, k) / MIX_RATE
			var s := 0.0
			if wave == 0:
				s = sin(phase * TAU)
			elif wave == 1:
				s = 1.0 if fmod(phase, 1.0) < 0.5 else -1.0
			else:
				s = randf() * 2.0 - 1.0
			s *= (1.0 - k) * 0.22
			buf[i] = Vector2(s, s)
		_playback.push_buffer(buf)
