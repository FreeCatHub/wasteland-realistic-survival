extends Node3D
## Godot 4 first-chapter vertical slice. No Three.js or remote assets.
signal hud_changed
signal message_changed(text: String)
const SPEED=5.0
const CHARACTERS=[{"name":"白凪·澪","role":"突击型","hp":110,"speed":5.7,"damage":1.15,"color":"#e8a4c4"},{"name":"绯月·遥","role":"狙击型","hp":90,"speed":4.6,"damage":2.4,"color":"#a8b7ed"},{"name":"岚堂·钢","role":"重装型","hp":160,"speed":3.8,"damage":1.4,"color":"#e4b46d"},{"name":"星野·医","role":"医疗型","hp":120,"speed":5.0,"damage":0.9,"color":"#9fe0d1"},{"name":"柊木·工","role":"工程型","hp":105,"speed":5.1,"damage":1.1,"color":"#d9b2ef"}]
const WEAPONS=[{"name":"AR-7 星尘步枪","kind":"步枪","damage":1.0,"cooldown":.18,"mag":30,"range":18.0},{"name":"SMG-2 蜂鸟冲锋枪","kind":"冲锋枪","damage":.7,"cooldown":.09,"mag":40,"range":14.0},{"name":"SR-9 远望狙击枪","kind":"狙击枪","damage":4.0,"cooldown":.85,"mag":6,"range":32.0},{"name":"SG-4 破城霰弹枪","kind":"霰弹枪","damage":2.5,"cooldown":.7,"mag":8,"range":9.0},{"name":"PX-1 祈愿手枪","kind":"手枪","damage":1.2,"cooldown":.28,"mag":12,"range":16.0},{"name":"RL-1 天穹火箭炮","kind":"火箭炮","damage":8.0,"cooldown":1.2,"mag":1,"range":24.0}]
const TYPES={"近战感染体":{"hp":4.0,"speed":2.0,"damage":7,"range":1.5,"color":"#c65d87"},"远程怪":{"hp":3.0,"speed":1.1,"damage":5,"range":9.0,"color":"#e1a55e"},"装甲怪":{"hp":13.0,"speed":.7,"damage":12,"range":1.8,"color":"#7182ad"},"Boss·裂脉巨像":{"hp":55.0,"speed":.45,"damage":20,"range":3.0,"color":"#e55486"}}
@onready var player=$Player
var character_index=0
var weapon_index=0
var hp=110.0
var ammo=30
var reserve_ammo=90
var last_shot=-10.0
var enemies:Array[Node3D]=[]
var loot:Array[Node3D]=[]
var objective="清理废墟"
var mission_cleared=false
var chapter_done=false
var inventory={"废料":8,"晶体":3,"钢板":2,"医疗包":2,"燃料":1}
var model:Node3D
var projectiles:Array[Node3D]=[]
var weapon_levels={"AR-7 星尘步枪":1,"SMG-2 蜂鸟冲锋枪":1,"SR-9 远望狙击枪":1,"SG-4 破城霰弹枪":1,"PX-1 祈愿手枪":1,"RL-1 天穹火箭炮":1}
var boss_phase=1
var player_state := "待机"
var state_timer := 0.0
var defeat_shown := false

func _ready():
 randomize(); _environment(); _chapter(); _apply_character(0); _wave(); message_changed.emit("第一章：灰烬回声｜清理废墟后前往撤离点"); hud_changed.emit()
func _physics_process(delta):
 state_timer += delta
 if hp <= 0.0:
  if not defeat_shown: defeat_shown=true; player_state="倒地"; message_changed.emit("小队失去战斗能力！按 Enter 重新开始")
  if Input.is_key_pressed(KEY_ENTER) and not get_meta("enter",false): reset_chapter()
  set_meta("enter",Input.is_key_pressed(KEY_ENTER)); hud_changed.emit(); return
 var v=Input.get_vector("move_left","move_right","move_forward","move_back"); player_state="跑步" if v.length()>0.1 else "待机"; player.velocity=Vector3(v.x,0,v.y)*float(CHARACTERS[character_index].speed); player.move_and_slide(); player.position.x=clamp(player.position.x,-38.0,38.0); player.position.z=clamp(player.position.z,-38.0,38.0)
 if Input.is_action_just_pressed("fire"): fire()
 if Input.is_action_just_pressed("use_medkit"): use_medkit()
 if Input.is_key_pressed(KEY_U) and not get_meta("u",false): upgrade_weapon()
 set_meta("u",Input.is_key_pressed("KEY_U"))
 if Input.is_action_just_pressed("interact"): interact()
 if Input.is_action_just_pressed("open_inventory"): message_changed.emit("背包："+str(inventory))
 if Input.is_key_pressed(KEY_R) and not get_meta("r",false): reload_weapon()
 set_meta("r",Input.is_key_pressed(KEY_R))
 if Input.is_key_pressed(KEY_Q) and not get_meta("q",false): switch_weapon()
 set_meta("q",Input.is_key_pressed(KEY_Q))
 if Input.is_key_pressed(KEY_C) and not get_meta("c",false): craft_ammo()
 set_meta("c",Input.is_key_pressed(KEY_C))
 for e in enemies.duplicate():
  if is_instance_valid(e): _enemy_tick(e,delta)
 for shot in projectiles.duplicate():
  if is_instance_valid(shot): _projectile_tick(shot,delta)
 if enemies.is_empty() and not mission_cleared: mission_cleared=true; objective="前往北侧撤离点（E）"; message_changed.emit("废墟已清理！前往北侧蓝色撤离信标")
 hud_changed.emit()
func fire():
 var w=WEAPONS[weapon_index]; var now=Time.get_ticks_msec()/1000.0
 if now-last_shot<float(w.cooldown) or ammo<=0:return
 last_shot=now; ammo-=1; player_state="射击"; state_timer=0.0
 var damage=float(w.damage)*float(CHARACTERS[character_index].damage)*(1.0+0.15*(int(weapon_levels[w.name])-1))
 if w.kind=="霰弹枪":
  for pellet in range(6): _hitscan(damage/2.0,float(w.range),pellet)
 elif w.kind=="火箭炮": projectiles.append(_projectile(player.global_position,Vector3(0,0,-1),damage,"rocket"))
 else: _hitscan(damage,float(w.range),0)
 message_changed.emit("开火：%s Lv.%d"%[w.name,weapon_levels[w.name]])
func _hitscan(damage:float, reach:float, _spread:float):
 var target=null; var best=reach
 for e in enemies:
  if is_instance_valid(e) and player.global_position.distance_to(e.global_position)<best: target=e; best=player.global_position.distance_to(e.global_position)
 if target:
  target.set_meta("hp",float(target.get_meta("hp"))-damage)
  if str(target.get_meta("type"))=="Boss·裂脉巨像" and float(target.get_meta("hp"))<28.0 and boss_phase==1: boss_phase=2; message_changed.emit("Boss 进入第二阶段：裂脉暴走")
  if float(target.get_meta("hp"))<=0: _kill(target)
func _projectile(pos:Vector3, direction:Vector3, damage:float, kind:String)->Node3D:
 var shot=MeshInstance3D.new(); var mesh=SphereMesh.new(); mesh.radius=.16; mesh.height=.32; shot.mesh=mesh; shot.position=pos+Vector3(0,1,0); shot.material_override=_mat("#ffb84d"); shot.set_meta("velocity",direction.normalized()*12.0); shot.set_meta("damage",damage); shot.set_meta("kind",kind); add_child(shot); return shot
func _projectile_tick(shot:Node3D, delta:float):
 shot.position+=Vector3(shot.get_meta("velocity"))*delta
 if str(shot.get_meta("kind"))=="rocket":
  for e in enemies.duplicate():
   if is_instance_valid(e) and shot.position.distance_to(e.position)<1.2: e.set_meta("hp",float(e.get_meta("hp"))-float(shot.get_meta("damage"))*1.5); if float(e.get_meta("hp"))<=0:_kill(e); projectiles.erase(shot); shot.queue_free(); return
 if shot.position.distance_to(player.position)<1.0: hp=max(0.0,hp-float(shot.get_meta("damage"))); projectiles.erase(shot); shot.queue_free(); return
 if abs(shot.position.x)>45 or abs(shot.position.z)>45: projectiles.erase(shot); shot.queue_free()
func upgrade_weapon():
 var name=WEAPONS[weapon_index].name
 if inventory["钢板"]>=2 and inventory["晶体"]>=2 and int(weapon_levels[name])<3: inventory["钢板"]-=2; inventory["晶体"]-=2; weapon_levels[name]+=1; message_changed.emit("武器升级：%s Lv.%d"%[name,weapon_levels[name]])
 else: message_changed.emit("升级需要钢板×2、晶体×2，最高 Lv.3")
func use_medkit():
 if inventory["医疗包"] > 0 and hp > 0.0 and hp < float(CHARACTERS[character_index].hp):
  inventory["医疗包"] -= 1; hp=min(float(CHARACTERS[character_index].hp),hp+35.0); message_changed.emit("使用医疗包：生命恢复")
 else: message_changed.emit("无法使用医疗包")
func reset_chapter():
 get_tree().reload_current_scene()
func reload_weapon():
 player_state="换弹"; state_timer=0.0
 var need=int(WEAPONS[weapon_index].mag)-ammo; var n=min(need,reserve_ammo); ammo+=n; reserve_ammo-=n; message_changed.emit("换弹完成：%d / %d"%[ammo,reserve_ammo])
func switch_weapon(): weapon_index=(weapon_index+1)%WEAPONS.size(); ammo=min(ammo,int(WEAPONS[weapon_index].mag)); message_changed.emit("装备："+str(WEAPONS[weapon_index].name))
func select_character(i):
 if i<0 or i>=CHARACTERS.size():return
 character_index=i; _apply_character(i); message_changed.emit("出击角色：%s（%s）"%[CHARACTERS[i].name,CHARACTERS[i].role])
func interact():
 for x in loot.duplicate():
  if is_instance_valid(x) and player.global_position.distance_to(x.global_position)<3: inventory["废料"]+=int(x.get_meta("scrap")); inventory["晶体"]+=int(x.get_meta("crystal")); loot.erase(x); x.queue_free(); message_changed.emit("拾取补给：废料与晶体"); return
 if mission_cleared and player.global_position.distance_to(Vector3(0,0,-30))<5: chapter_done=true; objective="第一章完成"; message_changed.emit("撤离成功！第一章：灰烬回声完成")
 else: message_changed.emit("附近没有可交互目标")
func craft_ammo():
 if inventory["废料"]>=2 and inventory["晶体"]>=1: inventory["废料"]-=2; inventory["晶体"]-=1; reserve_ammo+=20; message_changed.emit("工作台：合成弹药 ×20")
 else: message_changed.emit("材料不足：废料 ×2、晶体 ×1")
func _enemy_tick(e,delta):
 var d=player.global_position-e.global_position; d.y=0; var t=TYPES[str(e.get_meta("type"))]
 if d.length()>float(t.range): e.position+=d.normalized()*float(t.speed)*delta
 elif str(e.get_meta("type"))=="远程怪" and randf()<delta*.7: projectiles.append(_projectile(e.position,d,float(t.damage),"enemy"))
 elif randf()<delta*.65: hp=max(0.0,hp-float(t.damage))
func _kill(e): enemies.erase(e); _loot(e.position); e.queue_free(); message_changed.emit("击破："+str(e.get_meta("type")))
func _wave():
 for i in range(5): _enemy(Vector3(randf_range(-25,25),0,randf_range(-24,-8)),["近战感染体","近战感染体","远程怪","装甲怪","远程怪"][i])
 _enemy(Vector3(0,0,-22),"Boss·裂脉巨像")
func _enemy(p,t):
 var e=Node3D.new(); e.position=p; e.set_meta("type",t); e.set_meta("hp",float(TYPES[t].hp)); e.add_child(_shape(TYPES[t].color,Vector3(.8,2.0,.8))); var hit=CollisionShape3D.new(); var capsule=CapsuleShape3D.new(); capsule.radius=.4; capsule.height=2.0; hit.shape=capsule; e.add_child(hit); add_child(e); enemies.append(e)
func _loot(p):
 var x=MeshInstance3D.new(); var m=CylinderMesh.new(); m.top_radius=.25;m.bottom_radius=.35;m.height=.15;x.mesh=m;x.position=p+Vector3(0,.2,0);x.material_override=_mat("#76e1d0");x.set_meta("scrap",randi_range(1,3));x.set_meta("crystal",randi_range(0,1));add_child(x);loot.append(x)
func _apply_character(i):
 defeat_shown=false; player_state="待机"
 hp=CHARACTERS[i].hp; ammo=int(WEAPONS[weapon_index].mag)
 if is_instance_valid(model):model.queue_free()
 model=_shape(CHARACTERS[i].color,Vector3(.7,2.1,.7)); player.add_child(model)
func _shape(color,size):
 var root=Node3D.new();var body=MeshInstance3D.new();var mesh=CapsuleMesh.new();mesh.height=size.y;mesh.radius=size.x/2;body.mesh=mesh;body.position.y=size.y/2;body.material_override=_mat(color);root.add_child(body);return root
func _chapter():
 _box(Vector3(0,1,-34),Vector3(14,2,4),"#80627b");_box(Vector3(-12,1,-5),Vector3(7,2,6),"#59617b");_box(Vector3(15,1,-15),Vector3(6,2,5),"#58657d");_box(Vector3(0,.05,0),Vector3(5,.1,70),"#353d55");_box(Vector3(0,.7,-30),Vector3(1,1.4,1),"#69dce2")
 for i in range(24):_box(Vector3(randf_range(-32,32),randf_range(.2,.8),randf_range(-28,25)),Vector3(randf_range(.5,2),randf_range(.4,1.5),randf_range(.5,2)),"#30384e")
func _box(p,s,c):var x=MeshInstance3D.new();var m=BoxMesh.new();m.size=s;x.mesh=m;x.position=p;x.material_override=_mat(c);add_child(x)
func _environment():var e=Environment.new();e.background_mode=Environment.BG_COLOR;e.background_color=Color("#9aa8ca");e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_energy=.85;$WorldEnvironment.environment=e
func _mat(c):var m=StandardMaterial3D.new();m.albedo_color=Color(c);m.roughness=.82;return m
