class_name PixelArt
extends RefCounted
## Pixel art cotta dal gioco originale (npm run bake-art → assets/art/): atlanti degli sprite, boss, eventi,
## oggetti; più le icone 7x7, i due font pixel e gli aloni. Porting di sprites.ts, font.ts e delle icone di render.ts.
## Tutto si disegna a 480×270 (unità di simulazione = pixel), ingrandito a multipli interi dal progetto.

const ART_DIR := "res://assets/art/"
const SHADOW := Color("#05060c")

static var _index: Dictionary = {}
static var _textures := {}
static var _images := {}
static var _cache := {}

## Icone 7x7 disegnate da codice (render.ts, ICONS).
const ICONS := {
	"relic": ["...#...", "..###..", ".#####.", "#######", ".#####.", "..###..", "...#..."],
	"timbro": ["..###..", ".#####.", "#######", "#######", "#######", ".#####.", "..###.."],
	"notes": ["...##..", "...#.#.", "...#...", "...#...", ".###...", "####...", ".##...."],
	"heal": [".##.##.", "#######", "#######", "#######", ".#####.", "..###..", "...#..."],
	"shop": [".#####.", "#.....#", "#.###.#", "#.#...#", "#.###.#", "#...#.#", ".#####."],
	"offering": ["..###..", "..#....", ".##....", ".......", "###.###", "#.....#", "#######"],
	"reliquary": ["..###..", ".#.#.#.", "#.###.#", ".#.#.#.", "..###..", "...#...", ".#####."],
	"meet": ["..###..", "..###..", "..###..", "...#...", ".#####.", "#######", "#######"],
	"violin": ["...#...", "...#...", "..###..", "..###..", "...#...", ".#####.", ".#####."],
	"book": ["##...##", "###.###", "#######", "###.###", "###.###", "###.###", ".##.##."],
	"bell": ["...#...", "..###..", ".#####.", ".#####.", ".#####.", "#######", "...#..."],
	"fountain": ["...#...", "..###..", "..###..", ".#####.", ".#####.", "#######", ".#####."],
	"boss": [".#####.", "#######", "##.#.##", "#######", ".#####.", ".#.#.#.", "......."],
	"elite": ["#.....#", "##...##", ".#####.", ".#.#.#.", ".#####.", "..###..", "..#.#.."],
	"cursed": ["..###..", ".#####.", ".#.#.#.", ".#####.", "#.###.#", ".#...#.", "#.....#"],
	"crown": ["#..#..#", "#######", "#######", ".......", "#.###.#", "#######", ".#.#.#."],
	"hood": ["...#...", "..###..", ".#...#.", "##.#.##", "##...##", "#######", "#######"],
	"reroll": ["..###..", ".#...#.", "#.....#", "#..#..#", "....###", ".#...#.", "..###.."],
	"note": [".##", ".#.", ".#.", "##.", "##."],
	"key": ["..##.", "..#.#", "..##.", ".##..", "#.##.", "#.#.#", ".###.", "..#..", "..###", "..#..", "..##."],
	"key_small": [".##....", "#..#...", "#..####", ".##.#.#"],
	"score": ["#######", "#.....#", "#.###.#", "#.....#", "#.###.#", "#.....#", "#######"],
	"event": [".#####.", "##...##", ".....##", "...###.", "...#...", ".......", "...#..."],
	"flame": [".#.", "##.", "###", ".#."],
	"dash": ["..#..", "...#.", "#####", "...#.", "..#.."],
	"breath": ["###..", "...#.", "####.", ".....", "##.#."],
	# Esiti degli eventi (pannello delle stanze "?").
	"heart_broken": [".##.##.", "###.###", "##.####", "###.###", ".##.##.", "..#.#..", "...#..."],
	"dissonance": ["..###..", ".#..#..", "#..#..#", "#.#.#.#", "#..#..#", ".#.#.#.", "..###.."],
	"partitura": ["######.", "#.....#", "######.", "#.....#", "######.", "#.....#", "######."],
	"fight": ["......#", ".....#.", "#...#..", ".#.#...", "..#....", ".#.#...", "#......"],
	"gamble": ["#######", "#.....#", "#.#.#.#", "#.....#", "#.#.#.#", "#.....#", "#######"],
}

## Icone degli Strumenti (Leggio): # colore dello Strumento, + luce, - ombra, w legno, s corda o metallo.
const WEAPON_ICONS := {
	"diapason": ["+#-...+#-", "+#-...+#-", "+#-...+#-", "+#-...+#-", "+#-...+#-", "+#-...+#-", "+##-.+##-", ".+#####-.", "..+###-..", "...+#-...", "...+#-...", "...+#-...", "...+#-...", "...###..."],
	# Varianti del Diapason (Arrangiamenti): i = ferro, I = ferro in luce, o = brace, r = rame, R = rame in luce.
	"diapason_martello": ["Iii..Iii", "Iii..Iii", "##+..##+", "Iii..Iii", "Iii..Iii", "IiiooIii", ".Iiiiii.", "..iiii..", "...ww...", "...ww...", "...ww...", "...ww...", "...ii..."],
	"diapason_doppio": ["+#.+#...Rr.Rr", "+#.+#...Rr.Rr", "+#.+#...Rr.Rr", "+#.+#...Rr.Rr", "+#.+#...Rr.Rr", "+####...Rrrrr", ".+##.....Rrr.", "..t.......v..", "..t.......v..", "..t.......v.."],
	"arco": ["........++.", ".....+++##.", "+++++##.##-", "ws##.s.s##-", "wws.s.s.##-", ".ww.s.s.##-", ".wws..s.##-", "..ww..s.##-", "..wws.s.##-", "...ww.s.##-", "....wws.##-", ".....ww.##-", "......wwww-"],
	# Varianti dell'Arpa: t = giada, m = mogano.
	"arco_balestra": ["##.....##", "ttttttttt", "w.s.s.s.w", "w.s.s.s.w", "w.s.s.s.w", "w.s.s.s.w", "ww.s.s.ww", ".wwwwwww.", "..wwtww..", "...www..."],
	"arco_arpa": ["........+#+", "........+#-", ".....++++#-", "t++++##..#-", "m###s.s.s#-", "mm.s.s.s.#-", ".mm.s.s.s#-", ".mm.s.s.s#-", "..mm..s.s#-", "...mm.s.s#-", "...mmm..s#-", "....mm..s#-", ".....mmm.#-", "......mmmmm"],
	"campane": [".....s.....", "....s.s....", "....+#-....", "...+###-...", "..+####--..", "..+####--..", "..+####--..", "..+####--..", ".+#####--..", ".+######--.", "+########--", "-----------", "....sss....", ".....s....."],
	# Varianti delle Campane: t = giada, s = argento, i/I = ferro.
	"campane_carillon": ["tttttttttttt", ".s...s...s..", ".s...s...s..", "sss..s...s..", "sIs.sss..s..", "sIs.sIs.sss.", "###.sIs.sIs.", ".-..###.sIs.", ".....-..###.", ".........-.."],
	"campane_campanone": ["wwwwwwwwwwwww", "i...+#-.....i", "I..+###-....i", "I..+###-....i", "I.+####--...i", "I.+####--...i", "I.+##o#--...i", "I.+##o#--...i", "I+######--..i", "I+######---.i", "I++++++++++.i", "I....ss.....i", "II.........ii"],
	"metronomo": [".....#...s.", "....+#-.s..", "...+###s...", "...+##sss..", "..+##-sss..", "..+###s#-..", "..+##s##-..", ".+###s###-.", ".+##s####-.", ".+##s####-.", "+###s#####-", "wwwwwwwwwww", "wwwwwwwwwww"],
	# Varianti del Metronomo: g = ottone, G = ottone in ombra, r/m = rosso.
	"metronomo_pendolo": ["....wwww....", "...wssssw...", "..wsssIssw..", "..wssIsssw..", "..wssssssw..", "...wssssw...", "....wwww....", "....wggw....", "....w.gw....", "....w.g.w...", "....w.ggw...", "....wgggGw..", "....wggGGw..", "....wwwwww.."],
	"metronomo_sirena": ["..........oo", ".......oorro", ".....oorrrmo", "gg.oorrrrmmo", "gGorrrrrmmmo", "gGorrrrmmmmo", "gg.oorrrmmmo", ".....oormmmo", "...w...oommo", "...w.....ooo", "..www.......", "..www......."],
}

## Font 3x5 dell'HUD (font.ts): 15 bit per glifo, riga per riga.
const GLYPHS_3X5 := {
	"0": "111101101101111", "1": "010110010010111", "2": "111001111100111", "3": "111001111001111",
	"4": "101101111001001", "5": "111100111001111", "6": "111100111101111", "7": "111001001001001",
	"8": "111101111101111", "9": "111101111001111",
	"A": "111101111101101", "B": "110101110101110", "C": "111100100100111", "D": "110101101101110",
	"E": "111100111100111", "F": "111100111100100", "G": "111100101101111", "H": "101101111101101",
	"I": "111010010010111", "J": "001001001101111", "K": "101101110101101", "L": "100100100100111",
	"M": "101111111101101", "N": "110101101101101", "O": "111101101101111", "P": "111101111100100",
	"Q": "111101101111001", "R": "110101110101101", "S": "011100010001110", "T": "111010010010010",
	"U": "101101101101111", "V": "101101101101010", "W": "101101111111101", "X": "101101010101101",
	"Y": "101101010010010", "Z": "111001010100111",
	"-": "000000111000000", ".": "000000000000010", ":": "000010000010000", "!": "010010010000010",
	"+": "000010111010000", "/": "001001010100100", "%": "101001010100101", "'": "010010000000000",
	"↑": "010111010010010", "↓": "010010010111010", "←": "001010100010001", "→": "100010001010100",
	"<": "001010100010001", ">": "100010001010100", "?": "111001010000010", ",": "000000000010100",
}
const ACCENTS := {"À": "A", "È": "E", "É": "E", "Ì": "I", "Ò": "O", "Ù": "U"}

static var _font3: Texture2D
static var _font3_chars := ""
static var _glyph_tex: Texture2D
static var _glyph_rects := {}


static func index() -> Dictionary:
	if _index.is_empty():
		var f := FileAccess.open(ART_DIR + "art.json", FileAccess.READ)
		_index = JSON.parse_string(f.get_as_text())
	return _index


static func texture(name: String) -> Texture2D:
	if not _textures.has(name):
		_textures[name] = load(ART_DIR + name + ".png")
	return _textures[name]


static func _image(name: String) -> Image:
	if not _images.has(name):
		_images[name] = texture(name).get_image()
	return _images[name]


static func col(v: Variant, fallback := Color.WHITE) -> Color:
	if v is Color:
		return v
	if v is String:
		var s: String = v
		if s.begins_with("rgb"):
			var parts := s.substr(s.find("(") + 1).trim_suffix(")").split(",")
			var a := parts[3].to_float() if parts.size() > 3 else 1.0
			return Color(parts[0].to_float() / 255.0, parts[1].to_float() / 255.0, parts[2].to_float() / 255.0, a)
		return Color.from_string(s, fallback)
	return fallback


## Ritaglio di un atlante come texture singola (con la sagoma bianca o tinta su richiesta).
static func _region(atlas: String, rect: Rect2i, tint: Variant = null) -> Texture2D:
	var key := "%s|%s|%s" % [atlas, rect, tint]
	if _cache.has(key):
		return _cache[key]
	var img := _image(atlas).get_region(rect)
	if tint != null:
		var c: Color = col(tint)
		for y in img.get_height():
			for x in img.get_width():
				var a := img.get_pixel(x, y).a
				if a > 0:
					img.set_pixel(x, y, Color(c, a * c.a))
	var t := ImageTexture.create_from_image(img)
	_cache[key] = t
	return t


## Sprite a caratteri (sprites.ts): immagine, oppure sagoma tinta (lampo bianco, Voci, contorni d'élite).
## Se l'eroe o il nemico ha l'arte di Aseprite, si usa il primo fotogramma di attesa (ritagliato): così icone,
## Voci, fantasmi e lampi combaciano con gli sprite animati.
static func sprite(id: String, tint: Variant = null) -> Texture2D:
	var drawn := _anim_still(id, tint)
	if drawn != null:
		return drawn
	var r: Array = index().sprites.get(id, index().sprites.corifea)
	return _region("sprites", Rect2i(r[0], r[1], r[2], r[3]), tint)


static var _shapes := {}


## Lo sprite come sagoma piena di un colore solo: chi non si conosce ancora.
static func silhouette(id: String, color := "#39426a") -> Texture2D:
	if not _shapes.has(id):
		var img := sprite(id).get_image()
		for y in img.get_height():
			for x in img.get_width():
				if img.get_pixel(x, y).a > 0:
					img.set_pixel(x, y, col(color))
		_shapes[id] = ImageTexture.create_from_image(img)
	return _shapes[id]


static func has_sprite(id: String) -> bool:
	return index().sprites.has(id)


## Animazioni fatte in Aseprite (art/aseprite/*.lua → assets/anim/): strisce di fotogrammi con i tag
## (eroi: idle / walk / dash; nemici: idle / move / windup / act). Indipendenti da bake-art, che riscrive solo assets/art/.
const ANIM_DIR := "res://assets/anim/"
static var _anim_ix := {}
static var _anim_frames := {}


static func _anim_index(kind: String) -> Dictionary:
	if not _anim_ix.has(kind):
		var path := ANIM_DIR + kind + ".json"
		_anim_ix[kind] = JSON.parse_string(FileAccess.open(path, FileAccess.READ).get_as_text()) if FileAccess.file_exists(path) else {}
	return _anim_ix[kind]


## Indice del fotogramma per tag e tempo trascorso (ms), con le durate per fotogramma di Aseprite.
static func _anim_frame(ix: Dictionary, tag: String, ms: float) -> int:
	var t: Dictionary = ix.tags.get(tag, ix.tags.idle)
	var durs: Array = t.ms
	var total := 0.0
	for d in durs:
		total += d
	var k := fposmod(ms, total)
	var i := 0
	while i < durs.size() - 1 and k >= durs[i]:
		k -= durs[i]
		i += 1
	return int(t.from) + i


## Striscia intera, tenuta viva: chi ne disegna un ritaglio direttamente non ne conserva il riferimento.
static var _strips := {}


static func strip(file: String) -> Texture2D:
	if not _strips.has(file):
		_strips[file] = load(ANIM_DIR + file + ".png")
	return _strips[file]


## Le strisce di eroi, costumi, nemici, boss e Strumenti sono grandi e si ritagliano durante il combattimento: l'immagine resta in
## memoria, perché rileggerla dalla scheda video a ogni fotogramma nuovo farebbe scattare il gioco.
## Prefissi dei fogli che restano in memoria (coi boss il picco passa da 11,6 a 7,4 ms).
const STRIP_KEPT: Array[String] = ["hero_", "costumes_", "enemy2_", "boss2_", "mini_", "event2_"]
static var _strip_images := {}


static func _strip_image(file: String) -> Image:
	if not (file in ["diapason", "arpa", "campane", "mazzuolo", "metronomo"] or STRIP_KEPT.any(func(p: String) -> bool: return file.begins_with(p))):
		return strip(file).get_image()
	if not _strip_images.has(file):
		_strip_images[file] = strip(file).get_image()
	return _strip_images[file]


## Ritaglio di una striscia (con la sagoma tinta su richiesta, come `_region`); `row` per i fogli a più righe.
static func _strip_region(file: String, frame: int, w: int, h: int, tint: Variant, row := 0) -> Texture2D:
	var key := "%s|%d|%d|%s" % [file, row, frame, tint]
	if not _anim_frames.has(key):
		var img := _strip_image(file).get_region(Rect2i(frame * w, row * h, w, h))
		if tint != null:
			var c: Color = col(tint)
			for y in img.get_height():
				for x in img.get_width():
					var a := img.get_pixel(x, y).a
					if a > 0:
						img.set_pixel(x, y, Color(c, a * c.a))
		_anim_frames[key] = ImageTexture.create_from_image(img)
	return _anim_frames[key]


## Fotogramma fermo (idle, 0) dell'arte animata ritagliato ai pixel usati; null se l'id non ne ha.
static func _anim_still(id: String, tint: Variant) -> Texture2D:
	var key := "still|%s|%s" % [id, tint]
	if _anim_frames.has(key):
		return _anim_frames[key]
	var src: Texture2D = null
	var hero := id.trim_prefix("char_")
	if (id == "corifea" or id.begins_with("char_")) and has_hero_anim(hero):
		src = hero_frame(hero, "idle", 0)
	elif has_enemy_anim(id):
		src = enemy_frame(id, "idle", 0)
	if src == null:
		return null
	var img := src.get_image()
	img = img.get_region(img.get_used_rect())
	if tint != null:
		var c: Color = col(tint)
		for y in img.get_height():
			for x in img.get_width():
				var a := img.get_pixel(x, y).a
				if a > 0:
					img.set_pixel(x, y, Color(c, a * c.a))
	var t := ImageTexture.create_from_image(img)
	_anim_frames[key] = t
	return t


static func has_hero_anim(hero: String) -> bool:
	return not _anim_index("heroes").is_empty() and ResourceLoader.exists(ANIM_DIR + "hero_%s.png" % hero)


## Di quanto le spalle dell'eroe stanno sopra quelle dello sprite alto 19 per cui sono scritte le armi: chi disegna
## armi e braccia alza tutto di tanto (heroes.lua).
static func hero_lift() -> float:
	return float(_anim_index("heroes").get("lift", 0))


static func hero_frame(hero: String, tag: String, ms: float) -> Texture2D:
	return hero_frame_at(hero, hero_frame_index(tag, ms))


## Indice del fotogramma dell'eroe: lo stesso sceglie il fotogramma dei costumi, così seguono testa e busto.
static func hero_frame_index(tag: String, ms: float) -> int:
	return _anim_frame(_anim_index("heroes"), tag, ms)


## Con `tint` la sagoma tinta (le Voci): stesso fotogramma, così camminano e scattano come l'eroe.
## `dir` è la vista (Facing.row); con `face` -1 chi è asimmetrico (la Gemella) usa le righe coi colori scambiati,
## così specchiato resta giusto.
static func hero_frame_at(hero: String, frame: int, tint: Variant = null, dir := 0, face := 1) -> Texture2D:
	var ix := _anim_index("heroes")
	if face < 0 and tint == null and (ix.twins as Array).has(hero):
		dir += int(ix.dirs)
	return _strip_region("hero_" + hero, frame, int(ix.w), int(ix.h), tint, dir)


## Costumi delle reliquie (art/aseprite/costumes.lua): un foglio per eroe, una riga per costume, due colonne
## (fotogrammi pari e dispari) per vista; il disegno segue testa o busto con costume_offset. Il fotogramma è più grande di quello dell'eroe ma ha i piedi alla stessa riga.
static func costume_index() -> Dictionary:
	return _anim_index("costumes")


static func has_costume(hero: String, id: String) -> bool:
	var ix := costume_index()
	return not ix.is_empty() and ix.slot.has(id) and ResourceLoader.exists(ANIM_DIR + "costumes_%s.png" % hero)


static func costume_offset(id: String, frame: int) -> Vector2:
	var o: Array = _anim_index("heroes")[costume_index().follow[costume_index().slot[id]]][frame]
	return Vector2(o[0], o[1])


static func costume_frame(hero: String, id: String, frame: int, dir := 0) -> Texture2D:
	var ix := costume_index()
	return _strip_region("costumes_" + hero, dir * 2 + frame % 2, int(ix.w), int(ix.h), null, (ix.ids as Array).find(id))


static func has_enemy_anim(sprite_id: String) -> bool:
	if has_enemy2(sprite_id):
		return true
	var ix := _anim_index("enemies")
	return not ix.is_empty() and ix.size.has(sprite_id)


## Nemici rifatti (navata_enemies.lua): 24 fotogrammi con recover, hit e death (docs/plan/navata-art.md §12).
static func has_enemy2(sprite_id: String) -> bool:
	var ix := _anim_index("enemies2")
	return not ix.is_empty() and ix.size.has(sprite_id)


## Indice del fotogramma di un nemico rifatto. Con `progress` (0..1) il tag si stira su quella frazione
## (carica e recupero seguono la durata della sim); senza, idle e move girano in tondo e gli altri restano sull'ultimo.
static func enemy2_index(tag: String, ms: float, progress := -1.0) -> int:
	var t: Dictionary = _anim_index("enemies2").tags[tag]
	var n: int = (t.ms as Array).size()
	if progress >= 0:
		return int(t.from) + clampi(int(progress * n), 0, n - 1)
	if tag == "idle" or tag == "move":
		return _anim_frame(_anim_index("enemies2"), tag, ms)
	var k := 0
	var acc := 0.0
	while k < n - 1 and ms >= acc + float(t.ms[k]):
		acc += float(t.ms[k])
		k += 1
	return int(t.from) + k


## Altezza del disegno a riposo sopra i piedi (per la barra della vita).
static func enemy2_height(sprite_id: String) -> int:
	var key := "h2|" + sprite_id
	if not _anim_frames.has(key):
		var img := enemy2_frame(sprite_id, 0).get_image()
		_anim_frames[key] = img.get_height() - img.get_used_rect().position.y
	return _anim_frames[key]


## Scene degli eventi rifatte (art/aseprite/navata_events.lua → event2_<id>.png/.json, una riga per animazione).
static func has_event2(id: String) -> bool:
	return not _anim_index("event2_" + id).is_empty() and ResourceLoader.exists(ANIM_DIR + "event2_%s.png" % id)


static func event2_info(id: String) -> Dictionary:
	return _anim_index("event2_" + id)


## Durata in ms di un'animazione della scena (0 se non c'è).
static func event2_length(id: String, anim: String) -> float:
	var a: Dictionary = event2_info(id).anims.get(anim, {})
	return 0.0 if a.is_empty() else float(a.n) * float(a.ms)


## Fotogramma di un'animazione della scena dopo `ms`; `once` si ferma sull'ultimo invece di ripartire.
static func event2_frame(id: String, anim: String, ms: float, once := false) -> Texture2D:
	var ix := event2_info(id)
	var a: Dictionary = ix.anims.get(anim, ix.anims.idle)
	var n := int(a.n)
	var k := int(ms / float(a.ms))
	k = mini(k, n - 1) if once else k % n
	return _strip_region("event2_" + id, k, int(ix.w), int(ix.h), null, int(a.row))


## `sprite_id` può finire in `_off`: il foglio spento del Silenzio, stesse misure.
static func enemy2_frame(sprite_id: String, frame: int, tint: Variant = null) -> Texture2D:
	var sz: Array = _anim_index("enemies2").size[sprite_id.trim_suffix("_off")]
	return _strip_region("enemy2_" + sprite_id, frame, int(sz[0]), int(sz[1]), tint)


## Legge subito il foglio di un nemico, prima che serva in combattimento.
static func warm_enemy2(sprite_id: String) -> void:
	_strip_image("enemy2_" + sprite_id)


## Fotogramma del nemico (tag idle / move / windup / act); `tint` = sagoma tinta (lampo, élite, carica).
static func enemy_frame(sprite_id: String, tag: String, ms: float, tint: Variant = null) -> Texture2D:
	if has_enemy2(sprite_id):
		return enemy2_frame(sprite_id, enemy2_index(tag, ms), tint)
	var ix := _anim_index("enemies")
	var sz: Array = ix.size[sprite_id]
	return _strip_region("enemy_" + sprite_id, _anim_frame(ix, tag, ms), int(sz[0]), int(sz[1]), tint)


## Il boss (o mini-boss) a riposo, ritagliato, per il Codex: dal foglio rifatto se c'è, altrimenti lo sprite.
static func boss_still(id: String, sprite_id: String) -> Texture2D:
	var key := "boss_still|" + id
	if _anim_frames.has(key):
		return _anim_frames[key]
	for kind: String in ["boss2_", "mini_"]:
		var ix := _anim_index(kind + id)
		if not ix.is_empty():
			var img := _still_image(kind, id, ix)
			if ix.has("still"):
				# Più largo di una casella del Codex: il pezzo che conta, rimpicciolito.
				var r: Array = ix.still
				img = img.get_region(Rect2i(int(r[0]), int(r[1]), int(r[2]), int(r[3])))
				img.resize(int(r[4]), roundi(r[3] * r[4] / r[2]), Image.INTERPOLATE_LANCZOS)
			img = img.get_region(img.get_used_rect())
			if id in ["campanone", "orologio", "scampanio", "silenzio"]:
				# Più grandi di una casella: interi, rimpiccioliti.
				var k := minf(1.0, STILL_BOX / maxf(img.get_width(), img.get_height()))
				img.resize(roundi(img.get_width() * k), roundi(img.get_height() * k), Image.INTERPOLATE_LANCZOS)
			_anim_frames[key] = ImageTexture.create_from_image(img)
			return _anim_frames[key]
	return sprite(sprite_id)


## Boss che in gioco si montano a pezzi (battaglio, lancette, campane): per il Codex si montano qui.
## Ogni pezzo: foglio, colonna, riga, lato della cella, angolo in alto a sinistra nel fotogramma.
const STILL_FRAME := {"campanone": 6}
const STILL_BOX := 66.0


static func _still_parts(id: String, ix: Dictionary) -> Array:
	match id:
		"orologio":
			var eye: Array = ix.anims.f1_idle.eye[0]
			var at := Vector2i(int(eye[0]) - 48, int(eye[1]) - 48)
			return [["orologio_lancette", 4, 3, 96, at], ["orologio_lancette", 16, 1, 96, at]]
		"scampanio":
			var hooks: Array = ix.anims.f1_idle.hooks[0]
			return range(5).map(func(i): return ["scampanio_campane", 4, i, 40, Vector2i(int(hooks[i][0]) - 20, int(hooks[i][1]) - 6)])
	return []


## Il nemico a riposo per il Codex: chi non sta nella casella si rimpicciolisce; al Tiracorde si accorcia la corda.
static func enemy_still(sprite_id: String) -> Texture2D:
	var tex := sprite(sprite_id)
	if tex == null or not has_enemy2(sprite_id):
		return tex
	var key := "enemy_still|" + sprite_id
	if not _anim_frames.has(key):
		var img := tex.get_image()
		img = img.get_region(img.get_used_rect())
		if sprite_id == "campanaro":
			img = img.get_region(Rect2i(0, img.get_height() - 43, img.get_width(), 43))
		var k := minf(1.0, minf(50.0 / img.get_width(), 43.0 / img.get_height()))
		if k < 1.0:
			img.convert(Image.FORMAT_RGBA8)
			img.resize(roundi(img.get_width() * k), roundi(img.get_height() * k), Image.INTERPOLATE_LANCZOS)
		_anim_frames[key] = ImageTexture.create_from_image(img)
	return _anim_frames[key]


static func _still_image(kind: String, id: String, ix: Dictionary) -> Image:
	var img := _strip_region(kind + id, STILL_FRAME.get(id, 0), int(ix.w), int(ix.h), null).get_image()
	img.convert(Image.FORMAT_RGBA8)
	for q in _still_parts(id, ix):
		var part := _strip_region(q[0], q[1], q[3], q[3], null, q[2]).get_image()
		part.convert(Image.FORMAT_RGBA8)
		img.blend_rect(part, Rect2i(0, 0, q[3], q[3]), q[4])
	if id == "orologio":
		# L'occhio nel perno, come in OrologioView._dress.
		var eye := Vector2(ix.anims.f1_idle.eye[0][0], ix.anims.f1_idle.eye[0][1])
		for y in range(-8, 9):
			for x in range(-8, 9):
				var d := Vector2(x, y).length()
				if d < 7.5:
					img.set_pixelv(Vector2i(eye) + Vector2i(x, y), col("#080a14") if d > 6.5 or d < 2.4 else col("#dcae50") if d > 5 else col("#f4eed8"))
	return img


static func has_boss_anim(id: String) -> bool:
	var ix := _anim_index("bosses")
	return not ix.is_empty() and ix.ids.has(id)


## Fotogramma animato del boss (bosses.lua): 8 fotogrammi per posa e fase; `flash` = sagoma bianca.
## L'attesa gira in tondo; carica e colpo partono da `ms` = tempo nella posa e restano sull'ultimo fotogramma.
static func boss_anim_frame(id: String, pose: String, phase: int, ms: float, flash := false) -> Texture2D:
	var ix := _anim_index("bosses")
	var p: int = maxi(0, ix.poses.find(pose))
	var row := p * 3 + clampi(phase, 1, 3) - 1
	var n := int(ix.frames)
	var k := int(floor(ms / float(ix.ms[ix.poses[p]])))
	var frame := posmod(k, n) if p == 0 else clampi(k, 0, n - 1)
	return _strip_region("boss_" + id, frame, int(ix.w), int(ix.h), "#ffffff" if flash else null, row)


static func has_boss_art(id: String) -> bool:
	return index().boss.ids.has(id)


## Fotogramma del boss per posa, fase e tempo (bossArt.ts); `flash` = sagoma bianca.
static func boss_frame(id: String, pose: String, phase: int, f: int, flash := false) -> Texture2D:
	var b: Dictionary = index().boss
	var frames: int = b.frames
	var frame := ((f % frames) + frames) % frames
	var ph := clampi(phase, 1, 3)
	var row: int = b.poses.find(pose) * 3 + (ph - 1)
	if flash:
		row += b.poses.size() * 3
	return _region("boss_" + id, Rect2i(frame * int(b.w), row * int(b.h), b.w, b.h))


static func event_frame(id: String, f: int, used: bool) -> Texture2D:
	var e: Dictionary = index().event
	if not e.ids.has(id):
		return null
	var frames: int = e.frames
	var frame := ((f % frames) + frames) % frames
	return _region("event_" + id, Rect2i(frame * int(e.w), (1 if used else 0) * int(e.h), e.w, e.h))


## Fotogramma di un personaggio del Sagrato (npcArt.ts); null se non ha animazione (si usa lo sprite).
static func npc_frame(id: String, f: int) -> Texture2D:
	var n: Dictionary = index().npc
	if not n.ids.has(id):
		return null
	var frames: int = n.frames
	var frame := ((f % frames) + frames) % frames
	return _region(id, Rect2i(frame * int(n.w), 0, n.w, n.h))


## Icona 24x24 di un oggetto (itemIcons.ts): kind relic|partitura, oppure categoria con `cat:<nome>:<timbro>`.
## Prima l'atlante disegnato in Aseprite (art/aseprite/items.lua → assets/anim/items.png), un disegno per oggetto;
## se manca, quello di bake-art.
static func item(key: String) -> Texture2D:
	var ai := _anim_index("items")
	if not ai.is_empty() and ResourceLoader.exists(ANIM_DIR + "items.png"):
		var ak: Dictionary = ai.keys
		var j: int = ak.get(key, ak.get("cat:reliquia:", 0))
		var n: int = ai.size
		return _strip_region("items", j % int(ai.cols), n, n, null, j / int(ai.cols))
	var it: Dictionary = index().items
	var i: int = it.keys.get(key, it.keys.get("cat:reliquia:", 0))
	var s: int = it.size
	return _region("items", Rect2i((i % int(it.cols)) * s, (i / int(it.cols)) * s, s, s))


## Aura di un oggetto: un alone di pixel che segue la sagoma (tre giri, sempre più tenui), bianco: lo tinge
## draw_aura. `tex` è l'icona dell'oggetto; l'aura sporge di AURA_R pixel per lato.
const AURA_R := 3
static var _auras := {}


static func aura(tex: Texture2D) -> Texture2D:
	if not _auras.has(tex):
		var src := tex.get_image()
		var w := src.get_width() + AURA_R * 2
		var h := src.get_height() + AURA_R * 2
		var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
		# Dal giro più largo al più stretto: ogni pixel della sagoma timbra i tre dischi, poi la sagoma si svuota.
		var solid := []
		for y in src.get_height():
			for x in src.get_width():
				if src.get_pixel(x, y).a > 0.5:
					solid.append(Vector2i(x + AURA_R, y + AURA_R))
		var edge := solid.filter(func(p):
			for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
				var q: Vector2i = p + d - Vector2i(AURA_R, AURA_R)
				if q.x < 0 or q.y < 0 or q.x >= src.get_width() or q.y >= src.get_height() or src.get_pixelv(q).a <= 0.5:
					return true
			return false)
		for ring in [[3, 0.2], [2, 0.45], [1, 0.8]]:
			var k: int = ring[0]
			for p in edge:
				img.fill_rect(Rect2i(p.x - k, p.y - (k - 1), 2 * k + 1, 2 * k - 1), Color(1, 1, 1, ring[1]))
				img.fill_rect(Rect2i(p.x - (k - 1), p.y - k, 2 * k - 1, 2 * k + 1), Color(1, 1, 1, ring[1]))
		for p in solid:
			img.set_pixelv(p, Color(1, 1, 1, 0))
		_auras[tex] = ImageTexture.create_from_image(img)
	return _auras[tex]


## Disegna l'aura di `tex` (angolo in alto a sinistra in `pos`), che respira piano col tempo `ticks`.
static func draw_aura(c: CanvasItem, tex: Texture2D, pos: Vector2, color: Variant, ticks: float, scale := 1) -> void:
	var a := aura(tex)
	c.draw_texture_rect(a, Rect2(pos - Vector2.ONE * AURA_R * scale, a.get_size() * scale), false, Color(col(color), 0.8 + 0.2 * sin(ticks * 0.08)))


## Colore dell'aura di un oggetto: la rarità per le reliquie, il suo colore per le Partiture (non hanno rarità).
static func item_color(kind: String, id: Variant) -> String:
	if kind == "partitura":
		return GameData.PARTITURA_BY_ID[id].color
	return GameData.RELIC_RARITY_COLOR[GameData.RELIC_BY_ID[id].rarity]


static func item_icon(kind: String, id: Variant) -> Texture2D:
	return item("%s:%s" % [kind, id])


static func category_icon(cat: String, timbro: Variant = null) -> Texture2D:
	return item("cat:%s:%s" % [cat, timbro if timbro != null and cat in ["dono", "forma"] else ""])


## La chiave di violino: il ricciolo della chiave di sol in alto, il gambo e i denti di una chiave da serratura.
const KEY_ART := [
	"....##...",
	"...#..#..",
	"...#..#..",
	"...#.##..",
	"...###...",
	"..###....",
	".##.#....",
	"##..###..",
	"#..#.#.#.",
	"#..#.#.##",
	"##..##.#.",
	".######..",
	"....#....",
	"....####.",
	"....#.#..",
	"....#....",
	"....####.",
	"....#..#.",
]


## Disegno della chiave (KEY_ART): oro con luce in alto a sinistra, ombra in basso e contorno scuro.
static func key_art() -> Texture2D:
	if not _textures.has("key_art"):
		var h := KEY_ART.size()
		var wd: int = KEY_ART[0].length()
		var on := func(x: int, y: int) -> bool: return x >= 0 and y >= 0 and x < wd and y < h and KEY_ART[y][x] == "#"
		var img := Image.create(wd + 2, h + 2, false, Image.FORMAT_RGBA8)
		for y in range(-1, h + 1):
			for x in range(-1, wd + 1):
				if on.call(x, y):
					var c := "#ffd257"
					if not on.call(x, y - 1) and not on.call(x - 1, y):
						c = "#fff3c0"
					elif not on.call(x, y + 1) and not on.call(x + 1, y):
						c = "#c07f2a"
					img.set_pixel(x + 1, y + 1, Color(c))
				elif on.call(x - 1, y) or on.call(x + 1, y) or on.call(x, y - 1) or on.call(x, y + 1):
					img.set_pixel(x + 1, y + 1, Color("#2a1708"))
		_textures["key_art"] = ImageTexture.create_from_image(img)
	return _textures["key_art"]


## Icona 7x7 con l'ombra di un pixel (come mapNodeIcon).
static func icon(name: String, color: Variant) -> Texture2D:
	var key := "icon|%s|%s" % [name, color]
	if _cache.has(key):
		return _cache[key]
	var rows: Array = ICONS.get(name, ICONS.relic)
	var w: int = rows[0].length()
	var h := rows.size()
	var img := Image.create_empty(w + 1, h + 1, false, Image.FORMAT_RGBA8)
	for pass_ in [[SHADOW, 1], [col(color), 0]]:
		for y in h:
			for x in w:
				if rows[y][x] == "#":
					img.set_pixel(x + pass_[1], y + pass_[1], pass_[0])
	var t := ImageTexture.create_from_image(img)
	_cache[key] = t
	return t


static func weapon_icon(id: String, color: Variant) -> Texture2D:
	var key := "weapon|%s|%s" % [id, color]
	if _cache.has(key):
		return _cache[key]
	var rows: Array = WEAPON_ICONS[id]
	var c := col(color)
	var inks := {"#": c, "+": c.lightened(0.5), "-": c.darkened(0.4), "w": Color("#9a6234"), "s": Color("#e6ecff"),
		"i": Color("#6a7288"), "I": Color("#aeb6cc"), "o": Color("#ff8a3d"), "r": Color("#e8834a"), "R": Color("#ffd0a8"), "t": Color("#2f8f92"), "v": Color("#7a4fc0"), "m": Color("#8a3a58"), "g": Color("#ffcf5c"), "G": Color("#b87a24")}
	var img := Image.create_empty(rows[0].length() + 1, rows.size() + 1, false, Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in rows[y].length():
			if inks.has(rows[y][x]):
				img.set_pixel(x + 1, y + 1, SHADOW)
	for y in rows.size():
		for x in rows[y].length():
			if inks.has(rows[y][x]):
				img.set_pixel(x, y, inks[rows[y][x]])
	var t := ImageTexture.create_from_image(img)
	_cache[key] = t
	return t


## Alone radiale (makeGlow): bianco, da tingere con il modulate e disegnare in additivo.
static func glow(size: int) -> Texture2D:
	var key := "glow|%d" % size
	if _cache.has(key):
		return _cache[key]
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = size
	t.height = size
	_cache[key] = t
	return t


# ─── Font 3x5 (HUD e mondo) ─────────────────────────────────────────────

static func _font3_tex() -> Texture2D:
	if _font3 == null:
		_font3_chars = "".join(GLYPHS_3X5.keys())
		var img := Image.create_empty(_font3_chars.length() * 4, 5, false, Image.FORMAT_RGBA8)
		for i in _font3_chars.length():
			var bits: String = GLYPHS_3X5[_font3_chars[i]]
			for k in 15:
				if bits[k] == "1":
					img.set_pixel(i * 4 + k % 3, k / 3, Color.WHITE)
		_font3 = ImageTexture.create_from_image(img)
	return _font3


static func _norm(s: String) -> String:
	var u := s.to_upper()
	for a in ACCENTS:
		u = u.replace(a, ACCENTS[a])
	return u


static func text_width(s: String, scale := 1) -> int:
	return (s.length() * 4 - 1) * scale


## `align`: 0 sinistra, 1 centro, 2 destra (drawText di font.ts).
static func text(c: CanvasItem, s: String, x: float, y: float, color: Variant, scale := 1, align := 0) -> void:
	var tex := _font3_tex()
	s = _norm(s)
	var w := text_width(s, scale)
	var cx := roundi(x - w / 2.0 if align == 1 else (x - w if align == 2 else x))
	var cy := roundi(y)
	var colr := col(color)
	for i in s.length():
		var idx := _font3_chars.find(s[i])
		if idx >= 0:
			c.draw_texture_rect_region(tex, Rect2(cx, cy, 3 * scale, 5 * scale), Rect2(idx * 4, 0, 3, 5), colr)
		cx += 4 * scale


static func text_shadow(c: CanvasItem, s: String, x: float, y: float, color: Variant, scale := 1, align := 0) -> void:
	var a := col(color).a
	text(c, s, x + scale, y + scale, Color(SHADOW, a), scale, align)
	text(c, s, x, y, color, scale, align)


# ─── Font delle schermate (pixelGlyphs.ts, 10 righe, larghezza variabile) ───

static func _glyphs() -> Texture2D:
	if _glyph_tex == null:
		var g: Dictionary = index().glyphs
		var h: int = g.height
		var x := 0
		var keys: Array = g.map.keys()
		var total := 0
		for k in keys:
			total += (g.map[k][0] as String).length() + 1
		var img := Image.create_empty(total, h, false, Image.FORMAT_RGBA8)
		for k in keys:
			var rows: Array = g.map[k]
			var w: int = (rows[0] as String).length()
			for yy in h:
				for xx in w:
					if rows[yy][xx] == "#":
						img.set_pixel(x + xx, yy, Color.WHITE)
			_glyph_rects[k] = Rect2(x, 0, w, h)
			x += w + 1
		_glyph_tex = ImageTexture.create_from_image(img)
	return _glyph_tex


static func _glyph_rect(ch: String) -> Rect2:
	_glyphs()
	return _glyph_rects.get(ch, _glyph_rects.get("?", Rect2()))


## Larghezza di una riga nel font delle schermate (spazio = 3 pixel).
static func big_width(s: String) -> int:
	var w := 0
	for ch in s:
		w += 3 + 1 if ch == " " else int(_glyph_rect(ch).size.x) + 1
	return maxi(0, w - 1)


static func big_text(c: CanvasItem, s: String, x: float, y: float, color: Variant, scale := 1, align := 0, shadow := true) -> void:
	var tex := _glyphs()
	var w := big_width(s) * scale
	var cx := roundi(x - w / 2.0 if align == 1 else (x - w if align == 2 else x))
	var colr := col(color)
	for pass_ in ([[SHADOW, scale], [colr, 0]] if shadow else [[colr, 0]]):
		var px := cx
		for ch in s:
			if ch == " ":
				px += 4 * scale
				continue
			var r := _glyph_rect(ch)
			c.draw_texture_rect_region(tex, Rect2(px + pass_[1], roundi(y) + pass_[1], r.size.x * scale, r.size.y * scale), r, Color(pass_[0], colr.a))
			px += int(r.size.x + 1) * scale


## Va a capo entro `max_w` pixel; restituisce le righe.
static func wrap(s: String, max_w: int) -> PackedStringArray:
	var out := PackedStringArray()
	for para in s.split("\n"):
		var line := ""
		for word in para.split(" ", false):
			var trial := word if line == "" else line + " " + word
			if big_width(trial) > max_w and line != "":
				out.append(line)
				line = word
			else:
				line = trial
		out.append(line)
	return out


## Toglie il markup HTML dei testi tradotti.
static func plain(s: String) -> String:
	var re := RegEx.create_from_string("<br\\s*/?>")
	s = re.sub(s, "\n", true)
	re = RegEx.create_from_string("<[^>]+>")
	return re.sub(s, "", true).replace("&amp;", "&").replace("&nbsp;", " ")
