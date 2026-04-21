extends Node

signal dialogue_started(dialogue_id: String)
signal node_advanced(speaker: String, text: String)
signal choices_presented(choices: Array)
signal event_fired(event_name: String)
signal dialogue_ended(dialogue_id: String)

var _current_dialogue: Dictionary = {}
var _current_node_id: String = ""
var _is_active: bool = false


func start_dialogue(path: String) -> void:
	var file = FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("DialogueManager: could not open file: %s" % path)
		return

	var json = JSON.new()
	var err = json.parse(file.get_as_text())
	file.close()

	if err != OK:
		push_error("DialogueManager: JSON parse error in %s: %s" % [path, json.get_error_message()])
		return

	_current_dialogue = json.get_data()
	_is_active = true
	emit_signal("dialogue_started", _current_dialogue.get("id", ""))
	_go_to_node("start")


func advance(choice_index: int = 0) -> void:
	if not _is_active:
		return

	var node = _get_current_node()
	if node == null:
		return

	var next_id = ""  # untyped so it can receive null from JSON

	if node.has("choices"):
		var choices: Array = node["choices"]
		if choice_index < 0 or choice_index >= choices.size():
			push_error("DialogueManager: invalid choice index %d" % choice_index)
			return
		next_id = choices[choice_index].get("next", "")
	else:
		next_id = node.get("next", "")

	if node.has("event"):
		emit_signal("event_fired", node["event"])

	if next_id == "" or next_id == null:
		_end_dialogue()
	else:
		_go_to_node(next_id)


func is_active() -> bool:
	return _is_active


func _go_to_node(node_id: String) -> void:
	if not _current_dialogue.has("nodes"):
		push_error("DialogueManager: dialogue has no nodes")
		return

	if not _current_dialogue["nodes"].has(node_id):
		push_error("DialogueManager: node '%s' not found" % node_id)
		return

	_current_node_id = node_id
	var node = _get_current_node()

	emit_signal("node_advanced",
		node.get("speaker", ""),
		node.get("text", ""))

	if node.has("choices"):
		emit_signal("choices_presented", node["choices"])


func _get_current_node() -> Dictionary:
	if _current_dialogue.is_empty() or _current_node_id == "":
		return {}
	return _current_dialogue["nodes"].get(_current_node_id, {})


func _end_dialogue() -> void:
	_is_active = false
	var dialogue_id = _current_dialogue.get("id", "")
	_current_dialogue = {}
	_current_node_id = ""
	emit_signal("dialogue_ended", dialogue_id)
