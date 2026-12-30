class_name Traveler
extends CharacterBody3D

signal swung(direction: Vector3)
signal hit_taken
signal fell
const WALK_SPEED := 4.5
const RUN_SPEED := 7.2
const JUMP_SPEED := 6.1
const MAX_HP := 5
var hp := MAX_HP
var stamina := 100.0
var enabled := false
var camera_yaw := 0.0
var model: Node3D
var torso: Node3D
var head: Node3D
var hips: Node3D
var left_leg: Node3D
var right_leg: Node3D
var left_knee: Node3D
var right_knee: Node3D
var left_arm: Node3D
var right_arm: Node3D
var left_elbow: Node3D
var right_elbow: Node3D
var cape: MeshInstance3D
var attack_timer := 0.0
var attack_cooldown := 0.0
var invulnerable := 0.0
var dodge_timer := 0.0
var dodge_direction := Vector3.ZERO
var anim_clock := 0.0
var facing := Vector3.FORWARD
var sword_glow: MeshInstance3D
var on_ground_last := true

func pivot(parent: Node3D,pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position=pos
	parent.add_child(n)
	return n

func _ready() -> void:
	name="Traveler"
	floor_snap_length=0.35
	floor_max_angle=deg_to_rad(47)
	safe_margin=0.035
	var c:=CollisionShape3D.new()
	var s:=CapsuleShape3D.new()
	s.radius=0.32
	s.height=1.86
	c.position.y=0.93
	c.shape=s
	add_child(c)
	build_model()
	Art.stylize_character(model)

func build_model() -> void:
	var dark:=Art.mat(Color("#233b3c"))
	var cloth:=Art.mat(Color("#42605d"))
	var coat:=Art.mat(Color("#2b625e"))
	var edge:=Art.mat(Color("#9cb297"))
	var leather:=Art.mat(Color("#635044"))
	var boot:=Art.mat(Color("#383c3b"))
	var skin:=Art.mat(Color("#d7ae88"))
	var hair:=Art.mat(Color("#322e31"))
	var brass:=Art.mat(Color("#c5a773"),0.43)
	var steel:=Art.mat(Color("#b9cfd0"),0.24)
	model=pivot(self,Vector3.ZERO)
	hips=pivot(model,Vector3(0,0.97,0))
	torso=pivot(hips,Vector3(0,0.08,0))
	Art.ball(hips,Vector3(0,0,0),Vector3(0.55,0.29,0.33),dark)
	Art.ball(torso,Vector3(0,0.26,0),Vector3(0.61,0.65,0.34),coat,9,16)
	Art.ball(torso,Vector3(0,0.39,0.045),Vector3(0.64,0.39,0.34),cloth,7,14)
	Art.cone(torso,Vector3(0,0.0,0),0.10,0.29,0.27,leather,12)
	Art.box(torso,Vector3(0,0,-0.278),Vector3(0.15,0.13,0.07),brass)
	Art.box(torso,Vector3(0,0,-0.318),Vector3(0.078,0.065,0.026),dark)
	Art.beam(torso,Vector3(-0.24,0.44,-0.17),Vector3(0.23,0.03,-0.202),0.044,leather)
	# Back harness and small explorer's satchel.
	Art.ball(torso,Vector3(0.12,0.09,0.24),Vector3(0.36,0.38,0.24),leather,5,9)
	Art.box(torso,Vector3(0.12,0.13,0.354),Vector3(0.31,0.13,0.05),brass)
	Art.ball(torso,Vector3(-0.27,-0.03,0.02),Vector3(0.23,0.30,0.22),leather)
	Art.cone(torso,Vector3(0,0.56,0),0.14,0.12,0.11,skin)
	head=pivot(torso,Vector3(0,0.62,-0.01))
	Art.ball(head,Vector3(0,0.15,0),Vector3(0.29,0.35,0.29),skin,10,16)
	Art.ball(head,Vector3(0,0.238,0.025),Vector3(0.33,0.20,0.33),hair,7,14)
	Art.ball(head,Vector3(0,0.09,0.11),Vector3(0.31,0.33,0.19),hair)
	for side: float in [-1.0,1.0]:
		Art.ball(head,Vector3(side*0.14,0.14,0),Vector3(0.068,0.09,0.06),skin)
		Art.ball(head,Vector3(side*0.064,0.17,-0.138),Vector3(0.055,0.028,0.018),dark)
		Art.ball(head,Vector3(side*0.063,0.176,-0.149),Vector3(0.018,0.017,0.009),Art.mat(Color("#d5e6d5")))
		Art.ball(head,Vector3(side*0.11,0.23,-0.1),Vector3(0.13,0.18,0.12),hair,4,8)
	Art.ball(head,Vector3(0,0.136,-0.146),Vector3(0.043,0.057,0.046),skin)
	# Raised scarf collar and two-layer cloak.
	Art.cone(torso,Vector3(0,0.48,0),0.19,0.26,0.19,coat,12)
	Art.ball(torso,Vector3(0,0.47,-0.15),Vector3(0.53,0.16,0.20),edge)
	cape=Art.mesh(torso,make_cape(),cloth,Vector3(0,0.45,0.13))
	var cape_material:=cloth.duplicate() as StandardMaterial3D
	cape_material.cull_mode=BaseMaterial3D.CULL_DISABLED
	cape.material_override=cape_material
	var badge_mat:=Art.mat(Color("#b5dac3"),0.65,0.22)
	Art.ball(torso,Vector3(0,0.44,0.304),Vector3(0.13,0.13,0.035),badge_mat,4,6)
	for side: float in [-1.0,1.0]:
		var leg:=pivot(hips,Vector3(side*0.16,-0.03,0))
		var knee:=pivot(leg,Vector3(0,-0.43,0))
		Art.cone(leg,Vector3(0,-0.21,0),0.43,0.105,0.13,dark,9)
		Art.ball(knee,Vector3(0,0.0,-0.035),Vector3(0.23,0.23,0.23),leather,5,9)
		Art.cone(knee,Vector3(0,-0.17,0),0.36,0.091,0.103,boot,9)
		Art.ball(knee,Vector3(0,-0.36,-0.065),Vector3(0.22,0.20,0.34),boot,6,10)
		Art.box(knee,Vector3(0,-0.12,-0.084),Vector3(0.19,0.07,0.045),brass)
		var arm:=pivot(torso,Vector3(side*0.32,0.39,0))
		var elbow:=pivot(arm,Vector3(0,-0.30,0))
		Art.ball(arm,Vector3(0,-0.06,0),Vector3(0.25,0.25,0.26),coat,5,10)
		Art.cone(arm,Vector3(0,-0.17,0),0.27,0.08,0.11,cloth,9)
		Art.cone(elbow,Vector3(0,-0.12,0),0.27,0.075,0.086,leather,9)
		Art.ball(elbow,Vector3(0,-0.27,0),Vector3(0.136,0.17,0.144),skin)
		Art.cone(elbow,Vector3(0,-0.24,0),0.055,0.085,0.085,brass,9)
		if side<0:
			left_leg=leg; left_knee=knee; left_arm=arm; left_elbow=elbow
		else:
			right_leg=leg; right_knee=knee; right_arm=arm; right_elbow=elbow
			var weapon:=pivot(elbow,Vector3(0,-0.28,-0.055))
			weapon.rotation.x=-PI/2.0
			Art.cone(weapon,Vector3(0,0.035,0),0.24,0.045,0.045,leather)
			Art.box(weapon,Vector3(0,0.18,0),Vector3(0.31,0.07,0.10),brass,Vector3(0,0,0.05))
			Art.cone(weapon,Vector3(0,0.55,0),0.70,0.091,0.03,steel,4)
			Art.cone(weapon,Vector3(0,0.95,0),0.13,0.03,0,steel,4)
			sword_glow=Art.box(weapon,Vector3(0,0.58,-0.055),Vector3(0.028,0.60,0.012),Art.mat(Color("#81d9cd"),0.5,0.7))
			sword_glow.visible=false

func make_cape() -> ArrayMesh:
	var v:=PackedVector3Array()
	var cols:=PackedColorArray()
	var points: Array[Vector3]=[]
	for j in range(9):
		var t:=float(j)/8.0
		for i in range(7):
			var x:=(float(i)/6.0-0.5)*(0.55+0.14*t)
			points.append(Vector3(x,-t*0.84,0.075+0.15*t+0.055*cos(i*PI/2.0)*t))
	for j in 8:
		for i in 6:
			for k in [j*7+i,j*7+i+1,(j+1)*7+i,j*7+i+1,(j+1)*7+i+1,(j+1)*7+i]:
				v.append(points[k])
				cols.append(Color.WHITE)
	return Art.mesh_from_triangles(v,cols)

func start_attack() -> void:
	if not enabled or attack_cooldown>0 or dodge_timer>0: return
	attack_timer=0.40
	attack_cooldown=0.58
	swung.emit(facing)

func take_hit(origin: Vector3) -> bool:
	if invulnerable>0 or dodge_timer>0 or not enabled: return false
	hp=maxi(0,hp-1)
	invulnerable=1.2
	var shove:=(global_position-origin).normalized()
	velocity+=Vector3(shove.x,0.4,shove.z)*3.5
	hit_taken.emit()
	if hp==0: fell.emit()
	return true

func _physics_process(dt: float) -> void:
	attack_timer=maxf(0.0,attack_timer-dt)
	attack_cooldown=maxf(0.0,attack_cooldown-dt)
	invulnerable=maxf(0.0,invulnerable-dt)
	dodge_timer=maxf(0.0,dodge_timer-dt)
	if not enabled:
		animate(dt,0.0,false)
		return
	var axis:=Input.get_vector("move_left","move_right","move_forward","move_back")
	var dir:=(Basis(Vector3.UP,camera_yaw)*Vector3(axis.x,0,axis.y))
	var moving:=dir.length()>0.10
	if moving: dir=dir.normalized()
	var sprint:=moving and Input.is_action_pressed("sprint") and stamina>2.0 and is_on_floor()
	var speed:=RUN_SPEED if sprint else WALK_SPEED
	if Input.is_action_just_pressed("dodge") and stamina>=20 and dodge_timer<=0:
		dodge_direction=dir if moving else facing
		stamina-=20
		dodge_timer=0.34
	if dodge_timer>0:
		dir=dodge_direction
		speed=10.5
		moving=true
	if attack_timer>0: speed*=0.3
	if sprint and dodge_timer<=0: stamina=maxf(0,stamina-dt*19)
	else: stamina=minf(100,stamina+dt*14)
	velocity.x=move_toward(velocity.x,dir.x*speed,dt*29.0)
	velocity.z=move_toward(velocity.z,dir.z*speed,dt*29.0)
	if moving and attack_timer<=0:
		facing=dir
		model.rotation.y=lerp_angle(model.rotation.y,atan2(-dir.x,-dir.z),1.0-exp(-dt*14.0))
	if is_on_floor():
		if Input.is_action_just_pressed("jump") and dodge_timer<=0:
			velocity.y=JUMP_SPEED
		else: velocity.y=-0.4
	else: velocity.y-=16.5*dt
	move_and_slide()
	if global_position.y < -6: fell.emit()
	animate(dt,Vector2(velocity.x,velocity.z).length(),sprint)
	on_ground_last=is_on_floor()

func animate(dt: float,speed: float,sprint: bool) -> void:
	var amplitude:=clampf(speed/WALK_SPEED,0.0,1.0)
	anim_clock+=dt*(1.6+speed*1.8)
	var step:=sin(anim_clock)
	var opp:=-step
	var air:=not is_on_floor() and enabled
	var target_bob:=0.024*cos(anim_clock*2.0)*amplitude if not air else 0.02
	hips.position.y=lerpf(hips.position.y,0.97+target_bob,dt*12.0)
	torso.rotation.z=lerpf(torso.rotation.z,step*0.05*amplitude,dt*10)
	torso.rotation.x=lerpf(torso.rotation.x,-0.17 if sprint else 0.0,dt*8)
	left_leg.rotation.x=lerpf(left_leg.rotation.x,step*0.62*amplitude if not air else -0.45,dt*16)
	right_leg.rotation.x=lerpf(right_leg.rotation.x,opp*0.62*amplitude if not air else 0.32,dt*16)
	left_knee.rotation.x=lerpf(left_knee.rotation.x,maxf(0,-step)*0.78*amplitude,dt*18)
	right_knee.rotation.x=lerpf(right_knee.rotation.x,maxf(0,-opp)*0.78*amplitude,dt*18)
	left_arm.rotation.x=lerpf(left_arm.rotation.x,opp*0.43*amplitude,dt*10)
	left_arm.rotation.z=0.10
	left_elbow.rotation.x=-0.16
	if attack_timer>0:
		var progress:=1.0-attack_timer/0.40
		right_arm.rotation=Vector3(-1.2+0.8*progress,-0.4+progress*1.8,-0.8-progress*0.9)
		torso.rotation.y=-0.55+progress*1.1
		right_elbow.rotation.x=-0.45
		sword_glow.visible=true
	else:
		right_arm.rotation.x=lerpf(right_arm.rotation.x,step*0.33*amplitude-0.16,dt*12.0)
		right_arm.rotation.y=lerpf(right_arm.rotation.y,0,dt*11.0)
		right_arm.rotation.z=lerpf(right_arm.rotation.z,-0.13,dt*12.0)
		right_elbow.rotation.x=lerpf(right_elbow.rotation.x,-0.24,dt*11.0)
		torso.rotation.y=lerpf(torso.rotation.y,0,dt*12)
		sword_glow.visible=false
	cape.rotation.x=lerpf(cape.rotation.x,-0.15-amplitude*0.7+sin(anim_clock)*0.045,dt*7.0)
	cape.rotation.z=sin(anim_clock*0.7)*0.045
	head.rotation.y=sin(anim_clock*0.22)*0.028
	model.position.y=lerpf(model.position.y,-0.46 if dodge_timer>0 else 0.0,dt*16)
