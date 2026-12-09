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
