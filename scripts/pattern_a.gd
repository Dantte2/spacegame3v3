extends Node2D

# ====================
# EXPORTS
# ====================
@export var missile_scene: PackedScene
@export var laser_scene: PackedScene

@export var missile_count: int = 6
@export var missile_delay: float = 0.2

@export var laser_waves: int = 3
@export var lasers_per_wave: int = 15         # number of columns
@export var laser_warning_time: float = 0.5
@export var laser_duration: float = 2.0
@export var laser_wave_delay: float = 0.3

@export var pattern_a_move_speed: float = 900.0

# Instead of $ paths, assign these in inspector
@export var missile_spawns: Array[Node2D]
@export var muzzle_flash: AnimatedSprite2D
@export var boss_node: NodePath  # CharacterBody2D

# ====================
# INTERNAL
# ====================
var alternate_wave: bool = false  # for alternating gaps

# ====================
# MAIN PATTERN ENTRY
# ====================
func start_pattern(player: Node2D) -> void:
    if not boss_node:
        push_error("PatternA: boss_node not set!")
        return
    var boss = get_node(boss_node)

    # Move boss to middle Y
    var middle_y = 500.0
    await move_boss_to_y(boss, middle_y)

    # Fire missiles first
    await fire_missiles(player)

    # Fire laser waves
    await fire_lasers(player)

# ====================
# BOSS MOVEMENT
# ====================
func move_boss_to_y(boss: Node2D, target_y: float) -> void:
    var start_y = boss.global_position.y
    var distance = abs(target_y - start_y)
    if distance < 1.0:
        return

    var t := 0.0
    var duration: float = distance / pattern_a_move_speed

    while t < 1.0:
        t += get_process_delta_time() / duration
        t = min(t, 1.0)
        boss.global_position.y = lerp(start_y, target_y, t)
        await get_tree().process_frame

# ====================
# MISSILE ATTACK
# ====================
func fire_missiles(player: Node2D) -> void:
    if missile_scene == null or missile_spawns.size() == 0:
        push_error("PatternA: missile_scene or missile_spawns not set!")
        return

    for i in range(missile_count):
        var spawn = missile_spawns[i % missile_spawns.size()]
        var missile = missile_scene.instantiate()
        missile.global_position = spawn.global_position
        missile.global_rotation = -PI / 2
        if missile.has_method("set_target"):
            missile.set_target(player)
        get_tree().current_scene.add_child(missile)

        if muzzle_flash:
            var flash = muzzle_flash.duplicate()
            flash.global_position = spawn.global_position
            flash.visible = true
            get_tree().current_scene.add_child(flash)
            flash.play()
            flash.animation_finished.connect(Callable(flash, "queue_free"))

        await get_tree().create_timer(missile_delay).timeout

# ====================
# LASER ATTACK WITH ALTERNATING GAPS
# ====================
func fire_lasers(player: Node2D) -> void:
    if laser_scene == null:
        push_error("PatternA: laser_scene not set!")
        return

    var viewport = get_viewport_rect()
    var column_width = viewport.size.x / lasers_per_wave

    for wave in range(laser_waves):
        # Alternate gaps: odd/even
        var gaps = []
        for i in range(lasers_per_wave):
            if alternate_wave:
                if i % 2 == 1:
                    gaps.append(i)
            else:
                if i % 2 == 0:
                    gaps.append(i)

        alternate_wave = !alternate_wave  # flip for next wave

        # Pick one tracking laser that is not a gap
        var available_columns = []
        for i in range(lasers_per_wave):
            if not i in gaps:
                available_columns.append(i)
        var tracking_index = available_columns[randi() % available_columns.size()]

        # Spawn lasers
        for col in range(lasers_per_wave):
            if col in gaps:
                continue

            var laser = laser_scene.instantiate()
            laser.position.x = player.global_position.x if col == tracking_index else col * column_width + column_width / 2
            laser.position.y = 0
            get_tree().current_scene.add_child(laser)

            if laser.has_method("start_telegraph"):
                laser.start_telegraph(laser_warning_time, laser_duration)

        # Wait for wave duration
        await get_tree().create_timer(laser_warning_time + laser_duration).timeout

        # Delay between waves
        if wave < laser_waves - 1:
            await get_tree().create_timer(laser_wave_delay).timeout
