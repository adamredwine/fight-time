extends Node

## Autoload: CutsceneManager
##
## Owns a top-level CanvasLayer into which all cutscenes are instantiated.
## Call play(scene_path) to start a cutscene. Connect cutscene_finished to
## respond when it ends. Call skip() to jump to the end early.
##
## BattleSequence and future scene coordinators listen to cutscene_finished.
## CutsceneManager itself has no knowledge of game flow.

signal cutscene_finished

var _canvas_layer: CanvasLayer
var _active_cutscene: CutsceneBase


func _ready() -> void:
	_canvas_layer = CanvasLayer.new()
	_canvas_layer.layer = 10        # above dialogue (DialogueBox uses default layer)
	add_child(_canvas_layer)


func play(scene_path: String) -> void:
	if scene_path == "":
		push_error("CutsceneManager.play: called with empty path")
		return

	var packed := load(scene_path) as PackedScene
	if packed == null:
		push_error("CutsceneManager.play: could not load scene: " + scene_path)
		# Emit finished so callers are not left waiting.
		cutscene_finished.emit()
		return

	_active_cutscene = packed.instantiate() as CutsceneBase
	if _active_cutscene == null:
		push_error("CutsceneManager.play: scene root is not a CutsceneBase: " + scene_path)
		cutscene_finished.emit()
		return

	_canvas_layer.add_child(_active_cutscene)
	_active_cutscene.finished.connect(_on_cutscene_finished, CONNECT_ONE_SHOT)
	_active_cutscene.play()


func skip() -> void:
	if is_instance_valid(_active_cutscene):
		_active_cutscene.skip()


func _on_cutscene_finished() -> void:
	if is_instance_valid(_active_cutscene):
		_active_cutscene.queue_free()
		_active_cutscene = null
	cutscene_finished.emit()
