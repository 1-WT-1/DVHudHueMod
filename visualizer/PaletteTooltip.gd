extends PanelContainer

const ROLES: Array = [
	{"id": "ui", "label": "DVHUDHUE_PALETTE_UI"},
	{"id": "ok", "label": "DVHUDHUE_PALETTE_OK"},
	{"id": "warn", "label": "DVHUDHUE_PALETTE_WARN"},
	{"id": "err", "label": "DVHUDHUE_PALETTE_ERR"},
	{"id": "border", "label": "DVHUDHUE_PALETTE_BORDER"},
	{"id": "bg", "label": "DVHUDHUE_PALETTE_BG"}
]

const CHANNEL_REF_COLORS: Dictionary = {
	"r": Color(1.0, 0.0, 0.0),
	"y": Color(1.0, 1.0, 0.0),
	"g": Color(0.0, 1.0, 0.0),
	"c": Color(0.0, 1.0, 1.0),
	"b": Color(0.0, 0.0, 1.0),
	"m": Color(1.0, 0.0, 1.0)
}

var _base_palette: Dictionary = {}
var _swatches: Dictionary = {}
var _channel_row: HBoxContainer = null
var _channel_swatch_panel: PanelContainer = null
var _channel_orig_rect: ColorRect = null
var _channel_recolored_rect: ColorRect = null
var _channel_label: Label = null
var _channel_sep: HSeparator = null

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_ui()

func _ready() -> void:
	if _swatches.empty():
		_build_ui()

func _build_ui() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	var style: StyleBoxFlat = null
	var hev_panel = load("res://HevLib/ui/themes/styles/tooltip/panel.tres")
	if hev_panel and hev_panel is StyleBoxFlat:
		style = hev_panel.duplicate()
		style.border_width_left = 2
		style.border_width_top = 2
		style.border_width_right = 2
		style.border_width_bottom = 2
		style.content_margin_left = 12
		style.content_margin_top = 8
		style.content_margin_right = 12
		style.content_margin_bottom = 8
	else:
		style = StyleBoxFlat.new()
		style.bg_color = Color(0, 0, 0, 1.0)
		style.border_color = Color(0.784314, 0.784314, 0.784314, 0.8)
		style.border_width_left = 2
		style.border_width_top = 2
		style.border_width_right = 2
		style.border_width_bottom = 2
		style.corner_radius_top_left = 5
		style.corner_radius_top_right = 5
		style.corner_radius_bottom_left = 5
		style.corner_radius_bottom_right = 5
		style.content_margin_left = 12
		style.content_margin_top = 8
		style.content_margin_right = 12
		style.content_margin_bottom = 8
	add_stylebox_override("panel", style)

	var main_vbox = VBoxContainer.new()
	main_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main_vbox.set("custom_constants/separation", 6)
	add_child(main_vbox)

	_channel_row = HBoxContainer.new()
	_channel_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_channel_row.alignment = BoxContainer.ALIGN_CENTER
	_channel_row.set("custom_constants/separation", 8)
	_channel_row.visible = false
	main_vbox.add_child(_channel_row)

	_channel_swatch_panel = PanelContainer.new()
	_channel_swatch_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ch_style = StyleBoxFlat.new()
	ch_style.bg_color = Color(0.0, 0.0, 0.0, 1.0)
	ch_style.border_color = Color(0.784314, 0.784314, 0.784314, 0.6)
	ch_style.border_width_left = 1
	ch_style.border_width_top = 1
	ch_style.border_width_right = 1
	ch_style.border_width_bottom = 1
	ch_style.corner_radius_top_left = 2
	ch_style.corner_radius_top_right = 2
	ch_style.corner_radius_bottom_left = 2
	ch_style.corner_radius_bottom_right = 2
	ch_style.content_margin_left = 1
	ch_style.content_margin_top = 1
	ch_style.content_margin_right = 1
	ch_style.content_margin_bottom = 1
	_channel_swatch_panel.add_stylebox_override("panel", ch_style)
	_channel_row.add_child(_channel_swatch_panel)

	var ch_hbox = HBoxContainer.new()
	ch_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ch_hbox.set("custom_constants/separation", 1)
	_channel_swatch_panel.add_child(ch_hbox)

	_channel_orig_rect = ColorRect.new()
	_channel_orig_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_channel_orig_rect.rect_min_size = Vector2(30, 20)
	ch_hbox.add_child(_channel_orig_rect)

	_channel_recolored_rect = ColorRect.new()
	_channel_recolored_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_channel_recolored_rect.rect_min_size = Vector2(30, 20)
	ch_hbox.add_child(_channel_recolored_rect)

	_channel_label = Label.new()
	_channel_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_channel_label.modulate = Color(0.95, 0.95, 0.95, 0.95)
	_channel_row.add_child(_channel_label)

	_channel_sep = HSeparator.new()
	_channel_sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_channel_sep.visible = false
	main_vbox.add_child(_channel_sep)

	var hbox = HBoxContainer.new()
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.set("custom_constants/separation", 8)
	main_vbox.add_child(hbox)

	for role_data in ROLES:
		var role: String = role_data["id"]
		var chip_vbox = VBoxContainer.new()
		chip_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip_vbox.set("custom_constants/separation", 2)
		hbox.add_child(chip_vbox)

		var swatch_panel = PanelContainer.new()
		swatch_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var chip_style = StyleBoxFlat.new()
		chip_style.bg_color = Color(0.0, 0.0, 0.0, 1.0)
		chip_style.border_color = Color(0.784314, 0.784314, 0.784314, 0.6)
		chip_style.border_width_left = 1
		chip_style.border_width_top = 1
		chip_style.border_width_right = 1
		chip_style.border_width_bottom = 1
		chip_style.corner_radius_top_left = 2
		chip_style.corner_radius_top_right = 2
		chip_style.corner_radius_bottom_left = 2
		chip_style.corner_radius_bottom_right = 2
		chip_style.content_margin_left = 1
		chip_style.content_margin_top = 1
		chip_style.content_margin_right = 1
		chip_style.content_margin_bottom = 1
		swatch_panel.add_stylebox_override("panel", chip_style)
		chip_vbox.add_child(swatch_panel)

		var swatch_vbox = VBoxContainer.new()
		swatch_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		swatch_vbox.set("custom_constants/separation", 1)
		swatch_panel.add_child(swatch_vbox)

		var top_rect = ColorRect.new()
		top_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_rect.rect_min_size = Vector2(54, 18)
		swatch_vbox.add_child(top_rect)

		var bottom_rect = ColorRect.new()
		bottom_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bottom_rect.rect_min_size = Vector2(54, 18)
		swatch_vbox.add_child(bottom_rect)

		var lbl = Label.new()
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.align = Label.ALIGN_CENTER
		lbl.text = tr(role_data["label"])
		lbl.modulate = Color(0.78, 0.78, 0.78, 0.9)
		chip_vbox.add_child(lbl)

		_swatches[role] = {
			"top": top_rect,
			"bottom": bottom_rect
		}

	if not _base_palette.empty():
		_apply_base_palette()

static func _normalize_for_display(c: Color) -> Color:
	if c.v > 1.0:
		return Color(c.r / c.v, c.g / c.v, c.b / c.v, 1.0)
	return Color(clamp(c.r, 0.0, 1.0), clamp(c.g, 0.0, 1.0), clamp(c.b, 0.0, 1.0), 1.0)

func setup_base_palette(palette: Dictionary) -> void:
	_base_palette = palette.duplicate()
	_apply_base_palette()

func _apply_base_palette() -> void:
	for role_data in ROLES:
		var role_id: String = role_data["id"]
		var c: Color = _base_palette.get(role_id, Color.white)
		var display_c: Color = _normalize_for_display(c)
		if _swatches.has(role_id):
			_swatches[role_id]["top"].color = display_c
			_swatches[role_id]["bottom"].color = display_c

func update_recolored_colors(recolored_palette: Dictionary) -> void:
	for role_data in ROLES:
		var role_id: String = role_data["id"]
		if recolored_palette.has(role_id) and _swatches.has(role_id):
			var c: Color = recolored_palette[role_id]
			_swatches[role_id]["bottom"].color = _normalize_for_display(c)

func update_active_channel(channel_info: Dictionary, recolored_ref = null) -> void:
	if not _channel_row:
		return
	if channel_info.empty():
		_channel_row.visible = false
		if _channel_sep:
			_channel_sep.visible = false
		return
	_channel_row.visible = true
	if _channel_sep:
		_channel_sep.visible = true
	var label_key: String = str(channel_info.get("label", ""))
	_channel_label.text = tr(label_key) if not label_key.empty() else ""

	var ch_id: String = str(channel_info.get("id", ""))
	if CHANNEL_REF_COLORS.has(ch_id):
		var orig_c: Color = CHANNEL_REF_COLORS[ch_id]
		_channel_swatch_panel.visible = true
		_channel_orig_rect.color = _normalize_for_display(orig_c)
		if recolored_ref is Color:
			_channel_recolored_rect.color = _normalize_for_display(recolored_ref)
		else:
			_channel_recolored_rect.color = _normalize_for_display(orig_c)
	else:
		_channel_swatch_panel.visible = false
