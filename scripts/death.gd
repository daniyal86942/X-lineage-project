extends Area3D


func _physics_process(_delta: float) -> void:
 for body in get_overlapping_bodies():
  if not body is CharacterBody3D:
   continue
  # Allow the player to crouch underneath.
  if body.get("is_crouching") == true:
   continue

  DeathBoard.open(get_tree())
  return
