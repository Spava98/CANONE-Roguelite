extends TestCase
## Mappe e ondate devono coincidere con la versione TS (golden/maps.json e golden/waves.json).


func test_maps_match_ts() -> void:
	var g = golden("maps.json")
	if g == null:
		return
	var biomes := {}
	for b in GameData.BIOMES:
		biomes[b.id] = b
	for row in g:
		var m := MapGen.generate(row.seed, biomes[row.biome])
		check_eq(MapGen.map_hash(m), row.hash, "mappa %s / %s" % [row.seed, row.biome])


func test_waves_match_ts() -> void:
	var g = golden("waves.json")
	if g == null:
		return
	for row in g:
		var rng := Rng.new(Rng.hash_string("%s::%d::%s" % [row.seed, int(row.depth), "true" if row.elite else "false"]))
		var waves := Director.plan_enemy_waves(int(row.depth), rng, row.elite)
		var got := []
		for wv in waves:
			var ids := []
			for e in wv:
				ids.append("%s+%s" % [e.def.id, e.elite] if e.elite != null else e.def.id)
			got.append(ids)
		check_eq(got, row.waves, "ondate %s prof. %d élite %s" % [row.seed, row.depth, row.elite])
