extends VBoxContainer

signal option_changed(key, value, is_dragging, slider)
signal option_committed(key, value)
signal drag_started(slider)
signal drag_ended(slider)

const CHANNELS: Array = [
	{"id": "master", "label": "DVHUDHUE_CHANNEL_MASTER", "prefix": "master"},
	{"id": "r", "label": "DVHUDHUE_CHANNEL_RED", "prefix": "r"},
	{"id": "y", "label": "DVHUDHUE_CHANNEL_YELLOW", "prefix": "y"},
	{"id": "g", "label": "DVHUDHUE_CHANNEL_GREEN", "prefix": "g"},
	{"id": "c", "label": "DVHUDHUE_CHANNEL_CYAN", "prefix": "c"},
	{"id": "b", "label": "DVHUDHUE_CHANNEL_BLUE", "prefix": "b"},
	{"id": "m", "label": "DVHUDHUE_CHANNEL_MAGENTA", "prefix": "m"}
]

const COLOR_SPACES: Array = ["HSV", "HSL", "OKHSV", "OKHSL", "OKLCH"]
const HDR_MODES: Array = ["Unclamped", "Clamped"]
const LIGHTNESS_MODES: Array = ["HDR Multiplier", "GIMP Clamp"]

const DEFAULT_OPTIONS: Dictionary = {
	"color_space": "HSV",
	"hdr_extraction_mode": "Unclamped",
	"overlap": 0.0,
	"lightness_mode": "HDR Multiplier",
	"master_lightness": 1.0, "master_chroma": 1.0, "master_hue": 0.0,
	"r_lightness": 1.0, "r_chroma": 1.0, "r_hue": 0.0,
	"y_lightness": 1.0, "y_chroma": 1.0, "y_hue": 0.0,
	"g_lightness": 1.0, "g_chroma": 1.0, "g_hue": 0.0,
	"c_lightness": 1.0, "c_chroma": 1.0, "c_hue": 0.0,
	"b_lightness": 1.0, "b_chroma": 1.0, "b_hue": 0.0,
	"m_lightness": 1.0, "m_chroma": 1.0, "m_hue": 0.0
}

var _options: Dictionary = DEFAULT_OPTIONS.duplicate()
var _active_channel_idx: int = 0
var _channel_buttons: Array = []
var _is_updating_ui: bool = false
var _is_dragging_slider: bool = false

onready var opt_color_space: OptionButton = $GlobalRow/SpaceBox/SpaceSelect
onready var opt_hdr_mode: OptionButton = $GlobalRow/HdrBox/HdrSelect
onready var opt_light_mode: OptionButton = $GlobalRow/ModeBox/ModeSelect
onready var slider_overlap: HSlider = $GlobalRow/OverlapBox/OverlapSlider
onready var lbl_overlap_val: Label = $GlobalRow/OverlapBox/OverlapVal

onready var tabs_container: HBoxContainer = $TabRow/TabsContainer
onready var btn_reset_channel: Button = $TabRow/ResetChannelBtn

onready var slider_lightness: HSlider = $SlidersBox/LightnessSlider
onready var lbl_lightness_val: Label = $SlidersBox/LightnessVal
onready var btn_reset_lightness: Button = $SlidersBox/LightnessResetBtn

onready var slider_chroma: HSlider = $SlidersBox/ChromaSlider
onready var lbl_chroma_val: Label = $SlidersBox/ChromaVal
onready var btn_reset_chroma: Button = $SlidersBox/ChromaResetBtn

onready var slider_hue: HSlider = $SlidersBox/HueSlider
onready var lbl_hue_val: Label = $SlidersBox/HueVal
onready var btn_reset_hue: Button = $SlidersBox/HueResetBtn

func _ready() -> void:
	_init_dropdowns()
	_init_channel_tabs()
	_connect_controls()
	_update_ui_from_options()

func _init_dropdowns() -> void:
	opt_color_space.clear()
	for cs in COLOR_SPACES:
		opt_color_space.add_item(cs)

	opt_hdr_mode.clear()
	for hm in HDR_MODES:
		opt_hdr_mode.add_item(hm)

	opt_light_mode.clear()
	for lm in LIGHTNESS_MODES:
		opt_light_mode.add_item(lm)

	for spec in [
		[opt_color_space, "GlobalRow/SpaceBox/Label", "DVHUDHUE_COLOR_SPACE_DESC"],
		[opt_hdr_mode, "GlobalRow/HdrBox/Label", "DVHUDHUE_HDR_EXTRACTION_MODE_DESC"],
		[opt_light_mode, "GlobalRow/ModeBox/Label", "DVHUDHUE_LIGHTNESS_MODE_DESC"],
		[slider_overlap, "GlobalRow/OverlapBox/Label", "DVHUDHUE_OVERLAP_DESC"]
	]:
		var tip: String = tr(spec[2])
		spec[0].hint_tooltip = tip
		if spec[0] is OptionButton:
			var popup: PopupMenu = (spec[0] as OptionButton).get_popup()
			if popup:
				popup.hint_tooltip = tip
				for i in range(popup.get_item_count()):
					popup.set_item_tooltip(i, tip)
		var lbl := get_node_or_null(spec[1]) as Control
		if lbl:
			lbl.hint_tooltip = tip
			lbl.mouse_filter = Control.MOUSE_FILTER_PASS
	lbl_overlap_val.hint_tooltip = tr("DVHUDHUE_OVERLAP_DESC")
	lbl_overlap_val.mouse_filter = Control.MOUSE_FILTER_PASS

func _init_channel_tabs() -> void:
	for child in tabs_container.get_children():
		child.queue_free()
	_channel_buttons.clear()

	for i in range(CHANNELS.size()):
		var ch = CHANNELS[i]
		var btn = Button.new()
		btn.text = tr(ch["label"])
		btn.toggle_mode = true
		btn.focus_mode = Control.FOCUS_ALL
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.rect_min_size = Vector2(0, 26)
		btn.connect("pressed", self, "_on_channel_tab_pressed", [i])
		tabs_container.add_child(btn)
		_channel_buttons.append(btn)

	_update_tab_selection()

func _connect_controls() -> void:
	opt_color_space.connect("item_selected", self, "_on_dropdown_selected", ["color_space", COLOR_SPACES])
	opt_hdr_mode.connect("item_selected", self, "_on_dropdown_selected", ["hdr_extraction_mode", HDR_MODES])
	opt_light_mode.connect("item_selected", self, "_on_dropdown_selected", ["lightness_mode", LIGHTNESS_MODES])

	_wire_slider(slider_overlap, "_on_overlap_changed")
	_wire_slider(slider_lightness, "_on_channel_slider_changed", ["_lightness", false, slider_lightness, lbl_lightness_val])
	_wire_slider(slider_chroma, "_on_channel_slider_changed", ["_chroma", false, slider_chroma, lbl_chroma_val])
	_wire_slider(slider_hue, "_on_channel_slider_changed", ["_hue", true, slider_hue, lbl_hue_val])

	btn_reset_channel.connect("pressed", self, "_on_reset_active_channel_pressed")
	btn_reset_lightness.connect("pressed", self, "_reset_channel_param", ["_lightness", 1.0])
	btn_reset_chroma.connect("pressed", self, "_reset_channel_param", ["_chroma", 1.0])
	btn_reset_hue.connect("pressed", self, "_reset_channel_param", ["_hue", 0.0])

func _wire_slider(s: HSlider, val_changed_method: String, binds: Array = []) -> void:
	s.connect("value_changed", self, val_changed_method, binds)
	s.connect("drag_started", self, "_on_slider_drag_started", [s])
	s.connect("drag_ended", self, "_on_slider_drag_ended", [s])

func _on_slider_drag_started(s: HSlider) -> void:
	_is_dragging_slider = true
	emit_signal("drag_started", s)

func _on_slider_drag_ended(value_changed: bool, s: HSlider) -> void:
	_is_dragging_slider = false
	emit_signal("drag_ended", s)
	var key = _get_key_for_slider(s)
	if not key.empty():
		emit_signal("option_committed", key, _options.get(key, 0.0))

func _get_key_for_slider(s: HSlider) -> String:
	var prefix = CHANNELS[_active_channel_idx]["prefix"]
	if s == slider_overlap:
		return "overlap"
	elif s == slider_lightness:
		return prefix + "_lightness"
	elif s == slider_chroma:
		return prefix + "_chroma"
	elif s == slider_hue:
		return prefix + "_hue"
	return ""

func _on_channel_tab_pressed(idx: int) -> void:
	if _active_channel_idx == idx:
		_update_tab_selection()
		return
	_active_channel_idx = idx
	_update_tab_selection()
	_update_channel_sliders_ui()

func _update_tab_selection() -> void:
	for i in range(_channel_buttons.size()):
		var btn: Button = _channel_buttons[i]
		btn.pressed = (i == _active_channel_idx)

func set_options(options: Dictionary) -> void:
	_options = DEFAULT_OPTIONS.duplicate()
	for k in options.keys():
		_options[k] = options[k]
	_update_ui_from_options()

func get_options() -> Dictionary:
	return _options.duplicate()

func get_active_channel_info() -> Dictionary:
	return CHANNELS[_active_channel_idx]

func get_focus_rows() -> Array:
	var rows = []
	rows.append([opt_color_space, opt_hdr_mode, opt_light_mode, slider_overlap])
	var tab_row = []
	for b in _channel_buttons:
		tab_row.append(b)
	tab_row.append(btn_reset_channel)
	rows.append(tab_row)
	rows.append([slider_lightness, btn_reset_lightness])
	rows.append([slider_chroma, btn_reset_chroma])
	rows.append([slider_hue, btn_reset_hue])
	return rows

func get_bottom_control() -> Control:
	return btn_reset_hue if is_instance_valid(btn_reset_hue) else null

func _select_dropdown_value(opt: OptionButton, key: String, items: Array, default_val: String) -> void:
	var idx: int = items.find(str(_options.get(key, default_val)))
	if idx != -1:
		opt.selected = idx

func _update_ui_from_options() -> void:
	if not is_inside_tree():
		return
	_is_updating_ui = true

	_select_dropdown_value(opt_color_space, "color_space", COLOR_SPACES, "HSV")
	_select_dropdown_value(opt_hdr_mode, "hdr_extraction_mode", HDR_MODES, "Unclamped")
	_select_dropdown_value(opt_light_mode, "lightness_mode", LIGHTNESS_MODES, "HDR Multiplier")

	var overlap_val = float(_options.get("overlap", 0.0))
	slider_overlap.value = overlap_val
	lbl_overlap_val.text = "%d%%" % int(round(overlap_val))

	_update_channel_sliders_ui()
	_is_updating_ui = false

func _update_channel_sliders_ui() -> void:
	_is_updating_ui = true
	var prefix = CHANNELS[_active_channel_idx]["prefix"]

	var l_val = float(_options.get(prefix + "_lightness", 1.0))
	slider_lightness.value = l_val
	lbl_lightness_val.text = "%.2f" % l_val

	var c_val = float(_options.get(prefix + "_chroma", 1.0))
	slider_chroma.value = c_val
	lbl_chroma_val.text = "%.2f" % c_val

	var h_val = float(_options.get(prefix + "_hue", 0.0))
	slider_hue.value = h_val
	lbl_hue_val.text = "%d°" % int(round(h_val))

	var upper_prefix: String = prefix.to_upper()
	var l_tip: String = tr("DVHUDHUE_%s_LIGHTNESS_DESC" % upper_prefix)
	var c_tip: String = tr("DVHUDHUE_%s_CHROMA_DESC" % upper_prefix)
	var h_tip: String = tr("DVHUDHUE_%s_HUE_DESC" % upper_prefix)
	for pair in [
		[slider_lightness, lbl_lightness_val, "SlidersBox/LightnessLabel", l_tip],
		[slider_chroma, lbl_chroma_val, "SlidersBox/ChromaLabel", c_tip],
		[slider_hue, lbl_hue_val, "SlidersBox/HueLabel", h_tip]
	]:
		pair[0].hint_tooltip = pair[3]
		pair[1].hint_tooltip = pair[3]
		pair[1].mouse_filter = Control.MOUSE_FILTER_PASS
		var lbl := get_node_or_null(pair[2]) as Control
		if lbl:
			lbl.hint_tooltip = pair[3]
			lbl.mouse_filter = Control.MOUSE_FILTER_PASS

	_is_updating_ui = false

func _on_dropdown_selected(idx: int, key: String, items: Array) -> void:
	if _is_updating_ui:
		return
	var val = items[idx]
	_options[key] = val
	emit_signal("option_changed", key, val, false, null)
	emit_signal("option_committed", key, val)

func _on_overlap_changed(val: float) -> void:
	lbl_overlap_val.text = "%d%%" % int(round(val))
	if _is_updating_ui:
		return
	_options["overlap"] = val
	emit_signal("option_changed", "overlap", val, _is_dragging_slider, slider_overlap)

func _on_channel_slider_changed(val: float, suffix: String, is_hue: bool, slider: HSlider, lbl: Label) -> void:
	lbl.text = ("%d°" % int(round(val))) if is_hue else ("%.2f" % val)
	if _is_updating_ui:
		return
	var key = CHANNELS[_active_channel_idx]["prefix"] + suffix
	_options[key] = val
	emit_signal("option_changed", key, val, _is_dragging_slider, slider)

func _on_reset_active_channel_pressed() -> void:
	var prefix = CHANNELS[_active_channel_idx]["prefix"]
	_options[prefix + "_lightness"] = 1.0
	_options[prefix + "_chroma"] = 1.0
	_options[prefix + "_hue"] = 0.0
	_update_channel_sliders_ui()
	emit_signal("option_changed", prefix + "_lightness", 1.0, false, null)
	emit_signal("option_changed", prefix + "_chroma", 1.0, false, null)
	emit_signal("option_changed", prefix + "_hue", 0.0, false, null)
	emit_signal("option_committed", prefix + "_hue", 0.0)

func _reset_channel_param(suffix: String, default_val: float) -> void:
	var key = CHANNELS[_active_channel_idx]["prefix"] + suffix
	_options[key] = default_val
	_update_channel_sliders_ui()
	emit_signal("option_changed", key, default_val, false, null)
	emit_signal("option_committed", key, default_val)
