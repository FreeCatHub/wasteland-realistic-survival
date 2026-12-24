extends CanvasLayer
var label:Label
@onready var game=get_parent()
func _ready(): label=Label.new();label.position=Vector2(22,18);label.add_theme_font_size_override("font_size",18);add_child(label);game.hud_changed.connect(refresh);game.message_changed.connect(show_message);refresh()
func _process(_d):
 for i in range(5):
  if Input.is_key_pressed(KEY_1+i) and not game.get_meta("c%d"%i,false):game.select_character(i)
  game.set_meta("c%d"%i,Input.is_key_pressed(KEY_1+i))
func refresh():
 var c=game.CHARACTERS[game.character_index];var w=game.WEAPONS[game.weapon_index];label.text="星尘防线｜第一章：灰烬回声\n生命 %d/%d   弹匣 %d/%d   备弹 %d\n任务：%s\n武器：%s（%s）\n角色（1-5）：%s\nWASD移动 · 鼠标射击 · R换弹 · Q切枪 · E交互 · I背包 · C合成 · U升级"%[game.hp,c.hp,game.ammo,w.mag,game.reserve_ammo,game.objective,w.name,w.kind," / ".join(game.CHARACTERS.map(func(x):return "%s·%s"%[x.name,x.role]))]
func show_message(t):label.text=t+"\n\n"+label.text
