extends SceneTree
## Quante run servono per trovare i personaggi e i fogli (docs/plan/segreti.md §10): il bot comincia da un profilo nuovo e gioca una run
## dopo l'altra, con tutto ciò che il gioco passa a una run vera, finché non ha i cinque personaggi o fino a LIMIT run. Non compra
## niente all'Organo e non cerca le imprese: le fa se capitano.
## Avvio dalla cartella godot/:
##   Godot_v4.6.2-stable_win64_console.exe --headless --path . -s res://tools/carriere.gd -- [profili=N] [from=N] [danni=2]
## `danni` moltiplica i colpi subiti (un giocatore meno bravo del bot). Una riga per profilo: a quale run ogni personaggio (0: mai),
## poi run giocate, vittorie, fogli letti, segreti con un oggetto, indizi dell'Eco, run fermate (uno scontro oltre i 4 minuti).

const LIMIT := 20
const MAX_TICKS := 60 * 60 * 60
const ROOM_LIMIT := 60 * 60 * 4
const FIVE := ["solista", "gemella", "organista", "muta", "campanaro"]


func _init() -> void:
	var many := 4
	var from := 0
	var hurt := 1.0
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		match a.get_slice("=", 0):
			"profili": many = int(v)
			"from": from = int(v)
			"danni": hurt = float(v)
	for i in range(from, from + many):
		_career(i, hurt)
	quit()


func _career(i: int, hurt: float) -> void:
	var p := Profile.new_profile()
	p.returns = {}
	var when := {}
	var stuck := 0
	var hints := 0
	while p.runs < LIMIT and FIVE.any(func(id): return not when.has(id)):
		var weapon: String = GameData.WEAPON_IDS[(i + p.runs) % GameData.WEAPON_IDS.size()]
		var w := RunSave.world_for({
			"seed": "CARRIERA%dX%d" % [i, p.runs], "weapon": weapon, "arrangement": "%s_base" % weapon, "character": "corifea", "heat": {},
			"pool": RunCode.pool_of(p.unlocks), "meet": Profile.missing(p), "secrets": Feats.missing(p), "pages": Pages.missing(p), "hidden": Hidden.split(p.secrets),
		}, false)
		w.rules.enemyDamage *= hurt
		var bot := Bot.new()
		var node := -1
		var since := 0
		var outcome := "abandon"
		for t in MAX_TICKS:
			w.step(bot.input(w))
			for e in w.events:
				match e.type:
					"rescued":
						p = Profile.rescue(p, e.npc)
					"feat":
						p.unlocks.append("char_" + e.id)
						when[e.id] = p.runs + 1
					"page":
						p = Pages.read(p, e.id)
					"hiddenFound":
						p.secrets.append(e.id)
			w.events.clear()
			if w.phase == "dead" or w.phase == "victory":
				outcome = w.phase
				break
			since = since + 1 if w.node.id == node else 0
			node = w.node.id
			if since > ROOM_LIMIT:
				stuck += 1
				print("BLOCCATA CARRIERA%dX%d %s %s" % [i, p.runs, w.node.kind, w.node.get("template", "")])
				break
		p = Unlocks.grant_debut(Profile.apply_run(p, w.run_result(outcome)).profile).profile
		var h := Pages.hint(p)
		if h != "":
			p = Pages.hinted(p, h)
			hints += 1
	print("CARRIERA %d %s %d %d %d %d %d %d" % [i, " ".join(FIVE.map(func(id): return str(when.get(id, 0)))), p.runs, p.wins, p.pages.size(), p.secrets.size(), hints, stuck])
