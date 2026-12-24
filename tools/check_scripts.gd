extends SceneTree
## Comprobación rápida de scripts y escenas (se ejecuta en CI antes de exportar).
## Uso: godot --headless --path . --script res://tools/check_scripts.gd

func _init() -> void:
	var failures: Array = []
	var checked_scripts := 0
	var dirs := ["res://scripts/core", "res://scripts/gfx", "res://scripts/game", "res://scripts/ui"]
	for d in dirs:
		var da := DirAccess.open(d)
		if da == null:
			failures.append("No se pudo abrir el directorio %s" % d)
			continue
		for f in da.get_files():
			if f.ends_with(".gd"):
				checked_scripts += 1
				var path := "%s/%s" % [d, f]
				var res = load(path)
				if res == null or not (res is Script):
					failures.append("Script inválido: %s" % path)
				elif not (res as Script).can_instantiate():
					failures.append("Script no instanciable: %s" % path)
	var checked_scenes := 0
	var sd := DirAccess.open("res://scenes")
	if sd == null:
		failures.append("No se pudo abrir res://scenes")
	else:
		for f in sd.get_files():
			if f.ends_with(".tscn"):
				checked_scenes += 1
				var path := "res://scenes/%s" % f
				var ps = load(path)
				if ps == null or not (ps is PackedScene):
					failures.append("Escena inválida: %s" % path)
					continue
				var inst = (ps as PackedScene).instantiate()
				if inst == null:
					failures.append("No se pudo instanciar: %s" % path)
				else:
					inst.free()
	# Recursos imprescindibles
	for req in ["res://assets/icon.png", "res://assets/icon_192.png", "res://assets/icon_foreground_432.png", "res://assets/icon_background_432.png"]:
		if not ResourceLoader.exists(req):
			failures.append("Falta recurso: %s" % req)
	for req in ["res://assets/audio/music/menu.ogg", "res://assets/audio/music/world.ogg", "res://assets/audio/music/dungeon.ogg"]:
		if not ResourceLoader.exists(req):
			failures.append("Falta audio: %s" % req)
	for sfx in ["attack", "damage", "buy", "portal", "chest", "click", "dodge", "victory", "levelup"]:
		var req2 := "res://assets/audio/sfx/%s.ogg" % sfx
		if not ResourceLoader.exists(req2):
			failures.append("Falta audio: %s" % req2)
	print("check_scripts: %d scripts, %d escenas comprobados" % [checked_scripts, checked_scenes])
	if failures.is_empty():
		print("CHECK_OK")
		quit(0)
	else:
		for msg in failures:
			printerr("CHECK_FAIL: %s" % msg)
		print("CHECK_FAILED (%d)" % failures.size())
		quit(1)
