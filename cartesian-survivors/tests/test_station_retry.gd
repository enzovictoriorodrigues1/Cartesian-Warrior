extends Node

const CHALLENGE_SCRIPT = preload("res://scripts/MimicChallenge.gd")

var reward_granted := false

func _ready() -> void:
	var challenge := CHALLENGE_SCRIPT.new()
	add_child(challenge)
	var station := Sprite2D.new()
	station.add_to_group("math_stations")
	station.add_to_group("map_interactables")
	add_child(station)

	challenge.start_station("coordinates", station, _grant_reward)
	challenge.solutions = [7]
	challenge._submit("3")
	challenge._continue()
	await get_tree().process_frame
	if not is_instance_valid(station) or not station.is_in_group("math_stations") or reward_granted:
		_fail("A wrong answer must keep the station available for another attempt")
		return

	challenge.start_station("coordinates", station, _grant_reward)
	challenge.solutions = [7]
	challenge._submit("7")
	challenge._continue()
	await get_tree().process_frame
	if is_instance_valid(station) or not reward_granted:
		_fail("A correct retry must consume the station and release its reward")
		return

	print("PASS: station retry progression")
	get_tree().quit(0)

func _grant_reward() -> void:
	reward_granted = true

func _fail(message: String) -> void:
	push_error(message)
	get_tree().paused = false
	get_tree().quit(1)
