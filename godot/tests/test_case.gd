class_name TestCase
extends RefCounted
## Base dei test: ogni metodo che inizia con `test_` è un test. Le asserzioni registrano gli errori
## senza interrompere, così un test riporta tutte le differenze in una volta.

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
