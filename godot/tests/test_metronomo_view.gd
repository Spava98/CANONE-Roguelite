extends SimCase
## Grafica del Metronomo (art/aseprite/metronomo.lua, view/metronomo_view.gd): solo disegno, la sim non la guarda.

const ARRS := ["metronomo_base", "metronomo_pendolo", "metronomo_sirena"]


func test_foglio_e_varianti() -> void:
	var ix := PixelArt._anim_index("metronomo")
	check_eq(PixelArt.strip("metronomo").get_size(), Vector2(ix.w * 9, ix.h * 15), "misure del foglio")
	var seen := {}
	for arr in ARRS:
		var w := World.new("VISTA", {"weapon": "metronomo", "arrangement": arr})
		check(ix.models.has(MetronomoView.model(w)), "modello di %s" % arr)
		seen[MetronomoView.color(w)] = true
		check(PixelArt.weapon_icon("metronomo" if arr == "metronomo_base" else arr, "#6fd6ff") != null, "icona di %s" % arr)
	check_eq(seen.size(), 3, "ogni variante ha il suo raggio")


func test_il_pendolo_batte_il_tempo() -> void:
	for beat in 4:
		check_eq(MetronomoView.swing(beat * T.beat_ticks), 8 if beat % 2 == 0 else 0, "estremo sul battito %d" % beat)
	check_eq(MetronomoView.swing(T.beat_ticks / 2), 4, "al centro a metà battito")


func test_il_raggio_esce_dallo_strumento() -> void:
	var ws := WeaponState.new()
	for k in 16:
		var d := Vector2.from_angle(k * TAU / 16)
		ws.dx = d.x
		ws.dy = d.y
		check(MetronomoView.reach(ws).normalized().dot(d) > 0.95, "strumento dalla parte della mira (%d)" % k)


func test_pose() -> void:
	var w := World.new("VISTA", {"weapon": "metronomo"})
	var p := w.player
	var tags: Dictionary = PixelArt._anim_index("heroes").tags
	check_eq(MetronomoView.body_frame(w, p, "idle", 0), -1, "a riposo vale il corpo normale")
	p.ws.beam = true
	p.ws.streak = 1
	w.tick = T.beat_ticks
	check_eq(MetronomoView.body_frame(w, p, "idle", 0), int(tags.play_strum.from), "colpo sul battito")
	p.ws.streak = int(w.weapon.maxStreak)
	check_eq(MetronomoView.body_frame(w, p, "idle", 0), int(tags.play_strong.from), "più forte a serie piena")
	check(MetronomoView.body_frame(w, p, "walk", 0) >= int(tags.play_walk.from), "tenendo il raggio si cammina")
	p.ws.act = "battuta"
	check(MetronomoView.body_frame(w, p, "idle", 0) >= int(tags.atk_h_down_hit.from), "battuta a terra")
