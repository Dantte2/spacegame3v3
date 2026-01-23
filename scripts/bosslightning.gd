extends Area2D

@export var animated_sprite: AnimatedSprite2D

func _ready() -> void:
    # If the sprite wasn't assigned in the inspector, try to get it automatically
    if animated_sprite == null:
        animated_sprite = $AnimatedSprite2D
        if animated_sprite == null:
            push_error("LightningStrike: AnimatedSprite2D not found!")
            return

    # Play the warning animation first
    animated_sprite.animation = "warning"
    animated_sprite.play()

    # Wait for warning animation to finish
    await animated_sprite.animation_finished

    # Play the bolt animation
    animated_sprite.animation = "bolt"
    animated_sprite.play()

    # Wait for bolt animation to finish
    await animated_sprite.animation_finished

    # Done, remove the lightning strike from the scene
    queue_free()
