extends Node3D

const VERSION:="0.7.0"
var class_id:="warden"
var talents:Dictionary={}
var signature_cd:=0.0
var cast_point:=Vector3.ZERO
var run_path:="user://cinderwood_run_v1.json"
var run_elapsed:=0.0
var run_active:=false
const STARTER:={"name":"Wanderer's Blade","slot":"weapon","power":0,"armor":0,"vitality":0,"rarity":"common","icon":"sword"}
const BAG_LIMIT:=20
var dungeon:AshenDungeon
var sanctum:FenSanctum
var sanctum_return:Node3D
var sanctum_boss_return:Node3D
var sanctum_complete:=false
var fen_reward_claimed:=false
var dangers:Array[Dictionary]=[]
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
var room_counts:Array[int]=[0,0,0,0,0,0]
var room_done:Array[bool]=[false,false,false,false,false,false]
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
	sanctum=FenSanctum.new();sanctum.position=FenSanctum.ORIGIN;add_child(sanctum)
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
	hud.has_save=not read_run().is_empty()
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
	# v0.6's first twenty-three enemy indices are permanent save IDs.
	for data:Array in [
		["hound",Vector3(37,0,98.5)],["hound",Vector3(44,0,100.5)],["bulwark",Vector3(43,0,96.4)],
		["hexer",Vector3(59,0,104.2)],["hound",Vector3(61,0,108.1)],["bulwark",Vector3(58,0,101.5)],
		["hound",Vector3(49,0,84)],["hexer",Vector3(52,0,85.6)],["bulwark",Vector3(54,0,82.4)],
		["hound",Vector3(65,0,87)],["hexer",Vector3(67,0,84)],["hound",Vector3(62,0,88.2)],
		["hound",Vector3(48,0,112)],["hexer",Vector3(46,0,111.3)]]:
		var mob:=spawn_fighter(data[0],data[1],-1)
		enemies.append(mob);field_total+=1
	for data:Array in [
		["hound",Vector3(-19,0,8.2),3],["hound",Vector3(-22,0,10.5),3],["hexer",Vector3(-22,0,4.7),3],["bulwark",Vector3(-17,0,5.5),3],
		["bulwark",Vector3(18,0,8),4],["hexer",Vector3(21,0,4.5),4],["hound",Vector3(21.8,0,10.1),4],["hexer",Vector3(16.9,0,11.5),4],
		["fen_boss",Vector3(0,0,-15.7),5],["hound",Vector3(-4.8,0,-13),5],["hound",Vector3(5.1,0,-13.2),5]]:
		var mob:=spawn_fighter(data[0],FenSanctum.ORIGIN+(data[1] as Vector3),int(data[2]))
		enemies.append(mob);room_counts[mob.room]+=1
	caretaker=CryptFighter.new();caretaker.kind="npc";caretaker.room=-1
	caretaker.position=AshenWilds.KEEPER;add_child(caretaker)
	caretaker.enabled=false;caretaker.facing=Vector3(0,0,1);caretaker.model.rotation.y=PI
	var nameplate:=Label3D.new();nameplate.text="MARA";nameplate.position=Vector3(0,2.1,0)
	nameplate.font_size=45;nameplate.pixel_size=.0046;nameplate.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	nameplate.modulate=Color("#e3c78d");nameplate.outline_size=8;caretaker.add_child(nameplate)
	crypt_return=exit_marker(CRYPT_EXIT,"RETURN TO CINDERWOOD")
	boss_return=exit_marker(BOSS_EXIT,"RETURN TO CINDERWOOD")
	sanctum_return=exit_marker(FenSanctum.EXIT,"RETURN TO BLACKFEN")
	sanctum_boss_return=exit_marker(FenSanctum.BOSS_EXIT,"RETURN TO BLACKFEN")
	target_ring=make_ring(self,0.55,Color("#b7764f"),0.85)
	target_ring.hide()
	destination_ring=make_ring(self,0.36,Color("#73b7ae"),0.66)
	destination_ring.hide()
	switch_zone("wilds",AshenWilds.SPAWN,false)
	update_hud()

func spawn_fighter(kind:String,pos:Vector3,index:int)->CryptFighter:
	var f:=CryptFighter.new()
	f.kind=kind;f.class_id=class_id;f.room=index;f.position=pos;add_child(f)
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

func room_zone(room:int)->String:
	return "wilds" if room==-1 else "crypt" if room<3 else "sanctum"

func position_zone(p:Vector3)->String:
	return "wilds" if p.z>60 else "sanctum" if p.x>85 else "crypt"

func enemy_active(m:CryptFighter)->bool:
	if room_zone(m.room)!=zone:return false
	if zone=="wilds":return true
	if zone=="sanctum":return m.room<5 or (room_done[3] and room_done[4])
	return m.room==current_room

func ground_at(p:Vector3)->Vector3:
	return wilds.nearest_ground(p) if zone=="wilds" else sanctum.nearest_ground(p) if zone=="sanctum" else dungeon.nearest_ground(p)

func has_ground(p:Vector3)->bool:
	return wilds.has_ground(p) if zone=="wilds" else sanctum.has_ground(p) if zone=="sanctum" else dungeon.has_ground(p)

func switch_zone(next:String,p:Vector3,announce:=true)->void:
	zone=next
	var outdoors:=zone=="wilds"
	wilds.visible=outdoors;wilds.set_process(outdoors)
	dungeon.visible=zone=="crypt";dungeon.set_process(zone=="crypt")
	sanctum.visible=zone=="sanctum";sanctum.set_process(zone=="sanctum")
	caretaker.visible=outdoors
	crypt_return.visible=zone=="crypt"
	boss_return.visible=zone=="crypt" and crypt_complete
	sanctum_return.visible=zone=="sanctum"
	sanctum_boss_return.visible=zone=="sanctum" and sanctum_complete
	for m in enemies:
		m.visible=room_zone(m.room)==zone
		m.attack_time=0; m.strike_done=true;m.lunge_left=0.;m.desired_move=Vector3.ZERO
	for d in drops:(d.node as Node3D).visible=position_zone(d.node.position)==zone
	for h in dangers:
		if is_instance_valid(h.node):h.node.queue_free()
	dangers.clear()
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
	hud.clear_controls();hud.map_open=false;hud.inventory_open=false;hud.tree_open=false
	target_ring.hide();destination_ring.hide()
	if zone=="crypt":
		current_room=0 if p.z>0 else (1 if p.z>-21 else 2)
		world_env.background_color=Color("#17282c");world_env.ambient_light_color=Color("#a0b3b3")
		world_env.ambient_light_energy=.58;world_env.tonemap_exposure=.92
		world_env.fog_light_color=Color("#223c40");world_env.fog_density=.012
		key_light.light_color=Color("#b0c8ca");key_light.light_energy=.48
		player_torch.light_energy=.39;camera.size=11.8
	elif zone=="sanctum":
		current_room=3
		world_env.background_color=Color("#102426");world_env.ambient_light_color=Color("#90b6b4")
		world_env.ambient_light_energy=.58;world_env.tonemap_exposure=.84
		world_env.fog_light_color=Color("#17393a");world_env.fog_density=.014
		key_light.light_color=Color("#a9c7be");key_light.light_energy=.48
		player_torch.light_energy=.43;camera.size=12.5
	else:
		world_env.background_color=Color("#172524");world_env.ambient_light_color=Color("#95b1aa")
		world_env.ambient_light_energy=.52;world_env.tonemap_exposure=.88
		world_env.fog_light_color=Color("#34524c");world_env.fog_density=.010
		key_light.light_color=Color("#c9c7ad");key_light.light_energy=.67
		player_torch.light_energy=.13;camera.size=12.8
	camera_focus=hero.position+Vector3(0,.4,-.7);snap_camera()
	current_area=""
	if announce:
		hud.notify("Cinderwood" if outdoors else "Drowned Sanctum — Twin Seals" if zone=="sanctum" else "Ashen Crypt — The First Seal")
		ring_effect(p,1.4,fx_teal,.6)
	interaction_cd=.25

func nearby_action()->String:
	if not is_instance_valid(hero) or hero.dead:return ""
	if zone=="wilds":
		if flat_dist(hero.position,AshenWilds.KEEPER)<2.7:return "TALK / REST"
		if flat_dist(hero.position,AshenWilds.ENTRY)<2.7:return "ENTER CRYPT"
		if flat_dist(hero.position,AshenWilds.FEN_ENTRY)<2.8:return "ENTER SANCTUM"
	elif zone=="sanctum":
		if flat_dist(hero.position,FenSanctum.EXIT)<2.3 or (sanctum_complete and flat_dist(hero.position,FenSanctum.BOSS_EXIT)<2.4):return "RETURN TO BLACKFEN"
	else:
		if flat_dist(hero.position,CRYPT_EXIT)<2.3 or (crypt_complete and flat_dist(hero.position,BOSS_EXIT)<2.4):return "RETURN TO WILDS"
	return ""

func interact()->void:
	if state!="play" or hud.inventory_open or hud.map_open or hud.tree_open or interaction_cd>0:return
	match nearby_action():
		"TALK / REST":
			hero.hp=hero.max_hp;essence=max_essence;potions=maxi(potions,3)
			interaction_cd=.5
			if sanctum_complete and not fen_reward_claimed:
				fen_reward_claimed=true;coins+=75
				var prize:Dictionary={"name":"Heart of Blackfen","slot":"relic","power":12,"vitality":28,"armor":6,"rarity":"legendary","icon":"relic","leech":3,"skill":13,"regen":2,"item_level":5}
				if items.size()<BAG_LIMIT:items.append(prize)
				else:place_loot(hero.position,prize)
				hud.notify("Mara: Blackfen's curse has lifted.  +75 ash")
			elif crypt_complete and not reward_claimed:
				reward_claimed=true;coins+=35
				var reward:Dictionary={"name":"Mara's Oath","slot":"relic","power":6,"vitality":16,"armor":2,"rarity":"rare","icon":"relic"}
				if items.size()<BAG_LIMIT:items.append(reward)
				else:
					spawn_loot(hero.position,true);drops[-1].item=reward
				hud.notify("Mara: The eastern Sanctum is now unsealed.  +35 ash")
			elif not spoke_to_keeper:
				spoke_to_keeper=true
				hud.notify("Mara: Follow the northern road to the Ashen Crypt.")
			else:hud.notify("Mara: Rest here. Life and draughts restored.")
			ring_effect(hero.position,1.45,fx_teal,.6);sfx.play("memory",.6)
		"ENTER CRYPT":
			switch_zone("crypt",AshenDungeon.SPAWN)
		"ENTER SANCTUM":
			if not crypt_complete:hud.notify("The eastern seal requires the Ashen Keeper's defeat.")
			else:switch_zone("sanctum",FenSanctum.SPAWN)
		"RETURN TO BLACKFEN":
			switch_zone("wilds",AshenWilds.FEN_RETURN)
		"RETURN TO WILDS":
			switch_zone("wilds",AshenWilds.RETURN)
	save_run()

func respawn()->void:
	if not hero.dead:return
	hero.dead=false;hero.hp=hero.max_hp;hero.death_time=0.0;hero.hurt_time=0.
	hero.model.rotation=Vector3.ZERO;hero.model.position=Vector3.ZERO;hero.hips.position.y=.82
	hero.collision_layer=2;hero.collision_mask=1|4
	potions=maxi(potions,3);essence=max_essence
	state="play";hud.mode=state
	switch_zone("wilds",AshenWilds.SPAWN)
	hud.notify("Returned to Emberhollow")

func choose_class(id:String)->void:
	if id not in RPGData.ORDER:return
	class_id=id
	var previous:=hero
	var pos:=hero.position
	previous.hide();previous.collision_layer=0;previous.collision_mask=0;previous.queue_free()
	hero=spawn_fighter("hero",pos,-1)
	hero.model.rotation.y=0.0;hero.facing=Vector3.FORWARD
	var spec:=RPGData.data(id)
	equipment={"weapon":{"name":spec.weapon,"slot":"weapon","power":0,"rarity":"common","icon":spec.icon,"item_level":1}}
	if is_instance_valid(portrait_view):
		var world:=portrait_model.get_parent()
		portrait_model.queue_free()
		portrait_model=hero.model.duplicate() as Node3D
		portrait_model.position=Vector3.ZERO;portrait_model.rotation=Vector3.ZERO
		world.add_child(portrait_model)
		portrait_view.render_target_update_mode=SubViewport.UPDATE_ONCE
	refresh_gear()
	essence=max_essence
	update_hud()

func talent(key:String)->int:return RPGData.rank(talents,key)

func power()->float:
	return (hero.damage+stat_total("power")+(hero_level-1)*3.0)*(1.0+.08*talent("power"))

func attack_range()->float:return 2.1 if class_id=="warden" else 7.8

func start()->void:
	state="play";hud.mode=state;run_active=true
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
	var spec:=RPGData.data(class_id)
	hero.max_hp=float(spec.hp)+(hero_level-1)*14.0+stat_total("vitality")+10*talent("vitality")
	hero.hp=clampf(hero.hp+maxf(0,hero.max_hp-previous),1,hero.max_hp)
	hero.defense=float(stat_total("armor")+3*talent("armor"))
	hero.attack_speed=1.0+.01*stat_total("haste")+.06*talent("haste")
	hero.speed=float(spec.speed)*(1.0+.01*stat_total("move"))
	max_essence=60.0+stat_total("capacity")+8*talent("capacity")
	essence=minf(essence,max_essence)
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
	refresh_gear();save_run()

func unequip_item(slot:String)->void:
	if not equipment.has(slot) or items.size()>=BAG_LIMIT:return
	if slot=="weapon":return
	items.append(equipment[slot]);equipment.erase(slot)
	hud.selected_slot="";hud.selected_index=items.size()-1
	refresh_gear();save_run()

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
		"start":
			state="class_select";hud.mode=state;choose_class(class_id)
		"begin_class":
			if state=="class_select":
				start();save_run()
		"continue":
			if state=="title":load_run()
		"back_title":
			state="title";hud.mode=state
		"tree":
			if state=="play":
				hud.tree_open=not hud.tree_open;hud.inventory_open=false;hud.map_open=false
				click_moving=false;click_target=null;attack_buffer=0;hud.clear_controls()
		"close_tree":hud.tree_open=false;hud.clear_controls()
		"learn":
			var i:=hud.selected_talent
			if RPGData.can_learn(talents,hero_level,i):
				var key:String=RPGData.KEYS[i]
				talents[key]=talent(key)+1;refresh_gear();sfx.play("memory",.65);save_run()
		"reset_tree":
			talents.clear();refresh_gear();save_run()
		"signature":request_attack("signature")
		"restart":respawn()
		"interact":interact()
		"map":
			if state=="play":
				hud.map_open=not hud.map_open;hud.inventory_open=false;hud.tree_open=false
				click_moving=false;click_target=null;hud.clear_controls();attack_buffer=0.
		"close_map":hud.map_open=false;hud.clear_controls()
		"inventory":
			hud.inventory_open=not hud.inventory_open
			hud.map_open=false;hud.tree_open=false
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
			if action.begins_with("class_") and state=="class_select":choose_class(action.trim_prefix("class_"))
			elif action.begins_with("talent_"):hud.selected_talent=action.trim_prefix("talent_").to_int()
			elif action.begins_with("item_"):
				hud.selected_index=action.trim_prefix("item_").to_int();hud.selected_slot=""
			elif action.begins_with("slot_"):
				hud.selected_slot=action.trim_prefix("slot_");hud.selected_index=-1
			elif action.begins_with("equip_"):equip_item(action.trim_prefix("equip_").to_int())

func _unhandled_input(event:InputEvent)->void:
	if state=="title":
		if event is InputEventKey and event.pressed and event.keycode==KEY_ENTER:on_command("start")
		return
	if state!="play":return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_Q,KEY_2:request_attack("cleave")
			KEY_F,KEY_3:request_attack("signature")
			KEY_T:on_command("tree")
			KEY_SPACE,KEY_1:request_attack("slash")
			KEY_SHIFT:request_dodge()
			KEY_R:drink_potion()
			KEY_I: on_command("inventory")
			KEY_M: on_command("map")
			KEY_E: interact()
			KEY_ESCAPE: on_command("close_inventory");on_command("close_map");on_command("close_tree")
	if hud.inventory_open or hud.map_open or hud.tree_open:return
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
		if flat_dist(hero.global_position,best.global_position)<attack_range():request_attack("slash",best)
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
		var p:=camera.unproject_position(m.global_position+Vector3.UP*(1.35 if m.is_boss() else 0.8))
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
	if state!="play" or hud.inventory_open or hud.map_open or hud.tree_open or hero.dead:return false
	if style=="cleave" and (essence<18 or cleave_cd>0):return false
	if style=="signature" and (talent("signature")==0 or essence<30 or signature_cd>0):return false
	var target:=explicit if is_instance_valid(explicit) else nearest_enemy(3.6 if class_id=="warden" else 9.0)
	var dir:=hero.facing
	if is_instance_valid(target):dir=flat_dir(hero.global_position,target.global_position)
	if not hero.attack(style,dir):return false
	click_moving=false
	if not is_instance_valid(explicit):click_target=null
	cast_point=target.position if is_instance_valid(target) else hero.position+dir*4.0
	if style=="cleave":essence-=18;cleave_cd=2.2
	elif style=="signature":essence-=30;signature_cd=8.0*(1.0-.10*talent("recovery"))
	return true

func request_dodge()->void:
	if state!="play" or hud.inventory_open or hud.map_open or hud.tree_open or dodge_cd>0:return
	if hero.dodge(hero.desired_move):
		dodge_cd=0.82;click_moving=false;click_target=null
		sfx.play("swing",0.26)
		dust_puff(hero.position,-hero.facing*.65,.74)

func drink_potion()->void:
	if state!="play" or hud.inventory_open or hud.map_open or hud.tree_open or potions<=0 or hero.hp>=hero.max_hp:return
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
		if flat_dist(hero.global_position,click_target.global_position)>attack_range()-.25:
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
	if zone=="wilds" and ((hero.position.z>111.5 and absf(hero.position.x)<15) or flat_dist(m.position,m.goal)>16.5):
		m.desired_move=steer_around(m,flat_dir(m.position,m.goal)) if flat_dist(m.position,m.goal)>1.2 else Vector3.ZERO
		return
	var d:=flat_dist(hero.global_position,m.global_position)
	if d>(13.0 if m.is_boss() else 10.0):
		m.desired_move=steer_around(m,flat_dir(m.position,m.goal)) if zone=="wilds" and flat_dist(m.position,m.goal)>1.4 else Vector3.ZERO;return
	m.ai_delay=maxf(0,m.ai_delay-dt)
	if m.is_boss() and m.phase==1 and m.hp<=m.max_hp*.48:
		m.phase=2;m.ai_delay=minf(m.ai_delay,.4)
		shockwave(m.position,4.3,Color("#a3d8ae") if m.kind=="fen_boss" else Color("#e88b5b"),.65)
		burst(m.position+Vector3.UP*1.1,Vector3.UP,Color("#b5d8ac") if m.kind=="fen_boss" else fx_gold,35,true)
		hud.notify("VESKAR — THE FEN AWAKENS" if m.kind=="fen_boss" else "ASHEN KEEPER — THE OATH FRACTURES")
	var attack_range_value:=1.85
	match m.kind:
		"archer":attack_range_value=6.4
		"hexer":attack_range_value=7.1
		"hound":attack_range_value=4.7
		"bulwark":attack_range_value=2.5
		"boss","fen_boss":attack_range_value=7.8
	var dir:=flat_dir(m.global_position,hero.global_position)
	if m.attack_time>0 or m.lunge_left>0:
		m.desired_move=Vector3.ZERO;return
	if d>attack_range_value:
		m.desired_move=steer_around(m,dir)
	elif m.kind in ["archer","hexer"] and d<2.8 and not m.test_move(m.global_transform,-dir*.45):
		m.desired_move=-dir
	else:
		m.desired_move=Vector3.ZERO
		m.facing=dir
		if m.ai_delay>0:return
		var style:="slash"
		match m.kind:
			"archer":style="shot"
			"hexer":style="hex"
			"hound":style="rush" if d>1.65 else "slash"
			"bulwark":style="slam" if m.pattern_index%2==0 else "slash"
			"boss":
				var patterns:Array[String]=["slam","fan","rush","storm"]
				style=patterns[m.pattern_index%patterns.size()]
				if style=="slam" and d>3.5:style="rush"
				if style=="rush" and d>5.9:style="fan"
			"fen_boss":
				var patterns:Array[String]=["rot","fan","slam","storm"]
				style=patterns[m.pattern_index%patterns.size()]
				if style=="slam" and d>4.0:style="rot"
		if m.attack(style,dir):
			m.pattern_index+=1;m.attack_target=hero.position
			m.ai_delay=(.62 if m.phase==2 else 1.02) if m.is_boss() else 1.0 if m.kind=="hexer" else .62+rng.randf_range(0,.36)
			prepare_enemy_attack(m,style)

func prepare_enemy_attack(m:CryptFighter,style:String)->void:
	var windup:=m.attack_total*.56
	var c:=Color("#e17648")
	match style:
		"rush":
			show_warning(m.position+m.attack_direction*2.65,Vector2(2.3,5.4),windup,c,true,m.attack_direction)
		"slam":
			show_warning(m.position,Vector2.ONE*(7.8 if m.kind=="fen_boss" else 6.2 if m.is_boss() else 5.0),windup,c)
		"storm":
			show_warning(m.position,Vector2.ONE*4.2,windup,Color("#df8d55"))
		"hex":
			add_danger(m.attack_target,1.65,windup+.16,2.7,m.damage*.48,Color("#9dbf5d"),m)
		"rot":
			add_danger(m.attack_target,2.1,windup+.26,3.6,m.damage*.72,Color("#a6c969"),m)
			if m.phase==2:
				var side:=m.attack_direction.cross(Vector3.UP)
				for p:Vector3 in [m.attack_target+side*3.1,m.attack_target-side*3.1]:
					if has_ground(p):add_danger(p,1.55,windup+.60,2.7,m.damage*.48,Color("#a6c969"),m)
		"fan":
			for i in 3:
				var d:=m.attack_direction.rotated(Vector3.UP,float(i-1)*.28)
				show_warning(m.position+d*2.8,Vector2(.48,5.7),windup,Color("#db9d58"),true,d)

func danger_mesh(p:Vector3,dimensions:Vector2,color:Color,rectangle:bool,dir:Vector3)->MeshInstance3D:
	var plane:=PlaneMesh.new();plane.size=dimensions
	var mat:=Art.shader("res://shaders/danger_zone.gdshader")
	mat.set_shader_parameter("tint",color);mat.set_shader_parameter("rectangular",1.0 if rectangle else 0.0)
	var node:=Art.mesh(self,plane,mat,p+Vector3.UP*.055)
	if rectangle:node.rotation.y=atan2(dir.x,dir.z)
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

func show_warning(p:Vector3,dimensions:Vector2,duration:float,color:Color,rectangle:=false,dir:=Vector3.FORWARD)->void:
	var n:=danger_mesh(p,dimensions,color,rectangle,dir)
	effects.append({"node":n,"kind":"danger_warning","life":duration,"max":duration,"base":Vector3.ONE})

func add_danger(p:Vector3,radius:float,delay:float,duration:float,damage:float,color:Color,owner:CryptFighter)->void:
	var center:=ground_at(p)
	var n:=danger_mesh(center,Vector2.ONE*radius*2.0,color,false,Vector3.FORWARD)
	dangers.append({"node":n,"p":center,"radius":radius,"delay":delay,"initial":delay,"life":duration,"damage":damage,"active":false,"tick":0.0,"owner":owner,"color":color})

func update_dangers(dt:float)->void:
	for i in range(dangers.size()-1,-1,-1):
		var h:Dictionary=dangers[i]
		var n:MeshInstance3D=h.node
		var mat:ShaderMaterial=n.material_override
		if not h.active:
			if is_instance_valid(h.owner) and h.owner.dead:
				n.queue_free();dangers.remove_at(i);continue
			h.delay=float(h.delay)-dt
			mat.set_shader_parameter("progress",clampf(1.0-float(h.delay)/maxf(.01,float(h.initial)),0.0,1.0))
			if h.delay<=0:
				h.active=true;mat.set_shader_parameter("active",1.)
				shockwave(h.p,float(h.radius),h.color,.45)
				burst((h.p as Vector3)+Vector3.UP*.25,Vector3.UP,h.color,17)
				flash_light((h.p as Vector3)+Vector3.UP*.35,h.color,1.1,.2)
		if h.active:
			h.life=float(h.life)-dt;h.tick=float(h.tick)-dt
			if h.tick<=0:
				h.tick=.58
				if flat_dist(hero.position,h.p)<float(h.radius) and not hero.dead:
					hero.receive_hit(float(h.damage),h.p)
			if h.life<=0:n.queue_free();dangers.remove_at(i);continue
		dangers[i]=h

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
		run_elapsed+=dt
		if run_elapsed>=8.0:save_run()
		cleave_cd=maxf(0,cleave_cd-dt);dodge_cd=maxf(0,dodge_cd-dt);signature_cd=maxf(0,signature_cd-dt)
		interaction_cd=maxf(0.0,interaction_cd-dt)
		essence=minf(max_essence,essence+dt*(7+stat_total("regen")+1.5*talent("regen")))
		if not hud.inventory_open and not hud.map_open and not hud.tree_open:
			update_movement()
			if hud.attack_held or Input.is_physical_key_pressed(KEY_SPACE) or attack_buffer>0:
				if request_attack("slash"):attack_buffer=0.0
			attack_buffer=maxf(0.0,attack_buffer-dt)
			hero.step(dt)
			update_weapon_trail(dt)
			for e in enemies:
				if room_zone(e.room)!=zone:continue
				if not enemy_active(e) and not e.dead:continue
				if flat_dist(hero.position,e.position)>23.0:continue
				var before:=e.position
				update_ai(e,dt);e.step(dt)
				if e.lunge_left>0 and not e.lunge_hit and flat_dist(hero.position,e.position)<1.15:
					e.lunge_hit=true;hero.receive_hit(e.damage*1.15,before);impact(hero.position,e.attack_direction,Color("#d77f4c"),true)
			update_drops(dt);update_projectiles(dt);update_dangers(dt);update_progress()
			step_cd-=dt
			if hero.velocity.length()>1.2 and step_cd<=0:step_cd=0.42;sfx.play("step",0.38)
		else:hero.desired_move=Vector3.ZERO
		player_torch.position=hero.global_position+Vector3.UP*1.9
		update_hud()
		var nearest:=nearest_enemy(6.0)
		target_ring.visible=is_instance_valid(nearest)
		if nearest:target_ring.global_position=nearest.global_position+Vector3(0,0.035,0)
	elif state=="title" or state=="class_select":
		hero.step(dt)
		for e in enemies:
			if enemy_active(e) and flat_dist(e.position,hero.position)<18:e.step(dt)
	if not (state=="play" and (hud.inventory_open or hud.map_open or hud.tree_open)):update_effects(dt)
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
		if class_id!="warden":
			ranged_strike(style);return
		var amount_base:=skill_power(style)
		var radius:=4.1 if style=="signature" else 3.2 if style=="cleave" else 2.3
		var threshold:float=-1.01 if style=="signature" else -0.55 if style=="cleave" else 0.12
		if style=="signature":
			hero.guard_time=4.0;shockwave(hero.position,4.1,fx_teal,.7);ring_effect(hero.position,2.3,fx_teal,.9);flash_light(hero.position+Vector3.UP,fx_teal,3,.3)
		slash_effect(attacker.global_position,attacker.facing,radius,style=="cleave")
		sfx.play("heavy_swing" if style=="cleave" else "swing",0.73)
		var hit:=false
		for e in enemies:
			if e.dead or not enemy_active(e):continue
			var dir:=flat_dir(hero.global_position,e.global_position)
			if flat_dist(hero.global_position,e.global_position)<=radius+0.15 and dir.dot(hero.facing)>=threshold:
				if player_hit(e,amount_base,hero.global_position):
					hit=true
					impact(e.global_position,dir,Color("#f2aa63"),style=="cleave")
		if hit:
			screen_shake=0.57 if style=="cleave" else 0.23
			hero.hitstop=.042 if style=="cleave" else .024
			sfx.play("heavy_hit" if style=="cleave" else "hit",.9)
	elif not hero.dead and enemy_active(attacker):
		var pos:=attacker.global_position
		var dir:=attacker.attack_direction
		var color:=Color("#abd281") if attacker.kind in ["hexer","fen_boss"] else Color("#e49a61")
		match style:
			"shot":spawn_projectile(pos+Vector3.UP*1.0,dir,attacker.damage)
			"fan":
				var count:=5 if attacker.phase==2 else 3
				for i in count:
					var angle:=(float(i)-float(count-1)*.5)*.30
					spawn_projectile(pos+dir*.45+Vector3.UP*1.05,dir.rotated(Vector3.UP,angle),attacker.damage*.78,color,8.5)
				burst(pos+Vector3.UP*1.05,dir,color,14,true)
			"storm":
				var count:=14 if attacker.phase==2 else 10
				for i in count:
					var heading:=dir.rotated(Vector3.UP,float(i)*TAU/float(count))
					spawn_projectile(pos+heading*.70+Vector3.UP*.9,heading,attacker.damage*.7,color,7.2)
				shockwave(pos,2.1,color,.6);burst(pos+Vector3.UP*.65,Vector3.UP,color,26,true)
				if flat_dist(pos,hero.position)<2.1:hero.receive_hit(attacker.damage,pos)
			"rush":
				attacker.lunge_left=.42;attacker.lunge_hit=false
				dust_puff(pos,-dir,.9)
			"hex","rot":
				burst(pos+Vector3.UP*.9,dir,color,19,true)
				flash_light(pos+Vector3.UP*.8,color,1.3,.24)
			_:
				var rad:=3.9 if style=="slam" and attacker.kind=="fen_boss" else 3.1 if style=="slam" and attacker.is_boss() else 2.5 if style=="slam" else 1.95
				slash_effect(pos,dir,rad,style=="slam",Color("#c66d52"))
				if style=="slam":shockwave(pos,rad,Color("#e98b54"),.45)
				var to_hero:=flat_dir(pos,hero.global_position)
				if flat_dist(pos,hero.global_position)<rad and (to_hero.dot(dir)>0.05 or style=="slam"):
					hero.receive_hit(attacker.damage,pos)

func skill_power(style:String)->float:
	var base:=power()
	if style=="cleave":return base*1.65*(1.0+.12*talent("secondary")+.01*stat_total("skill"))
	if style=="signature":return base*2.65*(1.0+.20*talent("ultimate")+.01*stat_total("skill"))
	return base

func player_hit(e:CryptFighter,amount:float,source:Vector3)->bool:
	var crit:=rng.randf()<minf(.8,.05+.05*talent("crit")+.01*stat_total("crit"))
	if not e.receive_hit(maxf(1,roundf(amount*rng.randf_range(.93,1.07)*(1.65 if crit else 1.0))),source):return false
	hero.hp=minf(hero.max_hp,hero.hp+2*talent("leech")+stat_total("leech"))
	if crit:damage_text(e.position+Vector3.UP*2.15,"CRITICAL",Color("#f5ce82"))
	return true

func ranged_strike(style:String)->void:
	var dir:=hero.attack_direction
	var p:=hero.position
	var c:=Color("#f9ac63") if class_id=="emberweaver" else Color("#b7e19d")
	var amount:=skill_power(style)
	if class_id=="emberweaver" and style!="slash":
		var center:=cast_point
		if flat_dist(p,center)>9.0:center=p+dir*8.0
		var line:=PhysicsRayQueryParameters3D.create(p+Vector3.UP*.8,center+Vector3.UP*.8,1)
		var wall:=get_world_3d().direct_space_state.intersect_ray(line)
		if not wall.is_empty():center=wall.position-Vector3.UP*.8-dir*.35
		var radius:=3.8 if style=="signature" else 2.6
		shockwave(center,radius,c,.6);ring_effect(center,radius*.75,c,.8)
		burst(center+Vector3.UP*.45,Vector3.UP,c,45 if style=="signature" else 27,true)
		flash_light(center+Vector3.UP*.8,c,3.2,.3)
		for j in (8 if style=="signature" else 4):
			var a:=float(j)*TAU/8.0
			var q:=center+Vector3(sin(a),0,cos(a))*radius*.6
			burst(q+Vector3.UP*.35,Vector3.UP,c,9,true)
		for e in enemies:
			if not e.dead and enemy_active(e) and flat_dist(e.position,center)<radius:
				if player_hit(e,amount,center):impact(e.position,dir,c,true)
		screen_shake=.45;sfx.play("heavy_hit",.8)
	else:
		var angles:Array[float]=[0.]
		if style=="cleave":angles=[-.40,-.20,0.,.20,.40]
		if style=="signature":angles=[-.13,0.,.13]
		for a in angles:
			spawn_friendly(p+Vector3.UP*.97,dir.rotated(Vector3.UP,a),amount*(.72 if style=="cleave" else .82 if style=="signature" else 1.0),style=="signature",c)
		burst(p+dir*.5+Vector3.UP*.97,dir,c,9)
		flash_light(p+Vector3.UP*.9,c,.85,.15)
		sfx.play("swing",.65)

func on_hurt(victim:CryptFighter,amount:float)->void:
	var color:=Color("#e6a093") if victim==hero else Color("#f4d3a4")
	damage_text(victim.global_position+Vector3.UP*(2.2 if victim.is_boss() else 1.85),str(int(amount)),color)
	if victim==hero:shockwave(victim.global_position,.68,Color("#d46d55"),.20)
	if victim==hero:screen_shake=0.25;sfx.play("hit",0.65)

func on_killed(victim:CryptFighter)->void:
	if victim==hero:
		save_run();state="dead";hud.mode=state;return
	kills+=1
	if victim.room==-1:field_kills+=1
	else:room_counts[victim.room]-=1
	experience+=70 if victim.kind=="fen_boss" else 35 if victim.kind=="boss" else 22 if victim.kind in ["hexer","hound","bulwark"] else 15
	coins+=rng.randi_range(5,11)
	if kills%2==0 or victim.is_boss():spawn_loot(victim.global_position,victim.is_boss())
	if kills%4==0:potions+=1
	while experience>=xp_next:
		experience-=xp_next;hero_level+=1;xp_next+=16
		refresh_gear();hero.hp=minf(hero.max_hp,hero.hp+15)
		hud.notify("LEVEL %d — 1 talent point available"%hero_level)
		ring_effect(hero.global_position,2.2,fx_teal,0.75)
		sfx.play("memory",0.9)
	if victim.room==-1:
		if field_kills==field_total:
			hud.notify("Cinderwood and Blackfen cleared — all field encounters defeated")
			coins+=20;potions+=1
		save_run();return
	if room_counts[victim.room]<=0 and not room_done[victim.room]:
		room_done[victim.room]=true
		if victim.room<2:
			dungeon.unlock_gate(victim.room)
			hud.notify("Seal broken — descend deeper")
			potions+=1
			sfx.play("memory",0.8)
		elif victim.room==2:
			crypt_complete=true;boss_return.show()
			hud.notify("The Ashen Keeper has fallen — Blackfen Sanctum unlocked")
			write_record()
		elif victim.room in [3,4]:
			sanctum.set_seal(victim.room-3);potions+=1
			if room_done[3] and room_done[4]:
				sanctum.unlock();hud.notify("Both seals broken — the Hollow Root awakens")
			else:hud.notify("One seal broken — defeat the other court")
			sfx.play("memory",.8)
		else:
			sanctum_complete=true;sanctum_boss_return.show()
			hud.notify("Veskar has fallen — return to Mara for your reward")
			coins+=30;potions+=2;write_record()
	save_run()

func read_run()->Dictionary:
	if not FileAccess.file_exists(run_path):return {}
	var f:=FileAccess.open(run_path,FileAccess.READ)
	if not f:return {}
	var raw:Variant=JSON.parse_string(f.get_as_text())
	if raw is Dictionary and raw.get("schema",0)==1 and raw.get("class","") in RPGData.ORDER:return raw
	return {}

func save_run()->void:
	if not run_active or test_mode or visual_mode:return
	run_elapsed=0.0
	var defeated:Array[int]=[]
	for i in enemies.size():
		if enemies[i].dead:defeated.append(i)
	var pending:Array[Dictionary]=[]
	for d in drops:
		var p:Vector3=d.node.position
		pending.append({"item":d.item,"p":[p.x,p.y,p.z]})
	var data:Dictionary={"schema":1,"class":class_id,"talents":talents,"level":hero_level,"xp":experience,"xp_next":xp_next,"coins":coins,"potions":potions,"gear":equipment,"items":items,"defeated":defeated,"drops":pending,"spoke":spoke_to_keeper,"reward":reward_claimed,"fen_reward":fen_reward_claimed}
	var f:=FileAccess.open(run_path,FileAccess.WRITE)
	if f:f.store_string(JSON.stringify(data));f.flush();hud.has_save=true

func load_run()->void:
	var data:=read_run()
	if data.is_empty():return
	choose_class(str(data["class"]))
	hero_level=maxi(1,int(data.get("level",1)));experience=int(data.get("xp",0));xp_next=maxi(45,int(data.get("xp_next",45)))
	coins=int(data.get("coins",0));potions=maxi(3,int(data.get("potions",3)))
	talents=data.get("talents",{});equipment=data.get("gear",equipment)
	items.clear()
	for item in data.get("items",[]):
		if item is Dictionary and items.size()<BAG_LIMIT:items.append(item)
	spoke_to_keeper=bool(data.get("spoke",false));reward_claimed=bool(data.get("reward",false));fen_reward_claimed=bool(data.get("fen_reward",false))
	for index in data.get("defeated",[]):
		var i:=int(index)
		if i<0 or i>=enemies.size() or enemies[i].dead:continue
		var e:=enemies[i]
		e.dead=true;e.hp=0;e.collision_layer=0;e.collision_mask=0;e.hide();e.model.hide()
		kills+=1
		if e.room==-1:field_kills+=1
		else:room_counts[e.room]-=1
	for i in 6:
		room_done[i]=room_counts[i]<=0
		if room_done[i] and i<2:dungeon.unlock_gate(i)
	crypt_complete=room_done[2]
	sanctum_complete=room_done[5]
	for i in 2:
		if room_done[i+3]:sanctum.set_seal(i)
	if room_done[3] and room_done[4]:sanctum.unlock()
	for d in data.get("drops",[]):
		if d is Dictionary and d.get("p",[]).size()==3 and d.get("item") is Dictionary:
			place_loot(Vector3(float(d.p[0]),float(d.p[1]),float(d.p[2])),d.item)
	refresh_gear();hero.hp=hero.max_hp;essence=max_essence
	switch_zone("wilds",AshenWilds.SPAWN,false)
	start();hud.notify("Journey restored — Emberhollow checkpoint")

func _notification(what:int)->void:
	if what==NOTIFICATION_WM_CLOSE_REQUEST and is_instance_valid(hero):save_run()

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
	if zone=="sanctum":
		current_room=5 if hero.position.z<FenSanctum.ORIGIN.z-5.0 else 3 if hero.position.x<FenSanctum.ORIGIN.x else 4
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
	if class_id!="warden":clear_weapon_trail();return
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

func slash_effect(p:Vector3,dir:Vector3,r:float,wide:bool,c:Color=Color("#e8a054"))->void:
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
		transforms.append(Transform3D(basis,origin));colors.append(c.lerp(Color("#fff1c2"),rng.randf_range(.07,.65)))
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
			"danger_warning":
				(n as MeshInstance3D).material_override.set_shader_parameter("progress",1.0-fraction)
			"warning":
				n.scale=Vector3(1.0+0.14*sin((1-fraction)*PI),0.065,1.0+0.14*sin((1-fraction)*PI))
			_:
				n.scale=(e.base as Vector3)*(1.0+(1-fraction)*0.23)
				if n is MeshInstance3D and n.material_override is StandardMaterial3D:
					n.material_override.albedo_color.a=fraction*0.9
		effects[i]=e

func spawn_projectile(p:Vector3,dir:Vector3,damage:float,color:=Color("#f3a56b"),speed:=8.8)->void:
	var n:=CryptArt.pivot(self,p)
	n.rotation.y=atan2(dir.x,dir.z)
	Art.ball(n,Vector3.ZERO,Vector3(.15,.15,.30),Art.mat(color,.35,1.1),6,12)
	Art.cone(n,Vector3(0,0,-.23),.48,.065,.005,Art.mat(color.darkened(.24),.7,.7),7).rotation.x=PI*.5
	projectiles.append({"node":n,"dir":dir,"life":2.3,"damage":damage,"speed":speed})
func spawn_friendly(p:Vector3,dir:Vector3,damage:float,pierce:bool,c:Color)->void:
	var n:=CryptArt.pivot(self,p+dir*.45)
	n.rotation.y=atan2(dir.x,dir.z)
	var m:=Art.mat(c,.35,1.55)
	if class_id=="emberweaver":
		Art.ball(n,Vector3.ZERO,Vector3(.25,.25,.34),m,7,12)
		Art.cone(n,Vector3(0,0,-.33),.62,.12,.006,Art.mat(c.darkened(.2),.5,1.0),8).rotation.x=PI*.5
	else:
		Art.beam(n,Vector3(0,0,-.70),Vector3.ZERO,.024,m,.045,6)
		Art.cone(n,Vector3(0,0,.10),.21,.001,.09,m,6).rotation.x=PI*.5
	projectiles.append({"node":n,"dir":dir,"life":.85,"speed":15.0,"damage":damage,"friendly":true,"pierce":pierce,"hit":[],"color":c})

func update_projectiles(dt:float)->void:
	for i in range(projectiles.size()-1,-1,-1):
		var q:Dictionary=projectiles[i];var n:Node3D=q.node
		var before:=n.position
		n.position+=(q.dir as Vector3)*dt*float(q.get("speed",8.8));q.life=float(q.life)-dt
		if q.get("friendly",false):
			var ray:=PhysicsRayQueryParameters3D.create(before,n.position,1)
			if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():q.life=0
			if q.life>0:
				for e in enemies:
					if e.dead or not enemy_active(e) or e in q.hit:continue
					var center:=Vector3(e.position.x,n.position.y,e.position.z)
					if Geometry3D.get_closest_point_to_segment(center,before,n.position).distance_to(center)<(.85 if e.is_boss() else .61):
						q.hit.append(e);player_hit(e,float(q.damage),before);impact(e.position,q.dir,q.color,q.pierce)
						sfx.play("hit",.5)
						if not q.pierce:q.life=0;break
		else:
			var ray:=PhysicsRayQueryParameters3D.create(before,n.position,1)
			if not get_world_3d().direct_space_state.intersect_ray(ray).is_empty():q.life=0
			var center:=Vector3(hero.position.x,n.position.y,hero.position.z)
			if q.life>0 and Geometry3D.get_closest_point_to_segment(center,before,n.position).distance_to(center)<.55:
				hero.receive_hit(float(q.damage),n.position);q.life=0
		if q.life<=0 or not has_ground(n.position):
			n.queue_free();projectiles.remove_at(i)
		else:projectiles[i]=q

func spawn_loot(p:Vector3,rare:bool)->void:
	var roll:=rng.randf()
	var rarity:="legendary" if rare or roll>.97 else ("rare" if roll>.75 else "uncommon" if roll>.32 else "common")
	var bonus:=rng.randi_range(3,7)+(5 if rare else 0)+hero_level+(2 if rarity=="rare" else 0)
	var slots:Array[String]=["weapon","head","chest","relic"]
	var slot:=slots[0] if kills<=2 or rare else slots[floori(kills/2.0)%4]
	var item:Dictionary={"slot":slot,"rarity":rarity,"power":0,"armor":0,"vitality":0,"item_level":hero_level}
	match slot:
		"weapon":
			var names:=["Ash-etched Sabre","Gravewarden Edge","Hollow Iron","Vowkeeper Blade"]
			item.name=names[rng.randi_range(0,names.size()-1)] if class_id=="warden" else RPGData.data(class_id).weapon
			item.icon=RPGData.data(class_id).icon;item.power=bonus
		"head":
			item.name="Cinderwatch Helm";item.icon="helm";item.armor=bonus;item.vitality=bonus
		"chest":
			item.name="Oathforged Cuirass";item.icon="armor";item.armor=bonus+2;item.vitality=bonus*2
		"relic":
			item.name="Seal of the Nameless";item.icon="relic";item.power=ceili(bonus*.65);item.vitality=bonus*2
	var affixes:Array=["crit","haste","regen","capacity","leech","skill","move"]
	var count:=3 if rarity=="legendary" else 2 if rarity=="rare" else 1 if rarity=="uncommon" else 0
	for j in count:
		var key:String=affixes.pop_at(rng.randi_range(0,affixes.size()-1))
		item[key]=rng.randi_range(1,3) if key in ["regen","leech"] else rng.randi_range(4,8)+hero_level
	if position_zone(p)=="sanctum" or (p.z>60 and p.x>33):
		var new_names:Dictionary={"weapon":{"warden":"Fensteel Glaive","emberweaver":"Siltglass Staff","veilstrider":"Rotwood Bow"},"head":"Mask of the Drowned","chest":"Blackfen Mantle","relic":"Weeping Stone"}
		item.name=new_names.weapon[class_id] if slot=="weapon" else new_names[slot]
		if rare:item.name="Veskar's "+str(item.name)
	elif rarity=="legendary":item.name="Everliving "+str(item.name)
	place_loot(p,item)

func place_loot(p:Vector3,item:Dictionary)->void:
	var n:=CryptArt.pivot(self,p)
	var rarity:String=item.get("rarity","common")
	var c:=Color("#ef8e54") if rarity=="legendary" else Color("#d2a45c") if rarity=="rare" else Color("#77b9ca") if rarity=="uncommon" else Color("#d8d3b7")
	Art.ball(n,Vector3(0,.35,0),Vector3(.24,.49,.23),Art.mat(c,.42,.7),4,6)
	var beam:=Art.cone(n,Vector3(0,.85,0),1.3,.025,.02,Art.mat(c,.8,.6),5);beam.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ring:=make_ring(n,.35,c,.85);ring.position.y=.05
	n.visible=position_zone(p)==zone
	drops.append({"node":n,"item":item,"age":0.0})

func update_drops(dt:float)->void:
	for i in range(drops.size()-1,-1,-1):
		var d:Dictionary=drops[i];var n:Node3D=d.node
		if position_zone(n.position)!=zone:continue
		d.age=float(d.age)+dt
		n.rotation.y+=dt*1.6
		if flat_dist(hero.position,n.position)<1.22 and items.size()<BAG_LIMIT:
			items.append(d.item)
			hud.notify("Recovered: "+str(d.item.name));sfx.play("memory",0.5)
			n.queue_free();drops.remove_at(i);save_run()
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
	hud.attack_power=roundi(power())
	hud.armor=roundi(hero.defense)
	hud.class_id=class_id;hud.talents=talents;hud.signature_cd=signature_cd
	hud.crit_chance=roundi(5+5*talent("crit")+stat_total("crit"))
	hud.world_zone=zone
	hud.player_map=Vector2(hero.position.x,hero.position.z)
	hud.player_heading=Vector2(hero.facing.x,hero.facing.z)
	hud.nearby_action=nearby_action()
	hud.crypt_complete=crypt_complete;hud.sanctum_complete=sanctum_complete
	hud.seal_count=int(room_done[3])+int(room_done[4])
	hud.field_kills=field_kills;hud.field_total=field_total
	hud.map_enemies.clear()
	for m in enemies:
		if not m.dead and enemy_active(m) and flat_dist(hero.position,m.position)<12.0:
			hud.map_enemies.append(Vector2(m.position.x,m.position.z))
	hud.boss_max=0;hud.target_max=0;hud.boss_move=""
	if zone=="wilds":
		hud.area_name=wilds.location_name(hero.position)
		hud.objective="The Curse of Blackfen" if crypt_complete else "The Forgotten Oath"
		if sanctum_complete:
			hud.subtitle="Explore the marches  •  %d/%d defeated"%[field_kills,field_total] if fen_reward_claimed else "Return to Mara — Blackfen is cleansed"
		elif crypt_complete:
			hud.subtitle="Enter the Drowned Sanctum in Blackfen" if reward_claimed else "Speak to Mara • Eastern Sanctum is unlocked"
		elif not spoke_to_keeper and hero.position.z>112 and absf(hero.position.x)<15:hud.subtitle="Speak to Mara or follow the northern road"
		else:hud.subtitle="Find the Ashen Crypt  •  %d/%d field foes"%[field_kills,field_total]
	elif zone=="sanctum":
		hud.area_name="DROWNED SANCTUM"
		hud.objective="The Hollow Root" if room_done[3] and room_done[4] else "Break the Twin Seals"
		hud.subtitle="Return to Blackfen" if sanctum_complete else "Defeat Veskar" if room_done[3] and room_done[4] else "%d/2 seals broken  •  Clear both side courts"%hud.seal_count
	else:
		hud.area_name="ASHEN CRYPT"
		hud.objective=["The First Seal","The Hollow Nave","The Ashen Keeper"][current_room]
		hud.subtitle="Return to Cinderwood" if crypt_complete else ("Descend through the opened seal" if room_done[current_room] else "Defeat the forgotten   %d remaining"%room_counts[current_room])
	for e in enemies:
		if e.is_boss() and not e.dead and enemy_active(e) and flat_dist(hero.position,e.position)<17.0:
			hud.boss_hp=e.hp;hud.boss_max=e.max_hp;hud.boss_name=e.display_name()
			hud.boss_phase=e.phase
			if e.attack_time>0 and not e.strike_done:
				hud.boss_move={"slam":"HEAVY SLAM","rush":"CHARGE","storm":"RING OF SHARDS","fan":"FAN BARRAGE","rot":"CORRUPTED GROUND"}.get(e.attack_style,"")
			break
	if hud.boss_max<=0:
		var nearest:=nearest_enemy(6.2)
		if is_instance_valid(nearest):
			hud.target_name=nearest.display_name();hud.target_hp=nearest.hp;hud.target_max=nearest.max_hp

func smoke_test()->void:
	await get_tree().physics_frame
	on_command("start");assert(state=="class_select")
	for id in ["emberweaver","veilstrider"]:
		choose_class(id);assert(hero.class_id==id and hero.max_hp==float(RPGData.data(id).hp))
		assert(RPGData.can_learn(talents,hero_level,4) and not RPGData.can_learn(talents,hero_level,5))
		hero_level=2;talents={"secondary":1};assert(RPGData.can_learn(talents,hero_level,5))
		talents["signature"]=1;refresh_gear();state="play"
		var ranged_target:=enemies[11]
		var old_health:=ranged_target.hp
		hero.position=ranged_target.position+Vector3(0,0,4.8)
		hero.attack_direction=flat_dir(hero.position,ranged_target.position)
		ranged_strike("slash")
		for j in 24:update_projectiles(1.0/60.0)
		assert(ranged_target.hp<old_health,"Ranged projectile hit "+id)
		ranged_target.hp=300.0
		assert(request_attack("signature",ranged_target))
		assert(signature_cd>0 and essence<max_essence)
		ranged_strike("signature")
		for j in 24:update_projectiles(1.0/60.0)
		assert(ranged_target.hp<300.0,"Signature damage "+id)
		ranged_target.hp=ranged_target.max_hp
		for q in projectiles:q.node.queue_free()
		projectiles.clear()
		hero.attack_time=0;hero.attack_cooldown=0
		talents.clear();hero_level=1;signature_cd=0
		state="class_select"
	choose_class("warden");hero.position=AshenWilds.SPAWN
	spawn_loot(hero.position,true)
	var legendary:Dictionary=drops[-1].item
	assert(legendary.rarity=="legendary")
	var affix_count:=0
	for k in ["crit","haste","regen","capacity","leech","skill","move"]:
		if legendary.has(k):affix_count+=1
	assert(affix_count==3,"Legendary has three unique affixes")
	drops[-1].node.queue_free();drops.pop_back()
	start()
	assert(enemies.size()==22+field_total and field_total==26)
	assert(zone=="wilds" and wilds.visible and not dungeon.visible and not sanctum.visible)
	hero.position=AshenWilds.FEN_ENTRY;interaction_cd=0
	interact();assert(zone=="wilds","Sanctum initially sealed")
	hero.position=Vector3(29,0,97.8);hero.invulnerable=4.0
	click_moving=true;move_point=Vector3(37,0,97.2)
	for tick in 110:await get_tree().physics_frame
	click_moving=false
	assert(hero.position.x>34.0 and wilds.has_ground(hero.position),"Walk east into Blackfen")
	hero.position=AshenWilds.SPAWN;hero.hp=hero.max_hp;hero.invulnerable=1.0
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
	# The second dungeon requires both side courts, not a linear gate chain.
	hero.position=AshenWilds.FEN_ENTRY;interaction_cd=0;interact()
	assert(zone=="sanctum" and sanctum.visible and not dungeon.visible and sanctum.gate_body.collision_layer==1)
	assert(sanctum.has_ground(FenSanctum.SPAWN))
	var bulwark:CryptFighter
	var hound:CryptFighter
	var veskar:CryptFighter
	for m in enemies:
		if m.kind=="bulwark" and m.room==3:bulwark=m
		if m.kind=="hound" and m.room==3:hound=m
		if m.kind=="fen_boss":veskar=m
	# Directional shield actually reduces incoming damage.
	bulwark.facing=Vector3.FORWARD;bulwark.attack_time=0
	var shield_hp:=bulwark.hp
	bulwark.receive_hit(30,bulwark.position+Vector3.FORWARD*2)
	var blocked:=shield_hp-bulwark.hp
	bulwark.hp=shield_hp;bulwark.receive_hit(30,bulwark.position+Vector3.BACK*2)
	assert(shield_hp-bulwark.hp>blocked*1.8)
	# Danger rings are honest: no damage until the cast finishes, then periodic damage.
	hero.hp=hero.max_hp;hero.invulnerable=0
	add_danger(hero.position,1.65,.4,1.2,10.0,Color("#a8cf72"),hound)
	var hp_before:=hero.hp
	update_dangers(.2);assert(hero.hp==hp_before)
	update_dangers(.25);assert(hero.hp<hp_before)
	for h in dangers:h.node.queue_free()
	dangers.clear()
	# Hound strike begins a continuous lunge, not a teleport.
	hound.attack_direction=Vector3.FORWARD
	on_strike(hound,"rush")
	assert(hound.lunge_left>.3 and not hound.lunge_hit)
	var lunge_start:=hound.position
	for j in 4:hound.step(.06)
	assert(hound.position.distance_to(lunge_start)>.1,"Hound lunges over time")
	for m in enemies:
		if m.room==4 and not m.dead:m.receive_hit(9999,hero.position)
	assert(room_done[4] and not room_done[3] and sanctum.gate_body.collision_layer==1)
	for m in enemies:
		if m.room==3 and not m.dead:m.receive_hit(9999,hero.position)
	assert(room_done[3] and not sanctum.gate.visible and sanctum.gate_body.collision_layer==0)
	hero.position=veskar.position+Vector3(0,0,4.0);update_progress()
	veskar.hp=veskar.max_hp*.40;veskar.ai_delay=0;veskar.attack_cooldown=0
	update_ai(veskar,.02);assert(veskar.phase==2)
	veskar.attack_direction=Vector3.FORWARD
	var q_count:=projectiles.size();on_strike(veskar,"storm")
	assert(projectiles.size()==q_count+14)
	veskar.attack_target=hero.position;prepare_enemy_attack(veskar,"rot")
	assert(dangers.size()>=2,"Phase-two ground attacks")
	for m in enemies:
		if m.room==5 and not m.dead:m.receive_hit(9999,hero.position)
	assert(sanctum_complete and sanctum_boss_return.visible)
	hero.position=FenSanctum.BOSS_EXIT;interaction_cd=0;interact()
	assert(zone=="wilds" and dangers.is_empty() and projectiles.is_empty())
	hero.position=AshenWilds.KEEPER+Vector3(1.4,0,0);interaction_cd=0;interact()
	assert(fen_reward_claimed)
	# Death returns to town rather than discarding the run's equipment and kills.
	hero.invulnerable=0;hero.receive_hit(9999,hero.position+Vector3.RIGHT);assert(state=="dead")
	respawn();assert(state=="play" and not hero.dead and reward_claimed and stat_total("power")>0 and crypt_complete)
	# Verify item options apply to real attributes and JSON checkpoint round trip.
	equipment["relic"]={"name":"Affix Test","slot":"relic","crit":11,"haste":8,"capacity":12,"move":5}
	talents={"power":1,"vitality":1};refresh_gear()
	assert(hero.attack_speed>1.07 and max_essence==72 and hud.crit_chance==16)
	var old_path:=run_path
	run_path="user://cinderwood_smoke_tmp.json";test_mode=false
	save_run();test_mode=true
	var saved:=read_run()
	assert(saved.get("class")=="warden" and saved.get("reward")==true and saved.get("fen_reward")==true and saved.get("defeated",[]).size()==kills and saved.gear.relic.crit==11)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(run_path));run_path=old_path
	print("SMOKE PASS: Blackfen road, new enemy archetypes, telegraphs, twin seals, phased boss, second quest reward, checkpoint JSON, applied affixes, three class models, ranged hits, talent prerequisites, signature resource, legendary affixes, movement, melee, moving attack, recovery evade, cleave, resource, potion, gates, loot, equipment swap, armor, progression, boss, world exploration, dungeon travel, quest reward, town recovery and checkpoint respawn")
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
	on_command("start");choose_class("emberweaver")
	await capture(folder,"10-class-selection.png")
	choose_class("veilstrider")
	await capture(folder,"11-veilstrider.png")
	choose_class("warden");start()
	on_command("tree");hud.selected_talent=4
	await capture(folder,"12-talent-tree.png")
	on_command("close_tree")
	hud.touch_mode=true
	hero.position=Vector3(1.2,0,123.0);hud.toast_timer=0
	await capture(folder,"06-village.png")
	hero.position=Vector3(-16.1,0,101.1)
	enemies[13].position=Vector3(-17.3,0,99.8)
	hero.facing=flat_dir(hero.position,enemies[13].position)
	slash_effect(hero.position,hero.facing,3.2,true)
	impact(enemies[13].position,hero.facing,Color("#f2aa63"),true)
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
	impact(enemies[0].position,hero.facing,Color("#f2aa63"),false)
	update_effects(.05)
	await capture(folder,"02-combat.png")
	hud.touch_mode=true
	await capture(folder,"03-tablet.png")
	items.clear()
	items.append({"name":"Everliving Gravewarden Edge","slot":"weapon","power":9,"rarity":"legendary","icon":"sword","crit":7,"haste":6,"leech":2,"item_level":3})
	items.append({"name":"Oathforged Cuirass","slot":"chest","armor":8,"vitality":14,"rarity":"uncommon","icon":"armor"})
	items.append({"name":"Seal of the Nameless","slot":"relic","power":4,"vitality":8,"rarity":"rare","icon":"relic"})
	items.append({"name":"Cinderwatch Helm","slot":"head","armor":5,"vitality":4,"rarity":"common","icon":"helm"})
	on_command("inventory");on_command("item_0")
	await get_tree().process_frame
	await capture(folder,"05-inventory.png")
	on_command("close_inventory")
	current_room=2;hero.position=Vector3(0,0,-26.0);hud.touch_mode=false
	await capture(folder,"04-keeper.png")
	switch_zone("wilds",Vector3(46.1,0,98.5),false);hud.touch_mode=true;hud.toast_timer=0
	hero.hp=hero.max_hp;hero.invulnerable=5.0
	var hound:=enemies[23]
	var hexer:=enemies[26]
	hound.position=Vector3(43.9,0,97.0);hound.facing=flat_dir(hound.position,hero.position);hound.model.rotation.y=atan2(-hound.facing.x,-hound.facing.z)
	hexer.position=Vector3(46.5,0,94.6)
	enemies[25].position=Vector3(49.0,0,96.4)
	show_warning(hound.position+hound.facing*2.65,Vector2(2.3,5.4),1.4,Color("#e17648"),true,hound.facing)
	add_danger(hero.position+Vector3(1.2,0,.8),1.65,1.15,2.5,5.,Color("#a6c969"),hexer)
	update_dangers(.55)
	await capture(folder,"13-blackfen-combat.png")
	hero.position=Vector3(61.9,0,82.7)
	await capture(folder,"14-sanctum-entrance.png")
	hud.map_open=true
	await capture(folder,"15-expanded-map.png")
	hud.map_open=false
	crypt_complete=true;switch_zone("sanctum",FenSanctum.SPAWN,false);hud.toast_timer=0
	await capture(folder,"16-sanctum-atrium.png")
	hero.position=FenSanctum.ORIGIN+Vector3(-19,0,7.9)
	await capture(folder,"17-west-seal.png")
	room_done[3]=true;room_done[4]=true;sanctum.set_seal(0);sanctum.set_seal(1);sanctum.unlock()
	hero.position=FenSanctum.ORIGIN+Vector3(0,0,-11.4);current_room=5
	var boss:CryptFighter=enemies[enemies.size()-3]
	boss.hp=boss.max_hp*.42;boss.phase=2;boss.attack_target=hero.position;boss.attack_direction=flat_dir(boss.position,hero.position)
	boss.attack_cooldown=0;boss.attack_time=0;boss.attack("rot",boss.attack_direction)
	prepare_enemy_attack(boss,"rot");update_dangers(.44)
	await capture(folder,"18-veskar-phase-two.png")
	print("VISUAL CAPTURE COMPLETE");get_tree().quit()
