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
	"boon": ["..###..", ".#####.", "#######", "#######", "#######", ".#####.", "..###.."],
	"notes": ["...##..", "...#.#.", "...#...", "...#...", ".###...", "####...", ".##...."],
	"heal": [".##.##.", "#######", "#######", "#######", ".#####.", "..###..", "...#..."],
	"shop": [".#####.", "#.....#", "#.###.#", "#.#...#", "#.###.#", "#...#.#", ".#####."],
	"fountain": ["...#...", "..###..", "..###..", ".#####.", ".#####.", "#######", ".#####."],
	"boss": [".#####.", "#######", "##.#.##", "#######", ".#####.", ".#.#.#.", "......."],
	"reroll": ["..###..", ".#...#.", "#.....#", "#..#..#", "....###", ".#...#.", "..###.."],
	"note": [".##", ".#.", ".#.", "##.", "##."],
	"score": ["#######", "#.....#", "#.###.#", "#.....#", "#.###.#", "#.....#", "#######"],
	"event": [".#####.", "##...##", ".....##", "...###.", "...#...", ".......", "...#..."],
	"flame": [".#.", "##.", "###", ".#."],
	"dash": ["..#..", "...#.", "#####", "...#.", "..#.."],
	"breath": ["###..", "...#.", "####.", ".....", "##.#."],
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
static func sprite(id: String, tint: Variant = null) -> Texture2D:
	var r: Array = index().sprites.get(id, index().sprites.corifea)
	return _region("sprites", Rect2i(r[0], r[1], r[2], r[3]), tint)


static func has_sprite(id: String) -> bool:
	return index().sprites.has(id)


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


## Icona 16x16 di un oggetto (itemIcons.ts): kind relic|boon|partitura, oppure categoria con `cat:<nome>:<timbro>`.
static func item(key: String) -> Texture2D:
	var it: Dictionary = index().items
	var i: int = it.keys.get(key, it.keys.get("cat:reliquia:", 0))
	var s: int = it.size
	return _region("items", Rect2i((i % int(it.cols)) * s, (i / int(it.cols)) * s, s, s))


static func item_icon(kind: String, id: Variant) -> Texture2D:
	return item("%s:%s" % [kind, id])


static func category_icon(cat: String, timbro: Variant = null) -> Texture2D:
	return item("cat:%s:%s" % [cat, timbro if timbro != null and cat == "dono" else ""])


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
