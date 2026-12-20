extends Node3D

const MODELS := {"hero":"res://assets/models/hero.glb","katana":"res://assets/models/katana.glb","enemy":"res://assets/models/enemy.glb","boss":"res://assets/models/boss.glb","castle":"res://assets/models/castle.glb"}
const REALMS := [
    {"name":"INAZUMA SAKURA","sky":Color("#91b5d4"),"ground":Color("#526b50"),"accent":Color("#d98b9d")},
    {"name":"CITADELLE ECLIPSE","sky":Color("#342c4b"),"ground":Color("#292738"),"accent":Color("#b65d67")},
    {"name":"DOJO DORÉ","sky":Color("#d49a65"),"ground":Color("#756047"),"accent":Color("#e8c57d")},
    {"name":"SANCTUAIRE DES NEIGES","sky":Color("#9bb6c9"),"ground":Color("#b8c9d2"),"accent":Color("#e8f3f7")}
]
var player: CharacterBody3D
var visual: Node3D
var weapon: Node3D
var camera: Camera3D
var realm_root: Node3D
var enemy_root: Node3D
var hud: CanvasLayer
var hp_bar: ProgressBar
var mp_bar: ProgressBar
var info: Label
var realm_text: Label
var wave_text: Label
var toast: Label
var stick := Vector2.ZERO
var hp := 1000.0
var mp := 100.0
var wave := 0
var realm := 0
var attack_cd := 0.0
var skill_cd := 0.0
var dash_cd := 0.0
var hurt_cd := 0.0
var enemies: Array[CharacterBody3D] = []
var health := {}
var bosses := {}
var missing: Array[String] = []

func _ready() -> void:
    _environment()
    _player()
    _interface()
    _load_realm(0)
    _spawn_wave()
    _toast("BLIZZARD GAME STUDIO  •  BLADE AWAKENED")

func _process(delta: float) -> void:
    attack_cd = maxf(0.0, attack_cd - delta)
    skill_cd = maxf(0.0, skill_cd - delta)
    dash_cd = maxf(0.0, dash_cd - delta)
    hurt_cd = maxf(0.0, hurt_cd - delta)
    mp = minf(100.0, mp + delta * 2.0)
    if hp_bar:
        hp_bar.value = hp / 10.0
        mp_bar.value = mp
        wave_text.text = "ÉPREUVE %02d  •  ENNEMIS %02d" % [wave, enemies.size()]
        info.text = "VITALITÉ %d / 1000     ÉNERGIE %d%%" % [int(hp), int(mp)]
    if enemies.is_empty():
        _spawn_wave()

func _physics_process(delta: float) -> void:
    if not is_instance_valid(player): return
    var v := stick
    if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): v.y -= 1.0
    if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): v.y += 1.0
    if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): v.x -= 1.0
    if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): v.x += 1.0
    v = v.limit_length()
    player.velocity.x = move_toward(player.velocity.x, v.x * 6.0, delta * 30.0)
    player.velocity.z = move_toward(player.velocity.z, v.y * 6.0, delta * 30.0)
    if v.length() > 0.08: player.rotation.y = lerp_angle(player.rotation.y, atan2(-v.x, -v.y), delta * 10.0)
    player.velocity.y -= 22.0 * delta
    player.move_and_slide()
    _enemy_ai(delta)
    camera.global_position = camera.global_position.lerp(player.global_position + Vector3(0, 6.0, 10.0), delta * 5.0)
    camera.look_at(player.global_position + Vector3(0, 1.0, 0), Vector3.UP)

func _environment() -> void:
    var e := Environment.new()
    e.background_mode = Environment.BG_COLOR
    e.background_color = Color("#91b5d4")
    e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    e.ambient_light_color = Color("#c4ccda")
    e.ambient_light_energy = 0.85
    e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    var we := WorldEnvironment.new()
    we.name = "WorldEnvironment"
    we.environment = e
    add_child(we)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -28, 0)
    sun.light_energy = 1.3
    add_child(sun)
    realm_root = Node3D.new()
    enemy_root = Node3D.new()
    add_child(realm_root)
    add_child(enemy_root)

func _mat(c: Color, metal := 0.0, rough := 0.65) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = c
    m.metallic = metal
    m.roughness = rough
    return m

func _piece(parent: Node3D, mesh: PrimitiveMesh, material: Material, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
    var n := MeshInstance3D.new()
    n.mesh = mesh
    n.material_override = material
    n.position = pos
    n.rotation = rot
    parent.add_child(n)
    return n

func _load_model(key: String, target_height: float) -> Node3D:
    var path: String = MODELS[key]
    if ResourceLoader.exists(path):
        var packed := load(path) as PackedScene
        if packed:
            var n := packed.instantiate() as Node3D
            if n:
                var bounds := _bounds(n)
                if bounds.size.y > 0.01:
                    var s := target_height / bounds.size.y
                    n.scale = Vector3.ONE * s
                    n.position.y -= bounds.position.y * s
                return n
    if not missing.has(key + ".glb"): missing.append(key + ".glb")
    return null

func _bounds(n: Node) -> AABB:
    var a := AABB()
    var found := false
    if n is MeshInstance3D and n.mesh:
        a = (n as MeshInstance3D).get_aabb()
        found = true
    for child in n.get_children():
        var b := _bounds(child)
        if b.size != Vector3.ZERO:
            a = a.merge(b) if found else b
            found = true
    return a

func _samurai(parent: Node3D, cloth: Color, trim: Color) -> void:
    var body := CapsuleMesh.new()
    body.radius = 0.29
    body.height = 1.28
    _piece(parent, body, _mat(cloth, 0.25, 0.48), Vector3(0, 0.82, 0))
    var head := SphereMesh.new()
    head.radius = 0.21
    head.height = 0.42
    _piece(parent, head, _mat(Color("#d5a47f")), Vector3(0, 1.58, 0))
    var shoulder := SphereMesh.new()
    shoulder.radius = 0.35
    shoulder.height = 0.22
    _piece(parent, shoulder, _mat(trim, 0.8, 0.25), Vector3(0, 1.24, 0))
    var belt := TorusMesh.new()
    belt.inner_radius = 0.23
    belt.outer_radius = 0.3
    _piece(parent, belt, _mat(trim, 0.8, 0.25), Vector3(0, 0.68, 0), Vector3(PI/2, 0, 0))

func _katana(parent: Node3D) -> void:
    var blade := CylinderMesh.new()
    blade.top_radius = 0.01
    blade.bottom_radius = 0.045
    blade.height = 1.05
    _piece(parent, blade, _mat(Color("#e5edf2"), 0.95, 0.12), Vector3(0, 0.55, -0.55), Vector3(PI/2, 0, 0))
    var guard := CylinderMesh.new()
    guard.top_radius = 0.09
    guard.bottom_radius = 0.09
    guard.height = 0.04
    _piece(parent, guard, _mat(Color("#c49a50"), 0.85, 0.2), Vector3.ZERO, Vector3(PI/2, 0, 0))
    var grip := CylinderMesh.new()
    grip.top_radius = 0.035
    grip.bottom_radius = 0.035
    grip.height = 0.3
    _piece(parent, grip, _mat(Color("#742e3b")), Vector3(0, -0.17, 0), Vector3(PI/2, 0, 0))

func _player() -> void:
    player = CharacterBody3D.new()
    var col := CollisionShape3D.new()
    var capsule := CapsuleShape3D.new()
    capsule.radius = 0.38
    capsule.height = 1.8
    col.shape = capsule
    col.position.y = 0.9
    player.add_child(col)
    visual = Node3D.new()
    player.add_child(visual)
    var hero := _load_model("hero", 1.8)
    if hero: visual.add_child(hero)
    else: _samurai(visual, Color("#25364e"), Color("#d9b66f"))
    weapon = Node3D.new()
    weapon.position = Vector3(0.42, 1.0, -0.18)
    visual.add_child(weapon)
    var sword := _load_model("katana", 1.15)
    if sword: weapon.add_child(sword)
    else: _katana(weapon)
    player.position = Vector3(0, 0.1, 7)
    add_child(player)
    camera = Camera3D.new()
    camera.current = true
    camera.fov = 62
    camera.position = Vector3(0, 6, 10)
    add_child(camera)
    camera.look_at(Vector3.ZERO, Vector3.UP)

func _load_realm(index: int) -> void:
    realm = posmod(index, REALMS.size())
    for c in realm_root.get_children(): c.queue_free()
    var data: Dictionary = REALMS[realm]
    (get_node("WorldEnvironment") as WorldEnvironment).environment.background_color = data.sky
    var floor := StaticBody3D.new()
    var shape := CollisionShape3D.new()
    var box := BoxShape3D.new()
    box.size = Vector3(100, 1, 100)
    shape.shape = box
    shape.position.y = -0.5
    floor.add_child(shape)
    var plane := PlaneMesh.new()
    plane.size = Vector2(100, 100)
    _piece(floor, plane, _mat(data.ground, 0.05, 0.9), Vector3.ZERO)
    realm_root.add_child(floor)
    var castle := _load_model("castle", 7.0)
    if castle:
        castle.position = Vector3(0, 0, -15)
        realm_root.add_child(castle)
    else:
        _pagoda(data.accent)
    for i in range(14):
        var tree := Node3D.new()
        tree.position = Vector3(randf_range(-23, 23), 0, randf_range(-22, 12))
        var trunk := CylinderMesh.new()
        trunk.top_radius = 0.12
        trunk.bottom_radius = 0.2
        trunk.height = 2.2
        _piece(tree, trunk, _mat(Color("#58443a")), Vector3(0, 1.1, 0))
        var crown := SphereMesh.new()
        crown.radius = 0.8
        crown.height = 1.1
        _piece(tree, crown, _mat(data.accent), Vector3(0, 2.2, 0))
        realm_root.add_child(tree)
    realm_text.text = data.name

func _pagoda(accent: Color) -> void:
    var wood := _mat(Color("#57413b"), 0.12, 0.72)
    var roof := _mat(accent, 0.2, 0.4)
    for i in range(3):
        var y := 1.0 + i * 2.0
        var base := BoxMesh.new()
        base.size = Vector3(7.0 - i, 1.3, 5.0 - i * 0.7)
        _piece(realm_root, base, wood, Vector3(0, y, -15))
        var eave := PrismMesh.new()
        eave.size = Vector3(9.0 - i, 0.5, 7.0 - i)
        _piece(realm_root, eave, roof, Vector3(0, y + 0.85, -15), Vector3(0, 0, PI))
    for x in [-4.3, 4.3]:
        var pillar := CylinderMesh.new()
        pillar.height = 3.4
        pillar.top_radius = 0.17
        pillar.bottom_radius = 0.22
        _piece(realm_root, pillar, wood, Vector3(x, 1.7, -8))

func _interface() -> void:
    hud = CanvasLayer.new()
    add_child(hud)
    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    hud.add_child(root)
    var brand := Label.new()
    brand.text = "BLIZZARD GAME STUDIO"
    brand.position = Vector2(24, 16)
    brand.add_theme_font_size_override("font_size", 17)
    brand.add_theme_color_override("font_color", Color("#fff0d2"))
    root.add_child(brand)
    realm_text = Label.new()
    realm_text.position = Vector2(24, 44)
    realm_text.add_theme_color_override("font_color", Color("#e6c37b"))
    root.add_child(realm_text)
    wave_text = Label.new()
    wave_text.position = Vector2(24, 72)
    wave_text.add_theme_font_size_override("font_size", 17)
    root.add_child(wave_text)
    hp_bar = _bar(root, Vector2(24, 104), Vector2(205, 17), Color("#d64f5a"))
    mp_bar = _bar(root, Vector2(24, 127), Vector2(205, 11), Color("#4b9ed4"))
    info = Label.new()
    info.position = Vector2(24, 146)
    info.add_theme_font_size_override("font_size", 13)
    root.add_child(info)
    var stick: Variant = load("res://scripts/VirtualStick.gd").new()
    stick.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
    stick.position = Vector2(25, -175)
    stick.direction_changed.connect(func(value: Vector2): self.stick = value)
    root.add_child(stick)
    _button(root, "SLASH", Vector2(-118, -105), Vector2(96, 70), _attack)
    _button(root, "SKILL", Vector2(-222, -188), Vector2(86, 60), _skill)
    _button(root, "DASH", Vector2(-118, -188), Vector2(86, 60), _dash)
    _button(root, "WORLD", Vector2(-118, -270), Vector2(96, 56), _next_realm)
    toast = Label.new()
    toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
    toast.position = Vector2(-250, 110)
    toast.size = Vector2(500, 42)
    toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    toast.add_theme_font_size_override("font_size", 17)
    toast.add_theme_color_override("font_color", Color("#ffe3a8"))
    root.add_child(toast)

func _bar(parent: Control, pos: Vector2, dimensions: Vector2, color: Color) -> ProgressBar:
    var b := ProgressBar.new()
    b.position = pos
    b.size = dimensions
    b.max_value = 100
    b.show_percentage = false
    var fill := StyleBoxFlat.new()
    fill.bg_color = color
    fill.set_corner_radius_all(5)
    b.add_theme_stylebox_override("fill", fill)
    var bg := StyleBoxFlat.new()
    bg.bg_color = Color(0.02, 0.04, 0.08, 0.8)
    b.add_theme_stylebox_override("background", bg)
    parent.add_child(b)
    return b

func _button(parent: Control, caption: String, offset: Vector2, dimensions: Vector2, action: Callable) -> void:
    var b := Button.new()
    b.text = caption
    b.size = dimensions
    b.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
    b.position = offset
    b.add_theme_font_size_override("font_size", 14)
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.07, 0.11, 0.18, 0.86)
    style.border_color = Color("#c8a45f")
    style.set_border_width_all(2)
    style.set_corner_radius_all(12)
    b.add_theme_stylebox_override("normal", style)
    b.add_theme_stylebox_override("pressed", style)
    b.pressed.connect(action)
    parent.add_child(b)

func _spawn_wave() -> void:
    wave += 1
    for i in range(mini(3 + wave, 8)):
        _spawn_enemy(false, Vector3(randf_range(-12, 12), 0, randf_range(-15, -5)))
    if wave % 4 == 0:
        _spawn_enemy(true, Vector3(0, 0, -18))
        _toast("UN GARDIEN ANCIEN APPROCHE")

func _spawn_enemy(is_boss: bool, pos: Vector3) -> void:
    var e := CharacterBody3D.new()
    var col := CollisionShape3D.new()
    var cap := CapsuleShape3D.new()
    cap.radius = 0.42 if is_boss else 0.34
    cap.height = 2.0 if is_boss else 1.7
    col.shape = cap
    col.position.y = cap.height * 0.5
    e.add_child(col)
    var model_root := Node3D.new()
    e.add_child(model_root)
    var model := _load_model("boss" if is_boss else "enemy", 2.0 if is_boss else 1.65)
    if model: model_root.add_child(model)
    else: _samurai(model_root, Color("#4b202b") if is_boss else Color("#3c4555"), Color("#d46c5d") if is_boss else Color("#a9b3c2"))
    e.position = pos
    enemy_root.add_child(e)
    enemies.append(e)
    health[e.get_instance_id()] = 650.0 if is_boss else 220.0
    bosses[e.get_instance_id()] = is_boss

func _enemy_ai(delta: float) -> void:
    for e in enemies.duplicate():
        if not is_instance_valid(e):
            enemies.erase(e)
            continue
        var d: Vector3 = player.global_position - e.global_position
        d.y = 0
        if d.length() > 1.5:
            var dir: Vector3 = d.normalized()
            e.velocity.x = dir.x * 2.6
            e.velocity.z = dir.z * 2.6
            e.rotation.y = atan2(-dir.x, -dir.z)
        else:
            e.velocity.x = move_toward(e.velocity.x, 0, delta * 8)
            e.velocity.z = move_toward(e.velocity.z, 0, delta * 8)
            if hurt_cd <= 0:
                hp -= 30 if bosses.get(e.get_instance_id(), false) else 12
                hurt_cd = 0.7
                if hp <= 0:
                    hp = 1000
                    player.position = Vector3(0, 0.1, 7)
                    _toast("LE GRIMOIRE VOUS RÉANIME")
        e.velocity.y -= 20.0 * delta
        e.move_and_slide()

func _attack() -> void:
    if attack_cd > 0: return
    attack_cd = 0.4
    weapon.rotation.z = -0.9
    var tw := create_tween()
    tw.tween_property(weapon, "rotation:z", 0.9, 0.12)
    tw.tween_property(weapon, "rotation:z", 0.0, 0.14)
    var forward := -player.global_transform.basis.z
    for e in enemies.duplicate():
        if is_instance_valid(e):
            var d: Vector3 = e.global_position - player.global_position
            d.y = 0
            if d.length() < 3.2 and forward.dot(d.normalized()) > 0.1:
                _damage(e, 115.0)

func _skill() -> void:
    if skill_cd > 0 or mp < 25:
        _toast("ÉNERGIE INSUFFISANTE")
        return
    mp -= 25
    skill_cd = 3.0
    _toast("SOUFFLE DE LA LUNE")
    for e in enemies.duplicate():
        if is_instance_valid(e) and e.global_position.distance_to(player.global_position) < 5.0:
            _damage(e, 190.0)

func _dash() -> void:
    if dash_cd > 0: return
    dash_cd = 1.2
    player.global_position += -player.global_transform.basis.z * 3.0
    _toast("PAS DU VENT")

func _damage(e: CharacterBody3D, amount: float) -> void:
    var id := e.get_instance_id()
    if not health.has(id): return
    health[id] = float(health[id]) - amount
    if float(health[id]) <= 0:
        enemies.erase(e)
        health.erase(id)
        bosses.erase(id)
        e.queue_free()
        mp = minf(100, mp + 8)
        if enemies.is_empty(): _toast("ÉPREUVE TERMINÉE")

func _next_realm() -> void:
    _load_realm(realm + 1)
    player.position = Vector3(0, 0.1, 7)
    _toast("NOUVEAU MONDE : " + str(REALMS[realm].name))

func _toast(message: String) -> void:
    if toast == null: return
    toast.text = message
    toast.modulate.a = 1.0
    var tw := create_tween()
    tw.tween_interval(2.0)
    tw.tween_property(toast, "modulate:a", 0.0, 0.5)
