class_name MathX
## Funzioni matematiche della simulazione, porting di src/engine/math.ts.
## `fmod` di Godot segue il segno del dividendo come `%` in JavaScript.


static func ang_diff(a: float, b: float) -> float:
	var d := fmod(a - b, TAU)
	if d > PI:
		d -= TAU
	elif d <= -PI:
		d += TAU
	return d


static func approach(v: float, target: float, max_delta: float) -> float:
	if v < target:
		return minf(v + max_delta, target)
	return maxf(v - max_delta, target)


## Math.round di JavaScript: le metà vanno verso +∞ (round() di Godot le allontana dallo zero).
static func jround(v: float) -> float:
	return floor(v + 0.5)


## Distanza euclidea senza Vector2 (che usa float a 32 bit): la simulazione resta a 64 bit.
## Stesso algoritmo di Math.hypot in V8 (scala per il massimo e somma di Kahan), così l'ultimo bit coincide
## con la versione TS: il bot e alcune regole confrontano distanze al limite (es. bersaglio sopra una colonna).
static func hypot(x: float, y: float) -> float:
	if is_nan(x) or is_nan(y):
		return INF if is_inf(x) or is_inf(y) else NAN
	var ax := absf(x)
	var ay := absf(y)
	var mx := maxf(ax, ay)
	if is_inf(mx):
		return INF
	if mx == 0.0:
		return 0.0
	var sum := 0.0
	var comp := 0.0
	for v in [ax, ay]:
		var n: float = v / mx
		var summand := n * n - comp
		var prelim := sum + summand
		comp = (prelim - sum) - summand
		sum = prelim
	return sqrt(sum) * mx


static func clampf64(v: float, lo: float, hi: float) -> float:
	return lo if v < lo else (hi if v > hi else v)


## `n.toString(36).toUpperCase()` per interi non negativi.
static func base36(n: int) -> String:
	const DIGITS := "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ"
	if n <= 0:
		return "0"
	var s := ""
	while n > 0:
		s = DIGITS[n % 36] + s
		n /= 36
	return s


## `parseInt(s, 36)` per stringhe di sole cifre base 36 (maiuscole o minuscole); -1 se non valida.
static func parse36(s: String) -> int:
	if s.is_empty():
		return -1
	var n := 0
	for ch in s.to_upper():
		var d := "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ".find(ch)
		if d < 0:
			return -1
		n = n * 36 + d
	return n
