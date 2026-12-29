extends SceneTree
## Quante run servono perché tornino tutti nel Sagrato (docs/plan/sagrato-desolato.md §17): il bot comincia da un profilo nuovo
## e gioca una run dopo l'altra finché non ci sono tutti e cinque, o fino a LIMIT run. Non compra niente all'Organo.
## Avvio dalla cartella godot/:
##   Godot_v4.6.2-stable_win64_console.exe --headless --path . -s res://tools/ritorni.gd -- [profili=N] [from=N] [danni=2] [salta=0.5]
## `danni` moltiplica i colpi subiti (un giocatore meno bravo del bot); `salta` è la probabilità che in una run non si accorga di
## un incontro, persona per persona. Una riga per profilo: a quale run è tornato ognuno (0: mai), quante run e quanti bloccati.

const LIMIT := 40
const MAX_TICKS := 60 * 60 * 60
const ROOM_LIMIT := 60 * 60 * 4


func _init() -> void:
	var many := 8
	var from := 0
	var hurt := 1.0
	var skip := 0.0
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		match a.get_slice("=", 0):
			"profili": many = int(v)
			"from": from = int(v)
			"danni": hurt = float(v)
			"salta": skip = float(v)
	for i in range(from, from + many):
		_career(i, hurt, skip)
	quit()


func _career(i: int, hurt: float, skip: float) -> void:
	var p := Profile.new_profile()
	var when := {}
	var stuck := 0
	var ticks := 0
	var luck := Rng.new(i + 1)
	while p.runs < LIMIT and not Profile.missing(p).is_empty():
		var weapon: String = GameData.WEAPON_IDS[(i + p.runs) % GameData.WEAPON_IDS.size()]
		var meet := Profile.missing(p).filter(func(id): return not Meeting.WHO.values().has(id) or luck.next() >= skip)
		var w := World.new("RITORNO%dX%d" % [i, p.runs], {"weapon": weapon, "arrangement": "%s_base" % weapon, "unlocks": [], "meet": meet})
		w.rules.enemyDamage *= hurt
		var bot := Bot.new()
		var node := -1
		var since := 0
		var outcome := "abandon"
		for t in MAX_TICKS:
			w.step(bot.input(w))
			for e in w.events:
				if e.type == "rescued":
					p = Profile.rescue(p, e.npc)
					when[e.npc] = p.runs + 1
			w.events.clear()
			if w.phase == "dead" or w.phase == "victory":
				outcome = w.phase
				break
			since = since + 1 if w.node.id == node else 0
			node = w.node.id
			if since > ROOM_LIMIT:
				stuck += 1
				print("BLOCCATA RITORNO%dX%d %s %s" % [i, p.runs, w.node.kind, w.node.get("template", "")])
				break
		ticks += w.tick
		p = Profile.apply_run(p, w.run_result(outcome)).profile
		if not when.has("maestro"):
			when.maestro = p.runs
	print("PROFILO %d %s %d %d %d" % [i, " ".join(Profile.RETURNS.map(func(id): return str(when.get(id, 0)))), p.runs, stuck, ticks])
