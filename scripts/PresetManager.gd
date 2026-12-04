extends Reference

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

const HUDS_CFG_PATH: String = "user://cfg/dvhudhue_huds.cfg"
const PRESETS_DIR_PATH: String = "user://cfg/dvhudhue_presets"
const DEFAULT_HUD_ID: String = "SYSTEM_HUD_TNTRL"
const PRESET_ID_DEFAULT: String = "__default__"
const PRESET_ID_CUSTOM: String = "__custom__"

const ALL_HUD_IDS: Array = [
	"SYSTEM_HUD_TNTRL",
	"SYSTEM_HUD_KITSUNE",
	"SYSTEM_HUD_AT225",
	"SYSTEM_HUD_HAL",
	"SYSTEM_HUD_PROSPECTOR",
	"SYSTEM_HUD_PROSPECTOR_METRIC",
	"SYSTEM_HUD_PROSPECTOR_BALD",
	"SYSTEM_HUD_EIME",
	"SYSTEM_HUD_OCP209",
	"SYSTEM_HUD_CERF"
]

const HUD_KEYWORD_PAIRS: Array = [
	["PROSPECTOR_METRIC", "SYSTEM_HUD_PROSPECTOR_METRIC"],
	["PROSPECTOR_BALD", "SYSTEM_HUD_PROSPECTOR_BALD"],
	["PROSPECTOR", "SYSTEM_HUD_PROSPECTOR"],
	["KITSUNE", "SYSTEM_HUD_KITSUNE"],
	["AT225", "SYSTEM_HUD_AT225"],
	["ATK225", "SYSTEM_HUD_AT225"],
	["K225", "SYSTEM_HUD_AT225"],
	["HAL", "SYSTEM_HUD_HAL"],
	["OCP209", "SYSTEM_HUD_OCP209"],
	["OCP", "SYSTEM_HUD_OCP209"],
	["CERF", "SYSTEM_HUD_CERF"],
	["EIME", "SYSTEM_HUD_EIME"],
	["TNTRL", "SYSTEM_HUD_TNTRL"],
	["K37", "SYSTEM_HUD_TNTRL"]
]

const CHANNELS: Array = ["master", "r", "y", "g", "c", "b", "m"]
const HUD_FLAG_KEYS: Array = ["firing_cones_color", "mineral_markers_color"]
const HUD_COLOR_ROLES: Array = ["", "ui", "direction", "ok", "warn", "err", "border"]
const _CACHE: Dictionary = {}

const SHIP_HUD_PALETTES: Dictionary = {
	"SYSTEM_HUD_TNTRL": {
		"ui": Color(0.5, 3.0, 0.5, 1.0),
		"direction": Color(0.0, 1.0, 0.0, 1.0),
		"border": Color(0.2, 0.4, 0.2, 1.0),
		"bg": Color(0.0, 0.2471, 0.0, 1.0),
		"ok": Color(0.5, 3.0, 0.5, 1.0),
		"warn": Color(3.0, 3.0, 0.5, 1.0),
		"err": Color(3.0, 0.5, 0.5, 1.0),
		"cargo_wall": Color(0.0, 1.0, 0.0, 1.0)
	},
	"SYSTEM_HUD_KITSUNE": {
		"ui": Color(2.0, 0.1, 0.6, 1.0),
		"direction": Color(2.0, 0.1, 0.6, 1.0),
		"border": Color(0.8, 0.04, 0.24, 1.0),
		"bg": Color(0.25, 0.0125, 0.075, 1.0),
		"ok": Color(0.1, 0.6, 2.0, 1.0),
		"warn": Color(0.6, 2.0, 0.1, 1.0),
		"err": Color(2.0, 0.1, 0.6, 1.0),
		"cargo_wall": Color(1.0, 0.05, 0.3, 1.0)
	},
	"SYSTEM_HUD_AT225": {
		"ui": Color(2.0, 1.68, 0.0, 1.0),
		"direction": Color(1.0, 0.843137, 0.0, 1.0),
		"border": Color(0.0, 0.3373, 0.7176, 1.0),
		"bg": Color(0.0, 0.11, 0.24, 1.0),
		"ok": Color(0.0, 1.36, 2.88, 1.0),
		"warn": Color(2.0, 1.68, 0.0, 1.0),
		"err": Color(3.0, 0.5, 0.5, 1.0),
		"cargo_wall": Color(1.0, 0.843137, 0.0, 1.0)
	},
	"SYSTEM_HUD_HAL": {
		"ui": Color(3.0, 3.0, 0.5, 1.0),
		"direction": Color(1.0, 0.992157, 0.0196078, 1.0),
		"border": Color(0.4, 0.4, 0.1, 1.0),
		"bg": Color(0.25, 0.25, 0.04, 1.0),
		"ok": Color(3.0, 3.0, 0.5, 1.0),
		"warn": Color(3.0, 1.5, 0.5, 1.0),
		"err": Color(3.0, 0.5, 0.5, 1.0),
		"cargo_wall": Color(1.0, 1.0, 0.1667, 1.0)
	},
	"SYSTEM_HUD_OCP209": {
		"ui": Color(3.0, 3.0, 0.5, 1.0),
		"direction": Color(1.0, 0.992157, 0.0196078, 1.0),
		"border": Color(0.4, 0.4, 0.1, 1.0),
		"bg": Color(0.25, 0.25, 0.04, 1.0),
		"ok": Color(3.0, 3.0, 0.5, 1.0),
		"warn": Color(3.0, 1.5, 0.5, 1.0),
		"err": Color(3.0, 0.5, 0.5, 1.0),
		"cargo_wall": Color(1.0, 1.0, 0.1667, 1.0)
	},
	"SYSTEM_HUD_CERF": {
		"ui": Color(1.5, 0.276, 0.241, 1.0),
		"direction": Color(1.0, 0.184314, 0.160784, 1.0),
		"border": Color(0.5, 0.092, 0.08, 1.0),
		"bg": Color(0.25, 0.046, 0.04, 1.0),
		"ok": Color(0.24, 1.22, 1.26, 1.0),
		"warn": Color(3.0, 3.0, 0.5, 1.0),
		"err": Color(3.0, 0.5, 0.5, 1.0),
		"cargo_wall": Color(0.160784, 0.815686, 0.839216, 1.0)
	},
	"SYSTEM_HUD_PROSPECTOR": {
		"ui": Color(2.0, 2.0, 2.0, 1.0),
		"direction": Color(0.0, 1.0, 0.0, 1.0),
		"border": Color(0.5, 0.5, 0.5, 1.0),
		"bg": Color(0.2, 0.2, 0.2, 1.0),
		"ok": Color(2.0, 2.0, 2.0, 1.0),
		"warn": Color(3.0, 3.0, 0.5, 1.0),
		"err": Color(3.0, 0.5, 0.5, 1.0),
		"cargo_wall": Color(1.0, 1.0, 1.0, 1.0)
	},
	"SYSTEM_HUD_PROSPECTOR_METRIC": {
		"ui": Color(2.0, 2.0, 2.0, 1.0),
		"direction": Color(0.0, 1.0, 0.0, 1.0),
		"border": Color(0.5, 0.5, 0.5, 1.0),
		"bg": Color(0.2, 0.2, 0.2, 1.0),
		"ok": Color(2.0, 2.0, 2.0, 1.0),
		"warn": Color(3.0, 3.0, 0.5, 1.0),
		"err": Color(3.0, 0.5, 0.5, 1.0),
		"cargo_wall": Color(1.0, 1.0, 1.0, 1.0)
	},
	"SYSTEM_HUD_PROSPECTOR_BALD": {
		"ui": Color(2.0, 2.0, 2.0, 1.0),
		"direction": Color(0.0, 1.0, 0.0, 1.0),
		"border": Color(0.5, 0.5, 0.5, 1.0),
		"bg": Color(0.2, 0.2, 0.2, 1.0),
		"ok": Color(2.0, 2.0, 2.0, 1.0),
		"warn": Color(3.0, 3.0, 0.5, 1.0),
		"err": Color(3.0, 0.5, 0.5, 1.0),
		"cargo_wall": Color(1.0, 1.0, 1.0, 1.0)
	},
	"SYSTEM_HUD_EIME": {
		"ui": Color(2.0, 2.0, 2.0, 1.0),
		"direction": Color(0.0, 1.0, 0.0, 1.0),
		"border": Color(0.5, 0.5, 0.5, 1.0),
		"bg": Color(0.2, 0.2, 0.2, 1.0),
		"ok": Color(2.0, 2.0, 2.0, 1.0),
		"warn": Color(3.0, 3.0, 0.5, 1.0),
		"err": Color(3.0, 0.5, 0.5, 1.0),
		"cargo_wall": Color(0.0, 1.0, 0.0, 1.0)
	}
}

static func _get_config_driver():
	if ModLoader and ModLoader._savedObjects.size() > 0 and ModLoader._savedObjects[0]:
		return ModLoader._savedObjects[0].ConfigDriver
	return null

static func ensure_directories() -> void:
	if _CACHE.get("dirs_ensured", false):
		return
	var dir = Directory.new()
	if not dir.dir_exists("user://cfg"):
		dir.make_dir_recursive("user://cfg")
	if not dir.dir_exists(PRESETS_DIR_PATH):
		dir.make_dir_recursive(PRESETS_DIR_PATH)
	_CACHE["dirs_ensured"] = true

static func get_vanilla_hud_ids() -> Array:
	return SHIP_HUD_PALETTES.keys()

static func get_available_hud_ids() -> Array:
	var hud_ids: Array = []
	var hud_scene = load("res://hud/Hud.tscn")
	if hud_scene:
		var dummy = hud_scene.instance()
		if dummy:
			var huds = dummy.get_node_or_null("Huds")
			if huds:
				for c in huds.get_children():
					if c.name.begins_with("SYSTEM_HUD_"):
						hud_ids.append(c.name)
			dummy.free()
	if hud_ids.empty():
		for hid in ALL_HUD_IDS:
			hud_ids.append(hid)
	return hud_ids

static func _resolve_palette_fallback_id(hud_id: String) -> String:
	if hud_id.empty() or hud_id == DEFAULT_HUD_ID:
		return DEFAULT_HUD_ID

	if SHIP_HUD_PALETTES.has(hud_id):
		return hud_id

	if not _CACHE.has("base_hud_ids"):
		_CACHE["base_hud_ids"] = {}
	if _CACHE["base_hud_ids"].has(hud_id):
		return _CACHE["base_hud_ids"][hud_id]

	var upper_id: String = hud_id.to_upper()
	var resolved_id: String = ""
	for pair in HUD_KEYWORD_PAIRS:
		var kw: String = pair[0]
		if upper_id.find(kw) != -1:
			resolved_id = pair[1]
			break

	if resolved_id.empty():
		resolved_id = DEFAULT_HUD_ID

	_CACHE["base_hud_ids"][hud_id] = resolved_id
	return resolved_id

static func resolve_base_hud_id(hud_id: String) -> String:
	return _resolve_palette_fallback_id(hud_id)

static func get_oms_palette_for_hud(hud_id: String) -> Dictionary:
	var base_id: String = _resolve_palette_fallback_id(hud_id)
	if base_id == "SYSTEM_HUD_TNTRL":
		return {}
	return SHIP_HUD_PALETTES.get(base_id, {})

static func get_significant_palette(hud_id: String) -> Dictionary:
	var base_id: String = _resolve_palette_fallback_id(hud_id)
	return SHIP_HUD_PALETTES.get(base_id, SHIP_HUD_PALETTES["SYSTEM_HUD_TNTRL"])

static func _is_option_value_equal(val_a, val_b) -> bool:
	if val_a == null or val_b == null:
		return val_a == val_b
	if (typeof(val_a) == TYPE_REAL or typeof(val_a) == TYPE_INT) and (typeof(val_b) == TYPE_REAL or typeof(val_b) == TYPE_INT):
		return is_equal_approx(float(val_a), float(val_b))
	return str(val_a) == str(val_b)

static func are_options_equal(opts_a: Dictionary, opts_b: Dictionary) -> bool:
	for k in DEFAULT_OPTIONS.keys():
		var def_val = DEFAULT_OPTIONS[k]
		var val_a = opts_a.get(k, def_val)
		var val_b = opts_b.get(k, def_val)
		if not _is_option_value_equal(val_a, val_b):
			return false
	return true

static func extract_diff(options: Dictionary) -> Dictionary:
	var diff: Dictionary = {}
	for k in DEFAULT_OPTIONS.keys():
		if not options.has(k):
			continue
		var val = options[k]
		var def_val = DEFAULT_OPTIONS[k]
		if typeof(val) == TYPE_REAL or typeof(val) == TYPE_INT:
			if not is_equal_approx(float(val), float(def_val)):
				diff[k] = float(val)
		elif typeof(val) == TYPE_STRING:
			if str(val) != str(def_val):
				diff[k] = str(val)
	return diff

# Migration
static func get_current_options(section: String) -> Dictionary:
	var cfg_driver = _get_config_driver()
	var opts: Dictionary = DEFAULT_OPTIONS.duplicate()
	if cfg_driver:
		for k in DEFAULT_OPTIONS.keys():
			var val = cfg_driver.__get_value("DVHudHueMod", section, k)
			if val != null:
				opts[k] = val
	return opts

# user://cfg/dvhudhue_huds.cfg

static func _load_huds_cfg_file(force_reload: bool = false) -> ConfigFile:
	var tree := Engine.get_main_loop() as SceneTree
	var root = tree.root if tree else null
	if not force_reload:
		if root and root.has_meta("_dvhudhue_huds_cfg"):
			var shared_cfg = root.get_meta("_dvhudhue_huds_cfg")
			if shared_cfg is ConfigFile:
				return shared_cfg
		if _CACHE.has("huds_cfg") and _CACHE["huds_cfg"] != null:
			return _CACHE["huds_cfg"]

	ensure_directories()
	var cfg = ConfigFile.new()
	var file = File.new()
	if file.file_exists(HUDS_CFG_PATH):
		cfg.load(HUDS_CFG_PATH)
	else:
		# Migrate HevLib settings on first run
		var init_hud = get_current_options("DVHUDHUE_OPTIONS")
		var init_oms = get_current_options("DVHUDHUE_OMS_OPTIONS")
		var hud_diff = extract_diff(init_hud)
		var oms_diff = extract_diff(init_oms)
		var is_custom: bool = not hud_diff.empty() or not oms_diff.empty()
		var preset_id: String = PRESET_ID_CUSTOM if is_custom else PRESET_ID_DEFAULT

		var initial_hud: String = DEFAULT_HUD_ID
		if CurrentGame:
			if is_instance_valid(CurrentGame.playerShip) and CurrentGame.playerShip.has_method("getConfig"):
				var ship_hud: String = str(CurrentGame.playerShip.getConfig("hud.type"))
				if not ship_hud.empty() and (ship_hud.begins_with("SYSTEM_HUD_") or ALL_HUD_IDS.has(ship_hud)):
					initial_hud = ship_hud
		cfg.set_value("meta", "last_selected_hud", initial_hud)

		if is_custom:
			for hid in get_available_hud_ids():
				_write_hud_section_to_cfg(cfg, hid, init_hud, init_oms, false, preset_id)
		else:
			_write_hud_section_to_cfg(cfg, DEFAULT_HUD_ID, init_hud, init_oms, false, preset_id)

		cfg.save(HUDS_CFG_PATH)
	_CACHE["huds_cfg"] = cfg
	if root:
		root.set_meta("_dvhudhue_huds_cfg", cfg)
	return cfg

static func normalize_hud_color_role(raw_val, target_key: String = "") -> String:
	if raw_val == null:
		return ""
	if raw_val is bool:
		if raw_val:
			return "direction" if target_key == "firing_cones_color" else "ui"
		return ""
	var s: String = str(raw_val).strip_edges().to_lower()
	if s == "false" or s == "default" or s == "vanilla":
		return ""
	if s == "true":
		return "direction" if target_key == "firing_cones_color" else "ui"
	if s in HUD_COLOR_ROLES:
		return s
	return ""

static func resolve_hud_role_color(hud_id: String, role: String, direction_fallback = null):
	var norm_role: String = normalize_hud_color_role(role)
	if norm_role.empty():
		return null
	if norm_role == "direction" and (direction_fallback is Color):
		return direction_fallback
	var palette: Dictionary = get_significant_palette(hud_id)
	if palette.has(norm_role):
		return palette[norm_role]
	return palette.get("ui", Color(0.5, 3.0, 0.5, 1.0))

static func _extract_hud_flags(data: Dictionary) -> Dictionary:
	var flags: Dictionary = {}
	for k in HUD_FLAG_KEYS:
		flags[k] = normalize_hud_color_role(data.get(k, ""), k)
	return flags

static func _has_any_hud_override(flags: Dictionary) -> bool:
	for k in HUD_FLAG_KEYS:
		if not str(flags.get(k, "")).empty():
			return true
	return false

static func compute_hud_hash(hud_options: Dictionary, hud_id: String, firing_cones_color: String, mineral_markers_color: String) -> int:
	return [hud_options, hud_id, firing_cones_color, mineral_markers_color].hash()

static func attach_hud_extras(shift_data: Dictionary, hud_id: String, firing_cones_color: String, mineral_markers_color: String, full_hash: int) -> Dictionary:
	var out: Dictionary = shift_data.duplicate()
	out["firing_cones_color"] = normalize_hud_color_role(firing_cones_color, "firing_cones_color")
	out["mineral_markers_color"] = normalize_hud_color_role(mineral_markers_color, "mineral_markers_color")
	out["hud_palette"] = get_significant_palette(hud_id)
	out["hash"] = full_hash
	return out

static func _write_hud_section_to_cfg(
	cfg: ConfigFile,
	hud_id: String,
	hud_options: Dictionary,
	oms_options: Dictionary,
	auto_match_oms: bool,
	active_preset: String,
	hud_flags: Dictionary = {},
	last_preset_name: String = ""
) -> void:
	if cfg.has_section(hud_id):
		cfg.erase_section(hud_id)

	cfg.set_value(hud_id, "auto_match_oms", auto_match_oms)
	for k in HUD_FLAG_KEYS:
		cfg.set_value(hud_id, k, normalize_hud_color_role(hud_flags.get(k, ""), k))
	cfg.set_value(hud_id, "active_preset", active_preset)
	if not last_preset_name.empty():
		cfg.set_value(hud_id, "last_preset_name", last_preset_name)

	var hud_diff = extract_diff(hud_options)
	for k in hud_diff.keys():
		cfg.set_value(hud_id, k, hud_diff[k])

	var oms_diff = extract_diff(oms_options)
	for k in oms_diff.keys():
		cfg.set_value(hud_id, "oms_" + k, oms_diff[k])

static func get_last_selected_hud() -> String:
	var cfg = _load_huds_cfg_file()
	var hid = str(cfg.get_value("meta", "last_selected_hud", DEFAULT_HUD_ID))
	if hid.empty():
		return DEFAULT_HUD_ID
	return hid

static func set_last_selected_hud(hud_id: String) -> void:
	if hud_id.empty():
		return
	var cfg = _load_huds_cfg_file()
	var cur_id = str(cfg.get_value("meta", "last_selected_hud", DEFAULT_HUD_ID))
	if cur_id == hud_id:
		return
	cfg.set_value("meta", "last_selected_hud", hud_id)
	cfg.save(HUDS_CFG_PATH)

static func load_hud_config(hud_id: String, force_reload: bool = false) -> Dictionary:
	var target_id = hud_id if not hud_id.empty() else DEFAULT_HUD_ID
	var cfg = _load_huds_cfg_file(force_reload)

	var hud_opts: Dictionary = DEFAULT_OPTIONS.duplicate()
	var oms_opts: Dictionary = DEFAULT_OPTIONS.duplicate()
	var auto_match: bool = false
	var flags: Dictionary = _extract_hud_flags({})
	var active_preset: String = PRESET_ID_DEFAULT
	var last_preset_name: String = ""

	if cfg.has_section(target_id):
		auto_match = bool(cfg.get_value(target_id, "auto_match_oms", false))
		for k in HUD_FLAG_KEYS:
			flags[k] = normalize_hud_color_role(cfg.get_value(target_id, k, ""), k)
		active_preset = str(cfg.get_value(target_id, "active_preset", PRESET_ID_DEFAULT))
		last_preset_name = str(cfg.get_value(target_id, "last_preset_name", ""))
		for k in DEFAULT_OPTIONS.keys():
			if cfg.has_section_key(target_id, k):
				hud_opts[k] = cfg.get_value(target_id, k, DEFAULT_OPTIONS[k])
			var oms_key = "oms_" + k
			if cfg.has_section_key(target_id, oms_key):
				oms_opts[k] = cfg.get_value(target_id, oms_key, DEFAULT_OPTIONS[k])
		var has_active_flag: bool = auto_match or _has_any_hud_override(flags)
		if active_preset == PRESET_ID_DEFAULT:
			if has_active_flag or not extract_diff(hud_opts).empty() or not extract_diff(oms_opts).empty():
				active_preset = PRESET_ID_CUSTOM

	var result: Dictionary = {
		"hud": hud_opts,
		"oms": oms_opts,
		"auto_match_oms": auto_match,
		"active_preset": active_preset,
		"last_preset_name": last_preset_name
	}
	for k in HUD_FLAG_KEYS:
		result[k] = flags[k]
	return result

static func save_hud_config(
	hud_id: String,
	hud_options: Dictionary,
	oms_options: Dictionary,
	auto_match_oms: bool,
	active_preset: String = PRESET_ID_CUSTOM,
	hud_flags: Dictionary = {},
	last_preset_name_override = null
) -> bool:
	var target_id = hud_id if not hud_id.empty() else DEFAULT_HUD_ID
	var norm_flags: Dictionary = _extract_hud_flags(hud_flags)
	var cfg = _load_huds_cfg_file()
	var current = load_hud_config(target_id)
	var last_preset_name: String = str(current.get("last_preset_name", ""))
	if last_preset_name_override != null:
		last_preset_name = str(last_preset_name_override).strip_edges()
	elif active_preset == PRESET_ID_DEFAULT:
		last_preset_name = ""
	elif active_preset != PRESET_ID_CUSTOM and not active_preset.empty():
		var pdata: Dictionary = load_preset_file(active_preset)
		if not pdata.empty():
			last_preset_name = str(pdata.get("name", ""))

	if cfg.has_section(target_id):
		var raw_preset = str(cfg.get_value(target_id, "active_preset", PRESET_ID_DEFAULT))
		var raw_last_name = str(cfg.get_value(target_id, "last_preset_name", ""))
		var flags_match: bool = true
		for k in HUD_FLAG_KEYS:
			if str(current.get(k, "")) != str(norm_flags[k]):
				flags_match = false
				break
		if (
			bool(current["auto_match_oms"]) == auto_match_oms
			and flags_match
			and raw_preset == active_preset
			and raw_last_name == last_preset_name
			and are_options_equal(current["hud"], hud_options)
			and are_options_equal(current["oms"], oms_options)
		):
			return true
	_write_hud_section_to_cfg(cfg, target_id, hud_options, oms_options, auto_match_oms, active_preset, norm_flags, last_preset_name)
	return cfg.save(HUDS_CFG_PATH) == OK

static func save_hud_part(
	hud_id: String,
	part: String,
	options: Dictionary,
	auto_match_override = null,
	active_preset_override: String = "",
	flag_overrides: Dictionary = {}
) -> bool:
	var current = load_hud_config(hud_id)
	var hud_opts: Dictionary = current["hud"]
	var oms_opts: Dictionary = current["oms"]
	var auto_match: bool = current["auto_match_oms"]
	var flags: Dictionary = _extract_hud_flags(current)
	var active_preset: String = current["active_preset"]

	if part == "hud":
		hud_opts = options.duplicate()
	elif part == "oms":
		oms_opts = options.duplicate()

	if auto_match_override != null:
		auto_match = bool(auto_match_override)

	for k in HUD_FLAG_KEYS:
		if flag_overrides.has(k):
			flags[k] = normalize_hud_color_role(flag_overrides[k], k)

	if not active_preset_override.empty():
		active_preset = active_preset_override
	else:
		var has_active_flag: bool = auto_match or _has_any_hud_override(flags)
		if not has_active_flag and extract_diff(hud_opts).empty() and extract_diff(oms_opts).empty():
			active_preset = PRESET_ID_DEFAULT
		else:
			active_preset = PRESET_ID_CUSTOM

	return save_hud_config(hud_id, hud_opts, oms_opts, auto_match, active_preset, flags)

static func get_preset_hud_group(hud_id: String) -> String:
	var clean_id: String = hud_id.strip_edges()
	if clean_id == "SYSTEM_HUD_PROSPECTOR_METRIC":
		return "SYSTEM_HUD_PROSPECTOR"
	return clean_id

static func get_preset_file_prefix(hud_id: String) -> String:
	var group_id: String = get_preset_hud_group(hud_id)
	if group_id.begins_with("SYSTEM_HUD_"):
		group_id = group_id.substr(11)
	var invalid_chars = ["/", "\\", ":", "*", "?", "\"", "<", ">", "|", " "]
	for ch in invalid_chars:
		group_id = group_id.replace(ch, "_")
	return group_id

static func preset_matches_hud(preset: Dictionary, hud_id: String) -> bool:
	if preset.get("builtin", false) or hud_id.empty():
		return true
	return get_preset_hud_group(str(preset.get("target_hud", ""))) == get_preset_hud_group(hud_id)

static func _resolve_copied_active_preset(
	src_hud_id: String,
	dst_hud_id: String,
	src_data: Dictionary,
	src_flags: Dictionary,
	copied_by_group: Dictionary = {}
) -> String:
	var src_preset_id: String = str(src_data.get("active_preset", PRESET_ID_DEFAULT))
	if src_preset_id == PRESET_ID_DEFAULT:
		return PRESET_ID_DEFAULT
	if src_preset_id.empty() or src_preset_id == PRESET_ID_CUSTOM:
		return PRESET_ID_CUSTOM

	var src_group: String = get_preset_hud_group(src_hud_id)
	var dst_group: String = get_preset_hud_group(dst_hud_id)
	if src_group == dst_group:
		return src_preset_id

	if copied_by_group.has(dst_group):
		return str(copied_by_group[dst_group])

	var src_preset: Dictionary = load_preset_file(src_preset_id)
	if src_preset.empty():
		return PRESET_ID_CUSTOM

	var preset_name: String = str(src_preset.get("name", src_preset_id.get_basename()))
	var saved: Dictionary = save_preset(
		preset_name,
		dst_hud_id,
		bool(src_data.get("auto_match_oms", false)),
		src_data.get("hud", DEFAULT_OPTIONS),
		src_data.get("oms", DEFAULT_OPTIONS),
		src_flags
	)
	if saved.empty():
		return PRESET_ID_CUSTOM

	var saved_id: String = str(saved.get("id", PRESET_ID_CUSTOM))
	copied_by_group[dst_group] = saved_id
	return saved_id

static func copy_hud_config(src_hud_id: String, dst_hud_id: String) -> bool:
	if src_hud_id.empty() or dst_hud_id.empty() or src_hud_id == dst_hud_id:
		return false
	var src_data = load_hud_config(src_hud_id)
	var src_flags: Dictionary = _extract_hud_flags(src_data)
	var dst_preset_id: String = _resolve_copied_active_preset(src_hud_id, dst_hud_id, src_data, src_flags)
	return save_hud_config(
		dst_hud_id,
		src_data["hud"],
		src_data["oms"],
		src_data["auto_match_oms"],
		dst_preset_id,
		src_flags
	)

static func copy_hud_config_to_all(src_hud_id: String, hud_ids: Array = []) -> bool:
	if src_hud_id.empty():
		return false
	var target_ids: Array = hud_ids if not hud_ids.empty() else get_available_hud_ids()
	var src_data = load_hud_config(src_hud_id)
	var src_flags: Dictionary = _extract_hud_flags(src_data)
	var copied_by_group: Dictionary = {}
	var cfg = _load_huds_cfg_file()
	for dst_id in target_ids:
		var dst_str: String = str(dst_id)
		var dst_preset_id: String = _resolve_copied_active_preset(
			src_hud_id,
			dst_str,
			src_data,
			src_flags,
			copied_by_group
		)
		_write_hud_section_to_cfg(
			cfg,
			dst_str,
			src_data["hud"],
			src_data["oms"],
			src_data["auto_match_oms"],
			dst_preset_id,
			src_flags
		)
	return cfg.save(HUDS_CFG_PATH) == OK

static func is_hud_customized(hud_id: String) -> bool:
	var data = load_hud_config(hud_id)
	if data["auto_match_oms"]:
		return true
	if _has_any_hud_override(data):
		return true
	if not extract_diff(data["hud"]).empty():
		return true
	if not extract_diff(data["oms"]).empty():
		return true
	return false

static func _normalize_options(opts: Dictionary) -> Dictionary:
	var result: Dictionary = DEFAULT_OPTIONS.duplicate()
	for k in DEFAULT_OPTIONS.keys():
		if opts.has(k):
			result[k] = opts[k]
	return result

static func get_effective_oms_options(
	hud_id: String,
	hud_options: Dictionary,
	oms_options: Dictionary,
	auto_match: bool
) -> Dictionary:
	var effective: Dictionary = _normalize_options(oms_options)
	if not auto_match:
		return effective

	var palette: Dictionary = get_oms_palette_for_hud(hud_id)
	if not palette.empty():
		effective["oms_palette"] = palette
		effective["oms_palette_hud_id"] = hud_id

	effective["hud_layer_options"] = _normalize_options(hud_options)
	return effective

# user://cfg/dvhudhue_presets/<HUD>_<name>.cfg

static func sanitize_preset_filename(raw_name: String, target_hud: String = "") -> String:
	var clean = raw_name.strip_edges()
	if clean.to_lower().ends_with(".cfg"):
		clean = clean.substr(0, clean.length() - 4).strip_edges()

	var invalid_chars = ["/", "\\", ":", "*", "?", "\"", "<", ">", "|"]
	for ch in invalid_chars:
		clean = clean.replace(ch, "_")

	while clean.begins_with("."):
		clean = clean.substr(1).strip_edges()

	if clean.empty():
		clean = "custom_preset"

	var prefix: String = get_preset_file_prefix(target_hud)
	if not prefix.empty() and not clean.to_lower().begins_with(prefix.to_lower() + "_"):
		clean = prefix + "_" + clean

	return clean + ".cfg"

static func load_preset_file(filename: String) -> Dictionary:
	ensure_directories()
	var full_path = PRESETS_DIR_PATH + "/" + filename
	var file = File.new()
	if not file.file_exists(full_path):
		return {}

	var cfg = ConfigFile.new()
	if cfg.load(full_path) != OK:
		return {}

	var p_name = str(cfg.get_value("preset", "name", filename.get_basename()))
	var target_hud = str(cfg.get_value("preset", "target_hud", "")).strip_edges()
	var auto_match = bool(cfg.get_value("preset", "auto_match_oms", false))
	var flags: Dictionary = {}
	for k in HUD_FLAG_KEYS:
		flags[k] = normalize_hud_color_role(cfg.get_value("preset", k, ""), k)

	var hud_dict: Dictionary = {}
	if cfg.has_section("hud"):
		for k in cfg.get_section_keys("hud"):
			if DEFAULT_OPTIONS.has(k):
				hud_dict[k] = cfg.get_value("hud", k, DEFAULT_OPTIONS[k])

	var oms_dict: Dictionary = {}
	if cfg.has_section("oms"):
		for k in cfg.get_section_keys("oms"):
			if DEFAULT_OPTIONS.has(k):
				oms_dict[k] = cfg.get_value("oms", k, DEFAULT_OPTIONS[k])

	var preset_data: Dictionary = {
		"id": filename,
		"filename": filename,
		"name": p_name,
		"target_hud": target_hud,
		"auto_match_oms": auto_match,
		"builtin": false,
		"hud": hud_dict,
		"oms": oms_dict
	}
	for k in HUD_FLAG_KEYS:
		preset_data[k] = flags[k]
	return preset_data

static func list_presets(hud_id: String = "") -> Array:
	ensure_directories()
	var presets: Array = [
		{
			"id": PRESET_ID_DEFAULT,
			"filename": "",
			"name": "Default (Vanilla)",
			"target_hud": "",
			"auto_match_oms": false,
			"firing_cones_color": "",
			"mineral_markers_color": "",
			"builtin": true,
			"hud": {},
			"oms": {}
		}
	]

	var dir = Directory.new()
	var filenames: Array = []
	if dir.open(PRESETS_DIR_PATH) == OK:
		dir.list_dir_begin(true, true)
		var fname = dir.get_next()
		while not fname.empty():
			if not dir.current_is_dir() and fname.to_lower().ends_with(".cfg"):
				filenames.append(fname)
			fname = dir.get_next()
		dir.list_dir_end()

	filenames.sort()
	for fn in filenames:
		var pdata = load_preset_file(fn)
		if not pdata.empty() and preset_matches_hud(pdata, hud_id):
			presets.append(pdata)

	return presets

static func find_existing_preset(preset_name: String, hud_id: String) -> Dictionary:
	var clean_name: String = preset_name.strip_edges()
	if clean_name.empty():
		clean_name = "Custom Preset"

	var canonical_hud: String = get_preset_hud_group(hud_id)
	var target_filename: String = sanitize_preset_filename(clean_name, canonical_hud)
	var by_file: Dictionary = load_preset_file(target_filename)
	if not by_file.empty():
		return by_file

	var lower_name: String = clean_name.to_lower()
	for p in list_presets(hud_id):
		if p.get("builtin", false):
			continue
		if str(p.get("name", "")).strip_edges().to_lower() == lower_name:
			return p

	return {}

static func save_preset(
	preset_name: String,
	target_hud: String,
	auto_match_oms: bool,
	hud_options: Dictionary,
	oms_options: Dictionary,
	hud_flags: Dictionary = {}
) -> Dictionary:
	ensure_directories()
	var clean_name = preset_name.strip_edges()
	if clean_name.empty():
		clean_name = "Custom Preset"

	var canonical_hud: String = get_preset_hud_group(target_hud)
	var filename = sanitize_preset_filename(clean_name, canonical_hud)
	var full_path = PRESETS_DIR_PATH + "/" + filename
	var norm_flags: Dictionary = _extract_hud_flags(hud_flags)

	var cfg = ConfigFile.new()
	cfg.set_value("preset", "name", clean_name)
	cfg.set_value("preset", "target_hud", canonical_hud)
	cfg.set_value("preset", "auto_match_oms", auto_match_oms)
	for k in HUD_FLAG_KEYS:
		cfg.set_value("preset", k, normalize_hud_color_role(norm_flags[k], k))

	var hud_diff = extract_diff(hud_options)
	if hud_diff.empty():
		cfg.set_value("hud", "master_hue", 0.0)
	else:
		for k in hud_diff.keys():
			cfg.set_value("hud", k, hud_diff[k])

	var oms_diff = extract_diff(oms_options)
	if oms_diff.empty():
		cfg.set_value("oms", "master_hue", 0.0)
	else:
		for k in oms_diff.keys():
			cfg.set_value("oms", k, oms_diff[k])

	if cfg.save(full_path) != OK:
		return {}

	return load_preset_file(filename)

static func delete_preset(preset_id: String) -> bool:
	if preset_id.empty() or preset_id == PRESET_ID_DEFAULT or preset_id == PRESET_ID_CUSTOM:
		return false
	ensure_directories()
	var full_path = PRESETS_DIR_PATH + "/" + preset_id
	var dir = Directory.new()
	if dir.file_exists(full_path):
		return dir.remove(full_path) == OK
	return false

static func open_presets_folder() -> void:
	ensure_directories()
	var global_path = ProjectSettings.globalize_path(PRESETS_DIR_PATH)
	OS.shell_open(global_path)

static func apply_preset_to_hud(preset: Dictionary, hud_id: String) -> void:
	var target_id = hud_id if not hud_id.empty() else DEFAULT_HUD_ID
	var hud_opts: Dictionary = DEFAULT_OPTIONS.duplicate()
	var oms_opts: Dictionary = DEFAULT_OPTIONS.duplicate()

	var p_hud = preset.get("hud", {})
	if p_hud is Dictionary:
		for k in p_hud.keys():
			if DEFAULT_OPTIONS.has(k):
				hud_opts[k] = p_hud[k]

	var p_oms = preset.get("oms", {})
	if p_oms is Dictionary:
		for k in p_oms.keys():
			if DEFAULT_OPTIONS.has(k):
				oms_opts[k] = p_oms[k]

	var auto_match: bool = bool(preset.get("auto_match_oms", false))
	var pid: String = str(preset.get("id", PRESET_ID_DEFAULT))
	var flags: Dictionary = _extract_hud_flags(preset)

	save_hud_config(target_id, hud_opts, oms_opts, auto_match, pid, flags)
	var tree = Engine.get_main_loop() as SceneTree
	if tree:
		tree.call_group("dvhudhue_visualizers", "_on_external_config_synced", target_id)
		tree.call_group("dv_hud_recolorable", "_queue_recolor")
