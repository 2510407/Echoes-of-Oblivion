extends Node3D

const VERSION:="0.5.0"
const STARTER:={"name":"Wanderer's Blade","slot":"weapon","power":0,"armor":0,"vitality":0,"rarity":"common","icon":"sword"}
const BAG_LIMIT:=20
var dungeon:AshenDungeon
var wilds:AshenWilds
var zone:="wilds"
var world_env:Environment
var key_light:DirectionalLight3D
var caretaker:CryptFighter
var field_total:=0
var field_kills:=0
var crypt_complete:=false
var reward_claimed:=false
var spoke_to_keeper:=false
var current_area:=""
var crypt_return:Node3D
var boss_return:Node3D
var interaction_cd:=0.0
const CRYPT_EXIT:=Vector3(0,0,13.1)
const BOSS_EXIT:=Vector3(2.85,0,-31.6)

var hero:CryptFighter
var enemies:Array[CryptFighter]=[]
var hud:CryptHUD
var camera:Camera3D
var sfx:GameSFX
var music:AudioStreamPlayer
var camera_focus:=Vector3.ZERO
var state:="title"
var rng:=RandomNumberGenerator.new()
var current_room:=0
var room_counts:Array[int]=[0,0,0]
var room_done:Array[bool]=[false,false,false]
var experience:=0
var xp_next:=45
var hero_level:=1
var coins:=0
var potions:=3
var essence:=60.0
var max_essence:=60.0
var cleave_cd:=0.0
var dodge_cd:=0.0
var kills:=0
var items:Array[Dictionary]=[]
var equipment:Dictionary={"weapon":STARTER.duplicate()}
var portrait_view:SubViewport
var portrait_model:Node3D
var attack_buffer:=0.0
var weapon_trail:MeshInstance3D
var trail_history:Array[Dictionary]=[]
var move_point:=Vector3.ZERO
var click_moving:=false
var click_target:CryptFighter
var effects:Array[Dictionary]=[]
var drops:Array[Dictionary]=[]
var projectiles:Array[Dictionary]=[]
var markers:Array[Dictionary]=[]
var screen_shake:=0.0
var test_mode:=false
var visual_mode:=false
var step_cd:=0.0
var target_ring:MeshInstance3D
var destination_ring:MeshInstance3D
var player_torch:OmniLight3D
var fx_gold:=Color("#f6b66a")
var fx_teal:=Color("#74d7c5")
var ui_layer:CanvasLayer
var save_path:="user://ashen_crypt.json"

func _ready()->void:
	rng.seed=82351
	test_mode="--smoke-test" in OS.get_cmdline_user_args()
	visual_mode="--visual-test" in OS.get_cmdline_user_args()
	setup_lighting()
	dungeon=AshenDungeon.new()
	add_child(dungeon)
	wilds=AshenWilds.new()
	add_child(wilds)
	camera=Camera3D.new()
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=11.8
	camera.near=0.1;camera.far=85
	add_child(camera);camera.current=true
	sfx=GameSFX.new();add_child(sfx)
	ui_layer=CanvasLayer.new();add_child(ui_layer)
	hud=CryptHUD.new();ui_layer.add_child(hud);hud.command.connect(on_command)
	player_torch=OmniLight3D.new()
	player_torch.light_color=Color("#bfd4ca");player_torch.light_energy=0.39;player_torch.omni_range=4.8
	add_child(player_torch)
	spawn_game()
	call_deferred("setup_portrait")
	state="title"
	hud.mode=state
	camera_focus=hero.global_position
	snap_camera()
	if test_mode:call_deferred("smoke_test")
	elif visual_mode:call_deferred("capture_test")

func setup_lighting()->void:
	var env_node:=WorldEnvironment.new()
	var e:=Environment.new()
	e.background_mode=Environment.BG_COLOR
	e.background_color=Color("#17282c")
	e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color=Color("#a0b3b3")
	e.ambient_light_energy=0.58
	e.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure=0.92
	e.fog_enabled=true
	e.fog_light_color=Color("#223c40")
	e.fog_light_energy=0.70
	e.fog_density=0.012
	e.fog_sky_affect=0.0
	env_node.environment=e;add_child(env_node)
	world_env=e
	var sun:=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-56,-32,0)
	sun.light_color=Color("#b0c8ca")
	sun.light_energy=0.48
	sun.shadow_enabled=true
	sun.shadow_bias=0.10;sun.shadow_normal_bias=0.62
	sun.directional_shadow_max_distance=38
	add_child(sun)
	key_light=sun
	# No expensive point light shadows in the tablet build; directional
	# shadows and ambient-contact patches convey grounded forms.

func spawn_game()->void:
	hero=spawn_fighter("hero",AshenWilds.SPAWN,-1)
	hero.facing=Vector3.FORWARD
	for data:Array in [
		["ashbound",Vector3(-2,0,6.4),0],["ashbound",Vector3(2.5,0,7.7),0],["guard",Vector3(-3.7,0,5.1),0],
		["ashbound",Vector3(-2.8,0,-4.7),1],["guard",Vector3(2.4,0,-4.6),1],["ashbound",Vector3(-4.0,0,-10.0),1],
		["archer",Vector3(4.2,0,-10.8),1],["ashbound",Vector3(3.9,0,-13.0),1],
		["boss",Vector3(0.0,0,-30.0),2],["guard",Vector3(-4.0,0,-28.5),2],["ashbound",Vector3(4.0,0,-29.0),2]]:
		var mob:=spawn_fighter(data[0],data[1],int(data[2]))
		enemies.append(mob)
		room_counts[mob.room]+=1
	# Field encounters are independent of the dungeon seals. The village is safe.
	for data:Array in [
		["ashbound",Vector3(-3,0,105.5)],["ashbound",Vector3(2.9,0,103.8)],
		["guard",Vector3(-17,0,100.2)],["ashbound",Vector3(-19.8,0,98)],["archer",Vector3(-16.4,0,96.1)],
		["guard",Vector3(18.3,0,97.8)],["ashbound",Vector3(16.5,0,95.3)],["archer",Vector3(20.1,0,94.1)],
		["ashbound",Vector3(2,0,84.3)],["ashbound",Vector3(5.1,0,86.5)],["guard",Vector3(7.9,0,81.0)],
		["ashbound",Vector3(-4.0,0,78.6)]]:
		var mob:=spawn_fighter(data[0],data[1],-1)
		mob.max_hp*=.84;mob.hp=mob.max_hp;mob.damage*=.82
		enemies.append(mob);field_total+=1
	caretaker=CryptFighter.new();caretaker.kind="npc";caretaker.room=-1
	caretaker.position=AshenWilds.KEEPER;add_child(caretaker)
	caretaker.enabled=false;caretaker.facing=Vector3(0,0,1);caretaker.model.rotation.y=PI
	var nameplate:=Label3D.new();nameplate.text="MARA";nameplate.position=Vector3(0,2.1,0)
	nameplate.font_size=45;nameplate.pixel_size=.0046;nameplate.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	nameplate.modulate=Color("#e3c78d");nameplate.outline_size=8;caretaker.add_child(nameplate)
	crypt_return=exit_marker(CRYPT_EXIT,"RETURN TO CINDERWOOD")
	boss_return=exit_marker(BOSS_EXIT,"RETURN TO CINDERWOOD")
	target_ring=make_ring(self,0.55,Color("#b7764f"),0.85)
	target_ring.hide()
	destination_ring=make_ring(self,0.36,Color("#73b7ae"),0.66)
	destination_ring.hide()
	switch_zone("wilds",AshenWilds.SPAWN,false)
	update_hud()

func spawn_fighter(kind:String,pos:Vector3,index:int)->CryptFighter:
	var f:=CryptFighter.new()
	f.kind=kind;f.room=index;f.position=pos;add_child(f)
	f.struck.connect(on_strike)
	f.killed.connect(on_killed)
	f.hurt.connect(on_hurt)
	f.goal=pos
	return f

func exit_marker(p:Vector3,txt:String)->Node3D:
	var n:=CryptArt.pivot(self,p)
	var ring:=make_ring(n,.78,Color("#88d5c6"),.9);ring.position.y=.035
	var orb:=Art.ball(n,Vector3(0,.48,0),Vector3(.28,.52,.28),Art.mat(Color("#95d9cb"),.35,1.2),4,8)
	orb.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var label_node:=Label3D.new();label_node.text=txt;label_node.position=Vector3(0,1.63,0)
	label_node.font_size=45;label_node.pixel_size=.0045;label_node.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	label_node.modulate=Color("#a6e6d6");label_node.outline_size=7;n.add_child(label_node)
	return n

func enemy_active(m:CryptFighter)->bool:
	return (m.room==-1 if zone=="wilds" else m.room==current_room)

func ground_at(p:Vector3)->Vector3:
	return wilds.nearest_ground(p) if zone=="wilds" else dungeon.nearest_ground(p)

func has_ground(p:Vector3)->bool:
	return wilds.has_ground(p) if zone=="wilds" else dungeon.has_ground(p)

func switch_zone(next:String,p:Vector3,announce:=true)->void:
	zone=next
	var outdoors:=zone=="wilds"
	wilds.visible=outdoors;wilds.set_process(outdoors)
	dungeon.visible=not outdoors;dungeon.set_process(not outdoors)
	caretaker.visible=outdoors
	crypt_return.visible=not outdoors
	boss_return.visible=not outdoors and crypt_complete
	for m in enemies:m.visible=(m.room==-1)==outdoors
	for d in drops:(d.node as Node3D).visible=(d.node.position.z>60)==outdoors
	for q in projectiles:
		if is_instance_valid(q.node):q.node.queue_free()
	projectiles.clear()
	for e in effects:
		if is_instance_valid(e.node):e.node.queue_free()
	effects.clear()
	clear_weapon_trail()
	click_moving=false;click_target=null;attack_buffer=0.
	hero.position=p;hero.velocity=Vector3.ZERO;hero.desired_move=Vector3.ZERO
	hero.attack_time=0.;hero.strike_done=true;hero.attack_cooldown=0.;hero.dodge_time=0.;hero.hitstop=0.
	hero.invulnerable=.7
	hero.facing=Vector3.FORWARD;hero.model.rotation.y=0.
	hud.clear_controls();hud.map_open=false;hud.inventory_open=false
	target_ring.hide();destination_ring.hide()
	if not outdoors:
		current_room=0 if p.z>0 else (1 if p.z>-21 else 2)
		world_env.background_color=Color("#17282c");world_env.ambient_light_color=Color("#a0b3b3")
		world_env.ambient_light_energy=.58;world_env.tonemap_exposure=.92
		world_env.fog_light_color=Color("#223c40");world_env.fog_density=.012
		key_light.light_color=Color("#b0c8ca");key_light.light_energy=.48
		player_torch.light_energy=.39;camera.size=11.8
	else:
		world_env.background_color=Color("#28332d");world_env.ambient_light_color=Color("#c1ccbb")
		world_env.ambient_light_energy=.67;world_env.tonemap_exposure=1.02
		world_env.fog_light_color=Color("#617467");world_env.fog_density=.015
		key_light.light_color=Color("#e9d7ae");key_light.light_energy=.91
		player_torch.light_energy=.08;camera.size=13.7
	camera_focus=hero.position+Vector3(0,.4,-.7);snap_camera()
	current_area=""
	if announce:
		hud.notify("Cinderwood" if outdoors else "Ashen Crypt — The First Seal")
		ring_effect(p,1.4,fx_teal,.6)
	interaction_cd=.25

func nearby_action()->String:
	if not is_instance_valid(hero) or hero.dead:return ""
	if zone=="wilds":
		if flat_dist(hero.position,AshenWilds.KEEPER)<2.7:return "TALK / REST"
		if flat_dist(hero.position,AshenWilds.ENTRY)<2.7:return "ENTER CRYPT"
	else:
		if flat_dist(hero.position,CRYPT_EXIT)<2.3 or (crypt_complete and flat_dist(hero.position,BOSS_EXIT)<2.4):return "RETURN TO WILDS"
	return ""

func interact()->void:
	if state!="play" or hud.inventory_open or hud.map_open or interaction_cd>0:return
	match nearby_action():
		"TALK / REST":
			hero.hp=hero.max_hp;essence=max_essence;potions=maxi(potions,3)
			interaction_cd=.5
			if crypt_complete and not reward_claimed:
				reward_claimed=true;coins+=35
				var reward:Dictionary={"name":"Mara's Oath","slot":"relic","power":6,"vitality":16,"armor":2,"rarity":"rare","icon":"relic"}
				if items.size()<BAG_LIMIT:items.append(reward)
				else:
					spawn_loot(hero.position,true);drops[-1].item=reward
				hud.notify("Mara: You have brought the forgotten home.  +35 ash")
			elif not spoke_to_keeper:
				spoke_to_keeper=true
				hud.notify("Mara: Follow the northern road to the Ashen Crypt.")
			else:hud.notify("Mara: Rest here. Life and draughts restored.")
			ring_effect(hero.position,1.45,fx_teal,.6);sfx.play("memory",.6)
		"ENTER CRYPT":
			switch_zone("crypt",AshenDungeon.SPAWN)
		"RETURN TO WILDS":
			switch_zone("wilds",AshenWilds.RETURN)

func respawn()->void:
	if not hero.dead:return
	hero.dead=false;hero.hp=hero.max_hp;hero.death_time=0.0;hero.hurt_time=0.
	hero.model.rotation=Vector3.ZERO;hero.model.position=Vector3.ZERO;hero.hips.position.y=.82
	hero.collision_layer=2;hero.collision_mask=1|4
	potions=maxi(potions,3);essence=max_essence
	state="play";hud.mode=state
	switch_zone("wilds",AshenWilds.SPAWN)
	hud.notify("Returned to Emberhollow")

func start()->void:
	state="play";hud.mode=state
	hud.notify("Speak to Mara or follow the northern road.")
	if not test_mode and not visual_mode:
		if music==null and ResourceLoader.exists("res://assets/audio/vale_of_ash.ogg"):
			music=AudioStreamPlayer.new()
			music.stream=load("res://assets/audio/vale_of_ash.ogg")
			if music.stream is AudioStreamOggVorbis:music.stream.loop=true
			music.volume_db=-22.0;add_child(music);music.play()
		sfx.play("memory",0.6)

func stat_total(stat:String)->int:
	var result:=0
	for item:Dictionary in equipment.values():result+=int(item.get(stat,0))
	return result

func refresh_gear()->void:
	var previous:=hero.max_hp
	hero.max_hp=100.0+(hero_level-1)*14.0+stat_total("vitality")
	hero.hp=clampf(hero.hp+maxf(0,hero.max_hp-previous),1,hero.max_hp)
	hero.defense=float(stat_total("armor"))
	update_hud()

func equip_item(i:int)->void:
	if i<0 or i>=items.size():return
	var item:Dictionary=items[i]
	var slot:String=item.get("slot","weapon")
	if slot not in ["weapon","head","chest","relic"]:return
	items.remove_at(i)
	if equipment.has(slot):items.insert(i,equipment[slot])
	equipment[slot]=item
	hud.selected_index=-1
	hud.selected_slot=slot
	hud.notify("Equipped "+str(item["name"]))
	refresh_gear()

func unequip_item(slot:String)->void:
	if not equipment.has(slot) or items.size()>=BAG_LIMIT:return
	if slot=="weapon":return
	items.append(equipment[slot]);equipment.erase(slot)
	hud.selected_slot="";hud.selected_index=items.size()-1
	refresh_gear()

func setup_portrait()->void:
	if not is_instance_valid(hero):return
	await get_tree().process_frame
	portrait_view=SubViewport.new()
	portrait_view.size=Vector2i(330,430)
	portrait_view.own_world_3d=true
	portrait_view.transparent_bg=true
	portrait_view.render_target_update_mode=SubViewport.UPDATE_DISABLED
	portrait_view.msaa_3d=Viewport.MSAA_2X
	add_child(portrait_view)
	var world:=Node3D.new();portrait_view.add_child(world)
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR;env.background_color=Color("#181715")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#c8c0aa");env.ambient_light_energy=.85
	var we:=WorldEnvironment.new();we.environment=env;world.add_child(we)
	portrait_model=hero.model.duplicate() as Node3D
	portrait_model.position=Vector3.ZERO
	portrait_model.rotation=Vector3.ZERO
	world.add_child(portrait_model)
	var light:=DirectionalLight3D.new();light.light_color=Color("#e8c9a0");light.light_energy=1.4
	light.rotation_degrees=Vector3(-35,-140,0);world.add_child(light)
	var rim:=DirectionalLight3D.new();rim.light_color=Color("#7eafb9");rim.light_energy=.9
	rim.rotation_degrees=Vector3(-25,45,0);world.add_child(rim)
	var cam:=Camera3D.new();cam.projection=Camera3D.PROJECTION_ORTHOGONAL;cam.size=2.35
	world.add_child(cam);cam.position=Vector3(2.0,1.35,-4.4);cam.look_at(Vector3(0,.93,0));cam.current=true
	hud.portrait=portrait_view.get_texture()

func on_command(action:String)->void:
	match action:
		"start":start()
		"restart":respawn()
		"interact":interact()
		"map":
			if state=="play":
				hud.map_open=not hud.map_open;hud.inventory_open=false
				click_moving=false;click_target=null;hud.clear_controls();attack_buffer=0.
		"close_map":hud.map_open=false;hud.clear_controls()
		"inventory":
			hud.inventory_open=not hud.inventory_open
			hud.map_open=false
			hud.selected_index=-1;hud.selected_slot="weapon"
			click_moving=false;click_target=null;attack_buffer=0
			hud.clear_controls()
			if hud.inventory_open and is_instance_valid(portrait_view):portrait_view.render_target_update_mode=SubViewport.UPDATE_ONCE
		"close_inventory":
			hud.inventory_open=false;hud.clear_controls()
		"slash":
			if not request_attack("slash"):attack_buffer=.18
		"cleave":request_attack("cleave")
		"dodge":request_dodge()
		"potion":drink_potion()
		"equip_selected":equip_item(hud.selected_index)
		"unequip_selected":unequip_item(hud.selected_slot)
		_:
			if action.begins_with("item_"):
				hud.selected_index=action.trim_prefix("item_").to_int();hud.selected_slot=""
			elif action.begins_with("slot_"):
				hud.selected_slot=action.trim_prefix("slot_");hud.selected_index=-1
			elif action.begins_with("equip_"):equip_item(action.trim_prefix("equip_").to_int())

func _unhandled_input(event:InputEvent)->void:
	if state=="title":
		if event is InputEventKey and event.pressed and event.keycode==KEY_ENTER:start()
		return
	if state!="play":return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_Q,KEY_2:request_attack("cleave")
			KEY_SPACE,KEY_1:request_attack("slash")
			KEY_SHIFT:request_dodge()
			KEY_R:drink_potion()
			KEY_I: on_command("inventory")
			KEY_M: on_command("map")
			KEY_E: interact()
			KEY_ESCAPE: on_command("close_inventory");on_command("close_map")
	if hud.inventory_open or hud.map_open:return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_RIGHT:
			request_attack("cleave")
		elif event.button_index==MOUSE_BUTTON_LEFT:
			click_at(event.position)
	elif event is InputEventScreenTouch and event.pressed:
		click_at(event.position)

func click_at(screen:Vector2)->void:
	var best:=nearest_screen_enemy(screen)
	if is_instance_valid(best):
		click_target=best;click_moving=false
		if flat_dist(hero.global_position,best.global_position)<2.1:request_attack("slash",best)
		return
	var origin:=camera.project_ray_origin(screen)
	var dir:=camera.project_ray_normal(screen)
	if absf(dir.y)<0.0001:return
	var hit:=origin+dir*(-origin.y/dir.y)
	move_point=ground_at(hit)
	click_moving=true;click_target=null
	destination_ring.global_position=move_point+Vector3(0,0.035,0)
	destination_ring.show()

func nearest_screen_enemy(pos:Vector2)->CryptFighter:
	var best:CryptFighter
	var d:=53.0
	for m in enemies:
		if m.dead or not enemy_active(m):continue
		var p:=camera.unproject_position(m.global_position+Vector3.UP*(1.35 if m.kind=="boss" else 0.8))
		var e:=p.distance_to(pos)
		if e<d:best=m;d=e
	return best

func flat_dist(a:Vector3,b:Vector3)->float:
	return Vector2(a.x-b.x,a.z-b.z).length()

func flat_dir(a:Vector3,b:Vector3)->Vector3:
	var d:=b-a;d.y=0
	return d.normalized()

func nearest_enemy(r:float=9.0)->CryptFighter:
	var best:CryptFighter;var dist:=r
	for m in enemies:
		if m.dead or not enemy_active(m):continue
		var d:=flat_dist(hero.global_position,m.global_position)
		if d<dist:dist=d;best=m
	return best

func request_attack(style:String,explicit:CryptFighter=null)->bool:
	if state!="play" or hud.inventory_open or hud.map_open or hero.dead:return false
	if style=="cleave" and (essence<18 or cleave_cd>0):return false
	var target:=explicit if is_instance_valid(explicit) else nearest_enemy(3.6)
	var dir:=hero.facing
	if is_instance_valid(target):dir=flat_dir(hero.global_position,target.global_position)
	if not hero.attack(style,dir):return false
	click_moving=false
	if not is_instance_valid(explicit):click_target=null
	if style=="cleave":essence-=18;cleave_cd=2.2
	return true

func request_dodge()->void:
	if state!="play" or hud.inventory_open or hud.map_open or dodge_cd>0:return
	if hero.dodge(hero.desired_move):
		dodge_cd=0.82;click_moving=false;click_target=null
		sfx.play("swing",0.26)
		dust_puff(hero.position,-hero.facing*.65,.74)

func drink_potion()->void:
	if state!="play" or hud.inventory_open or hud.map_open or potions<=0 or hero.hp>=hero.max_hp:return
	potions-=1
	hero.hp=minf(hero.max_hp,hero.hp+43.0)
	hud.notify("Life restored")
	sfx.play("memory",0.6)
	ring_effect(hero.global_position,1.4,Color("#95c58c"),0.50)

func key_axis()->Vector2:
	var x:=float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT))-float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT))
	var y:=float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN))-float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP))
	var v:=Vector2(x,y)
	if hud.joystick.length()>0.08:v=hud.joystick
	return v.limit_length(1.0)

func world_direction(axis:Vector2)->Vector3:
	var right:=camera.global_basis.x;right.y=0;right=right.normalized()
	var back:=camera.global_basis.z;back.y=0;back=back.normalized()
	return (right*axis.x+back*axis.y).limit_length(1.0)

func update_movement()->void:
	var axis:=key_axis()
	if axis.length_squared()>0.01:
		hero.desired_move=world_direction(axis);click_moving=false;click_target=null
	elif is_instance_valid(click_target) and not click_target.dead:
		if flat_dist(hero.global_position,click_target.global_position)>1.85:
			hero.desired_move=flat_dir(hero.global_position,click_target.global_position)
		else:
			hero.desired_move=Vector3.ZERO
			request_attack("slash",click_target)
	elif click_moving:
		if flat_dist(hero.global_position,move_point)<0.18:click_moving=false
		hero.desired_move=flat_dir(hero.global_position,move_point) if click_moving else Vector3.ZERO
	else:hero.desired_move=Vector3.ZERO
	destination_ring.visible=click_moving

func update_ai(m:CryptFighter,dt:float)->void:
	if m.dead:return
	if not enemy_active(m):
		m.desired_move=Vector3.ZERO;return
	if zone=="wilds" and (hero.position.z>111.5 or flat_dist(m.position,m.goal)>13.5):
		m.desired_move=flat_dir(m.position,m.goal) if flat_dist(m.position,m.goal)>1.2 else Vector3.ZERO
		return
	var d:=flat_dist(hero.global_position,m.global_position)
	if d>10.0:
		m.desired_move=flat_dir(m.position,m.goal) if zone=="wilds" and flat_dist(m.position,m.goal)>1.4 else Vector3.ZERO;return
	m.ai_delay=maxf(0,m.ai_delay-dt)
	var range:=1.85 if m.kind!="boss" else 2.75
	if m.kind=="archer":range=6.4
	var dir:=flat_dir(m.global_position,hero.global_position)
	if m.attack_time>0:
		m.desired_move=Vector3.ZERO;return
	if d>range:
		m.desired_move=steer_around(m,dir)
	elif m.kind=="archer" and d<2.9:
		m.desired_move=-dir
	else:
		m.desired_move=Vector3.ZERO
		m.facing=dir
		if m.ai_delay<=0 and m.attack("shot" if m.kind=="archer" else ("slam" if m.kind=="boss" else "slash"),dir):
			m.ai_delay=(0.8 if m.kind=="boss" else 0.65)+rng.randf_range(0,0.45)
			if m.kind=="boss":telegraph(m.global_position,3.1,.68)

func steer_around(m:CryptFighter,dir:Vector3)->Vector3:
	# Local avoidance keeps field enemies from endlessly walking into headstones,
	# ruin walls or tree trunks. The long-distance leash still bounds encounters.
	if dir.length_squared()<.01:return Vector3.ZERO
	if not m.test_move(m.global_transform,dir*.63):return dir
	for ang:float in [.72,-.72,1.26,-1.26]:
		var candidate:=dir.rotated(Vector3.UP,ang)
		if not m.test_move(m.global_transform,candidate*.63):return candidate
	return Vector3.ZERO

func _physics_process(dt:float)->void:
	if not is_instance_valid(hero):return
	if state=="play":
		cleave_cd=maxf(0,cleave_cd-dt);dodge_cd=maxf(0,dodge_cd-dt)
		interaction_cd=maxf(0.0,interaction_cd-dt)
		essence=minf(max_essence,essence+dt*7)
		if not hud.inventory_open and not hud.map_open:
			update_movement()
			if hud.attack_held or Input.is_physical_key_pressed(KEY_SPACE) or attack_buffer>0:
				if request_attack("slash"):attack_buffer=0.0
			attack_buffer=maxf(0.0,attack_buffer-dt)
			hero.step(dt)
			update_weapon_trail(dt)
			for e in enemies:
				if (e.room==-1)!=(zone=="wilds"):continue
				if not enemy_active(e) and not e.dead:continue
				if zone=="wilds" and flat_dist(hero.position,e.position)>22.0:continue
				update_ai(e,dt);e.step(dt)
			update_drops(dt);update_projectiles(dt);update_progress()
			step_cd-=dt
			if hero.velocity.length()>1.2 and step_cd<=0:step_cd=0.42;sfx.play("step",0.38)
		else:hero.desired_move=Vector3.ZERO
		player_torch.position=hero.global_position+Vector3.UP*1.9
		update_hud()
		var nearest:=nearest_enemy(6.0)
		target_ring.visible=is_instance_valid(nearest)
		if nearest:target_ring.global_position=nearest.global_position+Vector3(0,0.035,0)
	elif state=="title":
		hero.step(dt)
		for e in enemies:
			if enemy_active(e) and flat_dist(e.position,hero.position)<18:e.step(dt)
	update_effects(dt)
	var target_focus:=hero.global_position+Vector3(0,0.4,-0.7)
	camera_focus=camera_focus.lerp(target_focus,1.0-exp(-dt*8.0))
	screen_shake=maxf(0,screen_shake-dt*2.8)
	snap_camera()

func snap_camera()->void:
	var offset:=Vector3(11.0,18.3,12.5)
	var shake:=Vector3.ZERO
	if screen_shake>0:shake=Vector3(rng.randf_range(-1,1),0,rng.randf_range(-1,1))*screen_shake*0.13
	camera.position=camera_focus+offset+shake
	camera.look_at(camera_focus)

func on_strike(attacker:CryptFighter,style:String)->void:
	if state!="play":return
	if attacker==hero:
		var power:=hero.damage+float(stat_total("power"))+(hero_level-1)*3.0
		var radius:=3.2 if style=="cleave" else 2.3
		var threshold:float=-0.55 if style=="cleave" else 0.12
		slash_effect(attacker.global_position,attacker.facing,radius,style=="cleave")
		sfx.play("heavy_swing" if style=="cleave" else "swing",0.73)
		var hit:=false
		for e in enemies:
			if e.dead or not enemy_active(e):continue
			var dir:=flat_dir(hero.global_position,e.global_position)
			if flat_dist(hero.global_position,e.global_position)<=radius+0.15 and dir.dot(hero.facing)>=threshold:
				var amount:=roundf(power*(1.65 if style=="cleave" else 1.0)*rng.randf_range(0.92,1.09))
				if e.receive_hit(amount,hero.global_position):
					hit=true
					impact(e.global_position,dir,Color("#f9d4a2"),style=="cleave")
		if hit:
			screen_shake=0.57 if style=="cleave" else 0.23
			hero.hitstop=.042 if style=="cleave" else .024
			sfx.play("heavy_hit" if style=="cleave" else "hit",.9)
	elif not hero.dead and enemy_active(attacker):
		if style=="shot":spawn_projectile(attacker.global_position+Vector3.UP*1.0,flat_dir(attacker.global_position,hero.global_position),attacker.damage)
		else:
			var rad:=3.1 if style=="slam" else 1.95
			slash_effect(attacker.global_position,attacker.facing,rad,style=="slam",Color("#c66d52"))
			var dir:=flat_dir(attacker.global_position,hero.global_position)
			if flat_dist(attacker.global_position,hero.global_position)<rad and (dir.dot(attacker.facing)>0.05 or style=="slam"):
				hero.receive_hit(attacker.damage,attacker.global_position)

func on_hurt(victim:CryptFighter,amount:float)->void:
	var color:=Color("#e6a093") if victim==hero else Color("#f4d3a4")
	damage_text(victim.global_position+Vector3.UP*(2.2 if victim.kind=="boss" else 1.85),str(int(amount)),color)
	if victim==hero:shockwave(victim.global_position,.68,Color("#d46d55"),.20)
	if victim==hero:screen_shake=0.25;sfx.play("hit",0.65)

func on_killed(victim:CryptFighter)->void:
	if victim==hero:
		state="dead";hud.mode=state;return
	kills+=1
	if victim.room==-1:field_kills+=1
	else:room_counts[victim.room]-=1
	experience+=35 if victim.kind=="boss" else 15
	coins+=rng.randi_range(5,11)
	if kills%2==0 or victim.kind=="boss":spawn_loot(victim.global_position,victim.kind=="boss")
	if kills%4==0:potions+=1
	while experience>=xp_next:
		experience-=xp_next;hero_level+=1;xp_next+=30
		refresh_gear();hero.hp=minf(hero.max_hp,hero.hp+15)
		hud.notify("LEVEL %d — vitality and strike power increased"%hero_level)
		ring_effect(hero.global_position,2.2,fx_teal,0.75)
		sfx.play("memory",0.9)
	if victim.room==-1:
		if field_kills==field_total:
			hud.notify("Cinderwood cleared — all field encounters defeated")
			coins+=20;potions+=1
		return
	if room_counts[victim.room]<=0 and not room_done[victim.room]:
		room_done[victim.room]=true
		if victim.room<2:
			dungeon.unlock_gate(victim.room)
			hud.notify("Seal broken — descend deeper")
			potions+=1
			sfx.play("memory",0.8)
		else:
			crypt_complete=true;boss_return.show()
			hud.notify("The Ashen Keeper has fallen — return to Mara")
			write_record()

func write_record()->void:
	if test_mode or visual_mode:return
	var old:=0
	if FileAccess.file_exists(save_path):
		var r:=FileAccess.open(save_path,FileAccess.READ)
		var p:Variant=JSON.parse_string(r.get_as_text())
		if p is Dictionary:old=int(p.get("best_kills",0))
	var f:=FileAccess.open(save_path,FileAccess.WRITE)
	if f:f.store_string(JSON.stringify({"best_kills":maxi(old,kills),"completed":true,"version":VERSION}))

func update_progress()->void:
	if zone=="wilds":
		var next_area:=wilds.location_name(hero.position)
		if next_area!=current_area:
			current_area=next_area
		return
	if current_room==0 and room_done[0] and hero.position.z<0.0:
		current_room=1;hud.notify("The Hollow Nave")
	if current_room==1 and room_done[1] and hero.position.z<-21.0:
		current_room=2;hud.notify("The Keeper's Reliquary")

func make_ring(parent:Node3D,r:float,color:Color,strength:float=0.65)->MeshInstance3D:
	var material:=StandardMaterial3D.new()
	material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color=Color(color.r,color.g,color.b,strength)
	material.cull_mode=BaseMaterial3D.CULL_DISABLED
	var mesh:=TorusMesh.new();mesh.inner_radius=r*0.89;mesh.outer_radius=r;mesh.rings=24;mesh.ring_segments=8
	var n:=Art.mesh(parent,mesh,material)
	n.scale.y=0.065;n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n

func ring_effect(p:Vector3,r:float,c:Color,duration:float)->void:
	var n:=make_ring(self,r,c,0.82)
	n.position=p+Vector3.UP*0.055
	effects.append({"node":n,"life":duration,"max":duration,"kind":"ring","base":n.scale})

func telegraph(p:Vector3,r:float,duration:float)->void:
	var n:=make_ring(self,r,Color("#e0754d"),0.9)
	n.position=p+Vector3.UP*0.065
	effects.append({"node":n,"life":duration,"max":duration,"kind":"warning","base":n.scale})

func clear_weapon_trail()->void:
	trail_history.clear()
	if is_instance_valid(weapon_trail):
		(weapon_trail.mesh as ImmediateMesh).clear_surfaces()
		weapon_trail.hide()

func update_weapon_trail(dt:float)->void:
	if not is_instance_valid(weapon_trail):
		var m:=Art.shader("res://shaders/swing.gdshader")
		m.set_shader_parameter("tint",Color("#ffb866"));m.set_shader_parameter("trail",1.0)
		m.set_shader_parameter("intensity",1.12)
		weapon_trail=Art.mesh(self,ImmediateMesh.new(),m)
		weapon_trail.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		weapon_trail.hide()
	for i in range(trail_history.size()-1,-1,-1):
		trail_history[i].age=float(trail_history[i].age)+dt
		if trail_history[i].age>.17:trail_history.remove_at(i)
	if hero.attack_time>0 and hero.attack_total>0:
		var t:=1.0-hero.attack_time/hero.attack_total
		if t>.12 and t<.77 and is_instance_valid(hero.blade):
			var base:=hero.blade.to_global(Vector3(0,.29,0))
			var tip:=hero.blade.to_global(Vector3(0,1.21,0))
			if trail_history.is_empty() or tip.distance_to(trail_history[-1].tip)>.028:
				trail_history.append({"base":base,"tip":tip,"age":0.})
	if trail_history.size()<2:
		weapon_trail.hide();return
	var mesh:=weapon_trail.mesh as ImmediateMesh
	mesh.clear_surfaces();mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(trail_history.size()-1):
		var a:Dictionary=trail_history[i];var b:Dictionary=trail_history[i+1]
		var u0:=clampf(1.0-float(a.age)/.17,0,1);var u1:=clampf(1.0-float(b.age)/.17,0,1)
		var vertices:Array[Vector3]=[a.base,a.tip,b.base,b.tip]
		for k:int in [0,1,3,0,3,2]:
			mesh.surface_set_uv(Vector2(u0 if k<2 else u1,float(k%2)))
			mesh.surface_add_vertex(vertices[k])
	mesh.surface_end()
	var mat:ShaderMaterial=weapon_trail.material_override
	mat.set_shader_parameter("tint",Color("#ff9d46") if hero.attack_style=="cleave" else Color("#f6ddad"))
	weapon_trail.show()

func slash_effect(p:Vector3,dir:Vector3,r:float,wide:bool,c:Color=Color("#f4bb76"))->void:
	# A fast cutting crest with several curved, trailing filaments.
	# No single uniformly transparent crescent: each layer has its own radius,
	# timing, tapered profile and core, and the held sword has a true pose trail.
	var span:=3.78 if wide else 2.23
	var center:=atan2(dir.x,dir.z)
	var count:=32
	for layer in (4 if wide else 3):
		var v:=PackedVector3Array();var uv:=PackedVector2Array()
		for i in count:
			var u0:=float(i)/count;var u1:=float(i+1)/count
			var verts:Array[Vector3]=[]
			for u:float in [u0,u1]:
				var a:=center-span*.53+span*u+float(layer)*.10
				var wave:=pow(sin(PI*u),.65)
				var outer:=r*(.81+.15*wave)-float(layer)*(.14 if wide else .12)
				var width:float=(.72 if wide else .44)*wave+.015
				if layer>0:width=(.09+.07*wave)*(.9 if layer==1 else .54)
				var y:=.55+wave*(.75 if wide else .42)+.31*(u-.5)+float(layer)*.055
				for j in 2:
					var radial:=outer-width*(1-j)
					verts.append(Vector3(sin(a)*radial,y+(j-.5)*.11,cos(a)*radial))
			for k:int in [0,1,3,0,3,2]:
				v.append(verts[k]);uv.append(Vector2(u0 if k<2 else u1,float(k%2)))
		var mat:=Art.shader("res://shaders/swing.gdshader")
		mat.set_shader_parameter("tint",c if layer==0 else c.lightened(.23))
		mat.set_shader_parameter("progress",.50-float(layer)*.08)
		mat.set_shader_parameter("intensity",1.04 if layer==0 else .72)
		var m:=Art.mesh(self,Art.mesh_from_triangles(v,PackedColorArray(),uv),mat,p)
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var duration:float=(.31 if wide else .21)+float(layer)*.025
		effects.append({"node":m,"life":duration,"max":duration,"kind":"slash","base":Vector3.ONE,"offset":float(layer)*.08})
	burst(p+dir*r*.72+Vector3.UP*.8,dir,c,28 if wide else 12,wide)
	if wide:
		shockwave(p,r*1.18,c,.44)
		for j in range(6):
			var ang:=center-1.55+float(j)*.62
			dust_puff(p+Vector3(sin(ang),0,cos(ang))*r*.46,Vector3(sin(ang),0,cos(ang))*.8,.9)
		flash_light(p+Vector3.UP*.85,c,2.2,.18)

func burst(p:Vector3,dir:Vector3,c:Color,count:int,big:=false)->void:
	# Each burst is a single MultiMesh draw. Spark geometry stretches with
	# velocity and fades through its lifetime, with a small bright hot core.
	var mesh:=BoxMesh.new();mesh.size=Vector3(.035,.19,.035)
	var material:=StandardMaterial3D.new();material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo=true;material.albedo_color=Color.WHITE
	material.emission_enabled=true;material.emission=Color("#f39f4e");material.emission_energy_multiplier=.55
	var transforms:Array[Transform3D]=[]
	var colors:Array[Color]=[]
	var positions:Array[Vector3]=[]
	var velocities:Array[Vector3]=[]
	var scales:Array[float]=[]
	for i in count:
		var q:Vector3=(dir.normalized()*.62+Vector3(rng.randf_range(-1,1),rng.randf_range(.12,1.25),rng.randf_range(-1,1))).normalized()
		var vel:=q*rng.randf_range(2.7,7.8 if big else 5.8)
		var origin:=p+Vector3(rng.randf_range(-.10,.10),rng.randf_range(-.08,.08),rng.randf_range(-.1,.1))
		var sc:=rng.randf_range(.55,1.4)
		positions.append(origin);velocities.append(vel);scales.append(sc)
		var basis:=Basis(Quaternion(Vector3.UP,vel.normalized())).scaled(Vector3(sc,sc*1.44,sc))
		transforms.append(Transform3D(basis,origin));colors.append(c.lerp(Color("#fff1c2"),rng.randf_range(.22,.85)))
	var node:=Art.multimesh(self,mesh,material,transforms,colors,false)
	var life:=.47 if big else .32
	effects.append({"node":node,"life":life,"max":life,"kind":"sparks","base":Vector3.ONE,"positions":positions,"velocities":velocities,"scales":scales,"colors":colors})

func shockwave(p:Vector3,r:float,col:Color,duration:float)->void:
	var plane:=PlaneMesh.new();plane.size=Vector2.ONE*r*2.
	var mat:=Art.shader("res://shaders/impact.gdshader")
	mat.set_shader_parameter("tint",col);mat.set_shader_parameter("mode",0.)
	var n:=Art.mesh(self,plane,mat,p+Vector3.UP*.045,Vector3.ONE*.25)
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	effects.append({"node":n,"life":duration,"max":duration,"kind":"shock","base":Vector3.ONE})

func dust_puff(p:Vector3,dir:Vector3,sz:float)->void:
	var plane:=QuadMesh.new();plane.size=Vector2.ONE*sz
	var mat:=Art.shader("res://shaders/dust.gdshader");mat.set_shader_parameter("seed",rng.randf()*14.)
	var n:=Art.mesh(self,plane,mat,p+Vector3.UP*.19)
	n.rotation=camera.rotation;n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	effects.append({"node":n,"life":.58,"max":.58,"kind":"dust","base":Vector3.ONE,"velocity":dir})

func flash_light(p:Vector3,c:Color,energy:float,duration:float)->void:
	var n:=OmniLight3D.new();n.position=p;n.light_color=c;n.omni_range=3.5;n.light_energy=energy;n.shadow_enabled=false
	add_child(n);effects.append({"node":n,"life":duration,"max":duration,"kind":"light","base":Vector3.ONE,"energy":energy})

func impact(p:Vector3,dir:Vector3,c:Color,heavy:bool)->void:
	burst(p+Vector3.UP*.95,dir,c,34 if heavy else 20,heavy)
	var plane:=QuadMesh.new();plane.size=Vector2.ONE*(1.15 if heavy else .71)
	var mat:=Art.shader("res://shaders/impact.gdshader")
	mat.set_shader_parameter("tint",c);mat.set_shader_parameter("mode",1.)
	var flash:=Art.mesh(self,plane,mat,p+Vector3.UP*.92)
	flash.rotation=camera.rotation;flash.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	effects.append({"node":flash,"life":.17,"max":.17,"kind":"impact_flash","base":Vector3.ONE})
	if heavy:
		shockwave(p,1.0,Color("#f3a758"),.27)
		dust_puff(p,dir*.8,.84)

func damage_text(p:Vector3,txt:String,c:Color)->void:
	var l:=Label3D.new();l.text=txt;l.font_size=42;l.pixel_size=0.0032;l.modulate=c
	l.billboard=BaseMaterial3D.BILLBOARD_ENABLED;l.outline_size=6
	l.position=p;add_child(l)
	effects.append({"node":l,"life":0.75,"max":0.75,"kind":"number","base":Vector3.ONE})

func update_effects(dt:float)->void:
	for i in range(effects.size()-1,-1,-1):
		var e:Dictionary=effects[i];var n:Node3D=e.node
		e.life=float(e.life)-dt
		if e.life<=0 or not is_instance_valid(n):
			if is_instance_valid(n):n.queue_free()
			effects.remove_at(i);continue
		var fraction:float=e.life/e.max
		match str(e.kind):
			"slash":
				var mat:ShaderMaterial=(n as MeshInstance3D).material_override
				mat.set_shader_parameter("fade",pow(fraction,.65))
				mat.set_shader_parameter("progress",1.0-fraction+.50-float(e.get("offset",0.0)))
				n.scale=Vector3.ONE*(1.0+(1.0-fraction)*.12)
			"impact_flash","shock","dust":
				var mat:ShaderMaterial=(n as MeshInstance3D).material_override
				mat.set_shader_parameter("fade",pow(fraction,.8))
				var phase:=1.0-fraction
				if e.kind=="shock":
					mat.set_shader_parameter("phase",phase);n.scale=Vector3.ONE*(.28+.82*phase)
				elif e.kind=="dust":
					n.scale=Vector3.ONE*(.55+phase*1.25);n.position+=(e.velocity as Vector3)*dt+Vector3.UP*dt*.19
				else:
					mat.set_shader_parameter("phase",phase);n.scale=Vector3.ONE*(.8+phase*.65)
			"light":
				(n as OmniLight3D).light_energy=float(e.energy)*pow(fraction,2.)
			"sparks":
				var mm:MultiMesh=(n as MultiMeshInstance3D).multimesh
				var positions:Array[Vector3]=e.positions;var velocities:Array[Vector3]=e.velocities
				var shapes:Array[float]=e.scales;var colors:Array[Color]=e.colors
				for j in mm.instance_count:
					var vel:=velocities[j]
					vel.y-=8.0*dt;vel*=1.-minf(.9,dt*1.7)
					positions[j]+=vel*dt
					if positions[j].y<.035:positions[j].y=.035;vel.y=absf(vel.y)*.25;vel*=.72
					velocities[j]=vel
					var size_value:=shapes[j]*clampf(fraction*2.0,.04,1.)
					var orientation:=Quaternion(Vector3.UP,vel.normalized()) if vel.length_squared()>.001 else Quaternion.IDENTITY
					var basis:=Basis(orientation).scaled(Vector3(size_value,size_value*(1.0+vel.length()*.23),size_value))
					mm.set_instance_transform(j,Transform3D(basis,positions[j]))
					mm.set_instance_color(j,colors[j]*clampf(fraction*1.7,0.,1.))
			"number":
				n.position.y+=dt*0.73
				(n as Label3D).modulate.a=minf(1.0,fraction*2.5)
			"warning":
				n.scale=Vector3(1.0+0.14*sin((1-fraction)*PI),0.065,1.0+0.14*sin((1-fraction)*PI))
			_:
				n.scale=(e.base as Vector3)*(1.0+(1-fraction)*0.23)
				if n is MeshInstance3D and n.material_override is StandardMaterial3D:
					n.material_override.albedo_color.a=fraction*0.9
		effects[i]=e

func spawn_projectile(p:Vector3,dir:Vector3,damage:float)->void:
	var n:=CryptArt.pivot(self,p)
	n.rotation.y=atan2(dir.x,dir.z)
	Art.ball(n,Vector3.ZERO,Vector3(.15,.15,.30),Art.mat(Color("#f3a56b"),.35,1.1),6,12)
	Art.cone(n,Vector3(0,0,-.23),.48,.065,.005,Art.mat(Color("#df7946"),.7,.7),7).rotation.x=PI*.5
	projectiles.append({"node":n,"dir":dir,"life":2.3,"damage":damage})
func update_projectiles(dt:float)->void:
	for i in range(projectiles.size()-1,-1,-1):
		var q:Dictionary=projectiles[i];var n:Node3D=q.node
		n.position+=(q.dir as Vector3)*dt*8.8;q.life=float(q.life)-dt
		if flat_dist(n.position,hero.position)<0.54:
			hero.receive_hit(float(q.damage),n.position);q.life=0
		if q.life<=0 or not has_ground(n.position):
			n.queue_free();projectiles.remove_at(i)
		else:projectiles[i]=q

func spawn_loot(p:Vector3,rare:bool)->void:
	var n:=CryptArt.pivot(self,p)
	var roll:=rng.randf()
	var rarity:="rare" if rare or roll>.83 else ("uncommon" if roll>.45 else "common")
	var c:=Color("#d2a45c") if rarity=="rare" else Color("#77b9ca") if rarity=="uncommon" else Color("#d8d3b7")
	Art.ball(n,Vector3(0,.35,0),Vector3(.24,.49,.23),Art.mat(c,.42,.7),4,6)
	var beam:=Art.cone(n,Vector3(0,.85,0),1.3,.025,.02,Art.mat(c,.8,.6),5);beam.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ring:=make_ring(n,.35,c,.85);ring.position.y=.05
	var bonus:=rng.randi_range(3,7)+(5 if rare else 0)+hero_level+(2 if rarity=="rare" else 0)
	var slots:Array[String]=["weapon","head","chest","relic"]
	var slot:=slots[0] if kills<=2 or rare else slots[floori(kills/2.0)%4]
	var item:Dictionary={"slot":slot,"rarity":rarity,"power":0,"armor":0,"vitality":0}
	match slot:
		"weapon":
			var names:=["Ash-etched Sabre","Gravewarden Edge","Hollow Iron","Vowkeeper Blade"]
			item.name=names[rng.randi_range(0,names.size()-1)];item.icon="sword";item.power=bonus
		"head":
			item.name="Cinderwatch Helm";item.icon="helm";item.armor=bonus;item.vitality=bonus
		"chest":
			item.name="Oathforged Cuirass";item.icon="armor";item.armor=bonus+2;item.vitality=bonus*2
		"relic":
			item.name="Seal of the Nameless";item.icon="relic";item.power=ceili(bonus*.65);item.vitality=bonus*2
	drops.append({"node":n,"item":item,"age":0.0})

func update_drops(dt:float)->void:
	for i in range(drops.size()-1,-1,-1):
		var d:Dictionary=drops[i];var n:Node3D=d.node
		if (n.position.z>60)!=(zone=="wilds"):continue
		d.age=float(d.age)+dt
		n.rotation.y+=dt*1.6
		if flat_dist(hero.position,n.position)<1.22 and items.size()<BAG_LIMIT:
			items.append(d.item)
			hud.notify("Recovered: "+str(d.item.name));sfx.play("memory",0.5)
			n.queue_free();drops.remove_at(i)
		else:drops[i]=d

func update_hud()->void:
	if not hud:return
	hud.hp=hero.hp;hud.hp_max=hero.max_hp
	hud.essence=essence;hud.essence_max=max_essence
	hud.xp=experience;hud.xp_next=xp_next;hud.level=hero_level
	hud.coins=coins;hud.potions=potions;hud.kills=kills
	hud.room_index=current_room
	hud.cooldown=hero.attack_cooldown;hud.cleave_cd=cleave_cd;hud.dodge_cd=dodge_cd
	hud.items=items;hud.equipment=equipment
	hud.attack_power=int(hero.damage)+stat_total("power")+(hero_level-1)*3
	hud.armor=stat_total("armor")
	hud.world_zone=zone
	hud.player_map=Vector2(hero.position.x,hero.position.z)
	hud.player_heading=Vector2(hero.facing.x,hero.facing.z)
	hud.nearby_action=nearby_action()
	hud.crypt_complete=crypt_complete
	hud.field_kills=field_kills;hud.field_total=field_total
	hud.map_enemies.clear()
	for m in enemies:
		if not m.dead and enemy_active(m) and flat_dist(hero.position,m.position)<12.0:
			hud.map_enemies.append(Vector2(m.position.x,m.position.z))
	hud.boss_max=0
	if zone=="wilds":
		hud.area_name=wilds.location_name(hero.position)
		hud.objective="The Forgotten Oath"
		if reward_claimed:hud.subtitle="Explore Cinderwood  •  %d/%d defeated"%[field_kills,field_total]
		elif crypt_complete:hud.subtitle="Return to Mara in Emberhollow"
		elif not spoke_to_keeper and hero.position.z>112:hud.subtitle="Speak to Mara or follow the northern road"
		else:hud.subtitle="Find the Ashen Crypt  •  %d/%d field foes"%[field_kills,field_total]
	else:
		hud.area_name="ASHEN CRYPT"
		hud.objective=["The First Seal","The Hollow Nave","The Ashen Keeper"][current_room]
		hud.subtitle="Return to Cinderwood" if crypt_complete else ("Descend through the opened seal" if room_done[current_room] else "Defeat the forgotten   %d remaining"%room_counts[current_room])
		if current_room==2:
			for e in enemies:
				if e.room==2 and e.kind=="boss" and not e.dead:
					hud.boss_hp=e.hp;hud.boss_max=e.max_hp;hud.boss_name="THE ASHEN KEEPER";break

func smoke_test()->void:
	await get_tree().physics_frame
	start()
	assert(enemies.size()==11+field_total and field_total==12)
	assert(zone=="wilds" and wilds.visible and not dungeon.visible)
	var world_before:=hero.position
	click_moving=true;move_point=Vector3(4,0,114.7)
	for tick in 75:await get_tree().physics_frame
	click_moving=false
	assert(hero.position.distance_to(world_before)>2.5 and wilds.has_ground(hero.position),"Field road movement")
	hero.position=AshenWilds.KEEPER+Vector3(1.4,0,0)
	hero.hp=47;potions=1;interaction_cd=0
	interact();assert(spoke_to_keeper and hero.hp==hero.max_hp and potions==3)
	var field_enemy:=enemies[11]
	hero.position=field_enemy.position+Vector3(0,0,1.6)
	field_enemy.receive_hit(999,hero.position);assert(field_kills==1 and room_counts[0]==3)
	hero.position=AshenWilds.ENTRY;interaction_cd=0
	interact();assert(zone=="crypt" and dungeon.visible and not wilds.visible)
	assert(hero.position.distance_to(AshenDungeon.SPAWN)<.15)
	# Leave and reenter without losing the field kill.
	hero.position=CRYPT_EXIT;interaction_cd=0;interact();assert(zone=="wilds" and field_kills==1)
	hero.position=AshenWilds.ENTRY;interaction_cd=0;interact();assert(zone=="crypt")
	assert(hero.hp==hero.max_hp)
	var before:=hero.position
	click_moving=true;move_point=before+Vector3(0,0,-2.2)
	for i in 30:await get_tree().physics_frame
	click_moving=false
	assert(hero.position.distance_to(before)>0.3,"Movement")
	var e:=enemies[0]
	hero.position=e.position+Vector3(0,0,1.6)
	hero.facing=Vector3.FORWARD;hero.attack_cooldown=0
	var old_hp:=e.hp
	assert(request_attack("slash",e))
	var saw_trail:=false
	for i in 40:
		await get_tree().physics_frame
		if is_instance_valid(weapon_trail) and weapon_trail.visible and trail_history.size()>=2:saw_trail=true
	assert(saw_trail,"Weapon-pose trail generated during attack")
	assert(e.hp<old_hp,"Melee should hit")
	hero.attack_cooldown=0
	assert(request_attack("cleave",e))
	assert(essence<max_essence,"Skill spends resource")
	for i in 50:await get_tree().physics_frame
	hero.hp=60;drink_potion();assert(hero.hp>60)
	for m in enemies:
		if m.room==0 and not m.dead:m.receive_hit(999,hero.position)
	assert(room_done[0] and dungeon.blockers[0].collision_layer==0 and not dungeon.gate_nodes[0].visible)
	spawn_loot(hero.position,false)
	update_drops(0.02)
	assert(items.size()>0)
	# Choose an actual weapon, then verify an equipment swap and armour.
	items.clear()
	items.append({"name":"Test Edge","slot":"weapon","power":9,"rarity":"uncommon","icon":"sword"})
	on_command("item_0");on_command("equip_selected");assert(stat_total("power")==9)
	items.append({"name":"Test Helm","slot":"head","armor":7,"vitality":12,"rarity":"common","icon":"helm"})
	on_command("item_"+str(items.size()-1));on_command("equip_selected");assert(hero.defense==7 and hero.max_hp>=112)
	on_command("unequip_selected");assert(hero.defense==0)
	# Attack movement and recovery dodge, with strike direction locked.
	hero.attack_cooldown=0;hero.attack_time=0;hero.desired_move=Vector3.RIGHT
	assert(hero.attack("slash",Vector3.FORWARD))
	var move_start:=hero.position
	for tick in 13:hero.step(1.0/60.0)
	assert(hero.position.distance_to(move_start)>.08,"Basic attack preserves movement")
	assert(hero.facing.dot(Vector3.FORWARD)>.9,"Attack direction stays locked")
	assert(hero.dodge(Vector3.RIGHT),"Recovery dodge cancels")
	hero.dodge_time=0;hero.attack_time=0
	hero.position=Vector3(0,0,-1);update_progress();assert(current_room==1)
	for m in enemies:
		if m.room==1 and not m.dead:m.receive_hit(999,hero.position)
	hero.position=Vector3(0,0,-23);update_progress();assert(current_room==2)
	for m in enemies:
		if m.room==2 and not m.dead:m.receive_hit(999,hero.position)
	assert(crypt_complete and state=="play" and boss_return.visible)
	hero.position=BOSS_EXIT;interaction_cd=0;interact();assert(zone=="wilds")
	hero.position=AshenWilds.KEEPER+Vector3(1.4,0,0);interaction_cd=0
	var old_coins:=coins;interact();assert(reward_claimed and coins==old_coins+35)
	# Death returns to town rather than discarding the run's equipment and kills.
	hero.invulnerable=0;hero.receive_hit(9999,hero.position+Vector3.RIGHT);assert(state=="dead")
	respawn();assert(state=="play" and not hero.dead and reward_claimed and stat_total("power")>0 and crypt_complete)
	print("SMOKE PASS: movement, melee, moving attack, recovery evade, cleave, resource, potion, gates, loot, equipment swap, armor, progression, boss, world exploration, dungeon travel, quest reward, town recovery and checkpoint respawn")
	get_tree().quit()

func capture(folder:String,name_value:String)->void:
	camera_focus=hero.position+Vector3(0,0.25,-0.8);snap_camera();update_hud()
	await get_tree().process_frame;await RenderingServer.frame_post_draw
	var err:=get_viewport().get_texture().get_image().save_png(folder.path_join(name_value))
	assert(err==OK);print("CAPTURE PASS: ",name_value)

func capture_test()->void:
	var folder:="user://captures"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--screenshot-dir="):folder=arg.trim_prefix("--screenshot-dir=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	await get_tree().physics_frame
	await capture(folder,"01-title.png")
	start()
	hud.touch_mode=true
	hero.position=Vector3(1.2,0,123.0);hud.toast_timer=0
	await capture(folder,"06-village.png")
	hero.position=Vector3(-16.1,0,101.1)
	enemies[13].position=Vector3(-17.3,0,99.8)
	hero.facing=flat_dir(hero.position,enemies[13].position)
	slash_effect(hero.position,hero.facing,3.2,true)
	impact(enemies[13].position,hero.facing,Color("#f9d4a2"),true)
	update_effects(.08)
	await capture(folder,"07-wild-combat.png")
	hud.map_open=true
	await capture(folder,"08-world-map.png")
	hud.map_open=false
	hero.position=AshenWilds.ENTRY+Vector3(0,0,1.1)
	await capture(folder,"09-crypt-entrance.png")
	switch_zone("crypt",AshenDungeon.SPAWN,false)
	hud.touch_mode=false
	hero.position=Vector3(0,0,9.3)
	enemies[0].position=Vector3(-1.1,0,7.7);enemies[1].position=Vector3(2.0,0,7.5)
	hero.facing=flat_dir(hero.position,enemies[0].position)
	slash_effect(hero.position,hero.facing,2.3,false)
	impact(enemies[0].position,hero.facing,Color("#f9d4a2"),false)
	update_effects(.05)
	await capture(folder,"02-combat.png")
	hud.touch_mode=true
	await capture(folder,"03-tablet.png")
	items.clear()
	items.append({"name":"Gravewarden Edge","slot":"weapon","power":9,"rarity":"rare","icon":"sword"})
	items.append({"name":"Oathforged Cuirass","slot":"chest","armor":8,"vitality":14,"rarity":"uncommon","icon":"armor"})
	items.append({"name":"Seal of the Nameless","slot":"relic","power":4,"vitality":8,"rarity":"rare","icon":"relic"})
	items.append({"name":"Cinderwatch Helm","slot":"head","armor":5,"vitality":4,"rarity":"common","icon":"helm"})
	on_command("inventory");on_command("item_0")
	await get_tree().process_frame
	await capture(folder,"05-inventory.png")
	on_command("close_inventory")
	current_room=2;hero.position=Vector3(0,0,-26.0);hud.touch_mode=false
	await capture(folder,"04-keeper.png")
	print("VISUAL CAPTURE COMPLETE");get_tree().quit()
