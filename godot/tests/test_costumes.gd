extends TestCase
## Aspetto dell'eroe secondo la build: costumi per slot, scintille delle reliquie scoperte, costumi delle Forme.
## L'aura dei Timbri è in test_timbri.gd.
## Controlla anche che l'arte generata (art/aseprite/costumes.lua) sia coerente con i dati del gioco.

const HEROES := ["corifea", "solista", "gemella", "organista", "campanaro", "muta"]


func _slots() -> Dictionary:
	return PixelArt.costume_index().get("slot", {})


func test_indice_dei_costumi() -> void:
	var ix := PixelArt.costume_index()
	check(not ix.is_empty(), "costumes.json presente")
	var slots: Dictionary = ix.slot
	check_eq((ix.ids as Array).size(), slots.size(), "un id per riga")
	for id in ix.ids:
		var form := String(id).trim_prefix("forma_")
		check(GameData.RELIC_BY_ID.has(id) or (String(id).begins_with("forma_") and GameData.TIMBRO_IDS.has(form)), "il costume %s è una reliquia o una Forma" % id)
		check(Costumes.BACK.has(slots[id]) or Costumes.FRONT.has(slots[id]), "slot disegnato: %s" % slots[id])
	for s in Costumes.BACK + Costumes.FRONT:
		check(slots.values().has(s), "almeno un costume per lo slot %s" % s)


func test_strisce_per_ogni_eroe() -> void:
	var ix := PixelArt.costume_index()
	var hx := PixelArt._anim_index("heroes")
	var frames := int(hx.tags.dash.from) + (hx.tags.dash.ms as Array).size()
	for hero in HEROES:
		var tex: Texture2D = load(PixelArt.ANIM_DIR + "costumes_%s.png" % hero)
		check(tex != null, "striscia di %s" % hero)
		check_eq(Vector2i(tex.get_size()), Vector2i(int(ix.w) * frames, int(ix.h) * (ix.ids as Array).size()), "misure di %s" % hero)
		for id in ix.ids:
			check(PixelArt.has_costume(hero, id), "%s ha %s" % [hero, id])
			var img := PixelArt.costume_frame(hero, id, 0).get_image()
			check(img.get_used_rect().size != Vector2i.ZERO, "%s su %s non è vuoto" % [id, hero])


func test_piedi_allineati_con_l_eroe() -> void:
	# Fotogrammi allineati dal basso al centro: l'origine dello sprite dista uguale dal fondo e dal centro.
	var ix := PixelArt.costume_index()
	var hx := PixelArt._anim_index("heroes")
	check_eq(int(ix.w) % 2, int(hx.w) % 2, "stessa parità di larghezza, niente mezzo pixel")
	check_eq(int(ix.h) - int(ix.oy), int(hx.h) - 3, "stessa distanza dall'origine al fondo")
	check_eq(int(ix.w) / 2 - int(ix.ox), int(hx.w) / 2 - 3, "stessa distanza dall'origine al centro")


func test_per_slot_vince_l_ultima() -> void:
	var s := {"corona": "head", "voce_bianca": "head", "lente": "face", "arpa_eolia": "back"}
	check_eq(Costumes.worn([], s), {}, "senza reliquie niente costumi")
	check_eq(Costumes.worn(["corona", "colofonia", "lente"], s), {"head": "corona", "face": "lente"}, "una per slot")
	check_eq(Costumes.worn(["corona", "voce_bianca"], s).head, "voce_bianca", "l'ultima raccolta sostituisce")
	check_eq(Costumes.worn(["voce_bianca", "corona"], s).head, "corona", "e vale anche al contrario")


func test_scintille_delle_reliquie_scoperte() -> void:
	var s := _slots()
	check_eq(Costumes.motes([], s), [], "niente reliquie, niente scintille")
	check_eq(Costumes.motes(["corona", "lente"], s), [], "le reliquie col costume non fanno scintille")
	check_eq(Costumes.motes(["colofonia"], s).size(), 1, "la prima reliquia scoperta ne accende una")
	check_eq(Costumes.motes(["colofonia", "metronomo_tascabile", "leggio", "ancia"], s).size(), 1, "una ogni quattro")
	check_eq(Costumes.motes(["colofonia", "metronomo_tascabile", "leggio", "ancia", "pila"], s).size(), 2, "per eccesso")
	var many := []
	for r in GameData.RELICS:
		if not s.has(r.id):
			many.append(r.id)
	check_eq(Costumes.motes(many, s).size(), Costumes.MAX_MOTES, "al massimo cinque")
	var mixed := Costumes.motes(["colofonia", "leggio", "ancia", "pila", "accordo_perfetto"], s)
	check_eq(mixed[0], PixelArt.col(GameData.RELIC_RARITY_COLOR.legendary), "prima le più rare")


func test_un_costume_per_ogni_forma() -> void:
	var slots := _slots()
	for t in GameData.TIMBRO_IDS:
		check(slots.has(Costumes.form_costume(t)), "costume della Forma %s" % t)
