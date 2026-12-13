class_name ArraiaFisica
## Física própria do pinball, no plano da mesa (520 x 1000, y cresce para o lado do jogador).
## A bola anda em passos pequenos, para nunca atravessar paredes nem palhetas.

const RAIO := 13.0
const GRAVIDADE := 900.0
const VEL_MAX := 2100.0
const PASSOS := 12
const MEIO := 237.5
const PIVO_E := Vector2(129.0, 880.0)
const PIVO_D := Vector2(346.0, 880.0)
const PALHETA := 90.0
const LANCADOR := Vector2(492.5, 955.0)

## Paredes: {"a", "b", "e" (elasticidade), "tipo", "chute", "unico" (normal), "ativo", "id"}
var paredes: Array[Dictionary] = []
## Rebatedores redondos: {"p", "r", "chute", "tipo", "id"}
var redondos: Array[Dictionary] = []
## Palhetas: {"pivo", "ang", "repouso", "cima", "vel", "apertada"}
var palhetas: Array[Dictionary] = []
## Toques do último passo: {"tipo", "id", "p", "forca"}
var toques: Array[Dictionary] = []


func _init() -> void:
	# moldura: lados e o arco do alto
	_parede(Vector2(5, 260), Vector2(5, 1040))
	_parede(Vector2(515, 260), Vector2(515, 990))
	var anterior := Vector2(5, 260)
	for i in range(1, 33):
		var a := PI + i * PI / 32.0
		var p := Vector2(260, 260) + Vector2(cos(a), sin(a)) * 255.0
		_parede(anterior, p, 0.3)
		anterior = p
	# desvio do alto à esquerda: joga para o meio a bola que vem contornando o arco
	_parede(Vector2(5, 205), Vector2(44, 262), 0.4)
	# canaleta do lançador e a portinhola que só deixa subir
	_parede(Vector2(470, 300), Vector2(470, 990))
	_parede(Vector2(470, 975), Vector2(515, 975), 0.1)
	paredes.append({"a": Vector2(470, 300), "b": Vector2(515, 255), "e": 0.3, "tipo": "portao", "chute": 0.0,
		"unico": Vector2(-0.707, -0.707), "ativo": true, "id": 0})
	# guias das canaletas de baixo
	for lado: float in [-1.0, 1.0]:
		var x := MEIO + lado * 200.0
		_parede(Vector2(x, 715), Vector2(x, 815))
		_parede(Vector2(x, 815), Vector2(MEIO + lado * 112.0, 871), 0.2)
		# tampa da saída lateral: quem desce pelo canto volta para a palheta
		_parede(Vector2(MEIO + lado * 232.5, 684), Vector2(x, 715), 0.5)
		# estilingues acima das palhetas
		var alto := Vector2(MEIO + lado * 152.0, 692)
		var canto := Vector2(MEIO + lado * 152.0, 788)
		var ponta := Vector2(MEIO + lado * 100.0, 822)
		_parede(alto, canto, 0.3)
		_parede(canto, ponta, 0.3)
		_parede(alto, ponta, 0.4, "estilingue", 430.0, 0 if lado < 0.0 else 1)
	# divisórias das três raias do alto
	for x: float in [160.0, 215.0, 270.0, 325.0]:
		_parede(Vector2(x, 80), Vector2(x, 130), 0.4)
	# barraquinhas que caem (parede da esquerda)
	# (rentes à parede, para a bola não entalar atrás delas)
	for i in 4:
		_parede(Vector2(24, 440 + i * 40), Vector2(24, 478 + i * 40), 0.35, "barraca", 140.0, i)
	_parede(Vector2(5, 418), Vector2(24, 440), 0.3)
	_parede(Vector2(24, 598), Vector2(5, 614), 0.3)
	# alvos das comidas (parede da direita)
	for i in 3:
		_parede(Vector2(440, 440 + i * 52), Vector2(440, 476 + i * 52), 0.4, "comida", 220.0, i)
		_parede(Vector2(440, 440 + i * 52), Vector2(466, 436 + i * 52), 0.3)
	_parede(Vector2(466, 436), Vector2(470, 400), 0.3)
	_parede(Vector2(440, 580), Vector2(468, 596), 0.3)
	# balões
	var baloes: Array[Vector2] = [Vector2(165, 245), Vector2(312, 228), Vector2(240, 345)]
	for i in 3:
		redondos.append({"p": baloes[i], "r": 31.0, "chute": 520.0, "tipo": "balao", "id": i})
	# pinos de borracha
	for p: Vector2 in [Vector2(96, 205), Vector2(405, 330), Vector2(140, 640), Vector2(335, 640)]:
		redondos.append({"p": p, "r": 9.0, "chute": 0.0, "tipo": "pino", "id": 0})
	for lado: float in [-1.0, 1.0]:
		var repouso := 0.5 if lado < 0.0 else PI - 0.5
		var cima := -0.52 if lado < 0.0 else PI + 0.52
		palhetas.append({"pivo": PIVO_E if lado < 0.0 else PIVO_D, "ang": repouso, "repouso": repouso, "cima": cima, "vel": 0.0, "apertada": false})


func _parede(a: Vector2, b: Vector2, e: float = 0.42, tipo: String = "", chute: float = 0.0, id: int = 0) -> void:
	paredes.append({"a": a, "b": b, "e": e, "tipo": tipo, "chute": chute, "unico": Vector2.ZERO, "ativo": true, "id": id})


func ativar(tipo: String, id: int, sim: bool) -> void:
	for w in paredes:
		if w["tipo"] == tipo and w["id"] == id:
			w["ativo"] = sim


func ponta(k: int) -> Vector2:
	var f := palhetas[k]
	return Vector2(f["pivo"]) + Vector2.from_angle(f["ang"]) * PALHETA


## Avança a simulação. Cada bola é {"p", "v", "presa" (bool)}.
func passo(delta: float, bolas: Array[Dictionary]) -> void:
	toques.clear()
	var dt := delta / PASSOS
	for s in PASSOS:
		for f in palhetas:
			var alvo: float = f["cima"] if f["apertada"] else f["repouso"]
			var antes: float = f["ang"]
			f["ang"] = move_toward(antes, alvo, (19.0 if f["apertada"] else 11.0) * dt)
			f["vel"] = (float(f["ang"]) - antes) / dt
		for b in bolas:
			if not b["presa"]:
				_mover(b, dt)
		for i in bolas.size():
			for j in range(i + 1, bolas.size()):
				_bola_com_bola(bolas[i], bolas[j])


func _mover(b: Dictionary, dt: float) -> void:
	var p: Vector2 = b["p"]
	var v: Vector2 = b["v"]
	v.y += GRAVIDADE * dt
	v *= 1.0 - 0.12 * dt
	v = v.limit_length(VEL_MAX)
	p += v * dt
	for w in paredes:
		if not w["ativo"]:
			continue
		var a: Vector2 = w["a"]
		var q := Geometry2D.get_closest_point_to_segment(p, a, w["b"])
		var d := p - q
		var dist := d.length()
		if dist >= RAIO:
			continue
		var unico: Vector2 = w["unico"]
		var n: Vector2
		if unico != Vector2.ZERO:
			if (p - a).dot(unico) <= 0.0 or v.dot(unico) >= 0.0:
				continue
			n = unico
		else:
			n = d / dist if dist > 0.001 else (Vector2(w["b"]) - a).orthogonal().normalized()
		p = q + n * RAIO
		var vn := v.dot(n)
		if vn < 0.0:
			v -= n * vn * (1.0 + float(w["e"]))
			var forte := -vn
			if float(w["chute"]) > 0.0 and forte > 45.0:
				v += n * float(w["chute"])
				toques.append({"tipo": w["tipo"], "id": w["id"], "p": q, "forca": forte})
			elif forte > 260.0:
				toques.append({"tipo": "parede", "id": 0, "p": q, "forca": forte})
	for o in redondos:
		var d := p - Vector2(o["p"])
		var dist := d.length()
		var soma: float = RAIO + float(o["r"])
		if dist >= soma or dist < 0.001:
			continue
		var n := d / dist
		p = Vector2(o["p"]) + n * soma
		var vn := v.dot(n)
		if vn < 0.0:
			v -= n * vn * 1.5
		if float(o["chute"]) > 0.0:
			v = n * maxf(float(o["chute"]), v.dot(n)) + n.orthogonal() * v.dot(n.orthogonal())
			toques.append({"tipo": o["tipo"], "id": o["id"], "p": o["p"], "forca": float(o["chute"])})
	for f in palhetas:
		var pivo: Vector2 = f["pivo"]
		var fim := pivo + Vector2.from_angle(f["ang"]) * PALHETA
		var q := Geometry2D.get_closest_point_to_segment(p, pivo, fim)
		var d := p - q
		var dist := d.length()
		var t := q.distance_to(pivo) / PALHETA
		var soma := RAIO + lerpf(12.0, 7.5, t)
		if dist >= soma:
			continue
		var n := d / dist if dist > 0.001 else Vector2.UP
		p = q + n * soma
		var braco := q - pivo
		var vs := Vector2(-braco.y, braco.x) * float(f["vel"])
		var rel := v - vs
		var vn := rel.dot(n)
		if vn < 0.0:
			rel -= n * vn * 1.3
			v = rel + vs
	b["p"] = p
	b["v"] = v.limit_length(VEL_MAX)


func _bola_com_bola(a: Dictionary, b: Dictionary) -> void:
	if a["presa"] or b["presa"]:
		return
	var d := Vector2(b["p"]) - Vector2(a["p"])
	var dist := d.length()
	if dist >= RAIO * 2.0 or dist < 0.001:
		return
	var n := d / dist
	var sobra := (RAIO * 2.0 - dist) * 0.5
	a["p"] = Vector2(a["p"]) - n * sobra
	b["p"] = Vector2(b["p"]) + n * sobra
	var rel := (Vector2(b["v"]) - Vector2(a["v"])).dot(n)
	if rel < 0.0:
		a["v"] = Vector2(a["v"]) + n * rel * 0.95
		b["v"] = Vector2(b["v"]) - n * rel * 0.95
