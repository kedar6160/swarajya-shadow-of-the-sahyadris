extends Node

const STAGES: Dictionary = {
	&"stage1": "res://scenes/stages/Stage1_MonsoonTrail.tscn",
	&"stage2": "res://scenes/stages/Stage2_TrainingCamp.tscn",
	&"stage3": "res://scenes/stages/Stage3_FortInfiltration.tscn",
	&"stage4": "res://scenes/stages/Stage4_FortAssault.tscn",
}

var current_stage: StringName = &""


func load_stage(stage_id: StringName) -> void:
	if not STAGES.has(stage_id):
		push_error("Unknown stage: %s" % stage_id)
		return
	current_stage = stage_id
	get_tree().change_scene_to_file(STAGES[stage_id])
	Events.stage_started.emit(stage_id)
