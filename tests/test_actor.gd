extends Node

## Minimal actor double used by the harvestable regression tests.

var equipped_tool_type: StringName = &""
var last_message: String = ""


func set_equipped_tool_type(tool_type: StringName) -> void:
	equipped_tool_type = tool_type


func get_equipped_tool_type() -> StringName:
	return equipped_tool_type


func show_message(message: String) -> void:
	last_message = message
