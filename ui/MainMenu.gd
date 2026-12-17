extends Control


func _on_stage_1_pressed() -> void:
	GameManager.load_stage(&"stage1")


func _on_stage_2_pressed() -> void:
	GameManager.load_stage(&"stage2")


func _on_stage_3_pressed() -> void:
	GameManager.load_stage(&"stage3")


func _on_stage_4_pressed() -> void:
	GameManager.load_stage(&"stage4")
