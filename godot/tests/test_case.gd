class_name TestCase
extends RefCounted
## Base dei test: ogni metodo che inizia con `test_` è un test. Le asserzioni registrano gli errori
## senza interrompere, così un test riporta tutte le differenze in una volta.

## L'albero della scena del runner (per i test che aggiungono nodi: Engine.get_main_loop() è ancora null).
static var tree: SceneTree

var failures: Array[String] = []


func check(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)


func check_eq(actual: Variant, expected: Variant, msg: String = "") -> void:
	if typeof(actual) != typeof(expected) or actual != expected:
		failures.append("%s: atteso %s, ottenuto %s" % [msg, var_to_str(expected), var_to_str(actual)])


## Legge un file JSON dei vettori di confronto (generati da `npm run golden`).
func golden(name: String) -> Variant:
	var path := "res://tests/golden/%s" % name
	var text := FileAccess.get_file_as_string(path)
	if text.is_empty():
		failures.append("file mancante: %s (esegui npm run golden)" % path)
		return null
	return JSON.parse_string(text)


## Bit IEEE 754 di un double in esadecimale little-endian, come `f64()` di src/tools/golden.ts.
static func f64(v: float) -> String:
	var b := PackedByteArray()
	b.resize(8)
	b.encode_double(0, v)
	return b.hex_encode()


## Prima differenza tra due valori come percorso (vuoto se uguali): numeri confrontati per valore
## (il JSON li dà tutti float), dizionari senza badare all'ordine delle chiavi.
static func diff(a: Variant, b: Variant, path := "") -> String:
	var na := a is int or a is float
	var nb := b is int or b is float
	if na and nb:
		return "" if is_equal_approx(float(a), float(b)) else "%s: %s ≠ %s" % [path, a, b]
	if (a is Array) and (b is Array):
		if a.size() != b.size():
			return "%s: lunghezza %d ≠ %d" % [path, a.size(), b.size()]
		for i in a.size():
			var d := diff(a[i], b[i], "%s[%d]" % [path, i])
			if d != "":
				return d
		return ""
	if (a is Dictionary) and (b is Dictionary):
		for k in a:
			if not b.has(k):
				return "%s.%s: chiave in più" % [path, k]
		for k in b:
			if not a.has(k):
				return "%s.%s: chiave mancante" % [path, k]
			var d := diff(a[k], b[k], "%s.%s" % [path, k])
			if d != "":
				return d
		return ""
	if typeof(a) != typeof(b) or a != b:
		return "%s: %s ≠ %s" % [path, var_to_str(a), var_to_str(b)]
	return ""


func check_same(actual: Variant, expected: Variant, msg: String) -> void:
	var d := diff(actual, expected)
	if d != "":
		failures.append("%s %s" % [msg, d])
