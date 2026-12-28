extends Control

@onready var continue_btn: Button = get_node_or_null("Buttons/Continue") as Button


func _ready() -> void:
	var ss: Node = get_node_or_null("/root/SaveSystem")
	if is_instance_valid(continue_btn):
		var has_s: bool = ss != null and bool(ss.call("has_save"))
		continue_btn.visible = has_s
		if has_s:
			var d: Dictionary = ss.call("load_progress") as Dictionary
			continue_btn.text = "Continue (%d Shivrai | Trust %d)" % [int(d.get("coins", 0)), int(d.get("patil_trust", 0))]


func _on_continue_pressed() -> void:
	var ss: Node = get_node_or_null("/root/SaveSystem")
	var st: StringName = &"stage1"
	if ss != null:
		ss.set("restore_pending", true)
		var d: Dictionary = ss.call("load_progress") as Dictionary
		var saved_st: String = String(d.get("stage_id", "stage1"))
		if GameManager.STAGES.has(StringName(saved_st)):
			st = StringName(saved_st)
	GameManager.load_stage(st)


func _on_stage_1_pressed() -> void:
	var ss: Node = get_node_or_null("/root/SaveSystem")
	if ss != null: ss.set("restore_pending", false)
	QuestManager.reset_stage1()
	GameManager.load_stage(&"stage1")


func _on_stage_2_pressed() -> void:
	GameManager.load_stage(&"stage2")


func _on_stage_3_pressed() -> void:
	GameManager.load_stage(&"stage3")


func _on_stage_4_pressed() -> void:
	GameManager.load_stage(&"stage4")
