extends Node3D

@export var player: Node3D
@export var hide_distance: float = 0.5


func _process(_delta: float) -> void:
 if is_instance_valid(player) and global_position.distance_to(player.global_position) > hide_distance:
  queue_free()
