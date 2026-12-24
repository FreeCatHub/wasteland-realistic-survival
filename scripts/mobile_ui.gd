extends CanvasLayer
## Optional touch controls for mobile/web exports.
@onready var game = get_parent()
var joy := Vector2.ZERO
var joy_origin := Vector2.ZERO
var dragging := false
func _ready() -> void:
    var fire_button = _button("射击", Vector2(-150,-150), Color("#d94f78"))
    var reload_button = _button("换弹", Vector2(-250,-75), Color("#3d6aa8"))
    var med_button = _button("医疗", Vector2(-250,-150), Color("#3b9c87"))
    fire_button.pressed.connect(game.fire)
    reload_button.pressed.connect(game.reload_weapon)
    med_button.pressed.connect(game.use_medkit)
func _button(text: String, offset: Vector2, color: Color) -> Button:
    var b=Button.new(); b.text=text; b.custom_minimum_size=Vector2(86,86); b.position=Vector2(1152,648)+offset; b.modulate=color; b.add_theme_font_size_override("font_size",18); add_child(b); return b
func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventScreenTouch and event.position.x < 260:
        dragging=event.pressed; joy_origin=event.position
        if not dragging: joy=Vector2.ZERO
    elif event is InputEventScreenDrag and dragging:
        joy=(event.position-joy_origin)/80.0; joy=joy.limit_length(1.0)
func _process(_delta: float) -> void:
    if joy.length()>0.05:
        game.player.velocity=Vector3(joy.x,0,joy.y)*float(game.CHARACTERS[game.character_index].speed)
