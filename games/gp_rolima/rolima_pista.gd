class_name RolimaPista
## Uma pista: traçado fechado em coordenadas de tela (1280x720) e o cenário 3D em volta.

const ESCALA := 40.0
const PASSO := 8.0

const PISTAS: Array[Dictionary] = [
	{"nome": "Praça da Matriz", "tema": "praca", "largura": 204.0, "pontos": [
		[310,140], [640,134], [980,140], [1155,250], [1160,500], [990,662], [640,668], [290,662], [122,500], [125,250]]},
	{"nome": "Feira de Sábado", "tema": "feira", "largura": 196.0, "pontos": [
		[250,145], [430,140], [640,285], [850,140], [1040,145], [1162,300], [1158,510], [990,662], [640,664], [290,662], [125,510], [120,300]]},
	{"nome": "Praia do Coco", "tema": "praia", "largura": 190.0, "pontos": [
		[260,142], [440,138], [640,262], [840,138], [1030,142], [1162,320], [1140,560], [940,664], [640,530], [340,664], [140,560], [118,320]]},
	{"nome": "Sítio do Tonho", "tema": "sitio", "largura": 186.0, "pontos": [
		[220,140], [460,138], [640,215], [790,335], [1010,350], [1160,455], [1120,635], [900,664], [560,665], [230,664], [120,520], [120,260]]},
	{"nome": "Cais do Porto", "tema": "porto", "largura": 180.0, "pontos": [
		[220,140], [400,138], [640,305], [880,138], [1060,140], [1162,320], [1140,570], [980,664], [770,570], [640,548], [510,570], [300,664], [140,570], [120,320]]},
	{"nome": "Parque à Noite", "tema": "parque", "largura": 176.0, "pontos": [
		[230,140], [640,138], [1050,140], [1165,280], [1155,520], [1020,662], [640,665], [250,664], [122,540], [300,400], [122,260]]},
	{"nome": "Serra da Neblina", "tema": "serra", "largura": 172.0, "pontos": [
		[230,138], [640,136], [1050,138], [1165,250], [985,400], [1165,550], [1050,664], [640,666], [230,664], [120,550], [305,400], [120,250]]},
	{"nome": "Grande Final", "tema": "final", "largura": 168.0, "pontos": [
		[230,138], [420,136], [640,275], [860,136], [1060,138], [1166,260], [1030,400], [1166,545], [1050,664], [860,660], [640,528], [420,660], [230,664], [120,540], [122,260]]},
]

var indice: int = 0
var nome: String = ""
var tema: String = ""
var meia: float = 55.0
## Pontos do meio da pista, a cada PASSO pixels, e a direção em cada um.
var meio: PackedVector2Array = PackedVector2Array()
var dirs: PackedVector2Array = PackedVector2Array()
var noite: bool = false
## Coisas que se mexem no cenário.
var torcida: Array[Node3D] = []
var baloes: Array[Node3D] = []
var girando: Array[Node3D] = []


func carregar(i: int) -> void:
	indice = i % PISTAS.size()
	var d: Dictionary = PISTAS[indice]
	nome = d["nome"]
	tema = d["tema"]
	meia = float(d["largura"]) * 0.5
	noite = tema == "parque" or tema == "final"
	var ctrl: Array = d["pontos"]
	var fino := PackedVector2Array()
	var n := ctrl.size()
	for k in n:
		var p0 := _v(ctrl[(k + n - 1) % n])
		var p1 := _v(ctrl[k])
		var p2 := _v(ctrl[(k + 1) % n])
		var p3 := _v(ctrl[(k + 2) % n])
		for j in 40:
			fino.append(p1.cubic_interpolate(p2, p0, p3, j / 40.0))
	# reamostra com distâncias iguais
	meio = PackedVector2Array([fino[0]])
	var resto := 0.0
	for k in fino.size():
		var a := fino[k]
		var b := fino[(k + 1) % fino.size()]
		var comp := a.distance_to(b)
		var andado := PASSO - resto
		while andado <= comp:
			meio.append(a.lerp(b, andado / comp))
			andado += PASSO
		resto = fmod(resto + comp, PASSO)
	if meio[meio.size() - 1].distance_to(meio[0]) < PASSO * 0.5:
		meio.remove_at(meio.size() - 1)
	dirs = PackedVector2Array()
	for k in meio.size():
		dirs.append((meio[(k + 1) % meio.size()] - meio[(k + meio.size() - 1) % meio.size()]).normalized())


static func _v(a: Array) -> Vector2:
	return Vector2(a[0], a[1])


static func mundo(p: Vector2, altura: float = 0.0) -> Vector3:
	return Vector3((p.x - 640.0) / ESCALA, altura, (p.y - 360.0) / ESCALA)


func ponto(i: int) -> Vector2:
	return meio[posmod(i, meio.size())]


func direcao(i: int) -> Vector2:
	return dirs[posmod(i, dirs.size())]


## Distância de um ponto qualquer até o meio da pista.
func distancia(p: Vector2) -> float:
	var melhor := 1.0e9
	for q in meio:
		melhor = minf(melhor, p.distance_squared_to(q))
	return sqrt(melhor)


# ------------------------------------------------------------------- cenário

func montar(pai: Node3D) -> void:
	torcida.clear()
	baloes.clear()
	girando.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 100 + indice
	_chao(pai)
	_asfalto(pai)
	_pneus(pai)
	_largada(pai)
	_enfeites(pai, rng)


func _chao(pai: Node3D) -> void:
	var cores: Dictionary = {
		"praca": [Color(0.2, 0.42, 0.16), Color(0.36, 0.58, 0.23)],
		"feira": [Color(0.4, 0.37, 0.38), Color(0.62, 0.57, 0.55)],
		"praia": [Color(0.72, 0.55, 0.32), Color(0.93, 0.78, 0.5)],
		"sitio": [Color(0.26, 0.42, 0.14), Color(0.5, 0.56, 0.22)],
		"porto": [Color(0.32, 0.34, 0.39), Color(0.5, 0.5, 0.53)],
		"parque": [Color(0.13, 0.32, 0.2), Color(0.24, 0.46, 0.28)],
		"serra": [Color(0.2, 0.4, 0.26), Color(0.42, 0.58, 0.36)],
		"final": [Color(0.22, 0.2, 0.32), Color(0.38, 0.34, 0.48)],
	}
	var c: Array = cores[tema]
	var plano := PlaneMesh.new()
	plano.size = Vector2(60, 40)
	RolimaArte.peca(pai, plano, RolimaArte.mat_ruido(c[0], c[1], 0.022, 0.16), Vector3(0, -0.02, 0))


## Faixa entre dois afastamentos do meio da pista; cores por trecho (vazio = usa o material).
func _faixa(de: float, ate: float, altura: float, cor_de: Callable) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := meio.size()
	for i in n:
		var cor: Color = cor_de.call(i)
		if cor.a <= 0.0:
			continue
		var j := (i + 1) % n
		var na := dirs[i].orthogonal()
		var nb := dirs[j].orthogonal()
		var a := mundo(meio[i] + na * de, altura)
		var b := mundo(meio[i] + na * ate, altura)
		var c := mundo(meio[j] + nb * ate, altura)
		var d := mundo(meio[j] + nb * de, altura)
		for v: Vector3 in [a, b, c, a, c, d]:
			st.set_normal(Vector3.UP)
			st.set_color(cor)
			st.add_vertex(v)
	return st.commit()


func _asfalto(pai: Node3D) -> void:
	var base := Color(0.2, 0.21, 0.25)
	var piso := RolimaArte.mat_ruido(base.darkened(0.22), base.lightened(0.14), 0.12, 0.45, 0.82)
	if tema == "sitio":
		piso = RolimaArte.mat_ruido(Color(0.44, 0.29, 0.17), Color(0.6, 0.42, 0.25), 0.025, 0.16, 0.95)
	var vivo := StandardMaterial3D.new()
	vivo.vertex_color_use_as_albedo = true
	vivo.roughness = 0.7
	vivo.cull_mode = BaseMaterial3D.CULL_DISABLED
	var liso: StandardMaterial3D = piso.duplicate()
	liso.cull_mode = BaseMaterial3D.CULL_DISABLED
	RolimaArte.peca(pai, _faixa(-meia - 5.0, meia + 5.0, 0.012, func(_i: int) -> Color: return Color.WHITE), liso, Vector3.ZERO)
	# zebras nas bordas
	var zebra := func(i: int) -> Color: return Color(0.9, 0.12, 0.12) if (i / 3) % 2 == 0 else Color(0.97, 0.95, 0.92)
	RolimaArte.peca(pai, _faixa(meia - 3.0, meia + 9.0, 0.025, zebra), vivo, Vector3.ZERO)
	RolimaArte.peca(pai, _faixa(-meia - 9.0, -meia + 3.0, 0.025, zebra), vivo, Vector3.ZERO)
	# linha central tracejada
	var tracos := func(i: int) -> Color: return Color(1.0, 0.86, 0.3) if i % 7 < 3 else Color(0, 0, 0, 0)
	RolimaArte.peca(pai, _faixa(-1.8, 1.8, 0.02, tracos), vivo, Vector3.ZERO)


## Pilhas de pneus coloridos logo depois da zebra, onde não invadem outro trecho.
func _pneus(pai: Node3D) -> void:
	var transf: Array[Transform3D] = []
	var cores: Array[Color] = []
	var paleta: Array[Color] = [Color(0.12, 0.12, 0.14), Color(0.12, 0.12, 0.14), Color(0.12, 0.12, 0.14), Color(0.85, 0.16, 0.14)]
	var cont := 0
	for i in range(0, meio.size(), 3):
		for lado: float in [-1.0, 1.0]:
			var p := meio[i] + dirs[i].orthogonal() * lado * (meia + 17.0)
			if distancia(p) < meia + 14.0:
				continue
			transf.append(Transform3D(Basis(), mundo(p, 0.08)))
			cores.append(paleta[cont % 4])
			transf.append(Transform3D(Basis(), mundo(p, 0.2)))
			cores.append(paleta[cont % 4])
			cont += 1
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = RolimaArte.anel(0.07, 0.2)
	mm.instance_count = transf.size()
	for i in transf.size():
		mm.set_instance_transform(i, transf[i])
		mm.set_instance_color(i, cores[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.6
	mi.material_override = m
	pai.add_child(mi)


func _largada(pai: Node3D) -> void:
	var d := dirs[0]
	var n := d.orthogonal()
	var giro := -d.angle()
	var casas := int(meia * 2.0 / 13.0)
	var passo := meia * 2.0 / casas
	for i in casas:
		for j in 2:
			var p := meio[0] + n * (-meia + (i + 0.5) * passo) + d * (j * 13.0 - 6.5)
			var cor := Color(0.97, 0.97, 0.97) if (i + j) % 2 == 0 else Color(0.06, 0.06, 0.07)
			RolimaArte.peca(pai, RolimaArte.caixa(13.0 / ESCALA, 0.02, passo / ESCALA), RolimaArte.mat(cor), mundo(p, 0.035), Vector3(0, giro, 0))
	# pórtico
	for lado: float in [-1.0, 1.0]:
		var pe := meio[0] + n * lado * (meia + 14.0)
		RolimaArte.peca(pai, RolimaArte.cilindro(0.09, 2.1), RolimaArte.mat(Color(0.85, 0.87, 0.92), 0.25, 0.8), mundo(pe, 1.05))
		RolimaArte.peca(pai, RolimaArte.esfera(0.16), RolimaArte.mat(Color(1.0, 0.3, 0.2), 0.3, 0.0, 1.5), mundo(pe, 2.2))
	for i in casas + 2:
		var p := meio[0] + n * (-meia - 14.0 + (i + 0.5) * (meia * 2.0 + 28.0) / (casas + 2))
		var cor := Color(0.95, 0.2, 0.25) if i % 2 == 0 else Color(1.0, 0.85, 0.2)
		var bandeirinha := RolimaArte.peca(pai, RolimaArte.telhado(0.26, 0.3, 0.03), RolimaArte.mat(cor, 0.8), mundo(p, 1.86), Vector3(PI, giro + PI / 2, 0))
		torcida.append(bandeirinha)


## Sorteia um lugar livre, longe da pista.
func _lugar(rng: RandomNumberGenerator, folga: float, ocupados: Array[Vector3]) -> Vector2:
	for tentativa in 60:
		var p := Vector2(rng.randf_range(-20, 1300), rng.randf_range(40, 760))
		# as atrações grandes precisam caber inteiras na tela
		if folga >= 70.0:
			p = Vector2(rng.randf_range(90, 1190), rng.randf_range(160, 640))
		if distancia(p) < meia + folga:
			continue
		var livre := true
		for o in ocupados:
			if Vector2(o.x, o.y).distance_to(p) < o.z + folga * 0.6:
				livre = false
				break
		if livre:
			ocupados.append(Vector3(p.x, p.y, folga * 0.6))
			return p
	return Vector2.INF


func _enfeites(pai: Node3D, rng: RandomNumberGenerator) -> void:
	var usados: Array[Vector3] = []
	var cores: Array[Color] = [Color(0.95, 0.3, 0.3), Color(0.25, 0.6, 1.0), Color(1.0, 0.8, 0.2), Color(0.45, 0.85, 0.4), Color(0.8, 0.45, 0.95), Color(1.0, 0.55, 0.2)]
	match tema:
		"praca":
			_fonte(pai, _lugar(rng, 100.0, usados))
			for i in 7:
				_por(pai, rng, 72.0, usados, func(p: Vector3) -> void: RolimaArte.casa(pai, p, rng.randf_range(-0.3, 0.3), cores[rng.randi() % 6].lightened(0.45), Color(0.72, 0.3, 0.2), false))
			for i in 30:
				_por(pai, rng, 38.0, usados, func(p: Vector3) -> void: RolimaArte.arvore(pai, p, rng.randf_range(0.7, 1.05), Color(0.22, 0.55, 0.22), rng))
		"feira":
			for i in 18:
				_por(pai, rng, 56.0, usados, func(p: Vector3) -> void: RolimaArte.barraca(pai, p, cores[rng.randi() % 6], rng.randf_range(-0.4, 0.4)))
			for i in 8:
				_por(pai, rng, 40.0, usados, func(p: Vector3) -> void: RolimaArte.arvore(pai, p, 0.7, Color(0.3, 0.6, 0.25), rng))
			for i in 24:
				_por(pai, rng, 24.0, usados, func(p: Vector3) -> void: RolimaArte.peca(pai, RolimaArte.caixa(0.42, 0.36, 0.42), RolimaArte.mat_ruido(Color(0.5, 0.3, 0.14), Color(0.78, 0.55, 0.3), 0.05, 1.5), p + Vector3(0, 0.18, 0), Vector3(0, rng.randf(), 0)))
		"praia":
			_agua(pai, Vector3(0, -0.005, 10.9), Vector2(60, 4.0))
			for i in 24:
				_por(pai, rng, 42.0, usados, func(p: Vector3) -> void: RolimaArte.palmeira(pai, p, rng.randf_range(0.75, 1.05), rng))
			for i in 12:
				_por(pai, rng, 36.0, usados, func(p: Vector3) -> void:
					var cor: Color = cores[rng.randi() % 6]
					RolimaArte.peca(pai, RolimaArte.cilindro(0.025, 0.9), RolimaArte.mat(Color.WHITE), p + Vector3(0, 0.45, 0))
					RolimaArte.peca(pai, RolimaArte.cilindro(0.62, 0.24, 0.02), RolimaArte.mat(cor), p + Vector3(0, 0.95, 0))
					RolimaArte.peca(pai, RolimaArte.caixa(0.45, 0.04, 0.9), RolimaArte.mat(cor.lightened(0.5)), p + Vector3(0.55, 0.03, 0.25), Vector3(0, rng.randf(), 0)))
		"sitio":
			for i in 2:
				_por(pai, rng, 76.0, usados, func(p: Vector3) -> void: RolimaArte.casa(pai, p, 0.0, Color(0.75, 0.2, 0.18), Color(0.55, 0.55, 0.6), false))
			for i in 20:
				_por(pai, rng, 40.0, usados, func(p: Vector3) -> void: RolimaArte.peca(pai, RolimaArte.cilindro(0.3, 0.5), RolimaArte.mat_ruido(Color(0.78, 0.6, 0.18), Color(1.0, 0.85, 0.4), 0.1, 2.0), p + Vector3(0, 0.3, 0), Vector3(PI / 2, rng.randf() * TAU, 0)))
			for i in 22:
				_por(pai, rng, 36.0, usados, func(p: Vector3) -> void: RolimaArte.arvore(pai, p, rng.randf_range(0.6, 0.95), Color(0.35, 0.55, 0.16), rng))
			for i in 60:
				_por(pai, rng, 18.0, usados, func(p: Vector3) -> void:
					RolimaArte.peca(pai, RolimaArte.cilindro(0.03, 0.5), RolimaArte.mat(Color(0.3, 0.55, 0.15)), p + Vector3(0, 0.25, 0))
					RolimaArte.peca(pai, RolimaArte.esfera(0.09), RolimaArte.mat(Color(1.0, 0.82, 0.25)), p + Vector3(0, 0.5, 0)))
		"porto":
			_agua(pai, Vector3(0, -0.005, 10.9), Vector2(60, 4.0))
			for i in 16:
				_por(pai, rng, 60.0, usados, func(p: Vector3) -> void:
					var cor: Color = cores[rng.randi() % 6].darkened(0.15)
					var alto := 1 + rng.randi() % 2
					for a in alto:
						var c := Node3D.new()
						c.position = p + Vector3(0, a * 0.62, 0)
						c.rotation.y = rng.randf_range(-0.15, 0.15)
						pai.add_child(c)
						RolimaArte.peca(c, RolimaArte.caixa(1.6, 0.6, 0.72), RolimaArte.mat(cor if a == 0 else cores[(rng.randi()) % 6].darkened(0.2), 0.5, 0.4), Vector3(0, 0.3, 0))
						for k in 7:
							RolimaArte.peca(c, RolimaArte.caixa(0.05, 0.54, 0.76), RolimaArte.mat(cor.darkened(0.25), 0.5, 0.4), Vector3(-0.66 + k * 0.22, 0.3, 0)))
			for i in 30:
				_por(pai, rng, 22.0, usados, func(p: Vector3) -> void:
					RolimaArte.peca(pai, RolimaArte.cilindro(0.17, 0.46), RolimaArte.mat(cores[rng.randi() % 3], 0.35, 0.6), p + Vector3(0, 0.23, 0)))
		"parque", "final":
			_roda_gigante(pai, _lugar(rng, 90.0, usados), cores)
			for i in 9:
				_por(pai, rng, 55.0, usados, func(p: Vector3) -> void: RolimaArte.barraca(pai, p, cores[rng.randi() % 6], rng.randf_range(-0.4, 0.4)))
			if tema == "final":
				for i in 5:
					_por(pai, rng, 70.0, usados, func(p: Vector3) -> void: RolimaArte.casa(pai, p, rng.randf_range(-0.3, 0.3), Color(0.6, 0.55, 0.75), Color(0.35, 0.25, 0.5), true))
			for i in 16:
				_por(pai, rng, 36.0, usados, func(p: Vector3) -> void: RolimaArte.arvore(pai, p, 0.75, Color(0.16, 0.42, 0.3), rng))
		"serra":
			for i in 10:
				_por(pai, rng, 62.0, usados, func(p: Vector3) -> void:
					RolimaArte.peca(pai, RolimaArte.cilindro(rng.randf_range(0.8, 1.3), rng.randf_range(1.0, 2.0), 0.1), RolimaArte.mat_ruido(Color(0.32, 0.3, 0.34), Color(0.62, 0.6, 0.62), 0.05, 0.7), p + Vector3(0, 0.6, 0), Vector3(0, rng.randf() * TAU, 0)))
			for i in 55:
				_por(pai, rng, 28.0, usados, func(p: Vector3) -> void:
					RolimaArte.peca(pai, RolimaArte.cilindro(0.08, 0.3), RolimaArte.mat(Color(0.4, 0.26, 0.16)), p + Vector3(0, 0.15, 0))
					var verde := RolimaArte.mat_ruido(Color(0.07, 0.24, 0.18), Color(0.2, 0.46, 0.3), 0.08, 1.2)
					for k in 3:
						RolimaArte.peca(pai, RolimaArte.cilindro(0.5 - k * 0.12, 0.55, 0.02), verde, p + Vector3(0, 0.45 + k * 0.32, 0)))
	_postes(pai)
	_publico(pai, rng, usados, cores)
	_grama(pai, rng)


func _por(_pai: Node3D, rng: RandomNumberGenerator, folga: float, usados: Array[Vector3], fazer: Callable) -> void:
	var p := _lugar(rng, folga, usados)
	if p != Vector2.INF:
		fazer.call(mundo(p))


func _agua(pai: Node3D, p: Vector3, tam: Vector2) -> void:
	var plano := PlaneMesh.new()
	plano.size = tam
	plano.subdivide_width = 80
	plano.subdivide_depth = 8
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
varying vec3 w;
void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sin(w.x * 1.7 + TIME * 1.8) * 0.015;
}
void fragment() {
	float a = sin(w.x * 2.1 + TIME * 1.4 + sin(w.z * 1.7)) * sin(w.z * 2.9 - TIME);
	float crista = smoothstep(0.72, 0.98, a);
	ALBEDO = mix(vec3(0.02, 0.33, 0.55), vec3(0.08, 0.66, 0.74), 0.5 + 0.5 * a) + crista * 0.45;
	ROUGHNESS = 0.08;
	METALLIC = 0.2;
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	RolimaArte.peca(pai, plano, m, p)


func _fonte(pai: Node3D, p2: Vector2) -> void:
	if p2 == Vector2.INF:
		return
	var p := mundo(p2)
	var pedra := RolimaArte.mat_ruido(Color(0.62, 0.6, 0.58), Color(0.86, 0.84, 0.8), 0.08, 1.2)
	var agua := RolimaArte.mat(Color(0.3, 0.72, 0.95, 0.85), 0.05, 0.4)
	RolimaArte.peca(pai, RolimaArte.anel(1.0, 1.25), pedra, p + Vector3(0, 0.12, 0))
	RolimaArte.peca(pai, RolimaArte.cilindro(1.05, 0.14), agua, p + Vector3(0, 0.1, 0))
	RolimaArte.peca(pai, RolimaArte.cilindro(0.2, 0.9), pedra, p + Vector3(0, 0.5, 0))
	RolimaArte.peca(pai, RolimaArte.cilindro(0.2, 0.16, 0.55), pedra, p + Vector3(0, 0.95, 0))
	var jato := RolimaArte._particulas(Color(0.8, 0.95, 1.0, 0.85), 0.05, 60, 0.9, Vector3(0, 3.0, 0), 0.8)
	jato.gravity = Vector3(0, -6.0, 0)
	jato.position = p + Vector3(0, 1.1, 0)
	pai.add_child(jato)
	jato.emitting = true


func _roda_gigante(pai: Node3D, p2: Vector2, cores: Array[Color]) -> void:
	if p2 == Vector2.INF:
		return
	var base := Node3D.new()
	base.position = mundo(p2, 1.9)
	pai.add_child(base)
	for lado: float in [-1.0, 1.0]:
		RolimaArte.peca(base, RolimaArte.cilindro(0.08, 2.2), RolimaArte.mat(Color(0.8, 0.82, 0.9), 0.3, 0.7), Vector3(lado * 0.5, -0.95, 0.2), Vector3(0, 0, lado * 0.45))
	var roda := Node3D.new()
	base.add_child(roda)
	RolimaArte.peca(roda, RolimaArte.anel(1.5, 1.6), RolimaArte.mat(Color(1.0, 0.45, 0.6), 0.3, 0.2, 1.2), Vector3.ZERO, Vector3(PI / 2, 0, 0))
	for i in 10:
		var a := i * TAU / 10.0
		var q := Vector3(cos(a), sin(a), 0) * 1.55
		RolimaArte.peca(roda, RolimaArte.cilindro(0.025, 1.55), RolimaArte.mat(Color(0.85, 0.85, 0.95)), q * 0.5, Vector3(0, 0, a - PI / 2))
		RolimaArte.peca(roda, RolimaArte.esfera(0.17), RolimaArte.mat(cores[i % 6], 0.3, 0.0, 2.0), q + Vector3(0, 0, 0.12))
	girando.append(roda)


func _postes(pai: Node3D) -> void:
	var luzes := 0
	for i in range(8, meio.size(), 34):
		var lado := 1.0 if (i / 34) % 2 == 0 else -1.0
		var p := meio[i] + dirs[i].orthogonal() * lado * (meia + 38.0)
		if distancia(p) < meia + 32.0 or p.y < 110.0:
			continue
		RolimaArte.poste(pai, mundo(p), noite, luzes < 7)
		luzes += 1


func _publico(pai: Node3D, rng: RandomNumberGenerator, usados: Array[Vector3], cores: Array[Color]) -> void:
	for grupo in 12:
		var p := _lugar(rng, 40.0, usados)
		if p == Vector2.INF:
			continue
		for i in 4:
			var q := p + Vector2((i - 1.5) * 13.0, rng.randf_range(-8, 8))
			if distancia(q) > meia + 28.0:
				torcida.append(RolimaArte.pessoa(pai, mundo(q), cores[rng.randi() % 6]))
		if grupo % 3 == 0:
			baloes.append(RolimaArte.balao(pai, mundo(p, 1.9), cores[rng.randi() % 6]))


## Tufos de mato e pedrinhas espalhados pelo chão.
func _grama(pai: Node3D, rng: RandomNumberGenerator) -> void:
	var cor := Color(0.32, 0.62, 0.2)
	if tema == "praia" or tema == "porto" or tema == "feira":
		cor = Color(0.66, 0.6, 0.52)
	elif noite:
		cor = Color(0.2, 0.42, 0.3)
	var transf: Array[Transform3D] = []
	for i in 700:
		var p := Vector2(rng.randf_range(-20, 1300), rng.randf_range(20, 760))
		if distancia(p) < meia + 26.0:
			continue
		var s := rng.randf_range(0.6, 1.4)
		transf.append(Transform3D(Basis().rotated(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), mundo(p, 0.05 * s)))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = RolimaArte.cilindro(0.09, 0.14, 0.0)
	mm.instance_count = transf.size()
	for i in transf.size():
		mm.set_instance_transform(i, transf[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = RolimaArte.mat(cor, 0.95)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(mi)
