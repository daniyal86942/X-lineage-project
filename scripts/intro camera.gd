extends Camera3D


@export var player: CharacterBody3D
@export var temple: Node3D

@export var start_height: float = 20.0
@export var start_distance: float = 15
@export var front_height: float = 3.0
@export var front_distance: float = 20.0
@export var look_height: float = 4.0

@export var descend_time: float = 3.0
@export var hold_time: float = 0.8
@export var follow_time: float = 1.5


func _ready() -> void:
 if not is_instance_valid(player) or not is_instance_valid(temple):
  push_error("Assign Player and Temple on the IntroCamera.")
  return

 if not player.is_node_ready():
  await player.ready

 # Freeze the player until the intro ends.
 player.set_physics_process(false)

 var game_camera: Camera3D = player.player_camera
 var target := temple.global_position + Vector3.UP * look_height
 var front := temple.global_position + Vector3(-front_distance, front_height, 0)

 # Start high above the temple.
 global_position = temple.global_position + Vector3(-start_distance, start_height, 0)
 look_at(target)
 make_current()

 # Glide down to the front of the temple.
 var descend := create_tween()
 descend.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
 descend.tween_method(
  func(t: float):
   var high := temple.global_position + Vector3(-start_distance, start_height, 0)
   global_position = high.lerp(front, t)
   look_at(target),
  0.0, 1.0, descend_time
 )
 await descend.finished
 await get_tree().create_timer(hold_time).timeout

 # Move smoothly to the normal game camera.
 var from := global_transform
 var follow := create_tween()
 follow.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
 follow.tween_method(
  func(t: float):
   global_transform = from.interpolate_with(game_camera.global_transform, t),
  0.0, 1.0, follow_time
 )
 await follow.finished

 game_camera.make_current()
 player.set_physics_process(true)
