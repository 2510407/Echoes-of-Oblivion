class_name CryptFighter
extends CharacterBody3D

signal struck(attacker:CryptFighter,style:String)
signal killed(victim:CryptFighter)
signal hurt(victim:CryptFighter,damage:float)
var kind:="hero"
var hp:=100.0
var max_hp:=100.0
var damage:=18.0
var speed:=4.4
var level:=1
var room:=0
var enabled:=true
var dead:=false
var goal:=Vector3.ZERO
var has_goal:=false
var facing:=Vector3.FORWARD
var desired_move:=Vector3.ZERO
var target:CryptFighter
var model:Node3D
var hips:Node3D
var chest:Node3D
var head:Node3D
var arms:Array[Node3D]=[]
var elbows:Array[Node3D]=[]
var legs:Array[Node3D]=[]
var knees:Array[Node3D]=[]
var feet:Array[Node3D]=[]
var cloak:Node3D
var blade:Node3D
var shadow_disc:MeshInstance3D
var attack_time:=0.0
var attack_total:=0.0
var attack_style:="slash"
var strike_done:=true
var attack_cooldown:=0.0
var dodge_time:=0.0
var hurt_time:=0.0
var invulnerable:=0.0
var age:=0.0
var combo:=0
var animation_phase:=0.0
var original_scale:=Vector3.ONE
var death_time:=0.0
var hit_flash:Array[MeshInstance3D]=[]
var corpse_normal:=Vector3.RIGHT
var ai_delay:=0.0
var summon_timer:=0.0
var hitstop:=0.0

func _ready()->void:
	name=kind.capitalize()
	collision_layer=2 if kind=="hero" else 4
	collision_mask=1|4 if kind=="hero" else 1|2|4
	floor_snap_length=0.20
	safe_margin=0.007
	var shape:=CapsuleShape3D.new()
	shape.radius=0.30 if kind!="boss" else 0.55
	shape.height=1.66 if kind!="boss" else 2.4
	var c:=CollisionShape3D.new();c.shape=shape;c.position.y=shape.height*0.5
	add_child(c)
	if kind=="boss":
		max_hp=280;damage=23;speed=2.5
	elif kind=="archer":
		max_hp=54;damage=12;speed=2.7
	elif kind=="guard":
		max_hp=88;damage=15;speed=2.9
	elif kind!="hero":
		max_hp=54;damage=11;speed=3.25
	hp=max_hp
	build_model()
	shadow_disc=CryptArt.soft_shadow(self,0.8 if kind!="boss" else 1.25)
	age=randf()*PI
	ai_delay=randf()*0.32

func build_model()->void:
	var is_hero:=kind=="hero"
	var boss:=kind=="boss"
	var cloth_color:=Color("#254e4d") if is_hero else Color("#33383c")
	var cloth_mat:=Art.shader("res://shaders/cloth.gdshader");cloth_mat.set_shader_parameter("tint",cloth_color)
	var cloth_dark:=Art.mat(Color("#253336") if is_hero else Color("#242a2b"))
	var leather:=Art.mat(Color("#5c4836") if is_hero else Color("#3d3731"))
	var leather_light:=Art.mat(Color("#897656") if is_hero else Color("#615948"))
	var skin:=Art.mat(Color("#d0b499") if is_hero else Color("#b8b8a2"))
	var steel:=Art.mat(Color("#7c959a") if is_hero else Color("#666b65"),0.43)
	var iron:=Art.mat(Color("#4e6063") if is_hero else Color("#484a42"),0.55)
	var edge:=Art.mat(Color("#b7b49b") if is_hero else Color("#827b64"),0.48)
	var brass:=Art.mat(Color("#b49256") if is_hero else Color("#956e45"),0.48)
	var bone:=Art.mat(Color("#b4b3a0"))
	var abyss:=Art.mat(Color("#15191a"))
	model=CryptArt.pivot(self)
	if boss: model.scale=Vector3.ONE*1.55
	original_scale=model.scale
	hips=CryptArt.pivot(model,Vector3(0,0.82,0))
	chest=CryptArt.pivot(hips,Vector3(0,0.08,0))
	# Tapered torso, layered cuirass and split coat.
	Art.ball(hips,Vector3(0,-0.02,0),Vector3(0.42,0.24,0.27),leather,7,12)
	if is_hero or boss or kind=="guard":
		Art.ball(chest,Vector3(0,0.24,0),Vector3(0.54,0.53,0.31),cloth_mat,9,14)
		Art.ball(chest,Vector3(0,0.24,-0.10),Vector3(0.50,0.43,0.24),iron,8,12)
		Art.box(chest,Vector3(0,0.26,-0.228),Vector3(0.035,0.38,0.025),brass)
		Art.cone(hips,Vector3(0,-0.02,0),0.29,0.28,0.23,cloth_mat,12)
		Art.cone(hips,Vector3(0,-0.17,0),0.034,0.285,0.28,leather_light,12)
		Art.beam(chest,Vector3(-0.22,0.41,-0.185),Vector3(0.20,0.03,-0.16),0.032,leather,0.032,4)
	else:
		Art.beam(chest,Vector3(0,-0.05,0),Vector3(0,0.45,0),0.069,bone,0.07)
		for j in 5:
			Art.ball(chest,Vector3(0,0.06+float(j)*0.077,0),Vector3(0.40-absf(2-j)*0.045,0.057,0.24),bone,4,9)
		Art.ball(chest,Vector3(0,0.36,0.02),Vector3(0.44,0.16,0.25),cloth_mat,6,12)
	Art.cone(hips,Vector3(0,0.09,0),0.09,0.245,0.235,leather,12)
	CryptArt.block(hips,Vector3(0,0.09,-0.247),Vector3(0.13,0.10,0.055),brass)
	CryptArt.block(hips,Vector3(0.23,0.0,0.04),Vector3(0.16,0.22,0.17),leather)
	# Hooded traveler; skeleton enemies use a defined brow, jaw, eye sockets.
	head=CryptArt.pivot(chest,Vector3(0,0.47,0))
	Art.cone(head,Vector3(0,0.012,0),0.13,0.08,0.07,skin,10)
	if is_hero:
		Art.ball(head,Vector3(0,0.16,0.028),Vector3(0.36,0.39,0.36),cloth_mat,10,16)
		Art.ball(head,Vector3(0,0.13,-0.07),Vector3(0.24,0.29,0.245),skin,8,14)
		Art.ball(head,Vector3(0,0.24,-0.12),Vector3(0.29,0.14,0.22),cloth_dark,6,12)
		for side:float in [-1.0,1.0]:
			Art.ball(head,Vector3(side*0.115,0.12,-0.062),Vector3(0.10,0.28,0.20),cloth_mat,6,10)
			Art.ball(head,Vector3(side*0.048,0.15,-0.189),Vector3(0.035,0.022,0.013),abyss)
		Art.ball(head,Vector3(0,0.105,-0.193),Vector3(0.037,0.05,0.04),skin)
		Art.cone(chest,Vector3(0,0.415,0),0.15,0.20,0.18,cloth_mat,12)
		cloak=CryptArt.pivot(chest,Vector3(0,0.37,0.16))
		var capemat:=cloth_mat
		Art.mesh(cloak,cape_mesh(),capemat)
		Art.beam(cloak,Vector3(-0.23,-0.05,0.045),Vector3(-0.33,-0.73,0.10),0.013,brass,0.012,5)
		Art.beam(cloak,Vector3(0.23,-0.05,0.045),Vector3(0.33,-0.73,0.10),0.013,brass,0.012,5)
		Art.ball(chest,Vector3(0.16,0.34,-0.18),Vector3(0.085,0.085,0.035),brass,5,10)
	else:
		Art.ball(head,Vector3(0,0.17,0),Vector3(0.275,0.32,0.25),bone,8,12)
		Art.ball(head,Vector3(0,0.041,-0.06),Vector3(0.195,0.115,0.18),bone,4,8)
		for side:float in [-1.0,1.0]:
			Art.ball(head,Vector3(side*0.061,0.158,-0.116),Vector3(0.083,0.073,0.025),abyss,4,8)
			Art.ball(head,Vector3(side*0.059,0.158,-0.132),Vector3(0.025,0.023,0.014),Art.mat(Color("#d6824a"),0.9,0.5),4,6)
		Art.ball(head,Vector3(0,0.113,-0.125),Vector3(0.04,0.055,0.023),abyss,4,6)
		if boss:
			Art.cone(head,Vector3(0,0.28,0),0.15,0.23,0.2,iron,8)
			for side:float in [-1,1]:
				Art.beam(head,Vector3(side*0.13,0.29,0),Vector3(side*0.24,0.48,0.02),0.065,brass,0.0,6)
		else:
			Art.ball(head,Vector3(0,0.23,0.047),Vector3(0.31,0.23,0.24),cloth_dark,6,10)
		cloak=CryptArt.pivot(chest,Vector3(0,0.35,0.14))
		if boss or kind=="guard": Art.mesh(cloak,cape_mesh(),cloth_mat)
	for side:float in [-1,1]:
		var leg:=CryptArt.pivot(hips,Vector3(side*0.125,-0.01,0))
		var knee:=CryptArt.pivot(leg,Vector3(0,-0.36,0))
		var foot:=CryptArt.pivot(knee,Vector3(0,-0.375,-0.04))
		legs.append(leg);knees.append(knee);feet.append(foot)
		var leg_mat:=leather if is_hero or boss or kind=="guard" else bone
		Art.cone(leg,Vector3(0,-0.175,0),0.34,0.083,0.106,leg_mat,10)
		Art.ball(knee,Vector3(0,0,-0.018),Vector3(0.18,0.18,0.18),iron if is_hero or boss else bone,6,10)
		Art.cone(knee,Vector3(0,-0.17,0),0.33,0.075,0.085,leg_mat,10)
		Art.cone(knee,Vector3(0,-0.21,0),0.05,0.10,0.10,leather_light,10)
		# Flat boot contact at exactly y=0.0 in the neutral pose.
		CryptArt.block(foot,Vector3(0,-0.035,-0.015),Vector3(0.19,0.08,0.30),cloth_dark)
		Art.ball(foot,Vector3(0,0.017,-0.038),Vector3(0.18,0.12,0.29),leather,7,12)
		var arm:=CryptArt.pivot(chest,Vector3(side*0.27,0.36,0))
		var elbow:=CryptArt.pivot(arm,Vector3(0,-0.265,0))
		arms.append(arm);elbows.append(elbow)
		Art.ball(arm,Vector3(0,-0.055,0),Vector3(0.235,0.20,0.25),cloth_mat if is_hero else iron,6,12)
		if is_hero or boss or kind=="guard":
			Art.ball(arm,Vector3(side*0.025,-0.025,-0.01),Vector3(0.265,0.15,0.26),iron,7,12)
			Art.box(arm,Vector3(side*0.055,-0.055,-0.135),Vector3(0.09,0.09,0.038),edge)
		Art.cone(arm,Vector3(0,-0.16,0),0.24,0.064,0.082,leather if is_hero else bone,9)
		Art.ball(elbow,Vector3(0,0,0),Vector3(0.14,0.14,0.14),leather if is_hero else bone,5,9)
		Art.cone(elbow,Vector3(0,-0.11,0),0.23,0.066,0.075,leather if is_hero or boss else bone,9)
		Art.cone(elbow,Vector3(0,-0.19,0),0.10,0.085,0.09,iron,9)
		Art.ball(elbow,Vector3(0,-0.25,0),Vector3(0.12,0.14,0.12),leather if is_hero else bone,5,10)
		if side>0:
			blade=CryptArt.pivot(elbow,Vector3(0,-0.25,-0.035))
			blade.rotation.x=-PI/2.0
			var l:=0.95 if is_hero or boss else 0.74
			Art.cone(blade,Vector3(0,0.015,0),0.20,0.041,0.041,leather)
			CryptArt.block(blade,Vector3(0,0.14,0),Vector3(0.31,0.075,0.095),brass if is_hero else iron)
			Art.ball(blade,Vector3(0,-0.10,0),Vector3(0.105,0.10,0.10),brass,5,8)
			var b:=Art.cone(blade,Vector3(0,0.16+l*0.44,0),l*0.88,0.082,0.066,steel,4)
			b.scale.z=0.33
			var tip:=Art.cone(blade,Vector3(0,0.16+l*0.95,0),l*0.22,0.066,0.0,steel,4);tip.scale.z=0.33
			Art.box(blade,Vector3(0,0.16+l*0.44,-0.03),Vector3(0.018,l*0.69,0.014),iron)
	# One shadow-disc serves a grounded silhouette even on low-end web renderers.

func cape_mesh()->ArrayMesh:
	var v:=PackedVector3Array();var uv:=PackedVector2Array()
	var pts:Array[Vector3]=[]
	for j in 7:
		var f:=float(j)/6.0
		for i in 7:
			var u:=float(i)/6.0
			var x:=(u-0.5)*(0.47+0.18*f)
			pts.append(Vector3(x,-f*0.77,0.10+0.12*f+cos(u*TAU*2)*0.035*f))
	for j in 6:
		for i in 6:
			for k:int in [j*7+i,j*7+i+1,(j+1)*7+i,j*7+i+1,(j+1)*7+i+1,(j+1)*7+i]:
				v.append(pts[k]);uv.append(Vector2(float(k%7)/6.0,float(k/7)/6.0))
	return Art.mesh_from_triangles(v,PackedColorArray(),uv)

func attack(style:="slash",direction:=Vector3.ZERO)->bool:
	if dead or not enabled or attack_cooldown>0 or dodge_time>0: return false
	if direction.length_squared()>0.05:facing=direction.normalized()
	attack_style=style
	attack_total=0.52 if style=="slash" else (0.66 if style=="cleave" else 0.9)
	if kind=="boss": attack_total=0.98
	attack_time=attack_total
	attack_cooldown=attack_total+0.05
	strike_done=false
	combo=(combo+1)%3
	return true

func dodge(dir:Vector3)->bool:
	if dead or dodge_time>0 or attack_time>0:return false
	if dir.length_squared()>0.03:facing=dir.normalized()
	dodge_time=0.31;invulnerable=0.39;return true

func receive_hit(amount:float,source:Vector3)->bool:
	if dead or invulnerable>0:return false
	hp=maxf(0,hp-amount)
	hurt_time=0.19
	if kind=="hero":invulnerable=0.25
	hurt.emit(self,amount)
	if hp<=0:
		dead=true;death_time=0.50;velocity=Vector3.ZERO
		collision_layer=0;collision_mask=0
		corpse_normal=Vector3.RIGHT if source.x>global_position.x else Vector3.LEFT
		killed.emit(self)
	return true

func step(dt:float)->void:
	age+=dt
	if dead:
		death_time=maxf(0,death_time-dt)
		model.rotation.z=lerpf(model.rotation.z,corpse_normal.x*PI*0.46,dt*8)
		model.position.y=lerpf(model.position.y,0.22,dt*8)
		return
	if not enabled: return
	attack_cooldown=maxf(0,attack_cooldown-dt)
	hurt_time=maxf(0,hurt_time-dt)
	invulnerable=maxf(0,invulnerable-dt)
	dodge_time=maxf(0,dodge_time-dt)
	var attack_before:=attack_time
	attack_time=maxf(0,attack_time-dt)
	if not strike_done and attack_before>0 and attack_time<attack_total*(0.61 if kind=="hero" else 0.44):
		strike_done=true
		struck.emit(self,attack_style)
	var move_dir:=desired_move
	if attack_time>0:move_dir=Vector3.ZERO
	if dodge_time>0:
		move_dir=facing*2.55
	elif move_dir.length_squared()>0.012:
		facing=move_dir.normalized()
	velocity.x=move_toward(velocity.x,move_dir.x*speed,dt*44)
	velocity.z=move_toward(velocity.z,move_dir.z*speed,dt*44)
	velocity.y=-0.6
	move_and_slide()
	model.rotation.y=lerp_angle(model.rotation.y,atan2(-facing.x,-facing.z),1.0-exp(-dt*18.0))
	animate(dt,Vector2(velocity.x,velocity.z).length())

func animate(dt:float,s:float)->void:
	var amp:=clampf(s/speed,0.0,1.0)
	animation_phase+=dt*(1.7+s*2.6)
	var wave:=sin(animation_phase)
	var lean: float=0.08*amp
	chest.rotation.x=lerpf(chest.rotation.x,-lean,dt*10)
	chest.rotation.z=wave*amp*0.035
	var y:=0.82+cos(animation_phase*2.0)*0.017*amp
	hips.position.y=y
	for i in 2:
		var side:float=-1 if i==0 else 1
		var f:=wave*side*amp
		legs[i].rotation.x=lerpf(legs[i].rotation.x,f*0.68,dt*18)
		knees[i].rotation.x=lerpf(knees[i].rotation.x,maxf(0.0,-f)*0.85,dt*19)
		feet[i].rotation.x=-(legs[i].rotation.x+knees[i].rotation.x)
		arms[i].rotation.x=lerpf(arms[i].rotation.x,-f*0.28-0.18,dt*12)
		arms[i].rotation.y=lerpf(arms[i].rotation.y,0.0,dt*12)
		arms[i].rotation.z=lerpf(arms[i].rotation.z,-side*0.18,dt*12)
		elbows[i].rotation.x=lerpf(elbows[i].rotation.x,-0.38,dt*12)
	# Pin the closest foot to the exact flat floor. Raised foot stays airborne.
	var sole:=INF
	for foot in feet:sole=minf(sole,foot.to_global(Vector3(0,-0.075,0)).y)
	model.position.y=clampf(model.position.y-sole+0.009,-0.2,0.1)
	if attack_time>0:
		var t:=1.0-attack_time/attack_total
		var swing:=smoothstep(0.15,0.68,t)
		var direction:float=-1.0 if combo==1 else 1.0
		chest.rotation.y=direction*lerpf(-0.88,0.85,swing)
		arms[1].rotation=Vector3(lerpf(-1.5,-0.42,swing),direction*lerpf(-0.7,1.35,swing),-0.85+0.64*swing)
		elbows[1].rotation.x=-0.68+0.38*swing
		arms[0].rotation.x=-0.54
		hips.position.y-=0.035*sin(t*PI)
	else: chest.rotation.y=lerpf(chest.rotation.y,0.0,dt*13)
	if dodge_time>0:
		chest.rotation.x=-0.55
		hips.position.y-=0.10
	if cloak:
		cloak.rotation.x=lerpf(cloak.rotation.x,-0.08-0.62*amp,dt*9)
		cloak.rotation.z=wave*0.07*amp
	if hurt_time>0:
		chest.rotation.z+=sin(hurt_time*20.0)*0.10
