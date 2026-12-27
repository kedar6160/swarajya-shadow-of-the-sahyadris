extends Node

signal health_changed(current: float, maximum: float)
signal stamina_changed(current: float, maximum: float)
signal posture_changed(current: float, maximum: float)
signal combat_stats_changed(actor: Node, health: float, posture: float, stamina: float)
signal stealth_alert_changed(actor: Node, alerted: bool, text: String)
signal objective_changed(text: String)
signal context_prompt_changed(text: String)
signal region_changed(text: String)
signal stage_started(stage_id: StringName)
