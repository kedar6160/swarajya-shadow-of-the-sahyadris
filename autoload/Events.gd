extends Node

signal health_changed(current: float, maximum: float)
signal stamina_changed(current: float, maximum: float)
signal objective_changed(text: String)
signal context_prompt_changed(text: String)
signal stage_started(stage_id: StringName)
