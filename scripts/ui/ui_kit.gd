class_name UiKit
extends RefCounted
## UiKit — tema visual unificado (colores, tipografías locales, estilos y widgets).

# ---------------------------------------------------------------- TOKENS ----
const BG := Color("140f24")
const BG2 := Color("1e1638")
const PANEL := Color("271d45")
const PANEL_LIGHT := Color("382a63")
const BORDER := Color("4b3a82")
const ACCENT := Color("ff9f43")
const ACCENT_HOVER := Color("ffb469")
const ACCENT_PRESSED := Color("e27e22")
const ACCENT_DARK := Color("2c1806")
const PINK := Color("ff6b9d")
const TEAL := Color("36d6be")
const GOLD := Color("ffd166")
const DANGER := Color("ff5c6c")
const GREEN := Color("5ee08a")
const TEXT := Color("fff7ec")
const MUTED := Color("b9aada")
const INK := Color("1a1230")

const FONT_REG_PATH := "res://assets/fonts/Poppins-Medium.ttf"
const FONT_SEMI_PATH := "res://assets/fonts/Poppins-SemiBold.ttf"
const FONT_BOLD_PATH := "res://assets/fonts/Poppins-Bold.ttf"
const FONT_TITLE_PATH := "res://assets/fonts/LilitaOne-Regular.ttf"

static var _fonts: Dictionary = {}
static var _theme: Theme = null


# ---------------------------------------------------------------- FONTS ----
static func _font(path: String) -> Font:
	if not _fonts.has(path):
		var res: Resource = load(path)
		if res is Font:
			_fonts[path] = res
		else:
			_fonts[path] = ThemeDB.fallback_font
	return _fonts[path]


static func font_reg() -> Font:
	return _font(FONT_REG_PATH)


static func font_semi() -> Font:
	return _font(FONT_SEMI_PATH)


static func font_bold() -> Font:
	return _font(FONT_BOLD_PATH)


static func font_title() -> Font:
	return _font(FONT_TITLE_PATH)


# --------------------------------------------------------------- STYLES ----
static func sb(bg: Color, radius: int = 18, border: Color = Color(0, 0, 0, 0), border_w: int = 0, pad_h: int = 22, pad_v: int = 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	if border_w > 0:
		s.border_color = border
		s.set_border_width_all(border_w)
	s.content_margin_left = pad_h
	s.content_margin_right = pad_h
	s.content_margin_top = pad_v
	s.content_margin_bottom = pad_v
	s.anti_aliasing = true
	return s


static func theme() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	t.default_font = font_reg()
	t.default_font_size = 22
	t.set_color("font_color", "Label", TEXT)

	# Button (estilo secundario por defecto; los botones usan style_button)
	var btn_colors := {
		"primary": [ACCENT, ACCENT_HOVER, ACCENT_PRESSED, ACCENT_DARK],
		"secondary": [PANEL_LIGHT, Color("453480"), Color("2e2258"), TEXT],
		"gold": [GOLD, Color("ffe08f"), Color("e6b84f"), ACCENT_DARK],
		"teal": [TEAL, Color("5fe6d1"), Color("27bda6"), INK],
		"danger": [Color("d64560"), Color("ee5f7a"), Color("b43350"), Color.WHITE],
		"ghost": [Color(1, 1, 1, 0.08), Color(1, 1, 1, 0.18), Color(1, 1, 1, 0.04), TEXT],
	}
	t.set_stylebox("normal", "Button", sb(PANEL_LIGHT, 18, BORDER, 2, 24, 12))
	t.set_stylebox("hover", "Button", sb(Color("453480"), 18, BORDER, 2, 24, 12))
	t.set_stylebox("pressed", "Button", sb(Color("2e2258"), 18, BORDER, 2, 24, 12))
	t.set_stylebox("disabled", "Button", sb(Color(0.2, 0.16, 0.34, 0.6), 18, Color(1, 1, 1, 0.06), 2, 24, 12))
	var focus := StyleBoxFlat.new()
	focus.bg_color = Color(0, 0, 0, 0)
	focus.set_corner_radius_all(20)
	focus.border_color = Color(GOLD.r, GOLD.g, GOLD.b, 0.85)
	focus.set_border_width_all(3)
	focus.expand_margin_left = 3
	focus.expand_margin_right = 3
	focus.expand_margin_top = 3
	focus.expand_margin_bottom = 3
	t.set_stylebox("focus", "Button", focus)
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", TEXT)
	t.set_color("font_pressed_color", "Button", TEXT)
	t.set_color("font_focus_color", "Button", TEXT)
	t.set_color("font_disabled_color", "Button", Color(1, 1, 1, 0.4))
	t.set_font("font", "Button", font_semi())
	t.set_font_size("font_size", "Button", 24)

	# PanelContainer / Panel
	t.set_stylebox("panel", "PanelContainer", sb(Color(PANEL.r, PANEL.g, PANEL.b, 0.94), 26, BORDER, 2, 26, 22))
	t.set_stylebox("panel", "Panel", sb(Color(PANEL.r, PANEL.g, PANEL.b, 0.94), 26, BORDER, 2, 26, 22))

	# ProgressBar
	t.set_stylebox("background", "ProgressBar", sb(Color(0, 0, 0, 0.35), 12, Color(1, 1, 1, 0.08), 1, 0, 0))
	t.set_stylebox("fill", "ProgressBar", sb(ACCENT, 12, Color(0, 0, 0, 0), 0, 0, 0))
	t.set_color("font_color", "ProgressBar", TEXT)

	# OptionButton
	t.set_stylebox("normal", "OptionButton", sb(PANEL_LIGHT, 14, BORDER, 2, 18, 10))
	t.set_stylebox("hover", "OptionButton", sb(Color("453480"), 14, BORDER, 2, 18, 10))
	t.set_stylebox("pressed", "OptionButton", sb(Color("2e2258"), 14, BORDER, 2, 18, 10))
	t.set_stylebox("focus", "OptionButton", focus)
	t.set_color("font_color", "OptionButton", TEXT)
	t.set_color("font_hover_color", "OptionButton", TEXT)
	t.set_color("font_pressed_color", "OptionButton", TEXT)
	t.set_font("font", "OptionButton", font_semi())
	t.set_font_size("font_size", "OptionButton", 22)

	# PopupMenu (lista desplegable del OptionButton)
	t.set_stylebox("panel", "PopupMenu", sb(PANEL, 14, BORDER, 2, 10, 10))
	t.set_stylebox("hover", "PopupMenu", sb(PANEL_LIGHT, 10, Color(0, 0, 0, 0), 0, 10, 8))
	t.set_color("font_color", "PopupMenu", TEXT)
	t.set_color("font_hover_color", "PopupMenu", GOLD)
	t.set_font("font", "PopupMenu", font_semi())
	t.set_font_size("font_size", "PopupMenu", 22)

	# HSlider
	var track := sb(Color(0, 0, 0, 0.4), 6, Color(1, 1, 1, 0.08), 1, 0, 4)
	t.set_stylebox("slider", "HSlider", track)
	t.set_stylebox("grabber_area", "HSlider", sb(ACCENT, 6, Color(0, 0, 0, 0), 0, 0, 4))
	t.set_stylebox("grabber_area_highlight", "HSlider", sb(ACCENT_HOVER, 6, Color(0, 0, 0, 0), 0, 0, 4))
	var grab := GradientTexture2D.new()
	var gg := Gradient.new()
	gg.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	gg.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 1.0), Color(1, 1, 1, 0.0)])
	grab.gradient = gg
	grab.width = 32
	grab.height = 32
	grab.fill = GradientTexture2D.FILL_RADIAL
	grab.fill_from = Vector2(0.5, 0.5)
	grab.fill_to = Vector2(1.0, 0.5)
	t.set_icon("grabber", "HSlider", grab)
	t.set_icon("grabber_highlight", "HSlider", grab)
	t.set_icon("grabber_disabled", "HSlider", grab)

	# ScrollContainer: barras finas
	var scroll_bg := sb(Color(1, 1, 1, 0.04), 5, Color(0, 0, 0, 0), 0, 0, 0)
	t.set_stylebox("scroll", "VScrollBar", scroll_bg)
	t.set_stylebox("grabber", "VScrollBar", sb(Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.7), 5, Color(0, 0, 0, 0), 0, 0, 0))
	t.set_stylebox("grabber_highlight", "VScrollBar", sb(ACCENT, 5, Color(0, 0, 0, 0), 0, 0, 0))
	t.set_stylebox("grabber_pressed", "VScrollBar", sb(ACCENT_PRESSED, 5, Color(0, 0, 0, 0), 0, 0, 0))
	t.set_stylebox("scroll_focus", "VScrollBar", scroll_bg)
	_theme = t
	return t


## Aplica un estilo de color a un botón: primary | secondary | gold | teal | danger | ghost
static func style_button(btn: Button, kind: String = "primary", font_size: int = 24) -> void:
	var pal: Array = []
	match kind:
		"primary":
			pal = [ACCENT, ACCENT_HOVER, ACCENT_PRESSED, ACCENT_DARK]
		"gold":
			pal = [GOLD, Color("ffe08f"), Color("e6b84f"), ACCENT_DARK]
		"teal":
			pal = [TEAL, Color("5fe6d1"), Color("27bda6"), INK]
		"danger":
			pal = [Color("d64560"), Color("ee5f7a"), Color("b43350"), Color.WHITE]
		"ghost":
			pal = [Color(1, 1, 1, 0.08), Color(1, 1, 1, 0.18), Color(1, 1, 1, 0.04), TEXT]
		_:
			pal = [PANEL_LIGHT, Color("453480"), Color("2e2258"), TEXT]
			kind = "secondary"
	var border := Color(0, 0, 0, 0)
	var bw := 0
	if kind == "secondary" or kind == "ghost":
		border = BORDER if kind == "secondary" else Color(1, 1, 1, 0.22)
		bw = 2
	btn.add_theme_stylebox_override("normal", sb(pal[0], 18, border, bw, 24, 12))
	btn.add_theme_stylebox_override("hover", sb(pal[1], 18, border, bw, 24, 12))
	btn.add_theme_stylebox_override("pressed", sb(pal[2], 18, border, bw, 24, 12))
	btn.add_theme_stylebox_override("disabled", sb(Color(0.22, 0.18, 0.36, 0.65), 18, Color(1, 1, 1, 0.06), 2, 24, 12))
	btn.add_theme_color_override("font_color", pal[3])
	btn.add_theme_color_override("font_hover_color", pal[3])
	btn.add_theme_color_override("font_pressed_color", pal[3])
	btn.add_theme_color_override("font_focus_color", pal[3])
	btn.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.38))
	btn.add_theme_font_override("font", font_semi())
	btn.add_theme_font_size_override("font_size", font_size)


# -------------------------------------------------------------- WIDGETS ----
static func label(text: String, size: int = 22, color: Color = TEXT, font_kind: String = "reg", align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", _pick_font(font_kind))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = align
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func title(text: String, size: int = 56, color: Color = TEXT, align: int = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := label(text, size, color, "title", align)
	l.add_theme_color_override("font_shadow_color", Color(0.05, 0.03, 0.1, 0.55))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 4)
	l.add_theme_constant_override("shadow_outline_size", 8)
	return l


static func _pick_font(font_kind: String) -> Font:
	match font_kind:
		"title":
			return font_title()
		"bold":
			return font_bold()
		"semi":
			return font_semi()
		_:
			return font_reg()


static func wrap_label(text: String, size: int = 22, color: Color = TEXT, font_kind: String = "reg", align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := label(text, size, color, font_kind, align)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


static func button(text: String, kind: String = "primary", font_size: int = 24, min_size: Vector2 = Vector2(0, 0)) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = min_size
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	style_button(b, kind, font_size)
	b.pressed.connect(AudioManager.play_click)
	return b


static func panel(pad_h: int = 26, pad_v: int = 22, bg: Color = Color(PANEL.r, PANEL.g, PANEL.b, 0.94), radius: int = 26, border: Color = BORDER, border_w: int = 2) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sb(bg, radius, border, border_w, pad_h, pad_v))
	return p


static func hbox(sep: int = 12) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h


static func vbox(sep: int = 12) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v


static func spacer(h: float = 8.0, w: float = 0.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(w, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func icon(icon_name: String, size: float = 32.0, color: Color = TEXT) -> TextureRect:
	var tr := TextureRect.new()
	var path := "res://assets/icons/%s.svg" % icon_name
	if ResourceLoader.exists(path):
		tr.texture = load(path)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = Vector2(size, size)
	tr.modulate = color
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


static func progress(color: Color = ACCENT, min_size: Vector2 = Vector2(0, 22), radius: int = 10) -> ProgressBar:
	var pb := ProgressBar.new()
	pb.show_percentage = false
	pb.min_value = 0.0
	pb.max_value = 1.0
	pb.step = 0.0
	pb.value = 1.0
	pb.custom_minimum_size = min_size
	pb.add_theme_stylebox_override("background", sb(Color(0, 0, 0, 0.38), radius, Color(1, 1, 1, 0.1), 1, 0, 0))
	pb.add_theme_stylebox_override("fill", sb(color, radius, Color(0, 0, 0, 0), 0, 0, 0))
	pb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return pb


## Píldora con icono + texto (monedas, nivel, etc.).
static func pill(icon_name: String, text: String, color: Color = GOLD, font_size: int = 22) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sb(Color(0.08, 0.06, 0.16, 0.72), 20, Color(1, 1, 1, 0.1), 2, 16, 8))
	var row := hbox(8)
	p.add_child(row)
	row.add_child(icon(icon_name, 30, color))
	var l := label(text, font_size, TEXT, "semi")
	l.name = "Text"
	row.add_child(l)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


static func set_pill_text(p: PanelContainer, text: String) -> void:
	var l := p.find_child("Text", true, false)
	if l is Label:
		(l as Label).text = text


static func gradient(c_top: Color, c_bottom: Color, diagonal: bool = false) -> TextureRect:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 1.0])
	g.colors = PackedColorArray([c_top, c_bottom])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 64
	gt.height = 256
	gt.fill_from = Vector2(0.0, 0.0)
	gt.fill_to = Vector2(0.6, 1.0) if diagonal else Vector2(0.0, 1.0)
	gt.fill = GradientTexture2D.FILL_LINEAR
	var tr := TextureRect.new()
	tr.texture = gt
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


## Fondo degradado a pantalla completa para escenas de interfaz.
static func add_background(root: Control, c_top: Color = Color("241a44"), c_bottom: Color = Color("0f0b1d")) -> void:
	var bg := gradient(c_top, c_bottom, true)
	bg.name = "Background"
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Decoración: dos halos suaves
	var halo := ColorRect.new()
	halo.name = "HaloTop"
	halo.color = Color(1.0, 0.62, 0.26, 0.07)
	halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	halo.rotation = 0.5
	root.add_child(halo)
	halo.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	halo.offset_left = -520
	halo.offset_top = -260
	halo.offset_right = -60
	halo.offset_bottom = 160
	var halo2 := ColorRect.new()
	halo2.name = "HaloBottom"
	halo2.color = Color(0.21, 0.84, 0.75, 0.06)
	halo2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	halo2.rotation = -0.35
	root.add_child(halo2)
	halo2.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	halo2.offset_left = -140
	halo2.offset_top = -220
	halo2.offset_right = 420
	halo2.offset_bottom = 180


static func full_rect(c: Control) -> void:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


static func format_time(seconds: float) -> String:
	var s := int(maxf(0.0, seconds))
	return "%d:%02d" % [s / 60, s % 60]


## Crea una barra de título con botón "Volver" para las pantallas de menú.
static func header(root: Control, title_text: String, icon_name: String = "", on_back: Callable = Callable()) -> HBoxContainer:
	var bar := hbox(16)
	bar.name = "Header"
	root.add_child(bar)
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.offset_left = 36
	bar.offset_right = -36
	bar.offset_top = 22
	bar.offset_bottom = 96
	if icon_name != "":
		bar.add_child(icon(icon_name, 48, ACCENT))
	var tl := title(title_text, 46, TEXT, HORIZONTAL_ALIGNMENT_LEFT)
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(tl)
	if on_back.is_valid():
		var back := button(Loc.t("back"), "secondary", 22, Vector2(150, 54))
		back.name = "BackButton"
		back.pressed.connect(on_back)
		bar.add_child(back)
	return bar
