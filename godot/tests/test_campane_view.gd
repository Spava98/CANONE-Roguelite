extends SimCase
## Grafica delle Campane (art/aseprite/campane.lua, view/campane_view.gd): solo disegno, la sim non la guarda.

const ARRS := ["campane_base", "campane_carillon", "campane_campanone"]


func test_fogli_e_varianti() -> void:
	var ix := PixelArt._anim_index("campane")
	check_eq(PixelArt.strip("campane").get_size(), Vector2(ix.w * 10, ix.h * 3), "foglio delle campane")
	check_eq(PixelArt.strip("mazzuolo").get_size(), Vector2(ix.mallet * ix.angles, ix.mallet * 3), "foglio dei mazzuoli")
	var seen := {}
	for arr in ARRS:
		var m := CampaneView.model(World.new("VISTA", {"weapon": "campane", "arrangement": arr}))
		check(ix.models.has(m), "modello di %s" % arr)
		seen[m] = true
		check(PixelArt.weapon_icon("campane" if arr == "campane_base" else arr, "#ffd27a") != null, "icona di %s" % arr)
	check_eq(seen.size(), 3, "ogni Arrangiamento ha le sue campane")


func test_il_corpo_percuote_e_lancia() -> void:
	var w := World.new("VISTA", {"weapon": "campane"})
	var p := w.player
	check_eq(CampaneView.body_frame(w, p), -1, "a riposo vale il corpo normale")
	for d in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		for act in ["strike", "place"]:
			p.ws = WeaponState.new()
			WeaponImpl.of("campane").start(w, p, WeaponImpl.action(act, d.x, d.y, 60))
			var used := {}
			while p.ws.act != "":
				used[CampaneView.body_frame(w, p)] = true
				WeaponImpl.of("campane").tick(w, p)
			check(not used.has(-1) and used.size() >= 3, "%s verso %s: %d pose" % [act, d, used.size()])


func test_cerchio_del_raggio() -> void:
	var img := CampaneView.ring_texture(32).get_image()
	check_eq(img.get_pixel(33 + 32, 33).a, 1.0, "il bordo sta al raggio vero")
	check(img.get_pixel(33, 33).a > 0 and img.get_pixel(33, 33).a < 0.3, "dentro è appena velato")
	check_eq(CampaneView.ring_texture(32), CampaneView.ring_texture(32), "una texture per raggio")
