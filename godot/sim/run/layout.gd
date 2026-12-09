class_name Layout
## Colonne, pozze, correnti e meccaniche di una stanza dal suo template, eventualmente specchiato
## (src/game/run/layout.ts). Ritorna un Dictionary con le chiavi della versione TS.

const CHIME_RADIUS := 9.0
const ORGAN_RADIUS := 8.0


static func build(id: String, mirror: bool) -> Dictionary:
	var t: Dictionary = GameData.ROOMS[id]
	var mx := func(x: float) -> float: return 2 * SimConst.CENTER_X - x if mirror else x
	var organs := []
	for o in t.get("organs", []):
		organs.append({"x": mx.call(o[0]), "y": float(o[1]), "pattern": o[2], "every": o[3], "offset": o[4], "nextFire": 0, "salvo": 0, "tuned": false})
	var chimes := []
	for c in t.get("chimes", []):
		chimes.append({"x": mx.call(c[0]), "y": float(c[1]), "every": c[2], "offset": c[3], "nextToll": 0})
	var silences := []
	for s in t.get("silence", []):
		silences.append({"x": mx.call(s[0]), "y": float(s[1]), "r": float(s[2]), "period": s[3], "offset": s[4], "from": 0, "until": INF})
	var obstacles := []
	for p in t.pillars:
		obstacles.append({"x": mx.call(p[0]), "y": float(p[1]), "r": float(p[2])})
	for i in organs.size():
		obstacles.append({"x": organs[i].x, "y": organs[i].y, "r": ORGAN_RADIUS, "organ": i})
	for i in chimes.size():
		obstacles.append({"x": chimes[i].x, "y": chimes[i].y, "r": CHIME_RADIUS, "chime": i})
	var pools := []
	for p in t.pools:
		pools.append({"x": mx.call(p[0]), "y": float(p[1]), "rx": float(p[2]), "ry": float(p[3])})
	var currents := []
	for c in t.currents:
		currents.append({
			"x": 2 * SimConst.CENTER_X - c[0] - c[2] if mirror else float(c[0]), "y": float(c[1]), "w": float(c[2]), "h": float(c[3]),
			"dx": -c[4] if mirror else float(c[4]), "dy": float(c[5]), "strength": float(c[6]),
		})
	var reward := {"x": mx.call(t.reward[0]), "y": float(t.reward[1])} if t.has("reward") else {"x": SimConst.CENTER_X, "y": SimConst.CENTER_Y}
	return {
		"organs": organs, "chimes": chimes, "crumble": t.get("crumble", 0), "countdown": t.get("countdown", 0),
		"silences": silences, "obstacles": obstacles, "pools": pools, "currents": currents,
		"waveEvery": t.get("waveEvery", 0), "reward": reward,
	}
