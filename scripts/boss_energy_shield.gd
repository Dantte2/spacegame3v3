extends CharacterBody2D

# ====================
# EXPORTS
# ====================
@export var max_health: int = 5000
@export var appear_anim: String = "appear"
@export var loop_anim: String = "loop"
@export var break_anim: String = "break"

# ====================
# NODES
# ====================
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var collision_shape: CollisionShape2D = $CollisionShape2D

# ====================
# INTERNAL
# ====================
var current_health: int
var active: bool = false

# ====================
# READY
# ====================
var shield_bar: TextureProgressBar  # will be found automatically
func _ready():
	current_health = max_health

	# Play appear animation
	sprite.animation = appear_anim
	sprite.frame = 0
	sprite.play()
	sprite.animation_finished.connect(_on_animation_finished)

	# Find the shield bar in main UI automatically
	var ui = get_tree().get_current_scene().get_node("UI")  # adjust if needed
	if ui:
		shield_bar = ui.get_node("BossShieldBar") as TextureProgressBar

	if shield_bar:
		shield_bar.visible = false
		update_shield_bar()



# ====================
# ANIMATION HANDLING
# ====================
func _on_animation_finished():
	if sprite.animation == appear_anim:
		sprite.animation = loop_anim
		sprite.play()
		active = true
	elif sprite.animation == break_anim:
		queue_free()

# ====================
# PUBLIC API
# ====================
func activate():
	current_health = max_health
	sprite.animation = appear_anim
	sprite.play()
	visible = true
	active = false
	update_shield_bar()

func deactivate():
	active = false
	sprite.animation = break_anim
	sprite.play()
	update_shield_bar()

# ====================
# DAMAGE HANDLING
# ====================
func take_damage(amount: int) -> void:
	if not active:
		return

	current_health -= amount
	current_health = clamp(current_health, 0, max_health)
	update_shield_bar()

	if current_health <= 0:
		deactivate()

# ====================
# UI UPDATE
# ====================
func update_shield_bar():
	if not shield_bar:
		return

	shield_bar.visible = active
	shield_bar.value = float(current_health) / max_health * shield_bar.max_value

# ====================
# COLLISION HANDLING
# ====================
func _physics_process(delta: float) -> void:
	if not active:
		return

	# Check for collisions manually
	var collision = move_and_collide(Vector2.ZERO)
	if collision:
		var obj = collision.get_collider()
		if obj and obj.is_in_group("player_bullets"):
			take_damage(1)
			obj.queue_free()
