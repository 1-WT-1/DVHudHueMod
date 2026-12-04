extends "res://hud/Hud.gd"

const HudRecolorer = preload("res://DVHudHueMod/scripts/HudRecolorer.gd")
const ColorUtils = preload("res://DVHudHueMod/scripts/ColorUtils.gd")
const PresetManager = preload("res://DVHudHueMod/scripts/PresetManager.gd")

var ConfigDriver: HevLibPointers._ConfigDriver = ModLoader._savedObjects[0].ConfigDriver if (ModLoader and ModLoader._savedObjects.size() > 0 and ModLoader._savedObjects[0]) else null
var debug_dynamic_properties: bool = false

var _recolor_queued: bool = false
var _cached_shift_data: Dictionary = {}
var _last_options_hash: int = 0

var _cached_oms_shift_data: Dictionary = {}
var _last_oms_options_hash: int = 0
var _last_active_hud_id: String = ""

const DEFAULT_OPTIONS: Dictionary = PresetManager.DEFAULT_OPTIONS

var _mod_options: Dictionary = DEFAULT_OPTIONS.duplicate()
var _oms_options: Dictionary = DEFAULT_OPTIONS.duplicate()

func _ready() -> void:
	if ship and not ship.isPlayerControlled():
		return
	if ConfigDriver:
		debug_dynamic_properties = bool(ConfigDriver.__get_value("DVHudHueMod", "DVHUDHUE_DEBUG", "debug_dynamic_properties"))
		ConfigDriver.__subscribe_to_setting_change("_on_debug_props_changed", self, "DVHudHueMod", "DVHUDHUE_DEBUG", "debug_dynamic_properties")
	add_to_group("dv_hud_recolorable")
	get_tree().connect("node_added", self, "_on_scene_tree_node_added")
	_queue_recolor()

func _on_debug_props_changed(val, _a1 = null, _a2 = null, _a3 = null) -> void:
	debug_dynamic_properties = bool(val)
	_queue_recolor()

var _pending_new_nodes: Array = []

func _on_scene_tree_node_added(node: Node) -> void:
	if not is_instance_valid(node) or not is_a_parent_of(node):
		return
	if node.name in HudRecolorer.EXCLUDED_NODE_NAMES:
		return
	_pending_new_nodes.append(node)
	_queue_recolor()

func _queue_recolor() -> void:
	if ship and not ship.isPlayerControlled():
		return

	if not _recolor_queued:
		_recolor_queued = true
		call_deferred("_fetch_and_apply_recolor")

func _resolve_active_hud_id() -> String:
	var active_hud_id: String = ""
	if "display" in self and display and is_instance_valid(display):
		active_hud_id = display.name
	elif ship and ship.has_method("getConfig"):
		active_hud_id = str(ship.getConfig("hud.type"))
	if active_hud_id.empty():
		active_hud_id = PresetManager.DEFAULT_HUD_ID
	return active_hud_id

func _fetch_and_apply_recolor() -> void:
	if ship and not ship.isPlayerControlled():
		return
	_recolor_queued = false

	var active_hud_id: String = _resolve_active_hud_id()
	var hud_cfg: Dictionary = PresetManager.load_hud_config(active_hud_id, true)
	_mod_options = hud_cfg.get("hud", DEFAULT_OPTIONS).duplicate()
	var firing_cones_color: String = str(hud_cfg.get("firing_cones_color", ""))
	var mineral_markers_color: String = str(hud_cfg.get("mineral_markers_color", ""))
	var raw_oms_options: Dictionary = hud_cfg.get("oms", DEFAULT_OPTIONS).duplicate()
	var auto_match_oms: bool = bool(hud_cfg.get("auto_match_oms", false))

	_oms_options = PresetManager.get_effective_oms_options(
		active_hud_id,
		_mod_options,
		raw_oms_options,
		auto_match_oms
	)

	var hud_model_changed: bool = (active_hud_id != _last_active_hud_id)
	_last_active_hud_id = active_hud_id

	var current_hash: int = PresetManager.compute_hud_hash(_mod_options, active_hud_id, firing_cones_color, mineral_markers_color)
	var shift_changed: bool = false
	if current_hash != _last_options_hash or _cached_shift_data.empty() or hud_model_changed:
		var base_shift: Dictionary = ColorUtils.get_shift_data(_mod_options)
		_cached_shift_data = PresetManager.attach_hud_extras(
			base_shift,
			active_hud_id,
			firing_cones_color,
			mineral_markers_color,
			current_hash
		)
		_last_options_hash = current_hash
		shift_changed = true

	var has_role_overrides: bool = (not firing_cones_color.empty()) or (not mineral_markers_color.empty())
	var hud_active: bool = (not _cached_shift_data.get("is_identity", false)) or has_role_overrides

	var oms_node = get_node_or_null("Inventory")
	var oms_is_real: bool = oms_node and is_instance_valid(oms_node) and not (oms_node is InstancePlaceholder)
	var oms_hash: int = _oms_options.hash()
	var oms_changed: bool = false
	if oms_hash != _last_oms_options_hash or _cached_oms_shift_data.empty() or hud_model_changed:
		_cached_oms_shift_data = ColorUtils.get_shift_data(_oms_options)
		_last_oms_options_hash = oms_hash
		oms_changed = true

	if shift_changed:
		if hud_active or has_meta("_hud_was_recolored"):
			set_meta("_hud_was_recolored", true)
			HudRecolorer.apply_recolor(self, _cached_shift_data, debug_dynamic_properties)

	var oms_needs_full_apply: bool = false
	if oms_is_real:
		if oms_changed or not oms_node.has_meta("_oms_last_applied_hash") or oms_node.get_meta("_oms_last_applied_hash") != oms_hash:
			oms_needs_full_apply = true
			oms_node.set_meta("_oms_last_applied_hash", oms_hash)
			if not _cached_oms_shift_data.get("is_identity", false) or oms_node.has_meta("_oms_was_recolored"):
				oms_node.set_meta("_oms_was_recolored", true)
				HudRecolorer.apply_oms_recolor(oms_node, _cached_oms_shift_data, debug_dynamic_properties)

	var akt_node = display.get_node_or_null("AutopilotKeyText") if ("display" in self and display and is_instance_valid(display)) else null
	var akt_is_real: bool = akt_node and is_instance_valid(akt_node)
	var akt_needs_full_apply: bool = false
	if akt_is_real:
		if oms_changed or not akt_node.has_meta("_oms_last_applied_hash") or akt_node.get_meta("_oms_last_applied_hash") != oms_hash:
			akt_needs_full_apply = true
			akt_node.set_meta("_oms_last_applied_hash", oms_hash)
			if not _cached_oms_shift_data.get("is_identity", false) or akt_node.has_meta("_oms_was_recolored"):
				akt_node.set_meta("_oms_was_recolored", true)
				HudRecolorer.apply_oms_recolor(akt_node, _cached_oms_shift_data, debug_dynamic_properties)

	if not _pending_new_nodes.empty():
		var node_set: Dictionary = {}
		for n in _pending_new_nodes:
			if is_instance_valid(n) and is_a_parent_of(n):
				if oms_needs_full_apply and oms_is_real and (n == oms_node or oms_node.is_a_parent_of(n)):
					continue
				if akt_needs_full_apply and akt_is_real and (n == akt_node or akt_node.is_a_parent_of(n)):
					continue
				node_set[n] = true

		var roots_to_process: Array = []
		for n in node_set:
			var has_ancestor: bool = false
			var p = n.get_parent()
			while p and p != self:
				if node_set.has(p):
					has_ancestor = true
					break
				p = p.get_parent()
			if not has_ancestor:
				roots_to_process.append(n)

		for n in roots_to_process:
			var is_oms_subtree: bool = (
				(oms_is_real and (n == oms_node or oms_node.is_a_parent_of(n)))
				or (akt_is_real and (n == akt_node or akt_node.is_a_parent_of(n)))
			)
			if is_oms_subtree:
				if not _cached_oms_shift_data.get("is_identity", false):
					HudRecolorer.apply_oms_recolor(n, _cached_oms_shift_data, debug_dynamic_properties)
			else:
				if hud_active:
					HudRecolorer.apply_recolor(n, _cached_shift_data, debug_dynamic_properties)

	_pending_new_nodes.clear()

func instance() -> void:
	.instance()
	_queue_recolor()
