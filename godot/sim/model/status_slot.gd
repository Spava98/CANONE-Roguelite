class_name StatusSlot
extends RefCounted

var stacks := 0
var t := 0
var tick := 0
var src := -1


## Mappa id stato → StatusSlot con tutti gli stati a zero (createStatusMap).
static func new_map() -> Dictionary:
	var m := {}
	for id in GameData.STATUS_IDS:
		m[id] = StatusSlot.new()
	return m
