extends "res://DVHudHueMod/visualizer/BaseVisualizer.gd"

var _selected_tab_idx: int = 0
var _auto_match_oms: bool = false
var _updating_ui_state: bool = false

func _get_config_section() -> String:
	return "DVHUDHUE_OMS_OPTIONS"

func _get_hud_part_name() -> String:
	return "oms"

func _get_auto_match_override():
	return _auto_match_oms

func _get_tab_select():
	var vbox = _get_toolbar_vbox()
	if not vbox:
		return null
	return vbox.get_node_or_null("MainRow/TabSelect")

func _get_auto_match_check():
	var vbox = _get_toolbar_vbox()
	if not vbox:
		return null
	return vbox.get_node_or_null("MainRow/AutoMatchCheck")

func _get_sim_hud_select():
	var vbox = _get_toolbar_vbox()
	if not vbox:
		return null
	return vbox.get_node_or_null("MainRow/SimHudSelect")

func _get_focus_control():
	return _get_sim_hud_select()

func _get_bottom_focus_control():
	var save_row = _get_save_row()
	if save_row and save_row.visible:
		var inp = _get_name_input()
		if inp:
			return inp
	var ps = _get_preset_select()
	if ps:
		return ps
	return _get_sim_hud_select()

func _get_toolbar_rows() -> Array:
	return [
		[
			_get_sim_hud_select(),
			_get_tab_select(),
			_get_auto_match_check()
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

func _setup_selector() -> void:
	var opt_btn = _get_tab_select()
	if opt_btn:
		opt_btn.focus_mode = Control.FOCUS_ALL
		opt_btn.hint_tooltip = tr("DVHUDHUE_TAB_SELECT_TOOLTIP")
		_bind_popup_tooltip(opt_btn)
		opt_btn.clear()
		var tab_keys = [
			"CREW_OCCUPATION_MECHANIC",
			"CREW_OCCUPATION_ASTROGATOR",
			"CREW_OCCUPATION_GEOLOGIST",
			"CREW_OCCUPATION_PILOT"
		]
		for i in range(tab_keys.size()):
			opt_btn.add_item(tr(tab_keys[i]), i)

		opt_btn.select(_selected_tab_idx)
		if not opt_btn.is_connected("item_selected", self, "_on_tab_selected"):
			opt_btn.connect("item_selected", self, "_on_tab_selected")

	var auto_chk = _get_auto_match_check()
	if auto_chk:
		auto_chk.focus_mode = Control.FOCUS_ALL
		if not auto_chk.is_connected("toggled", self, "_on_auto_match_toggled"):
			auto_chk.connect("toggled", self, "_on_auto_match_toggled")

	var sim_sel = _get_sim_hud_select()
	if sim_sel:
		sim_sel.focus_mode = Control.FOCUS_ALL
		sim_sel.hint_tooltip = tr("DVHUDHUE_SIM_HUD_SELECT_TOOLTIP")
		_bind_popup_tooltip(sim_sel)
		if not sim_sel.is_connected("item_selected", self, "_on_sim_hud_selected"):
			sim_sel.connect("item_selected", self, "_on_sim_hud_selected")

	_refresh_hud_selectors()

func _refresh_hud_selectors() -> void:
	_updating_ui_state = true
	var hud_cfg = PresetManager.load_hud_config(_selected_hud_id)
	_auto_match_oms = bool(hud_cfg.get("auto_match_oms", false))

	var auto_chk = _get_auto_match_check()
	if auto_chk:
		auto_chk.pressed = _auto_match_oms
		if _auto_match_oms:
			auto_chk.hint_tooltip = tr("DVHUDHUE_AUTO_MATCH_OMS_DESC")
		else:
			auto_chk.hint_tooltip = tr("DVHUDHUE_AUTO_MATCH_OMS_OFF_DESC")

	var sim_sel = _get_sim_hud_select()
	if sim_sel:
		sim_sel.clear()
		var selected_idx: int = 0
		for i in range(_available_hud_ids.size()):
			var hid = str(_available_hud_ids[i])
			var item_label = tr(hid)
			if PresetManager.is_hud_customized(hid):
				item_label = item_label + " *"
			sim_sel.add_item(item_label, i)
			if hid == _selected_hud_id:
				selected_idx = i
		if _available_hud_ids.size() > 0:
			sim_sel.select(selected_idx)

	_updating_ui_state = false

func _update_info_label() -> void:
	var info_lbl = _get_info_label()
	if not info_lbl:
		return
	if _auto_match_oms:
		info_lbl.text = tr("DVHUDHUE_INFO_OMS_MATCHED") + ": " + tr(_selected_hud_id) + " (" + tr("DVHUDHUE_INFO_OMS_FINETUNE") + ")"
	else:
		info_lbl.text = tr("DVHUDHUE_INFO_OMS_MANUAL") + " (" + tr(_selected_hud_id) + ")"

func _on_auto_match_toggled(button_pressed: bool) -> void:
	if _updating_ui_state:
		return
	_auto_match_oms = button_pressed
	_fetch_preview_options()
	var prev_cfg: Dictionary = PresetManager.load_hud_config(_selected_hud_id)
	var prev_preset: String = str(prev_cfg.get("active_preset", PresetManager.PRESET_ID_DEFAULT))
	PresetManager.save_hud_part(
		_selected_hud_id,
		"oms",
		_preview_options,
		_auto_match_oms
	)
	var new_cfg: Dictionary = PresetManager.load_hud_config(_selected_hud_id)
	var new_preset: String = str(new_cfg.get("active_preset", PresetManager.PRESET_ID_DEFAULT))
	_refresh_hud_selectors()
	_update_info_label()
	_update_preview_colors()
	var tree = get_tree()
	if tree:
		if prev_preset != new_preset:
			tree.call_group("dvhudhue_visualizers", "_refresh_presets_dropdown")
		tree.call_group("dvhudhue_visualizers", "_refresh_hud_selectors")
		tree.call_group("dv_hud_recolorable", "_queue_recolor")

func _on_sim_hud_selected(index: int) -> void:
	if _updating_ui_state:
		return
	if index >= 0 and index < _available_hud_ids.size():
		var new_id = str(_available_hud_ids[index])
		if new_id != _selected_hud_id:
			_flush_pending_disk_save()
			_select_active_hud(new_id)

func _get_effective_preview_options() -> Dictionary:
	var hud_cfg: Dictionary = PresetManager.load_hud_config(_selected_hud_id)
	var hud_opts: Dictionary = hud_cfg.get("hud", DEFAULT_OPTIONS)
	return PresetManager.get_effective_oms_options(_selected_hud_id, hud_opts, _preview_options, _auto_match_oms)

func _recolor_palette_sample(base_color: Color, _role: String, shift_data: Dictionary) -> Color:
	var c: Color = base_color
	var hud_shift: Dictionary = shift_data.get("hud_shift_data", {})
	if not hud_shift.empty() and not hud_shift.get("is_identity", false):
		c = ColorUtils.recolor_color(c, hud_shift)
	return ColorUtils.recolor_color(c, shift_data)

func _on_tab_selected(index: int) -> void:
	_selected_tab_idx = index
	var hud = _get_hud()
	if hud and is_instance_valid(hud) and "inventory" in hud and hud.inventory and is_instance_valid(hud.inventory):
		_configure_oms_tabs(hud.inventory)
		_disable_focus_recursive(hud.inventory)
		_fetch_preview_options()
		_update_preview_colors()

	call_deferred("_refocus_select")

func _ready() -> void:
	var vp = _get_viewport()
	var we = vp.get_node_or_null("WorldEnvironment") if vp else null
	if we and we.environment:
		we.environment = we.environment.duplicate()
		we.environment.auto_exposure_enabled = false

func _refresh_ship_systems_recursive(node: Node) -> void:
	if not node:
		return
	if node.has_method("computeStatus"):
		node.computeStatus()
	for i in range(node.get_child_count()):
		_refresh_ship_systems_recursive(node.get_child(i))

func _configure_oms_tabs(inventory_node: Node) -> void:
	inventory_node.visible = true
	var tabs = inventory_node.tabsNode if ("tabsNode" in inventory_node and inventory_node.tabsNode) else inventory_node.get_node_or_null("MarginContainer/VBoxContainer/TabHintContainer/TabContainer")
	if tabs and is_instance_valid(tabs):
		if tabs.is_connected("tab_changed", tabs, "_tab_changed"):
			tabs.disconnect("tab_changed", tabs, "_tab_changed")
		if tabs.is_connected("visibility_changed", tabs, "_visibility_changed"):
			tabs.disconnect("visibility_changed", tabs, "_visibility_changed")
		tabs.grabFocusIfNone = false
		tabs.set_process(false)
		tabs.set_process_input(false)
		tabs.current_tab = _selected_tab_idx

	var scroll = inventory_node.get_node_or_null("MarginContainer/VBoxContainer/TabHintContainer/TabContainer/CREW_OCCUPATION_MECHANIC/ScrollContainer")
	if scroll and is_instance_valid(scroll):
		scroll.follow_focus = false
		scroll.scroll_vertical = 0
		scroll.scroll_horizontal = 0

	var sys_list = inventory_node.get_node_or_null("MarginContainer/VBoxContainer/TabHintContainer/TabContainer/CREW_OCCUPATION_MECHANIC/ScrollContainer/CenterContainer/OMS")
	if sys_list and is_instance_valid(sys_list):
		if "focusWhenHaveTarget" in sys_list:
			sys_list.focusWhenHaveTarget = false
		if "focusTarget" in sys_list:
			sys_list.focusTarget = null
		if sys_list.has_method("update"):
			sys_list.update()
	_disable_focus_recursive(inventory_node)

func _customize_preview_ship_pre(ship_node) -> void:
	ship_node.layerHudName = "Hud"
	ship_node.setConfig("hud.type", "SYSTEM_HUD_TNTRL")
	ship_node.preheat = true

func _damage_preview_systems(ship_node) -> void:
	if not ship_node:
		return
	var thruster_keys = []
	for c in ship_node.get_children():
		if "thruster" in c.name.to_lower() or "thrust" in c.name.to_lower():
			var k = c.getKey() if c.has_method("getKey") else c.name
			thruster_keys.append(k)

	if not thruster_keys.empty():
		var target_thruster = thruster_keys[thruster_keys.size() - 1]
		ship_node.changeSystemDamage(target_thruster, "wear", 2160.0)
		ship_node.changeSystemDamage(target_thruster, "choke", 4800.0)

func _customize_preview_ship_post(ship_node, hud_node) -> void:
	hud_node.visible = true
	hud_node.instance()

	if hud_node.has_node("Huds"):
		hud_node.get_node("Huds").visible = false
	if hud_node.has_node("ClassicMode"):
		hud_node.get_node("ClassicMode").visible = false
	if "display" in hud_node and hud_node.display and is_instance_valid(hud_node.display):
		hud_node.display.visible = false

	if ship_node.is_connected("playerControllChanged", hud_node, "_changePlayerControl"):
		ship_node.disconnect("playerControllChanged", hud_node, "_changePlayerControl")
	if ship_node.is_connected("frozen", hud_node, "_changeFrozen"):
		ship_node.disconnect("frozen", hud_node, "_changeFrozen")

	_damage_preview_systems(ship_node)
	_refresh_ship_systems_recursive(ship_node)
	if ship_node.has_method("fillInSystems"):
		ship_node.fillInSystems()

	if not ship_node.is_connected("systemsChanged", self, "_on_preview_systems_changed"):
		ship_node.connect("systemsChanged", self, "_on_preview_systems_changed")
	if not ship_node.is_connected("setup", self, "_on_preview_ship_setup"):
		ship_node.connect("setup", self, "_on_preview_ship_setup")

	hud_node.set_process(false)
	hud_node.set_physics_process(false)

	if "inventory" in hud_node and hud_node.inventory and is_instance_valid(hud_node.inventory):
		_configure_oms_tabs(hud_node.inventory)
		call_deferred("_deferred_refresh_systems")

func _deferred_refresh_systems() -> void:
	var hud = _get_hud()
	if ship and is_instance_valid(ship):
		if not ("setup" in ship and ship.setup):
			return
		_damage_preview_systems(ship)
		_refresh_ship_systems_recursive(ship)
		if ship.has_method("fillInSystems"):
			ship.fillInSystems()
	if hud and is_instance_valid(hud) and "inventory" in hud and hud.inventory and is_instance_valid(hud.inventory):
		var scroll = hud.inventory.get_node_or_null("MarginContainer/VBoxContainer/TabHintContainer/TabContainer/CREW_OCCUPATION_MECHANIC/ScrollContainer")
		if scroll and is_instance_valid(scroll):
			scroll.follow_focus = false
			scroll.scroll_vertical = 0
			scroll.scroll_horizontal = 0

		var sys_list = hud.inventory.get_node_or_null("MarginContainer/VBoxContainer/TabHintContainer/TabContainer/CREW_OCCUPATION_MECHANIC/ScrollContainer/CenterContainer/OMS")
		if sys_list and is_instance_valid(sys_list):
			if "focusWhenHaveTarget" in sys_list:
				sys_list.focusWhenHaveTarget = false
			if "focusTarget" in sys_list:
				sys_list.focusTarget = null
			if sys_list.has_method("update"):
				sys_list.update()

		_disable_focus_recursive(hud.inventory)

		if scroll and is_instance_valid(scroll):
			scroll.scroll_vertical = 0
			scroll.scroll_horizontal = 0

		_fetch_preview_options()
		_update_preview_colors()

func _check_preview_ready() -> bool:
	var hud = _get_hud()
	if not hud or not is_instance_valid(hud):
		return false
	if not ship or not is_instance_valid(ship):
		return false
	if not ("setup" in ship and ship.setup):
		return false
	if "inventory" in hud and hud.inventory and is_instance_valid(hud.inventory):
		if not hud.inventory.visible:
			hud.inventory.visible = true
		if "display" in hud and hud.display and is_instance_valid(hud.display):
			if hud.display.visible:
				hud.display.visible = false
		var sys_list = hud.inventory.get_node_or_null("MarginContainer/VBoxContainer/TabHintContainer/TabContainer/CREW_OCCUPATION_MECHANIC/ScrollContainer/CenterContainer/OMS")
		if sys_list and is_instance_valid(sys_list):
			if sys_list.get_child_count() == 0:
				if sys_list.has_method("update"):
					sys_list.update()
				return false
		return true
	return false

func _on_preview_ship_setup() -> void:
	call_deferred("_deferred_refresh_systems")

func _on_preview_systems_changed(_how = null) -> void:
	if _preview_ready and _is_active_tab():
		_fetch_and_apply_preview()

func _apply_preview_recolor(hud_node, shift_data: Dictionary) -> void:
	if "inventory" in hud_node and hud_node.inventory and is_instance_valid(hud_node.inventory):
		hud_node.inventory.visible = true
		HudRecolorer.apply_oms_recolor(hud_node.inventory, shift_data, debug_dynamic_properties)
