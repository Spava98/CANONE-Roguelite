class_name HurtBox
## Zona dei colpi di un nemico: dove lo prendono armi, proiettili, Voci e scoppi del giocatore.
## È il cerchio del corpo (`def.radius`, ai piedi) allungato fino al busto: un rettangolo largo ±`hurt_w` e alto `hurt_up`
## sopra il centro, coi bordi arrotondati dal raggio. Contiene sempre il cerchio ed è simmetrico: non dipende da dove
## guarda il nemico. Muri, distanza fra nemici, danno da contatto e pericoli del pavimento usano ancora solo il cerchio.
## Misure in data/json/enemies_gd.json; chi non c'è tiene il cerchio (dei boss, solo chi ha la sua voce).

## Solo per il confronto con la versione TS (test_replay), che ha solo il cerchio.
static var enabled := true


static func setup(e: Enemy) -> void:
	var h = GameData.HURT.get(e.def.id) if enabled else null
	e.hurt_w = float(h[0]) if h != null else 0.0
	e.hurt_up = float(h[1]) if h != null else 0.0


## Vita in più di chi ha la zona dei colpi, boss esclusi (tarata col bot sul tempo per stanza di prima). 1 per tutti gli altri.
static func hp_mult(w: World, def: Dictionary) -> float:
	if not enabled or not GameData.HURT.has(def.id) or def.ai == "boss":
		return 1.0
	return float(GameData.HURT_HP[clampi(w.biome_index, 0, GameData.HURT_HP.size() - 1)])


## Distanza del punto dalla spina della zona: si confronta con `def.radius` come prima quella dal centro.
static func dist(e: Enemy, x: float, y: float) -> float:
	return MathX.hypot(clampf(x, e.x - e.hurt_w, e.x + e.hurt_w) - x, clampf(y, e.y - e.hurt_up, e.y) - y)


## Il raggio da (x, y) verso (dx, dy), lungo `range_` e largo ±`half`, tocca la zona?
static func on_ray(e: Enemy, x: float, y: float, dx: float, dy: float, range_: float, half: float) -> bool:
	var r: float = e.def.radius
	if e.hurt_w > 300:
		# Il coro del Silenzio è una striscia che va da muro a muro: basta che il raggio arrivi alla sua altezza.
		return y + minf(0, dy) * range_ <= e.y + r + half
	var ex := e.x - x
	var ey := e.y - y
	# Centro del rettangolo e sua mezza misura vista lungo il raggio e di traverso.
	var my := ey - e.hurt_up / 2
	var along := ex * dx + my * dy
	var perp := absf(ex * dy - my * dx)
	var ha := e.hurt_w * absf(dx) + e.hurt_up / 2 * absf(dy)
	var hp := e.hurt_w * absf(dy) + e.hurt_up / 2 * absf(dx)
	return along + ha >= 0 and along - ha <= range_ + r and perp - hp <= r + half
