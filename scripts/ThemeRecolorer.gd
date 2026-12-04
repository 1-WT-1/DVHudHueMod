extends Reference

const ColorUtils = preload("res://DVHudHueMod/scripts/ColorUtils.gd")

static func remap_hue_sat(base_c: Color, target_ref: Color) -> Color:
	var lum: float = base_c.v
	var ref_sat: float = clamp(target_ref.s, 0.0, 1.0)
	if ref_sat < 0.02:
		return Color(lum, lum, lum, base_c.a)
	var out_sat: float = clamp(base_c.s * ref_sat, 0.0, 1.0)
	return Color.from_hsv(target_ref.h, out_sat, lum, base_c.a)

static func resolve_role_color(shift_data: Dictionary, role: String, direction_fallback = null):
	if role.empty():
		return null
	if role == "direction" and (direction_fallback is Color):
		return direction_fallback
	var palette = shift_data.get("hud_palette", {})
	if palette is Dictionary:
		if palette.has(role):
			return palette[role]
		if palette.has("ui"):
			return palette["ui"]
	return null

static func shift_role_color(c: Color, shift_data: Dictionary, role: String, direction_fallback = null) -> Color:
	var out: Color = c
	var target_ref = resolve_role_color(shift_data, role, direction_fallback)
	# Keep grays/whites untouched so label text stays readable
	if (target_ref is Color) and out.s >= 0.02:
		out = remap_hue_sat(out, target_ref)
	return ColorUtils.recolor_color(out, shift_data)

static func _shift_color(c: Color, shift_data: Dictionary, is_oms: bool, role: String = "ui", marker_role: String = "") -> Color:
	if is_oms:
		return ColorUtils.recolor_oms_color(c, shift_data, role)
	if not marker_role.empty():
		return shift_role_color(c, shift_data, marker_role)
	return ColorUtils.recolor_color(c, shift_data)

static func get_or_init_cache(root: Node, meta_key: String) -> Dictionary:
	var curr: Node = root
	while curr:
		if curr.has_meta(meta_key):
			return curr.get_meta(meta_key)
		curr = curr.get_parent()
	var cache: Dictionary = {}
	root.set_meta(meta_key, cache)
	return cache

static func get_or_init_hud_ancestor_cache(node: Node, meta_key: String) -> Dictionary:
	var curr: Node = node
	var top_non_viewport: Node = node
	while curr:
		if curr.has_meta(meta_key):
			return curr.get_meta(meta_key)
		if curr.is_in_group("dv_hud_recolorable"):
			var cache: Dictionary = {}
			curr.set_meta(meta_key, cache)
			return cache
		var p: Node = curr.get_parent()
		top_non_viewport = curr
		if not p or (p is Viewport):
			break
		curr = p
	var fallback_cache: Dictionary = {}
	top_non_viewport.set_meta(meta_key, fallback_cache)
	return fallback_cache

static func apply_control_theme(ctrl: Control, shift_data: Dictionary, processed: Dictionary, theme_cache: Dictionary, is_oms: bool = false, marker_role: String = "") -> void:
	if not ctrl or not is_instance_valid(ctrl) or not ctrl.theme:
		return

	var old_theme: Theme = ctrl.theme
	var old_id: int = old_theme.get_instance_id()
	if theme_cache.has(old_id):
		var cached_theme: Theme = theme_cache[old_id]
		_recolor_theme(cached_theme, shift_data, processed, is_oms, marker_role)
		if ctrl.theme != cached_theme:
			ctrl.theme = cached_theme
		return

	if shift_data.get("is_identity", false) and marker_role.empty():
		return

	var new_theme: Theme = _clone_theme_with_styleboxes(old_theme)
	theme_cache[old_id] = new_theme
	theme_cache[new_theme.get_instance_id()] = new_theme
	_recolor_theme(new_theme, shift_data, processed, is_oms, marker_role)
	ctrl.theme = new_theme

static func apply_stylebox_override(ctrl: Control, style_name: String, shift_data: Dictionary, processed: Dictionary, marker_role: String) -> void:
	if not ctrl or not is_instance_valid(ctrl):
		return
	var orig_meta: String = "_orig_stylebox_" + style_name
	var dup_meta: String = "_dup_stylebox_" + style_name
	if marker_role.empty():
		if ctrl.has_meta(orig_meta):
			var orig_sb = ctrl.get_meta(orig_meta)
			if orig_sb is StyleBox:
				ctrl.add_stylebox_override(style_name, orig_sb)
			ctrl.remove_meta(orig_meta)
		if ctrl.has_meta(dup_meta):
			ctrl.remove_meta(dup_meta)
		return

	if not ctrl.has_meta(orig_meta):
		if not ctrl.has_stylebox_override(style_name):
			return
		var cur_sb = ctrl.get_stylebox(style_name)
		if not (cur_sb is StyleBoxFlat):
			return
		ctrl.set_meta(orig_meta, cur_sb)
		var dup_sb: StyleBoxFlat = cur_sb.duplicate() as StyleBoxFlat
		ctrl.set_meta(dup_meta, dup_sb)
		ctrl.add_stylebox_override(style_name, dup_sb)

	var target_sb = ctrl.get_meta(dup_meta) if ctrl.has_meta(dup_meta) else null
	if target_sb is StyleBoxFlat:
		_recolor_stylebox_flat(target_sb as StyleBoxFlat, shift_data, processed, false, marker_role)

static func _clone_theme_with_styleboxes(old_theme: Theme) -> Theme:
	var new_theme: Theme = Theme.new()
	new_theme.set_block_signals(true)
	new_theme.copy_theme(old_theme)
	if old_theme.default_font:
		new_theme.default_font = old_theme.default_font
	var dup_sbs: Dictionary = {}
	for t in new_theme.get_type_list(""):
		for s in new_theme.get_stylebox_list(t):
			var old_sb = old_theme.get_stylebox(s, t)
			if old_sb is StyleBox:
				var sb_id: int = old_sb.get_instance_id()
				if not dup_sbs.has(sb_id):
					dup_sbs[sb_id] = old_sb.duplicate()
				new_theme.set_stylebox(s, t, dup_sbs[sb_id])
	new_theme.set_block_signals(false)
	return new_theme

static func _recolor_theme(theme: Theme, shift_data: Dictionary, processed: Dictionary, is_oms: bool = false, marker_role: String = "") -> void:
	var res_id: int = theme.get_instance_id()
	if processed.has(res_id):
		return
	processed[res_id] = true

	var was_blocking: bool = theme.is_blocking_signals()
	theme.set_block_signals(true)

	var orig_colors: Dictionary = theme.get_meta("_orig_colors") if theme.has_meta("_orig_colors") else {}
	for type_name in theme.get_type_list(""):
		var type_str: String = type_name
		for color_name in theme.get_color_list(type_str):
			var c_name: String = color_name
			var dict_key: String = type_str + "|" + c_name
			if not orig_colors.has(dict_key):
				orig_colors[dict_key] = theme.get_color(c_name, type_str)
			theme.set_color(c_name, type_str, _shift_color(orig_colors[dict_key], shift_data, is_oms, "ui", marker_role))

		for style_name in theme.get_stylebox_list(type_str):
			var sb = theme.get_stylebox(style_name, type_str)
			if sb is StyleBoxFlat:
				_recolor_stylebox_flat(sb as StyleBoxFlat, shift_data, processed, is_oms, marker_role)

	if not theme.has_meta("_orig_colors"):
		theme.set_meta("_orig_colors", orig_colors)

	theme.set_block_signals(was_blocking)
	if not was_blocking:
		theme.emit_changed()

static func _recolor_stylebox_flat(sb: StyleBoxFlat, shift_data: Dictionary, processed: Dictionary, is_oms: bool = false, marker_role: String = "") -> void:
	var res_id: int = sb.get_instance_id()
	if processed.has(res_id):
		return
	processed[res_id] = true

	var was_blocking: bool = sb.is_blocking_signals()
	sb.set_block_signals(true)

	if sb.draw_center:
		if not sb.has_meta("_orig_bg_color"):
			sb.set_meta("_orig_bg_color", sb.bg_color)
		sb.bg_color = _shift_color(sb.get_meta("_orig_bg_color"), shift_data, is_oms, "bg", marker_role)

	if sb.border_width_left > 0 or sb.border_width_right > 0 or sb.border_width_top > 0 or sb.border_width_bottom > 0:
		if not sb.has_meta("_orig_border_color"):
			sb.set_meta("_orig_border_color", sb.border_color)
		sb.border_color = _shift_color(sb.get_meta("_orig_border_color"), shift_data, is_oms, "border", marker_role)

	if sb.shadow_size > 0:
		if not sb.has_meta("_orig_shadow_color"):
			sb.set_meta("_orig_shadow_color", sb.shadow_color)
		sb.shadow_color = _shift_color(sb.get_meta("_orig_shadow_color"), shift_data, is_oms, "bg", marker_role)

	sb.set_block_signals(was_blocking)
