extends CanvasLayer

@onready var objective_label: Label = $Root/Objective
@onready var prompt_label: Label = $Root/Prompt
@onready var health_bar: ProgressBar = $Root/BottomLeft/Health
@onready var stamina_bar: ProgressBar = $Root/BottomLeft/Stamina
@onready var posture_bar: ProgressBar = $Root/BottomLeft/Posture
@onready var stealth_label: Label = $Root/StealthAlert

var _alerted_guards: Dictionary[Node, bool] = {}


func _ready() -> void:
	Events.objective_changed.connect(_on_objective_changed)
	Events.context_prompt_changed.connect(_on_prompt_changed)
	Events.health_changed.connect(_on_health_changed)
	Events.stamina_changed.connect(_on_stamina_changed)
	Events.posture_changed.connect(_on_posture_changed)
	Events.stealth_alert_changed.connect(_on_stealth_alert_changed)


func _on_objective_changed(text: String) -> void:
	objective_label.text = text


func _on_prompt_changed(text: String) -> void:
	prompt_label.text = text
	prompt_label.visible = not text.is_empty()


func _on_health_changed(current: float, maximum: float) -> void:
	health_bar.max_value = maximum
	health_bar.value = current


func _on_stamina_changed(current: float, maximum: float) -> void:
	stamina_bar.max_value = maximum
	stamina_bar.value = current


func _on_posture_changed(current: float, maximum: float) -> void:
	posture_bar.max_value = maximum
	posture_bar.value = current


func _on_stealth_alert_changed(actor: Node, alerted: bool, text: String) -> void:
	if alerted:
		_alerted_guards[actor] = true
	else:
		_alerted_guards.erase(actor)
	stealth_label.text = text if not _alerted_guards.is_empty() else ""
	stealth_label.visible = not _alerted_guards.is_empty()
