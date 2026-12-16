extends CharacterBody3D

var SPEED = 5.0
const JUMP_VELOCITY = 2.5
const SENS = 0.001

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

@onready var neck := $Neck
@onready var camera := $Neck/Camera3D

var rotating := false

var playerLocked: Node3D = null
var lock: bool = false
var pending_raycast: bool = false

func move_player_start(pos):
	global_position = pos
	global_position.y += 10
	global_position.x = - 10
	var dir = (pos - camera.global_transform.origin).normalized()

	# Get yaw (rotation around Y axis)
	var yaw = atan2(dir.x, dir.z)

	# Get pitch (rotation around X axis)
	var pitch = asin(dir.y)

	# Apply to your neck/camera
	neck.rotation.y = yaw + PI
	camera.rotation.x = pitch
	

func raycastInteraction():
	var mouse_pos = get_viewport().get_mouse_position()
	var ray_origin = camera.project_ray_origin(mouse_pos)
	var ray_dir = camera.project_ray_normal(mouse_pos)
	
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(ray_origin, ray_origin + ray_dir * 1000)
	query.collision_mask = 2
	
	var result = space_state.intersect_ray(query)
	if result:
		var collider = result.collider
		if collider.has_method("objectPressed"):
			collider.call("objectPressed")


func lock_player(player):
	lock = true
	playerLocked = player
	position = player.position

	# Calculate direction from camera to target
	var dir = (player.global_transform.origin - camera.global_transform.origin).normalized()

	# Get yaw (rotation around Y axis)
	var yaw = atan2(dir.x, dir.z)

	# Get pitch (rotation around X axis)
	var pitch = asin(dir.y)

	# Apply to your neck/camera
	neck.rotation.y = yaw + PI
	camera.rotation.x = pitch
	
	
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("leftclick"):
		pending_raycast = true


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			if event.pressed:
				Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
				rotating = true
			else:
				Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
				rotating = false
	
	elif event is InputEventMouseMotion and rotating:
		neck.rotate_y(-event.relative.x * SENS)
		camera.rotate_x(-event.relative.y * SENS)
		camera.rotation.x = clamp(camera.rotation.x, deg_to_rad(-90), deg_to_rad(90))
	
	if event is InputEventMouseButton and (event.button_index == MOUSE_BUTTON_WHEEL_DOWN or event.button_index == MOUSE_BUTTON_WHEEL_UP):
		SPEED += int(event.button_index == MOUSE_BUTTON_WHEEL_UP)
		SPEED -= int(event.button_index == MOUSE_BUTTON_WHEEL_DOWN)
		SPEED = clamp(SPEED, 5, 100)

func _physics_process(delta: float) -> void:
	# Optional gravity (if you want to float freely, disable this)
	# if not is_on_floor():
	#     velocity.y -= gravity * delta

	if Input.is_action_just_pressed("ui_accept") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	var input_dir = Input.get_vector("left", "right", "forward", "back")
	
	var up_down = Input.get_vector("Ctrl", "Space", "Ctrl", "Space")
	if up_down.x > 0:
		up_down = 1
	elif up_down.x < 0:
		up_down = -1
	else:
		up_down = 0
		
	var direction = (camera.global_transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	
	if pending_raycast:
		pending_raycast = false
		raycastInteraction()

	if direction:
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
		velocity.y = direction.y * SPEED + (0.5 * up_down * SPEED)
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)
		velocity.y = move_toward(velocity.y, 0, SPEED) + (0.5 * up_down * SPEED)
		velocity.z = move_toward(velocity.z, 0, SPEED)

	move_and_slide()

func _process(delta: float) -> void:
	if lock:
		if is_instance_valid(playerLocked):
			position = playerLocked.position
		else:
			lock = false
			playerLocked = null


func unlock():
	lock = false


func _ready():
	SignalBus.unlock_player.connect(unlock)
	SignalBus.lock_player.connect(lock_player)
	SignalBus.player_start.connect(move_player_start)
