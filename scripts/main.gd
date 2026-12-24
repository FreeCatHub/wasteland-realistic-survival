extends Node3D
## Godot 4 gameplay foundation for Starfall Frontline.
## External models are loaded only from res://assets; no browser CDN or Three.js.

const SPEED := 5.0
var hp := 100
var ammo := 30
var inventory := {"scrap": 8, "crystal": 3, "medkit": 2, "fuel": 1}
var weapons := ["Starfall Rifle", "Shotgun", "Rocket Launcher"]
var weapon_index := 0
var enemies: Array[Node3D] = []

func _ready() -> void:
    _build_world()
    _spawn_enemy(Vector3(8, 0, -8))
    _spawn_enemy(Vector3(-10, 0, -12))

func _physics_process(delta: float) -> void:
    var player := get_node_or_null("Player") as CharacterBody3D
    if player == null: return
    var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
    player.velocity = Vector3(input.x, 0.0, input.y) * SPEED
    player.move_and_slide()
    if Input.is_action_just_pressed("fire"):
        _fire()
    if Input.is_action_just_pressed("open_inventory"):
        _toggle_inventory()

func _build_world() -> void:
    var environment := Environment.new()
    environment.background_mode = Environment.BG_COLOR
    environment.background_color = Color("#9aa8ca")
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color("#c9d4ff")
    environment.ambient_light_energy = 0.7
    $WorldEnvironment.environment = environment

func _spawn_enemy(pos: Vector3) -> void:
    var enemy := Node3D.new()
    enemy.name = "MutantScout"
    enemy.position = pos
    add_child(enemy)
    enemies.append(enemy)

func _fire() -> void:
    if ammo <= 0: return
    ammo -= 1
    # Replace with local weapon animation/audio when licensed assets are added.
    for enemy in enemies:
        if is_instance_valid(enemy) and enemy.position.distance_to($Player.position) < 14.0:
            enemy.queue_free()
            break

func _toggle_inventory() -> void:
    print("Inventory: ", inventory, " weapon: ", weapons[weapon_index])
