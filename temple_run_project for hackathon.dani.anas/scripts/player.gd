extends CharacterBody3D

var SPEED: float = 5.5
const MAX_SPEED: float = 9.0
const SPEED_INCREASE: float = 0.5
const SPEED_DISTANCE_INTERVAL: float = 400.0

const SIDE_SPEED = 3.0
const JUMP_VELOCITY = 5.0
const GRAVITY = 14.0
const FALL_LIMIT = -10.0

# TURN SETTINGS
const TURN_DELAY = 0.05

# CROUCH SETTINGS
const CAMERA_RETURN_DELAY = 0.1
const CAMERA_MOVE_SPEED = 8.0
const CAMERA_DOWN_DISTANCE = 0.8
const CROUCH_HEIGHT_RATIO = 0.5
const CROUCH_DURATION = 0.8

@export var player_camera: Camera3D
@export var player_collision: CollisionShape3D
@export var platform_spawner: Node3D

var distance_travelled: float = 0.0
var move_direction := Vector3(-1, 0, 0)

var is_turning = false
var turn_cooldown = false
var is_crouching = false
var camera_return_timer = 0.0
var crouch_timer = 0.0

var original_camera_position := Vector3.ZERO
var target_camera_position := Vector3.ZERO
var original_collision_position := Vector3.ZERO
var original_capsule_height = 0.0
var original_box_height = 0.0
var collision_shape_type = ""


func set_key(action: String, key: Key) -> void:
 if not InputMap.has_action(action):
  InputMap.add_action(action)
 InputMap.action_erase_events(action)
 var event := InputEventKey.new()
 event.keycode = key
 InputMap.action_add_event(action, event)


func _ready() -> void:
 set_key("jump", KEY_SPACE)
 set_key("crouch", KEY_ALT)

 if is_instance_valid(player_camera):
  original_camera_position = player_camera.position
  target_camera_position = original_camera_position
 else:
  push_warning("Assign Player Camera in the Player Inspector.")

 if not is_instance_valid(player_collision) or player_collision.shape == null:
  push_warning("Assign Player Collision (with a shape) in the Player Inspector.")
  return

 original_collision_position = player_collision.position
 player_collision.shape = player_collision.shape.duplicate()

 if player_collision.shape is CapsuleShape3D:
  collision_shape_type = "capsule"
  original_capsule_height = (player_collision.shape as CapsuleShape3D).height
 elif player_collision.shape is BoxShape3D:
  collision_shape_type = "box"
  original_box_height = (player_collision.shape as BoxShape3D).size.y
 else:
  push_warning("Crouching supports CapsuleShape3D or BoxShape3D.")


func _process(delta: float) -> void:
 if not is_crouching and camera_return_timer > 0.0:
  camera_return_timer -= delta
  if camera_return_timer <= 0.0:
   target_camera_position = original_camera_position

 if is_instance_valid(player_camera):
  player_camera.position = player_camera.position.lerp(
   target_camera_position,
   clampf(CAMERA_MOVE_SPEED * delta, 0.0, 1.0)
  )


func _physics_process(delta: float) -> void:
 # Restart if the player falls off the track.
 if global_position.y < FALL_LIMIT:
  DeathBoard.open(get_tree())
  return

 if Input.is_action_just_pressed("crouch") and not is_crouching:
  start_crouching()
  crouch_timer = CROUCH_DURATION

 if is_crouching:
  crouch_timer -= delta
  if crouch_timer <= 0.0:
   stop_crouching()

 if not is_on_floor():
  velocity.y -= GRAVITY * delta
 else:
  velocity.y = 0.0

 if Input.is_action_just_pressed("jump") and is_on_floor():
  if is_crouching:
   stop_crouching()
  velocity.y = JUMP_VELOCITY

 if not is_turning and not turn_cooldown:
  if Input.is_action_just_pressed("ui_right"):
   if is_near_corner():request_turn(true)
  elif Input.is_action_just_pressed("ui_left"):
   if is_near_corner():request_turn(false)

 update_player_speed()

 velocity.x = move_direction.x * SPEED
 velocity.z = move_direction.z * SPEED

 var right_direction = move_direction.cross(Vector3.UP).normalized()

 # Arrows move sideways only while pressed (paused during a turn).
 if not is_turning and not turn_cooldown:
  var side := Input.get_axis("ui_left", "ui_right")
  velocity.x += right_direction.x * SIDE_SPEED * side
  velocity.z += right_direction.z * SIDE_SPEED * side

 move_and_slide()

 distance_travelled += Vector2(velocity.x, velocity.z).length() * delta


func update_player_speed() -> void:
 var speed_increases: int = int(distance_travelled / SPEED_DISTANCE_INTERVAL)
 SPEED = minf(5.5 + speed_increases * SPEED_INCREASE, MAX_SPEED)


func is_near_corner() -> bool:
 for corner in get_tree().get_nodes_in_group("corner_platform"):
  var area := corner.get_node_or_null("TurnArea") as Area3D
  if area == null:
   push_warning("Add a TurnArea (Area3D) to both corner scenes.")
   continue

  # Each area allows only one turn.
  if area.overlaps_body(self) and not area.has_meta("used"):
   area.set_meta("used", true)
   return true

 return false


func request_turn(turn_right: bool) -> void:
 if is_turning or turn_cooldown:
  return

 is_turning = true
 turn_cooldown = true

 await get_tree().create_timer(TURN_DELAY).timeout

 if not is_inside_tree():
  return

 var turn_angle = deg_to_rad(-90.0 if turn_right else 90.0)
 move_direction = move_direction.rotated(Vector3.UP, turn_angle).round().normalized()
 rotation.y += turn_angle
 is_turning = false

 turn_cooldown = false


func start_crouching() -> void:
 is_crouching = true
 camera_return_timer = 0.0
 target_camera_position = original_camera_position + Vector3(0.0, -CAMERA_DOWN_DISTANCE, 0.0)

 if not is_instance_valid(player_collision):
  return

 if collision_shape_type == "capsule":
  var capsule := player_collision.shape as CapsuleShape3D
  var new_height = maxf(capsule.radius * 2.0, original_capsule_height * CROUCH_HEIGHT_RATIO)
  player_collision.position.y = (
   original_collision_position.y - (original_capsule_height - new_height) / 2.0
  )
  capsule.height = new_height
 elif collision_shape_type == "box":
  var box := player_collision.shape as BoxShape3D
  var new_height = original_box_height * CROUCH_HEIGHT_RATIO
  player_collision.position.y = (
   original_collision_position.y - (original_box_height - new_height) / 2.0
  )
  var new_size = box.size
  new_size.y = new_height
  box.size = new_size


func stop_crouching() -> void:
 is_crouching = false
 crouch_timer = 0.0

 if is_instance_valid(player_collision):
  player_collision.position = original_collision_position

  if collision_shape_type == "capsule":
   (player_collision.shape as CapsuleShape3D).height = original_capsule_height
  elif collision_shape_type == "box":
   var box := player_collision.shape as BoxShape3D
   var restored_size = box.size
   restored_size.y = original_box_height
   box.size = restored_size

 camera_return_timer = CAMERA_RETURN_DELAY
