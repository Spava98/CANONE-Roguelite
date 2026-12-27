extends SimCase
## Grafica dell'Arpa (art/aseprite/arpa.lua, view/arpa_view.gd): solo disegno, la sim non la guarda.

const ARRS := ["arco_base", "arco_balestra", "arco_arpa"]


func _world(arr: String) -> World:
	return World.new("VISTA", {"weapon": "arco", "arrangement": arr})


func test_foglio_e_varianti() -> void:
	var ix := PixelArt._anim_index("arpa")
	var tex := PixelArt.strip("arpa")
	check_eq(tex.get_size(), Vector2(ix.w * (1 + ix.steps * 2), ix.h * ix.models.size()), "misure del foglio")
	var seen := {}
	for arr in ARRS:
		var m := ArpaView.model(_world(arr))
		check(ix.models.has(m) and ArpaView.AT.has(m), "modello di %s" % arr)
		seen[m] = true
	check_eq(seen.size(), 3, "ogni Arrangiamento ha la sua arpa")


func test_corde_e_corpo() -> void:
	var hx := PixelArt._anim_index("heroes")
	var ix := PixelArt._anim_index("arpa")
	for arr in ARRS:
		var w := _world(arr)
		var p := w.player
		check_eq([ArpaView.column(w, p.ws), ArpaView.body_frame(w, p, "idle", 0)], [0, -1], "a riposo")
		p.ws.charging = true
		p.ws.act = "shoot"
		var cols := {}
		for step in int(w.weapon.arpeggio):
			p.ws.idx = step
			p.ws.t = 1
			var col := ArpaView.column(w, p.ws)
			check(col > 0 and col <= ix.steps * 2, "colonna nel foglio")
			cols[col] = true
			var strong := ArpaView.is_strong(w, step)
			check_eq(ArpaView.body_frame(w, p, "idle", 0), int(hx.tags["play_strong" if strong else "play_strum"].from), "il corpo accompagna la nota %d" % step)
		check_eq(cols.size(), int(w.weapon.arpeggio), "ogni nota muove una corda diversa")
		var walk := ArpaView.body_frame(w, p, "walk", 100.0)
		check(walk >= hx.tags.play_walk.from and walk < hx.tags.play_walk.from + hx.tags.play_walk.ms.size(), "suonando si cammina")
		check_eq(ArpaView.body_frame(w, p, "dash", 0), -1, "nello scatto vale il corpo normale")


func test_solo_l_arpa() -> void:
	for id in ["diapason", "campane", "metronomo"]:
		var w := World.new("VISTA", {"weapon": id})
		w.player.ws.act = "shoot"
		check_eq(ArpaView.body_frame(w, w.player, "idle", 0), -1, "%s usa il suo corpo" % id)


func test_icone() -> void:
	for id in ["arco", "arco_balestra", "arco_arpa"]:
		check(PixelArt.weapon_icon(id, "#ffcf5c") != null, "icona %s" % id)
