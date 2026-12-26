extends RefCounted
## Las categorías de las unidades: cuánto valen, cuánta experiencia piden y cuánto cuestan.
## En la campaña cada unidad lleva cat (el lugar en TODAS) y exp (la experiencia promedio de sus hombres).
## La unidad del general también tiene la suya, además de las habilidades de él.

const MILICIA := 0
const ENLISTADOS := 1  # lo que vale una unidad si nadie dice otra cosa: los valores de Reglas.TIPOS
const PROFESIONALES := 2
const ELITE := 3
## puntos: lo que suma al tiro, al choque y a la defensa. huye: con qué parte de sus hombres deja el campo.
const TODAS := [
	{nombre = "Milicia", puntos = -1, huye = .3},
	{nombre = "Enlistados", puntos = 0, huye = .25},
	{nombre = "Profesionales", puntos = 1, huye = .2},
	{nombre = "Élite", puntos = 2, huye = .15},
]
## Experiencia promedio para poder ascender a cada una. Una batalla ganada da un punto por hombre.
const DESDE := [0.0, 3.0, 8.0, 16.0]
const TOPE := 20.0
const GRAN_BATALLA := 1.5  # ganarle a Campania.GRANDE hombres o más
const SIN_GANAR := .5
const FACIL := .5  # el rival era menos de un tercio
## Una unidad sostiene su categoría mientras el promedio no baje de esta parte de lo que pide.
const SOSTIENE := .75
## Pesos por hombre reclutado en cada categoría.
const PRECIO := {"I": [3, 5, 15, 30], "F": [5, 8, 24, 48], "C": [8, 12, 36, 72], "A": [4, 5, 20, 40], "G": [3, 5, 15, 30]}


## Pesos por hombre para subir a la siguiente: la mitad de la diferencia de precio.
static func ascenso(tipo: String, cat: int) -> int:
	return ceili((PRECIO[tipo][cat + 1] - PRECIO[tipo][cat]) / 2.0)


## Lo que gana cada hombre que peleó. bajas: las que se le hicieron al rival.
static func gana(como: String, propios: int, rivales: int, bajas: int, grande: bool) -> float:
	if como != "gana" and bajas <= 0:
		return 0.0  # retirarse sin pelear no enseña nada
	var x := (GRAN_BATALLA if grande else 1.0) if como == "gana" else SIN_GANAR
	return x * (FACIL if rivales * 3 < propios else 1.0)


## La unidad f con n hombres más, de categoría cat y experiencia exp: queda el promedio.
## Con hasta un cuarto de gente nueva mantiene la categoría, si la experiencia todavía alcanza.
static func mezclar(f: Dictionary, tenia: int, n: int, cat: int, exp: float) -> void:
	if n <= 0:
		return
	var total := float(tenia + n)
	var c := floori((f.get("cat", 0) * tenia + cat * n) / total + .75 + .0001)
	f.exp = (f.get("exp", 0.0) * tenia + exp * n) / total
	while c > 0 and f.exp < DESDE[c] * SOSTIENE:
		c -= 1
	f.cat = c


## "3 de milicia, 1 de élite", para contar cómo es una tropa.
static func describir(fichas: Array) -> String:
	var n := [0, 0, 0, 0]
	for f: Dictionary in fichas:
		if f.tipo != "G":
			n[f.get("cat", ENLISTADOS)] += 1
	var r: Array[String] = []
	for i in 4:
		if n[i]:
			r.append("%d de %s" % [n[i], TODAS[i].nombre.to_lower()])
	return ", ".join(r)
