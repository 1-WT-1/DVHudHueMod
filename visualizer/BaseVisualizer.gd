extends MarginContainer

const ColorUtils = preload("res://DVHudHueMod/scripts/ColorUtils.gd")
const HudRecolorer = preload("res://DVHudHueMod/scripts/HudRecolorer.gd")
const PresetManager = preload("res://DVHudHueMod/scripts/PresetManager.gd")

const DEBOUNCE_SEC: float = 0.18
const STATUS_DURATION_SEC: float = 3.5

const DEFAULT_OPTIONS: Dictionary = PresetManager.DEFAULT_OPTIONS

var ConfigDriver: HevLibPointers._ConfigDriver = ModLoader._savedObjects[0].ConfigDriver if (ModLoader and ModLoader._savedObjects.size() > 0 and ModLoader._savedObjects[0]) else null
var debug_dynamic_properties: bool = false
var ship = null
var display_container = null
var _subscribed: bool = false
var _initializing: bool = false
var _preview_ready: bool = false
var _set_player_ship: bool = false
var _last_options_hash: int = 0
var _cached_shift_data: Dictionary = {}
var _has_pending_update: bool = false
var _pending_disk_save: bool = false
var _is_dragging: bool = false
var _active_drag_slider = null
const PaletteTooltipScript = preload("res://DVHudHueMod/visualizer/PaletteTooltip.gd")
var _tooltip_layer: CanvasLayer = null
var _palette_tooltip: Control = null
var _debounce_elapsed: float = 0.0
var _status_elapsed: float = 0.0
var _status_active: bool = false
var _preview_options: Dictionary = DEFAULT_OPTIONS.duplicate()
var _channel_settings: Control = null

var _available_hud_ids: Array = []
var _selected_hud_id: String = PresetManager.DEFAULT_HUD_ID
var _preview_ship_hud_id: String = ""
var _dropdown_presets: Array = []
var _confirm_dialog: ConfirmationDialog = null
var _save_dialog: ConfirmationDialog = null
var _save_dialog_input: LineEdit = null
var _pending_confirm_action: String = ""
var _pending_confirm_payload: Dictionary = {}

func _get_config_section() -> String:
	return ""

func _get_hud_part_name() -> String:
	return "hud"

func _get_auto_match_override():
	return null

func _get_focus_control():
	return null

func _get_bottom_focus_control():
	if _channel_settings and _channel_settings.has_method("get_bottom_control"):
		var b = _channel_settings.get_bottom_control()
		if b:
			return b
	return _get_focus_control()

func _get_toolbar_rows() -> Array:
	return []

func _setup_selector() -> void:
	pass

func _refresh_hud_selectors() -> void:
	pass

func _update_info_label() -> void:
	pass

func _on_hud_switched(_hud_changed: bool) -> void:
	pass

func _should_reload_preview_ship() -> bool:
	return false

func _customize_preview_ship_pre(_ship_node) -> void:
	pass

func _customize_preview_ship_post(_ship_node, _hud_node) -> void:
	pass

func _check_preview_ready() -> bool:
	return false

func _get_effective_preview_options() -> Dictionary:
	return _preview_options

func _compute_preview_hash(effective_opts: Dictionary) -> int:
	return effective_opts.hash()

func _decorate_preview_shift_data(shift_data: Dictionary, _full_hash: int) -> Dictionary:
	return shift_data

func _apply_preview_recolor(_hud_node, _shift_data: Dictionary) -> void:
	pass

func _get_viewport():
	return get_node_or_null("Layout/PreviewBox/MarginContainer/Viewport")

func _get_toolbar_vbox():
	return get_node_or_null("Layout/ControlsPanel/MarginContainer/VBoxContainer/Toolbar")

func _get_preset_select():
	var vbox = _get_toolbar_vbox()
	return vbox.get_node_or_null("PresetRow/PresetSelect") if vbox else null

func _get_save_toggle_btn():
	var vbox = _get_toolbar_vbox()
	return vbox.get_node_or_null("PresetRow/SaveToggleBtn") if vbox else null

func _get_delete_btn():
	var vbox = _get_toolbar_vbox()
	return vbox.get_node_or_null("PresetRow/DeleteBtn") if vbox else null

func _get_folder_btn():
	var vbox = _get_toolbar_vbox()
	return vbox.get_node_or_null("PresetRow/FolderBtn") if vbox else null

func _get_save_row():
	var vbox = _get_toolbar_vbox()
	if not vbox:
		return null
	return vbox.get_node_or_null("SaveRow")

func _get_name_input():
	var sr = _get_save_row()
	if not sr:
		return null
	return sr.get_node_or_null("NameInput")

func _get_save_confirm_btn():
	var sr = _get_save_row()
	if not sr:
		return null
	return sr.get_node_or_null("SaveConfirmBtn")

func _get_save_cancel_btn():
	var sr = _get_save_row()
	if not sr:
		return null
	return sr.get_node_or_null("SaveCancelBtn")

func _get_info_label():
	var vbox = _get_toolbar_vbox()
	if not vbox:
		return null
	return vbox.get_node_or_null("StatusRow/InfoLabel")

func _get_status_label():
	var vbox = _get_toolbar_vbox()
	if not vbox:
		return null
	return vbox.get_node_or_null("StatusRow/StatusLabel")

func _discover_available_huds() -> void:
	_available_hud_ids = PresetManager.get_available_hud_ids()

func _setup_shared_toolbar() -> void:
	var preset_sel = _get_preset_select()
	if preset_sel:
		preset_sel.hint_tooltip = tr("DVHUDHUE_PRESET_SELECT_TOOLTIP")
		_bind_popup_tooltip(preset_sel)
		if not preset_sel.is_connected("item_selected", self, "_on_preset_selected"):
			preset_sel.connect("item_selected", self, "_on_preset_selected")
		var popup = preset_sel.get_popup()
		if popup and not popup.is_connected("about_to_show", self, "_on_preset_popup_about_to_show"):
			popup.connect("about_to_show", self, "_on_preset_popup_about_to_show")

	var save_toggle = _get_save_toggle_btn()
	if save_toggle:
		save_toggle.hint_tooltip = tr("DVHUDHUE_SAVE_DRAWER_TOOLTIP")
		if not save_toggle.is_connected("pressed", self, "_on_save_toggle_pressed"):
			save_toggle.connect("pressed", self, "_on_save_toggle_pressed")

	var del_btn = _get_delete_btn()
	if del_btn:
		del_btn.hint_tooltip = tr("DVHUDHUE_DELETE_PRESET_TOOLTIP")
		if not del_btn.is_connected("pressed", self, "_on_delete_preset_pressed"):
			del_btn.connect("pressed", self, "_on_delete_preset_pressed")

	var folder_btn = _get_folder_btn()
	if folder_btn:
		folder_btn.hint_tooltip = tr("DVHUDHUE_OPEN_FOLDER_TOOLTIP")
		if not folder_btn.is_connected("pressed", self, "_on_open_folder_pressed"):
			folder_btn.connect("pressed", self, "_on_open_folder_pressed")

	var name_inp = _get_name_input()
	if name_inp:
		name_inp.hint_tooltip = tr("DVHUDHUE_SAVE_NAME_TOOLTIP")
		if not name_inp.is_connected("text_entered", self, "_on_save_name_entered"):
			name_inp.connect("text_entered", self, "_on_save_name_entered")

	var save_confirm = _get_save_confirm_btn()
	if save_confirm:
		save_confirm.hint_tooltip = tr("DVHUDHUE_SAVE_CONFIRM_TOOLTIP")
		if not save_confirm.is_connected("pressed", self, "_on_save_confirm_pressed"):
			save_confirm.connect("pressed", self, "_on_save_confirm_pressed")

	var save_cancel = _get_save_cancel_btn()
	if save_cancel:
		save_cancel.hint_tooltip = tr("DVHUDHUE_SAVE_CANCEL_TOOLTIP")
		if not save_cancel.is_connected("pressed", self, "_on_save_cancel_pressed"):
			save_cancel.connect("pressed", self, "_on_save_cancel_pressed")

	_refresh_presets_dropdown()
	_update_info_label()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		var save_row = _get_save_row()
		if save_row and save_row.visible:
			_on_save_cancel_pressed()
			get_tree().set_input_as_handled()

func _bind_popup_tooltip(menu_or_opt) -> void:
	if not menu_or_opt or not menu_or_opt.has_method("get_popup"):
		return
	var popup = menu_or_opt.get_popup()
	if popup and not popup.is_connected("about_to_show", self, "_on_popup_about_to_show_tooltip"):
		popup.connect("about_to_show", self, "_on_popup_about_to_show_tooltip", [menu_or_opt])

func _on_popup_about_to_show_tooltip(menu_or_opt) -> void:
	if not menu_or_opt or not is_instance_valid(menu_or_opt):
		return
	var tip: String = str(menu_or_opt.hint_tooltip)
	var popup = menu_or_opt.get_popup()
	if not popup:
		return
	popup.hint_tooltip = tip
	for i in range(popup.get_item_count()):
		popup.set_item_tooltip(i, tip)

func _on_preset_popup_about_to_show() -> void:
	_refresh_presets_dropdown()

func _refresh_presets_dropdown() -> void:
	var preset_sel = _get_preset_select()
	if not preset_sel:
		return

	var hud_cfg = PresetManager.load_hud_config(_selected_hud_id, true)
	var active_preset_id: String = str(hud_cfg.get("active_preset", PresetManager.PRESET_ID_DEFAULT))

	var file_presets: Array = PresetManager.list_presets(_selected_hud_id)
	var found_active: bool = false
	for p in file_presets:
		if str(p.get("id", "")) == active_preset_id:
			found_active = true
			break

	_dropdown_presets.clear()
	if active_preset_id == PresetManager.PRESET_ID_CUSTOM or not found_active:
		var last_name: String = str(hud_cfg.get("last_preset_name", "")).strip_edges()
		var custom_label: String = (tr("DVHUDHUE_PRESET_MODIFIED_FMT") % [last_name]) if not last_name.empty() else tr("DVHUDHUE_PRESET_CUSTOM_UNSAVED")
		_dropdown_presets.append({
			"id": PresetManager.PRESET_ID_CUSTOM,
			"name": custom_label,
			"builtin": true
		})
		active_preset_id = PresetManager.PRESET_ID_CUSTOM

	for p in file_presets:
		_dropdown_presets.append(p)

	preset_sel.clear()
	var select_idx: int = 0
	for i in range(_dropdown_presets.size()):
		var entry = _dropdown_presets[i]
		var pid = str(entry.get("id", ""))
		var label_text = str(entry.get("name", pid))
		if pid == PresetManager.PRESET_ID_DEFAULT:
			label_text = tr("DVHUDHUE_PRESET_DEFAULT")
		elif not entry.get("builtin", false):
			var fn = str(entry.get("filename", ""))
			var fn_base: String = fn.get_basename()
			var hud_prefix: String = PresetManager.get_preset_file_prefix(str(entry.get("target_hud", "")))
			var stripped_base: String = fn_base
			if not hud_prefix.empty() and fn_base.to_lower().begins_with(hud_prefix.to_lower() + "_"):
				stripped_base = fn_base.substr(hud_prefix.length() + 1)
			if not fn.empty() and label_text.to_lower() != fn_base.to_lower() and label_text.to_lower() != stripped_base.to_lower():
				label_text = label_text + " (" + fn + ")"
		preset_sel.add_item(label_text, i)
		if pid == active_preset_id:
			select_idx = i

	if _dropdown_presets.size() > 0:
		preset_sel.select(select_idx)

	var del_btn = _get_delete_btn()
	if del_btn:
		var can_delete: bool = (
			active_preset_id != PresetManager.PRESET_ID_DEFAULT
			and active_preset_id != PresetManager.PRESET_ID_CUSTOM
		)
		del_btn.disabled = not can_delete

func _on_preset_selected(index: int) -> void:
	if index < 0 or index >= _dropdown_presets.size():
		return
	var entry = _dropdown_presets[index]
	var pid = str(entry.get("id", ""))
	if pid == PresetManager.PRESET_ID_CUSTOM:
		return

	var hud_cfg = PresetManager.load_hud_config(_selected_hud_id, true)
	var cur_preset_id: String = str(hud_cfg.get("active_preset", PresetManager.PRESET_ID_DEFAULT))
	var is_unsaved_custom: bool = (
		cur_preset_id == PresetManager.PRESET_ID_CUSTOM
		or (cur_preset_id != PresetManager.PRESET_ID_DEFAULT and PresetManager.load_preset_file(cur_preset_id).empty())
	)
	if is_unsaved_custom:
		var target_label: String = tr("DVHUDHUE_PRESET_DEFAULT") if pid == PresetManager.PRESET_ID_DEFAULT else str(entry.get("name", pid))
		var msg: String = tr("DVHUDHUE_CONFIRM_DISCARD_CUSTOM") % [tr(_selected_hud_id), target_label]
		_show_confirm_dialog("discard_custom_load", msg, tr("DVHUDHUE_DISCARD_BTN"), {"entry": entry})
		return

	_apply_preset_entry(entry)

func _apply_preset_entry(entry: Dictionary) -> void:
	if entry.empty():
		return
	var pid = str(entry.get("id", ""))
	if pid == PresetManager.PRESET_ID_CUSTOM:
		return

	_has_pending_update = false
	_pending_disk_save = false
	_debounce_elapsed = 0.0
	PresetManager.apply_preset_to_hud(entry, _selected_hud_id)
	var p_label = tr("DVHUDHUE_PRESET_DEFAULT") if pid == PresetManager.PRESET_ID_DEFAULT else str(entry.get("name", pid))
	_show_status(tr("DVHUDHUE_STATUS_APPLIED_PRESET") + ": " + p_label, false)

func _ensure_save_dialog() -> ConfirmationDialog:
	if _save_dialog and is_instance_valid(_save_dialog):
		return _save_dialog

	_save_dialog = ConfirmationDialog.new()
	_save_dialog.name = "PresetSaveDialog"
	_save_dialog.popup_exclusive = true
	_save_dialog.rect_min_size = Vector2(440, 140)

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_constant_override("separation", 8)

	var prompt_lbl := Label.new()
	prompt_lbl.text = tr("DVHUDHUE_SAVE_NAME_LABEL")
	vbox.add_child(prompt_lbl)

	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_constant_override("separation", 6)

	_save_dialog_input = LineEdit.new()
	_save_dialog_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_save_dialog_input.placeholder_text = tr("DVHUDHUE_SAVE_PRESET_NAME")
	_save_dialog_input.hint_tooltip = tr("DVHUDHUE_SAVE_NAME_TOOLTIP")
	_save_dialog_input.connect("text_entered", self, "_on_save_dialog_text_entered")
	row.add_child(_save_dialog_input)

	var ext_lbl := Label.new()
	ext_lbl.text = ".cfg"
	row.add_child(ext_lbl)

	vbox.add_child(row)
	_save_dialog.add_child(vbox)
	_save_dialog.connect("confirmed", self, "_on_save_confirm_pressed")
	add_child(_save_dialog)
	return _save_dialog

func _open_save_dialog(prefill_name: String = "") -> void:
	var dlg: ConfirmationDialog = _ensure_save_dialog()
	var ok_btn = dlg.get_ok()
	if ok_btn:
		ok_btn.text = tr("DVHUDHUE_SAVE_CONFIRM_BTN")
	var cancel_btn = dlg.get_cancel()
	if cancel_btn:
		cancel_btn.text = tr("DVHUDHUE_SAVE_CANCEL_BTN")

	if _save_dialog_input:
		_save_dialog_input.text = prefill_name
	dlg.popup_centered()
	if _save_dialog_input:
		_save_dialog_input.call_deferred("grab_focus")
		_save_dialog_input.call_deferred("select_all")

func _on_save_dialog_text_entered(_text: String) -> void:
	if _save_dialog and is_instance_valid(_save_dialog) and _save_dialog.visible:
		_save_dialog.hide()
	_on_save_confirm_pressed()

func _on_save_toggle_pressed() -> void:
	var hud_cfg = PresetManager.load_hud_config(_selected_hud_id, true)
	var active_id = str(hud_cfg.get("active_preset", ""))
	var prefill: String = ""
	if active_id != PresetManager.PRESET_ID_DEFAULT and active_id != PresetManager.PRESET_ID_CUSTOM:
		var active_preset_data: Dictionary = PresetManager.load_preset_file(active_id)
		prefill = str(active_preset_data.get("name", active_id.get_basename()))
	else:
		prefill = str(hud_cfg.get("last_preset_name", ""))
	_open_save_dialog(prefill)

func _on_save_name_entered(_text: String) -> void:
	_on_save_confirm_pressed()

func _ensure_confirm_dialog() -> ConfirmationDialog:
	if _confirm_dialog and is_instance_valid(_confirm_dialog):
		return _confirm_dialog

	_confirm_dialog = ConfirmationDialog.new()
	_confirm_dialog.name = "PresetConfirmDialog"
	_confirm_dialog.popup_exclusive = true
	_confirm_dialog.dialog_autowrap = true
	_confirm_dialog.rect_min_size = Vector2(420, 150)
	_confirm_dialog.connect("confirmed", self, "_on_confirm_dialog_confirmed")
	_confirm_dialog.connect("popup_hide", self, "_on_confirm_dialog_closed")
	add_child(_confirm_dialog)
	return _confirm_dialog

func _show_confirm_dialog(action: String, message: String, ok_text: String, payload: Dictionary = {}) -> void:
	var dlg: ConfirmationDialog = _ensure_confirm_dialog()
	_pending_confirm_action = action
	_pending_confirm_payload = payload

	dlg.dialog_text = message
	var ok_btn = dlg.get_ok()
	if ok_btn:
		ok_btn.text = ok_text
	var cancel_btn = dlg.get_cancel()
	if cancel_btn:
		cancel_btn.text = tr("DVHUDHUE_SAVE_CANCEL_BTN")

	dlg.popup_centered()
	if cancel_btn:
		cancel_btn.call_deferred("grab_focus")

func _on_confirm_dialog_confirmed() -> void:
	var action: String = _pending_confirm_action
	var payload: Dictionary = _pending_confirm_payload.duplicate()
	_pending_confirm_action = ""
	_pending_confirm_payload = {}

	if action == "overwrite_save":
		_perform_save_preset(str(payload.get("raw_name", "")))
	elif action == "delete_preset":
		_perform_delete_preset(str(payload.get("preset_id", "")), str(payload.get("preset_name", "")))
	elif action == "copy_overwrite":
		_on_copy_overwrite_confirmed(payload)
	elif action == "discard_custom_load":
		var entry = payload.get("entry", {})
		if entry is Dictionary:
			_apply_preset_entry(entry)

func _on_confirm_dialog_closed() -> void:
	call_deferred("_handle_confirm_dialog_cancelled")

func _handle_confirm_dialog_cancelled() -> void:
	if _pending_confirm_action.empty():
		return

	var cancelled_action: String = _pending_confirm_action
	var cancelled_payload: Dictionary = _pending_confirm_payload.duplicate()
	_pending_confirm_action = ""
	_pending_confirm_payload = {}

	if cancelled_action == "overwrite_save":
		_open_save_dialog(str(cancelled_payload.get("raw_name", "")))
	elif cancelled_action == "delete_preset":
		var del_btn = _get_delete_btn()
		if del_btn and not del_btn.disabled:
			del_btn.grab_focus()
	elif cancelled_action == "discard_custom_load":
		_refresh_presets_dropdown()
		var preset_sel = _get_preset_select()
		if preset_sel:
			preset_sel.grab_focus()

func _on_copy_overwrite_confirmed(_payload: Dictionary) -> void:
	pass

func _on_save_confirm_pressed() -> void:
	var name_inp = _save_dialog_input if (_save_dialog_input and is_instance_valid(_save_dialog_input)) else _get_name_input()
	var raw_name: String = name_inp.text.strip_edges() if name_inp else ""
	if raw_name.empty():
		raw_name = tr(_selected_hud_id).strip_edges() + " Custom"

	var existing: Dictionary = PresetManager.find_existing_preset(raw_name, _selected_hud_id)
	if not existing.empty():
		var msg: String = tr("DVHUDHUE_CONFIRM_OVERWRITE_TEXT") % [raw_name]
		_show_confirm_dialog("overwrite_save", msg, tr("DVHUDHUE_OVERWRITE_BTN"), {"raw_name": raw_name})
		return

	_perform_save_preset(raw_name)

func _perform_save_preset(raw_name: String) -> void:
	var hud_cfg: Dictionary = PresetManager.load_hud_config(_selected_hud_id, true)
	var hud_opts: Dictionary = hud_cfg.get("hud", PresetManager.DEFAULT_OPTIONS).duplicate()
	var oms_opts: Dictionary = hud_cfg.get("oms", PresetManager.DEFAULT_OPTIONS).duplicate()
	if _get_hud_part_name() == "hud":
		hud_opts = _preview_options.duplicate()
	elif _get_hud_part_name() == "oms":
		oms_opts = _preview_options.duplicate()
	var auto_match: bool = bool(hud_cfg.get("auto_match_oms", false))
	var hud_flags: Dictionary = {}
	for k in PresetManager.HUD_FLAG_KEYS:
		hud_flags[k] = PresetManager.normalize_hud_color_role(hud_cfg.get(k, ""), k)

	var saved = PresetManager.save_preset(raw_name, _selected_hud_id, auto_match, hud_opts, oms_opts, hud_flags)
	if saved.empty():
		_show_status(tr("DVHUDHUE_STATUS_SAVE_FAILED"), true)
		return

	var saved_id = str(saved.get("id", PresetManager.PRESET_ID_CUSTOM))
	PresetManager.save_hud_config(_selected_hud_id, hud_opts, oms_opts, auto_match, saved_id, hud_flags)

	var save_row = _get_save_row()
	if save_row:
		save_row.visible = false
	if _save_dialog_input and is_instance_valid(_save_dialog_input):
		_save_dialog_input.text = ""

	var tree = get_tree()
	if tree:
		tree.call_group("dvhudhue_visualizers", "_refresh_presets_dropdown")
		tree.call_group("dvhudhue_visualizers", "_refresh_hud_selectors")

	_update_focus_neighbors()
	var save_toggle = _get_save_toggle_btn()
	if save_toggle:
		save_toggle.grab_focus()

	_show_status(tr("DVHUDHUE_STATUS_SAVED") + ": " + str(saved.get("filename", saved_id)), false)

func _on_save_cancel_pressed() -> void:
	var save_row = _get_save_row()
	if save_row:
		save_row.visible = false
	_update_focus_neighbors()
	var save_toggle = _get_save_toggle_btn()
	if save_toggle:
		save_toggle.grab_focus()

func _on_delete_preset_pressed() -> void:
	var hud_cfg = PresetManager.load_hud_config(_selected_hud_id)
	var active_id = str(hud_cfg.get("active_preset", ""))
	if active_id.empty() or active_id == PresetManager.PRESET_ID_DEFAULT or active_id == PresetManager.PRESET_ID_CUSTOM:
		return

	var active_preset_data: Dictionary = PresetManager.load_preset_file(active_id)
	var preset_name: String = str(active_preset_data.get("name", active_id.get_basename()))
	var msg: String = tr("DVHUDHUE_CONFIRM_DELETE_TEXT") % [preset_name, tr(_selected_hud_id)]
	_show_confirm_dialog(
		"delete_preset",
		msg,
		tr("DVHUDHUE_DELETE_PRESET"),
		{"preset_id": active_id, "preset_name": preset_name}
	)

func _perform_delete_preset(active_id: String, preset_name: String = "") -> void:
	var hud_cfg = PresetManager.load_hud_config(_selected_hud_id)
	if PresetManager.delete_preset(active_id):
		var next_preset_id = PresetManager.PRESET_ID_CUSTOM
		var hud_flags: Dictionary = {}
		var has_flags: bool = bool(hud_cfg["auto_match_oms"])
		for k in PresetManager.HUD_FLAG_KEYS:
			var norm_val: String = PresetManager.normalize_hud_color_role(hud_cfg.get(k, ""), k)
			hud_flags[k] = norm_val
			if not norm_val.empty():
				has_flags = true
		if not has_flags and PresetManager.extract_diff(hud_cfg["hud"]).empty() and PresetManager.extract_diff(hud_cfg["oms"]).empty():
			next_preset_id = PresetManager.PRESET_ID_DEFAULT
		PresetManager.save_hud_config(
			_selected_hud_id,
			hud_cfg["hud"],
			hud_cfg["oms"],
			hud_cfg["auto_match_oms"],
			next_preset_id,
			hud_flags,
			""
		)
		var tree = get_tree()
		if tree:
			tree.call_group("dvhudhue_visualizers", "_refresh_presets_dropdown")
		var label_name: String = preset_name if not preset_name.empty() else active_id
		_show_status(tr("DVHUDHUE_STATUS_DELETED") + ": " + label_name, false)

func _on_open_folder_pressed() -> void:
	PresetManager.open_presets_folder()
	_show_status(tr("DVHUDHUE_STATUS_OPENED_FOLDER"), false)

func _show_status(msg: String, is_error: bool = false) -> void:
	var lbl = _get_status_label()
	if not lbl:
		return
	lbl.text = msg
	if is_error:
		lbl.modulate = Color(1.0, 0.45, 0.45, 1.0)
	else:
		lbl.modulate = Color(0.45, 1.0, 0.55, 1.0)
	_status_elapsed = 0.0
	_status_active = true
	set_process(true)

func _select_active_hud(new_hud_id: String) -> void:
	if new_hud_id.empty():
		return
	PresetManager.set_last_selected_hud(new_hud_id)
	var tree = get_tree()
	if tree:
		tree.call_group("dvhudhue_visualizers", "_on_external_config_synced", new_hud_id)
		tree.call_group("dv_hud_recolorable", "_queue_recolor")

func _on_external_config_synced(synced_hud_id: String) -> void:
	_has_pending_update = false
	_pending_disk_save = false
	_debounce_elapsed = 0.0
	var hud_changed: bool = (_selected_hud_id != synced_hud_id)
	_selected_hud_id = synced_hud_id
	_refresh_hud_selectors()
	_refresh_presets_dropdown()
	_update_info_label()
	_on_hud_switched(hud_changed)
	if _is_active_tab() and _preview_ready:
		_fetch_and_apply_preview()

func get_focusable(direction: int = 0):
	_update_focus_neighbors()
	if direction < 0:
		var b = _get_bottom_focus_control()
		if b:
			return b
	return _get_focus_control()

func get_label(direction: int = 0):
	return get_focusable(direction)

func get_reset(direction: int = 0):
	return get_focusable(direction)

func _update_focus_neighbors() -> void:
	var rows: Array = _get_toolbar_rows()
	if _channel_settings and _channel_settings.has_method("get_focus_rows"):
		for cr in _channel_settings.get_focus_rows():
			rows.append(cr)
	var active_rows: Array = []
	for r in rows:
		var valid_controls: Array = []
		for ctrl in r:
			if ctrl and is_instance_valid(ctrl) and ctrl.is_visible_in_tree():
				if not ("disabled" in ctrl and ctrl.disabled):
					ctrl.focus_mode = Control.FOCUS_ALL
					valid_controls.append(ctrl)
		if not valid_controls.empty():
			active_rows.append(valid_controls)

	if active_rows.empty():
		var fallback = _get_focus_control()
		if fallback and is_instance_valid(fallback):
			fallback.focus_mode = Control.FOCUS_ALL
			active_rows.append([fallback])
		else:
			return

	for r_idx in range(active_rows.size()):
		var row_ctrls: Array = active_rows[r_idx]
		for c_idx in range(row_ctrls.size()):
			var ctrl: Control = row_ctrls[c_idx]
			if c_idx == 0:
				ctrl.focus_neighbour_left = ctrl.get_path()
			else:
				ctrl.focus_neighbour_left = ctrl.get_path_to(row_ctrls[c_idx - 1])

			if c_idx == row_ctrls.size() - 1:
				ctrl.focus_neighbour_right = ctrl.get_path()
			else:
				ctrl.focus_neighbour_right = ctrl.get_path_to(row_ctrls[c_idx + 1])

			if r_idx > 0:
				var prev_row: Array = active_rows[r_idx - 1]
				var up_target: Control = prev_row[min(c_idx, prev_row.size() - 1)]
				ctrl.focus_neighbour_top = ctrl.get_path_to(up_target)
			else:
				ctrl.focus_neighbour_top = NodePath()

			if r_idx < active_rows.size() - 1:
				var next_row: Array = active_rows[r_idx + 1]
				var down_target: Control = next_row[min(c_idx, next_row.size() - 1)]
				ctrl.focus_neighbour_bottom = ctrl.get_path_to(down_target)
			else:
				ctrl.focus_neighbour_bottom = NodePath()

	if not display_container or not is_instance_valid(display_container):
		var p = get_parent()
		while p:
			if p.name == "DISPLAY" or p.name == "DISPLAYCONTAINER":
				display_container = p
				break
			p = p.get_parent()

	if display_container and is_instance_valid(display_container):
		var parent = display_container.get_parent()
		if parent:
			var idx = display_container.get_position_in_parent()
			var top_row: Array = active_rows[0]
			var bottom_row: Array = active_rows[active_rows.size() - 1]

			for i in range(idx - 1, -1, -1):
				var prev_item = parent.get_child(i)
				if prev_item and prev_item.has_method("get_focusable"):
					var prev_focus = prev_item.get_focusable(-1)
					if not prev_focus and prev_item.has_method("get_label"):
						prev_focus = prev_item.get_label(-1)
					if prev_focus and is_instance_valid(prev_focus):
						for ctrl in top_row:
							ctrl.focus_neighbour_top = ctrl.get_path_to(prev_focus)
						top_row[0].focus_previous = top_row[0].get_path_to(prev_focus)
						break

			for i in range(idx + 1, parent.get_child_count()):
				var next_item = parent.get_child(i)
				if next_item and next_item.has_method("get_focusable"):
					var next_focus = next_item.get_focusable(1)
					if not next_focus and next_item.has_method("get_label"):
						next_focus = next_item.get_label(1)
					if next_focus and is_instance_valid(next_focus):
						for ctrl in bottom_row:
							ctrl.focus_neighbour_bottom = ctrl.get_path_to(next_focus)
						bottom_row[0].focus_next = bottom_row[0].get_path_to(next_focus)
						var bottom_primary = _get_bottom_focus_control()
						if not bottom_primary or not is_instance_valid(bottom_primary):
							bottom_primary = bottom_row[0]
						if next_focus.focus_neighbour_top != bottom_primary.get_path():
							next_focus.focus_neighbour_top = next_focus.get_path_to(bottom_primary)
						if next_item.has_method("get_label"):
							var next_label = next_item.get_label(1)
							if next_label and is_instance_valid(next_label):
								next_label.focus_neighbour_top = next_label.get_path_to(bottom_primary)
						break

func _on_preview_focus_changed(control: Control) -> void:
	if control and is_instance_valid(control):
		control.focus_mode = Control.FOCUS_NONE
		control.release_focus()
	call_deferred("_refocus_select")

func _refocus_select() -> void:
	var opt_btn = _get_focus_control()
	if opt_btn and is_instance_valid(opt_btn):
		opt_btn.grab_focus()
		yield(get_tree(), "idle_frame")
		if is_instance_valid(opt_btn) and not opt_btn.has_focus():
			var cur = get_focus_owner()
			var vp = _get_viewport()
			if cur == null or (vp and is_instance_valid(vp) and vp.is_a_parent_of(cur)):
				opt_btn.grab_focus()

func _get_section_tab_context() -> Array:
	var n: Node = get_parent()
	var tab_node: Node = null
	while n:
		if n is TabContainer:
			return [n, tab_node]
		tab_node = n
		n = n.get_parent()
	return [null, null]

func _is_inactive_tab_control(ctrl) -> bool:
	if not ctrl or not is_instance_valid(ctrl):
		return false
	var ctx: Array = _get_section_tab_context()
	var tab_container = ctx[0]
	var own_tab = ctx[1]
	if tab_container and own_tab and tab_container.is_a_parent_of(ctrl) and ctrl != tab_container:
		if not own_tab.is_a_parent_of(ctrl):
			return true
	return false

func _on_root_focus_changed(control) -> void:
	if not _is_active_tab():
		return
	if _is_inactive_tab_control(control) or (control and is_instance_valid(control) and not control.is_visible_in_tree()):
		call_deferred("_ensure_initial_focus")

func _ensure_initial_focus_delayed() -> void:
	yield(get_tree().create_timer(0.15), "timeout")
	if not is_inside_tree() or not _is_active_tab():
		return
	var owner = get_focus_owner()
	if not owner or not is_instance_valid(owner) or not owner.is_visible_in_tree() or _is_inactive_tab_control(owner):
		_ensure_initial_focus()

func _ensure_initial_focus() -> void:
	if not _is_active_tab():
		return
	var focus_ctrl = _get_focus_control()
	if not (focus_ctrl and is_instance_valid(focus_ctrl)):
		return
	var owner = get_focus_owner()
	if owner and is_instance_valid(owner) and owner.is_visible_in_tree():
		if not _is_inactive_tab_control(owner):
			var n: Node = get_parent()
			while n:
				if n is Popup:
					if n.is_a_parent_of(owner):
						return
					break
				n = n.get_parent()
	focus_ctrl.grab_focus()

static func _disable_focus_recursive(node: Node) -> void:
	if not node or not is_instance_valid(node):
		return
	if node is Control:
		node.focus_mode = Control.FOCUS_NONE
	if "focusable" in node:
		node.focusable = false
	if "focusTarget" in node:
		node.focusTarget = null
	if "focusWhenHaveTarget" in node:
		node.focusWhenHaveTarget = false
	for i in range(node.get_child_count()):
		_disable_focus_recursive(node.get_child(i))

func _resolve_initial_hud_id() -> String:
	if CurrentGame and not _set_player_ship and is_instance_valid(CurrentGame.playerShip):
		var ps = CurrentGame.playerShip
		if ps != ship and ps.has_method("getConfig"):
			var live_hud: String = str(ps.getConfig("hud.type"))
			if _available_hud_ids.has(live_hud):
				return live_hud
	var saved_hud: String = PresetManager.get_last_selected_hud()
	if _available_hud_ids.has(saved_hud):
		return saved_hud
	if not _available_hud_ids.empty():
		return str(_available_hud_ids[0])
	return PresetManager.DEFAULT_HUD_ID

func _ready() -> void:
	add_to_group("dvhudhue_visualizers")
	_discover_available_huds()
	_selected_hud_id = _resolve_initial_hud_id()

	connect("visibility_changed", self, "_on_visibility_changed")
	var root_vp = get_viewport()
	if root_vp and not root_vp.is_connected("gui_focus_changed", self, "_on_root_focus_changed"):
		root_vp.connect("gui_focus_changed", self, "_on_root_focus_changed")
	var vp = _get_viewport()
	if vp and not vp.is_connected("gui_focus_changed", self, "_on_preview_focus_changed"):
		vp.connect("gui_focus_changed", self, "_on_preview_focus_changed")

	_channel_settings = get_node_or_null("Layout/ControlsPanel/MarginContainer/VBoxContainer/ChannelSettings")
	if _channel_settings:
		_channel_settings.connect("option_changed", self, "_on_custom_option_changed")
		_channel_settings.connect("option_committed", self, "_on_custom_option_committed")
		_channel_settings.connect("drag_started", self, "_on_custom_drag_started")
		_channel_settings.connect("drag_ended", self, "_on_custom_drag_ended")
		_channel_settings.set_options(_preview_options)

	_setup_selector()
	_setup_shared_toolbar()
	_subscribe_config()
	call_deferred("_update_focus_neighbors")
	call_deferred("_ensure_initial_focus")
	call_deferred("_ensure_initial_focus_delayed")
	if _is_active_tab():
		_init_preview_ship()
	else:
		set_process(false)

func _is_active_tab() -> bool:
	if not is_inside_tree() or not is_visible_in_tree():
		return false
	var ctx: Array = _get_section_tab_context()
	if ctx[0] and ctx[1] and ctx[0].get_current_tab_control() != ctx[1]:
		return false
	return true

func _process(delta: float) -> void:
	if _status_active:
		_status_elapsed += delta
		if _status_elapsed >= STATUS_DURATION_SEC:
			_status_elapsed = 0.0
			_status_active = false
			var lbl = _get_status_label()
			if lbl:
				lbl.text = ""

	if not _preview_ready and _check_preview_ready():
		_preview_ready = true
		_fetch_and_apply_preview()

	if _is_dragging:
		if not Input.is_mouse_button_pressed(BUTTON_LEFT):
			_on_custom_drag_ended(_active_drag_slider)
		else:
			_position_palette_tooltip()
	elif _has_pending_update and _is_active_tab():
		if _is_keyboard_slider_held():
			_debounce_elapsed = 0.0
			_position_palette_tooltip()
		else:
			_debounce_elapsed += delta
			if _debounce_elapsed >= DEBOUNCE_SEC:
				_debounce_elapsed = 0.0
				_has_pending_update = false
				_update_preview_colors()
				_flush_pending_disk_save()
				if not _is_dragging:
					_hide_palette_tooltip()
					_active_drag_slider = null

	if _preview_ready and not _is_dragging and not _has_pending_update and not _pending_disk_save and not _status_active:
		set_process(false)

func _is_keyboard_slider_held() -> bool:
	if not _active_drag_slider or not is_instance_valid(_active_drag_slider):
		return false
	if not _active_drag_slider.has_focus():
		return false
	return Input.is_action_pressed("ui_left") or Input.is_action_pressed("ui_right") or Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_RIGHT)

func _get_hud() -> Node:
	if ship and is_instance_valid(ship):
		if "layerHud" in ship and ship.layerHud:
			return ship.layerHud
		return ship.get_node_or_null("Hud")
	return null

func _subscribe_config() -> void:
	if not ConfigDriver or _subscribed:
		return

	ConfigDriver.__subscribe_to_setting_change("_on_debug_props_changed", self, "DVHudHueMod", "DVHUDHUE_DEBUG", "debug_dynamic_properties")

	_subscribed = true
	_fetch_preview_options()

func _on_debug_props_changed(val, _a1 = null, _a2 = null, _a3 = null) -> void:
	debug_dynamic_properties = bool(val)
	_update_preview_colors()

func _find_settings_vbox() -> Node:
	var n: Node = get_parent()
	while n:
		if n is VBoxContainer and n.get_parent() is ScrollContainer:
			return n
		n = n.get_parent()
	return null

func _setup_palette_tooltip() -> void:
	if _tooltip_layer or not is_inside_tree():
		return
	_tooltip_layer = CanvasLayer.new()
	_tooltip_layer.layer = 125
	get_tree().root.add_child(_tooltip_layer)
	_palette_tooltip = PaletteTooltipScript.new()
	_palette_tooltip.visible = false
	_tooltip_layer.add_child(_palette_tooltip)

func _show_palette_tooltip() -> void:
	if not _palette_tooltip:
		_setup_palette_tooltip()
	if not _palette_tooltip:
		return
	var base_palette: Dictionary = PresetManager.get_significant_palette(_selected_hud_id)
	_palette_tooltip.setup_base_palette(base_palette)
	_palette_tooltip.visible = true
	_update_palette_tooltip_colors()
	_position_palette_tooltip()

func _hide_palette_tooltip() -> void:
	if _palette_tooltip and is_instance_valid(_palette_tooltip):
		_palette_tooltip.visible = false

func _position_palette_tooltip() -> void:
	if not _palette_tooltip or not _palette_tooltip.visible:
		return
	if not _active_drag_slider or not is_instance_valid(_active_drag_slider):
		return
	var slider_pos: Vector2 = _active_drag_slider.get_global_position()
	var slider_size: Vector2 = _active_drag_slider.rect_size
	var mouse_pos: Vector2 = get_viewport().get_mouse_position()
	var vp_rect: Rect2 = get_viewport_rect()
	var tt_size: Vector2 = _palette_tooltip.get_combined_minimum_size()
	if tt_size.x < 50.0 or tt_size.y < 20.0:
		tt_size = Vector2(240.0, 36.0)

	var anchor_x: float = mouse_pos.x
	if not _is_dragging and (_active_drag_slider is Range):
		var span: float = max(0.001, _active_drag_slider.max_value - _active_drag_slider.min_value)
		var ratio: float = clamp((_active_drag_slider.value - _active_drag_slider.min_value) / span, 0.0, 1.0)
		anchor_x = slider_pos.x + ratio * slider_size.x

	var target_x: float = clamp(anchor_x - tt_size.x * 0.5, 10.0, max(10.0, vp_rect.size.x - tt_size.x - 10.0))
	var target_y: float = slider_pos.y - tt_size.y - 8.0
	if target_y < 10.0:
		target_y = slider_pos.y + slider_size.y + 8.0
	_palette_tooltip.rect_position = Vector2(target_x, target_y)
	_palette_tooltip.rect_size = tt_size

func _update_palette_tooltip_colors() -> void:
	if not _palette_tooltip or not _palette_tooltip.visible:
		return
	var base_palette: Dictionary = PresetManager.get_significant_palette(_selected_hud_id)
	var effective_shift: Dictionary = ColorUtils.get_shift_data(_get_effective_preview_options())
	var recolored_palette: Dictionary = {}
	for role in base_palette.keys():
		var base_c: Color = base_palette[role]
		recolored_palette[role] = _recolor_palette_sample(base_c, role, effective_shift)
	_palette_tooltip.update_recolored_colors(recolored_palette)
	_update_palette_tooltip_channel(ColorUtils.get_shift_data(_preview_options))

func _update_palette_tooltip_channel(shift_data: Dictionary) -> void:
	if not _palette_tooltip or not _channel_settings:
		return
	var ch_info: Dictionary = {}
	if _active_drag_slider and _active_drag_slider == _channel_settings.slider_overlap:
		ch_info = {"id": "overlap", "label": "DVHUDHUE_OVERLAP_NAME"}
	else:
		ch_info = _channel_settings.get_active_channel_info()
	var ch_id: String = str(ch_info.get("id", ""))
	var recolored_ref = null
	if PaletteTooltipScript.CHANNEL_REF_COLORS.has(ch_id):
		var ref_c: Color = PaletteTooltipScript.CHANNEL_REF_COLORS[ch_id]
		recolored_ref = _recolor_palette_sample(ref_c, ch_id, shift_data)
	_palette_tooltip.update_active_channel(ch_info, recolored_ref)

func _recolor_palette_sample(base_color: Color, _role: String, shift_data: Dictionary) -> Color:
	return ColorUtils.recolor_color(base_color, shift_data)

func _fetch_and_apply_preview() -> void:
	_fetch_preview_options()
	_update_preview_colors()
	if _channel_settings:
		_channel_settings.set_options(_preview_options)

func _on_custom_option_changed(key: String, val, is_dragging: bool, slider = null) -> void:
	_preview_options[key] = val
	if is_dragging:
		_update_palette_tooltip_colors()
	elif slider and (slider is Slider):
		_active_drag_slider = slider
		if not (_palette_tooltip and _palette_tooltip.visible):
			_show_palette_tooltip()
		else:
			_update_palette_tooltip_colors()
			_position_palette_tooltip()
		_has_pending_update = true
		_pending_disk_save = true
		_debounce_elapsed = 0.0
		set_process(true)
	else:
		_update_preview_colors()
		_pending_disk_save = true
		_flush_pending_disk_save()

func _on_custom_drag_started(slider) -> void:
	_is_dragging = true
	_active_drag_slider = slider
	set_process(true)
	_show_palette_tooltip()

func _on_custom_drag_ended(_slider = null) -> void:
	_is_dragging = false
	_active_drag_slider = null
	_hide_palette_tooltip()
	_update_preview_colors()

func _on_custom_option_committed(_key: String, _val) -> void:
	_pending_disk_save = true
	_flush_pending_disk_save()
	if not _is_dragging:
		_hide_palette_tooltip()
		_active_drag_slider = null

func _flush_pending_disk_save() -> void:
	if not _pending_disk_save:
		return
	_pending_disk_save = false
	_debounce_elapsed = 0.0

	var prev_cfg: Dictionary = PresetManager.load_hud_config(_selected_hud_id)
	var prev_preset: String = str(prev_cfg.get("active_preset", PresetManager.PRESET_ID_DEFAULT))
	var prev_custom: bool = PresetManager.is_hud_customized(_selected_hud_id)

	PresetManager.save_hud_part(
		_selected_hud_id,
		_get_hud_part_name(),
		_preview_options,
		_get_auto_match_override()
	)

	var new_cfg: Dictionary = PresetManager.load_hud_config(_selected_hud_id)
	var new_preset: String = str(new_cfg.get("active_preset", PresetManager.PRESET_ID_DEFAULT))
	var new_custom: bool = PresetManager.is_hud_customized(_selected_hud_id)

	var tree = get_tree()
	if tree and is_inside_tree():
		if prev_preset != new_preset:
			tree.call_group("dvhudhue_visualizers", "_refresh_presets_dropdown")
		if prev_custom != new_custom:
			tree.call_group("dvhudhue_visualizers", "_refresh_hud_selectors")
		tree.call_group("dv_hud_recolorable", "_queue_recolor")

func _fetch_preview_options() -> void:
	if ConfigDriver:
		debug_dynamic_properties = bool(ConfigDriver.__get_value("DVHudHueMod", "DVHUDHUE_DEBUG", "debug_dynamic_properties"))
	var hud_cfg: Dictionary = PresetManager.load_hud_config(_selected_hud_id, true)
	var part: String = _get_hud_part_name()
	var opts: Dictionary = hud_cfg.get(part, DEFAULT_OPTIONS)
	for k in DEFAULT_OPTIONS.keys():
		_preview_options[k] = opts.get(k, DEFAULT_OPTIONS[k])

func _update_preview_colors() -> void:
	var hud = _get_hud()
	if not hud or not is_instance_valid(hud):
		return

	var effective_opts: Dictionary = _get_effective_preview_options()
	var current_hash: int = _compute_preview_hash(effective_opts)
	if current_hash != _last_options_hash or _cached_shift_data.empty():
		_cached_shift_data = _decorate_preview_shift_data(ColorUtils.get_shift_data(effective_opts), current_hash)
		_last_options_hash = current_hash

	_apply_preview_recolor(hud, _cached_shift_data)

func _init_preview_ship() -> void:
	if _initializing or (ship and is_instance_valid(ship)):
		return
	_initializing = true
	_preview_ready = false
	set_process(true)

	ship = Shipyard.createShipByName("TRTL", "dealer")
	if not ship:
		_initializing = false
		return

	ship.playerControlled = false
	ship.linear_velocity = Vector2(0, 0)
	ship.preheat = false
	ship.setReactorState(true)
	ship.resetJuryRig()
	ship.rotation = PI / 2 + 0.01
	ship.frozen = true
	ship.autopilotComfort = false
	ship.autopilotComfortEnabled = false

	_customize_preview_ship_pre(ship)

	yield(get_tree(), "physics_frame")
	if not is_instance_valid(ship):
		_initializing = false
		return

	if CurrentGame:
		if "fallbackPlayerShip" in CurrentGame:
			CurrentGame.fallbackPlayerShip = ship
		if not is_instance_valid(CurrentGame.playerShip):
			CurrentGame.playerShip = ship
			_set_player_ship = true

	var viewport = _get_viewport()
	if viewport and not ship.is_inside_tree():
		viewport.add_child(ship)

	yield(get_tree(), "physics_frame")
	if not is_instance_valid(ship):
		_initializing = false
		return

	ship.setDummy(true)

	var hud = _get_hud()
	if hud:
		_customize_preview_ship_post(ship, hud)

	_disable_focus_recursive(ship)
	_preview_ship_hud_id = _selected_hud_id
	_initializing = false

func _cleanup_preview_ship() -> void:
	_preview_ship_hud_id = ""
	if CurrentGame:
		if "fallbackPlayerShip" in CurrentGame and CurrentGame.fallbackPlayerShip == ship:
			CurrentGame.fallbackPlayerShip = null
		if _set_player_ship or (CurrentGame.playerShip == ship) or not is_instance_valid(CurrentGame.playerShip):
			CurrentGame.playerShip = null
			_set_player_ship = false
	if ship and is_instance_valid(ship):
		ship.queue_free()
		ship = null

func _reload_preview_ship() -> void:
	_preview_ready = false
	_initializing = false
	_cleanup_preview_ship()
	yield(get_tree(), "physics_frame")
	_init_preview_ship()

func _on_visibility_changed() -> void:
	var viewport = _get_viewport()
	if _is_active_tab():
		call_deferred("_ensure_initial_focus")
		_refresh_hud_selectors()
		_refresh_presets_dropdown()
		_update_info_label()
		_update_focus_neighbors()
		if viewport:
			viewport.render_target_update_mode = Viewport.UPDATE_WHEN_VISIBLE
		if not ship or not is_instance_valid(ship) or _should_reload_preview_ship():
			_reload_preview_ship()
		else:
			if CurrentGame:
				if "fallbackPlayerShip" in CurrentGame:
					CurrentGame.fallbackPlayerShip = ship
				if not is_instance_valid(CurrentGame.playerShip):
					CurrentGame.playerShip = ship
					_set_player_ship = true
			if not _preview_ready:
				set_process(true)
			else:
				_fetch_and_apply_preview()
	else:
		if _is_dragging:
			_on_custom_drag_ended(_active_drag_slider)
		_hide_palette_tooltip()
		_flush_pending_disk_save()
		set_process(false)
		if viewport:
			viewport.render_target_update_mode = Viewport.UPDATE_DISABLED
		if CurrentGame:
			if "fallbackPlayerShip" in CurrentGame and CurrentGame.fallbackPlayerShip == ship:
				CurrentGame.fallbackPlayerShip = null
			if _set_player_ship or (CurrentGame.playerShip == ship) or not is_instance_valid(CurrentGame.playerShip):
				CurrentGame.playerShip = null
				_set_player_ship = false

func _exit_tree() -> void:
	var root_vp = get_viewport()
	if root_vp and root_vp.is_connected("gui_focus_changed", self, "_on_root_focus_changed"):
		root_vp.disconnect("gui_focus_changed", self, "_on_root_focus_changed")
	if _is_dragging:
		_on_custom_drag_ended(_active_drag_slider)
	_hide_palette_tooltip()
	_flush_pending_disk_save()
	if _tooltip_layer and is_instance_valid(_tooltip_layer):
		_tooltip_layer.queue_free()
		_tooltip_layer = null
		_palette_tooltip = null
	_initializing = false
	_preview_ready = false
	_has_pending_update = false
	_status_active = false
	_debounce_elapsed = 0.0
	_status_elapsed = 0.0
	set_process(false)
	_cleanup_preview_ship()
