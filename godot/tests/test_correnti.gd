extends SimCase
## I canali della Navata (view/navata_env.gd): filoni e schiuma stanno in uno shader. Disegnati uno per uno rendevano lenta la
## stanza «diagonale» (6 ms a fotogramma).

func test_i_filoni_stanno_nello_shader() -> void:
	for id in GameData.ROOMS:
		var i := 0
		for q in GameData.ROOMS[id].get("currents", []):
			var cu := {"x": float(q[0]), "y": float(q[1]), "w": float(q[2]), "h": float(q[3]), "dx": float(q[4]), "dy": float(q[5]), "strength": float(q[6])}
			var across: float = cu.h if cu.dx != 0 else cu.w
			check_eq(NavataEnv._lanes(cu, i).size(), maxi(1, int(across / 5)), "%s: nessun filone tagliato" % id)
			i += 1


## Ridisegnati a ogni tick restano solo ostacoli e foglie: pochi rettangoli anche nel canale più grande.
func test_nodi_creati_e_tolti() -> void:
	var w := World.new("CORRENTI", {})
	var n := w.debug_room("combat")
	n.template = "diagonale"
	n.parts = []
	n.size = [1, 1]
	w.enter_node(n)
	var water := Node2D.new()
	var ground := Node2D.new()
	NavataEnv._sync_currents(water, ground, w)
	check_eq(ground.get_child_count(), 2, "un nodo di filoni per canale")
	NavataEnv._sync_currents(water, ground, w)
	check_eq(ground.get_child_count(), 2, "sempre gli stessi")
	for k in ["lane", "wob"]:
		check_eq(ground.get_child(0).material.get_shader_parameter(k).size(), NavataEnv.MAX_LANES, k)
	NavataEnv.clear_water()
	check(ground.get_children().all(func(x): return x.is_queued_for_deletion()), "tolti cambiando bioma")
	water.free()
	ground.free()


static func _room(tpl: String, mirror: bool) -> World:
	var w := World.new("CORRENTI", {})
	var n := w.debug_room("combat")
	n.template = tpl
	n.mirror = mirror
	n.parts = []
	n.size = [1, 1]
	w.enter_node(n)
	return w


## Due canali che si toccano stanno sempre in un gorgo, disegnato come un fiume solo: separati, le sponde si taglierebbero.
func test_nessun_canale_si_incastra() -> void:
	for id in GameData.ROOMS:
		for mirror in [false, true]:
			var w := _room(id, mirror)
			var loops := NavataLoop.find(w)
			check_eq(loops.size(), 1 if id == "gorgo" else 0, "%s: gorghi" % id)
			for i in w.currents.size():
				for j in range(i + 1, w.currents.size()):
					if NavataLoop._rect(w.currents[i]).intersects(NavataLoop._rect(w.currents[j])):
						check(loops.any(func(g): return i >= g.first and j < g.first + 4), "%s: canali %d e %d" % [id, i, j])


## L'acqua disegnata gira nel verso in cui spinge, senza salti e sempre dentro le sponde.
func test_il_gorgo_gira_come_spinge() -> void:
	for mirror in [false, true]:
		var w := _room("gorgo", mirror)
		var g: Dictionary = NavataLoop.find(w)[0]
		var v: float = g.wide / 2
		var long := NavataLoop.length_at(g, v)
		var bad := 0
		for s in int(long):
			var p := NavataLoop.point(g, s, v)
			var step := NavataLoop.point(g, s + 1.0, v) - p
			if not NavataLoop.wet(g, p.x, p.y) or absf(step.length() - 1.0) > 0.05:
				bad += 1
			var on := w.currents.filter(func(c): return NavataLoop._rect(c).has_point(p))
			# Agli angoli i canali sono due e l'acqua sta girando: il verso si controlla nei tratti dritti.
			if on.size() == 1 and absf(step.x * step.y) < 0.001 and step.dot(Vector2(on[0].dx, on[0].dy)) < 0.9:
				bad += 1
		check_eq(bad, 0, "specchiato %s" % mirror)


func test_nodi_del_gorgo_tolti() -> void:
	var w := _room("gorgo", false)
	var water := Node2D.new()
	var ground := Node2D.new()
	NavataEnv._sync_currents(water, ground, w)
	check_eq([water.get_child_count(), ground.get_child_count()], [1, 1], "un fiume solo")
	NavataEnv.clear_water()
	check((water.get_children() + ground.get_children()).all(func(x): return x.is_queued_for_deletion()), "tolti cambiando bioma")
	water.free()
	ground.free()
