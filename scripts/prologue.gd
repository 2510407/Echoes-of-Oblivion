extends Node3D

enum State {TITLE,PLAY,STORY,PAUSE,ENDING}
const SAVE_PATH:="user://echoes_prologue.json"
const VERSION:="0.2.1"
var state:=State.TITLE
var valley: Valley
var player: Traveler
var ui: GameUI
var audio: GameSFX
var music: AudioStreamPlayer
var camera: Camera3D
var wardens: Array[Warden]=[]
var memory_count:=0
var defeated_count:=0
var story_lines: Array=[]
var story_index:=0
var story_callback: Callable
var camera_yaw:=0.22
var camera_pitch:=0.23
var camera_distance:=5.6
var camera_focus:=Vector3.ZERO
var step_timer:=0.0
var title_time:=0.0
var spawn_position:=Vector3.ZERO
var save_data: Dictionary={}
var auto_test:=false
var visual_test:=false
var target_beacon: Label3D
var slash: MeshInstance3D
var slash_time:=0.0
var cinematic_target: Node3D
var memory_texts: Array=[
	[["UNKNOWN VOICE","You promised to return before the bells. I left the lantern burning. In case you lost the road.","알 수 없는 목소리","종이 울리기 전에 돌아오겠다고 했지. 길을 잃을까 봐 등불을 켜 두었어."],["TRAVELER","A voice… from the stone? I know this voice. But whose face belongs to it?","여행자","돌에서 목소리가 들려… 익숙한 목소리인데, 누구의 얼굴이었지?"]],
	[["MIRA","Everyone in the village has stopped saying my brother's name. Even his room is empty. You are the only one who remembers.","미라","마을 사람들이 오빠의 이름을 부르지 않아. 방도 비어 버렸어. 오직 너만 기억하고 있어."],["TRAVELER","Then this silence is not death. Something has been taking people out of the story itself.","여행자","그렇다면 이 침묵은 죽음이 아니야. 무언가가 이야기 자체에서 사람들을 지우고 있어."]],
	[["MIRA","The gate does not destroy what it takes. It stores it. If you find my name inside, please… say it out loud.","미라","문은 가져간 것을 파괴하지 않아. 안에 보관해. 내 이름을 찾으면 제발… 소리 내어 불러 줘."],["TRAVELER","Mira. I will remember. No matter what waits beyond the arch.","여행자","미라. 기억할게. 저 문 너머에 무엇이 기다리든."]]
]
var final_text: Array=[
	["THE GATE","Three echoes restored. One traveler recognized. Record recovered: the one who walked this valley was removed eleven years ago.","망각의 문","기억 세 개 복원. 여행자 한 명 확인. 기록 복구: 이 계곡을 걷던 자는 11년 전 삭제되었다."],
	["TRAVELER","Removed? No. I am here. I can still feel the wind. I can still speak her name.","여행자","삭제되었다고? 아니야. 나는 여기 있어. 바람도 느껴지고, 그녀의 이름도 말할 수 있어."],
	["MIRA","You always kept your promise. Even when the world forgot you.","미라","너는 언제나 약속을 지켰어. 세상이 너를 잊었을 때조차."]
]

func _ready() -> void:
	InputSetup.install()
	auto_test="--smoke-test" in OS.get_cmdline_user_args()
	visual_test="--visual-test" in OS.get_cmdline_user_args()
	if visual_test: auto_test=true
	load_save()
	setup_environment()
	valley=Valley.new()
	valley.name="ValeOfAsh"
	add_child(valley)
	player=Traveler.new()
	add_child(player)
	spawn_position=valley.ground(Valley.START)+Vector3(0,0.025,0)
	player.position=spawn_position
	player.swung.connect(on_attack)
	player.hit_taken.connect(on_player_hit)
	player.fell.connect(on_fall)
	camera=Camera3D.new()
	camera.name="FollowCamera"
	camera.fov=65
	camera.near=0.08
	camera.far=530
	add_child(camera)
	camera.current=true
	setup_beacon()
	setup_slash()
	camera_focus=spawn_position+Vector3(0,1.45,0)
	ui=GameUI.new()
	add_child(ui)
	ui.korean=bool(save_data.get("korean",false))
	ui.new_game.connect(new_game)
	ui.continue_game.connect(continue_game)
	ui.resume_game.connect(resume)
	ui.back_to_title.connect(return_title)
	ui.language_changed.connect(toggle_language)
	ui.quit_game.connect(func():get_tree().quit())
	ui.confirm_story.connect(next_story)
	audio=GameSFX.new()
	add_child(audio)
	if not auto_test:
		audio.play("wind",0.50)
		setup_music()
	return_title()
	if visual_test: call_deferred("capture_test")
	elif auto_test: call_deferred("smoke_test")

func setup_environment() -> void:
	var world_environment:=WorldEnvironment.new()
	add_child(world_environment)
	var env:=Environment.new()
	world_environment.environment=env
	env.background_mode=Environment.BG_SKY
	var sky:=Sky.new()
	sky.sky_material=Art.shader("res://shaders/sky.gdshader")
	sky.radiance_size=Sky.RADIANCE_SIZE_128
	sky.process_mode=Sky.PROCESS_MODE_REALTIME
	env.sky=sky
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#b0c7d3")
	env.ambient_light_energy=0.43
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure=0.87
	env.fog_enabled=true
	env.fog_light_color=Color("#a3becb")
	env.fog_light_energy=1.0
	env.fog_density=0.0034
	env.fog_aerial_perspective=0.18
	env.fog_sky_affect=0.32
	env.glow_enabled=true
	env.glow_intensity=0.20
	env.glow_bloom=0.16
	var sun:=DirectionalLight3D.new()
	sun.name="Late afternoon sun"
	sun.rotation_degrees=Vector3(-39,-35,0)
	sun.light_color=Color("#ffe8c9")
	sun.light_energy=0.82
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=90.0
	sun.directional_shadow_split_1=0.12
	sun.directional_shadow_split_2=0.30
	sun.directional_shadow_split_3=0.60
	sun.shadow_bias=0.095
	sun.shadow_normal_bias=0.65
	add_child(sun)
	var fill:=DirectionalLight3D.new()
	fill.rotation_degrees=Vector3(-28,146,0)
	fill.light_color=Color("#b0d5db")
	fill.light_energy=0.12
	add_child(fill)

func setup_music() -> void:
	music=AudioStreamPlayer.new()
	music.name="ValeMusic"
	var track:=load("res://assets/audio/vale_of_ash.ogg") as AudioStreamOggVorbis
	if not track: return
	track.loop=true
	music.stream=track
	music.volume_db=-4
	add_child(music)
	if not OS.has_feature("web") and DisplayServer.get_name()!="headless": music.play()

func start_music() -> void:
	if is_instance_valid(music) and not music.playing and DisplayServer.get_name()!="headless": music.play()

func setup_beacon() -> void:
	target_beacon=Label3D.new()
	target_beacon.text="◇"
	target_beacon.font_size=72
	target_beacon.outline_size=13
	target_beacon.modulate=Color("#cbeed9")
	target_beacon.outline_modulate=Color("#2c5750")
	target_beacon.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	target_beacon.no_depth_test=false
	target_beacon.fixed_size=true
	target_beacon.pixel_size=0.0017
	add_child(target_beacon)
	target_beacon.hide()

func setup_slash() -> void:
	var vertices:=PackedVector3Array()
	var colors:=PackedColorArray()
	for i in 30:
		var a:=lerpf(-1.32,1.32,float(i)/30.0)
		var b:=lerpf(-1.32,1.32,float(i+1)/30.0)
		for data in [[a,1.2],[a,2.85],[b,2.85],[a,1.2],[b,2.85],[b,1.2]]:
			var t:float=data[0]
			var r:float=data[1]
			vertices.append(Vector3(sin(t)*r,0.12*cos(t*1.5)+0.25*sin(t),-cos(t)*r))
			colors.append(Color(0.51,0.94,0.81,0.76*sin((t+1.32)/2.64*PI)*(1.0 if r>2 else 0.0)))
	var m:=Art.mat(Color.WHITE)
	m.vertex_color_use_as_albedo=true
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	slash=Art.mesh(self,Art.mesh_from_triangles(vertices,colors),m)
	slash.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	slash.hide()

func load_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH): return
	var f:=FileAccess.open(SAVE_PATH,FileAccess.READ)
	if f==null: return
	var value: Variant=JSON.parse_string(f.get_as_text())
	if value is Dictionary and value.get("version","") in ["0.1.0","0.2.0",VERSION]:
		save_data=value

func write_save() -> void:
	save_data={"version":VERSION,"memory_count":memory_count,"defeated_count":defeated_count,"korean":ui.korean,"started":true,"completed":state==State.ENDING}
	if auto_test: return
	var f:=FileAccess.open(SAVE_PATH,FileAccess.WRITE)
	if f: f.store_string(JSON.stringify(save_data))

func toggle_language() -> void:
	ui.korean=not ui.korean
	save_data["korean"]=ui.korean
	if not auto_test:
		var f:=FileAccess.open(SAVE_PATH,FileAccess.WRITE)
		if f: f.store_string(JSON.stringify({"version":VERSION,"korean":ui.korean,"started":false}.merged(save_data,true)))
	ui.show_title(bool(save_data.get("started",false)))

func clear_wardens() -> void:
	for w in wardens:
		if is_instance_valid(w):
			w.queue_free()
	wardens.clear()

func setup_wardens() -> void:
	clear_wardens()
	if memory_count<3: return
	for i in range(defeated_count,valley.guardian_points.size()):
		var w:=Warden.new()
		w.position=valley.guardian_points[i]+Vector3(0,0.18,0)
		w.player=player
		add_child(w)
		wardens.append(w)
		w.defeated.connect(on_warden_defeated)
		w.active=state==State.PLAY

func restore_memories() -> void:
	for i in valley.memories.size():
		var mark:=valley.memories[i]
		var shard:=mark.get_node_or_null("Shard") as MeshInstance3D
		if shard:
			shard.visible=i>=memory_count
		for child in mark.get_children():
			if child is OmniLight3D: child.visible=i>=memory_count
			elif child is MeshInstance3D and child.mesh is PlaneMesh: child.visible=i>=memory_count

func reset_player() -> void:
	player.position=spawn_position
	player.settle_pending=true
	player.model.position.y=0.0
	player.velocity=Vector3.ZERO
	player.hp=Traveler.MAX_HP
	player.stamina=100.0
	player.facing=Vector3.FORWARD
	player.model.rotation.y=0
	camera_yaw=0.0
	camera_pitch=0.22
	camera_distance=5.6
	camera_focus=player.position+Vector3(0,1.35,0)
	if is_instance_valid(camera):
		camera.position=camera_focus+Vector3(0,2.0,6.0)
		camera.look_at(camera_focus)

func new_game() -> void:
	start_music()
	memory_count=0; defeated_count=0
	reset_player()
	restore_memories()
	clear_wardens()
	write_save()
	show_story([
		["TRAVELER","I awoke with no name, a road under my feet, and a promise I could not remember making.","여행자","이름도 모른 채 눈을 떴다. 발밑에는 길이, 가슴속에는 기억나지 않는 약속이 있었다."],
		["A VOICE IN THE WIND","Follow the lights through the Vale of Ash. What the world has lost is waiting for you.","바람 속 목소리","재의 계곡에 떠도는 빛을 따라가. 세상이 잃어버린 것이 너를 기다리고 있어."]
	],func():resume())

func continue_game() -> void:
	start_music()
	memory_count=clampi(int(save_data.get("memory_count",0)),0,3)
	defeated_count=clampi(int(save_data.get("defeated_count",0)),0,2)
	reset_player()
	restore_memories()
	if memory_count>0:
		player.position=valley.memories[memory_count-1].position+Vector3(1.8,0.4,2.0)
	setup_wardens()
	resume()

func return_title() -> void:
	state=State.TITLE
	player.enabled=false
	clear_wardens()
	cinematic_target=null
	reset_player()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	ui.show_title(bool(save_data.get("started",false)))

func set_wardens_active(active: bool) -> void:
	for w in wardens:
		if is_instance_valid(w): w.active=active

func resume() -> void:
	state=State.PLAY
	player.enabled=true
	cinematic_target=null
	ui.show_hud()
	set_wardens_active(true)
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	update_hud()

func pause_game() -> void:
	state=State.PAUSE
	player.enabled=false
	set_wardens_active(false)
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	ui.show_pause()

func show_story(lines: Array,callback: Callable,target: Node3D=null) -> void:
	state=State.STORY
	player.enabled=false
	set_wardens_active(false)
	cinematic_target=target
	story_lines=lines; story_index=0; story_callback=callback
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	present_story()

func present_story() -> void:
	var line: Array=story_lines[story_index]
	ui.show_story(line[2] if ui.korean else line[0],line[3] if ui.korean else line[1])

func next_story() -> void:
	if state!=State.STORY: return
	story_index+=1
	if story_index>=story_lines.size():
		var completion:=story_callback
		story_callback=Callable()
		if completion.is_valid(): completion.call()
	else: present_story()

func target() -> Node3D:
	if memory_count<3: return valley.memories[memory_count]
	if defeated_count<2:
		var nearest: Warden
		var best:=INF
		for w in wardens:
			if is_instance_valid(w) and not w.dead:
				var d:=w.position.distance_to(player.position)
				if d<best: nearest=w; best=d
		if nearest: return nearest
	return valley.shrine

func interact() -> void:
	if state!=State.PLAY: return
	var goal:=target()
	if not is_instance_valid(goal): return
	if memory_count<3 and player.position.distance_to(goal.position)<=3.1:
		var index:=memory_count
		memory_count+=1
		restore_memories()
		audio.play("memory",0.8)
		write_save()
		if memory_count==3: setup_wardens()
		show_story(memory_texts[index],func():
			resume()
			ui.toast(ui.tr_text("Echo restored  •  %d / 3" % memory_count,"기억 복원  •  %d / 3" % memory_count))
			,goal)
	elif memory_count==3 and defeated_count>=2 and player.position.distance_to(valley.shrine.global_position)<4.0:
		audio.play("memory",0.9)
		show_story(final_text,finish,valley.shrine)
	elif memory_count==3 and defeated_count<2 and player.position.distance_to(valley.shrine.global_position)<5.0:
		ui.toast(ui.tr_text("The wardens seal the gate.","수호자들이 문을 봉인하고 있다."))

func finish() -> void:
	state=State.ENDING
	player.enabled=false
	cinematic_target=valley.shrine
	ui.show_ending()
	write_save()

func on_warden_defeated() -> void:
	defeated_count+=1
	write_save()
	audio.play("memory",0.65)
	if defeated_count>=2:
		ui.toast(ui.tr_text("The gate is open.","문이 열렸다."))
	else: ui.toast(ui.tr_text("Warden defeated","수호자 격파"))

func on_attack(direction: Vector3) -> void:
	audio.play("swing",0.8)
	slash.position=player.position+Vector3(0,1.05,0)
	slash.rotation.y=atan2(-direction.x,-direction.z)
	slash_time=0.20
	slash.show()
	var hit:=false
	for w in wardens:
		if not is_instance_valid(w) or w.dead: continue
		var offset:=w.global_position-player.global_position
		offset.y=0
		if offset.length()<=2.95 and (direction.dot(offset.normalized())>0.18 or offset.length()<1.25):
			w.take_hit(); hit=true
	if hit: audio.play("hit",0.85)

func on_player_hit() -> void:
	audio.play("hit",0.85)
	ui.toast(ui.tr_text("Dodge the glowing attack circle.","빛나는 공격 범위를 회피하라."))

func on_fall() -> void:
	if state!=State.PLAY: return
	player.hp=Traveler.MAX_HP; player.stamina=100; player.velocity=Vector3.ZERO
	player.position=spawn_position if memory_count==0 else valley.memories[memory_count-1].position+Vector3(1.8,0.45,2.0)
	ui.toast(ui.tr_text("The valley remembers you.","계곡이 너를 기억한다."))

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if state==State.PLAY: pause_game()
		elif state==State.PAUSE: resume()
		return
	if state==State.STORY and (event.is_action_pressed("interact") or event.is_action_pressed("jump")):
		next_story(); return
	if state!=State.PLAY: return
	if event is InputEventMouseMotion:
		camera_yaw-=event.relative.x*0.0031
		camera_pitch=clampf(camera_pitch+event.relative.y*0.0026,-0.05,0.72)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_WHEEL_UP: camera_distance=maxf(3.4,camera_distance-0.5)
		elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN: camera_distance=minf(8.5,camera_distance+0.5)
	if event.is_action_pressed("attack"): player.start_attack()
	if event.is_action_pressed("interact"): interact()

func update_hud() -> void:
	var goal:=target()
	var dist: float=-1
	var bearing:=0.0
	var nearby:=""
	if is_instance_valid(goal):
		target_beacon.global_position=goal.global_position+Vector3(0,2.85+sin(Time.get_ticks_msec()*0.003)*0.14,0)
		target_beacon.visible=player.position.distance_to(goal.global_position)>3.2
		dist=player.position.distance_to(goal.global_position)
		var v:=goal.global_position-player.position
		bearing=rad_to_deg(wrapf(atan2(-v.x,-v.z)-camera_yaw,-PI,PI))
		if memory_count<3 and dist<3.1:
			nearby=ui.tr_text("[ E ]   Recover echo","[ E ]   기억 복원")
		elif defeated_count>=2 and dist<4:
			nearby=ui.tr_text("[ E ]   Approach the gate","[ E ]   문 열기")
	var label_text:=ui.tr_text("THE MISSING NAMES","사라진 이름들")
	var desc:=ui.tr_text("Follow the next echo  •  %d / 3" % memory_count,"기억의 흔적을 따라가라  •  %d / 3" % memory_count)
	if memory_count>=3 and defeated_count<2:
		label_text=ui.tr_text("THE SILENT WARDENS","침묵의 수호자")
		desc=ui.tr_text("Defeat the wardens  •  %d / 2" % defeated_count,"수호자를 쓰러뜨려라  •  %d / 2" % defeated_count)
	elif defeated_count>=2:
		label_text=ui.tr_text("THE OBLIVION GATE","망각의 문")
		desc=ui.tr_text("Uncover the valley's secret","계곡의 비밀을 확인하라")
	ui.update_hud(player.hp,player.stamina,label_text,desc,dist,bearing,nearby)

func _physics_process(dt: float) -> void:
	if not is_instance_valid(camera): return
	if state==State.PLAY:
		camera_yaw-=Input.get_axis("camera_left","camera_right")*dt*1.9
		camera_pitch=clampf(camera_pitch+Input.get_axis("camera_up","camera_down")*dt*1.25,-0.05,0.72)
		player.camera_yaw=camera_yaw
		update_hud()
		step_timer-=dt
		if player.is_on_floor() and Vector2(player.velocity.x,player.velocity.z).length()>1.3 and step_timer<=0:
			step_timer=0.28 if Input.is_action_pressed("sprint") else 0.41
			audio.play("step",0.55)
	if state!=State.PLAY: target_beacon.hide()
	if slash_time>0:
		slash_time=maxf(0,slash_time-dt)
		slash.transparency=1.0-slash_time/0.20
		if slash_time<=0: slash.hide()
	update_camera(dt)

func update_camera(dt: float) -> void:
	var desired_focus:=player.global_position+Vector3(0,1.43,0)
	var yaw:=camera_yaw
	var pitch:=camera_pitch
	var dist:=camera_distance
	var title_mode:=state==State.TITLE
	if title_mode:
		title_time+=dt
		yaw=-0.36+sin(title_time*0.10)*0.12
		pitch=0.17
		dist=11.5
		desired_focus=player.global_position+Vector3(-2.8,2.8,-6.5)
	elif state==State.STORY and is_instance_valid(cinematic_target):
		desired_focus=cinematic_target.global_position+Vector3(0,1.25,0)
		dist=5.2; pitch=0.17; yaw=0.46
	elif state==State.ENDING:
		desired_focus=valley.shrine.global_position+Vector3(0,2.9,0)
		dist=13.5; pitch=0.22; yaw=0.16
	camera_focus=camera_focus.lerp(desired_focus,1.0-exp(-dt*(4.5 if title_mode else 10.0)))
	var offset:=Basis(Vector3.UP,yaw)*Vector3(0,sin(pitch)*dist,cos(pitch)*dist)
	var wanted:=camera_focus+offset
	var ray:=PhysicsRayQueryParameters3D.create(camera_focus,wanted)
	ray.exclude=[player.get_rid()]
	var result:=get_world_3d().direct_space_state.intersect_ray(ray)
	if not result.is_empty(): wanted=result.position+(camera_focus-result.position).normalized()*0.24+Vector3.UP*0.10
	if not title_mode:
		wanted.y=maxf(wanted.y,valley.height_at(wanted.x,wanted.z)+0.55)
	camera.position=camera.position.lerp(wanted,1.0-exp(-dt*15.0)) if camera.position.length()>0.1 else wanted
	if camera.position.distance_to(camera_focus)>0.05: camera.look_at(camera_focus,Vector3.UP)

func smoke_test() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	assert(valley.memories.size()==3)
	assert(valley.guardian_points.size()==2)
	new_game()
	assert(state==State.STORY)
	next_story(); next_story()
	assert(state==State.PLAY)
	assert(player.enabled)
	var initial:=player.position
	Input.action_press("move_forward")
	for i in range(30): await get_tree().physics_frame
	Input.action_release("move_forward")
	assert(player.position.distance_to(initial)>0.5,"Player should move")
	assert(player.is_on_floor(),"Player should stand on the terrain")
	assert(absf(player.sole_clearance)<0.04,"Walking boot must meet the ground: %f" % player.sole_clearance)
	print("GROUND PASS: walking sole clearance %.4f m" % player.sole_clearance)
	for i in range(35): await get_tree().physics_frame
	assert(absf(player.sole_clearance)<0.04,"Idle foot must meet the ground: %f" % player.sole_clearance)
	print("GROUND PASS: standing sole clearance %.4f m" % player.sole_clearance)
	var old_y:=player.position.y
	Input.action_press("jump")
	for i in range(8): await get_tree().physics_frame
	Input.action_release("jump")
	assert(player.position.y>old_y+0.15,"Jump needs real upward motion")
	assert(not player.is_on_floor(),"Ground correction must not prevent jumping")
	for i in range(80): await get_tree().physics_frame
	assert(player.is_on_floor() and absf(player.sole_clearance)<0.04,"Boot must meet the ground after landing")
	player.position=valley.ground(Vector2(21,35))+Vector3.UP*0.3
	player.velocity=Vector3.ZERO
	for i in range(30): await get_tree().physics_frame
	assert(player.is_on_floor() and absf(player.sole_clearance)<0.04,"Slope boot clearance: %f" % player.sole_clearance)
	print("GROUND PASS: hillside sole clearance %.4f m" % player.sole_clearance)
	Input.action_press("dodge")
	for i in range(5): await get_tree().physics_frame
	Input.action_release("dodge")
	assert(player.dodge_timer>0.0,"Dodge should trigger")
	assert(absf(player.sole_clearance)<0.05,"Dodge should remain above the ground")
	for i in range(36): await get_tree().physics_frame
	reset_player()
	for i in range(10): await get_tree().physics_frame
	pause_game()
	assert(not player.enabled and state==State.PAUSE)
	resume()
	for i in range(3):
		player.position=valley.memories[i].position+Vector3(0,0.5,1.5)
		interact()
		assert(memory_count==i+1,"Echo recovery failed")
		next_story(); next_story()
		assert(state==State.PLAY)
	assert(wardens.size()==2)
	for w in wardens:
		player.position=w.position+Vector3(0,0,1.7)
		player.facing=Vector3.FORWARD
		for i in range(3):
			player.attack_cooldown=0
			player.start_attack()
		assert(w.dead,"Player sword should defeat each warden")
	assert(defeated_count==2)
	player.position=valley.shrine.global_position+Vector3(0,0.6,2.0)
	interact()
	assert(state==State.STORY)
	next_story(); next_story(); next_story()
	assert(state==State.ENDING)
	assert(save_data.get("completed",false))
	print("SMOKE PASS: collision, movement, jump, pause, 3 echoes, sword hits, 2 wardens, ending")
	get_tree().quit()

# Deterministic visual samples: snap the camera to each view and render only
# the frames needed by the screenshot. This also works on software OpenGL CI.
func save_capture(folder: String,filename: String) -> void:
	update_camera(1.0)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var result:=get_viewport().get_texture().get_image().save_png(folder.path_join(filename))
	assert(result==OK,"Could not save visual capture")
	print("CAPTURE PASS: ",filename)

func capture_test() -> void:
	var folder:="user://captures"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--screenshot-dir="): folder=arg.trim_prefix("--screenshot-dir=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	await get_tree().physics_frame
	await get_tree().physics_frame
	await save_capture(folder,"01-title.png")
	new_game()
	next_story(); next_story()
	await get_tree().physics_frame
	await get_tree().physics_frame
	await save_capture(folder,"02-valley.png")
	var village_pos:=valley.memories[1].position+Vector3(1.9,0,3.5)
	player.position=valley.ground(Vector2(village_pos.x,village_pos.z))+Vector3.UP*0.025
	player.velocity=Vector3.ZERO
	camera_yaw=0.20
	await get_tree().physics_frame
	await get_tree().physics_frame
	await save_capture(folder,"03-village.png")
	camera_yaw=1.22
	camera_pitch=0.09
	camera_distance=3.3
	await save_capture(folder,"05-ground-contact.png")
	camera_distance=5.6
	camera_pitch=0.22
	memory_count=3; restore_memories(); setup_wardens()
	player.position=valley.ground(Vector2(0,-36))+Vector3.UP*0.025
	player.velocity=Vector3.ZERO
	camera_yaw=0
	await get_tree().physics_frame
	await get_tree().physics_frame
	await save_capture(folder,"04-gate.png")
	print("VISUAL CAPTURE COMPLETE: ",folder)
	get_tree().quit()
