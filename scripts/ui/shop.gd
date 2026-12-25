extends Control
## Tienda: gatos, armas y mejoras. Vista previa 3D rotatable y compra/equipado al instante.

const TABS := ["skins", "weapons", "pets", "upgrades"]

var _from: String = "menu"
var _leaving: bool = false
var _tab: String = "skins"
var _selected_skin: String = ""
var _selected_weapon: String = ""
var _selected_pet: String = ""

var _preview: PreviewStage = null
var _money_pill: PanelContainer = null
var _potion_pill: PanelContainer = null
var _tab_btns: Dictionary = {}
var _scroll: ScrollContainer = null
var _list: VBoxContainer = null
var _name_label: Label = null
var _desc_label: Label = null
var _stats_label: Label = null
var _toast_wrap: CenterContainer = null
var _toast_panel: PanelContainer = null
var _toast_label: Label = null
var _toast_tw: Tween = null


func _ready() -> void:
	get_tree().paused = false
	theme = UiKit.theme()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_from = str(Router.payload.get("from", "menu"))
	_selected_skin = GameData.equipped_skin
	_selected_weapon = GameData.equipped_weapon
	_selected_pet = GameData.equipped_pet
	_tab = str(Router.payload.get("tab", "skins"))
	if not TABS.has(_tab):
		_tab = "skins"
	AudioManager.play_music("menu")
	_build_ui()
	GameData.changed.connect(_on_data_changed)
	_refresh_all()
	Router.fade_in(0.45)


func _exit_tree() -> void:
	if GameData.changed.is_connected(_on_data_changed):
		GameData.changed.disconnect(_on_data_changed)


# ================================================================== UI ====
func _build_ui() -> void:
	UiKit.add_background(self, Color("2a1e52"), Color("0f0b1e"))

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
	back.name = "BackButton"
	back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(_go_back)
	bar.add_child(back)

	var bar_icon := UiKit.icon("shop", 40, UiKit.ACCENT)
	bar_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_child(bar_icon)
	var tl := UiKit.title(Loc.t("shop_title"), 44, UiKit.TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_child(tl)

	_potion_pill = UiKit.pill("potion", "%s: %d" % [Loc.t("inv_potions"), GameData.potion_count()], UiKit.GREEN, 21)
	_potion_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_child(_potion_pill)
	_money_pill = UiKit.pill("coin", str(GameData.money), UiKit.GOLD, 23)
	_money_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_child(_money_pill)

	# ---- Contenido ----
	var content := UiKit.hbox(18)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(content)
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.offset_left = 30
	content.offset_right = -30
	content.offset_top = 94
	content.offset_bottom = -20

	# Panel izquierdo: vista previa 3D + información
	var left := UiKit.panel(18, 14)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 0.43
	content.add_child(left)
	var left_col := UiKit.vbox(6)
	left.add_child(left_col)

	_preview = PreviewStage.new()
	_preview.name = "ShopPreview"
	_preview.custom_minimum_size = Vector2(420, 250)
	_preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_col.add_child(_preview)

	_name_label = UiKit.label("", 30, UiKit.TEXT, "bold")
	_name_label.clip_text = true
	left_col.add_child(_name_label)
	_desc_label = UiKit.wrap_label("", 17, UiKit.MUTED, "reg")
	_desc_label.custom_minimum_size = Vector2(0, 50)
	left_col.add_child(_desc_label)
	_stats_label = UiKit.wrap_label("", 17, UiKit.ACCENT, "semi")
	left_col.add_child(_stats_label)

	var hint_row := UiKit.hbox(8)
	hint_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_col.add_child(hint_row)
	hint_row.add_child(UiKit.icon("paw", 20, UiKit.GOLD))
	var hint_lbl := UiKit.label(Loc.t("shop_preview_hint"), 15, Color(UiKit.MUTED.r, UiKit.MUTED.g, UiKit.MUTED.b, 0.9), "reg")
	hint_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hint_row.add_child(hint_lbl)

	# Panel derecho: pestañas + lista
	var right := UiKit.panel(16, 14)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.size_flags_stretch_ratio = 0.57
	content.add_child(right)
	var right_col := UiKit.vbox(10)
	right.add_child(right_col)

	var tab_row := UiKit.hbox(8)
	right_col.add_child(tab_row)
	for t in TABS:
		var tb := UiKit.button("", "secondary", 21, Vector2(0, 50))
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.focus_mode = Control.FOCUS_NONE
		tb.pressed.connect(_on_tab_pressed.bind(t))
		tab_row.add_child(tb)
		_tab_btns[t] = tb

	_scroll = ScrollContainer.new()
	_scroll.name = "ShopScroll"
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	right_col.add_child(_scroll)

	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_bottom", 6)
	_scroll.add_child(margin)

	_list = UiKit.vbox(10)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_child(_list)

	# ---- Aviso flotante (toast) ----
	_toast_wrap = CenterContainer.new()
	_toast_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_wrap.theme = UiKit.theme()
	add_child(_toast_wrap)
	_toast_wrap.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_toast_wrap.offset_top = 96
	_toast_wrap.offset_bottom = 150
	_toast_panel = UiKit.panel(28, 10, Color(0.08, 0.06, 0.16, 0.94), 22, UiKit.GOLD, 2)
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_wrap.add_child(_toast_panel)
	_toast_label = UiKit.label("", 21, UiKit.TEXT, "semi", HORIZONTAL_ALIGNMENT_CENTER)
	_toast_panel.add_child(_toast_label)
	_toast_wrap.modulate.a = 0.0


# ============================================================ REFRESH ====
func _on_data_changed() -> void:
	_refresh_all()


func _refresh_all() -> void:
	_refresh_header()
	_refresh_tabs()
	_refresh_preview()
	_rebuild_list()


func _refresh_header() -> void:
	if _money_pill != null and is_instance_valid(_money_pill):
		UiKit.set_pill_text(_money_pill, str(GameData.money))
	if _potion_pill != null and is_instance_valid(_potion_pill):
		UiKit.set_pill_text(_potion_pill, "%s: %d" % [Loc.t("inv_potions"), GameData.potion_count()])


func _refresh_tabs() -> void:
	var names := {"skins": "tab_skins", "weapons": "tab_weapons", "pets": "tab_pets", "upgrades": "tab_upgrades"}
	var icons := {"skins": "cat", "weapons": "attack", "pets": "paw", "upgrades": "star"}
	for t in TABS:
		var tb: Button = _tab_btns.get(t)
		if tb == null or not is_instance_valid(tb):
			continue
		tb.text = "   %s" % Loc.t(str(names[t]))
		UiKit.style_button(tb, "primary" if t == _tab else "secondary", 21)
		var old := tb.get_node_or_null("TabIcon")
		if old != null:
			old.queue_free()
		var ic := UiKit.icon(str(icons[t]), 22, UiKit.TEXT if t == _tab else UiKit.MUTED)
		ic.name = "TabIcon"
		tb.add_child(ic)
		ic.set_anchors_preset(Control.PRESET_CENTER_LEFT)
		ic.offset_left = 18
		ic.offset_top = -11
		ic.offset_right = 40
		ic.offset_bottom = 11
		var sb_base := tb.get_theme_stylebox("normal")
		if sb_base is StyleBoxFlat:
			tb.add_theme_stylebox_override("normal", _pad_style(sb_base as StyleBoxFlat, 26))


func _pad_style(src: StyleBoxFlat, extra_left: float) -> StyleBoxFlat:
	var dup := src.duplicate() as StyleBoxFlat
	dup.content_margin_left = dup.content_margin_left + extra_left
	return dup


func _refresh_preview() -> void:
	if _preview == null:
		return
	var skin: Dictionary
	var weapon: Dictionary
	if _tab == "weapons":
		skin = Catalog.skin(GameData.equipped_skin)
		weapon = Catalog.weapon(_selected_weapon)
		if not GameData.owned_weapons.has(_selected_weapon):
			_selected_weapon = GameData.equipped_weapon
			weapon = Catalog.weapon(_selected_weapon)
	elif _tab == "pets":
		skin = Catalog.skin(GameData.equipped_skin)
		weapon = Catalog.weapon(GameData.equipped_weapon)
		var pet := _selected_pet_data()
		if not pet.is_empty():
			skin = _pet_preview_skin(pet)
	elif _tab == "upgrades":
		skin = Catalog.skin(GameData.equipped_skin)
		weapon = Catalog.weapon(GameData.equipped_weapon)
	else:
		if not GameData.owned_skins.has(_selected_skin):
			_selected_skin = GameData.equipped_skin
		skin = Catalog.skin(_selected_skin)
		weapon = Catalog.weapon(GameData.equipped_weapon)
	_preview.set_preview(skin, weapon)

	if _tab == "weapons":
		_name_label.text = Loc.t(str(weapon["name"]))
		_desc_label.text = Loc.t(str(weapon["desc"]))
		_stats_label.text = _weapon_stats_line(weapon)
		_stats_label.add_theme_color_override("font_color", UiKit.ACCENT)
	elif _tab == "pets":
		var pet2 := _selected_pet_data()
		if pet2.is_empty():
			_name_label.text = Loc.t("pet_none")
			_desc_label.text = Loc.t("pet_none_desc")
			_stats_label.text = Loc.t("equipped") if GameData.equipped_pet == "" else ""
			_stats_label.add_theme_color_override("font_color", UiKit.GREEN)
		else:
			var pid := str(pet2["id"])
			_name_label.text = Loc.t(str(pet2["name"]))
			_desc_label.text = Loc.t(str(pet2["desc"]))
			var bonus_line := _pet_bonus_line(pet2)
			if GameData.owned_pets.has(pid):
				_stats_label.text = "%s  ·  %s" % [bonus_line, Loc.t("equipped") if GameData.equipped_pet == pid else Loc.t("owned")]
				_stats_label.add_theme_color_override("font_color", UiKit.GREEN)
			else:
				_stats_label.text = "%s  ·  %s: %s" % [bonus_line, Loc.t("stat_price"), _price_text(int(pet2["price"]))]
				_stats_label.add_theme_color_override("font_color", UiKit.GOLD)
	else:
		_name_label.text = Loc.t(str(skin["name"]))
		_desc_label.text = Loc.t(str(skin["desc"]))
		if _tab == "upgrades":
			var w := Catalog.weapon(GameData.equipped_weapon)
			_stats_label.text = "%s: %s" % [Loc.t("inv_weapons"), Loc.t(str(w["name"]))]
			_stats_label.add_theme_color_override("font_color", UiKit.GOLD)
		else:
			var price := int(skin["price"])
			if GameData.owned_skins.has(str(skin["id"])):
				_stats_label.text = Loc.t("equipped") if GameData.equipped_skin == str(skin["id"]) else Loc.t("owned")
				_stats_label.add_theme_color_override("font_color", UiKit.GREEN)
			else:
				_stats_label.text = "%s  ·  %s" % [_price_text(price), Loc.t("stat_price")]
				_stats_label.add_theme_color_override("font_color", UiKit.GOLD)


func _weapon_stats_line(w: Dictionary) -> String:
	var cd := maxf(0.05, float(w.get("cooldown", 0.45)))
	var role := Catalog.weapon_role(str(w.get("id", "")))
	var line := "%s %d   ·   %s %.2f/s   ·   %s %.1f" % [
		Loc.t("stat_damage"), int(w.get("damage", 10)),
		Loc.t("stat_speed"), 1.0 / cd,
		Loc.t("stat_range"), float(w.get("range", 2.0)),
	]
	var ls := float(w.get("lifesteal", 0.0))
	if ls > 0.0:
		line += "   ·   +%d%% HP" % int(round(ls * 100.0))
	var special_key := str(w.get("special", "cone"))
	line += "\n%s: %s   ·   %s: %s" % [
		Loc.t("stat_role"), Loc.t(str(role.get("name", "role_swordsman"))),
		Loc.t("stat_special"), Loc.t("special_%s" % special_key),
	]
	var splash := float(w.get("splash", 0.0))
	if special_key == "projectile" and splash > 0.0:
		line += "   ·   %s %.1f" % [Loc.t("stat_splash"), splash]
	return line


func _pet_preview_skin(pet: Dictionary) -> Dictionary:
	var col: Color = pet.get("color", Color(0.95, 0.9, 0.85))
	var acc: Color = pet.get("accent", Color(1.0, 0.8, 0.6))
	return {
		"fur": col, "belly": acc, "accent": acc.darkened(0.22),
		"eye": Color(1.0, 0.9, 0.45), "glow": 0.3,
	}


func _pet_bonus_line(pet: Dictionary) -> String:
	var bonus := str(pet.get("bonus", "xp"))
	var amt := float(pet.get("amount", 0.0))
	var val := int(round(amt)) if bonus == "hp" else int(round(amt * 100.0))
	return Loc.t("pet_bonus_%s" % bonus) % val


func _selected_pet_data() -> Dictionary:
	if _selected_pet == "":
		return {}
	return Catalog.pet(_selected_pet)


func _price_text(price: int) -> String:
	if price <= 0:
		return Loc.t("stat_free")
	return "%d" % price


func _reset_scroll() -> void:
	if _scroll != null and is_instance_valid(_scroll):
		_scroll.scroll_vertical = 0


# =============================================================== LISTA ====
func _rebuild_list() -> void:
	if _list == null or not is_instance_valid(_list):
		return
	for ch in _list.get_children():
		_list.remove_child(ch)
		ch.queue_free()
	match _tab:
		"weapons":
			_build_weapons_list()
		"pets":
			_build_pets_list()
		"upgrades":
			_build_upgrades_list()
		_:
			_build_skins_list()


func _card(swatch: Control, title_text: String, desc_text: String, extra_text: String, btn_text: String, btn_kind: String, on_btn: Callable, selected: bool, select_key: String = "", btn_disabled: bool = false) -> PanelContainer:
	var bg := Color(0.2, 0.15, 0.37, 0.96) if selected else Color(0.15, 0.115, 0.29, 0.92)
	var border := UiKit.ACCENT if selected else Color(UiKit.BORDER.r, UiKit.BORDER.g, UiKit.BORDER.b, 0.8)
	var p := UiKit.panel(14, 11, bg, 20, border, 3 if selected else 2)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	if select_key != "":
		p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		p.gui_input.connect(_on_card_input.bind(select_key))

	var row := UiKit.hbox(13)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(row)

	swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(swatch)

	var col := UiKit.vbox(2)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(col)

	var t := UiKit.label(title_text, 21, UiKit.TEXT, "semi")
	col.add_child(t)
	var d := UiKit.wrap_label(desc_text, 15, UiKit.MUTED, "reg")
	col.add_child(d)
	if extra_text != "":
		var e := UiKit.label(extra_text, 15, UiKit.GOLD if not selected else UiKit.ACCENT, "semi")
		e.clip_text = true
		col.add_child(e)

	var b := UiKit.button(btn_text, btn_kind, 18, Vector2(148, 46))
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.focus_mode = Control.FOCUS_NONE
	b.disabled = btn_disabled
	b.pressed.connect(on_btn)
	row.add_child(b)
	return p


func _on_card_input(event: InputEvent, key: String) -> void:
	var clicked := false
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			clicked = true
	elif event is InputEventScreenTouch:
		if (event as InputEventScreenTouch).pressed:
			clicked = true
	if not clicked:
		return
	var parts := key.split(":")
	if parts.size() != 2:
		return
	if parts[0] == "skin":
		if _selected_skin == parts[1]:
			return
		_selected_skin = parts[1]
		AudioManager.play_click()
		_refresh_preview()
		_rebuild_list()
	elif parts[0] == "weapon":
		if _selected_weapon == parts[1]:
			return
		_selected_weapon = parts[1]
		AudioManager.play_click()
		_refresh_preview()
		_rebuild_list()
	elif parts[0] == "pet":
		if _selected_pet == parts[1]:
			return
		_selected_pet = parts[1]
		AudioManager.play_click()
		_refresh_preview()
		_rebuild_list()


func _swatch(color: Color, icon_name: String = "", icon_col: Color = Color.WHITE) -> Panel:
	var sw := Panel.new()
	sw.custom_minimum_size = Vector2(58, 58)
	sw.add_theme_stylebox_override("panel", UiKit.sb(color, 18, Color(1, 1, 1, 0.3), 2, 0, 0))
	if icon_name != "" and ResourceLoader.exists("res://assets/icons/%s.svg" % icon_name):
		var ic := UiKit.icon(icon_name, 30, icon_col)
		sw.add_child(ic)
		ic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		ic.offset_left = 13
		ic.offset_top = 13
		ic.offset_right = -13
		ic.offset_bottom = -13
	return sw


func _build_skins_list() -> void:
	for i in Catalog.SKINS.size():
		var s: Dictionary = Catalog.SKINS[i]
		var id := str(s["id"])
		var owned := GameData.owned_skins.has(id)
		var equipped := GameData.equipped_skin == id
		var price := int(s["price"])
		var extra := ""
		if owned:
			extra = Loc.t("equipped") if equipped else Loc.t("owned")
		else:
			extra = "%s: %s" % [Loc.t("stat_price"), _price_text(price)]
		var btn_text := Loc.t("equip")
		var btn_kind := "teal"
		var disabled := false
		if equipped:
			btn_text = Loc.t("equipped")
			btn_kind = "ghost"
			disabled = true
		elif not owned:
			btn_text = Loc.t("buy")
			btn_kind = "primary" if GameData.can_afford(price) else "ghost"
		var sw := _swatch(s.get("fur", Color.ORANGE), "cat", s.get("belly", Color.WHITE))
		var card := _card(sw, Loc.t(str(s["name"])), Loc.t(str(s["desc"])), extra, btn_text, btn_kind, _on_skin_action.bind(id), _selected_skin == id, "skin:%s" % id, disabled)
		_list.add_child(card)


func _build_weapons_list() -> void:
	for i in Catalog.WEAPONS.size():
		var w: Dictionary = Catalog.WEAPONS[i]
		var id := str(w["id"])
		var owned := GameData.owned_weapons.has(id)
		var equipped := GameData.equipped_weapon == id
		var price := int(w["price"])
		var extra := ""
		if owned:
			extra = Loc.t("equipped") if equipped else Loc.t("owned")
		else:
			extra = "%s: %s" % [Loc.t("stat_price"), _price_text(price)]
		var btn_text := Loc.t("equip")
		var btn_kind := "teal"
		var disabled := false
		if equipped:
			btn_text = Loc.t("equipped")
			btn_kind = "ghost"
			disabled = true
		elif not owned:
			btn_text = Loc.t("buy")
			btn_kind = "primary" if GameData.can_afford(price) else "ghost"
		var sw := _swatch(w.get("blade", Color(0.8, 0.85, 0.95)).darkened(0.45), "attack", w.get("blade", Color.WHITE))
		var card := _card(sw, Loc.t(str(w["name"])), Loc.t(str(w["desc"])), extra, btn_text, btn_kind, _on_weapon_action.bind(id), _selected_weapon == id, "weapon:%s" % id, disabled)
		_list.add_child(card)


func _build_pets_list() -> void:
	# ---- Sin mascota (desequipar) ----
	if GameData.equipped_pet != "":
		var none_sw := _swatch(Color(0.3, 0.27, 0.42), "paw", Color(0.7, 0.66, 0.82))
		var none_card := _card(
			none_sw, Loc.t("pet_none"), Loc.t("pet_none_desc"), "",
			Loc.t("unequip"), "ghost" if _selected_pet != "" else "secondary",
			_on_pet_action.bind(""), _selected_pet == "", "pet:", false
		)
		_list.add_child(none_card)
	for i in Catalog.PETS.size():
		var p: Dictionary = Catalog.PETS[i]
		var id := str(p["id"])
		var owned := GameData.owned_pets.has(id)
		var equipped := GameData.equipped_pet == id
		var price := int(p["price"])
		var extra := _pet_bonus_line(p)
		if owned:
			extra = "%s  ·  %s" % [extra, Loc.t("equipped") if equipped else Loc.t("owned")]
		else:
			extra = "%s  ·  %s: %s" % [extra, Loc.t("stat_price"), _price_text(price)]
		var btn_text := Loc.t("equip")
		var btn_kind := "teal"
		var disabled := false
		if equipped:
			btn_text = Loc.t("equipped")
			btn_kind = "ghost"
			disabled = true
		elif not owned:
			btn_text = Loc.t("buy")
			btn_kind = "primary" if GameData.can_afford(price) else "ghost"
		var sw := _swatch(p.get("color", Color(0.95, 0.9, 0.85)), "paw", p.get("accent", Color.WHITE))
		var card := _card(
			sw, Loc.t(str(p["name"])), Loc.t(str(p["desc"])), extra,
			btn_text, btn_kind, _on_pet_action.bind(id), _selected_pet == id, "pet:%s" % id, disabled
		)
		_list.add_child(card)
	_list.add_child(UiKit.spacer(4))


func _build_upgrades_list() -> void:
	# ---- Corazón extra ----
	var hp_tier := GameData.health_tier
	var hp_max := Catalog.HEALTH_TIERS.size()
	var hp_price := GameData.health_price()
	var hp_extra := ""
	if hp_price < 0:
		hp_extra = Loc.t("max_level")
	else:
		hp_extra = "%s: %d   ·   %s: %d" % [Loc.t("stat_price"), hp_price, Loc.t("stat_hp"), GameData.max_hp()]
	var hp_btn := _upgrade_btn_text(hp_price)
	var hp_card := _card(
		_swatch(Color(0.86, 0.3, 0.38), "heart", Color.WHITE),
		"%s  (%d/%d)" % [Loc.t("up_health"), hp_tier, hp_max],
		Loc.t("up_health_desc"),
		hp_extra, hp_btn[0], hp_btn[1], _on_buy_health, false, "", hp_price < 0
	)
	_list.add_child(hp_card)

	# ---- Energía extra ----
	var en_tier := GameData.energy_tier
	var en_max := Catalog.ENERGY_TIERS.size()
	var en_price := GameData.energy_price()
	var en_extra := ""
	if en_price < 0:
		en_extra = Loc.t("max_level")
	else:
		en_extra = "%s: %d   ·   %s: %d" % [Loc.t("stat_price"), en_price, Loc.t("stat_en"), GameData.max_energy()]
	var en_btn := _upgrade_btn_text(en_price)
	var en_card := _card(
		_swatch(Color(0.16, 0.62, 0.64), "bolt", Color.WHITE),
		"%s  (%d/%d)" % [Loc.t("up_energy"), en_tier, en_max],
		Loc.t("up_energy_desc"),
		en_extra, en_btn[0], en_btn[1], _on_buy_energy, false, "", en_price < 0
	)
	_list.add_child(en_card)

	# ---- Pociones ----
	var pcount := GameData.potion_count()
	var pfull := pcount >= Catalog.POTION_MAX_STACK
	var pot_price := Catalog.POTION_PRICE
	var pot_extra := "%s  %d / %d   ·   +%d HP" % [Loc.t("owned_count") % pcount, pcount, Catalog.POTION_MAX_STACK, Catalog.POTION_HEAL]
	var pot_btn_text := Loc.t("buy") if pfull else "%s  %d" % [Loc.t("buy"), pot_price]
	var pot_btn_kind := "ghost" if pfull else ("primary" if GameData.can_afford(pot_price) else "ghost")
	var pot_card := _card(
		_swatch(Color(0.26, 0.56, 0.36), "potion", Color.WHITE),
		Loc.t("up_potion"),
		Loc.t("up_potion_desc"),
		pot_extra, pot_btn_text, pot_btn_kind, _on_buy_potion, false, "", pfull
	)
	_list.add_child(pot_card)
	_list.add_child(UiKit.spacer(4))


func _upgrade_btn_text(price: int) -> Array:
	if price < 0:
		return [Loc.t("max_level"), "ghost"]
	var kind := "primary" if GameData.can_afford(price) else "ghost"
	return ["%s  %d" % [Loc.t("buy"), price], kind]


# ============================================================= ACCIONES ====
func _on_tab_pressed(tab: String) -> void:
	if _tab == tab or _leaving:
		return
	_tab = tab
	if _tab == "skins":
		_selected_skin = GameData.equipped_skin
	elif _tab == "weapons":
		_selected_weapon = GameData.equipped_weapon
	elif _tab == "pets":
		_selected_pet = GameData.equipped_pet
	_refresh_tabs()
	_refresh_preview()
	_rebuild_list()
	call_deferred("_reset_scroll")


func _on_skin_action(id: String) -> void:
	if _leaving:
		return
	_selected_skin = id
	if GameData.owned_skins.has(id):
		if GameData.equipped_skin != id:
			GameData.equip_skin(id)
			AudioManager.play_click()
		return
	var res := GameData.buy_skin(id)
	match res:
		"ok":
			GameData.equip_skin(id)
			AudioManager.play_sfx("buy", 0.02, -2.0)
			_toast(Loc.t("purchased"), UiKit.GREEN)
		"no_money":
			AudioManager.play_sfx("click", 0.02, -9.0)
			_toast(Loc.t("not_enough"), UiKit.DANGER)
		_:
			pass
	_refresh_all()


func _on_weapon_action(id: String) -> void:
	if _leaving:
		return
	_selected_weapon = id
	if GameData.owned_weapons.has(id):
		if GameData.equipped_weapon != id:
			GameData.equip_weapon(id)
			AudioManager.play_click()
		return
	var res := GameData.buy_weapon(id)
	match res:
		"ok":
			GameData.equip_weapon(id)
			AudioManager.play_sfx("buy", 0.02, -2.0)
			_toast(Loc.t("purchased"), UiKit.GREEN)
		"no_money":
			AudioManager.play_sfx("click", 0.02, -9.0)
			_toast(Loc.t("not_enough"), UiKit.DANGER)
		_:
			pass
	_refresh_all()


func _on_pet_action(id: String) -> void:
	if _leaving:
		return
	_selected_pet = id
	if id == "":
		if GameData.equipped_pet != "":
			GameData.equip_pet("")
			AudioManager.play_click()
		_refresh_all()
		return
	if GameData.owned_pets.has(id):
		if GameData.equipped_pet != id:
			GameData.equip_pet(id)
			AudioManager.play_click()
		return
	var res := GameData.buy_pet(id)
	match res:
		"ok":
			GameData.equip_pet(id)
			AudioManager.play_sfx("buy", 0.02, -2.0)
			_toast(Loc.t("purchased"), UiKit.GREEN)
		"no_money":
			AudioManager.play_sfx("click", 0.02, -9.0)
			_toast(Loc.t("not_enough"), UiKit.DANGER)
		_:
			pass
	_refresh_all()


func _on_buy_health() -> void:
	if _leaving:
		return
	var res := GameData.buy_health_tier()
	match res:
		"ok":
			AudioManager.play_sfx("buy", 0.02, -2.0)
			_toast(Loc.t("purchased"), UiKit.GREEN)
		"max":
			_toast(Loc.t("max_level"), UiKit.GOLD)
		"no_money":
			AudioManager.play_sfx("click", 0.02, -9.0)
			_toast(Loc.t("not_enough"), UiKit.DANGER)
	_refresh_all()


func _on_buy_energy() -> void:
	if _leaving:
		return
	var res := GameData.buy_energy_tier()
	match res:
		"ok":
			AudioManager.play_sfx("buy", 0.02, -2.0)
			_toast(Loc.t("purchased"), UiKit.GREEN)
		"max":
			_toast(Loc.t("max_level"), UiKit.GOLD)
		"no_money":
			AudioManager.play_sfx("click", 0.02, -9.0)
			_toast(Loc.t("not_enough"), UiKit.DANGER)
	_refresh_all()


func _on_buy_potion() -> void:
	if _leaving:
		return
	var res := GameData.buy_potion()
	match res:
		"ok":
			AudioManager.play_sfx("buy", 0.02, -2.0)
			_toast(Loc.t("purchased"), UiKit.GREEN)
		"full":
			AudioManager.play_sfx("click", 0.02, -9.0)
			_toast(Loc.t("potion_full"), UiKit.GOLD)
		"no_money":
			AudioManager.play_sfx("click", 0.02, -9.0)
			_toast(Loc.t("not_enough"), UiKit.DANGER)
	_refresh_all()


func _toast(text: String, color: Color) -> void:
	if _toast_panel == null or not is_instance_valid(_toast_panel):
		return
	_toast_label.text = text
	_toast_label.add_theme_color_override("font_color", color)
	_toast_panel.add_theme_stylebox_override("panel", UiKit.sb(Color(0.08, 0.06, 0.16, 0.95), 22, color, 2, 28, 10))
	if _toast_tw != null and _toast_tw.is_valid():
		_toast_tw.kill()
	_toast_wrap.modulate.a = 1.0
	_toast_tw = create_tween()
	_toast_tw.tween_interval(1.15)
	_toast_tw.tween_property(_toast_wrap, "modulate:a", 0.0, 0.35)


func _go_back() -> void:
	if _leaving or Router.is_busy():
		return
	_leaving = true
	AudioManager.play_click()
	if _from == "world":
		Router.change_scene(Router.WORLD_PATH, {})
	else:
		Router.change_scene(Router.MENU_PATH, {})


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_go_back()
