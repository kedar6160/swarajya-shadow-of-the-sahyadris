extends Node

const LOHAR_COST_COINS: int = 30
const LOHAR_COST_WOOD: int = 3

var coins: int = 0
var patil_trust: int = 0
var active_quest_id: String = "farm_chores"
var completed_quests: Dictionary[String, bool] = {}
var quest_tasks: Array[Dictionary] = []


func reset_stage1() -> void:
	coins = 0
	patil_trust = 0
	active_quest_id = "farm_chores"
	completed_quests.clear()
	quest_tasks.clear()
	_emit_all()


func _events() -> Node:
	return get_node_or_null("/root/Events")


func add_coins(amount: int) -> void:
	coins = maxi(0, coins + amount)
	if _events() != null: _events().coins_changed.emit(coins)


func spend_coins(amount: int) -> bool:
	if amount < 0 or coins < amount:
		return false
	coins -= amount
	if _events() != null: _events().coins_changed.emit(coins)
	return true


func try_lohar_exchange(player: Node) -> String:
	var ms: Node = player.get_node_or_null("MashalSystem") if is_instance_valid(player) else null
	if ms != null and int(ms.get("wood_count")) >= LOHAR_COST_WOOD:
		ms.call("add_wood", -LOHAR_COST_WOOD)
		return "wood"
	if spend_coins(LOHAR_COST_COINS):
		return "coins"
	return ""


func add_trust(amount: int) -> void:
	patil_trust = clampi(patil_trust + amount, 0, 100)
	if _events() != null: _events().patil_trust_changed.emit(patil_trust)


func set_active_quest(quest_id: String) -> void:
	active_quest_id = quest_id
	_publish_story()


func complete_quest(quest_id: String) -> void:
	completed_quests[quest_id] = true
	_publish_story()
	var ss: Node = get_node_or_null("/root/SaveSystem")
	if ss != null:
		ss.call("save_progress", get_tree())


func is_quest_completed(quest_id: String) -> bool:
	return bool(completed_quests.get(quest_id, false))


func set_story_tasks(tasks: Array[Dictionary]) -> void:
	quest_tasks = tasks
	_publish_story()


func _publish_story() -> void:
	if _events() != null: _events().story_quest_updated.emit(active_quest_id, quest_tasks)


func _emit_all() -> void:
	if _events() != null:
		_events().coins_changed.emit(coins)
		_events().patil_trust_changed.emit(patil_trust)
	_publish_story()
