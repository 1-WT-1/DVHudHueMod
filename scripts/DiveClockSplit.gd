extends HBoxContainer

func _process(_delta: float) -> void:
	sync_from_clock()

func sync_from_clock() -> void:
	var p = get_parent()
	if not p:
		return
	var clock = p.get_node_or_null("DiveClock")
	if not clock or not is_instance_valid(clock):
		visible = false
		return
	if clock.visible:
		clock.set_meta("_dvhudhue_split_active", true)
		clock.visible = false
	var is_active: bool = bool(clock.get_meta("_dvhudhue_split_active")) if clock.has_meta("_dvhudhue_split_active") else false
	if not is_active or clock.text.empty():
		visible = false
		return
	visible = true
	var t: String = clock.text
	var colon_idx: int = t.find(": ")
	if colon_idx != -1:
		$Desc.text = t.substr(0, colon_idx + 2)
		var rest = t.substr(colon_idx + 2)
		if rest.ends_with(" | "):
			$Time.text = rest.substr(0, rest.length() - 3)
			$Sep.text = " | "
		else:
			$Time.text = rest
			$Sep.text = ""
	elif t.ends_with(" | "):
		$Desc.text = ""
		$Time.text = t.substr(0, t.length() - 3)
		$Sep.text = " | "
	else:
		$Desc.text = ""
		$Time.text = t
		$Sep.text = ""
