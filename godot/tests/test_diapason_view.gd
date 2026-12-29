extends TestCase
## Grafica del Diapason (view/diapason_view.gd): pose del corpo, modello per Arrangiamento, reliquie che lo cambiano.

const HEROES := ["corifea", "solista", "gemella", "organista", "campanaro", "muta", "amanuense", "prima_voce"]
const ARRS := ["diapason_base", "diapason_martello", "diapason_doppio"]


func _world(arr: String) -> World:
	return World.new("VISTA", {"weapon": "diapason", "arrangement": arr})


func _swing(w: World, idx: int, phase: int, t: int, d: Vector2) -> void:
	var ws := w.player.ws
	ws.act = "swing"
	ws.idx = idx
	ws.phase = phase
	ws.t = t
	ws.dx = d.x
	ws.dy = d.y


func test_foglio_coerente() -> void:
	var ix := PixelArt._anim_index("diapason")
	var size := PixelArt.strip("diapason").get_size()
	check_eq(Vector2i(size), Vector2i(int(ix.w) * int(ix.angles), int(ix.h) * (ix.models as Array).size() * 8), "misure del foglio")
	for arr in ARRS:
		for m in DiapasonView.MODELS[arr]:
			check((ix.models as Array).has(m), "modello %s disegnato" % m)


func test_ogni_variante_ha_la_sua_grafica() -> void:
	var seen := {}
	for m in ["base", "martello", "doppio_a", "doppio_b"]:
		for relics in [[], ["diapason_d_argento"], ["diapason_gemello"], ["diapason_d_argento", "diapason_gemello"]]:
			var r := DiapasonView.row(m, relics)
			var data := PixelArt._strip_region("diapason", 0, 68, 68, null, r).get_image().get_data()
			check(not seen.has(data), "%s con %s è un disegno a sé" % [m, relics])
			seen[data] = true
	check_eq(DiapasonView.models(_world("diapason_doppio")).size(), 2, "il doppio ha un'arma per mano")


func test_il_corpo_attacca() -> void:
	var hx := PixelArt._anim_index("heroes")
	for arr in ARRS:
		var w := _world(arr)
		check_eq(DiapasonView.body_frame(w, w.player), -1, "a riposo vale il fotogramma normale")
		for idx in w.weapon.combo.size():
			var s: Dictionary = w.weapon.combo[idx]
			for d in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
				var used := {}
				for t in int(s.windup + s.active + s.recovery) + 1:
					_swing(w, idx, 1 if t < s.windup else (2 if t < s.windup + s.active else 3), t, d)
					var f := DiapasonView.body_frame(w, w.player)
					check(f >= 12 and f < (hx.torso as Array).size(), "posa d'attacco nel foglio")
					used[f] = true
				check(used.size() >= 4, "%s colpo %d: carica, affondo e rientro (%d pose)" % [arr, idx, used.size()])
	var w2 := _world("diapason_base")
	w2.player.ws.parry = 5
	check_eq(DiapasonView.body_frame(w2, w2.player), int(hx.tags.parry.from), "la parata ha la sua posa")


func test_l_arma_attraversa_il_bersaglio() -> void:
	# A metà del colpo attivo l'arma passa sulla mira, e i colpi alterni hanno versi opposti.
	var w := _world("diapason_base")
	var s: Dictionary = w.weapon.combo[0]
	for base in [0.0, PI / 2, PI]:
		check(DiapasonView.swing_angle(s, base, 1, 2, 0, 0) < base and DiapasonView.swing_angle(s, base, 1, 2, 1, 0) > base, "il fendente attraversa la mira")
		check(DiapasonView.swing_angle(s, base, -1, 2, 0, 0) > base and DiapasonView.swing_angle(s, base, -1, 2, 1, 0) < base, "il rovescio torna indietro")


func test_le_altre_armi_non_cambiano() -> void:
	for id in ["arco", "campane", "metronomo"]:
		var w := World.new("VISTA", {"weapon": id})
		w.player.ws.act = "strike"
		check_eq(DiapasonView.body_frame(w, w.player), -1, "%s usa il corpo di sempre" % id)


func test_colori_delle_braccia() -> void:
	var arm: Dictionary = PixelArt._anim_index("heroes").arm
	for h in HEROES:
		check_eq((arm[h] as Array).size(), 3, "manica, ombra e mano di %s" % h)
