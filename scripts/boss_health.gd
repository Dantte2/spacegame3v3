extends Node2D  # Node2D so global_position works

# ====================
# EXPORTS
# ====================
@export var max_health: int = 15000
@export var sniper_threshold: float = 0.6   # 60% health triggers sniper
@export var death_animation_scene: PackedScene

# ====================
# INTERNAL
# ====================
var current_health: int
var sniper_enabled: bool = false
var health_bar: TextureProgressBar  # will find automatically at runtime

# ====================
# READY
# ====================
func _ready():
	current_health = max_health

	# --- AUTO FIND HEALTH BAR ---
	var ui = get_tree().get_current_scene().get_node("UI")  # adjust "UI" to your CanvasLayer name
	if ui:
		health_bar = ui.get_node("BossHealthBar") as TextureProgressBar

	if health_bar:
		health_bar.visible = false  # hide until boss appears
		update_health_bar()

# ====================
# DAMAGE HANDLING
# ====================
func take_damage(amount: int) -> void:
	current_health -= amount
	current_health = clamp(current_health, 0, max_health)

	update_health_bar()

	# Enable sniper if below threshold
	if not sniper_enabled and float(current_health) / max_health <= sniper_threshold:
		sniper_enabled = true

	if current_health <= 0:
		die()

# ====================
# UI UPDATE
# ====================
func update_health_bar():
	if not health_bar:
		return

	# Only show boss health bar if boss is roughly on screen
	var viewport_rect = get_viewport().get_visible_rect()
	health_bar.visible = viewport_rect.has_point(global_position)

	# Update bar value
	var percent = float(current_health) / max_health
	health_bar.value = percent * health_bar.max_value

# ====================
# DEATH
# ====================
func die():
	# Spawn death animation if assigned
	if death_animation_scene:
		var anim = death_animation_scene.instantiate()
		anim.global_position = global_position
		get_tree().current_scene.add_child(anim)

	# Remove the root boss node
	var boss_root = get_parent()  # assume this script is inside Scripts/BossHealth
	while boss_root and not boss_root is CharacterBody2D:
		boss_root = boss_root.get_parent()
	
	if boss_root:
		boss_root.queue_free()
	else:
		queue_free()  # fallback in case hierarchy is weird

	# Hide the health bar
	if health_bar:
		health_bar.visible = false
