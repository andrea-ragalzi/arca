extends ArcaInteractionPoint

@export var command: StringName
@export var setting: int
@export var refusal_text: String


func get_prompt(room: Node) -> String:
	return action_text if room.station_command_available(command, setting) else refusal_text


func interact(room: Node) -> bool:
	return room.use_station_command(command, setting)
