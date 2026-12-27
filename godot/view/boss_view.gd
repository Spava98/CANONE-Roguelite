class_name BossView
## Disegno dei boss rifatti in Godot (docs/plan/boss-redesign.md): pose per gesto, trasformazioni, morte,
## scenografia (la consolle dell'Organaro), telegrafi dei verbi nuovi e proiettili con la loro forma.
## Arte da art/aseprite/<id>.lua (organaro, acquasantiera). Tenuto fuori da world_view.gd, che lo chiama in pochi punti.

const ANIM_DIR := "res://assets/anim/"
## Forma del proiettile → [foglio, cella 8×8 nella prima riga].
const FX_LOOK := {
	"croma": ["organaro_fx.png", 0], "goccia": ["organaro_fx.png", 1], "nota": ["organaro_fx.png", 2],
	"benedetta": ["acquasantiera_fx.png", 0], "spruzzo": ["acquasantiera_fx.png", 1],
	"mazzo": ["minibosses_fx.png", 0], "chiave": ["minibosses_fx.png", 1], "canto": ["minibosses_fx.png", 2],
	"scheggia": ["ottonaio_fx.png", 0], "ingranaggio": ["ottonaio_fx.png", 1], "metallo": ["ottonaio_fx.png", 3],
	"valvola": ["ventilabro_props.png", 0], "soffio": ["ventilabro_fx.png", 0], "colonna": ["ventilabro_fx.png", 1], "ritorno": ["ventilabro_fx.png", 2],
	"rullo": ["timpanista_fx.png", 0],
	"parola": ["bibliotecario_fx.png", 0], "parola2": ["bibliotecario_fx.png", 0], "scheda": ["bibliotecario_fx.png", 0], "voce": ["bibliotecario_fx.png", 0],
	"ottone": ["fanfara_fx.png", 0], "passo": ["fanfara_fx.png", 1],
	"punctum": ["corale_fx.png", 0], "virga": ["corale_fx.png", 1], "pagina": ["corale_fx.png", 2],
}
const PINK := Color(1, 0.35, 0.48)

static var _ix := {}
static var _tex := {}
## Posa in corso, per far partire le animazioni dal primo fotogramma: {key, t0}.
static var _pose := {"key": "", "t0": 0}
## Ultima posizione vista del boss e morte in corso (l'Organaro si scioglie dopo essere stato rimosso).
static var _last := {}
static var _face := 1
static var _face_id := 0
static var _death := {}


## Partita nuova (o Sagrato): il boss lasciato a metà non deve morire nel mondo dopo, che riparte dal tick 0.
static func reset() -> void:
	_last = {}
	_death = {}
	_pose = {"key": "", "t0": 0}
	OttonaioView.reset()
	TrombettiereView.reset()
	VentilabroView.reset()
	TimpanistaView.reset()
	FanfaraView.reset()
	BibliotecarioView.reset()
	RilegatoreView.reset()
	AmanuenseView.reset()
	IndiceView.reset()
	CampanoneView.reset()
	ContrappesoView.reset()
	CarillonistaView.reset()
	OrologioView.reset()
	ScampanioView.reset()
	SilenzioView.reset()
	PrimaVoceView.reset()
	PalinsestoView.reset()


## Foglio del boss: `mini_<id>` per i mini-boss (arte della sessione della Navata), `boss2_<id>` per gli altri.
static func _sheet(id: String) -> String:
	return ("mini_" if GameData.BOSSES.has(id) and GameData.BOSSES[id].get("mini", false) else "boss2_") + id


static func _index(id: String) -> Dictionary:
	if not _ix.has(id):
		var path := ANIM_DIR + _sheet(id) + ".json"
		_ix[id] = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else {}
	return _ix[id]


static func _load(file: String) -> Texture2D:
	if not _tex.has(file):
		_tex[file] = load(ANIM_DIR + file) if ResourceLoader.exists(ANIM_DIR + file) else null
	return _tex[file]


static func has(id: String) -> bool:
	return GameData.BOSSES.has(id) and GameData.BOSSES[id].get("gd", false) and not _index(id).is_empty()


## Il boss rifatto della stanza, vivo o appena morto (null se non c'è).
static func room_boss(w: World) -> Enemy:
	if w.boss != null and w.boss.boss != null and has(w.boss.boss.id):
		return w.boss
	return null


static func _frame(id: String, anim: String, ms: float, loop: bool, tint: Variant = null) -> Texture2D:
	var ix := _index(id)
	# Una posa che manca (gesti dei mini-boss non ancora disegnati) ripiega sull'attesa della stessa forma.
	var a: Dictionary = ix.anims.get(anim, ix.anims.get(anim.substr(0, 3) + "idle", ix.anims.get("f1_idle")))
	var n := int(a.n)
	var k := int(floor(ms / float(a.ms)))
	var f := posmod(k, n) if loop else clampi(k, 0, n - 1)
	return PixelArt._strip_region(_sheet(id), f, int(ix.w), int(ix.h), tint, int(a.row))


## Fotogramma del boss: forma, gesto dell'attacco, sfinimento, trasformazione.
static func boss_texture(w: World, e: Enemy) -> Texture2D:
	var b: BossState = e.boss
	var def: Dictionary = b.def()
	var key := ""
	var anim := ""
	var loop := false
	if b.transition > 0:
		anim = "trans1" if b.phase == 2 else "trans2"
		key = anim
	elif b.spent > 0:
		anim = "f%d_spent" % b.form
		key = anim
		loop = true
	elif b.attack != "" and (e.state == "windup" or e.state == "act"):
		var A: Dictionary = def.attacks[b.attack]
		var gesture: String = A.get("gesture", "mani")
		if A.verb == "fugue":
			gesture = "dirige"
		var pose := "cast" if e.state == "windup" else "act"
		# La Tempra resta in carica quattro battiti: il secchio si rovescia comunque alla fine del suo gesto.
		if A.verb == "quench" and b.at > int(A.windup):
			pose = "act"
		anim = "f%d_%s_%s" % [b.form, pose, gesture]
		key = b.attack + ":" + anim
		loop = pose == "act" and gesture != "pedale" and not (gesture in ["semina", "martello", "mestolo", "tempra", "maglio"])
		if A.verb == "quench" and b.at > int(A.windup) + 24:
			anim = "f%d_idle" % b.form
			key = anim
			loop = true
	elif (def.has("sow") or def.has("signal")) and MathX.hypot(e.x - e.px, e.y - e.py) > 0.12:
		anim = "f%d_walk" % b.form
		key = anim
		loop = true
	else:
		anim = "f%d_idle" % b.form
		key = anim
		loop = true
	if key != _pose.key:
		_pose.key = key
		_pose.t0 = w.tick
	var ms := (w.tick - int(_pose.t0)) * 1000.0 / 60.0
	if anim.ends_with("_idle"):
		ms = w.tick * 1000.0 / 60.0
	if def.has("signal"):
		var own := TrombettiereView.pose(w, e, ms)
		if not own.is_empty():
			anim = own[0]
			ms = own[1]
			loop = own[2]
	if def.has("air"):
		var own := VentilabroView.pose(w, e)
		anim = own[0]
		ms = own[1]
		loop = own[2]
	if def.has("beat"):
		var own := TimpanistaView.pose(w, e)
		anim = own[0]
		ms = own[1]
		loop = own[2]
	if def.has("march"):
		var own := FanfaraView.pose(w, e)
		anim = own[0]
		ms = own[1]
		loop = own[2]
	if def.has("hall"):
		var own := BibliotecarioView.pose(w, e)
		anim = own[0]
		ms = own[1]
		loop = own[2]
	if def.has("copyist"):
		var own := AmanuenseView.pose(w, e)
		anim = own[0]
		ms = own[1]
		loop = own[2]
	if def.has("thread"):
		var own := RilegatoreView.pose(w, e)
		anim = own[0]
		ms = own[1]
		loop = own[2]
	if def.has("index"):
		var own := IndiceView.pose(w, e)
		anim = own[0]
		ms = own[1]
		loop = own[2]
	if def.has("yoke"):
		var own := CampanoneView.pose(w, e)
		anim = own[0]
		ms = own[1]
		loop = own[2]
	if def.has("balance"):
		var own := ContrappesoView.pose(w, e)
		anim = own[0]
		ms = own[1]
		loop = own[2]
	if def.has("tune"):
		var own := CarillonistaView.pose(w, e)
		anim = own[0]
		ms = own[1]
		loop = own[2]
	if def.has("bells"):
		var own := ScampanioView.pose(w, e)
		anim = own[0]
		ms = own[1]
		loop = own[2]
	if def.has("dial"):
		var own := OrologioView.pose(w, e)
		anim = own[0]
		ms = own[1]
		loop = own[2]
	if def.has("page"):
		var own := PalinsestoView.pose(w, e)
		anim = own[0]
		ms = own[1]
		loop = own[2]
	_last = {"id": b.id, "x": e.x, "y": e.y + e.def.radius, "tick": w.tick, "anim": anim, "ms": ms, "loop": loop}
	return _frame(b.id, anim, ms, loop)


## Verso del disegno: il Sagrestano si gira verso di te quando cammina (durante un gesto resta com'era).
static func face(w: World, e: Enemy) -> int:
	if e.boss.id == "silenzio":
		return 1
	if e.boss.id == "trombettiere":
		return TrombettiereView.face(w, e)
	if e.boss.id == "timpanista":
		return TimpanistaView.face(e)
	if e.boss.id == "fanfara":
		return FanfaraView.face(e)
	if e.boss.id == "bibliotecario":
		return BibliotecarioView.face(w, e)
	if e.boss.id == "amanuense":
		return AmanuenseView.face(w, e)
	if e.boss.id == "rilegatore":
		return RilegatoreView.face(e)
	if e.boss.id == "indice":
		return IndiceView.face(w, e)
	if e.boss.id == "contrappeso":
		return ContrappesoView.face(w, e)
	if e.boss.id == "carillonista":
		return CarillonistaView.face(w, e)
	if e.boss.id == "ottonaio" and e.boss.attack == "pesante" and e.boss.at > 8 and e.boss.at <= 24:
		return -1  # Martellata pesante: gira su se stesso prima di colpire.
	# L'Ottonaio al banco resta di fronte (il martello verso l'incudine); quando lo lascia si gira anche lui.
	if e.boss.id != "sagrestano" and not (e.boss.id == "ottonaio" and e.boss.phase > 1 and e.boss.transition <= 0):
		return 1
	if _face_id != e.get_instance_id():
		_face_id = e.get_instance_id()
		_face = 1
	if e.boss.attack == "" and absf(w.player.x - e.x) > 6:
		_face = 1 if w.player.x > e.x else -1
	return _face


## Passo di chi cammina: il Sagrestano saltella di un pixel o due mentre si sposta. Gli altri scivolano o volano.
static func step_lift(w: World, e: Enemy) -> float:
	if e.boss.id == "trombettiere":
		return -TrombettiereView.FOOT  # Il suo foglio ha spazio sotto i piedi, per la tromba puntata in basso.
	if e.boss.id == "ventilabro":
		return VentilabroView.lift(w, e)
	if e.boss.id == "timpanista":
		return -TimpanistaView.hop(e).y - 4
	if e.boss.id == "fanfara":
		return FanfaraView.lift(e)
	if e.boss.id == "bibliotecario":
		return -BibliotecarioView.FOOT
	if e.boss.id == "rilegatore":
		return -RilegatoreView.FOOT
	if e.boss.id == "amanuense":
		return -AmanuenseView.FOOT
	if e.boss.id == "palinsesto":
		return -PalinsestoView.FOOT
	if e.boss.id == "indice":
		return -IndiceView.FOOT
	if e.boss.id == "campanone":
		return CampanoneView.lift(e)
	if e.boss.id == "contrappeso":
		return ContrappesoView.lift(e)
	if e.boss.id == "carillonista":
		return CarillonistaView.lift(e)
	if e.boss.id == "orologio":
		return OrologioView.lift(e)
	if e.boss.id == "scampanio":
		return ScampanioView.lift(e)
	if e.boss.id != "sagrestano" or MathX.hypot(e.x - e.px, e.y - e.py) < 0.15 or e.state == "act":
		return 0.0
	return roundf(absf(sin(w.tick * 0.16)) * 2.0)


## Lo stesso fotogramma in bianco, da sovrapporre a metà quando il boss è colpito (non copre la posa).
static func flash_texture(e: Enemy) -> Texture2D:
	if _last.is_empty() or e.flash <= 0:
		return null
	return _frame(e.boss.id, _last.anim, _last.ms, _last.loop, "#ffffff")


## La consolle contro il muro in alto, e il buio della terza fase (sotto i telegrafi, sopra il pavimento).
static func draw_ground(v, c: CanvasItem, w: World) -> void:
	if OttonaioView.here(w):
		OttonaioView.draw_ground(v, c, w)
		return
	if TrombettiereView.here(w):
		TrombettiereView.draw_ground(v, c, w)
		return
	if VentilabroView.here(w):
		VentilabroView.draw_ground(v, c, w)
		return
	if TimpanistaView.here(w):
		TimpanistaView.draw_ground(v, c, w)
		return
	if FanfaraView.here(w):
		FanfaraView.draw_ground(v, c, w)
		return
	if BibliotecarioView.here(w):
		BibliotecarioView.draw_ground(v, c, w)
		return
	if AmanuenseView.here(w):
		AmanuenseView.draw_ground(v, c, w)
	if RilegatoreView.here(w):
		RilegatoreView.draw_ground(v, c, w)
		return
	if IndiceView.here(w):
		IndiceView.draw_ground(v, c, w)
		return
	if PalinsestoView.here(w):
		PalinsestoView.draw_ground(v, c, w)
		return
	if CampanoneView.here(w):
		CampanoneView.draw_ground(v, c, w)
		return
	if ContrappesoView.here(w):
		ContrappesoView.draw_ground(v, c, w)
		return
	if PrimaVoceView.here(w):
		PrimaVoceView.draw_ground(v, c, w)
		return
	if SilenzioView.here(w):
		SilenzioView.draw_ground(v, c, w)
		return
	if ScampanioView.here(w):
		ScampanioView.draw_ground(v, c, w)
		return
	if OrologioView.here(w):
		OrologioView.draw_ground(v, c, w)
		return
	if CarillonistaView.here(w):
		CarillonistaView.draw_ground(v, c, w)
		return
	var e := room_boss(w)
	if e == null:
		return
	var b: BossState = e.boss
	var def: Dictionary = b.def()
	if def.has("font"):
		_draw_font_room(v, c, w, e, b, def)
		return
	if def.has("choir"):
		_draw_choir_loft(v, c, w, e, b, def)
		return
	if def.has("stalls") and def.has("lectern"):
		_draw_choir_room(v, c, w, e, b, def)
		return
	if b.dark or e.dead:
		c.draw_rect(Rect2(0, 0, 480, 270), Color(0.01, 0.02, 0.06, 0.45))
	var tex := _load("organaro_console.png")
	if tex == null or not def.has("console"):
		return
	_draw_organ_mouths(c, w, e, b)
	var ix := _index(b.id)
	var cw := int(ix.console.w)
	var ch := int(ix.console.h)
	var state := 3 if e.dead else clampi(b.form, 1, 3)
	var lit := false
	if b.attack != "":
		var verb: String = def.attacks[b.attack].verb
		lit = verb == "fugue" or verb == "keys" or b.attack == "ripieno"
	lit = lit or (b.dark and not e.dead) or (b.transition > 0 and b.phase == 2 and (w.tick >> 3) % 2 == 0)
	var x := roundi(float(def.console[0]) - cw / 2.0)
	var y := roundi(float(def.console[1]) + 22 - ch)
	if lit:
		v._glow(c, v._glow40, def.console[0] - 20, def.console[1] - 24, Color(1, 0.8, 0.36, 0.35))
	c.draw_texture_rect_region(tex, Rect2(x, y, cw, ch), Rect2((1 if lit else 0) * cw, (state - 1) * ch, cw, ch))


## Le canne della parete che suonano con lui: le bocche si accendono a onda durante gli attacchi, tutte nel buio.
static func _draw_organ_mouths(c: CanvasItem, w: World, e: Enemy, b: BossState) -> void:
	var tex := RoomEnv.backdrop(w, "_lit") if RoomEnv.active(w) else null
	if tex == null or e.dead or (b.attack == "" and not b.dark and b.transition <= 0):
		return
	for i in 11:
		var a := 0.35 + 0.65 * maxf(0.0, sin(w.tick * 0.12 - absf(i - 5) * 0.9))
		if not b.dark:
			a *= 0.75
		c.draw_texture_rect_region(tex, Rect2(64 + i * 32, 0, 32, 34), Rect2(64 + i * 32, 0, 32, 34), Color(1, 1, 1, a))


## L'acqua dei canali del battistero: sale dal fonte quando trabocca, scorre finché le pozze sono vive, scola via dopo.
static func _draw_canals(c: CanvasItem, w: World, e: Enemy, b: BossState) -> void:
	var tex := RoomEnv.backdrop(w, "_water") if RoomEnv.active(w) else null
	if tex == null or e.dead or not (b.pools_on or (b.shine and b.transition > 0)):
		return
	var k := 1.0
	if b.transition > 0:
		k = clampf(b.transition / 120.0, 0, 1) if b.shine else clampf(1.0 - b.transition / 140.0, 0, 1)
	# Il fronte dell'acqua parte dal fonte e si allarga: prima il canale alto, poi i fianchi, poi quello basso.
	var hw := 124.0 * clampf(k * 2.5, 0, 1)
	var down := 116.0 * clampf(k * 2.0 - 0.7, 0, 1)
	var top := Rect2(240 - hw, 100, hw * 2, 20)
	c.draw_texture_rect_region(tex, top, top)
	if down > 4:
		for x in [112.0, 352.0]:
			var r := Rect2(x, 120, 16, minf(down, 88))
			c.draw_texture_rect_region(tex, r, r)
	if k >= 0.95:
		var r := Rect2(112, 208, 256, 10)
		c.draw_texture_rect_region(tex, r, r)
		# Scintille che corrono in senso orario, il giro delle pozze del Tuffo.
		for i in 26:
			var s := fposmod(i * 25.85 + w.tick * 0.9, 672.0)
			var q: Vector2
			if s < 240: q = Vector2(120 + s, 116)
			elif s < 336: q = Vector2(360, 116 + s - 240)
			elif s < 576: q = Vector2(360 - (s - 336), 212)
			else: q = Vector2(120, 212 - (s - 576))
			var hor := s < 240 or (s >= 336 and s < 576)
			var off := (i % 3 - 1) * 2
			c.draw_rect(Rect2(roundi(q.x) + (0 if hor else off), roundi(q.y) + (off if hor else 0), 4 if hor else 1, 1 if hor else 4), Color(0.8, 0.97, 1, 0.65))


## La stanza dell'Acquasantiera: il fonte (pieno / traboccante / vuoto), le pozze benedette, i riflessi della fase 3.
static func _draw_font_room(v, c: CanvasItem, w: World, e: Enemy, b: BossState, def: Dictionary) -> void:
	if b.shine and not e.dead:
		# Acqua viva: luce d'acqua che ondeggia sul pavimento.
		c.draw_rect(Rect2(0, 0, 480, 270), Color(0.45, 0.85, 1, 0.12))
		for i in 90:
			var sp: float = 0.25 + (i % 4) * 0.12
			var x: float = fposmod(i * 53.0 + w.tick * sp + sin(w.tick * 0.02 + i) * 14, 480.0)
			var y: float = fposmod(i * 97.0 + cos(w.tick * 0.017 + i * 1.7) * 10, 250.0) + 10
			var a: float = 0.24 + 0.12 * sin(w.tick * 0.05 + i * 2.1)
			c.draw_rect(Rect2(roundi(x), roundi(y), 4 + i % 4, 1), Color(0.75, 0.97, 1, a))
			c.draw_rect(Rect2(roundi(x) + 1, roundi(y) + 1, 1 + i % 2, 1), Color(0.75, 0.97, 1, a * 0.7))
	_draw_canals(c, w, e, b)
	var tex := _load("acquasantiera_font.png")
	if tex != null:
		var ix := _index(b.id)
		var fw := int(ix.font.w)
		var fh := int(ix.font.h)
		# Alla morte la figura d'acqua torna nel fonte e lo riempie.
		var state := 1 if e.dead else clampi(b.form, 1, 3)
		c.draw_texture_rect_region(tex, Rect2(roundi(def.font[0] - fw / 2.0), roundi(def.font[1] - 16), fw, fh), Rect2(0, (state - 1) * fh, fw, fh))
	if not b.pools_on or e.dead:
		return
	var ptex := _load("acquasantiera_fx.png")
	if ptex == null:
		return
	var lit := _pools_lit(b, def)
	for i in def.pools.size():
		var px: float = def.pools[i][0]
		var py: float = def.pools[i][1]
		var f: int = ((w.tick >> 3) + i) % 3
		if lit.has(i):
			v._glow(c, v._glow40, px, py - 2, Color(1, 0.85, 0.4, 0.45))
		c.draw_texture_rect_region(ptex, Rect2(roundi(px) - 16, roundi(py) - 7, 32, 14), Rect2(f * 32, 24, 32, 14))
		if lit.has(i):
			# Accesa d'oro: bordo pulsante e riflessi più chiari.
			var pulse := 0.5 + 0.5 * sin(w.tick * 0.5)
			v._ring(c, px, py, 15 + pulse * 2, Color(1, 0.85, 0.4, 0.5 + 0.4 * pulse))
			c.draw_rect(Rect2(roundi(px) - 8, roundi(py) - 1, 16, 2), Color(1, 0.95, 0.7, 0.35 + 0.3 * pulse))


## Coristi che cantano ora (indici in def.choir), per la luce sul balcone.
static func choir_lit(w: World, e: Enemy, b: BossState, def: Dictionary) -> Array:
	var out := []
	if b.attack == "" or e.dead:
		return out
	var A: Dictionary = def.attacks[b.attack]
	var parts: Array = [[b.attack, 0]] if A.verb == "voice" else (A.get("parts", []) as Array)
	var k := b.at - int(A.windup) - 1
	for part in parts:
		var P: Dictionary = def.attacks[part[0]]
		var kk: int = k - int(part[1])
		# Si accende 24 tick prima di cantare e resta acceso finché canta.
		var span := 40
		match P.get("type", ""):
			"acuto": span = int(P.volleys) * int(P.gap) + 10
			"eco": span = (int(P.rings) - 1) * int(P.ringGap) + 16
			"pioggia": span = int(P.count) * int(P.gap) + int(P.warn) + 10
		if kk >= -24 and kk < span and not out.has(int(P.get("voice", 1))):
			out.append(int(P.get("voice", 1)))
	return out


## Cantoria: luce sui coristi che cantano, e nella fase 2 le bolle del lamento dove è caduto il soprano.
static func _draw_choir_loft(v, c: CanvasItem, w: World, e: Enemy, b: BossState, def: Dictionary) -> void:
	for i in choir_lit(w, e, b, def):
		var off: Array = def.choir[i]
		v._glow(c, v._glow40, e.x + float(off[0]), e.y + float(off[1]), Color(0.5, 1, 0.85, 0.55))
	if b.lament_on and not e.dead and b.transition <= 0:
		var every := int(def.lament.every)
		var k := posmod(w.tick - b.lament_t0, every)
		# Cerchi nell'acqua sempre; le bolle salgono negli ultimi 40 tick prima del canto.
		v._ring(c, b.lament_x, b.lament_y, 6 + (w.tick / 6) % 4, Color(0.5, 0.9, 1, 0.35))
		if k >= every - 40:
			var q := float(k - (every - 40)) / 40.0
			for j in 3:
				var bx := b.lament_x - 6 + j * 6
				var by := b.lament_y - q * 14 - j * 3
				v._ring(c, bx, by, 2, Color(PINK, 0.5 + 0.5 * q))


## Altezza della corsia `i` del rigo (come `staff` e `cadence` in boss_sys).
static func _lane_y(i: int, lanes: int) -> float:
	return SimConst.ARENA_Y0 + (SimConst.ARENA_Y1 - SimConst.ARENA_Y0) / (lanes + 1) * (i + 1)


## Le quattro linee del rigo con la chiave di do a sinistra. a: opacità.
static func _draw_staff(c: CanvasItem, a: float) -> void:
	var tex := _load("corale_fx.png")
	for i in 4:
		var y := roundi(_lane_y(i, 4))
		c.draw_rect(Rect2(SimConst.ARENA_X0 + 4, y, SimConst.ARENA_X1 - SimConst.ARENA_X0 - 8, 1), Color(0.78, 0.2, 0.18, a))
		if tex != null:
			c.draw_texture_rect_region(tex, Rect2(SimConst.ARENA_X0 + 6, y - 4, 8, 8), Rect2(24, 0, 8, 8), Color(1, 1, 1, minf(1, a * 2)))


## La stanza del Corale: il leggio caduto, gli stalli del coro (accesi quando rispondono), il rigo inciso.
static func _draw_choir_room(v, c: CanvasItem, w: World, e: Enemy, b: BossState, def: Dictionary) -> void:
	if b.staff_on and not e.dead:
		c.draw_rect(Rect2(0, 0, 480, 270), Color(0.25, 0.02, 0.04, 0.14))
		_draw_staff(c, 0.45)
	var fx := _load("corale_fx.png")
	if fx != null and (b.form >= 2 or e.dead) and not (b.transition > 0 and b.phase == 2 and b.transition > 75):
		c.draw_texture_rect_region(fx, Rect2(roundi(def.lectern[0]) - 24, roundi(def.lectern[1]) + 2, 48, 20), Rect2(0, 8, 48, 20))
	var on_any := b.stalls_on or (b.transition > 0 and b.phase == 2 and b.transition < 75)
	if not on_any or e.dead:
		return
	var tex := _load("corale_stalls.png")
	if tex == null:
		return
	var ix := _index(b.id)
	var sw := int(ix.stalls.w)
	var sh := int(ix.stalls.h)
	var lit := false
	if b.attack != "":
		var A: Dictionary = def.attacks[b.attack]
		if A.verb == "respond":
			lit = b.at >= int(A.windup) - 10 and b.at <= int(A.windup) + int(A.delay) + 6
		elif A.verb == "summon" and A.get("fromStalls", 0) > 0:
			lit = b.at <= int(A.windup) + 6
	# Durante la salita gli stalli emergono dall'acqua dal basso.
	var rise := 1.0
	if b.transition > 0 and b.phase == 2:
		rise = clampf(1.0 - (b.transition - 0.0) / 75.0, 0, 1)
	for si in def.stalls.size():
		var st: Array = def.stalls[si]
		var left := float(st[0]) < SimConst.CENTER_X
		var x := roundi(float(st[0]) - sw / 2.0)
		var y := roundi(float(st[1]) - sh / 2.0)
		var hv := roundi(sh * rise)
		if lit:
			v._glow(c, v._glow40, st[0], st[1], Color(1, 0.4, 0.3, 0.4))
		c.draw_texture_rect_region(tex, Rect2(x, y + sh - hv, sw, hv), Rect2((0 if left else 1) * sw, (1 if lit else 0) * sh, sw, hv))


## Pozze che stanno per sparare (24 tick prima) o che sparano, nel Canone delle fonti.
static func _pools_lit(b: BossState, def: Dictionary) -> Dictionary:
	var out := {}
	if b.attack == "" or def.attacks[b.attack].verb != "pools":
		return out
	var A: Dictionary = def.attacks[b.attack]
	var k := b.at - int(A.windup)
	for vv in int(A.voices):
		var st: int = vv * int(A.delay)
		if k >= st - 24 and k <= st + (int(A.volleys) - 1) * int(A.every) + 4:
			out[(b.rep + vv) % def.pools.size()] = true
	return out


## Il bordo davanti del fonte, sopra il boss quando ci sta dentro: così sembra immerso.
static func draw_front(v, c: CanvasItem, w: World) -> void:
	BibliotecarioView.draw_threads(c, w)
	RilegatoreView.draw_front(c, w)
	AmanuenseView.draw_front(c, w)
	PalinsestoView.draw_front(c, w)
	IndiceView.draw_front(c, w)
	CampanoneView.draw_front(c, w)
	ContrappesoView.draw_front(c, w)
	CarillonistaView.draw_front(c, w)
	OrologioView.draw_front(c, w)
	ScampanioView.draw_front(c, w)
	SilenzioView.draw_front(c, w)
	PrimaVoceView.draw_front(c, w)
	var e := room_boss(w)
	if e == null or e.dead:
		return
	var def: Dictionary = e.boss.def()
	if not def.has("font") or absf(e.x - def.home[0]) > 16 or absf(e.y - def.home[1]) > 6:
		return
	var tex := _load("acquasantiera_font.png")
	if tex == null:
		return
	var ix := _index(e.boss.id)
	var fw := int(ix.font.w)
	var fh := int(ix.font.h)
	var state := clampi(e.boss.form, 1, 3)
	var top := 26
	c.draw_texture_rect_region(tex, Rect2(roundi(def.font[0] - fw / 2.0), roundi(def.font[1] - 16 + top), fw, fh - top), Rect2(0, (state - 1) * fh + top, fw, fh - top))


## Zone a terra dei verbi nuovi: tasti della Tastiera e colonne d'acqua delle canne. True se disegnata qui.
static func draw_hazard(v, c: CanvasItem, w: World, h: Dictionary) -> bool:
	if h.kind == "pipe" and ScampanioView.here(w):
		return ScampanioView.draw_hazard(c, h)
	if OttonaioView.here(w) and OttonaioView.draw_hazard(v, c, w, h):
		return true
	if TimpanistaView.here(w) and TimpanistaView.draw_hazard(c, w, h):
		return true
	if VentilabroView.here(w) and VentilabroView.draw_hazard(c, w, h):
		return true
	if AmanuenseView.draw_hazard(c, w, h):
		return true
	if IndiceView.draw_hazard(c, w, h):
		return true
	if CampanoneView.draw_hazard(c, w, h):
		return true
	if ContrappesoView.draw_hazard(c, w, h):
		return true
	if CarillonistaView.draw_hazard(c, w, h):
		return true
	if PalinsestoView.draw_hazard(v, c, w, h):
		return true
	if h.kind == "gate":
		# Serrata: l'ombra delle sbarre (rosa) che diventa una cancellata di ferro.
		var gx0: float = h.x - h.hw
		var gy0: float = h.y - h.hh
		var gw: float = h.hw * 2
		var gh: float = h.hh * 2
		if h.t < h.warn:
			var k := clampf(float(h.t) / h.warn, 0, 1)
			c.draw_rect(Rect2(gx0, gy0, gw, gh), Color(PINK, 0.04 + 0.1 * k))
			var bx := gx0 + 3
			while bx < gx0 + gw:
				c.draw_rect(Rect2(roundi(bx), gy0, 1, gh), Color(PINK, 0.2 + 0.5 * k))
				bx += 8
		else:
			var drop := clampf(float(h.t - h.warn) / 8.0, 0, 1)
			c.draw_rect(Rect2(gx0, gy0, gw, gh), Color(0.05, 0.04, 0.08, 0.35))
			var bx := gx0 + 3
			while bx < gx0 + gw:
				c.draw_rect(Rect2(roundi(bx) - 1, gy0, 3, gh * drop), Color(0.12, 0.12, 0.16, 1))
				c.draw_rect(Rect2(roundi(bx), gy0, 1, gh * drop), Color(0.45, 0.45, 0.55, 1))
				bx += 8
			for yy in [gy0 + 10, gy0 + gh * 0.5, gy0 + gh - 12]:
				c.draw_rect(Rect2(gx0, roundi(yy), gw, 2), Color(0.3, 0.3, 0.38, drop))
			c.draw_rect(Rect2(gx0 + (gw - 1 if h.x < SimConst.CENTER_X else 0), gy0, 1, gh), Color(PINK, 0.8))
		return true
	if h.kind == "notedrop":
		# Pioggia della cantoria: cerchio rosa e la nota verde che cade.
		if h.t < h.warn:
			var k := clampf(float(h.t) / h.warn, 0, 1)
			v._disc(c, h.x, h.y, h.r, Color(PINK, 0.05 + 0.1 * k))
			v._ring(c, h.x, h.y, maxf(2, h.r * (1.5 - 0.5 * k)), Color(PINK, 0.35 + 0.6 * k))
			var hgt := (1 - k) * 70
			var tex := _load("minibosses_fx.png")
			if tex != null and hgt < 64:
				c.draw_texture_rect_region(tex, Rect2(roundi(h.x) - 4, roundi(h.y - hgt) - 4, 8, 8), Rect2(16, 0, 8, 8))
		else:
			v._ring(c, h.x, h.y, h.r * (1 + float(h.t - h.warn) / 6.0), Color(0.5, 1, 0.85, 0.8))
		return true
	if h.has("hh"):
		var white: bool = h.kind == "key_white"
		var x0: float = h.x - h.hw
		var y0: float = h.y - h.hh
		var wd: float = h.hw * 2
		var ht: float = h.hh * 2
		if h.t < h.warn:
			var k := clampf(float(h.t) / h.warn, 0, 1)
			var fill := Color(0.92, 0.9, 0.82, 0.06 + 0.16 * k) if white else Color(0.1, 0.1, 0.16, 0.2 + 0.3 * k)
			c.draw_rect(Rect2(x0 + 1, y0, wd - 2, ht), fill)
			# Il riempimento sale dal fondo come un tasto che si abbassa.
			c.draw_rect(Rect2(x0 + 1, y0 + ht * (1 - k), wd - 2, ht * k), Color(1, 0.35, 0.48, 0.1 + 0.15 * k))
			var edge := Color(1, 0.35, 0.48, 0.45 + 0.5 * k)
			c.draw_rect(Rect2(x0 + 1, y0, 1, ht), edge)
			c.draw_rect(Rect2(x0 + wd - 2, y0, 1, ht), edge)
		else:
			c.draw_rect(Rect2(x0 + 1, y0, wd - 2, ht), Color(1, 0.94, 0.8, 0.55) if white else Color(0.55, 0.45, 1, 0.5))
			c.draw_rect(Rect2(x0 + 1, y0, wd - 2, 2), Color(1, 1, 1, 0.9))
		return true
	if h.kind == "drop":
		# Goccia lanciata: cerchio rosa che si stringe, la goccia che cade dall'alto; poi lo schizzo.
		if h.t < h.warn:
			var k := clampf(float(h.t) / h.warn, 0, 1)
			v._disc(c, h.x, h.y, h.r, Color(PINK, 0.05 + 0.1 * k))
			v._ring(c, h.x, h.y, maxf(2, h.r * (1.6 - 0.6 * k)), Color(PINK, 0.35 + 0.6 * k))
			var hgt := (1 - k) * 70
			if hgt < 64:
				c.draw_rect(Rect2(roundi(h.x) - 1, roundi(h.y - hgt) - 2, 3, 3), Color(0.85, 0.97, 1, 0.9))
				c.draw_rect(Rect2(roundi(h.x), roundi(h.y - hgt) - 4, 1, 2), Color(0.85, 0.97, 1, 0.6))
		else:
			var tex := _load("acquasantiera_fx.png")
			if tex != null:
				var f := clampi(int(float(h.t - h.warn) / maxf(1, h.act) * 5), 0, 4)
				c.draw_texture_rect_region(tex, Rect2(roundi(h.x) - 8, roundi(h.y) - 12, 16, 16), Rect2(f * 16, 8, 16, 16))
		return true
	if h.kind == "pipe" and room_boss(w) != null and room_boss(w).boss.id == "corale":
		# Tetragramma: la corsia del rigo si riempie di rosa; poi l'inchiostro la copre, con i neumi sopra.
		var x0 := roundi(h.x - h.r)
		var y0 := roundi(h.y - h.r * 0.7)
		var wd := roundi(h.r * 2)
		var ht := roundi(h.r * 1.4)
		if h.t < h.warn:
			var k := clampf(float(h.t) / h.warn, 0, 1)
			c.draw_rect(Rect2(x0, y0, wd, ht), Color(PINK, 0.05 + 0.12 * k))
			c.draw_rect(Rect2(x0, roundi(h.y), wd, 1), Color(PINK, 0.4 + 0.5 * k))
			c.draw_rect(Rect2(x0, y0, wd, 1), Color(PINK, 0.2 + 0.4 * k))
			c.draw_rect(Rect2(x0, y0 + ht - 1, wd, 1), Color(PINK, 0.2 + 0.4 * k))
		else:
			c.draw_rect(Rect2(x0, y0, wd, ht), Color(0.08, 0.05, 0.1, 0.75))
			c.draw_rect(Rect2(x0, y0, wd, 1), Color(0.85, 0.2, 0.18, 0.9))
			c.draw_rect(Rect2(x0, y0 + ht - 1, wd, 1), Color(0.85, 0.2, 0.18, 0.9))
			var tex := _load("corale_fx.png")
			if tex != null and int(h.x) % 3 == 0:
				c.draw_texture_rect_region(tex, Rect2(roundi(h.x) - 4, roundi(h.y) - 4 - (int(h.x) / 3 % 3) * 2 + 2, 8, 8), Rect2(0, 0, 8, 8))
		return true
	if h.kind == "pipe" and h.t < h.warn and room_boss(w) != null and room_boss(w).boss.id == "organaro":
		# Avviso della canna: cerchio rosa (danno) che si riempie, bolle che salgono dal punto.
		var k := clampf(float(h.t) / h.warn, 0, 1)
		v._disc(c, h.x, h.y, h.r, Color(1, 0.35, 0.48, 0.06 + 0.12 * k))
		v._disc(c, h.x, h.y, maxf(0.5, h.r * k), Color(1, 0.35, 0.48, 0.12 + 0.2 * k))
		v._ring(c, h.x, h.y, h.r, Color(1, 0.35, 0.48, 0.45 + 0.55 * k))
		for i in 3:
			var ph := fmod(h.t * 0.05 + i * 0.33, 1.0)
			c.draw_rect(Rect2(roundi(h.x - 4 + i * 4), roundi(h.y - ph * 10 * (0.4 + k)), 1, 1), Color(0.75, 0.95, 1, 0.8 * (1 - ph)))
		return true
	if h.kind == "pipe" and h.t >= h.warn and room_boss(w) != null and room_boss(w).boss.id == "organaro":
		var tex := _load("organaro_fx.png")
		if tex == null:
			return false
		var k := clampf(float(h.t - h.warn) / maxf(1, h.act), 0, 1)
		var f := clampi(int(k * 6), 0, 5)
		c.draw_texture_rect_region(tex, Rect2(roundi(h.x) - 8, roundi(h.y) - 30, 16, 32), Rect2(f * 16, 8, 16, 32))
		return true
	return false


## Telegrafi dei verbi nuovi (gli altri restano a world_view). True se l'attacco è stato disegnato qui.
static func draw_telegraph(v, c: CanvasItem, w: World, e: Enemy, ex: float, ey: float) -> bool:
	var b: BossState = e.boss
	if b.id == "trombettiere" and has(b.id):
		return TrombettiereView.draw_telegraph(c, w, e, ex, ey)
	if b.id == "ventilabro" and has(b.id):
		return VentilabroView.draw_telegraph(c, w, e, ex, ey)
	if b.id == "timpanista" and has(b.id):
		return TimpanistaView.draw_telegraph(c, w, e, ex, ey)
	if b.id == "fanfara" and has(b.id):
		return FanfaraView.draw_telegraph(c, w, e, ex, ey)
	if b.id == "bibliotecario" and has(b.id):
		return BibliotecarioView.draw_telegraph(c, w, e, ex, ey)
	if b.id == "rilegatore" and has(b.id):
		return RilegatoreView.draw_telegraph(c, w, e, ex, ey)
	if b.id == "amanuense" and has(b.id):
		return AmanuenseView.draw_telegraph(c, w, e, ex, ey)
	if b.id == "indice" and has(b.id):
		return IndiceView.draw_telegraph(c, w, e)
	if b.id == "campanone" and has(b.id):
		return CampanoneView.draw_telegraph(c, w, e)
	if b.id == "contrappeso" and has(b.id):
		return ContrappesoView.draw_telegraph(c, w, e)
	if b.id == "carillonista" and has(b.id):
		return true  # Lo dicono le lastre.
	if b.id == "orologio" and has(b.id):
		return true  # Lo dice il pavimento.
	if b.id == "scampanio" and has(b.id):
		return true  # Lo dicono corsie e bandierine.
	if b.id == "silenzio" and has(b.id):
		return true  # Lo dice la nota.
	if b.id == "palinsesto" and has(b.id):
		return PalinsestoView.draw_telegraph(c, w, e)
	if b.attack == "" or not has(b.id):
		return false
	var def: Dictionary = b.def()
	var A: Dictionary = def.attacks[b.attack]
	if def.has("sow") and OttonaioView.draw_telegraph(c, w, e, A, ex, ey):
		return true
	var windup := float(A.windup)
	match A.verb:
		"fugue":
			# Le canne della consolle che risponderanno: linee ambra nelle direzioni specchiate della spirale.
			var k := b.at - windup
			var delay := float(A.delay)
			if k >= delay - 30 and k < delay + 6:
				var arms := maxi(1, int(A.arms))
				var q := clampf((k - (delay - 30)) / 30.0, 0, 1)
				var k2 := maxf(0, k - delay)
				var cx: float = def.console[0]
				var cy: float = def.console[1]
				for i in arms:
					var a: float = PI - (b.angle + floor(k2 / A.every) * A.step + float(i) / arms * TAU)
					c.draw_line(Vector2(cx, cy), Vector2(cx + cos(a) * 70 * q, cy + sin(a) * 70 * q), Color(1, 0.81, 0.36, 0.25 + 0.5 * q), 1.0)
			if b.at <= windup:
				var arms2 := maxi(1, int(A.arms))
				for i in arms2:
					var a := b.angle + float(i) / arms2 * TAU
					c.draw_line(Vector2(ex, ey), Vector2(ex + cos(a) * 60, ey + sin(a) * 60), Color(1, 0.81, 0.36, 0.2 + 0.6 * b.at / windup), 1.0)
			return true
		"held":
			if e.state == "windup":
				var k := clampf(b.at / windup, 0, 1)
				var n := maxi(3, int(A.ring))
				var hole := float(A.hole)
				for j in n:
					if mini(j, n - j) < hole / 2.0:
						continue
					var a := b.angle + float(j) / n * TAU
					var r := 18.0 + 10 * k
					c.draw_rect(Rect2(roundi(ex + cos(a) * r), roundi(ey + sin(a) * r), 2, 2), Color(1, 0.35, 0.48, 0.3 + 0.6 * k))
				# Il varco: due note più chiare ai lati.
				for s in [-1, 1]:
					var a: float = b.angle + s * (hole / 2.0) / n * TAU
					c.draw_rect(Rect2(roundi(ex + cos(a) * 30) - 1, roundi(ey + sin(a) * 30) - 1, 3, 3), Color(0.75, 0.95, 1, 0.9))
			return true
		"rows", "keys", "sprinkle", "pools":
			return true  # Il telegrafo sono le zone a terra o le pozze accese.
		"boomerang":
			# Il percorso del mazzo: arco tratteggiato rosa, andata e ritorno.
			if e.state == "windup":
				var k := clampf(b.at / windup, 0, 1)
				var n := maxi(1, int(A.count))
				for i in n:
					var side := 1.0 if (n == 1 and b.side >= 0) or (n > 1 and i % 2 == 0) else -1.0
					for s in 24:
						if s % 2 == 1 or float(s) / 24 > k:
							continue
						var u := float(s) / 24
						var su := sin(PI * u)
						var f: float = float(A.reach) * su
						var l: float = side * float(A.width) * su * (1.0 - cos(PI * u)) * 0.5
						c.draw_rect(Rect2(roundi(ex + b.aim_x * f - b.aim_y * l), roundi(ey + b.aim_y * f + b.aim_x * l), 2, 2), Color(PINK, 0.35 + 0.55 * k))
			return true
		"voice", "voices":
			# La luce sul corista (draw_ground) è il telegrafo; per l'Acuto anche le linee del ventaglio.
			return true
		"lock":
			return true
		"melisma":
			# La melodia: una linea tratteggiata rossa (la rubrica) che ondeggia dal libro verso di te.
			if e.state == "windup":
				var k := clampf(b.at / windup, 0, 1)
				var base := atan2(b.aim_y, b.aim_x)
				var snakes := maxi(1, int(A.get("snakes", 1)))
				for sn in snakes:
					var ph: float = PI if (sn == 1 and A.get("mirror", 0) > 0) else (0.0 if sn == 0 else 0.6)
					for i in 18:
						if i % 2 == 1:
							continue
						var a: float = base + float(A.wave) * 0.5 * sin(float(i) / float(A.period) * TAU + ph)
						var d := 18.0 + i * 7 * k
						c.draw_rect(Rect2(roundi(ex + cos(a) * d), roundi(ey + sin(a) * d), 2, 2), Color(0.85, 0.2, 0.18, 0.35 + 0.55 * k))
			return true
		"respond":
			# Il versetto: linee del ventaglio dal libro; gli stalli accesi (draw_ground) annunciano la risposta.
			if e.state == "windup":
				var k := clampf(b.at / windup, 0, 1)
				var base := atan2(b.aim_y, b.aim_x)
				var n := maxi(2, int(A.bullets))
				for i in n:
					var a: float = base - float(A.spread) / 2 + float(A.spread) * i / (n - 1)
					c.draw_line(Vector2(ex, ey), Vector2(ex + cos(a) * 50 * k, ey + sin(a) * 50 * k), Color(PINK, 0.25 + 0.5 * k), 1.0)
			return true
		"cadence":
			# Amen: le corsie del prossimo accordo si colorano dal lato da cui partiranno le note.
			var lanes := int(A.lanes)
			var gap := int(A.gap)
			var k := b.at - int(A.windup)
			var c2 := 0 if k < 0 else k / gap + (1 if k % gap > gap - 30 else 0)
			if c2 < int(A.chords):
				var q := clampf(float(b.at) / windup, 0, 1) if k < 0 else clampf(float(k % gap - (gap - 30)) / 30.0, 0, 1)
				if k >= 0 and k % gap <= gap - 30:
					q = 0.0
				var from_left := c2 % 2 == 0
				_draw_staff(c, 0.3 + 0.3 * q)
				for li in range(c2 % 2, lanes, 2):
					var y := _lane_y(li, lanes)
					var L := (SimConst.ARENA_X1 - SimConst.ARENA_X0) * (0.3 + 0.7 * q)
					var x0 := SimConst.ARENA_X0 if from_left else SimConst.ARENA_X1 - L
					c.draw_rect(Rect2(x0, y - 4, L, 9), Color(PINK, 0.08 + 0.2 * q))
					c.draw_rect(Rect2(SimConst.ARENA_X0 + 2 if from_left else SimConst.ARENA_X1 - 6, y - 4, 4, 9), Color(PINK, 0.5 + 0.5 * q))
			return true
		"staff":
			if A.has("lanes"):
				_draw_staff(c, 0.5)
			return false
		"orbit":
			# Pagine: quella che sta per partire si piega verso di te (linea rosa, 20 tick prima).
			var stg := int(A.get("stagger", 0))
			if stg > 0 and not b.orbit.is_empty():
				var k := b.at - int(A.windup)
				var j := 0 if k < int(A.hold) else (k - int(A.hold)) / stg + 1
				var launch := int(A.hold) + j * stg
				if j < b.orbit.size() and k >= launch - 20:
					var pr: Projectile = b.orbit[j]
					if not pr.dead:
						var q := clampf(float(k - (launch - 20)) / 20.0, 0, 1)
						c.draw_line(Vector2(pr.x, pr.y), Vector2(pr.x + (w.player.x - pr.x) * 0.3 * q, pr.y + (w.player.y - pr.y) * 0.3 * q), Color(PINK, 0.4 + 0.5 * q), 1.0)
			return false
		"glissando":
			# Lingua d'acqua a terra nella direzione del getto (due, incrociate, nella Conchiglia II).
			if e.state == "windup":
				var k := clampf(b.at / windup, 0, 1)
				var base := atan2(b.aim_y, b.aim_x)
				var cross := float(A.get("cross", 0))
				var bases := [base] if cross == 0 else [base - cross, base + cross]
				var half := float(A.spread) / 2
				for bs in bases:
					for j in 9:
						var a: float = bs - half + half * 2 * j / 8.0
						var r := 20.0 + 70 * k
						var col := Color(PINK, 0.3 + 0.5 * k) if (j == 0 or j == 8) else Color(0.45, 0.85, 1, 0.18 + 0.3 * k)
						c.draw_line(Vector2(ex + cos(a) * 12, ey + sin(a) * 12), Vector2(ex + cos(a) * r, ey + sin(a) * r), col, 1.0)
			return true
		"wake":
			# La corsa della Scia: linea sottile dal boss nella direzione bloccata.
			if e.state == "windup":
				var wind := float(A.windup) if b.rep == 0 else float(A.gap)
				var k := clampf(b.at / wind, 0, 1)
				var L := float(A.speed) * float(A.ticks) / 60.0
				c.draw_line(Vector2(ex, ey), Vector2(ex + b.aim_x * L, ey + b.aim_y * L), Color(PINK, 0.25 + 0.6 * k), 1.0)
				c.draw_line(Vector2(ex - b.aim_y * 6, ey + b.aim_x * 6), Vector2(ex - b.aim_y * 6 + b.aim_x * L, ey + b.aim_x * 6 + b.aim_y * L), Color(0.45, 0.85, 1, 0.25 * k), 1.0)
				c.draw_line(Vector2(ex + b.aim_y * 6, ey - b.aim_x * 6), Vector2(ex + b.aim_y * 6 + b.aim_x * L, ey - b.aim_x * 6 + b.aim_y * L), Color(0.45, 0.85, 1, 0.25 * k), 1.0)
			return true
		"whirl":
			# Il gorgo: cerchi d'acqua che girano verso il centro (il bordo rosa dello schianto è la zona a terra).
			if e.state == "windup":
				for ring in 4:
					var r: float = fposmod(60.0 - (b.at * 0.6 + ring * 15), 60.0) + 8
					for s2 in 10:
						var a: float = b.at * 0.05 * (1 + ring * 0.3) + s2 * TAU / 10 + ring
						c.draw_rect(Rect2(roundi(ex + cos(a) * r), roundi(ey + sin(a) * r * 0.6 + 6), 2, 1), Color(0.6, 0.92, 1, 0.5))
			return false
	return false


## Proiettile con la sua forma (croma, goccia, nota). True se disegnato qui.
static func draw_bullet(c: CanvasItem, pr: Projectile, x: int, y: int) -> bool:
	if PalinsestoView.draw_bullet(c, pr, x, y):
		return true
	if pr.look == "" or not FX_LOOK.has(pr.look):
		return false
	var tex := _load(FX_LOOK[pr.look][0])
	if tex == null:
		return false
	if FX_LOOK[pr.look][0] == "bibliotecario_fx.png":
		return BibliotecarioView.draw_bullet(c, pr, x, y)
	if pr.look == "valvola":
		c.draw_texture_rect_region(tex, Rect2(x - 8, y - 8, 16, 16), Rect2((Engine.get_physics_frames() / 4) % 4 * 16, 0, 16, 16))
		WorldView._ring(c, x, y, 7, Color(PINK, 0.9))
		return true
	var cell: int = FX_LOOK[pr.look][1]
	if pr.look == "ingranaggio":
		# Finché escono dal petto stanno uno sull'altro: si vedono quando l'anello si è aperto.
		if not _last.is_empty() and Vector2(pr.x, pr.y).distance_to(Vector2(_last.x, _last.y - 14)) < 15:
			return true
		cell += (Engine.get_physics_frames() / 5) % 2
	c.draw_texture_rect_region(tex, Rect2(x - 4, y - 4, 8, 8), Rect2(cell * 8, 0, 8, 8))
	return true


## La morte: dopo la rimozione del boss resta l'animazione dell'ultimo accordo, che si scioglie.
static func draw_death(v, c: CanvasItem, w: World) -> void:
	draw_front(v, c, w)
	if _last.is_empty():
		return
	if room_boss(w) != null and not w.boss.dead:
		_death = {}
		return
	if _death.is_empty():
		if w.tick - int(_last.tick) > 2:
			_last = {}
			return
		_death = {"t0": w.tick, "id": _last.id, "x": _last.x, "y": _last.y}
	if _death.id == "trombettiere":
		if not TrombettiereView.draw_death(v, c, w, _death):
			_last = {}
			_death = {}
		return
	if _death.id == "ventilabro":
		if not VentilabroView.draw_death(v, c, w, _death):
			_last = {}
			_death = {}
		return
	if _death.id == "timpanista":
		if not TimpanistaView.draw_death(v, c, w, _death):
			_last = {}
			_death = {}
		return
	if _death.id == "fanfara":
		if not FanfaraView.draw_death(v, c, w, _death):
			_last = {}
			_death = {}
		return
	if _death.id == "bibliotecario":
		if not BibliotecarioView.draw_death(v, c, w, _death):
			_last = {}
			_death = {}
		return
	if _death.id == "rilegatore":
		if not RilegatoreView.draw_death(v, c, w, _death):
			_last = {}
			_death = {}
		return
	if _death.id == "amanuense":
		if not AmanuenseView.draw_death(v, c, w, _death):
			_last = {}
			_death = {}
		return
	if _death.id == "indice":
		if not IndiceView.draw_death(v, c, w, _death):
			_last = {}
			_death = {}
		return
	if _death.id == "campanone":
		if not CampanoneView.draw_death(v, c, w, _death):
			_last = {}
			_death = {}
		return
	if _death.id == "contrappeso":
		if not ContrappesoView.draw_death(v, c, w, _death):
			_last = {}
			_death = {}
		return
	if _death.id == "prima_voce":
		if not PrimaVoceView.draw_death(v, c, w, _death):
			_last = {}
			_death = {}
		return
	if _death.id == "silenzio":
		if not SilenzioView.draw_death(w, _death):
			_last = {}
			_death = {}
		return
	if _death.id == "scampanio":
		if not ScampanioView.draw_death(v, c, w, _death):
			_last = {}
			_death = {}
		return
	if _death.id == "orologio":
		if not OrologioView.draw_death(v, c, w, _death):
			_last = {}
			_death = {}
		return
	if _death.id == "carillonista":
		if not CarillonistaView.draw_death(v, c, w, _death):
			_last = {}
			_death = {}
		return
	if _death.id == "palinsesto":
		if not PalinsestoView.draw_death(w):
			_last = {}
			_death = {}
		return
	if _death.id == "ottonaio":
		if not OttonaioView.draw_death(v, c, w, _death):
			_last = {}
			_death = {}
		return
	var ms := (w.tick - int(_death.t0)) * 1000.0 / 60.0
	var a: Dictionary = _index(_death.id).anims.death
	if ms > a.n * a.ms + 400:
		_last = {}
		_death = {}
		return
	v._blit(c, _frame(_death.id, "death", ms, false), _death.x, _death.y, 1, 1, 1)
