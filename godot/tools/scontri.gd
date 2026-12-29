extends SceneTree
## Uno per uno, gli scontri coi boss dentro run intere giocate dal bot: vita all'entrata e all'uscita, durata, danni per attacco.
## Serve a tarare i boss (docs/plan/bilanciamento-stanze.md). Avvio dalla cartella godot/:
##   … --headless --path . -s res://tools/scontri.gd -- [runs=8] [from=0] [fino=1] [semi=3,8,12]
## `fino` è l'ultimo bioma da giocare (0 Navata, 1 Canneto, …), `semi` un elenco di seed al posto di `runs` e `from`. Una riga per scontro:
##   SCONTRO seed strumento bioma boss esito tick vita_entrata vita_uscita vita_max danni_presi voci {attacco: danni}

const ROOM_LIMIT := 60 * 60 * 4


func _init() -> void:
	var runs := 8
	var from := 0
	var last := 99
	var seeds := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("runs="):
			runs = int(a.trim_prefix("runs="))
		elif a.begins_with("from="):
			from = int(a.trim_prefix("from="))
		elif a.begins_with("fino="):
			last = int(a.trim_prefix("fino="))
		elif a.begins_with("semi="):
			seeds = Array(a.trim_prefix("semi=").split(",")).map(func(s): return int(s))
	for n in (range(from, from + runs) if seeds.is_empty() else seeds):
		_play(n, last)
	quit()


func _play(n: int, last: int) -> void:
	var weapon: String = GameData.WEAPON_IDS[n % GameData.WEAPON_IDS.size()]
	var w := World.new("SIM%d" % n, {"weapon": weapon, "arrangement": "%s_base" % weapon})
	var bot := Bot.new()
	var fight := {}
	var node: int = w.node.id
	var room_ticks := 0
	while w.biome_index <= last and room_ticks < ROOM_LIMIT:
		w.step(bot.input(w))
		room_ticks = room_ticks + 1 if w.node.id == node else 0
		node = w.node.id
		var b := w.boss
		if fight.is_empty() and b != null and not b.dead and b.boss != null:
			fight = {"id": b.def.id, "biome": w.biome_index, "t0": w.tick, "hp": w.player.hp, "hurt": 0.0, "by": {}}
		for e in w.events:
			if e.type == "hurt" and not fight.is_empty():
				fight.hurt += e.damage
				var what: String = str(w.last_damage_by)
				if what == fight.id and b != null and b.boss != null:
					what = b.boss.attack if b.boss.attack != "" else "corpo"
				fight.by[what] = fight.by.get(what, 0.0) + e.damage
		w.events.clear()
		var over := w.phase == "dead" or w.phase == "victory"
		if not fight.is_empty() and (over or b == null or b.dead):
			print("SCONTRO SIM%d %s %d %s %s %d %d %d %d %d %d %s" % [n, weapon, fight.biome, fight.id, "morto" if w.phase == "dead" else "vinto",
				w.tick - fight.t0, fight.hp, w.player.hp, w.player.max_hp, fight.hurt, w.relics.size(), JSON.stringify(fight.by)])
			fight = {}
		if over:
			break
	print("FINE SIM%d %s %d %s %s" % [n, weapon, w.biome_index, w.phase, w.node.kind])
