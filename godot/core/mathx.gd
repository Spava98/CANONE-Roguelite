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
static func hypot(x: float, y: float) -> float:
	return sqrt(x * x + y * y)


static func clampf64(v: float, lo: float, hi: float) -> float:
	return lo if v < lo else (hi if v > hi else v)
