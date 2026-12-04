extends Reference

const ColorUtils = preload("res://DVHudHueMod/scripts/ColorUtils.gd")
const DiveClockSplitScript = preload("res://DVHudHueMod/scripts/DiveClockSplit.gd")

const OK_NODE_NAMES: Array = [
	"ValueUnit", "Insurance", "Money", "SoldGoods",
	"soldGoods_1", "soldGoods_3", "soldGoods_5",
	"MoneyWaiting", "InGameTime",
	"BearingValue", "BearingUnit", "DistanceValue", "DistanceUnit"
]

const PROP_ROLE_MAP: Dictionary = {
	"colorOk": "ok",
	"okColor": "ok",
	"defaultColor": "ok",
	"crossColor": "ok",
	"rayColorEdge": "ok",
	"rayColorCenter": "ok",
	"colorWarn": "warn",
	"warnColor": "warn",
	"colorErr": "err",
	"errColor": "err",
	"awareColor": "err",
	"unknownColor": "albedo",
	"voidColor": "bg",
	"mineralColor": "cargo_wall"
}

static func is_mineral_label(node: Node) -> bool:
	return node is Button and "mineral" in node and "highlightModulate" in node and str(node.mineral) != "CARGO_UNKNOWN_ALBEDO"

static func get_node_role(node: Node) -> String:
	if not node or not is_instance_valid(node):
		return "ui"
	if node is Button and "mineral" in node and str(node.mineral) == "CARGO_UNKNOWN_ALBEDO":
		return "albedo"
	if "okColor" in node or node.name in OK_NODE_NAMES:
		return "ok"
	return "ui"

static func get_prop_role(prop_name: String) -> String:
	return PROP_ROLE_MAP.get(prop_name, "ui")

static func is_dynamic_status_node(node: Node) -> bool:
	return is_instance_valid(node) and node.has_method("recolor") and ("colorOk" in node or "colorErr" in node)

static func is_system_list_dynamic_child(node: Node) -> bool:
	if not node or not is_instance_valid(node):
		return false
	var p = node.get_parent()
	return p and is_instance_valid(p) and "objects" in p and "colorOk" in p and p.has_method("update")

static func is_cargo_manifest_dynamic_child(node: Node) -> bool:
	if not node or not is_instance_valid(node):
		return false
	var p = node.get_parent()
	return p and is_instance_valid(p) and ("colors" in p) and ("readEvery" in p)

static func is_price_label(node: Node) -> bool:
	return is_instance_valid(node) and ("format" in node) and ("value" in node) and ("E$" in str(node.format))

static func _has_ancestor_named(node: Node, target_name: String) -> bool:
	var curr: Node = node
	while curr:
		if curr.name == target_name:
			return true
		curr = curr.get_parent()
	return false

static func is_inside_vp_astro_box(node: Node) -> bool:
	return _has_ancestor_named(node, "VP_ASTRO_BOX")

static func is_inside_mineral_map(node: Node) -> bool:
	return _has_ancestor_named(node, "MineralMapVoronoi")

static func is_astrogator_custom_node(node: Node) -> bool:
	var p = node.get_parent()
	if not p:
		return false
	if p.name == "AstrogatorPanel" and node.name == "HBoxContainer":
		return true
	if p.name == "HBoxContainer" and p.get_parent() and p.get_parent().name == "AstrogatorPanel":
		return true
	if p.name == "Conainer" and node.name == "GridContainer":
		return true
	if p.name == "GridContainer" and p.get_parent() and p.get_parent().name == "Conainer":
		return true
	return false

static func is_excluded_canvas_node(node: Node) -> bool:
	return (
		is_inside_vp_astro_box(node)
		or is_dynamic_status_node(node)
		or is_system_list_dynamic_child(node)
		or is_cargo_manifest_dynamic_child(node)
		or node.has_meta("_dvhudhue_orig_price_font")
		or is_astrogator_custom_node(node)
	)

static func recolor_dynamic_widget(node: Node, shift_data: Dictionary) -> void:
	if is_dynamic_status_node(node):
		_apply_damage_label_font(node.get_node_or_null("Box/MarginContainer/Label"), shift_data.get("is_identity", false))
		if node.has_method("recolor"):
			node.recolor()
	elif "objects" in node and "colorOk" in node and node.has_method("update"):
		node.update()
	elif "defaultIconColor" in node and node.has_method("fillDestinations"):
		if node is CanvasItem and node.is_visible_in_tree():
			node.fillDestinations()
	elif is_price_label(node):
		_apply_price_label_font(node.get_node_or_null("Box/MarginContainer/Label"), shift_data)

static func _apply_damage_label_font(btn_lbl: Node, is_ident: bool) -> void:
	if not (btn_lbl is Button):
		return
	if is_ident:
		if not btn_lbl.has_meta("_dvhudhue_neutral_btn_font"):
			return
		btn_lbl.add_color_override("font_color", Color(0.25098, 1.0, 0.25098, 1.0))
		btn_lbl.add_color_override("font_color_hover", Color(0.501961, 2.0, 0.501961, 1.0))
		btn_lbl.add_color_override("font_color_pressed", Color(0.501961, 3.0, 0.501961, 1.0))
		btn_lbl.add_color_override("font_color_disabled", Color(0.0, 0.25098, 0.0, 1.0))
		btn_lbl.remove_meta("_dvhudhue_neutral_btn_font")
		return

	btn_lbl.add_color_override("font_color", Color(0.941176, 0.941176, 0.941176, 1.0))
	btn_lbl.add_color_override("font_color_hover", Color(1.5, 1.5, 1.5, 1.0))
	btn_lbl.add_color_override("font_color_pressed", Color(2.0, 2.0, 2.0, 1.0))
	btn_lbl.add_color_override("font_color_disabled", Color(0.25, 0.25, 0.25, 1.0))
	btn_lbl.set_meta("_dvhudhue_neutral_btn_font", true)

static func _apply_price_label_font(btn_lbl: Node, shift_data: Dictionary) -> void:
	if not (btn_lbl is Button):
		return
	if shift_data.get("is_identity", false):
		if btn_lbl.has_meta("_dvhudhue_orig_price_font"):
			btn_lbl.remove_color_override("font_color")
			btn_lbl.remove_color_override("font_color_hover")
			btn_lbl.remove_color_override("font_color_pressed")
			btn_lbl.remove_color_override("font_color_focus")
			btn_lbl.remove_meta("_dvhudhue_orig_price_font")
		btn_lbl.modulate = Color(0.494118, 0.494118, 0.494118, 1.0)
		return

	var ok_c: Color = ColorUtils.recolor_oms_color(Color(0.5, 4.0, 0.5, 1.0), shift_data, "ok")
	btn_lbl.add_color_override("font_color", ok_c)
	btn_lbl.add_color_override("font_color_hover", Color(ok_c.r * 1.2, ok_c.g * 1.2, ok_c.b * 1.2, 1.0))
	btn_lbl.add_color_override("font_color_pressed", Color(ok_c.r * 1.5, ok_c.g * 1.5, ok_c.b * 1.5, 1.0))
	btn_lbl.add_color_override("font_color_focus", ok_c)
	btn_lbl.set_meta("_dvhudhue_orig_price_font", true)
	btn_lbl.modulate = Color(1.0, 1.0, 1.0, 1.0)

static func _apply_footer_box_colors(box: Node, is_ident: bool, ui_c: Color, ok_c: Color) -> void:
	if not (box is CanvasItem):
		return
	box.modulate = Color(0.5, 4.0, 0.5, 1.0) if is_ident else Color(1.0, 1.0, 1.0, 1.0)
	for c in box.get_children():
		if c is CanvasItem:
			if is_ident:
				c.self_modulate = Color(1.0, 1.0, 1.0, 1.0)
			else:
				c.self_modulate = ok_c if get_node_role(c) == "ok" else ui_c

static func recolor_footer(oms_root: Node, shift_data: Dictionary) -> void:
	if not oms_root or not is_instance_valid(oms_root):
		return
	var comms = oms_root.get_node_or_null("MarginContainer/VBoxContainer/Comms")
	if not comms:
		comms = oms_root.find_node("Comms", true, false)
	var headbox = comms.get_node_or_null("VBoxContainer") if comms else null
	if not headbox:
		return

	var is_ident: bool = shift_data.get("is_identity", false)
	var ui_c: Color = ColorUtils.recolor_oms_color(Color(0.5, 4.0, 0.5, 1.0), shift_data, "ui")
	var ok_c: Color = ColorUtils.recolor_oms_color(Color(0.5, 4.0, 0.5, 1.0), shift_data, "ok")

	_apply_footer_box_colors(headbox.get_node_or_null("HBoxContainer2"), is_ident, ui_c, ok_c)
	_apply_footer_box_colors(headbox.get_node_or_null("VP_BOX"), is_ident, ui_c, ok_c)

	var box1 = headbox.get_node_or_null("HBoxContainer")
	var dive_clock = box1.get_node_or_null("DiveClock") if box1 else null
	if dive_clock and dive_clock is Label:
		_setup_dive_clock_split(dive_clock, shift_data, ui_c, ok_c)

	var igt = box1.get_node_or_null("InGameTime") if box1 else null
	if igt and igt is CanvasItem:
		igt.modulate = Color(0.5, 4.0, 0.5, 1.0) if is_ident else ok_c

static func _setup_dive_clock_split(dive_clock: Label, shift_data: Dictionary, ui_c: Color, ok_c: Color) -> void:
	if not dive_clock or not is_instance_valid(dive_clock):
		return
	var box1 = dive_clock.get_parent()
	if not box1:
		return

	if shift_data.get("is_identity", false):
		var was_active: bool = bool(dive_clock.get_meta("_dvhudhue_split_active")) if dive_clock.has_meta("_dvhudhue_split_active") else dive_clock.visible
		if box1.has_node("_dvhudhue_dive_split"):
			box1.get_node("_dvhudhue_dive_split").queue_free()
		if dive_clock.has_meta("_dvhudhue_split_active"):
			dive_clock.remove_meta("_dvhudhue_split_active")
		dive_clock.visible = was_active
		dive_clock.remove_color_override("font_color")
		dive_clock.remove_color_override("font_color_shadow")
		dive_clock.self_modulate = Color(1, 1, 1, 1)
		dive_clock.modulate = Color(0.5, 4.0, 0.5, 1.0)
		return

	if not dive_clock.has_meta("_dvhudhue_split_active"):
		dive_clock.set_meta("_dvhudhue_split_active", dive_clock.visible)
	elif dive_clock.visible:
		dive_clock.set_meta("_dvhudhue_split_active", true)
	dive_clock.visible = false
	dive_clock.add_color_override("font_color", Color(0, 0, 0, 0))
	dive_clock.add_color_override("font_color_shadow", Color(0, 0, 0, 0))

	var split_box: HBoxContainer = box1.get_node_or_null("_dvhudhue_dive_split") as HBoxContainer
	if not split_box:
		split_box = HBoxContainer.new()
		split_box.name = "_dvhudhue_dive_split"
		split_box.visible = false
		split_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		split_box.alignment = BoxContainer.ALIGN_END
		for child_name in ["Desc", "Time", "Sep"]:
			var lbl = Label.new()
			lbl.name = child_name
			lbl.text = ""
			lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			split_box.add_child(lbl)
		box1.add_child(split_box)
		box1.move_child(split_box, dive_clock.get_index() + 1)
		split_box.set_script(DiveClockSplitScript)
		split_box.set_process(true)

	var label_colors: Dictionary = {"Desc": ui_c, "Time": ok_c, "Sep": ui_c}
	for child_name in label_colors:
		var lbl = split_box.get_node_or_null(child_name)
		if lbl:
			lbl.self_modulate = label_colors[child_name]

	if split_box.has_method("sync_from_clock"):
		split_box.sync_from_clock()

static func recolor_astrogator(oms_root: Node, shift_data: Dictionary) -> void:
	if not oms_root or not is_instance_valid(oms_root):
		return
	var astro = oms_root.find_node("CREW_OCCUPATION_ASTROGATOR", true, false)
	if not astro:
		return

	var is_ident: bool = shift_data.get("is_identity", false)
	var ui_c: Color = ColorUtils.recolor_oms_color(Color(0.5, 4.0, 0.5, 1.0), shift_data, "ui")
	var ok_c: Color = ColorUtils.recolor_oms_color(Color(0.5, 4.0, 0.5, 1.0), shift_data, "ok")

	var astro_panel = astro.get_node_or_null("HBoxContainer/AstrogatorPanel")
	if astro_panel:
		_recolor_astro_panel(astro_panel, is_ident, ui_c, ok_c)

	var grid = astro.get_node_or_null("Conainer/GridContainer")
	if grid and grid is CanvasItem:
		grid.modulate = Color(0.25, 1.0, 0.25, 1.0) if is_ident else Color(1.0, 1.0, 1.0, 1.0)
		for c in grid.get_children():
			if c is CanvasItem:
				if is_ident:
					c.self_modulate = Color(1.0, 1.0, 1.0, 1.0)
				else:
					c.self_modulate = ok_c if (c.name in ["TraceTime", "Distance", "Bearing", "Time"]) else ui_c

	var vp_astro = astro.get_node_or_null("VP_ASTRO_BOX")
	if not vp_astro and astro_panel:
		vp_astro = astro_panel.get_node_or_null("VP_ASTRO_BOX")
	if vp_astro and vp_astro is CanvasItem:
		vp_astro.modulate = Color("40ff40") if is_ident else Color(1.0, 1.0, 1.0, 1.0)
		_apply_vp_astro_children(vp_astro, ui_c, ok_c, is_ident)

static func _recolor_astro_panel(astro_panel: Node, is_ident: bool, ui_c: Color, ok_c: Color) -> void:
	if "defaultIconColor" in astro_panel:
		astro_panel.defaultIconColor = Color(0.25098, 1, 0.25098, 0.247059) if is_ident else Color(ui_c.r, ui_c.g, ui_c.b, 0.247059)

	var icons_list = astro_panel.get_node_or_null("HBoxContainer2/MarginContainer/Icons")
	if icons_list and "defaultColur" in icons_list:
		icons_list.defaultColur = Color(1, 1, 1, 0.1) if is_ident else Color(ui_c.r, ui_c.g, ui_c.b, 0.15)

	var vel_box = astro_panel.get_node_or_null("HBoxContainer")
	if vel_box and vel_box is CanvasItem:
		vel_box.modulate = Color(0.5, 4.0, 0.5, 1.0) if is_ident else Color(1.0, 1.0, 1.0, 1.0)
		for pair in [["Label", ui_c], ["Velocity", ok_c], ["Unit", ok_c]]:
			var c = vel_box.get_node_or_null(pair[0])
			if c and c is CanvasItem:
				c.self_modulate = Color(1.0, 1.0, 1.0, 1.0) if is_ident else pair[1]

	if astro_panel.has_method("fillDestinations") and astro_panel.is_inside_tree() and astro_panel.is_visible_in_tree():
		astro_panel.fillDestinations()

static func _apply_vp_astro_children(node: Node, ui_c: Color, ok_c: Color, is_ident: bool) -> void:
	for c in node.get_children():
		if is_ident:
			if c is CanvasItem:
				c.self_modulate = Color(1.0, 1.0, 1.0, 1.0)
		elif c is Label:
			c.self_modulate = ok_c if c.name == "astroTimeLabel" else ui_c
		if c.get_child_count() > 0:
			_apply_vp_astro_children(c, ui_c, ok_c, is_ident)
