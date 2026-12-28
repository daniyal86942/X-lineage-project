extends Node3D

@export var player: CharacterBody3D
@export var hide_distance: float = 20.0

var start_position: Vector3


func _ready() -> void:
 if player == null:
  push_error("Assign Player on the temple!")
  set_process(false)
  return
 start_position = player.global_position


func _process(_delta: float) -> void:
 var distance := start_position.distance_to(player.global_position)
 if Engine.get_process_frames() % 60 == 0:
  print("Player distance: ", distance)

 if distance > hide_distance:
  print("DELETING TEMPLE")
  queue_free()
