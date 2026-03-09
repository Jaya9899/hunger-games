extends CharacterBody3D
class_name Player
@export var player_id : int = 0
@export var is_local_player : bool = false
@export var role : String = "electrician"  # Set role per player: "jammer", "alchemist", "hunter", etc.
@export var move_speed : float = 354.0
@export var jump_velocity : float = 1000.0
@export var noise_on_move : float = 0.1
@export var mouse_sensitivity : float = 0.003

var inventory : Inventory
var is_alive := true

@onready var state_machine : PlayerState = $PlayerState
@onready var camera : Camera3D = $Camera3D

# =========================
# SIGNALS
# =========================
signal action_requested(player_id, action_type, data)
signal player_eliminated(player_id)

# =========================
# LIFECYCLE
# =========================
func _ready():
	inventory = Inventory.new()
	GameManager.register_player(self)
	GameManager.player_eliminated.connect(_on_eliminated)

	# Ensure physics uses world UP
	up_direction = Vector3.UP
	if is_local_player:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		camera.current = true
	else:
		camera.current = false

func _input(event):
	if not is_local_player:  # ADD THIS
		return
	# Only rotate when mouse is captured (not while a minigame UI is open)
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return

	if event is InputEventMouseMotion and is_alive:
		# Rotate player horizontally (Yaw)
		rotate_y(-event.relative.x * mouse_sensitivity)

		# Rotate camera vertically (Pitch)
		camera.rotate_x(-event.relative.y * mouse_sensitivity)
		camera.rotation.x = clamp(camera.rotation.x, deg_to_rad(-85), deg_to_rad(85))
		
		# Ensure no roll/tilt on the player body
		rotation.z = 0
		rotation.x = 0
		
		# Ensure camera only has pitch
		camera.rotation.y = 0
		camera.rotation.z = 0

	if event.is_action_pressed("ui_cancel"):
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _physics_process(delta):
	if not is_player_alive():
		return

	# Apply Gravity
	if not is_on_floor():
			velocity.y -= 45.0
	else:
			velocity.y = -0.1

	# Jump
	if is_local_player and Input.is_action_just_pressed("jump"):
		velocity.y = jump_velocity
		velocity.z +=  45.0

	handle_movement()

	# Ensure we stay above the ground (safety check)
	if global_position.y < 0.1 and velocity.y <= 0:
		global_position.y = 0.1
		velocity.y = 0

	move_and_slide()

# =========================
# MOVEMENT
# =========================
func handle_movement():
	if not is_local_player:  # ADD THIS
		return
	if get_state_machine().get_state() == PlayerState.States.INTERACTING:
		return

	var input_dir = Input.get_vector("move_left", "move_right", "move_forward", "move_backward")

	var cam_basis = camera.global_transform.basis
	var forward = -cam_basis.z
	var right = cam_basis.x

	forward.y = 0
	right.y = 0
	forward = forward.normalized()
	right = right.normalized()

	var direction = (forward * -input_dir.y + right * input_dir.x).normalized()

	if direction.length() > 0:
		move(direction)
	else:
		stop_movement()

func move(direction : Vector3):
	if get_state_machine().get_state() == PlayerState.States.DEAD:
		return

	get_state_machine().set_state(PlayerState.States.MOVING)

	# Set horizontal velocity
	velocity.x = direction.x * move_speed
	velocity.z = direction.z * move_speed

	if noise_on_move > 0:
		GameManager.emit_noise(player_id, global_position, noise_on_move)

func stop_movement():
	if get_state_machine().get_state() != PlayerState.States.DEAD:
		get_state_machine().set_state(PlayerState.States.IDLE)

	# Only stop horizontal movement
	velocity.x = 0
	velocity.z = 0
# =========================
# ACTION REQUESTS
# =========================
func request_collect(item):
	if get_state_machine().get_state() == PlayerState.States.DEAD:
		return
	
	emit_signal("action_requested", player_id, "COLLECT", item)

func request_interact(target):
	if get_state_machine().get_state() == PlayerState.States.DEAD:
		return
	
	get_state_machine().set_state(PlayerState.States.INTERACTING)
	emit_signal("action_requested", player_id, "INTERACT", target)

func request_snatch(target_player):
	if get_state_machine().get_state() == PlayerState.States.DEAD:
		return
	
	emit_signal("action_requested", player_id, "SNATCH", target_player)

func request_kill(target_player):
	if get_state_machine().get_state() == PlayerState.States.DEAD:
		return
	
	emit_signal("action_requested", player_id, "KILL", target_player)

func request_hide():
	if get_state_machine().get_state() == PlayerState.States.DEAD:
		return
	
	get_state_machine().set_state(PlayerState.States.HIDING)
	emit_signal("action_requested", player_id, "HIDE", null)

# =========================
# INVENTORY INTERFACE
# =========================
func add_item(item_type : String):
	inventory.add_item(item_type)

func remove_item(item_type : String):
	inventory.remove_item(item_type)

func has_required_items(required_list : Array) -> bool:
	return inventory.has_required_items(required_list)

func get_inventory() -> Inventory:
	return inventory

# =========================
# STATE HELPERS
# =========================
func get_state_machine():
	if not state_machine:
		state_machine = get_node_or_null("PlayerState")
		if not state_machine:
			state_machine = PlayerState.new()
			state_machine.name = "PlayerState"
			add_child(state_machine)
	return state_machine

func set_state(new_state : String):
	var sm = get_state_machine()
	match new_state:
		"HIDDEN":
			sm.set_state(PlayerState.States.HIDING)
		
		"EXPOSED":
			sm.force_exposed()


# =========================
# ROLE
# =========================
func get_role() -> String:
	return role

func is_player_alive() -> bool:
	return get_state_machine().get_state() != PlayerState.States.DEAD

# =========================
# ELIMINATION
# =========================
func eliminate(reason := "UNKNOWN"):
	if get_state_machine().get_state() == PlayerState.States.DEAD:
		return
	
	get_state_machine().force_dead()
	is_alive = false
	
	emit_signal("player_eliminated", player_id)

func _on_eliminated(id):
	if id == player_id:
		eliminate()
