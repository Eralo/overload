extends CharacterBody3D


#|-----------------|
#movement
var speed = 5.0
var sprintCoef = 2.
@export var acceleration = 25.0
#camera movement
@export var lookSensibility = .005
@export var bobFrequency := 8.0
@export var bobAmount := 0.0
@export var bobSmoothness := 12.0
# Camera roll
@export var walkRollAmount := 0.012
@export var sprintRollAmount := 0.035
@export var rollFrequencyCoef := 0.5
@export var rollCurve := 2
@export var rollSmoothness := 10.0
@export var walkImpactAmount := 0.002
@export var sprintImpactAmount := 0.008
@export var impactSharpness := 10.0
# Camera inertia
@export var maxLookSpeed := deg_to_rad(220.0)
@export var lookAcceleration := 28.0
@export var lookDeceleration := 16.0
# Hand tremor
@export var tremorAmount := 0.001
@export var tremorSpeed := 5.0
@export var tremorIrregularity := 0.5
#|-----------------|
@onready var head: Node3D = $head
@onready var holder: Node3D = $head/holder
@onready var pivot: Node3D = $head/holder/pivot
@onready var camera: Camera3D = $head/holder/pivot/Camera3D
#|-----------------|
var camera_roll := 0.
var bobTime := 0.
var tremorTime := 0.
var holderBasePosition: Vector3
# Mouvement de souris accumulé depuis la dernière frame
var lookInput := Vector2.ZERO
# Vitesse angulaire actuelle de la caméra
var lookVelocity := Vector2.ZERO
#|-----------------|

func _ready():
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	holderBasePosition = holder.position

func _unhandled_input(event):
	if event is InputEventMouseMotion \
	and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:

		lookInput += event.relative

	if Input.is_action_pressed("menu"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	if event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _process(delta: float) -> void:
	updateCameraLook(delta)
	
#|-----------------|


func _physics_process(delta: float) -> void:
	# Gravity
	if not is_on_floor():
		velocity += get_gravity() * delta


	# -------------------------
	# Movement
	# -------------------------

	var inputDir := Input.get_vector(
		"move_left",
		"move_right",
		"move_up",
		"move_down"
	)

	# Le déplacement suit uniquement la rotation horizontale de head.
	var direction := (
		head.transform.basis
		* Vector3(inputDir.x, 0.0, inputDir.y)
	).normalized()

	var targetVelocity := Vector3.ZERO

	if Input.is_action_pressed("sprint"):
		targetVelocity = direction * speed * sprintCoef
	else:
		targetVelocity = direction * speed

	var horizontalVelocity := Vector3(
		velocity.x,
		0.0,
		velocity.z
	)

	horizontalVelocity = horizontalVelocity.move_toward(
		targetVelocity,
		acceleration * delta
	)

	velocity.x = horizontalVelocity.x
	velocity.z = horizontalVelocity.z


	# -------------------------
	# Tremor
	# -------------------------

	tremorTime += delta * tremorSpeed

	var tremorX := (
		sin(tremorTime)
		+ sin(tremorTime * 1.73) * tremorIrregularity
	) * tremorAmount * 0.05

	var tremorY := (
		cos(tremorTime * 0.91)
		+ sin(tremorTime * 2.21) * tremorIrregularity
	) * tremorAmount * 0.05

	var tremorZ := (
		sin(tremorTime * 1.37)
		+ cos(tremorTime * 0.67) * tremorIrregularity
	) * tremorAmount * 0.0001

	# IMPORTANT :
	# on assigne le tremor au lieu de l'accumuler avec +=
	holder.rotation.x = tremorX
	holder.rotation.y = tremorY


	# -------------------------
	# Walking bob + roll
	# -------------------------

	var horizontalSpeed := Vector2(
		velocity.x,
		velocity.z
	).length()

	if is_on_floor() and horizontalSpeed > 0.1:
		bobTime += delta * bobFrequency

		var bob := sin(bobTime) * bobAmount

		holder.position.y = lerp(
			holder.position.y,
			holderBasePosition.y + bob,
			1.0 - exp(-bobSmoothness * delta)
		)


		# Roll différent en sprint
		var rollAmount := walkRollAmount
		var impactAmount := walkImpactAmount

		if Input.is_action_pressed("sprint"):
			rollAmount = sprintRollAmount
			impactAmount = sprintImpactAmount


		# Oscillation principale du roll
		var phase := bobTime * rollFrequencyCoef
		var rawRoll := sin(phase)

		var baseRoll = (
			sign(rawRoll)
			* pow(abs(rawRoll), rollCurve)
			* rollAmount
		)


		# Petit impact plus brutal aux extrémités
		var edge = abs(rawRoll)
		var impactStrength := pow(edge, impactSharpness)

		var impact = (
			sign(rawRoll)
			* impactStrength
			* impactAmount
		)


		# Roll de marche + tremblement
		var targetRoll = baseRoll + impact + tremorZ

		holder.rotation.z = lerp(
			holder.rotation.z,
			targetRoll,
			1.0 - exp(-rollSmoothness * delta)
		)

	else:
		# Retour progressif à la hauteur normale
		holder.position.y = lerp(
			holder.position.y,
			holderBasePosition.y,
			1.0 - exp(-12.0 * delta)
		)

		# On conserve seulement le tremblement quand immobile
		holder.rotation.z = lerp(
			holder.rotation.z,
			tremorZ,
			1.0 - exp(-10.0 * delta)
		)


	move_and_slide()


func updateCameraLook(delta: float) -> void:
	# Transforme le déplacement de souris reçu cette frame
	# en vitesse angulaire souhaitée.
	var targetVelocity := Vector2(
		-lookInput.x * lookSensibility / delta, # Yaw
		-lookInput.y * lookSensibility / delta  # Pitch
	)

	# Le mouvement a été consommé.
	lookInput = Vector2.ZERO


	# Empêche les gros coups de souris de produire
	# une rotation instantanée énorme.
	targetVelocity.x = clamp(
		targetVelocity.x,
		-maxLookSpeed,
		maxLookSpeed
	)

	targetVelocity.y = clamp(
		targetVelocity.y,
		-maxLookSpeed,
		maxLookSpeed
	)


	# Si la souris bouge :
	# on accélère vers la vitesse demandée.
	#
	# Sinon :
	# on laisse la caméra décélérer progressivement.
	var smoothing := lookAcceleration

	if targetVelocity.is_zero_approx():
		smoothing = lookDeceleration

	lookVelocity = lookVelocity.lerp(
		targetVelocity,
		1.0 - exp(-smoothing * delta)
	)


	# La vitesse produit maintenant réellement la rotation.
	head.rotate_y(lookVelocity.x * delta)
	pivot.rotate_x(lookVelocity.y * delta)


	# Limite verticale
	var unclampedPitch := pivot.rotation.x

	pivot.rotation.x = clamp(
		pivot.rotation.x,
		deg_to_rad(-80.0),
		deg_to_rad(80.0)
	)

	# Ne laisse pas de vitesse s'accumuler contre la limite.
	if not is_equal_approx(unclampedPitch, pivot.rotation.x):
		lookVelocity.y = 0.0
