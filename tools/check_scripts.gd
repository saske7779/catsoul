extends Node
## Comprobación de scripts, escenas, iconos y audio (se ejecuta en CI antes de exportar).
## Debe lanzarse como escena para que los autoloads estén disponibles:
##   godot --headless --path . res://tools/check_scripts.tscn


func _ready() -> void:
	var failures: Array = []
	var checked_scripts := 0
	var checked_scenes := 0

	# 1) Todos los scripts del proyecto compilan y son instanciables.
	for d in ["res://scripts/core", "res://scripts/gfx", "res://scripts/game", "res://scripts/ui"]:
		var da := DirAccess.open(d)
		if da == null:
			failures.append("No se pudo abrir el directorio %s" % d)
			continue
		for f in da.get_files():
			if f.ends_with(".gd"):
				checked_scripts += 1
				var path := "%s/%s" % [d, f]
				var res: Resource = load(path)
				if res == null or not (res is Script):
					failures.append("Script inválido: %s" % path)
				elif not (res as Script).can_instantiate():
					failures.append("Script no instanciable: %s" % path)

	# 2) Todas las escenas existen, son PackedScene y se pueden instanciar.
	var sd := DirAccess.open("res://scenes")
	if sd == null:
		failures.append("No se pudo abrir res://scenes")
	else:
		for f in sd.get_files():
			if f.ends_with(".tscn"):
				checked_scenes += 1
				var path := "res://scenes/%s" % f
				var ps: Resource = load(path)
				if ps == null or not (ps is PackedScene):
					failures.append("Escena inválida: %s" % path)
					continue
				var inst: Node = (ps as PackedScene).instantiate()
				if inst == null:
					failures.append("No se pudo instanciar: %s" % path)
				else:
					inst.free()

	# 3) Recursos imprescindibles.
	for req in [
		"res://assets/icon.png", "res://assets/icon_192.png",
		"res://assets/icon_foreground_432.png", "res://assets/icon_background_432.png",
		"res://assets/fonts/Poppins-Medium.ttf", "res://assets/fonts/Poppins-SemiBold.ttf",
		"res://assets/fonts/Poppins-Bold.ttf", "res://assets/fonts/LilitaOne-Regular.ttf",
	]:
		if not ResourceLoader.exists(req):
			failures.append("Falta recurso: %s" % req)
	for req2 in [
		"res://assets/audio/music/menu.ogg", "res://assets/audio/music/world.ogg",
		"res://assets/audio/music/dungeon.ogg",
	]:
		if not ResourceLoader.exists(req2):
			failures.append("Falta audio: %s" % req2)
	for sfx in ["attack", "damage", "buy", "portal", "chest", "click", "dodge", "victory", "levelup", "jump", "splash"]:
		var req3 := "res://assets/audio/sfx/%s.ogg" % sfx
		if not ResourceLoader.exists(req3):
			failures.append("Falta audio: %s" % req3)
	for icon_name in ["attack", "dodge", "interact", "pause", "coin", "heart", "bolt", "potion"]:
		var req4 := "res://assets/icons/%s.svg" % icon_name
		if not ResourceLoader.exists(req4):
			failures.append("Falta icono: %s" % req4)

	# 4) Autoloads y datos básicos.
	for autoload_name in ["Loc", "GameData", "AudioManager", "Router"]:
		if get_node_or_null("/root/%s" % autoload_name) == null:
			failures.append("Autoload ausente: %s" % autoload_name)
	if Catalog.SKINS.size() < 8:
		failures.append("Catálogo: se esperaban 8 gatos")
	if Catalog.WEAPONS.size() < 4:
		failures.append("Catálogo: se esperaban 4 armas")
	if Catalog.WAVES.size() != 4:
		failures.append("Catálogo: se esperaban 4 oleadas")
	if Catalog.CHESTS.size() < 5:
		failures.append("Catálogo: se esperaban al menos 5 cofres")

	print("check_scripts: %d scripts, %d escenas comprobados" % [checked_scripts, checked_scenes])
	if failures.is_empty():
		print("CHECK_OK")
		get_tree().quit(0)
	else:
		for msg in failures:
			printerr("CHECK_FAIL: %s" % msg)
		print("CHECK_FAILED (%d)" % failures.size())
		get_tree().quit(1)
