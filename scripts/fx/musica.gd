class_name Musica
## Temas originais de cada tela, tocados pelo sintetizador do Game.
## "passo" é a duração de cada tempo; "melodia" são graus da escala (-1 = pausa);
## "baixo" é uma nota a cada quatro tempos.

const ESCALAS: Dictionary = {
	"maior": [0, 2, 4, 5, 7, 9, 11],
	"menor": [0, 2, 3, 5, 7, 8, 10],
	"dorico": [0, 2, 3, 5, 7, 9, 10],
	"mixo": [0, 2, 4, 5, 7, 9, 10],
}

const TEMAS: Dictionary = {
	"menu": {
		"passo": 0.27, "tom": 261.6, "escala": "maior", "onda": 0, "volume": 0.055,
		"melodia": [4, -1, 2, 4, 7, -1, 6, 4, 5, -1, 3, 5, 4, -1, -1, -1, 2, -1, 4, 6, 7, -1, 9, 7, 5, 4, 3, 2, 0, -1, -1, -1],
		"baixo": [0, 4, 3, 4, 0, 5, 3, 0],
	},
	# perseguição saltitante no shopping
	"bebe": {
		"passo": 0.16, "tom": 293.7, "escala": "maior", "onda": 1, "volume": 0.028,
		"melodia": [0, 2, 4, 2, 5, 4, 2, -1, 1, 3, 5, 3, 6, 5, 3, -1, 4, 4, 7, -1, 5, 5, 8, -1, 7, 6, 5, 4, 3, 2, 1, -1],
		"baixo": [0, 0, 1, 1, 4, 3, 4, 4],
	},
	# verão na praia, ginga tranquila
	"sorvete": {
		"passo": 0.2, "tom": 392.0, "escala": "maior", "onda": 0, "volume": 0.06,
		"melodia": [2, -1, 4, 2, -1, 0, 2, -1, 3, -1, 5, 3, -1, 1, 3, -1, 4, 5, 6, 7, -1, 6, 4, -1, 5, 3, 1, -1, 2, 0, -1, -1],
		"baixo": [0, 0, 3, 3, 0, 5, 1, 4],
	},
	# marcha de caixinha de música dos brinquedos
	"brinquedos": {
		"passo": 0.19, "tom": 329.6, "escala": "menor", "onda": 1, "volume": 0.026,
		"melodia": [0, 0, 2, 4, -1, 4, 3, 2, 3, 3, 5, 7, -1, 7, 5, 3, 4, -1, 7, -1, 6, 5, 4, -1, 2, 4, 3, 1, 0, -1, 4, -1],
		"baixo": [0, 0, 3, 3, 5, 4, 3, 4],
	},
	# passinhos sorrateiros na despensa
	"ratinho": {
		"passo": 0.22, "tom": 220.0, "escala": "menor", "onda": 0, "volume": 0.07,
		"melodia": [0, -1, 2, -1, 3, -1, 4, 3, 2, -1, 0, -1, -1, 4, -1, -1, 5, -1, 4, -1, 3, -1, 2, 3, 1, -1, 4, -1, 0, -1, -1, -1],
		"baixo": [0, 0, 3, 4, 5, 5, 4, 0],
	},
	# motor acelerado, entrega com pressa
	"entrega": {
		"passo": 0.145, "tom": 246.9, "escala": "mixo", "onda": 1, "volume": 0.026,
		"melodia": [0, 4, 7, 4, 6, 4, 7, -1, 0, 4, 7, 4, 8, 7, 6, -1, 3, 7, 10, 7, 9, 7, 6, 4, 5, 4, 3, 2, 4, -1, 6, -1],
		"baixo": [0, 0, 6, 6, 3, 3, 4, 6],
	},
	# aventura na floresta
	"tesouro": {
		"passo": 0.24, "tom": 293.7, "escala": "dorico", "onda": 0, "volume": 0.065,
		"melodia": [0, -1, 4, -1, 5, 4, 2, -1, 3, -1, 6, -1, 7, 6, 4, -1, 7, -1, 9, 8, 7, -1, 5, -1, 4, 2, 3, 1, 0, -1, -1, -1],
		"baixo": [0, 0, 6, 6, 3, 4, 6, 0],
	},
	# baião de quermesse, sanfona e zabumba
	"arraia": {
		"passo": 0.15, "tom": 261.6, "escala": "mixo", "onda": 1, "volume": 0.024,
		"melodia": [4, -1, 4, 5, 6, -1, 4, -1, 2, 3, 4, -1, 2, -1, 0, -1, 4, -1, 4, 5, 6, 7, 6, 4, 5, 4, 2, 3, 0, -1, -1, -1],
		"baixo": [0, 0, 4, 4, 0, 6, 4, 0],
	},
	# corrida de rolimã ladeira abaixo
	"rolima": {
		"passo": 0.135, "tom": 329.6, "escala": "mixo", "onda": 1, "volume": 0.024,
		"melodia": [0, 2, 4, -1, 4, 5, 4, 2, 6, -1, 4, -1, 7, 6, 4, -1, 3, 5, 7, -1, 7, 8, 7, 5, 4, 7, 9, 7, 6, 4, 2, -1],
		"baixo": [0, 0, 6, 0, 3, 3, 4, 6],
	},
	# faxina animada com balanço
	"robo": {
		"passo": 0.2, "tom": 349.2, "escala": "maior", "onda": 1, "volume": 0.026,
		"melodia": [0, -1, 2, 4, 5, -1, 4, -1, 2, -1, 4, 2, 1, -1, -1, -1, 0, -1, 2, 4, 7, -1, 5, -1, 4, 5, 4, 2, 0, -1, -1, -1],
		"baixo": [0, 3, 4, 4, 0, 3, 4, 0],
	},
}


static func frequencia(tema: Dictionary, grau: int) -> float:
	var escala: Array = ESCALAS[tema["escala"]]
	var semitons: int = 12 * (grau / 7) + int(escala[grau % 7])
	return float(tema["tom"]) * pow(2.0, semitons / 12.0)
