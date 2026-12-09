class_name Rng
extends RefCounted
## PRNG sfc32, porting esatto di src/engine/rng.ts.
## GDScript ha interi a 64 bit: lo stato resta in [0, 2^32) e ogni operazione è mascherata a 32 bit,
## così le sequenze coincidono bit per bit con la versione TypeScript.

const M32 := 0xFFFFFFFF
const SEED_ALPHABET := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const STREAM_NAMES: Array[String] = ["map", "loot", "spawn", "event", "combat"]

var _a: int
var _b: int
var _c: int
var _d: int


func _init(seed_value: int) -> void:
	_a = 0x9e3779b9
	_b = 0x243f6a88
	_c = seed_value & M32
	_d = 1
	for i in 15:
		next_u32()


## Equivalente di Math.imul ridotto a 32 bit senza segno: si moltiplica a pezzi da 16 bit per non uscire da 64 bit.
static func imul32(a: int, b: int) -> int:
	a &= M32
	b &= M32
	var lo := a * (b & 0xFFFF)
	var hi := ((a * (b >> 16)) & 0xFFFF) << 16
	return (lo + hi) & M32


## Rotazione a sinistra a 32 bit.
static func rotl32(x: int, r: int) -> int:
	x &= M32
	return ((x << r) | (x >> (32 - r))) & M32


## Hash di stringa a 32 bit (xmur3 ridotto), identico a hashString della versione TS.
static func hash_string(s: String) -> int:
	var h := (1779033703 ^ s.length()) & M32
	for i in s.length():
		h = imul32(h ^ s.unicode_at(i), 3432918353)
		h = rotl32(h, 13)
	h = imul32(h ^ (h >> 16), 2246822507)
	h = imul32(h ^ (h >> 13), 3266489909)
	return (h ^ (h >> 16)) & M32


func next_u32() -> int:
	var t := (_a + _b + _d) & M32
	_d = (_d + 1) & M32
	_a = _b ^ (_b >> 9)
	_b = (_c + (_c << 3)) & M32
	_c = rotl32(_c, 21)
	_c = (_c + t) & M32
	return t


## Stato interno, per il salvataggio della run. Valori senza segno in [0, 2^32).
func get_state() -> Array[int]:
	return [_a, _b, _c, _d]


## Accetta anche lo stato con segno salvato dalla versione browser.
func set_state(s: Array) -> void:
	_a = int(s[0]) & M32
	_b = int(s[1]) & M32
	_c = int(s[2]) & M32
	_d = int(s[3]) & M32


## Float in [0, 1).
func next() -> float:
	return next_u32() / 4294967296.0


## Intero in [0, n).
func int_below(n: int) -> int:
	return int(floor(next() * n))


func range_f(lo: float, hi: float) -> float:
	return lo + next() * (hi - lo)


func chance(p: float) -> bool:
	return next() < p


func pick(arr: Array) -> Variant:
	return arr[int_below(arr.size())]


## Stream indipendenti derivati dallo stesso seed (map, loot, spawn, event, combat).
static func make_streams(seed_text: String) -> Dictionary:
	var out := {}
	for name in STREAM_NAMES:
		out[name] = Rng.new(hash_string("%s::%s" % [seed_text, name]))
	return out


## Seed leggibile e condivisibile (8 caratteri senza simboli ambigui). Non usare nella simulazione.
static func random_seed() -> String:
	var crypto := Crypto.new()
	var bytes := crypto.generate_random_bytes(8)
	var out := ""
	for i in 8:
		out += SEED_ALPHABET[bytes[i] % SEED_ALPHABET.length()]
	return out
