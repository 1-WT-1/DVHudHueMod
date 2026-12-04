extends Reference

const ColorUtils = preload("res://DVHudHueMod/scripts/ColorUtils.gd")
const ThemeRecolorer = preload("res://DVHudHueMod/scripts/ThemeRecolorer.gd")
const OmsRecolorer = preload("res://DVHudHueMod/scripts/OmsRecolorer.gd")
const PanelRecolorShader = preload("res://DVHudHueMod/shaders/panel_recolor.shader")

const CERF_PANEL_TEXTURES: Array = [
	"res://hud/cerf/corner-c.png",
	"res://hud/cerf/side-c.png",
	"res://hud/cerf/subcamera-c.png"
]
const SHADOWGAUGE_SHADER_PATH: String = "res://shader/shadowgauge.shader"
const SHADOWGAUGE_COLOR_PARAMS: Array = ["colorOn", "colorOff", "colorCrest", "colorAlt"]
const FIRING_CONE_PROPS: Array = ["boresightColor", "boresightStartColor", "boresightFillColor"]
const LIDAR_OVERLAY_PROPS: Array = ["crossColor", "screenRectColor", "screenRectColorEnd", "rangeMarkerColor", "rayColorEdge", "rayColorCenter"]

const EXCLUDED_NODE_NAMES: Array = [
	"ClassicMode",
	"Distortion",
	"CRT",
	"OLED",
	"BackBufferCopy",
	"RingTelescopeView",
	"CustomViewportContainer",
	"Video",
	"Inventory",
	"AutopilotKeyText",
	"CenterOfControl",
	"BigRingMapWithLabels",
	"MineralMapVoronoi"
]

const TELESCOPE_NODE_NAMES: Array = [
	"RingTelescopeView",
	"Video",
	"CustomViewportContainer",
	"EnceladusFeed",
	"CenterOfControl",
	"BigRingMapWithLabels"
]

const KNOWN_COLOR_PROPS: Array = [
	"baseColor", "background", "crossColor", "awareColor",
	"screenRectColor", "screenRectColorEnd", "warnColor", "errColor", "noColor",
	"rangeMarkerColor", "rayColorEdge", "rayColorCenter",
	"okColor", "offColor", "tutorialModulate",
	"colorOk", "colorWarn", "colorErr", "colorOff",
	"defaultColor", "defaultIconColor", "defaultColur",
	"voidColor", "mineralColor", "unknownColor",
	"directionColor", "noConcernsColor", "warningColor", "alertColor",
	"possibleColor", "boresightColor", "boresightStartColor", "boresightFillColor",
	"autopilotEngagedColor", "autopilotAdjustingColor", "autopilotAdjustingColor2",
	"autopilotDisengagedColor", "autopilotGuideColor1", "autopilotGuideColor2",
	"lookaheadColor", "modulateDisabled", "disabledModulate", "noResponseModulate",
	"openModulate", "errorModulate", "highlightModulate", "blurModulate",
	"lostColor",
	"burnColor", "badTransponderColor", "found_label_color", "shadow_color"
]

const _DISCOVERED_UNIQUE_COLOR_PROPS: Dictionary = {}

#HUD
static func apply_recolor(hud_root: Node, shift_data: Dictionary, debug_dynamic_properties: bool = false) -> void:
	_apply_pass(hud_root, shift_data, false, debug_dynamic_properties)

#OMS
static func apply_oms_recolor(oms_root: Node, shift_data: Dictionary, debug_dynamic_properties: bool = false) -> void:
	if shift_data.empty():
		return
	_apply_pass(oms_root, shift_data, true, debug_dynamic_properties)
	OmsRecolorer.recolor_footer(oms_root, shift_data)
	OmsRecolorer.recolor_astrogator(oms_root, shift_data)

static func _apply_pass(root: Node, shift_data: Dictionary, is_oms: bool, debug_dynamic_properties: bool) -> void:
	if not root or not is_instance_valid(root):
		return

	var current_hash: int = int(shift_data.get("hash", 0))
	var hash_key: String = "_last_oms_shift_hash" if is_oms else "_last_shift_hash"
	var global_processed: Dictionary = {}
	if root.has_meta("_global_processed_resources") and root.has_meta(hash_key) and root.get_meta(hash_key) == current_hash:
		global_processed = root.get_meta("_global_processed_resources")
	else:
		root.set_meta("_global_processed_resources", global_processed)
		root.set_meta(hash_key, current_hash)

	var cache_key: String = "_dvhudhue_oms_theme_cache" if is_oms else "_dvhudhue_hud_theme_cache"
	var theme_cache: Dictionary = ThemeRecolorer.get_or_init_cache(root, cache_key)

	var manifests: Array = []
	_recolor_node_recursive(root, shift_data, global_processed, false, current_hash, manifests, is_oms, theme_cache, debug_dynamic_properties)
	for m in manifests:
		_sync_cargo_manifest(m)

static func _shift_color(c: Color, shift_data: Dictionary, is_oms: bool, role: String = "ui") -> Color:
	return ColorUtils.recolor_oms_color(c, shift_data, role) if is_oms else ColorUtils.recolor_color(c, shift_data)

static func _is_cerf_panel_rect(node: Node) -> bool:
	return (node is TextureRect) and node.texture and (node.texture.resource_path in CERF_PANEL_TEXTURES)

static func _apply_cerf_panel_recolor(node: TextureRect, shift_data: Dictionary, global_processed: Dictionary) -> void:
	if shift_data.get("is_identity", false):
		if node.has_meta("_dvhudhue_panel_recolored"):
			node.material = null
			node.remove_meta("_dvhudhue_panel_recolored")
		return
	var mat: ShaderMaterial = global_processed.get("_panel_mat")
	if not mat:
		mat = ShaderMaterial.new()
		mat.shader = PanelRecolorShader
		mat.set_shader_param("lut", ColorUtils.get_panel_lut(shift_data))
		global_processed["_panel_mat"] = mat
	node.material = mat
	node.set_meta("_dvhudhue_panel_recolored", true)

static func _apply_shadowgauge_recolor(node: CanvasItem, shift_data: Dictionary) -> void:
	var mat := node.material as ShaderMaterial
	if not mat or not mat.shader or mat.shader.resource_path != SHADOWGAUGE_SHADER_PATH:
		return
	var is_ident: bool = shift_data.get("is_identity", false)
	if not node.has_meta("_orig_shadowgauge_colors"):
		if is_ident:
			return
		mat = mat.duplicate() as ShaderMaterial
		node.material = mat
		var orig_params: Dictionary = {}
		for param_name in SHADOWGAUGE_COLOR_PARAMS:
			var val = mat.get_shader_param(param_name)
			if val is Color:
				orig_params[param_name] = val
		node.set_meta("_orig_shadowgauge_colors", orig_params)
	var saved_params: Dictionary = node.get_meta("_orig_shadowgauge_colors")
	for param_name in saved_params:
		var base_c: Color = saved_params[param_name]
		mat.set_shader_param(param_name, base_c if is_ident else ColorUtils.recolor_color(base_c, shift_data))

static func _is_lidar(node: Node) -> bool:
	if not node or not is_instance_valid(node):
		return false
	if node.name == "OMSLIDAR" or node.name == "LIDAR":
		return true
	return (node is TextureRect) and node.get_script() and ("LIDAR" in node.get_script().resource_path)

static func _is_inside_lidar(node: Node) -> bool:
	var curr = node.get_parent()
	while curr:
		if _is_lidar(curr):
			return true
		curr = curr.get_parent()
	return false

static func _is_iff_slider(node: Node) -> bool:
	return is_instance_valid(node) and node.has_method("showIff")

static func _is_inside_iff_slider(node: Node) -> bool:
	var curr = node.get_parent()
	while curr:
		if _is_iff_slider(curr):
			return true
		curr = curr.get_parent()
	return false

static func _apply_neutral_styleboxes(ctrl: Control, style_names: Array, is_ident: bool) -> void:
	if not ctrl:
		return
	if is_ident:
		for sname in style_names:
			ctrl.remove_stylebox_override(sname)
		return
	for sname in style_names:
		var sb = ctrl.get_stylebox(sname)
		if sb:
			var nsb = sb.duplicate()
			if "modulate_color" in nsb:
				nsb.modulate_color = Color(1.0, 1.0, 1.0, 1.0)
			elif "bg_color" in nsb:
				nsb.bg_color = Color(1.0, 1.0, 1.0, nsb.bg_color.a)
			ctrl.add_stylebox_override(sname, nsb)

static func _setup_iff_slider_neutral(node: Node, shift_data: Dictionary) -> void:
	var is_ident: bool = shift_data.get("is_identity", false)
	if "friendlyColor" in node:
		node.friendlyColor = Color(0.2, 1.0, 0.2, 1.0)
	if "hostileColor" in node:
		node.hostileColor = Color(1.0, 0.2, 0.2, 1.0)
	if node.has_method("showIff"):
		node.showIff()

	var lbl = node.get_node_or_null("Box/MarginContainer/Label")
	if lbl and lbl is Button:
		for key in ["font_color", "font_color_hover", "font_color_pressed", "font_color_focus", "font_color_disabled"]:
			if is_ident:
				lbl.remove_color_override(key)
			else:
				lbl.add_color_override(key, Color(1.0, 1.0, 1.0, 1.0))

	var pbar = node.get_node_or_null("Box/MarginContainer/ProgressBar")
	if pbar is ProgressBar:
		_apply_neutral_styleboxes(pbar, ["bg", "fg"], is_ident)

	var slider = node.get_node_or_null("Box/HSlider")
	if slider is Slider:
		_apply_neutral_styleboxes(slider, ["slider", "grabber_area", "grabber_area_highlight"], is_ident)

static func _is_comms_face(node: Node) -> bool:
	if not node or not is_instance_valid(node) or node.name != "Face":
		return false
	var p = node.get_parent()
	return p and (p.name == "PanelContainer" or p.name == "F")

static func _restore_mineral_label(node: Node) -> void:
	for entry in [["_orig_modulate", "modulate"], ["_orig_self_modulate", "self_modulate"]]:
		if node.has_meta(entry[0]):
			node.set(entry[1], node.get_meta(entry[0]))
			node.remove_meta(entry[0])
	if node.has_meta("_orig_script_colors"):
		var script_vars: Dictionary = node.get_meta("_orig_script_colors")
		for prop_name in script_vars:
			node.set(prop_name, script_vars[prop_name])
		node.remove_meta("_orig_script_colors")

static func _recolor_mineral_mark(node: Node, shift_data: Dictionary, processed: Dictionary, current_hash: int) -> bool:
	if not ((node is Node2D) and ("mineralConfigReexamine" in node)):
		return false

	var marker_role: String = str(shift_data.get("mineral_markers_color", ""))
	var panel := node.get_node_or_null("PanelContainer") as PanelContainer
	var line := node.get_node_or_null("Line2D") as Line2D

	if marker_role.empty():
		if panel:
			if panel.has_meta("_orig_mineral_theme"):
				panel.theme = panel.get_meta("_orig_mineral_theme")
				panel.remove_meta("_orig_mineral_theme")
			ThemeRecolorer.apply_stylebox_override(panel, "panel", shift_data, processed, "")
		if line and line.has_meta("_orig_default_color"):
			line.default_color = line.get_meta("_orig_default_color")
			line.remove_meta("_orig_default_color")
		if node.has_meta("_last_mineral_hash"):
			node.remove_meta("_last_mineral_hash")
		return true

	if node.has_meta("_last_mineral_hash") and node.get_meta("_last_mineral_hash") == current_hash:
		return true
	node.set_meta("_last_mineral_hash", current_hash)

	if panel:
		if not panel.has_meta("_orig_mineral_theme") and panel.theme:
			panel.set_meta("_orig_mineral_theme", panel.theme)
		var marker_cache: Dictionary = ThemeRecolorer.get_or_init_hud_ancestor_cache(node, "_dvhudhue_mineral_theme_cache")
		if panel.theme:
			ThemeRecolorer.apply_control_theme(panel, shift_data, processed, marker_cache, false, marker_role)
		ThemeRecolorer.apply_stylebox_override(panel, "panel", shift_data, processed, marker_role)

	if line:
		if not line.has_meta("_orig_default_color"):
			line.set_meta("_orig_default_color", line.default_color)
		var orig_line_c: Color = line.get_meta("_orig_default_color")
		line.default_color = ThemeRecolorer.shift_role_color(orig_line_c, shift_data, marker_role)

	return true

static func _handle_special_subtree(node: Node, shift_data: Dictionary, is_oms: bool, processed: Dictionary, current_hash: int) -> bool:
	if not is_oms and _recolor_mineral_mark(node, shift_data, processed, current_hash):
		return true

	if _is_lidar(node):
		var orig_lidar: Dictionary = {}
		if node.has_meta("_orig_lidar_colors"):
			orig_lidar = node.get_meta("_orig_lidar_colors")
		else:
			for prop_name in LIDAR_OVERLAY_PROPS:
				if prop_name in node:
					var c_val = node.get(prop_name)
					if c_val is Color:
						orig_lidar[prop_name] = c_val
			node.set_meta("_orig_lidar_colors", orig_lidar)
		var is_ident: bool = shift_data.get("is_identity", false)
		for prop_name in orig_lidar:
			var base_c: Color = orig_lidar[prop_name]
			node.set(prop_name, base_c if is_ident else _shift_color(base_c, shift_data, is_oms, "ui"))
		if node.has_method("update"):
			node.update()
		return true

	if _is_inside_lidar(node) or _is_inside_iff_slider(node):
		return true

	if _is_iff_slider(node):
		_setup_iff_slider_neutral(node, shift_data)
		return true

	if is_oms and OmsRecolorer.is_inside_mineral_map(node):
		return true

	if OmsRecolorer.is_mineral_label(node):
		_restore_mineral_label(node)
		return true

	if node.name.begins_with("ContextSensitiveControlDisplay"):
		return true

	if node.name in EXCLUDED_NODE_NAMES:
		if not is_oms or (node.name != "Inventory" and node.name != "OMS" and node.name != "AutopilotKeyText"):
			return true

	return false

static func _extract_color_dict(raw_dict) -> Dictionary:
	var orig_dict: Dictionary = {}
	if not (raw_dict is Dictionary):
		return orig_dict
	for k in raw_dict:
		var val = raw_dict[k]
		if val is Color:
			orig_dict[k] = val
	return orig_dict

static func _inspect_script_color_props(node: Node, is_oms: bool, debug_dynamic_properties: bool) -> Array:
	var script_vars: Dictionary = {}
	var script_dicts: Dictionary = {}

	if debug_dynamic_properties:
		for p in node.get_property_list():
			if not (p.usage & (PROPERTY_USAGE_SCRIPT_VARIABLE | PROPERTY_USAGE_EDITOR)) or p.name.begins_with("_") or p.name.begins_with("custom_colors/"):
				continue
			if p.type == TYPE_COLOR and not (p.name in ["modulate", "self_modulate", "color", "default_color", "lostColor"]):
				var current_c = node.get(p.name)
				if current_c is Color:
					script_vars[p.name] = current_c
					_log_discovered_prop(p.name, node.name, "property")
			elif p.type == TYPE_DICTIONARY:
				var orig_dict: Dictionary = _extract_color_dict(node.get(p.name))
				if not orig_dict.empty():
					script_dicts[p.name] = orig_dict
					_log_discovered_prop(p.name, node.name, "dict property")
	else:
		for prop_name in KNOWN_COLOR_PROPS:
			if prop_name in node:
				var current_c = node.get(prop_name)
				if current_c is Color:
					script_vars[prop_name] = current_c
		if "colorOverrides" in node:
			var orig_dict: Dictionary = _extract_color_dict(node.get("colorOverrides"))
			if not orig_dict.empty():
				script_dicts["colorOverrides"] = orig_dict

	if is_oms and script_vars.has("defaultColor"):
		var dc: Color = script_vars["defaultColor"]
		script_vars["defaultColor"] = Color(0.0, 3.0, 0.0, dc.a)
	if script_dicts.has("colorOverrides") and not script_dicts["colorOverrides"].has("CARGO_EQUIPMENT"):
		script_dicts["colorOverrides"]["CARGO_EQUIPMENT"] = Color(0.5, 3.0, 0.5)

	node.set_meta("_orig_script_colors", script_vars)
	node.set_meta("_orig_script_dict_colors", script_dicts)
	node.set_meta("_script_props_inspected", true)
	return [script_vars, script_dicts]

static func _log_discovered_prop(prop_name: String, node_name: String, kind_label: String) -> void:
	if _DISCOVERED_UNIQUE_COLOR_PROPS.has(prop_name):
		return
	_DISCOVERED_UNIQUE_COLOR_PROPS[prop_name] = true
	Debug.l("[DVHudHueMod] Discovered unique color %s: %s (on node %s)" % [kind_label, prop_name, node_name])

static func _recolor_script_properties(node: Node, shift_data: Dictionary, is_oms: bool, debug_dynamic_properties: bool) -> void:
	var script_vars: Dictionary = {}
	var script_dicts: Dictionary = {}
	if not node.has_meta("_script_props_inspected"):
		var inspected: Array = _inspect_script_color_props(node, is_oms, debug_dynamic_properties)
		script_vars = inspected[0]
		script_dicts = inspected[1]
	else:
		script_vars = node.get_meta("_orig_script_colors") if node.has_meta("_orig_script_colors") else {}
		script_dicts = node.get_meta("_orig_script_dict_colors") if node.has_meta("_orig_script_dict_colors") else {}

	for prop_name in script_vars:
		var prop_c: Color = script_vars[prop_name]
		if not is_oms and (prop_name in FIRING_CONE_PROPS):
			var cone_role: String = str(shift_data.get("firing_cones_color", ""))
			if not cone_role.empty():
				var dir_fallback = script_vars.get("directionColor")
				node.set(prop_name, ThemeRecolorer.shift_role_color(prop_c, shift_data, cone_role, dir_fallback))
				continue
		var role: String = OmsRecolorer.get_prop_role(prop_name) if is_oms else "ui"
		node.set(prop_name, _shift_color(prop_c, shift_data, is_oms, role))

	for prop_name in script_dicts:
		var target_dict = node.get(prop_name)
		if target_dict is Dictionary:
			var new_dict = target_dict.duplicate()
			for k in script_dicts[prop_name]:
				var role: String = "ui" if k == "CARGO_EQUIPMENT" else "ok"
				new_dict[k] = _shift_color(script_dicts[prop_name][k], shift_data, is_oms, role)
			node.set(prop_name, new_dict)

	if is_oms:
		OmsRecolorer.recolor_dynamic_widget(node, shift_data)

static func _recolor_label_overrides(lbl: Label, shift_data: Dictionary, is_oms: bool) -> void:
	if lbl.has_color_override("font_color"):
		if not lbl.has_meta("_orig_font_color_override"):
			lbl.set_meta("_orig_font_color_override", lbl.get_color("font_color"))
		if is_oms and not shift_data.get("is_identity", false) and "okColor" in lbl:
			lbl.add_color_override("font_color", Color(1.0, 1.0, 1.0, 1.0))
		else:
			var role: String = OmsRecolorer.get_node_role(lbl) if is_oms else "ui"
			lbl.add_color_override("font_color", _shift_color(lbl.get_meta("_orig_font_color_override"), shift_data, is_oms, role))

	if lbl.has_color_override("font_color_shadow"):
		if not lbl.has_meta("_orig_font_shadow_override"):
			lbl.set_meta("_orig_font_shadow_override", lbl.get_color("font_color_shadow"))
		lbl.add_color_override("font_color_shadow", _shift_color(lbl.get_meta("_orig_font_shadow_override"), shift_data, is_oms, "ui"))

static func _is_canvas_node_excluded(node: Node, is_inside_telescope: bool, is_oms: bool, is_cerf_panel: bool) -> bool:
	if is_cerf_panel:
		return true
	var is_viewport_rect: bool = (node is TextureRect) and ((node.texture is ViewportTexture) or (node.name == "TextureRect" and is_inside_telescope))
	if is_inside_telescope or is_viewport_rect or (node.name in EXCLUDED_NODE_NAMES) or ("Viewport" in node.name) or (node is ViewportContainer):
		return not (not is_oms and node.name == "Ship" and node is Sprite)
	if is_oms and OmsRecolorer.is_excluded_canvas_node(node):
		return true
	return false

static func _recolor_canvas_item(node: CanvasItem, shift_data: Dictionary, is_oms: bool) -> void:
	var is_ident: bool = shift_data.get("is_identity", false)
	if not is_oms and node.material is ShaderMaterial:
		_apply_shadowgauge_recolor(node, shift_data)

	var mod: Color = node.modulate
	if _is_comms_face(node):
		if not node.has_meta("_orig_modulate"):
			node.set_meta("_orig_modulate", mod)
		node.modulate = node.get_meta("_orig_modulate") if is_ident else Color(1.0, 1.0, 1.0, 0.5)
	elif mod != Color(1.0, 1.0, 1.0, 1.0) or node.has_meta("_orig_modulate"):
		if not node.has_meta("_orig_modulate"):
			var orig_mod: Color = mod
			if is_oms and mod.a < 1.0 and mod.a > 0.0 and is_equal_approx(mod.a, 0.025):
				orig_mod.a = 1.0
			if is_oms and node is Button and "mineral" in node and str(node.mineral) == "CARGO_UNKNOWN_ALBEDO":
				orig_mod = Color(0.5, 1.0, 0.5, 1.0)
			node.set_meta("_orig_modulate", orig_mod)
		var base_mod: Color = node.get_meta("_orig_modulate")
		var role: String = OmsRecolorer.get_node_role(node) if is_oms else "ui"
		var shifted_c: Color = _shift_color(base_mod, shift_data, is_oms, role)
		if is_oms and base_mod.a == 1.0 and mod.a < 1.0:
			shifted_c.a = mod.a
		node.modulate = shifted_c

	var self_mod: Color = node.self_modulate
	if is_oms and node is Button and "mineral" in node and str(node.mineral) == "CARGO_UNKNOWN_ALBEDO":
		if node.has_meta("_orig_self_modulate"):
			node.self_modulate = node.get_meta("_orig_self_modulate")
			node.remove_meta("_orig_self_modulate")
	elif self_mod != Color(1.0, 1.0, 1.0, 1.0) or node.has_meta("_orig_self_modulate"):
		if not node.has_meta("_orig_self_modulate"):
			node.set_meta("_orig_self_modulate", self_mod)
		var role: String = OmsRecolorer.get_node_role(node) if is_oms else "ui"
		node.self_modulate = _shift_color(node.get_meta("_orig_self_modulate"), shift_data, is_oms, role)

	if node is Light2D:
		if not node.has_meta("_orig_light_color"):
			node.set_meta("_orig_light_color", node.color)
		var base_light: Color = node.get_meta("_orig_light_color")
		var role: String = OmsRecolorer.get_node_role(node) if is_oms else "ui"
		node.color = base_light if is_ident else _shift_color(base_light, shift_data, is_oms, role)

	if "hailModulate" in node:
		if not node.has_meta("_orig_hail_modulate"):
			node.set_meta("_orig_hail_modulate", node.hailModulate if (node.hailModulate is Color) else node.modulate)
		var base_hail: Color = node.get_meta("_orig_hail_modulate")
		var role: String = OmsRecolorer.get_node_role(node) if is_oms else "ui"
		var target_hail: Color = base_hail if is_ident else _shift_color(base_hail, shift_data, is_oms, role)
		node.hailModulate = target_hail
		if not ("ship" in node and node.ship and node.ship.talkingWith != null):
			node.modulate = target_hail

static func _recolor_node_recursive(node: Node, shift_data: Dictionary, processed: Dictionary, is_inside_telescope: bool, current_hash: int, manifests: Array, is_oms: bool = false, theme_cache: Dictionary = {}, debug_dynamic_properties: bool = false) -> void:
	if not node or not is_instance_valid(node) or node.name == "DiveClock" or node.name == "_dvhudhue_dive_split":
		return
	if _handle_special_subtree(node, shift_data, is_oms, processed, current_hash):
		return

	if not is_inside_telescope and node.name in TELESCOPE_NODE_NAMES:
		is_inside_telescope = true

	var hash_meta_key: String = "_last_oms_processed_hash" if is_oms else "_last_processed_hash"
	if not (node.has_meta(hash_meta_key) and node.get_meta(hash_meta_key) == current_hash):
		node.set_meta(hash_meta_key, current_hash)
		if node is Control and node.theme:
			ThemeRecolorer.apply_control_theme(node, shift_data, processed, theme_cache, is_oms)
		if node is Label:
			_recolor_label_overrides(node, shift_data, is_oms)
		if node.get_script() and (is_oms or not is_inside_telescope):
			_recolor_script_properties(node, shift_data, is_oms, debug_dynamic_properties)

		var is_cerf_panel: bool = (not is_oms) and _is_cerf_panel_rect(node)
		if is_cerf_panel:
			_apply_cerf_panel_recolor(node as TextureRect, shift_data, processed)
		if node is CanvasItem and not _is_canvas_node_excluded(node, is_inside_telescope, is_oms, is_cerf_panel):
			_recolor_canvas_item(node as CanvasItem, shift_data, is_oms)

	if "colors" in node and "scanner" in node:
		manifests.append(node)
		return

	for i in range(node.get_child_count()):
		var child = node.get_child(i)
		if child is Timer or child is AnimationPlayer or child is Tween or child is AudioStreamPlayer or child is AudioStreamPlayer2D or child is AudioStreamPlayer3D:
			continue
		_recolor_node_recursive(child, shift_data, processed, is_inside_telescope, current_hash, manifests, is_oms, theme_cache, debug_dynamic_properties)

static func _sync_cargo_manifest(node: Node) -> void:
	if not node or not is_instance_valid(node) or not ("colors" in node):
		return
	var scanner_node = null
	if "scannerNode" in node and node.scannerNode:
		scanner_node = node.scannerNode
	elif "scanner" in node and node.scanner:
		scanner_node = node.get_node_or_null(node.scanner)

	if scanner_node and "colorOverrides" in scanner_node and scanner_node.colorOverrides is Dictionary:
		if not (node.colors is Dictionary):
			node.colors = {}
		for m in scanner_node.colorOverrides:
			node.colors[m] = scanner_node.colorOverrides[m]
