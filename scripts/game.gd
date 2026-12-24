extends Node3D
## 星尘防线：Godot 4 第一章运行框架
## 所有外部模型和音频从 res://assets 加载；当前仓库不依赖 Three.js。

signal hud_changed
signal message_changed(text: String)

const PLAYER_SPEED := 5.5
const ENEMY_SPEED := 1.8
var hp := 100
var ammo := 30
var wave := 1
var objective := "清除废墟中的敌人"
var weapon_index := 0
var weapons := [{"name":"星尘步枪", "damage":1, "cooldown":0.20}, {"name":"霰弹枪", "damage":3, "cooldown":0.65}, {"name":"天穹火箭炮", "damage":8, "cooldown":1.2}]
var inventory := {"废料":8, "晶体":3, "医疗包":2, "燃料":1, "弹药":30}
var enemies: Array[Node3D] = []
var last_shot := -10.0
var mission_cleared := false
var glb_enemy_scene: PackedScene

@onready var player: CharacterBody3D = $Player
@onready var camera: Camera3D = $Player/Camera3D

func _ready() -> void:
    if ResourceLoader.exists("res://assets/Soldier.glb"):
        glb_enemy_scene = load("res://assets/Soldier.glb")
    _setup_environment()
    _build_local_wasteland()
    _spawn_wave()
    message_changed.emit("星尘小队，先清除废墟，再回基地合成装备")
    hud_changed.emit()

func _physics_process(delta: float) -> void:
    if not is_instance_valid(player): return
    var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
    player.velocity = Vector3(input.x, 0.0, input.y) * PLAYER_SPEED
    player.move_and_slide()
    player.position.x = clamp(player.position.x, -34.0, 34.0)
    player.position.z = clamp(player.position.z, -34.0, 34.0)
    if Input.is_action_just_pressed("fire"): fire()
    if Input.is_action_just_pressed("interact"): collect_supplies()
    if Input.is_action_just_pressed("open_inventory"): toggle_inventory()
    if Input.is_key_pressed(KEY_Q):
        if not get_meta("q_held", false): switch_weapon()
        set_meta("q_held", true)
    else:
        set_meta("q_held", false)
    if Input.is_key_pressed(KEY_C):
        if not get_meta("c_held", false): craft_ammo()
        set_meta("c_held", true)
    else:
        set_meta("c_held", false)
    for enemy in enemies:
        _update_enemy(enemy, delta)
    if enemies.is_empty() and not mission_cleared:
        mission_cleared = true
        objective = "回到基地，按 I 查看背包，按 C 合成"
        message_changed.emit("区域已清理！基地开放，按 C 合成资源")
    hud_changed.emit()

func fire() -> void:
    var now := Time.get_ticks_msec() / 1000.0
    var weapon: Dictionary = weapons[weapon_index]
    if now - last_shot < float(weapon.cooldown): return
    if ammo <= 0:
        message_changed.emit("弹药不足，按 E 搜索废墟")
        return
    last_shot = now
    ammo -= 1
    inventory["弹药"] = max(0, int(inventory["弹药"]) - 1)
    var target: Node3D = null
    var best := 12.0
    for enemy in enemies:
        if is_instance_valid(enemy):
            var distance := player.global_position.distance_to(enemy.global_position)
            if distance < best:
                target = enemy
                best = distance
    if target:
        target.set_meta("hp", int(target.get_meta("hp")) - int(weapon.damage))
        message_changed.emit("命中：" + str(weapon.name))
        if int(target.get_meta("hp")) <= 0:
            enemies.erase(target)
            target.queue_free()
            inventory["废料"] += 1
    else:
        message_changed.emit("射击：" + str(weapon.name))

func switch_weapon() -> void:
    weapon_index = (weapon_index + 1) % weapons.size()
    message_changed.emit("装备：" + str(weapons[weapon_index].name))

func collect_supplies() -> void:
    inventory["废料"] += 2
    inventory["晶体"] += 1
    message_changed.emit("搜索废墟：获得废料 ×2、晶体 ×1")

func craft_ammo() -> void:
    if inventory["废料"] >= 2 and inventory["晶体"] >= 1:
        inventory["废料"] -= 2; inventory["晶体"] -= 1; inventory["弹药"] += 10; ammo += 10
        message_changed.emit("合成成功：弹药 ×10")
    else: message_changed.emit("材料不足：需要废料 ×2、晶体 ×1")

func craft_medkit() -> void:
    if inventory["废料"] >= 3 and inventory["晶体"] >= 1:
        inventory["废料"] -= 3; inventory["晶体"] -= 1; inventory["医疗包"] += 1
        message_changed.emit("合成成功：医疗包 ×1")
    else: message_changed.emit("材料不足：需要废料 ×3、晶体 ×1")

func _update_enemy(enemy: Node3D, delta: float) -> void:
    var direction := player.global_position - enemy.global_position
    direction.y = 0
    if direction.length() > 1.5:
        enemy.position += direction.normalized() * ENEMY_SPEED * delta
    elif randf() < delta * 0.7:
        hp = max(0, hp - 5)
        message_changed.emit("被感染体攻击！")

func _spawn_wave() -> void:
    for i in range(wave + 2):
        var angle := TAU * float(i) / float(wave + 2)
        var enemy := _make_enemy(Vector3(cos(angle) * 13.0, 0, sin(angle) * 13.0 - 8.0))
        enemies.append(enemy)

func _make_enemy(pos: Vector3) -> Node3D:
    var enemy := Node3D.new()
    enemy.name = "Infected_" + str(enemies.size())
    enemy.position = pos
    enemy.set_meta("hp", 3 + wave)
    if glb_enemy_scene:
        var imported := glb_enemy_scene.instantiate()
        imported.scale = Vector3.ONE * 0.75
        enemy.add_child(imported)
    else:
        var body := MeshInstance3D.new()
        var mesh := CapsuleMesh.new(); mesh.height = 1.6; mesh.radius = 0.38
        body.mesh = mesh
        var material := StandardMaterial3D.new(); material.albedo_color = Color("#793f72"); material.metallic = 0.1
        body.material_override = material; body.position.y = 1.0; enemy.add_child(body)
        var eye := MeshInstance3D.new(); var eye_mesh := SphereMesh.new(); eye_mesh.radius = 0.08; eye_mesh.height = 0.16; eye.mesh = eye_mesh
        var eye_mat := StandardMaterial3D.new(); eye_mat.albedo_color = Color("#ff466f"); eye.material_override = eye_mat; eye.position = Vector3(0,1.35,0.35); enemy.add_child(eye)
    add_child(enemy); return enemy

func _build_local_wasteland() -> void:
    var ground := MeshInstance3D.new(); var plane := PlaneMesh.new(); plane.size = Vector2(80,80); ground.mesh = plane
    var mat := StandardMaterial3D.new(); mat.albedo_color = Color("#4d5871"); ground.material_override = mat; add_child(ground)
    for i in range(35):
        var rock := MeshInstance3D.new(); var rock_mesh := BoxMesh.new(); rock_mesh.size = Vector3(randf_range(0.7,2.4),randf_range(0.4,1.5),randf_range(0.7,2.4)); rock.mesh=rock_mesh
        var rock_mat := StandardMaterial3D.new(); rock_mat.albedo_color=Color("#30384e"); rock.material_override=rock_mat; rock.position=Vector3(randf_range(-32,32),rock_mesh.size.y/2,randf_range(-32,32)); add_child(rock)

func _setup_environment() -> void:
    var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color("#9aa8ca"); env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color("#d9d5ff"); env.ambient_light_energy = 0.8
    $WorldEnvironment.environment = env

func toggle_inventory() -> void:
    message_changed.emit("背包：" + str(inventory) + " | 武器：" + str(weapons[weapon_index].name) + " | Q切换 C合成")
