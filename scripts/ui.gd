extends CanvasLayer
@onready var game = get_parent()
var label: Label
func _ready() -> void:
    label = Label.new(); label.position = Vector2(22,18); label.add_theme_font_size_override("font_size",20); add_child(label)
    game.hud_changed.connect(refresh); game.message_changed.connect(show_message); refresh()
func refresh() -> void:
    label.text = "星尘防线：废土少女\n生命 %d   弹药 %d\n任务：%s\n武器：%s\nWASD移动 · 鼠标射击 · Q切枪 · E搜索 · I背包 · C合成" % [game.hp,game.ammo,game.objective,game.weapons[game.weapon_index].name]
func show_message(text: String) -> void:
    label.text = text + "\n\n" + label.text
