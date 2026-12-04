extends "res://DVHudHueMod/visualizer/BaseVisualizer.gd"

const COPY_ALL_ID: int = 999
const ROLE_OPTIONS: Array = [
	{"id": "", "label": "DVHUDHUE_ROLE_VANILLA"},
	{"id": "ui", "label": "DVHUDHUE_PALETTE_UI"},
	{"id": "direction", "label": "DVHUDHUE_PALETTE_DIRECTION"},
	{"id": "ok", "label": "DVHUDHUE_PALETTE_OK"},
	{"id": "warn", "label": "DVHUDHUE_PALETTE_WARN"},
	{"id": "err", "label": "DVHUDHUE_PALETTE_ERR"},
	{"id": "border", "label": "DVHUDHUE_PALETTE_BORDER"}
]

var _firing_cones_color: String = ""
var _mineral_markers_color: String = ""
var _updating_ui_state: bool = false
var _swatch_icons: Dictionary = {}

func _get_config_section() -> String:
	return "DVHUDHUE_OPTIONS"

func _get_hud_part_name() -> String:
	return "hud"

func _get_hud_select():
	var vbox = _get_toolbar_vbox()
	if not vbox:
		return null
	return vbox.get_node_or_null("MainRow/HudSelect")

func _get_copy_to_menu():
	var vbox = _get_toolbar_vbox()
	if not vbox:
		return null
	return vbox.get_node_or_null("MainRow/CopyToMenu")

func _get_firing_cones_select():
	var vbox = _get_toolbar_vbox()
	if not vbox:
		return null
	return vbox.get_node_or_null("MainRow/FiringConesSelect")

func _get_mineral_markers_select():
	var vbox = _get_toolbar_vbox()
	if not vbox:
		return null
	return vbox.get_node_or_null("MainRow/MineralMarkersSelect")

func _get_focus_control():
	return _get_hud_select()

func _get_bottom_focus_control():
	var save_row = _get_save_row()
	if save_row and save_row.visible:
		var inp = _get_name_input()
		if inp:
			return inp
	return _get_hud_select()

func _get_toolbar_rows() -> Array:
	return [
		[
			_get_hud_select(),
			_get_copy_to_menu(),
			_get_firing_cones_select(),
			_get_mineral_markers_select()
		],
		[
			_get_preset_select(),
			_get_save_toggle_btn(),
			_get_delete_btn(),
			_get_folder_btn()
		],
		[
			_get_name_input(),
			_get_save_confirm_btn(),
			_get_save_cancel_btn()
		]
	]

func _get_role_label(role_entry: Dictionary) -> String:
	return tr(str(role_entry["label"]))

static func _make_swatch_texture(swatch_color: Color) -> ImageTexture:
	var max_v: float = max(swatch_color.r, max(swatch_color.g, swatch_color.b))
	var fill: Color = swatch_color
	if max_v > 0.001:
		fill = Color(swatch_color.r / max_v, swatch_color.g / max_v, swatch_color.b / max_v, 1.0)
	else:
		fill = Color(0.0, 0.0, 0.0, 1.0)

	var img := Image.new()
	img.create(12, 12, false, Image.FORMAT_RGBA8)
	img.lock()
	var border_c := Color(0.15, 0.15, 0.15, 0.9)
	for y in range(12):
		for x in range(12):
			if x == 0 or y == 0 or x == 11 or y == 11:
				img.set_pixel(x, y, border_c)
			else:
				img.set_pixel(x, y, fill)
	img.unlock()

	var tex := ImageTexture.new()
	tex.create_from_image(img, 0)
	return tex

func _get_role_swatch_color(role_id: String, target_key: String, shift_data: Dictionary) -> Color:
	if role_id.empty():
		if target_key == "firing_cones_color":
			var base_blue := Color(0.1, 0.6, 2.0, 1.0)
			return base_blue if shift_data.empty() else ColorUtils.recolor_color(base_blue, shift_data)
		return Color(0.0, 1.0, 0.0, 1.0)

	var resolved = PresetManager.resolve_hud_role_color(_selected_hud_id, role_id)
	var base_c: Color = resolved if (resolved is Color) else Color.white
	return base_c if shift_data.empty() else ColorUtils.recolor_color(base_c, shift_data)

func _refresh_role_dropdown(opt_btn, target_key: String, selected_role: String, shift_data: Dictionary) -> void:
	if not opt_btn:
		return
	var needs_rebuild: bool = (opt_btn.get_item_count() != ROLE_OPTIONS.size())
	if needs_rebuild:
		opt_btn.clear()
	var selected_idx: int = 0
	for i in range(ROLE_OPTIONS.size()):
		var entry: Dictionary = ROLE_OPTIONS[i]
		var role_id: String = str(entry["id"])
		var icon_c: Color = _get_role_swatch_color(role_id, target_key, shift_data)
		var tex_key: String = "%s|%d|%d" % [target_key, i, icon_c.to_rgba32()]
		var icon_tex: ImageTexture = _swatch_icons.get(tex_key)
		if not icon_tex:
			icon_tex = _make_swatch_texture(icon_c)
			_swatch_icons[tex_key] = icon_tex
		if needs_rebuild:
			opt_btn.add_icon_item(icon_tex, _get_role_label(entry), i)
		else:
			opt_btn.set_item_icon(i, icon_tex)
			opt_btn.set_item_text(i, _get_role_label(entry))
		if role_id == selected_role:
			selected_idx = i
	opt_btn.select(selected_idx)

func _setup_selector() -> void:
	var opt_btn = _get_hud_select()
	if opt_btn:
		opt_btn.focus_mode = Control.FOCUS_ALL
		opt_btn.hint_tooltip = tr("DVHUDHUE_HUD_SELECT_TOOLTIP")
		_bind_popup_tooltip(opt_btn)
		if not opt_btn.is_connected("item_selected", self, "_on_hud_selected"):
			opt_btn.connect("item_selected", self, "_on_hud_selected")

	var copy_menu = _get_copy_to_menu()
	if copy_menu:
		copy_menu.focus_mode = Control.FOCUS_ALL
		copy_menu.hint_tooltip = tr("DVHUDHUE_COPY_TO_TOOLTIP")
		_bind_popup_tooltip(copy_menu)
		var popup = copy_menu.get_popup()
		if popup:
			if not popup.is_connected("about_to_show", self, "_populate_copy_to_popup"):
				popup.connect("about_to_show", self, "_populate_copy_to_popup")
			if not popup.is_connected("id_pressed", self, "_on_copy_to_id_pressed"):
				popup.connect("id_pressed", self, "_on_copy_to_id_pressed")

	var role_specs: Array = [
		[_get_firing_cones_select(), "firing_cones_color", "DVHUDHUE_FIRING_CONES_DESC"],
		[_get_mineral_markers_select(), "mineral_markers_color", "DVHUDHUE_MINERAL_MARKERS_DESC"]
	]
	for spec in role_specs:
		var sel = spec[0]
		if sel:
			sel.focus_mode = Control.FOCUS_ALL
			sel.hint_tooltip = tr(spec[2])
			_bind_popup_tooltip(sel)
			if not sel.is_connected("item_selected", self, "_on_role_selected"):
				sel.connect("item_selected", self, "_on_role_selected", [spec[1]])

	_refresh_hud_selectors()
	_populate_copy_to_popup()

func _refresh_hud_selectors() -> void:
	_updating_ui_state = true
	var hud_cfg: Dictionary = PresetManager.load_hud_config(_selected_hud_id)
	_firing_cones_color = str(hud_cfg.get("firing_cones_color", ""))
	_mineral_markers_color = str(hud_cfg.get("mineral_markers_color", ""))

	var shift_data: Dictionary = ColorUtils.get_shift_data(_get_effective_preview_options())
	_refresh_role_dropdown(_get_firing_cones_select(), "firing_cones_color", _firing_cones_color, shift_data)
	_refresh_role_dropdown(_get_mineral_markers_select(), "mineral_markers_color", _mineral_markers_color, shift_data)

	var opt_btn = _get_hud_select()
	if opt_btn:
		opt_btn.clear()
		var selected_idx: int = 0
		for i in range(_available_hud_ids.size()):
			var hid = str(_available_hud_ids[i])
			var item_label = tr(hid)
			if PresetManager.is_hud_customized(hid):
				item_label = item_label + " *"
			opt_btn.add_item(item_label, i)
			if hid == _selected_hud_id:
				selected_idx = i

		if _available_hud_ids.size() > 0:
			opt_btn.select(selected_idx)

	_updating_ui_state = false

func _on_role_selected(index: int, target_key: String) -> void:
	if _updating_ui_state or index < 0 or index >= ROLE_OPTIONS.size():
		return
	var role_id: String = str(ROLE_OPTIONS[index]["id"])
	if target_key == "firing_cones_color":
		_firing_cones_color = role_id
	elif target_key == "mineral_markers_color":
		_mineral_markers_color = role_id

	_fetch_preview_options()
	var prev_cfg: Dictionary = PresetManager.load_hud_config(_selected_hud_id)
	var prev_preset: String = str(prev_cfg.get("active_preset", PresetManager.PRESET_ID_DEFAULT))
	PresetManager.save_hud_part(
		_selected_hud_id,
		"hud",
		_preview_options,
		null,
		"",
		{target_key: role_id}
	)
	var new_cfg: Dictionary = PresetManager.load_hud_config(_selected_hud_id)
	var new_preset: String = str(new_cfg.get("active_preset", PresetManager.PRESET_ID_DEFAULT))
	_refresh_hud_selectors()
	_update_preview_colors()
	var tree = get_tree()
	if tree:
		if prev_preset != new_preset:
			tree.call_group("dvhudhue_visualizers", "_refresh_presets_dropdown")
		tree.call_group("dvhudhue_visualizers", "_refresh_hud_selectors")
		tree.call_group("dv_hud_recolorable", "_queue_recolor")

func _populate_copy_to_popup() -> void:
	var copy_menu = _get_copy_to_menu()
	if not copy_menu:
		return
	var popup = copy_menu.get_popup()
	if not popup:
		return

	popup.clear()
	popup.add_item(tr("DVHUDHUE_COPY_TO_ALL"), COPY_ALL_ID)
	popup.add_separator()
	for i in range(_available_hud_ids.size()):
		var hid = str(_available_hud_ids[i])
		if hid == _selected_hud_id:
			continue
		popup.add_item(tr(hid), i)

func _on_copy_to_id_pressed(id: int) -> void:
	_flush_pending_disk_save()

	var target_ids: Array = []
	if id == COPY_ALL_ID:
		for hid in _available_hud_ids:
			var hid_str: String = str(hid)
			if hid_str != _selected_hud_id:
				target_ids.append(hid_str)
	elif id >= 0 and id < _available_hud_ids.size():
		target_ids.append(str(_available_hud_ids[id]))
	else:
		return

	var src_cfg: Dictionary = PresetManager.load_hud_config(_selected_hud_id)
	var src_preset_id: String = str(src_cfg.get("active_preset", PresetManager.PRESET_ID_DEFAULT))
	if not src_preset_id.empty() and src_preset_id != PresetManager.PRESET_ID_DEFAULT and src_preset_id != PresetManager.PRESET_ID_CUSTOM:
		var src_preset: Dictionary = PresetManager.load_preset_file(src_preset_id)
		if not src_preset.empty():
			var preset_name: String = str(src_preset.get("name", src_preset_id.get_basename()))
			var src_group: String = PresetManager.get_preset_hud_group(_selected_hud_id)
			var conflicting_huds: Array = []
			var seen_groups: Dictionary = {}
			for dst_id in target_ids:
				var dst_group: String = PresetManager.get_preset_hud_group(dst_id)
				if dst_group == src_group or seen_groups.has(dst_group):
					continue
				seen_groups[dst_group] = true
				var existing: Dictionary = PresetManager.find_existing_preset(preset_name, dst_id)
				if not existing.empty():
					conflicting_huds.append(dst_id)
			if not conflicting_huds.empty():
				var msg: String = ""
				if conflicting_huds.size() == 1:
					msg = tr("DVHUDHUE_CONFIRM_COPY_OVERWRITE_ONE") % [preset_name, tr(conflicting_huds[0])]
				else:
					msg = tr("DVHUDHUE_CONFIRM_COPY_OVERWRITE_MULTI") % [preset_name, conflicting_huds.size()]
				_show_confirm_dialog("copy_overwrite", msg, tr("DVHUDHUE_OVERWRITE_BTN"), {"id": id})
				return

	if id == COPY_ALL_ID:
		var all_msg: String = tr("DVHUDHUE_CONFIRM_COPY_ALL_TEXT") % [tr(_selected_hud_id)]
		_show_confirm_dialog("copy_overwrite", all_msg, tr("DVHUDHUE_OVERWRITE_BTN"), {"id": id})
		return

	var single_dst: String = str(target_ids[0])
	if PresetManager.is_hud_customized(single_dst):
		var dst_msg: String = tr("DVHUDHUE_CONFIRM_COPY_HUD_OVERWRITE") % [tr(single_dst), tr(_selected_hud_id)]
		_show_confirm_dialog("copy_overwrite", dst_msg, tr("DVHUDHUE_OVERWRITE_BTN"), {"id": id})
		return

	_perform_copy_to(id)

func _on_copy_overwrite_confirmed(payload: Dictionary) -> void:
	_perform_copy_to(int(payload.get("id", -1)))

func _perform_copy_to(id: int) -> void:
	if id == COPY_ALL_ID:
		PresetManager.copy_hud_config_to_all(_selected_hud_id, _available_hud_ids)
		_show_status(tr("DVHUDHUE_STATUS_COPIED_ALL"), false)
	elif id >= 0 and id < _available_hud_ids.size():
		var dst_id = str(_available_hud_ids[id])
		PresetManager.copy_hud_config(_selected_hud_id, dst_id)
		_show_status(tr("DVHUDHUE_STATUS_COPIED_TO") + ": " + tr(dst_id), false)
	else:
		return

	var tree = get_tree()
	if tree:
		tree.call_group("dvhudhue_visualizers", "_refresh_hud_selectors")
		tree.call_group("dvhudhue_visualizers", "_refresh_presets_dropdown")
		tree.call_group("dv_hud_recolorable", "_queue_recolor")

func _update_info_label() -> void:
	var info_lbl = _get_info_label()
	if not info_lbl:
		return
	info_lbl.text = tr("DVHUDHUE_INFO_EDITING_HUD") + ": " + tr(_selected_hud_id)

func _on_hud_selected(index: int) -> void:
	if index >= 0 and index < _available_hud_ids.size():
		var new_id = str(_available_hud_ids[index])
		if new_id != _selected_hud_id:
			_flush_pending_disk_save()
			_select_active_hud(new_id)

func _should_reload_preview_ship() -> bool:
	return _preview_ship_hud_id != _selected_hud_id

func _on_hud_switched(hud_changed: bool) -> void:
	if hud_changed and _is_active_tab():
		_reload_preview_ship()

func _customize_preview_ship_pre(ship_node) -> void:
	ship_node.setConfig("hud.type", _selected_hud_id)
	ship_node.forceHud = _selected_hud_id
	if ship_node.has_method("setTunedValue"):
		ship_node.setTunedValue("Hud", "TUNE_HUD_HIDE", 100.0)
	if not "forceHudFeature" in ship_node or not (ship_node.forceHudFeature is Dictionary):
		ship_node.forceHudFeature = {}
	ship_node.forceHudFeature["contrast"] = 5.0
	ship_node.preheat = true

func _customize_preview_ship_post(_ship_node, hud_node) -> void:
	hud_node.visible = true
	if "Huds" in hud_node:
		hud_node.get_node("Huds").visible = true

func _check_preview_ready() -> bool:
	var hud = _get_hud()
	if hud and ("display" in hud and hud.display and is_instance_valid(hud.display)):
		return true
	return false

func _compute_preview_hash(effective_opts: Dictionary) -> int:
	return PresetManager.compute_hud_hash(effective_opts, _selected_hud_id, _firing_cones_color, _mineral_markers_color)

func _decorate_preview_shift_data(shift_data: Dictionary, full_hash: int) -> Dictionary:
	return PresetManager.attach_hud_extras(shift_data, _selected_hud_id, _firing_cones_color, _mineral_markers_color, full_hash)

func _apply_preview_recolor(hud_node, shift_data: Dictionary) -> void:
	_updating_ui_state = true
	_refresh_role_dropdown(_get_firing_cones_select(), "firing_cones_color", _firing_cones_color, shift_data)
	_refresh_role_dropdown(_get_mineral_markers_select(), "mineral_markers_color", _mineral_markers_color, shift_data)
	_updating_ui_state = false
	HudRecolorer.apply_recolor(hud_node, shift_data, debug_dynamic_properties)
