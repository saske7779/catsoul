extends Control
## Inventario: estadísticas del jugador, vista previa, gatos y armas en posesión, pociones.

var _from: String = "menu"
var _leaving: bool = false
var _preview: PreviewStage = null
var _money_pill: PanelContainer = null
var _level_pill: PanelContainer = null
var _equipped_label: Label = null
var _loadout_label: Label = null
var _xp_bar: ProgressBar = null
var _xp_label: Label = null
var _stats_box: VBoxContainer = null
var _skins_list: VBoxContainer = null
var _weapons_list: VBoxContainer = null
var _potions_box: VBoxContainer = null
var _toast_wrap: CenterContainer = null
var _toast_label: Label = null
var _toast_tw: Tween = null


func _ready() -> void:
	get_tree().paused = false
	theme = UiKit.theme()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_from = str(Router.payload.get("from", "menu"))
	AudioManager.play_music("menu")
	_build_ui()
	GameData.changed.connect(_refresh_all)
	_refresh_all()
	Router.fade_in(0.45)


func _exit_tree() -> void:
	if GameData.changed.is_connected(_refresh_all):
		GameData.changed.disconnect(_refresh_all)


# ================================================================== UI ====
func _build_ui() -> void:
	UiKit.add_background(self, Color("21305a"), Color("0d0b1c"))

	# ---- Barra superior ----
	var bar := UiKit.hbox(14)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bar)
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.offset_left = 30
	bar.offset_right = -30
	bar.offset_top = 18
	bar.offset_bottom = 84

	var back := UiKit.button(Loc.t("back"), "secondary", 21, Vector2(136, 52))
	back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(_go_back)
	bar.add_child(back)
	var bar_icon := UiKit.icon("bag", 40, UiKit.ACCENT)
	bar_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_child(bar_icon)
	var tl := UiKit.title(Loc.t("inv_title"), 44, UiKit.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_child(tl)
	_level_pill = UiKit.pill("star", "%s %d" % [Loc.t("level"), GameData.level], UiKit.ACCENT, 21)
	_level_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_child(_level_pill)
	_money_pill = UiKit.pill("coin", str(GameData.money), UiKit.GOLD, 23)
	_money_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_child(_money_pill)

	# ---- Contenido en tres columnas ----
	var content := UiKit.hbox(16)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(content)
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.offset_left = 30
	content.offset_right = -30
	content.offset_top = 94
	content.offset_bottom = -20

	# ---- Columna izquierda: vista + estadísticas ----
	var left := UiKit.panel(16, 12)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 0.31
	content.add_child(left)
	var left_col := UiKit.vbox(6)
	left.add_child(left_col)

	_preview = PreviewStage.new()
	_preview.name = "InventoryPreview"
	_preview.custom_minimum_size = Vector2(300, 190)
	_preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_col.add_child(_preview)

	_equipped_label = UiKit.label("", 22, UiKit.GOLD, "bold", HORIZONTAL_ALIGNMENT_CENTER)
	_equipped_label.clip_text = true
	left_col.add_child(_equipped_label)

	_loadout_label = UiKit.wrap_label("", 14, UiKit.MUTED, "reg", HORIZONTAL_ALIGNMENT_CENTER)
	left_col.add_child(_loadout_label)

	var xp_row := UiKit.hbox(8)
	xp_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_col.add_child(xp_row)
	xp_row.add_child(UiKit.label("XP", 15, UiKit.MUTED, "bold"))
	_xp_bar = UiKit.progress(UiKit.TEAL, Vector2(0, 12), 6)
	_xp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_xp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	xp_row.add_child(_xp_bar)
	_xp_label = UiKit.label("", 15, UiKit.MUTED, "semi", HORIZONTAL_ALIGNMENT_RIGHT)
	xp_row.add_child(_xp_label)

	left_col.add_child(UiKit.spacer(2, 0))
	var stats_title_row := UiKit.hbox(8)
	stats_title_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_col.add_child(stats_title_row)
	stats_title_row.add_child(UiKit.icon("star", 22, UiKit.ACCENT))
	stats_title_row.add_child(UiKit.label(Loc.t("inv_stats"), 20, UiKit.TEXT, "semi"))

	_stats_box = UiKit.vbox(4)
	left_col.add_child(_stats_box)

	# ---- Columna central: gatos ----
	var mid := UiKit.panel(16, 12)
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.size_flags_stretch_ratio = 0.37
	content.add_child(mid)
	var mid_col := UiKit.vbox(8)
	mid.add_child(mid_col)
	mid_col.add_child(_section_title("cat", Loc.t("inv_skins"), UiKit.ACCENT, true))
	var skins_scroll := _make_scroll()
	mid_col.add_child(skins_scroll)
	_skins_list = UiKit.vbox(8)
	_skins_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll_margin(skins_scroll).add_child(_skins_list)
	var skins_hint := UiKit.label(Loc.t("inv_locked_hint"), 14, Color(UiKit.MUTED.r, UiKit.MUTED.g, UiKit.MUTED.b, 0.85), "reg")
	skins_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mid_col.add_child(skins_hint)

	# ---- Columna derecha: armas + pociones ----
	var right := UiKit.panel(16, 12)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.size_flags_stretch_ratio = 0.32
	content.add_child(right)
	var right_col := UiKit.vbox(8)
	right.add_child(right_col)
	right_col.add_child(_section_title("attack", Loc.t("inv_weapons"), UiKit.ACCENT, true))
	var weapons_scroll := _make_scroll()
	weapons_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_col.add_child(weapons_scroll)
	_weapons_list = UiKit.vbox(8)
	_weapons_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll_margin(weapons_scroll).add_child(_weapons_list)

	right_col.add_child(UiKit.spacer(2, 0))
	right_col.add_child(_section_title("potion", Loc.t("inv_potions"), UiKit.GREEN, false))
	_potions_box = UiKit.vbox(4)
	right_col.add_child(_potions_box)

	# ---- Toast ----
	_toast_wrap = CenterContainer.new()
	_toast_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_wrap.theme = UiKit.theme()
	add_child(_toast_wrap)
	_toast_wrap.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_toast_wrap.offset_top = 96
	_toast_wrap.offset_bottom = 148
	var toast_panel := UiKit.panel(26, 9, Color(0.08, 0.06, 0.16, 0.94), 22, UiKit.ACCENT, 2)
	toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_wrap.add_child(toast_panel)
	_toast_label = UiKit.label("", 20, UiKit.TEXT, "semi", HORIZONTAL_ALIGNMENT_CENTER)
	toast_panel.add_child(_toast_label)
	_toast_wrap.modulate.a = 0.0


func _section_title(icon_name: String, text: String, color: Color, with_bar: bool) -> HBoxContainer:
	var row := UiKit.hbox(8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic := UiKit.icon(icon_name, 24, color)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(ic)
	var lbl := UiKit.label(text, 21, UiKit.TEXT, "semi")
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(lbl)
	if with_bar:
		var bar := ColorRect.new()
		bar.color = Color(color.r, color.g, color.b, 0.35)
		bar.custom_minimum_size = Vector2(0, 3)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(bar)
	return row


func _make_scroll() -> ScrollContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus = true
	return sc


func _scroll_margin(sc: ScrollContainer) -> MarginContainer:
	var m := MarginContainer.new()
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.add_theme_constant_override("margin_right", 8)
	m.add_theme_constant_override("margin_bottom", 4)
	sc.add_child(m)
	return m


# ============================================================ REFRESH ====
func _refresh_all() -> void:
	if _money_pill != null and is_instance_valid(_money_pill):
		UiKit.set_pill_text(_money_pill, str(GameData.money))
	if _level_pill != null and is_instance_valid(_level_pill):
		UiKit.set_pill_text(_level_pill, "%s %d" % [Loc.t("level"), GameData.level])
	_refresh_preview()
	_refresh_xp()
	_refresh_stats()
	_refresh_collections()
	_refresh_potions()


func _refresh_preview() -> void:
	if _preview != null and is_instance_valid(_preview):
		_preview.set_preview(GameData.skin_data(), GameData.weapon_stats())
	if _equipped_label != null and is_instance_valid(_equipped_label):
		var sk := GameData.skin_data()
		var wp := GameData.weapon_stats()
		_equipped_label.text = "%s  ·  %s" % [Loc.t(str(sk["name"])), Loc.t(str(wp["name"]))]
	if _loadout_label != null and is_instance_valid(_loadout_label):
		var wp2 := GameData.weapon_stats()
		var role := Catalog.weapon_role(str(wp2.get("role", "guerrero")))
		var special_key := "special_%s" % str(wp2.get("special", "cone"))
		var lines: Array = []
		lines.append("%s: %s  ·  %s: %s" % [Loc.t("stat_role"), Loc.t(str(role.get("name", "role_guerrero"))), Loc.t("stat_special"), Loc.t(special_key)])
		var pet := GameData.pet_data()
		if pet.is_empty():
			lines.append("%s: %s" % [Loc.t("tab_pets"), Loc.t("pet_none")])
		else:
			lines.append("%s: %s (%s)" % [Loc.t("tab_pets"), Loc.t(str(pet.get("name", ""))), _pet_bonus_text(pet)])
		var ptext := ""
		for cid in GameData.party:
			var comp := Catalog.companion(str(cid))
			if comp.is_empty():
				continue
			if ptext != "":
				ptext += ", "
			ptext += Loc.t(str(comp.get("name", "")))
		lines.append("%s: %s" % [Loc.t("party_title"), ptext if ptext != "" else Loc.t("pet_none")])
		var fb := GameData.active_food_buff()
		if fb.is_empty():
			lines.append(Loc.t("buff_none"))
		else:
			var secs_i := maxi(0, int(ceil(GameData.food_seconds_left())))
			lines.append(Loc.t("buff_active") % [Loc.t("buff_%s" % str(fb.get("buff", ""))), Loc.t("buff_time") % [secs_i / 60, secs_i % 60]])
		_loadout_label.text = "\n".join(lines)


func _pet_bonus_text(pet: Dictionary) -> String:
	var bonus := str(pet.get("bonus", ""))
	var amount := int(pet.get("amount", 0))
	match bonus:
		"hp":
			return Loc.t("pet_bonus_hp") % amount
		"speed", "damage", "money", "xp":
			return Loc.t("pet_bonus_%s" % bonus) % amount
	return ""


func _refresh_xp() -> void:
	if _xp_bar != null and is_instance_valid(_xp_bar):
		_xp_bar.value = GameData.xp_progress()
	if _xp_label != null and is_instance_valid(_xp_label):
		_xp_label.text = "%d / %d" % [GameData.xp, Catalog.xp_to_next(GameData.level)]


func _clear(node: Node) -> void:
	if node == null or not is_instance_valid(node):
		return
	for ch in node.get_children():
		node.remove_child(ch)
		ch.queue_free()


func _stat_row(icon_name: String, icon_col: Color, label_text: String, value_text: String) -> HBoxContainer:
	var row := UiKit.hbox(8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic := UiKit.icon(icon_name, 22, icon_col)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(ic)
	var l := UiKit.label(label_text, 17, UiKit.MUTED, "reg")
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	var v := UiKit.label(value_text, 19, UiKit.TEXT, "semi", HORIZONTAL_ALIGNMENT_RIGHT)
	row.add_child(v)
	return row


func _refresh_stats() -> void:
	if _stats_box == null or not is_instance_valid(_stats_box):
		return
	_clear(_stats_box)
	var best_wave := clampi(GameData.dungeon_best_wave, 0, Catalog.total_waves())
	_stats_box.add_child(_stat_row("star", UiKit.ACCENT, Loc.t("stat_level"), "%d" % GameData.level))
	_stats_box.add_child(_stat_row("heart", UiKit.DANGER, Loc.t("stat_hp"), "%d" % GameData.max_hp()))
	_stats_box.add_child(_stat_row("bolt", UiKit.TEAL, Loc.t("stat_en"), "%d" % GameData.max_energy()))
	_stats_box.add_child(_stat_row("coin", UiKit.GOLD, Loc.t("stat_money"), "%d" % GameData.money))
	_stats_box.add_child(_stat_row("shield", Color(0.72, 0.56, 1.0), Loc.t("stat_clears"), "%d" % GameData.dungeon_clears))
	_stats_box.add_child(_stat_row("trophy", UiKit.GOLD, Loc.t("stat_best_wave"), "%d / %d" % [best_wave, Catalog.total_waves()]))
	_stats_box.add_child(_stat_row("skull", Color(0.85, 0.62, 0.95), Loc.t("stat_kills"), "%d" % GameData.total_kills))
	if GameData.dungeon_best_time > 0.0:
		_stats_box.add_child(_stat_row("play", UiKit.GREEN, Loc.t("res_time"), UiKit.format_time(GameData.dungeon_best_time)))


func _swatch(color: Color, icon_name: String, icon_col: Color, size: float = 46.0) -> Panel:
	var sw := Panel.new()
	sw.custom_minimum_size = Vector2(size, size)
	sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sw.add_theme_stylebox_override("panel", UiKit.sb(color, 14, Color(1, 1, 1, 0.28), 2, 0, 0))
	if ResourceLoader.exists("res://assets/icons/%s.svg" % icon_name):
		var ic := UiKit.icon(icon_name, size * 0.56, icon_col)
		sw.add_child(ic)
		var m := size * 0.22
		ic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		ic.offset_left = m
		ic.offset_top = m
		ic.offset_right = -m
		ic.offset_bottom = -m
	return sw


func _owned_card(sw: Control, name_text: String, equipped: bool, on_press: Callable) -> PanelContainer:
	var bg := Color(0.22, 0.17, 0.4, 0.96) if equipped else Color(0.15, 0.115, 0.29, 0.9)
	var border := UiKit.ACCENT if equipped else Color(UiKit.BORDER.r, UiKit.BORDER.g, UiKit.BORDER.b, 0.7)
	var p := UiKit.panel(10, 8, bg, 16, border, 2)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := UiKit.hbox(10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(row)
	row.add_child(sw)
	var name_lbl := UiKit.label(name_text, 19, UiKit.TEXT, "semi")
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_lbl.clip_text = true
	row.add_child(name_lbl)
	var btn := UiKit.button(Loc.t("equipped") if equipped else Loc.t("equip"), "ghost" if equipped else "teal", 16, Vector2(110, 40))
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn.focus_mode = Control.FOCUS_NONE
	btn.disabled = equipped
	btn.pressed.connect(on_press)
	row.add_child(btn)
	return p


func _refresh_collections() -> void:
	if _skins_list != null and is_instance_valid(_skins_list):
		_clear(_skins_list)
		for i in Catalog.SKINS.size():
			var s: Dictionary = Catalog.SKINS[i]
			var id := str(s["id"])
			if not GameData.owned_skins.has(id):
				continue
			var equipped := GameData.equipped_skin == id
			var sw := _swatch(s.get("fur", Color.ORANGE), "cat", s.get("belly", Color.WHITE))
			_skins_list.add_child(_owned_card(sw, Loc.t(str(s["name"])), equipped, _equip_skin.bind(id)))
	if _weapons_list != null and is_instance_valid(_weapons_list):
		_clear(_weapons_list)
		for i in Catalog.WEAPONS.size():
			var w: Dictionary = Catalog.WEAPONS[i]
			var id := str(w["id"])
			if not GameData.owned_weapons.has(id):
				continue
			var equipped := GameData.equipped_weapon == id
			var blade: Color = w.get("blade", Color(0.85, 0.9, 1.0))
			var sw := _swatch(blade.darkened(0.5), "attack", blade)
			_weapons_list.add_child(_owned_card(sw, Loc.t(str(w["name"])), equipped, _equip_weapon.bind(id)))


func _refresh_potions() -> void:
	if _potions_box == null or not is_instance_valid(_potions_box):
		return
	_clear(_potions_box)
	var count := GameData.potion_count()
	var p := UiKit.panel(12, 8, Color(0.13, 0.2, 0.2, 0.85), 14, Color(UiKit.GREEN.r, UiKit.GREEN.g, UiKit.GREEN.b, 0.45), 2)
	_potions_box.add_child(p)
	var row := UiKit.hbox(10)
	p.add_child(row)
	var ic := UiKit.icon("potion", 34, UiKit.GREEN)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(ic)
	var col := UiKit.vbox(0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	col.add_child(UiKit.label(Loc.t("owned_count") % count, 18, UiKit.TEXT, "semi"))
	var sub_text := Loc.t("inv_potion_hint") if count > 0 else Loc.t("inv_potions_none")
	var sub := UiKit.wrap_label(sub_text, 13, UiKit.MUTED, "reg")
	col.add_child(sub)
	if count <= 0:
		var go_shop := UiKit.button(Loc.t("shop_title"), "secondary", 14, Vector2(96, 34))
		go_shop.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		go_shop.focus_mode = Control.FOCUS_NONE
		go_shop.pressed.connect(_go_shop)
		row.add_child(go_shop)


# ============================================================= ACCIONES ====
func _equip_skin(id: String) -> void:
	if _leaving:
		return
	if GameData.equipped_skin == id:
		return
	GameData.equip_skin(id)
	AudioManager.play_sfx("click", 0.02, -2.0)
	_toast(Loc.t("equipped"), UiKit.GREEN)


func _equip_weapon(id: String) -> void:
	if _leaving:
		return
	if GameData.equipped_weapon == id:
		return
	GameData.equip_weapon(id)
	AudioManager.play_sfx("click", 0.02, -2.0)
	_toast(Loc.t("equipped"), UiKit.GREEN)


func _toast(text: String, color: Color) -> void:
	if _toast_label == null or not is_instance_valid(_toast_label):
		return
	_toast_label.text = text
	_toast_label.add_theme_color_override("font_color", color)
	if _toast_tw != null and _toast_tw.is_valid():
		_toast_tw.kill()
	_toast_wrap.modulate.a = 1.0
	_toast_tw = create_tween()
	_toast_tw.tween_interval(0.9)
	_toast_tw.tween_property(_toast_wrap, "modulate:a", 0.0, 0.3)


func _go_back() -> void:
	if _leaving or Router.is_busy():
		return
	_leaving = true
	AudioManager.play_click()
	if _from == "world":
		Router.change_scene(Router.WORLD_PATH, {})
	else:
		Router.change_scene(Router.MENU_PATH, {})


func _go_shop() -> void:
	if _leaving or Router.is_busy():
		return
	_leaving = true
	Router.change_scene(Router.SHOP_PATH, {"from": _from, "tab": "upgrades"})


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_go_back()
