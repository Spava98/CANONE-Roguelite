class_name World
extends RefCounted
## Stato completo della simulazione: la run (mappa, inventario, Note) e la stanza in corso (src/game/sim/world.ts).
## Non conosce rendering né audio: emette eventi (`events`) che la presentazione consuma.
## I record semplici (pickup, porte, piedistalli, zone…) sono Dictionary con le chiavi della versione TS.

## Campi del giocatore che passano da una stanza all'altra: chiave del salvataggio (come in TS) → campo GDScript.
const PLAYER_KEEP := {
	"hp": "hp", "maxHp": "max_hp", "fiato": "fiato", "nextMult": "next_mult", "nextBurst": "next_burst",
	"aimX": "aim_x", "aimY": "aim_y", "face": "face", "stillTicks": "still_ticks", "moveIdle": "move_idle",
	"focusId": "focus_id", "focusStreak": "focus_streak",
}

var seed_text: String
## "run", "sandbox" o "hub".
var mode: String
var rng: Dictionary
var map: Dictionary
var biome_index := 0
## Tick che mancano alla fine della discesa (`descending`): poi si è nel bioma dopo, o nella run dal Sagrato.
var biome_timer := 0
## Il passaggio aperto nella stanza del boss sconfitto: {x, y, to (bioma), t (tick da quando si apre)}; null se non c'è.
## Non si passa da soli: si scende con Interagisci, quando si vuole (docs/plan/passaggi.md).
var passage: Variant = null
## Chi manca ancora nel Sagrato e si può incontrare in questa run (vuoto: nessun incontro, la run è quella di sempre).
var meet: Array = []
## I personaggi che il profilo non ha ancora (sim/feats.gd); vuoto, la run è quella di sempre.
var secrets: Array = []
## I frammenti che il profilo non ha ancora letto (meta/pages.gd).
var pages: Array = []
## Le stanze nascoste, {missing, found} (sim/hidden.gd); vuoto = nessuna.
var hidden_ids := {}
## La prova nella stanza dove sei, null se non c'è.
var hidden: Variant = null
## Il trentatreesimo nome sta cantando.
var name_voice := false
## Nastro della festa: tick dei tuoi colpi da ripetere due volte, Voci del bis in scena, tick del tuo ultimo colpo.
var encores: Array[int] = []
var encore_voices: Array = []
var last_blow := -1
## La nota d'oro della Prima Voce (sim/gold_note.gd): {foe, t, life} o {}; `gold_answer` = colpita, le Voci rispondono.
var gold := {}
var gold_answer := false
## Il bioma in cui hai dato vita al Coro dei muti (-1: mai).
var muti_biome := -1
## Nel Sagrato, chi c'è (l'Eco sempre). null: tutti.
var here: Variant = null
## La Custode accanto al passaggio, battuto un boss della Navata: {x, y, said (tick in cui ha parlato, -1 mai)} o null.
var custode: Variant = null
## L'incontro di questa stanza (sim/meeting.gd), null nelle altre.
var meeting: Variant = null
## Un danno non può uccidere: ti lascia almeno 1 di vita (i rintocchi della Campanara).
var mercy := false
## Distanza minima dal passaggio e distanza a cui le si parla: insieme superano PASSAGE_REACH, i due tasti non si confondono.
const CUSTODE_AWAY := 62.0
const CUSTODE_REACH := 24.0
## Attesa dopo la morte del boss, durata dell'apertura e della discesa.
const PASSAGE_WAIT := 80
const PASSAGE_OPEN := 60
const DESCEND_TICKS := 78
## Il tuffo, in frazioni della discesa: fin qui si porta sul bordo, poi si raccoglie, salta, e a DIVE_IN entra.
const DIVE_STEP := 0.15
const DIVE_LEAP := 0.28
const DIVE_IN := 0.62
## Il tuffo in corso: {from, edge, to}, i piedi alla partenza, sul bordo e nel punto d'entrata. Vuoto se non si scende.
var dive := {}
const PASSAGE_REACH := 26.0
var tick := 0
var hitstop := 0
## "room", "event", "victory", "dead".
var phase := "room"
var over_ticks := 0
var stress := false
var victory_timer := 0

var player := Player.new()
var enemies: Array = []
var projectiles: Array = []
var spawns: Array = []
var pickups: Array = []
var hazards: Array = []
var waves: Array = []
var delayed: Array = []
var obstacles: Array = []
## La stanza ha oggetti di scena di Godot (rooms_gd.json): da qui la run non è più confrontabile con TS.
var gd_room := false
var organs: Array = []
var silences: Array = []
## Il Rilegatore ha cucito le Voci: tacciono fino a questo tick.
var sewn_until := 0
var chimes: Array = []
var tolls: Array = []
var pits: Array = []
var countdown := 0
var countdown_max := 0
var delayed_tolls: Array = []
var _layout_crumble := 0
var _layout_countdown := 0
var pools: Array = []
var currents: Array = []
var doors: Array = []
var pedestals: Array = []
var fountain: Variant = null
var reward_pos := {"x": SimConst.CENTER_X, "y": SimConst.CENTER_Y}
var layout_version := 0
var flooded := false

var voices: Array = []
var rec := Recorder.new()
var weapon: Dictionary
var bells: Array = []
var zones: Array = []
var freeze := 0
var events: Array = []

var node: Dictionary
var path: Array = []
var room_rng: Rng
var loot_rng: Rng
var room_waves: Array = []
var room_wave_idx := 0
var room_wave_timer := 0
var cleared := true
var wave_every := 0
var wave_timer := 0
var rerolls := 0

var relics: Array = []
## Timbri di cui hai preso la Forma (3 oggetti dello stesso Timbro), nell'ordine in cui sono arrivate.
var forms: Array = []
var notes := 0
var sources: Array = []
var flags := {}
var stats: Dictionary
var dash_strike: Variant = null
var base_voices := 0
var partitura: Variant = null
## Chiavi di violino: aprono le porte della Bottega (MapGen.LOCKED). Restano fra un bioma e l'altro.
const START_KEYS := 1
## Probabilità che un combattimento finito ne lasci una (il mini-boss la lascia sempre).
const KEY_DROP := 0.15
const KEY_PRICE := 30
const KEY_STOCK := 2
## Durata dell'apertura di una serratura: fino alla fine la porta blocca ancora il passaggio (la vista la segue).
const UNLOCK_TICKS := 60
var keys := START_KEYS
## Porta chiusa contro cui si sta spingendo senza chiave: indice e tick che restano (scossa della porta, avviso).
var locked_door := -1
var locked_t := 0
var buffs: Array = []
var extra_voices := 0
var max_hp_bonus := 0.0
var event: Variant = null
var altar: Variant = null
var fight_reward: Variant = null
var crack: Variant = null
## Confini dell'arena della stanza (in una 1×1 sono quelli di SimConst) e il suo centro.
var ax0 := SimConst.ARENA_X0
var ay0 := SimConst.ARENA_Y0
## Il coro del Silenzio occupa la parte alta della stanza: si cammina solo sotto Silenzio.TOP.
var choir := false
var ax1 := SimConst.ARENA_X1
var ay1 := SimConst.ARENA_Y1
var cx := SimConst.CENTER_X
var cy := SimConst.CENTER_Y
var boss: Enemy = null

var next_id := 1
var kills := 0
var room_kills := 0
var room_chords := 0
var timbri := 0
var chords := 0
var rooms_cleared := 0
var character := "corifea"
var meta: Dictionary = MetaConfig.all_unlocked()
var char_def: Dictionary
var arrangement := ""
var base_mods: Array = []
var base_flags: Array = []
var voices_aim := false
var seen_enemies := {}
var seen_events := {}
var bosses_killed: Array = []
var minibosses_killed: Array = []
var last_damage_by: Variant = null
var offer_log: PackedStringArray = []
var heat := {}
var heat_level := 0
var rules: Dictionary = Rules.base()
var chosen_heat_level := 0
var _start_rules: Dictionary = Rules.base()
var loop := 0
var first_win_ticks: Variant = null
var true_final := false
var true_ending := false
var _final_timer := 0
var checkpoint: Variant = null
## Definizioni nemico con le regole della run applicate (EnemySys._ruled_def), da svuotare se cambiano le regole.
var ruled_cache := {}

var over: bool:
	get: return phase == "dead"
## Stanze di un bioma in fila: l'inizio, le scelte, l'Anticamera e il boss.
var total_rooms: int:
	get: return int(map.n) + 3
var biome: Dictionary:
	get: return GameData.BIOMES[biome_index]
## Profondità globale: lo strato nel bioma più un salto per ogni bioma superato. Guida difficoltà e rarità.
var depth: int:
	get: return int(node.layer) + biome_index * GameData.DEPTH_PER_BIOME + loop * Rules.LOOP_DEPTH
## Stanza in stallo: 20 secondi dopo l'ultima ondata. I nemici smettono di fuggire e i tuoi colpi fanno sempre danno.
var room_tired: bool:
	get: return mode == "run" and not cleared and not room_waves.is_empty() and room_wave_idx >= room_waves.size() and room_wave_timer > 1200
var _map_seed: String:
	get: return "%s:%d" % [seed_text, loop] if loop > 0 else seed_text


## opts: voices, mode, weapon, biome, character, unlocks, arrangement, heat, rules, trueFinal (come WorldOptions), meet, secrets, pages, hidden, here.
func _init(seed_value: String, opts: Dictionary = {}) -> void:
	seed_text = seed_value
	mode = opts.get("mode", "run")
	var weapon_id: String = opts.get("weapon", "diapason")
	var arr = opts.get("arrangement")
	weapon = GameData.arranged_weapon(weapon_id, arr)
	var arr_def = GameData.ARRANGEMENT_BY_ID.get(arr) if arr != null else null
	arrangement = arr if arr_def != null and arr_def.weapon == weapon_id else "%s_base" % weapon_id
	rng = Rng.make_streams(seed_value)
	character = opts.get("character", "corifea")
	if opts.has("unlocks"):
		meta = MetaConfig.from_unlocks(opts.unlocks)
	char_def = GameData.CHARACTER_BY_ID.get(character, GameData.CHARACTER_BY_ID.corifea)
	base_mods = meta.mods.duplicate()
	base_mods.append_array(char_def.get("mods", []))
	base_flags = GameData.ARRANGEMENT_BY_ID.get(arrangement, {}).get("flags", []).duplicate()
	base_flags.append_array(char_def.get("flags", []))
	voices_aim = bool(char_def.get("voicesAim", false))
	heat = Rules.clamp_heat(opts.get("heat", {}))
	heat_level = Rules.heat_level(heat)
	chosen_heat_level = heat_level
	_start_rules = opts.get("rules", Rules.base())
	true_final = bool(opts.get("trueFinal", false))
	meet = opts.get("meet", []).duplicate()
	secrets = opts.get("secrets", []).duplicate() if mode == "run" else []
	pages = opts.get("pages", []).duplicate() if mode == "run" else []
	hidden_ids = opts.get("hidden", {}).duplicate(true) if mode == "run" else {}
	here = opts.get("here")
	rules = Rules.sanitize(Rules.apply_heat(_start_rules, heat))
	biome_index = clampi(int(opts.get("biome", 0)), 0, GameData.BIOMES.size() - 1)
	map = MapGen.generate(seed_value, GameData.BIOMES[biome_index], meet if mode == "run" else [], Feats.wanted_events(secrets), pages, Hidden.for_map(GameData.BIOMES[biome_index].id, hidden_ids))
	base_voices = int(opts.get("voices", char_def.voices)) + int(rules.extraVoices)
	stats = Stats.compute([], base_voices)
	player.max_hp = stats.maxHp
	player.hp = stats.maxHp
	set_voice_count(int(stats.voices))
	if not base_mods.is_empty() or not base_flags.is_empty() or rules.maxHp != 1:
		Inventory.rebuild_sources(self)
		player.hp = player.max_hp
	notes += int(meta.startNotes + rules.startNotes)
	node = map.nodes[0]
	room_rng = Rng.new(int(node.seed))
	loot_rng = Rng.new((int(node.seed) ^ 0x5bd1e995) & 0xffffffff)
	if mode == "run":
		# L'Organista parte con una reliquia comune dell'Organo e una Partitura (da uno stream proprio: non sposta il bottino).
		if char_def.get("startTimbro"):
			var first = Inventory.pick_relic(self, Rng.new(Rng.hash_string("%s::personaggio" % seed_value)), [], "common", char_def.startTimbro)
			if first != null:
				add_relic(first)
		if char_def.get("startPartitura"):
			set_partitura(RunEvents.pick_partitura(self))
		node = {}
		enter_node(map.nodes[0])
	elif mode == "hub":
		# Il Sagrato: niente nemici, i personaggi sono ostacoli con cui parlare.
		_apply_layout("sagrato", false)
		# La sala rifatta (hub_gd.json) è più grande di una schermata; l'acqua bassa si attraversa.
		var gd: Dictionary = GameData.HUB_GD
		ax0 = gd.ROOM[0]
		ay0 = gd.ROOM[1]
		ax1 = gd.ROOM[2]
		ay1 = gd.ROOM[3]
		cx = (ax0 + ax1) / 2
		cy = (ay0 + ay1) / 2
		pools = []
		obstacles = []
		for col in gd.COLUMNS:
			obstacles.append({"x": float(col[0]), "y": float(col[1]), "r": float(col[2]), "column": true})
		stats.speed *= gd.SPEED
		for n in GameData.HUB.HUB_NPCS:
			if is_here(n.id):
				obstacles.append({"x": float(n.x), "y": float(n.y), "r": 6.0, "npc": n.id})
		# I contrabbassi di prova: bersagli veri per lo Strumento, ma fermi, innocui e indistruttibili. Li porta il Liutaio.
		for d in (gd.DUMMIES if is_here("liutaio") else []):
			enemies.append(EnemySys.create(self, gd.DUMMY, float(d[0]), float(d[1])))
		cleared = true
		player.x = GameData.HUB.HUB_SPAWN.x
		player.px = player.x
		player.y = GameData.HUB.HUB_SPAWN.y
		player.py = player.y
	else:
		_apply_layout("navata", false)
		player.x = SimConst.CENTER_X
		player.px = player.x
		player.y = SimConst.CENTER_Y + 12
		player.py = player.y


## Zona di silenzio attiva in questo momento (le intermittenti si accendono e spengono a battiti).
func silence_on(s: Dictionary) -> bool:
	if tick < s.from or tick >= s.until:
		return false
	if not s.period:
		return true
	var beat := tick / T.beat_ticks + int(s.offset)
	return (beat / int(s.period)) % 2 == 0


## Il punto è nel silenzio: zone della stanza, dei boss o aure dei nemici.
func is_silenced(x: float, y: float) -> bool:
	for s in silences:
		if silence_on(s) and MathX.hypot(x - s.x, y - s.y) < s.r:
			return true
	for e in enemies:
		var a = e.def.get("silenceAura")
		if a and not e.dead and MathX.hypot(x - e.x, y - e.y) < a:
			return true
	return false


## Tutte le Voci sono rubate o zittite.
func all_voices_silent() -> bool:
	for v in voices:
		if not (v.stolen_by or v.muted):
			return false
	return true


## Esito della run per il profilo.
func run_result(outcome: String) -> Dictionary:
	# Nell'endless il Silenzio è già stato battuto: la run conta come vittoria, comunque finisca.
	var won := outcome == "victory" or loop > 0
	var bi := GameData.BIOMES.size() - 1 if loop > 0 else biome_index
	var biome_ids := []
	for b in GameData.BIOMES.slice(0, bi + 1):
		biome_ids.append(b.id)
	return {
		"seed": seed_text, "weapon": weapon.id, "character": character, "outcome": "victory" if won else outcome,
		"biomeIndex": bi, "biomeIds": biome_ids, "roomsCleared": rooms_cleared,
		"ticks": first_win_ticks if won and first_win_ticks != null else tick, "kills": kills, "loops": loop,
		"bosses": bosses_killed.duplicate(), "minibosses": minibosses_killed.duplicate(),
		"killedBy": last_damage_by if outcome == "dead" else null,
		"enemies": seen_enemies.keys(), "relics": relics.duplicate(), "forms": forms.duplicate(), "events": seen_events.keys(),
		"heat": chosen_heat_level, "trueEnding": true_ending,
	}


## Da capo: dopo il Silenzio la run ricomincia dalla Navata con la stessa build, più in profondità.
func start_loop() -> void:
	if phase != "victory":
		return
	loop += 1
	heat = Rules.clamp_heat(Rules.random_heat(Rng.new(Rng.hash_string("%s::giro%d" % [seed_text, loop])), Rules.LOOP_HEAT, heat))
	heat_level = Rules.heat_level(heat)
	rules = Rules.sanitize(Rules.apply_heat(_start_rules, heat))
	ruled_cache = {}
	Inventory.rebuild_sources(self)
	phase = "room"
	over_ticks = 0
	victory_timer = 0
	boss = null
	biome_index = 0
	map = MapGen.generate(_map_seed, biome)
	offer_log.append("loop:%d" % loop)
	Combat.heal_player(self, MathX.jround(player.max_hp * 0.5), true)
	enter_node(map.nodes[0])
	emit({"type": "biome", "biome": biome.id})


## Passa al bioma successivo: nuova mappa (dal seed), stessa build.
func advance_biome() -> void:
	if biome_index >= GameData.BIOMES.size() - 1:
		return
	var from: String = biome.id
	biome_index += 1
	# Nel «Da capo» non si incontra nessuno.
	map = MapGen.generate(_map_seed, biome, meet if loop == 0 else [], Feats.wanted_events(secrets) if loop == 0 else [], pages if loop == 0 else [], Hidden.for_map(biome.id, hidden_ids) if loop == 0 else {})
	Trophies.set_feast(self)
	offer_log.append("biome:%s" % biome.id)
	# Un respiro tra un bioma e l'altro.
	Combat.heal_player(self, MathX.jround(player.max_hp * 0.4), true)
	enter_node(map.nodes[0])
	emit({"type": "biome", "biome": biome.id, "from": from})


var descending: bool:
	get: return biome_timer > 0


## Il passaggio si può usare: aperto del tutto, e non ci si sta già scendendo.
func passage_ready() -> bool:
	return passage != null and passage.t >= PASSAGE_OPEN and not descending


func near_passage() -> bool:
	return passage_ready() and MathX.hypot(player.x - passage.x, player.y - passage.y) < PASSAGE_REACH


func _update_passage() -> void:
	if passage == null or passage.t >= PASSAGE_OPEN:
		return
	passage.t += 1
	if passage.t == 0:
		emit({"type": "passage", "x": passage.x, "y": passage.y, "to": passage.to})
		# Da qui si può restare quanto si vuole: chi esce dal gioco ritrova il boss già sconfitto.
		if mode == "run":
			_save_room_state()
			checkpoint = _make_checkpoint(node, null)


## Da dove salta e dove entra. Sempre un po' di lato, così il tuffo si vede di profilo; il bordo resta fuori dal buco
## (o dalla pozza sotto la vetrata, nel Sagrato).
func _plan_dive() -> Dictionary:
	var p := player
	var hub := mode == "hub"
	var to := Vector2(GameData.HUB_GD.DIVE[0], GameData.HUB_GD.DIVE[1]) if hub else Vector2(passage.x, passage.y)
	var dx := p.x - to.x
	var side := signf(dx) if absf(dx) > 2 else (-1.0 if p.face >= 0 else 1.0)
	var edge := Vector2(to.x + side * 26, to.y + 14) if hub else to + Vector2(side * 39, 18.0 if p.y >= to.y else -16.0)
	return {"from": Vector2(p.x, p.y), "edge": edge, "to": to}


## Verso del tuffo: 1 a destra, -1 a sinistra.
func dive_dir() -> int:
	return 1 if dive.is_empty() or dive.to.x >= dive.edge.x else -1


## Il tuffo: due passi fino al bordo, fermo mentre si raccoglie, poi il volo fino al centro del passaggio. L'arco e la
## rotazione sono solo grafica (Passages.draw_dive).
func _pull_into_passage() -> void:
	var p := player
	if dive.is_empty():
		dive = _plan_dive()
	var k := descent_k()
	var at: Vector2 = dive.from.lerp(dive.edge, clampf(k / DIVE_STEP, 0, 1))
	if k > DIVE_LEAP:
		at = dive.edge.lerp(dive.to, clampf((k - DIVE_LEAP) / (DIVE_IN - DIVE_LEAP), 0, 1))
	p.x = at.x
	p.y = at.y
	# La velocità serve solo al passo disegnato; la posizione la decide il tuffo.
	var walk: Vector2 = (dive.edge - dive.from).normalized() * 60 if k < DIVE_STEP else Vector2.ZERO
	p.vx = walk.x
	p.vy = walk.y
	if biome_timer == DESCEND_TICKS - ceili(DESCEND_TICKS * DIVE_IN):
		emit({"type": "dive", "x": dive.to.x, "y": dive.to.y, "to": GameData.BIOMES[0].id if mode == "hub" else passage.to})
	p.invuln = 2


## Quanto si è scesi, 0–1 (per la vista).
func descent_k() -> float:
	return 1.0 - float(biome_timer) / DESCEND_TICKS if descending else 0.0


func emit(e: Dictionary) -> void:
	events.append(e)


## Le Voci delle statistiche, più quelle di passaggio (Coro di rinforzo, il trentatreesimo nome).
func apply_voices() -> void:
	set_voice_count(int(stats.voices) + extra_voices + (1 if name_voice else 0))


func set_voice_count(n: int) -> void:
	var count := clampi(n, 0, SimConst.MAX_VOICES)
	while voices.size() < count:
		voices.append(Voice.new(voices.size()))
	voices.resize(count)


## Ricalcola le statistiche (dopo un cambio di inventario o del pannello di tuning).
func refresh_stats() -> void:
	stats = Stats.compute(sources, base_voices, timbri)
	stats.maxHp = maxf(10, MathX.jround((stats.maxHp + max_hp_bonus) * rules.maxHp))
	var p := player
	var delta: float = stats.maxHp - p.max_hp
	p.max_hp = stats.maxHp
	if delta > 0:
		p.hp += delta
	p.hp = minf(p.hp, p.max_hp)
	apply_voices()


## Distanza a cui un attivo lasciato a terra torna raccoglibile.
const DROP_REARM := 18.0


func has_buff(kind: String) -> bool:
	for b in buffs:
		if b.kind == kind:
			return true
	return false


## Prende la Partitura `id`. Quella che avevi resta a terra (in `x`, `y`, o ai piedi dell'eroe) e si può
## riprendere: `held` finché l'eroe non si allontana, così non la si raccoglie subito di nuovo.
func set_partitura(id: String, x: float = NAN, y: float = NAN) -> void:
	var old = partitura
	partitura = id
	if old != null and old != id:
		pickups.append({"kind": "score", "x": player.x if is_nan(x) else x, "y": player.y if is_nan(y) else y, "vx": 0.0, "vy": 0.0,
			"value": 0, "relic": old, "timbro": null, "t": 0, "dead": false, "dropped": true, "held": true})
	emit({"type": "pickup", "x": player.x, "y": player.y, "kind": "score", "relic": id, "value": 0})


## Usa la Partitura se il Fiato basta.
func use_partitura() -> void:
	var id = partitura
	if id == null or phase != "room":
		return
	var def: Dictionary = GameData.PARTITURA_BY_ID[id]
	var cost: float = def.cost * stats.partituraCost
	var p := player
	if p.fiato < cost:
		emit({"type": "denied", "x": p.x, "y": p.y - 10})
		return
	p.fiato -= cost
	if flags.has("fiatoRefund"):
		p.fiato = minf(100, p.fiato + cost * 0.3)
	if def.get("effects"):
		Bus.run_effects(self, def.effects, Bus.ctx(p.x, p.y, null, -1, 0), 1)
	if def.get("invulnBeats"):
		p.invuln = maxi(p.invuln, int(def.invulnBeats * T.beat_ticks))
	if def.get("buff"):
		var kind: String = def.buff.kind
		buffs = buffs.filter(func(b): return b.kind != kind)
		buffs.append({"kind": kind, "t": int(def.buff.beats * T.beat_ticks)})
		if kind == "voice":
			extra_voices = 1
			apply_voices()
	emit({"type": "partitura", "id": id, "x": p.x, "y": p.y})


func _update_buffs() -> void:
	if buffs.is_empty():
		return
	var ended := []
	var kept := []
	for b in buffs:
		b.t -= 1
		if b.t > 0:
			kept.append(b)
		else:
			ended.append(b.kind)
	buffs = kept
	if ended.has("voice"):
		extra_voices = 0
		apply_voices()


func step(inp: InputFrame) -> void:
	var p := player
	if phase == "event":
		if inp.choose >= 0:
			_make_event_choice(inp.choose)
		_snap_interp()
		return
	# I buffer si riempiono anche durante l'hitstop: nessun input va perso.
	if inp.attack_pressed:
		p.buf_attack = T.buffer_ticks
	if inp.dash_pressed:
		p.buf_dash = T.buffer_ticks
	if inp.special_pressed:
		p.buf_special = T.buffer_ticks

	if phase == "dead" or phase == "victory":
		over_ticks += 1
		_snap_interp()
		return
	if hitstop > 0:
		hitstop -= 1
		_snap_interp()
		return

	# Chi scende non comanda più l'eroe: lo porta il passaggio.
	if descending:
		inp = InputFrame.new()
	tick += 1
	var half := T.beat_ticks >> 1
	var beat_phase := tick % T.beat_ticks
	if beat_phase == 0:
		emit({"type": "beat", "n": tick / T.beat_ticks, "half": false})
		if not cleared or mode == "sandbox":
			Bus.fire(self, "beat", Bus.ctx(p.x, p.y, null, -1, 0))
	elif beat_phase == half:
		emit({"type": "beat", "n": tick / T.beat_ticks, "half": true})

	if not bells.is_empty():
		Campane.update_bells(self)
	if inp.partitura_pressed:
		use_partitura()
	_update_buffs()
	PlayerSys.update(self, inp)
	if descending:
		_pull_into_passage()
	rec.write(tick, p)
	EchoSys.update_voices(self)
	# Il silenzio: per qualche tick i nemici, i loro colpi e l'ambiente restano immobili.
	var frozen := freeze > 0
	if frozen:
		freeze -= 1
		if boss != null and boss.boss != null and boss.boss.tongue != null:
			Campanone.count_hits(self, boss.boss)
	if not frozen:
		EnemySys.update_all(self)
	if tick % 20 == 0:
		_soak_in_pools()
	StatusSys.tick_all(self)
	if not frozen:
		_update_projectiles()
		EnvSys.update_hazards(self)
		EnvSys.update_waves(self)
	EnvSys.update_delayed(self)
	EnvSys.update_organs(self)
	EnvSys.update_chimes(self)
	Meeting.update(self)
	Hidden.update(self)
	GoldNote.update(self)
	EnvSys.update_pits(self)
	_update_countdown()
	if not delayed_tolls.is_empty() and delayed_tolls[0] <= tick:
		delayed_tolls.pop_front()
		EnvSys.add_toll(self, SimConst.CENTER_X, SimConst.CENTER_Y, EnvSys.toll_damage(self))
	_update_zones()
	if flags.has("poolHeal") and tick % 60 == 0 and _in_pool(p.x, p.y):
		Combat.heal_player(self, 1)
	_update_spawns()
	if inp.interact_pressed:
		_interact()
	_update_pickups()
	if mode == "hub":
		for e in enemies:
			e.hp = e.max_hp
	_cleanup()
	if mode == "run":
		_update_room()
		if not descending:
			_check_doors()
	_update_passage()
	if biome_timer > 0:
		biome_timer -= 1
		if biome_timer == 0:
			dive = {}
		if biome_timer == 0 and phase == "room":
			if mode == "hub":
				emit({"type": "hubPortal"})
			else:
				advance_biome()
	if _final_timer > 0:
		_final_timer -= 1
		if _final_timer == 0 and phase == "room":
			# Il Silenzio tace, e da dentro il silenzio risponde la prima nota.
			cleared = false
			offer_log.append("prima_voce")
			_spawn_boss("prima_voce")
			# Un respiro fra i due scontri: la voce che risponde ti ridà fiato.
			Combat.heal_player(self, player.max_hp * float(GameData.BOSSES.prima_voce.breath), true)
			if boss != null:
				emit({"type": "bossPhase", "phase": 0, "x": boss.x, "y": boss.y, "banner": "banner.primavoce"})
	if victory_timer > 0:
		victory_timer -= 1
		if victory_timer == 0 and phase == "room":
			if first_win_ticks == null:
				first_win_ticks = tick
			phase = "victory"
			emit({"type": "victory"})


## Durante hitstop, scelte e fine run l'interpolazione deve restare ferma.
func _snap_interp() -> void:
	player.px = player.x
	player.py = player.y
	for e in enemies:
		e.px = e.x
		e.py = e.y
	for pr in projectiles:
		pr.px = pr.x
		pr.py = pr.y
	for v in voices:
		v.px = v.x
		v.py = v.y


# ─── Stanze ─────────────────────────────────────────────────────────────

func _apply_layout(template: String, mirror: bool, gd := false) -> void:
	ax0 = SimConst.ARENA_X0
	ay0 = SimConst.ARENA_Y0
	ax1 = SimConst.ARENA_X1
	ay1 = SimConst.ARENA_Y1
	cx = SimConst.CENTER_X
	cy = SimConst.CENTER_Y
	_apply_layout_from(Layout.build(template, mirror, gd))


func _apply_layout_from(l: Dictionary) -> void:
	gd_room = l.gd
	choir = false
	obstacles = l.obstacles
	organs = l.organs
	silences = l.silences
	sewn_until = 0
	chimes = l.chimes
	tolls = []
	pits = []
	delayed_tolls = []
	EnvSys.prime_chimes(self)
	_layout_crumble = int(l.crumble)
	_layout_countdown = int(l.countdown)
	EnvSys.prime_organs(self)
	pools = l.pools
	currents = l.currents
	wave_every = int(l.waveEvery)
	wave_timer = int(MathX.jround(l.waveEvery * 0.6))
	reward_pos = _free_spot(l.reward.x, l.reward.y)
	flooded = false
	layout_version += 1


## Layout di una stanza della mappa: confini dell'arena (le stanze grandi sono più larghe o più alte), template
## cuciti e porte libere da colonne e arredi.
func _apply_room_layout(n: Dictionary) -> void:
	var a := MapGen.arena(n)
	ax0 = a.position.x
	ay0 = a.position.y
	ax1 = a.end.x
	ay1 = a.end.y
	cx = (ax0 + ax1) / 2
	cy = (ay0 + ay1) / 2
	_apply_layout_from(Layout.build_room(n, n.kind != "start"))
	Hidden.add_master(self, n)


## Il punto libero più vicino a (x, y), fuori dalle colonne.
func _free_spot(x: float, y: float, gap := 12.0) -> Dictionary:
	var r := 0
	while r < 120:
		for k in 8:
			var a := (k / 8.0) * PI * 2
			var px := x + cos(a) * r
			var py := y + sin(a) * r
			if not obstacles.any(func(o): return MathX.hypot(px - o.x, py - o.y) < o.r + gap):
				return {"x": px, "y": py}
			if r == 0:
				break
		r += 8
	return {"x": x, "y": y}


## Fotografia della run adesso, prima di entrare in `n` (da `via`). Formato v2: con la mappa esplorabile la mappa
## non si rigenera dal seed, quindi il checkpoint la salva intera, con lo stato di ogni stanza.
func _make_checkpoint(n: Dictionary, via: Variant) -> Dictionary:
	var rng_state := {}
	for k in rng:
		rng_state[k] = rng[k].get_state()
	var pl := {}
	for k in PLAYER_KEEP:
		pl[k] = player.get(PLAYER_KEEP[k])
	var counters := []
	for s in sources:
		counters.append(s.counters.duplicate())
	var via_i := -1
	if via is String and via == "crack":
		via_i = -2
	elif via is String and via == "hidden":
		via_i = -3
	elif via is Dictionary:
		via_i = n.doors.find(via)
	var cp := {
		"v": 2, "node": n.id, "via": via_i, "map": map.duplicate(true), "biomeIndex": biome_index, "loop": loop, "tick": tick, "path": path.duplicate(), "rng": rng_state, "player": pl,
		"relics": relics.duplicate(), "forms": forms.duplicate(), "counters": counters,
		"notes": notes, "keys": keys, "partitura": partitura, "maxHpBonus": max_hp_bonus, "nextId": next_id,
		"kills": kills, "chords": chords, "roomsCleared": rooms_cleared, "heat": heat.duplicate(),
		"seenEnemies": seen_enemies.keys(), "seenEvents": seen_events.keys(),
		"bossesKilled": bosses_killed.duplicate(), "minibossesKilled": minibosses_killed.duplicate(), "lastDamageBy": last_damage_by,
		"offerLog": Array(offer_log), "firstWinTicks": first_win_ticks, "trueEnding": true_ending,
		"biomeTimer": biome_timer, "finalTimer": _final_timer, "victoryTimer": victory_timer,
	}
	if not secrets.is_empty():
		cp.feats = {"muti": muti_biome, "campanara": not meet.has("campanara")}
	return cp


static func _set_of(list: Array) -> Dictionary:
	var out := {}
	for k in list:
		out[k] = true
	return out


## Riprende una run salvata: il mondo va creato con la stessa configurazione, poi si rientra nella stanza.
## I salvataggi v1 (mappa a strati) non si riprendono.
func restore(cp: Dictionary) -> bool:
	if int(cp.get("v", 0)) != 2 or mode != "run" or not cp.has("map"):
		push_warning("checkpoint non valido")
		return false
	events.clear()
	loop = int(cp.loop)
	biome_index = int(cp.biomeIndex)
	map = MapGen.normalize(cp.map.duplicate(true))
	var id := int(cp.node)
	if id < 0 or id >= map.nodes.size():
		push_warning("stanza del salvataggio non trovata")
		return false
	var target: Dictionary = map.nodes[id]
	var vi := int(cp.get("via", -1))
	var via: Variant = "crack" if vi == -2 else "hidden" if vi == -3 else (target.doors[vi] if vi >= 0 and vi < target.doors.size() else null)
	tick = int(cp.tick)
	path = cp.path.map(func(v): return int(v))
	for k in rng:
		rng[k].set_state(cp.rng[k])
	heat = Rules.clamp_heat(cp.heat)
	heat_level = Rules.heat_level(heat)
	rules = Rules.sanitize(Rules.apply_heat(_start_rules, heat))
	ruled_cache = {}
	relics = cp.relics.duplicate()
	forms = cp.get("forms", []).duplicate()
	max_hp_bonus = cp.maxHpBonus
	partitura = cp.partitura
	buffs = []
	extra_voices = 0
	Inventory.rebuild_sources(self)
	if cp.counters.size() == sources.size():
		for i in sources.size():
			sources[i].counters = cp.counters[i].duplicate()
	for k in PLAYER_KEEP:
		var v = cp.player[k]
		var field: String = PLAYER_KEEP[k]
		player.set(field, int(v) if typeof(player.get(field)) == TYPE_INT else v)
	notes = int(cp.notes)
	keys = int(cp.get("keys", START_KEYS))
	next_id = int(cp.nextId)
	kills = int(cp.kills)
	chords = int(cp.chords)
	rooms_cleared = int(cp.roomsCleared)
	seen_enemies = _set_of(cp.seenEnemies)
	seen_events = _set_of(cp.seenEvents)
	bosses_killed = cp.bossesKilled.duplicate()
	minibosses_killed = cp.minibossesKilled.duplicate()
	last_damage_by = cp.lastDamageBy
	offer_log = PackedStringArray(cp.offerLog)
	first_win_ticks = int(cp.firstWinTicks) if cp.firstWinTicks != null else null
	true_ending = cp.trueEnding
	biome_timer = int(cp.biomeTimer)
	_final_timer = int(cp.finalTimer)
	victory_timer = int(cp.victoryTimer)
	if cp.has("feats"):
		muti_biome = int(cp.feats.muti)
		if cp.feats.campanara:
			meet.erase("campanara")
	phase = "room"
	over_ticks = 0
	node = {}
	enter_node(target, via)
	return true


## Entra nella stanza `n` dalla porta `via` (una delle sue porte), dalla crepa ("crack") o dall'ingresso (null).
## Una stanza già pulita si ritrova com'era: niente nemici, e a terra quello che avevi lasciato.
func enter_node(n: Dictionary, via: Variant = null) -> void:
	var leaving := int(node.get("id", -1))
	if mode == "run" and leaving >= 0 and leaving != int(n.id) and cleared and map.nodes.size() > leaving and is_same(map.nodes[leaving], node):
		_save_room_state()
	var back: bool = n.get("visited", false) and n.get("state") != null
	if mode == "run":
		checkpoint = _make_checkpoint(n, via)
	# Stanze attraversate nel bioma, in ordine: si riparte dall'ingresso di ogni bioma.
	if int(n.id) == 0 and not n.get("visited", false):
		path = []
	path.append(n.id)
	node = n
	room_rng = Rng.new(int(n.seed))
	loot_rng = Rng.new((int(n.seed) ^ 0x5bd1e995) & 0xffffffff)
	enemies.clear()
	projectiles.clear()
	spawns.clear()
	pickups.clear()
	hazards.clear()
	waves.clear()
	delayed = []
	pedestals = []
	fountain = null
	boss = null
	bells = []
	zones = []
	freeze = 0
	event = null
	altar = null
	passage = null
	custode = null
	meeting = null
	fight_reward = null
	crack = null
	hidden = null
	if extra_voices > 0:
		extra_voices = 0
		apply_voices()
	buffs = []
	_apply_room_layout(n)

	var p := player
	var spot := Vector2(cx, ay1 - 18)
	# Si compare sempre alla porta da cui si entra. Se è in alto, il boss aspetta in basso (_boss_spot).
	if via is Dictionary and not (not back and via.side == "n" and _boss_fixed(n)):
		spot = MapGen.entry_pos(n, via)
	p.x = spot.x
	p.px = p.x
	p.y = spot.y
	p.py = p.y
	p.vx = 0
	p.vy = 0
	p.state = "free"
	p.ws = WeaponState.new()
	p.invuln = 30
	p.dash_cd = 0
	rec.reset(tick + 1)
	encores.clear()
	encore_voices.clear()
	last_blow = -1
	gold = {}
	gold_answer = false
	p.rest_ticks = 0
	for v in voices:
		v.active = false
		v.stolen_by = 0
		v.muted = false
	doors = _build_doors(n)
	locked_door = -1
	locked_t = 0

	if back:
		_restore_room_state(n)
		if via is String and via == "crack" and crack != null:
			p.x = crack.x - crack.side * 16
			p.y = crack.y
			p.px = p.x
			p.py = p.y
		elif via is String and via == "hidden" and hidden != null:
			p.x = hidden.x
			p.y = hidden.y + 18
			p.px = p.x
			p.py = p.y
		offer_log.append("back:%s:%d" % [biome.id, n.id])
		emit({"type": "roomEnter", "node": n.id, "layer": n.layer, "kind": n.kind, "back": true})
		return
	n.visited = true

	cleared = false
	countdown = 0
	countdown_max = 0
	room_waves = []
	room_wave_idx = 0
	room_wave_timer = 0
	rerolls = 0
	room_kills = 0
	room_chords = 0
	if flags.has("fiatoRoomFill"):
		p.fiato = 100
	match n.kind:
		"start", "combat":
			if _layout_crumble > 0:
				EnvSys.schedule_pits(self, _layout_crumble, 240, 200)
			if _layout_countdown > 0 and n.kind == "combat":
				countdown = _layout_countdown * 60
				countdown_max = countdown
			if rules.countdown > 0 and n.kind == "combat":
				var s := int(rules.countdown * 60)
				countdown = mini(countdown, s) if countdown > 0 else s
				countdown_max = countdown
			if rules.silences > 0 and n.kind == "combat":
				_add_rule_silences(int(n.seed))
			room_waves = Director.plan_enemy_waves(depth, room_rng, n.elite, biome.get("enemies"), rules)
			# Stanze grandi: un'ondata in più (2×1, 1×2) o due (2×2).
			var extra_waves := mini(2, int(n.size[0]) * int(n.size[1]) - 1)
			for k in extra_waves:
				var extra := Director.plan_enemy_waves(depth, room_rng, n.elite, biome.get("enemies"), rules)
				if not extra.is_empty():
					room_waves.append(extra[0])
			if n.secretId >= 0:
				var side := -1 if room_rng.chance(0.5) else 1
				crack = {"x": ax0 if side < 0 else ax1, "y": room_rng.range_f(70, 210), "side": side, "open": false}
				_clear_crack()
			if n.get("hiddenId", -1) >= 0:
				Hidden.setup(self, n)
		"event":
			if n.event != null:
				seen_events[n.event] = true
			event = GameData.EVENT_BY_ID.get(n.event if n.event != null else "")
			altar = {"x": reward_pos.x, "y": reward_pos.y, "used": false}
			cleared = true
		"secret":
			match n.reward:
				"ambush":
					# Agguato: la crepa si chiude finché le élite non sono sconfitte, poi arriva la reliquia.
					room_waves = [Director.plan_elite_wave(depth, room_rng)]
					emit({"type": "ambush"})
				"lore":
					event = _fragment(n)
					altar = {"x": reward_pos.x, "y": reward_pos.y, "used": false}
					cleared = true
				_:
					cleared = true
					_spawn_reward()
		"reliquary":
			_setup_reliquary()
			cleared = true
		"offering":
			pedestals = [{"kind": "box", "x": cx, "y": 118.0, "relic": null, "timbro": null, "price": _offering_price(0), "sold": false, "given": 0}]
			cleared = true
		"meet":
			Meeting.setup(self, n)
			cleared = true
		"shop":
			_setup_shop()
			if n.fountain:
				fountain = {"x": cx, "y": 188.0, "used": false}
			cleared = true
		"fountain":
			fountain = {"x": cx, "y": 130.0, "used": false}
			cleared = true
		"boss":
			_spawn_boss(n.boss if n.boss != null else biome.bosses[0])
		"miniboss":
			_spawn_boss(n.boss if n.boss != null else biome.minibosses[0])
	offer_log.append("room:%s:%d:%s:%s" % [biome.id, n.id, n.kind, n.reward])
	# Il Campanaro apre ogni stanza di combattimento con un rintocco che ferisce solo i nemici.
	var toll = char_def.get("roomToll")
	if toll and (n.kind == "start" or n.kind == "combat" or n.kind == "miniboss" or n.kind == "boss"):
		EnvSys.add_toll(self, p.x, p.y, MathX.jround(toll * (1 + 0.1 * depth)), EnvSys.TOLL.speed, true)
	emit({"type": "roomEnter", "node": n.id, "layer": n.layer, "kind": n.kind})
	# Porta maledetta: una Dissonanza all'ingresso, in cambio di una ricompensa doppia.
	if n.cursed:
		var d = Inventory.pick_dissonance(self, loot_rng)
		if d != null:
			offer_log.append("curse:%s" % d)
			add_relic(d, p.x, p.y - 20)
	Bus.fire(self, "roomEnter", Bus.ctx(p.x, p.y, null, -1, 0))


## Silenzio crescente: zone intermittenti sparse nella stanza (da uno stream proprio, non sposta le ondate).
func _add_rule_silences(room_seed: int) -> void:
	var r := Rng.new((room_seed ^ 0x51e7c0de) & 0xffffffff)
	for i in int(rules.silences):
		var pt := _random_spawn_point(r)
		silences.append({"x": pt.x, "y": pt.y, "r": 38.0, "period": 3, "offset": i * 3, "from": tick + 120, "until": INF})


## Il boss di `n` è legato alla parte alta della stanza: non può aspettare altrove. La mappa non gli mette mai la porta
## in alto (MapGen._place_boss); solo nei salvataggi vecchi può capitare, e lì si entra dal fondo.
func _boss_fixed(n: Dictionary) -> bool:
	return n.kind == "boss" and GameData.BOSSES[n.boss if n.boss != null else biome.bosses[0]].move in ["console", "anchor", "bench", "choir"]


## Dove compare il boss: in alto al centro, o in basso se l'eroe è entrato dall'alto, così non se lo trova addosso.
func _boss_spot(radius: float) -> Dictionary:
	if player.y > SimConst.CENTER_Y - 40:
		return {"x": SimConst.CENTER_X, "y": 92.0}
	return _free_spot(SimConst.CENTER_X, SimConst.ARENA_Y0 + SimConst.ARENA_Y1 - 92.0, radius)


func _spawn_boss(id: String) -> void:
	var def: Dictionary = GameData.BOSSES[id]
	var edef: Dictionary = def.enemy if def.enemy is Dictionary else GameData.ENEMIES[def.enemy]
	var at := _boss_spot(edef.radius)
	if def.has("spawn"):
		at = {"x": float(def.spawn[0]), "y": float(def.spawn[1])}  # Chi è incastrato nella parete nasce già al suo posto.
	choir = def.has("heldNote")
	if def.has("balance"):
		at = Contrappeso.start(self)
	if def.has("tune"):
		at = Carillonista.start(self)
	if def.has("dial"):
		at = Orologio.start(self)
	var e := EnemySys.create(self, edef, at.x, at.y, 0)
	# Un boss incontrato in un bioma più avanzato del suo è più resistente.
	var home := -1
	for i in GameData.BIOMES.size():
		if GameData.BIOMES[i].id == def.biome:
			home = i
			break
	e.hp = MathX.jround(e.hp * (1 + 0.35 * maxi(0, biome_index - home)) * (1 + Rules.LOOP_BOSS_HP * loop))
	e.max_hp = e.hp
	e.boss = BossState.new(id)
	enemies.append(e)
	boss = e
	emit({"type": "spawn", "x": e.x, "y": e.y})


func _random_spawn_point(r: Rng) -> Dictionary:
	var x := SimConst.CENTER_X
	var y := 60.0
	for tries in 30:
		x = r.range_f(ax0 + 14, ax1 - 14)
		y = r.range_f(ay0 + 14, ay1 - 14)
		if MathX.hypot(x - player.x, y - player.y) < 90:
			continue
		if obstacles.any(func(ob): return MathX.hypot(x - ob.x, y - ob.y) < ob.r + 12):
			continue
		break
	return {"x": x, "y": y}


func _spawn_enemy_wave(entries: Array) -> void:
	for i in entries.size():
		var en: Dictionary = entries[i]
		var pt := _random_spawn_point(room_rng)
		spawns.append({"def": en.def, "x": pt.x, "y": pt.y, "t": 40 + i * 4, "depth": depth, "parentId": 0, "elite": en.elite, "hpMul": 1.0})
	room_wave_timer = 0


func _update_room() -> void:
	if cleared or stress or node.kind == "boss":
		return
	var alive := 0
	var alive_main := 0
	for e in enemies:
		if e.dead:
			continue
		alive += 1
		if not e.summoned:
			alive_main += 1
	room_wave_timer += 1
	if room_wave_idx < room_waves.size():
		var first := room_wave_idx == 0
		var ready: bool
		if first:
			ready = room_wave_timer >= 30
		else:
			ready = spawns.is_empty() and (alive_main <= GameData.DIFFICULTY.nextWaveAlive or room_wave_timer > GameData.DIFFICULTY.nextWaveTicks)
		if ready:
			_spawn_enemy_wave(room_waves[room_wave_idx])
			room_wave_idx += 1
		return
	if alive == 0 and spawns.is_empty():
		_clear_room()


## Stanze a conto alla rovescia: allo scadere tre rintocchi dal centro e niente premio in più.
func _update_countdown() -> void:
	if countdown <= 0 or cleared or phase != "room":
		return
	countdown -= 1
	if countdown > 0:
		return
	emit({"type": "countdown", "win": false})
	for i in 3:
		delayed_tolls.append(tick + i * 40)


func _clear_room() -> void:
	var E := GameData.ECONOMY
	if countdown > 0:
		# Pulita in tempo: un mucchio di Note in più accanto alla ricompensa.
		var first := reward_pos
		reward_pos = _free_spot(first.x - 34, first.y)
		_add_pickup("pile", MathX.jround((E.rewardNotesBase + E.rewardNotesPerLayer * depth) * 1.5))
		reward_pos = first
		offer_log.append("countdown")
		emit({"type": "countdown", "win": true})
	countdown = 0
	cleared = true
	rooms_cleared += 1
	EnvSys.clear_hazards(self)
	EnvSys.clear_waves(self)
	for pr in projectiles:
		if not pr.friendly:
			pr.dead = true
	emit({"type": "roomClear", "x": reward_pos.x, "y": reward_pos.y})
	Bus.fire(self, "roomClear", Bus.ctx(player.x, player.y, null, -1, 0))
	for f in Inventory.apply_fusions(self):
		offer_log.append("fusion:%s" % f.into)
		emit({"type": "fusion", "into": f.into, "from": f.from})
	_spawn_reward()
	_drop_key()
	if fight_reward != null:
		RunEvents.apply_outcomes(self, fight_reward)
		fight_reward = null
		Feats.fight_won(self)
	if node.cursed:
		var first := reward_pos
		reward_pos = _free_spot(first.x + 30, first.y)
		_spawn_reward()
		reward_pos = first
	# Una stanza 2×2 lascia una seconda ricompensa, nella cella in basso a destra.
	if int(node.size[0]) * int(node.size[1]) >= 4:
		var first := reward_pos
		reward_pos = _free_spot(first.x + MapGen.CELL_W, first.y + MapGen.CELL_H)
		_spawn_reward()
		reward_pos = first


## Una chiave accanto alla ricompensa, a caso (dal seed della stanza: non tocca lo stream del bottino).
func _drop_key() -> void:
	if mode != "run" or node.kind not in ["start", "combat", "miniboss"]:
		return
	if node.kind != "miniboss" and not Rng.new(Rng.hash_string("key::%d" % int(node.seed))).chance(KEY_DROP):
		return
	var first := reward_pos
	reward_pos = _free_spot(first.x, first.y + 28)
	_add_pickup("key", 1)
	reward_pos = first


## `timbro`: per una reliquia di una stanza dei Timbri, il colore del piedistallo.
func _add_pickup(kind: String, value: float, relic: Variant = null, timbro: Variant = null) -> void:
	if kind == "pile":
		value = maxf(1, MathX.jround(value * rules.notes))
	pickups.append({"kind": kind, "x": reward_pos.x, "y": reward_pos.y, "vx": 0.0, "vy": 0.0, "value": value, "relic": relic, "timbro": timbro, "t": 0, "dead": false})


func _spawn_reward() -> void:
	var E := GameData.ECONOMY
	var n := node
	# Stanze élite e segrete: reliquie almeno rare e il doppio di Note e cure.
	var better: bool = n.elite or n.kind == "secret" or n.kind == "miniboss"
	var mult := 2 if better else 1
	if n.kind == "secret":
		var first := reward_pos
		reward_pos = _free_spot(first.x + 34, first.y)
		_add_pickup("pile", E.rewardNotesBase + E.rewardNotesPerLayer * depth)
		reward_pos = first
	if n.has("gift"):
		# La prima volta: l'oggetto segreto del bioma.
		_add_pickup("relic", 0, n.gift)
		offer_log.append("relic:%s" % n.gift)
		return
	match n.reward:
		"relic", "ambush":
			var unique = _pick_unique() if n.kind == "secret" and loot_rng.chance(0.3) else null
			var force = null
			if better:
				force = "legendary" if loot_rng.chance(0.2) else "rare"
			var id = unique if unique != null else Inventory.pick_relic(self, loot_rng, [], force)
			if id != null:
				_add_pickup("relic", 0, id)
				offer_log.append("relic:%s" % id)
			else:
				_add_pickup("pile", E.rewardNotesBase)
				offer_log.append("pile")
		"timbro":
			# Stanza di un Timbro: una reliquia della sua famiglia (élite e segrete: almeno rara).
			var t: String = n.timbro if n.timbro != null else "ottoni"
			var id = Inventory.pick_relic(self, loot_rng, [], "rare" if better else null, t)
			if id != null:
				_add_pickup("relic", 0, id, t)
				offer_log.append("timbro:%s:%s" % [t, id])
			else:
				_add_pickup("pile", E.rewardNotesBase)
				offer_log.append("pile")
		"notes":
			var v: float = (E.rewardNotesBase + E.rewardNotesPerLayer * depth) * mult
			_add_pickup("pile", v)
			offer_log.append("pile:%s" % _js_num(v))
			# Una segreta senza reliquia lascia anche una chiave.
			if n.kind == "secret":
				var at := reward_pos
				reward_pos = _free_spot(at.x, at.y + 28)
				_add_pickup("key", 1)
				reward_pos = at
		"heal":
			_add_pickup("heal", E.rewardHeal * mult)
			offer_log.append("heal")
		"key":
			_add_pickup("key", 1)
			offer_log.append("key_reward")
		"partitura":
			var id := RunEvents.pick_partitura(self)
			_add_pickup("score", 0, id)
			offer_log.append("partitura:%s" % id)


# ─── Negozio, fonte, scelte ─────────────────────────────────────────────

## Piedistallo di una reliquia. Con `timbro` è il banco del Timbro: una reliquia di quella famiglia.
func _relic_pedestal(x: float, y: float, exclude: Array, timbro: Variant = null) -> Dictionary:
	var E := GameData.ECONOMY
	var id = Inventory.pick_relic(self, loot_rng, exclude, null, timbro)
	if id == null:
		return {"kind": "heal", "x": x, "y": y, "relic": null, "timbro": null, "price": _price(E.healPrice), "sold": false}
	return {"kind": "relic", "x": x, "y": y, "relic": id, "timbro": timbro, "price": _price(E.relicPrice[GameData.RELIC_BY_ID[id].rarity]), "sold": false}


func _setup_shop() -> void:
	var E := GameData.ECONOMY
	var y := 112.0 if node.fountain else 130.0
	# L'Anticamera vende solo cure e chiavi: niente reliquie prima del boss.
	if node.fountain:
		pedestals = [
			{"kind": "heal", "x": 205.0, "y": y, "relic": null, "timbro": null, "price": _price(E.healPrice), "sold": false},
			{"kind": "key", "x": 275.0, "y": y, "relic": null, "timbro": null, "price": _price(KEY_PRICE), "sold": false, "stock": KEY_STOCK},
		]
		_log_shop()
		return
	var xs := [140.0, 190.0, 240.0, 290.0, 340.0]
	var a := _relic_pedestal(xs[0], y, [])
	var b := _relic_pedestal(xs[1], y, [a.relic] if a.relic != null else [], loot_rng.pick(GameData.TIMBRO_IDS))
	pedestals = [
		a,
		b,
		{"kind": "heal", "x": xs[2], "y": y, "relic": null, "timbro": null, "price": _price(E.healPrice), "sold": false},
		{"kind": "key", "x": xs[3], "y": y, "relic": null, "timbro": null, "price": _price(KEY_PRICE), "sold": false, "stock": KEY_STOCK},
		{"kind": "reroll", "x": xs[4], "y": y, "relic": null, "timbro": null, "price": _price(E.rerollBase), "sold": false},
	]
	_log_shop()


## Reliquiario: tre teche, se ne apre una sola. Una è del Timbro di cui hai più oggetti e non ancora la Forma.
func _setup_reliquary() -> void:
	var counts := Inventory.timbro_counts(relics)
	var own = null
	for t in GameData.TIMBRO_IDS:
		if counts.has(t) and not forms.has(t) and (own == null or counts[t] > counts[own]):
			own = t
	var ids := []
	for i in 3:
		var id = Inventory.pick_relic(self, loot_rng, ids, null, own if i == 0 else null)
		if id != null:
			ids.append(id)
	if ids.size() > 1:
		var j := loot_rng.int_below(ids.size())
		var first = ids[0]
		ids[0] = ids[j]
		ids[j] = first
	for i in ids.size():
		var ts := GameData.relic_timbri(ids[i])
		pedestals.append({"kind": "case", "x": cx + (i - (ids.size() - 1) / 2.0) * 70, "y": 122.0, "relic": ids[i], "timbro": ts[0] if not ts.is_empty() else null, "price": 0, "sold": false})
	offer_log.append("reliquary:%s" % ",".join(ids))


## Offertorio: il prezzo sale a ogni offerta e con il bioma.
func _offering_price(given: int) -> int:
	var E := GameData.ECONOMY
	return _price((E.offeringBase + E.offeringStep * given) * (1 + E.offeringPerBiome * biome_index))


## Un'offerta nella cassetta: dà sempre qualcosa. La probabilità di una reliquia sale a ogni offerta e all'ultima è
## certa; dopo la reliquia la cassetta è piena. L'esito dipende dal seed della stanza e dal numero dell'offerta.
func _offer_notes(ped: Dictionary) -> void:
	var E := GameData.ECONOMY
	ped.given += 1
	var rng := Rng.new(Rng.hash_string("offering::%d::%d" % [int(node.seed), int(ped.given)]))
	var last: bool = ped.given >= int(E.offeringMax)
	var gift := ""
	if last or rng.chance(E.offeringRelicStep * ped.given):
		gift = "relic"
	else:
		# Niente cure a chi non può riceverne.
		var can_heal := player.hp < player.max_hp and not flags.has("noHeal")
		var bag := []
		for k in ["heal", "key", "partitura"]:
			if k != "heal" or can_heal:
				bag.append([k, E.offeringWeights[k]])
		gift = bag[MapGen._weighted(rng, bag)][0]
	var id = Inventory.pick_relic(self, rng) if gift == "relic" else null
	if gift == "relic" and id == null:
		gift = "key"
	ped.sold = last or gift == "relic"
	ped.price = _offering_price(ped.given)
	offer_log.append("offering:%d:%s" % [int(ped.given), id if id != null else gift])
	emit({"type": "offering", "x": ped.x, "y": ped.y, "gift": gift, "full": ped.sold})
	var first := reward_pos
	reward_pos = _free_spot(ped.x, ped.y + 44)
	match gift:
		"relic":
			_add_pickup("relic", 0, id)
		"heal":
			Combat.heal_player(self, E.offeringHeal)
		"key":
			keys += 1
		"partitura":
			reward_pos = _free_spot(ped.x + (40 if ped.given % 2 == 0 else -40), ped.y + 44)
			_add_pickup("score", 0, RunEvents.pick_partitura(self))
	reward_pos = first


## Il frammento di storia di una segreta: uno di quelli del bioma, scelto dal seed della stanza.
func _fragment(n: Dictionary) -> Dictionary:
	var pool := GameData.FRAGMENTS.filter(func(f): return f.id == n.page if n.has("page") else f.biome == biome.id)
	if pool.is_empty():
		pool = GameData.FRAGMENTS
	return pool[int(n.seed) % pool.size()]


## Prezzo scontato (Moneta forata, Cassa vuota).
func _price(base_price: float) -> int:
	return int(maxf(1, MathX.jround(base_price * stats.shopPrice * rules.prices)))


func _log_shop() -> void:
	var parts := PackedStringArray()
	for p in pedestals:
		var what = p.relic if p.relic != null else ""
		parts.append("%s=%s%s@%d" % [p.kind, what, ("/" + p.timbro) if p.timbro != null else "", p.price])
	offer_log.append("shop:%s" % ",".join(parts))


func _reroll() -> void:
	var E := GameData.ECONOMY
	rerolls += 1
	var owned := []
	for p in pedestals:
		if p.relic != null and not p.sold:
			owned.append(p.relic)
	for ped in pedestals:
		if ped.sold:
			continue
		if ped.kind == "relic":
			# Il banco del Timbro cambia anche Timbro.
			var t = loot_rng.pick(GameData.TIMBRO_IDS) if ped.timbro != null else null
			var fresh := _relic_pedestal(ped.x, ped.y, owned, t)
			ped.kind = fresh.kind
			ped.relic = fresh.relic
			ped.timbro = fresh.timbro
			ped.price = fresh.price
			if fresh.relic != null:
				owned.append(fresh.relic)
		elif ped.kind == "reroll":
			ped.price = _price(E.rerollBase + E.rerollStep * rerolls)
	_log_shop()


## C'è nel Sagrato? Chi manca non si vede, non si urta e non parla.
func is_here(id: String) -> bool:
	return here == null or id == "eco" or here.has(id)


## La Custode arriva quando il passaggio si apre; le si può parlare.
func near_custode() -> bool:
	return custode != null and passage_ready() and MathX.hypot(player.x - custode.x, player.y - custode.y) < CUSTODE_REACH


## Nella Navata del primo giro, se manca ancora: un posto libero di fianco al passaggio. Non usa il caso della run.
func _place_custode() -> void:
	if passage == null or not meet.has("custode") or biome_index != 0 or loop > 0:
		return
	var best := Vector2(passage.x + CUSTODE_AWAY, passage.y)
	var found := false
	for r: float in [CUSTODE_AWAY, CUSTODE_AWAY + 14, CUSTODE_AWAY + 28]:
		for a: float in [0, 180, 30, 150, -30, 210, 60, 120, -60, 240]:
			var q: Vector2 = Vector2(passage.x, passage.y) + Vector2.from_angle(deg_to_rad(a)) * r
			if found or q.x < ax0 + 20 or q.x > ax1 - 20 or q.y < ay0 + 24 or q.y > ay1 - 14 or _in_pool(q.x, q.y):
				continue
			if not obstacles.any(func(o): return MathX.hypot(q.x - o.x, q.y - o.y) < o.r + 14):
				best = q
				found = true
	custode = {"x": roundf(best.x), "y": roundf(best.y), "said": -1}


## Personaggio del Sagrato abbastanza vicino per parlarci (o null).
func near_npc() -> Variant:
	var best = null
	var bd := 26.0
	for n in GameData.HUB.HUB_NPCS:
		var d := MathX.hypot(player.x - n.x, player.y - n.y)
		if d < bd and is_here(n.id):
			bd = d
			best = n.id
	return best


## La Corifea è sul Portale del Sagrato.
func near_portal() -> bool:
	var portal: Dictionary = GameData.HUB.HUB_PORTAL
	return MathX.hypot(player.x - portal.x, player.y - portal.y) < 24


func _interact() -> void:
	var p := player
	if mode == "hub":
		var npc = near_npc()
		if npc != null:
			emit({"type": "talk", "npc": npc})
		elif near_portal() and not descending:
			biome_timer = DESCEND_TICKS
			emit({"type": "descend", "x": p.x, "y": p.y, "to": GameData.BIOMES[0].id})
		return
	if near_custode():
		custode.said = tick
		emit({"type": "custode", "x": custode.x, "y": custode.y})
		return
	if Meeting.interact(self):
		return
	if near_passage():
		biome_timer = DESCEND_TICKS
		offer_log.append("descend:%s" % passage.to)
		emit({"type": "descend", "x": passage.x, "y": passage.y, "to": passage.to})
		return
	var al = altar
	if al != null and not al.used and event != null and MathX.hypot(p.x - al.x, p.y - al.y) < 22:
		al.used = true
		phase = "event"
		emit({"type": "eventOpen"})
		# Il testo è davanti a chi gioca: il foglio è letto, comunque scelga poi.
		if pages.has(event.id):
			pages.erase(event.id)
			emit({"type": "page", "id": event.id})
		return
	var c = crack
	if c != null and not c.open and cleared and absf(p.x - c.x) < 22 and absf(p.y - c.y) < 18:
		c.open = true
		offer_log.append("secret")
		emit({"type": "secretOpen", "x": c.x, "y": c.y})
		return
	for ped in pedestals:
		if ped.sold or MathX.hypot(p.x - ped.x, p.y - ped.y) > 16:
			continue
		if ped.kind == "case":
			# Aperta una teca, le altre si chiudono: le loro reliquie tornano nel pool.
			for other in pedestals:
				other.sold = true
			ped.taken = true
			offer_log.append("case:%s" % ped.relic)
			emit({"type": "caseOpen", "x": ped.x, "y": ped.y})
			add_relic(ped.relic, ped.x, ped.y)
			return
		if notes < ped.price:
			emit({"type": "denied", "x": ped.x, "y": ped.y})
			return
		notes -= ped.price
		if ped.kind == "box":
			_offer_notes(ped)
			return
		emit({"type": "buy", "x": ped.x, "y": ped.y, "kind": ped.kind})
		if ped.kind == "reroll":
			_reroll()
			return
		if ped.kind == "key":
			# Scorta limitata: il banco si svuota quando finisce.
			keys += 1
			ped.stock -= 1
			ped.sold = ped.stock <= 0
			return
		ped.sold = true
		if ped.kind == "relic" and ped.relic != null:
			add_relic(ped.relic, ped.x, ped.y)
		elif ped.kind == "heal":
			Combat.heal_player(self, GameData.ECONOMY.healAmount)
		return
	var f = fountain
	if f != null and not f.used and MathX.hypot(p.x - f.x, p.y - f.y) < 22:
		f.used = true
		emit({"type": "fountain", "x": f.x, "y": f.y})
		Combat.heal_player(self, p.max_hp * GameData.ECONOMY.fountainHealFraction, true)


func add_relic(id: String, x: float = NAN, y: float = NAN) -> void:
	if is_nan(x):
		x = player.x
	if is_nan(y):
		y = player.y
	relics.append(id)
	Inventory.rebuild_sources(self)
	emit({"type": "pickup", "x": x, "y": y, "kind": "relic", "relic": id, "value": 0})


func _make_event_choice(i: int) -> void:
	var ev = event
	if ev == null:
		return
	if i < 0 or i >= ev.options.size():
		return
	var opt: Dictionary = ev.options[i]
	if not RunEvents.option_valid(self, opt):
		return
	phase = "room"
	offer_log.append("event:%s:%s" % [ev.id, opt.id])
	RunEvents.pay_cost(self, opt)
	RunEvents.apply_outcomes(self, opt.outcomes)
	Feats.chose(self, ev.id, opt.id)
	emit({"type": "eventDone", "id": ev.id, "option": opt.id})


func _update_pickups() -> void:
	var p := player
	for pk in pickups:
		if pk.dead:
			continue
		pk.t += 1
		# Un oggetto caduto in una buca aperta torna sul bordo: niente premi irraggiungibili.
		if not pits.is_empty():
			EnvSys.push_out_of_pits(self, pk, 6)
		var dx: float = p.x - pk.x
		var dy: float = p.y - pk.y
		var d := MathX.hypot(dx, dy)
		if d == 0:
			d = 1
		if pk.kind == "note":
			if (cleared and pk.t > 20) or d < 46:
				var sp := 230.0
				pk.vx = (dx / d) * sp
				pk.vy = (dy / d) * sp
			else:
				pk.vx *= 0.9
				pk.vy *= 0.9
			pk.x += pk.vx / 60
			pk.y += pk.vy / 60
			if d < 7:
				pk.dead = true
				Combat.add_notes(self, pk.value)
				emit({"type": "pickup", "x": pk.x, "y": pk.y, "kind": "note", "relic": null, "value": pk.value})
			continue
		# L'attivo lasciato a terra aspetta che l'eroe si sposti; uno uguale a quello in mano resta dov'è.
		if pk.get("held", false):
			if d > DROP_REARM:
				pk.held = false
			continue
		if pk.t < 20 or d > 11 or (pk.kind == "score" and pk.relic == partitura):
			continue
		pk.dead = true
		match pk.kind:
			"relic":
				if pk.relic != null:
					add_relic(pk.relic, pk.x, pk.y)
					if pk.has("secret"):
						Trophies.taken(self, pk.secret)
			"score":
				if pk.relic != null:
					set_partitura(pk.relic, pk.x, pk.y)
			"heal":
				emit({"type": "pickup", "x": pk.x, "y": pk.y, "kind": "heal", "relic": null, "value": pk.value})
				Combat.heal_player(self, pk.value)
			"key":
				keys += 1
				emit({"type": "pickup", "x": pk.x, "y": pk.y, "kind": "key", "relic": null, "value": 1})
			"pile":
				Combat.add_notes(self, pk.value)
				emit({"type": "pickup", "x": pk.x, "y": pk.y, "kind": "pile", "relic": null, "value": pk.value})


## Battuto il Silenzio (o la Prima Voce) si resta nella stanza: la porta non si riapre, qualunque cosa debba arrivare arriva lì.
func ending() -> bool:
	return _final_timer > 0 or victory_timer > 0


func _check_doors() -> void:
	locked_t = maxi(0, locked_t - 1)
	for d in doors:
		if d.opening > 0:
			d.opening -= 1
	if not cleared or phase != "room" or ending():
		return
	var p := player
	var c = crack
	if c != null and c.open and absf(p.x - c.x) < SimConst.PLAYER_R + 4 and absf(p.y - c.y) < 8:
		var sec: Dictionary = map.nodes[node.secretId]
		enter_node(sec, sec.doors[0])
		return
	if Hidden.at_gap(self):
		var room: Dictionary = map.nodes[hidden.sec]
		enter_node(room, room.doors[0])
		return
	for d in doors:
		if not _at_door(d):
			continue
		if int(d.nodeId) >= 0:
			var t: Dictionary = map.nodes[d.nodeId]
			if node.kind == "secret":
				enter_node(t, "hidden" if node.has("hidden") else "crack")
			else:
				enter_node(t, _door_back(t, d))
			return
		if MapGen.door_options(map, node, d.index).is_empty():
			continue
		if d.opening > 0:
			return
		if d.locked:
			if keys <= 0:
				if locked_t == 0:
					locked_door = int(d.index)
					locked_t = 50
					emit({"type": "doorLocked", "x": d.x, "y": d.y, "side": d.side})
				return
			# La chiave si consuma subito e la porta resta aperta per sempre, ma si passa solo ad apertura finita.
			keys -= 1
			node.doors[d.index].offer.locked = false
			d.locked = false
			d.opening = UNLOCK_TICKS
			offer_log.append("key")
			emit({"type": "doorUnlock", "x": d.x, "y": d.y, "side": d.side})
			return
		_open_door(d)
		return


## L'eroe spinge contro il muro di una porta.
func _at_door(d: Dictionary) -> bool:
	var p := player
	var reach := SimConst.PLAYER_R + 1.5
	match d.side:
		"n": return p.y <= ay0 + reach and absf(p.x - d.x) < 12
		"s": return p.y >= ay1 - reach and absf(p.x - d.x) < 12
		"w": return p.x <= ax0 + reach and absf(p.y - d.y) < 12
	return p.x >= ax1 - reach and absf(p.y - d.y) < 12


## Verso l'interno della stanza, dalla porta.
static func door_inward(side: String) -> Vector2:
	return -Vector2(MapGen.DIR[side])


## Le porte della stanza in coordinate della stanza: {x, y, side, nodeId (-1 se inesplorata), index, offer e
## reward (il tipo di stanza dietro una porta inesplorata, "" se esplorata), locked (serve una chiave),
## opening (tick che mancano alla fine dell'apertura della serratura)}. Le porte chiuse non ci sono.
func _build_doors(n: Dictionary) -> Array:
	var out := []
	for i in n.doors.size():
		var d: Dictionary = n.doors[i]
		if d.dead:
			continue
		var pos := MapGen.door_pos(n, d)
		var off = d.get("offer")
		out.append({"x": pos.x, "y": pos.y, "side": d.side, "nodeId": int(d.to), "index": i,
			"offer": off.kind if off != null else "", "reward": off.reward if off != null else "",
			"locked": off != null and off.get("locked", false), "opening": 0})
	return out


## La porta di `t` da cui si entra passando per la porta `d` della stanza di adesso.
func _door_back(t: Dictionary, d: Dictionary) -> Variant:
	var src: Dictionary = node.doors[d.index]
	var cell: Vector2i = MapGen._v(src.cell) + MapGen.DIR[src.side]
	for td in t.doors:
		if int(td.to) == int(node.id) and td.side == MapGen.OPPOSITE[src.side] and MapGen._v(td.cell) == cell:
			return td
	for td in t.doors:
		if int(td.to) == int(node.id):
			return td
	return null


## Attraversa una porta inesplorata: la stanza dietro nasce, le altre porte inesplorate di qui si chiudono.
func _open_door(d: Dictionary) -> void:
	var id := MapGen.open_door(map, int(node.id), int(d.index))
	if id < 0:
		return
	emit({"type": "doorOpen", "x": d.x, "y": d.y})
	var t: Dictionary = map.nodes[id]
	offer_log.append("door:%d:%s:%s" % [id, t.kind, t.reward])
	enter_node(t, _door_back(t, d))


## Lasciando una stanza pulita: quello che c'è a terra e quello che hai usato restano lì.
## Oggetti (reliquie e attivi) ancora da prendere: a terra o in vendita, qui e nelle stanze già viste del bioma.
## Non vanno offerti una seconda volta.
func waiting_items() -> Dictionary:
	var out := {}
	var add := func(picks: Array, peds: Array) -> void:
		for pk in picks:
			if not pk.dead and pk.relic != null:
				out[pk.relic] = true
		for ped in peds:
			if not ped.sold and ped.get("relic") != null:
				out[ped.relic] = true
	add.call(pickups, pedestals)
	if mode == "run" and map is Dictionary:
		for n in map.get("nodes", []):
			# La stanza in corso è già contata dal vivo: il suo stato salvato può essere vecchio.
			if int(n.id) != int(node.get("id", -1)) and n.get("state") != null:
				add.call(n.state.pickups, n.state.pedestals)
	return out


func _save_room_state() -> void:
	var left := []
	for pk in pickups:
		if not pk.dead:
			left.append(pk.duplicate())
	node.state = {
		"pickups": left, "pedestals": pedestals.duplicate(true), "fountain": fountain.duplicate() if fountain != null else null,
		"altar": altar.duplicate() if altar != null else null, "crack": crack.duplicate() if crack != null else null, "rerolls": rerolls,
		"passage": passage.duplicate() if passage != null else null,
	}
	if hidden != null:
		node.state.hidden = hidden.open
	if meeting != null:
		node.state.meeting = Meeting.state(self)


## La crepa non sta mai su una porta.
func _clear_crack() -> void:
	if crack == null:
		return
	for d in doors:
		if (d.side == "w" and crack.side < 0 or d.side == "e" and crack.side > 0) and absf(d.y - crack.y) < 60:
			crack.y = 72.0 if crack.y < d.y else 204.0


func _restore_room_state(n: Dictionary) -> void:
	var st: Dictionary = n.state
	pickups = st.pickups.duplicate(true)
	pedestals = st.pedestals.duplicate(true)
	for ped in pedestals:
		ped.price = int(ped.price)
		if ped.has("stock"):
			ped.stock = int(ped.stock)
		if ped.has("given"):
			ped.given = int(ped.given)
	fountain = st.fountain.duplicate() if st.fountain != null else null
	altar = st.altar.duplicate() if st.altar != null else null
	crack = st.crack.duplicate() if st.crack != null else null
	# Una stanza vicina aperta dopo può aver aggiunto una porta su quel muro.
	_clear_crack()
	if n.get("hiddenId", -1) >= 0:
		Hidden.setup(self, n, st.get("hidden", false))
	rerolls = int(st.rerolls)
	if st.get("passage") != null:
		passage = {"x": float(st.passage.x), "y": float(st.passage.y), "to": st.passage.to, "t": PASSAGE_OPEN}
		_place_custode()
	if n.kind == "meet":
		Meeting.restore(self, st.meeting)
	if n.kind == "event":
		event = GameData.EVENT_BY_ID.get(n.event if n.event != null else "")
	elif n.kind == "secret" and n.reward == "lore":
		event = _fragment(n)
	cleared = true
	countdown = 0
	countdown_max = 0
	room_waves = []
	room_wave_idx = 0


## Chiamata alla morte del boss: si chiude la stanza e, dopo un istante, si apre il passaggio verso il bioma successivo o la run è vinta.
func on_boss_death(b: Enemy) -> void:
	for e in enemies:
		if e != b:
			e.dead = true
	for pr in projectiles:
		if not pr.friendly:
			pr.dead = true
	spawns.clear()
	EnvSys.clear_hazards(self)
	EnvSys.clear_waves(self)
	# Mini-boss: la stanza si chiude come le altre (ricompensa compresa) al prossimo aggiornamento.
	var mini := false
	if b.boss != null:
		if b.boss.def().has("yoke"):
			Campanone.farewell(self, b.boss)
		if b.boss.def().has("balance"):
			Contrappeso.fall(self, b, b.boss)
		if b.boss.def().has("tune"):
			Carillonista.fall(self, b.boss)
		if b.boss.def().has("dial"):
			Orologio.fall(self, b.boss)
		if b.boss.def().has("bells"):
			Scampanio.farewell(self, b, b.boss)
		if b.boss.def().has("heldNote"):
			Silenzio.fall(self, b.boss)
		if b.boss.def().has("firstVoice"):
			PrimaVoce.fall(self, b.boss)
		mini = bool(GameData.BOSSES[b.boss.id].get("mini", false))
		(minibosses_killed if mini else bosses_killed).append(b.boss.id)
		Feats.boss_left(self, b.boss)
	if mini:
		return
	Feats.boss_down(self)
	Trophies.boss_down(self, b)
	# Il boss di un bioma lascia una reliquia unica.
	if not biome.get("final"):
		var u = _pick_unique()
		if u != null:
			offer_log.append("unique:%s" % u)
			add_relic(u, b.x, b.y)
	wave_every = 0
	cleared = true
	rooms_cleared += 1
	if biome.get("final"):
		var bid = b.boss.id if b.boss != null else null
		if bid == "silenzio" and true_final and loop == 0:
			_final_timer = int(b.boss.def().farewell)
		else:
			if bid == "prima_voce":
				true_ending = true
			victory_timer = int(b.boss.def().get("farewell", 110)) if b.boss != null else 110
	else:
		var at := _free_spot(cx, cy, 34.0)
		if boss != null and boss.boss != null and boss.boss.def().has("passageAt"):
			# Al centro resta lui.
			var q: Array = boss.boss.def().passageAt
			at = {"x": float(q[0]), "y": float(q[1])}
		passage = {"x": at.x, "y": at.y, "to": GameData.BIOMES[biome_index + 1].id, "t": -int(boss.boss.def().get("passageWait", PASSAGE_WAIT)) if boss != null and boss.boss != null else -PASSAGE_WAIT}
		_place_custode()
		# Salva da subito, prima ancora che la si veda: chi muore o chiude il gioco la ritrova lo stesso nel Sagrato.
		if custode != null:
			emit({"type": "rescued", "npc": "custode"})


## Una reliquia unica non ancora posseduta (dallo stream del bottino). Le segrete già trovate escono la metà delle altre:
## alla pari toglievano troppo posto a quelle di sempre (docs/plan/segreti.md §16).
func _pick_unique() -> Variant:
	var waiting := waiting_items()
	var secret := Hidden.pool(self)
	var avail := (GameData.UNIQUE_RELICS + (GameData.UNIQUE_RELICS + secret if not secret.is_empty() else [])).filter(func(r): return not relics.has(r.id) and not waiting.has(r.id))
	return loot_rng.pick(avail).id if not avail.is_empty() else null


func _in_pool(x: float, y: float) -> bool:
	for pool in pools:
		if pool.has("cut"):
			# Vasca con gli angoli tagliati (stanze dei boss).
			var dx: float = pool.rx - absf(x - pool.x)
			var dy: float = pool.ry - absf(y - pool.y)
			if dx >= 0 and dy >= 0 and dx + dy >= pool.cut:
				return true
			continue
		var nx: float = (x - pool.x) / pool.rx
		var ny: float = (y - pool.y) / pool.ry
		if nx * nx + ny * ny <= 1:
			return true
	return false


## Zone persistenti: feriscono a intervalli chi ci resta dentro.
func _update_zones() -> void:
	if zones.is_empty():
		return
	var list := zones
	zones = []
	for z in list:
		z.t += 1
		if int(z.t) % int(z.every) == 0:
			for e in enemies:
				if e.dead or e.under:
					continue
				if HurtBox.dist(e, z.x, z.y) > z.r + e.def.radius:
					continue
				Combat.hit_enemy(self, e, {"amount": z.damage, "src": z.src, "dx": 0.0, "dy": 0.0, "knock": 0.0, "hitstop": 0, "heavy": false, "combo": 0, "kind": "effect", "depth": z.depth})
				if z.get("status") and not e.dead:
					StatusSys.apply(self, e, z.status, int(z.stacks), int(z.src), int(z.depth))
		if z.t < z.dur:
			zones.append(z)


## I nemici dentro una pozza si bagnano.
func _soak_in_pools() -> void:
	if pools.is_empty():
		return
	for e in enemies:
		# I boss che volano passano sopra l'acqua all'asciutto.
		if e.dead or e.under or (e.boss != null and e.boss.def().get("flies", false)):
			continue
		if _in_pool(e.x, e.y):
			if e.status.wet.stacks > 0:
				e.status.wet.t = maxi(e.status.wet.t, 120)
			else:
				StatusSys.apply(self, e, "wet", 1, -1, 1)


# ─── Proiettili e comparse ──────────────────────────────────────────────

func _update_projectiles() -> void:
	var p := player
	for pr: Projectile in projectiles:
		if pr.dead:
			continue
		pr.px = pr.x
		pr.py = pr.y
		# Note che cercano: la velocità ruota verso il giocatore, poco per volta, finché dura la ricerca.
		if pr.home != 0 and pr.home_t > 0:
			pr.home_t -= 1
			var want := atan2(p.y - pr.y, p.x - pr.x)
			var cur := atan2(pr.vy, pr.vx)
			var d := want - cur
			while d > PI:
				d -= PI * 2
			while d < -PI:
				d += PI * 2
			var a := cur + maxf(-pr.home, minf(pr.home, d))
			var sp := MathX.hypot(pr.vx, pr.vy)
			pr.vx = cos(a) * sp
			pr.vy = sin(a) * sp
		pr.x += pr.vx / 60
		pr.y += pr.vy / 60
		# La corrente devia i proiettili nemici (non i tuoi) ma non li spinge fuori: escono solo con la loro velocità.
		var c = null if pr.friendly else EnvSys.current_at(self, pr.x, pr.y)
		if c != null:
			pr.x = MathX.clampf64(pr.x + (c.dx * c.strength) / 60, ax0 + pr.r + 0.5, ax1 - pr.r - 0.5)
			pr.y = MathX.clampf64(pr.y + (c.dy * c.strength) / 60, ay0 + pr.r + 0.5, ay1 - pr.r - 0.5)
		var out_x := pr.x < ax0 + pr.r or pr.x > ax1 - pr.r
		var out_y := pr.y < ay0 + pr.r or pr.y > ay1 - pr.r
		if pr.bounce:
			if out_x:
				pr.vx = -pr.vx
			if out_y:
				pr.vy = -pr.vy
			continue
		pr.life -= 1
		if pr.life <= 0 or out_x or out_y or _hits_obstacle(pr):
			pr.dead = true
			emit({"type": "projHit", "x": pr.x, "y": pr.y, "deflect": false, "reflect": pr.friendly})
			continue
		if pr.friendly:
			var note := GoldNote.target(self, pr.src) if pr.kind == "weapon" else null
			if note != null and HurtBox.dist(note, pr.x, pr.y) < pr.r + GoldNote.RADIUS:
				GoldNote.struck(self)
			for e in enemies:
				if e.dead or e.under or (pr.hit_ids != null and pr.hit_ids.has(e.id)):
					continue
				if HurtBox.dist(e, pr.x, pr.y) >= pr.r + e.def.radius:
					continue
				var m := MathX.hypot(pr.vx, pr.vy)
				if m == 0:
					m = 1
				var direct := pr.kind == "weapon"
				Combat.hit_enemy(self, e, {
					"amount": pr.damage, "src": pr.src, "dx": pr.vx / m, "dy": pr.vy / m, "knock": 90.0 if direct else 120.0,
					"hitstop": 2 if direct else 1, "heavy": pr.pierce > 0, "combo": 0, "kind": pr.kind, "depth": 0 if direct else 1,
				})
				if pr.stick and not e.dead:
					e.stuck = mini(int(weapon.stuckMax) if weapon.id == "arco" else 12, e.stuck + 1)
				if pr.burst:
					pr.burst = false
					Bus.run_effects(self, [{"do": "explode", "radius": 34, "damage": 18}], Bus.ctx(e.x, e.y, null, pr.src, 0), 1)
				if pr.pierce > 0:
					pr.pierce -= 1
					if pr.hit_ids == null:
						pr.hit_ids = {}
					pr.hit_ids[e.id] = true
					continue
				pr.dead = true
				break
			continue
		# Salve d'organo non accordate: colpiscono anche i nemici.
		if pr.kind == "wave":
			var struck := false
			for e in enemies:
				if e.dead or e.under or HurtBox.dist(e, pr.x, pr.y) >= pr.r + e.def.radius:
					continue
				var m := MathX.hypot(pr.vx, pr.vy)
				if m == 0:
					m = 1
				Combat.hit_enemy(self, e, {"amount": EnvSys.organ_enemy_damage(self, pr.damage), "src": -1, "dx": pr.vx / m, "dy": pr.vy / m, "knock": 110.0, "hitstop": 1, "heavy": false, "combo": 0, "kind": "wave", "depth": 1})
				struck = true
				break
			if struck:
				pr.dead = true
				continue
		if MathX.hypot(pr.x - p.x, pr.y - p.y) < pr.r + SimConst.PLAYER_R - 1:
			var m := MathX.hypot(pr.vx, pr.vy)
			if m == 0:
				m = 1
			var res := Combat.hurt_player(self, pr.damage, pr.vx / m, pr.vy / m)
			if res == 2:
				# Parata: il proiettile torna indietro come tuo.
				pr.vx = -pr.vx * 1.4
				pr.vy = -pr.vy * 1.4
				pr.friendly = true
				pr.kind = "reflect"
				pr.src = -1
				pr.damage = MathX.jround(GameData.DIFFICULTY.reflectDamage * 1.5)
				pr.life = 150
			elif res == 1:
				pr.dead = true


func _hits_obstacle(pr: Projectile) -> bool:
	if pr.high or (pr.friendly and Bibliotecario.over_desk(self, pr)):
		return false
	for ob in obstacles:
		if MathX.hypot(pr.x - ob.x, pr.y - ob.y) < ob.r + pr.r and not ob.has("low"):
			return true
	return false


func _update_spawns() -> void:
	for i in range(spawns.size() - 1, -1, -1):
		var s: Dictionary = spawns[i]
		s.t -= 1
		if s.t > 0:
			continue
		enemies.append(EnemySys.create(self, s.def, s.x, s.y, int(s.depth), int(s.parentId), s.elite, s.hpMul))
		emit({"type": "spawn", "x": s.x, "y": s.y})
		spawns.remove_at(i)


func _cleanup() -> void:
	if not silences.is_empty() and tick % 30 == 0:
		silences = silences.filter(func(s): return s.until > tick)
	enemies = enemies.filter(func(e): return not e.dead)
	projectiles = projectiles.filter(func(pr): return not pr.dead)
	pickups = pickups.filter(func(pk): return not pk.dead)


# ─── Debug ──────────────────────────────────────────────────────────────

## Scenario di stress per il criterio di performance: 300 nemici e 1000 proiettili.
func set_stress(on: bool) -> void:
	stress = on
	enemies.clear()
	projectiles.clear()
	spawns.clear()
	if not on:
		if mode == "run":
			enter_node(node)
		return
	var r: Rng = rng.spawn
	for i in 300:
		var def: Dictionary = GameData.ENEMIES.stonatore if i % 3 == 0 else (GameData.ENEMIES.basso if i % 11 == 0 else GameData.ENEMIES.sordina)
		var pt := _random_spawn_point(r)
		enemies.append(EnemySys.create(self, def, pt.x, pt.y))
	for i in 1000:
		var a := r.range_f(0, PI * 2)
		var sp := r.range_f(30, 90)
		var x := r.range_f(ax0 + 6, ax1 - 6)
		var y := r.range_f(ay0 + 6, ay1 - 6)
		Combat.add_shot(self, {"x": x, "y": y, "vx": cos(a) * sp, "vy": sin(a) * sp, "r": 2.0, "damage": 0.0, "life": 1000000000, "bounce": true})


## Libera la stanza all'istante (tasto F4).
func debug_clear_room() -> void:
	for e in enemies:
		if e.dead:
			continue
		e.under = false
		e.shield = 0
		e.hp = 0
		Combat.hit_enemy(self, e, {"amount": 1.0, "src": -1, "dx": 0.0, "dy": 0.0, "knock": 0.0, "hitstop": 0, "heavy": false, "combo": 0, "kind": "effect", "depth": 9})
	spawns.clear()
	room_wave_idx = room_waves.size()


## Va dritto all'anticamera del boss (tasto F8): la mappa si esplora da sola fino al boss.
func debug_go_boss() -> void:
	MapGen.autoplay(map)
	enter_node(map.nodes[map.anteId])


## La stanza del boss del bioma (la mappa si esplora da sola fino a lì): per verifiche e test.
func debug_boss_room() -> Dictionary:
	MapGen.autoplay(map)
	return map.nodes[map.bossId]


## Una stanza del tipo chiesto ("shop", "event", "combat", "miniboss", "fountain", "elite", "cursed"...): se una
## porta da aprire la offre si prende quella, altrimenti la prima porta riceve quel tipo. Per verifiche e test.
## Ritorna {} se non si può.
func debug_room(kind: String) -> Dictionary:
	var is_kind := func(n: Dictionary) -> bool:
		match kind:
			"cursed": return n.cursed
			"elite": return n.elite
			"shop": return n.kind == "shop" and not n.fountain
		return n.kind == kind
	for n in map.nodes:
		if is_kind.call(n):
			return n
	var want := kind
	# Il mini-boss non arriva prima di metà bioma: fin lì si va avanti dalla prima porta.
	var min_c := ceili(int(map.n) / 2.0) if want == "miniboss" else 1
	for guard in 24:
		var f := MapGen.frontier(map)
		if f.is_empty() or int(map.anteId) >= 0:
			return {}
		var pick: Array = f[0]
		var found := false
		for g in f:
			var opts := MapGen.door_options(map, map.nodes[g[0]], g[1])
			if not opts.is_empty() and opts[0].kind == want:
				pick = g
				found = true
		if not found and MapGen.next_choice(map) >= min_c:
			if (want == "miniboss" and biome.minibosses.is_empty()) or (want == "meet" and not Meeting.WHO.has(biome.id)):
				return {}
			var d: Dictionary = map.nodes[pick[0]].doors[pick[1]]
			d.offer = MapGen._make_offer(map, want, Rng.new(Rng.hash_string("%s::debug::%s" % [map.key, want])), [])
			found = true
		var id := MapGen.open_door(map, pick[0], pick[1])
		# Una segreta non sta mai dietro una porta vera: qui le si dà il suo modello.
		if want == "secret" and found and id >= 0:
			map.nodes[id].template = "segreta"
			map.nodes[id].reward = "relic"
		if found and id >= 0 and is_kind.call(map.nodes[id]):
			return map.nodes[id]
	return {}


## Entra nella stanza con la prova nascosta, già pulita, davanti al segno.
func debug_hidden() -> void:
	for guard in 24:
		var at: int = map.nodes.find_custom(func(n): return n.has("hiddenId"))
		var f := MapGen.frontier(map)
		if at >= 0:
			enter_node(map.nodes[at], map.nodes[at].doors[0])
			room_waves = []
			room_wave_timer = 0
			enemies.clear()
			spawns.clear()
			player.x = hidden.x
			player.y = hidden.y + 34
			player.px = player.x
			player.py = player.y
			return
		if f.is_empty():
			return
		MapGen.open_door(map, f[0][0], f[0][1])


## Esplora da sola `count` scelte (sempre la prima porta): minimappa piena per le verifiche. Con `branch` sceglie
## ogni volta la porta numero `branch` (modulo quante sono).
func debug_explore(count: int, branch := 0) -> void:
	for i in count:
		var f := MapGen.frontier(map)
		if f.is_empty() or int(map.anteId) >= 0:
			break
		var g: Array = f[branch % f.size()]
		var id := MapGen.open_door(map, g[0], g[1])
		if id >= 0:
			map.nodes[id].visited = true
	node.visited = true
	doors = _build_doors(node)


## Entra nell'ultima stanza aperta (quella con le porte ancora da scegliere) a stanza pulita, davanti alle porte:
## per gli screenshot delle icone sulle porte.
func debug_frontier_room() -> void:
	var f := MapGen.frontier(map)
	if not f.is_empty() and int(f[0][0]) != int(node.id):
		var n: Dictionary = map.nodes[f[0][0]]
		enter_node(n, n.doors[0])
	debug_clear_room()
	enemies.clear()
	spawns.clear()
	cleared = true


## Numero come lo scrive JavaScript nei template (`${n}`): interi senza ".0".
static func _js_num(v: float) -> String:
	if v == floor(v) and absf(v) < 1e15:
		return str(int(v))
	return str(v)


## Impronta dello stato, usata dai test di determinismo.
func state_hash() -> String:
	var p := player
	var acc := "%d|%d|%.4f|%.4f|%s|%d|%d|%d|%s|%d|%d" % [tick, node.id, p.x, p.y, _js_num(p.hp), notes, kills, chords, ",".join(relics), enemies.size(), projectiles.size()]
	for e in enemies:
		acc += "|%s:%.3f:%.3f:%.2f" % [e.def.id, e.x, e.y, e.hp]
	return acc
