class_name Warden
extends CharacterBody3D
signal defeated
var hp:=3
var player: Traveler
var home:=Vector3.ZERO
var active:=false
var dead:=false
var visual: Node3D
var arms: Array[Node3D]=[]
var legs: Array[Node3D]=[]
var core: MeshInstance3D
var clock:=0.0
var windup:=0.0
var rest:=0.0
var stun:=0.0
var attack_ring: MeshInstance3D
var original_color:=Color("#d9b46b")
var is_attacking:=false

func _ready() -> void:
	home=position
	var collision:=CollisionShape3D.new()
	var shape:=CapsuleShape3D.new()
	shape.radius=0.52; shape.height=2.15
	collision.shape=shape; collision.position.y=1.07
	add_child(collision)
	visual=Node3D.new()
	add_child(visual)
	var rock:=Art.mat(Color("#75827a"))
	var plate:=Art.mat(Color("#b9ae89"))
	var dark:=Art.mat(Color("#344b4b"))
	var light:=Art.mat(original_color,0.5,1.5)
	Art.ball(visual,Vector3(0,1.28,0),Vector3(0.94,1.15,0.60),rock,4,7)
	Art.box(visual,Vector3(0,1.55,-0.25),Vector3(0.63,0.18,0.22),plate)
	Art.ball(visual,Vector3(0,2.02,0),Vector3(0.64,0.43,0.49),dark,4,6)
	Art.box(visual,Vector3(0,2.03,-0.23),Vector3(0.39,0.095,0.12),light)
	core=Art.ball(visual,Vector3(0,1.26,-0.32),Vector3(0.27,0.33,0.13),light,4,6)
	for s: float in [-1,1]:
		var limb:=Node3D.new()
		limb.position=Vector3(s*0.58,1.57,0)
		visual.add_child(limb)
		Art.ball(limb,Vector3(0,-0.05,0),Vector3(0.47,0.42,0.46),plate,3,6)
		Art.ball(limb,Vector3(0,-0.43,0),Vector3(0.32,0.50,0.32),rock,4,7)
		Art.ball(limb,Vector3(0,-0.76,0),Vector3(0.43,0.45,0.4),dark,3,6)
		Art.box(limb,Vector3(0,-0.73,-0.22),Vector3(0.21,0.11,0.09),light)
		arms.append(limb)
		var leg:=Node3D.new()
		leg.position=Vector3(s*0.26,0.87,0)
		visual.add_child(leg)
		Art.cone(leg,Vector3(0,-0.32,0),0.68,0.17,0.22,rock,5)
		Art.ball(leg,Vector3(0,-0.71,-0.09),Vector3(0.43,0.29,0.55),plate,3,6)
		legs.append(leg)
	Art.stylize_character(visual)
	var ring:=PlaneMesh.new()
	ring.size=Vector2(4.6,4.6)
	var ringmat:=Art.shader("res://shaders/sigil.gdshader")
	ringmat.set_shader_parameter("light_color",Color("#ffac6b"))
	attack_ring=Art.mesh(self,ring,ringmat,Vector3(0,0.07,0))
	attack_ring.visible=false

func take_hit() -> void:
	if dead: return
	hp-=1
	stun=0.48
	windup=0
	is_attacking=false
	if hp<=0:
		dead=true
		collision_layer=0
		collision_mask=0
		attack_ring.visible=false
		defeated.emit()
		var tw:=create_tween()
		tw.tween_property(visual,"scale",Vector3(1.05,0.06,1.05),0.65).set_trans(Tween.TRANS_QUAD)
		tw.tween_callback(queue_free)

func _physics_process(dt: float) -> void:
	if not active or not is_instance_valid(player) or dead: return
	clock+=dt
	stun=maxf(0,stun-dt)
	rest=maxf(0,rest-dt)
	var to_player:=player.global_position-global_position
	to_player.y=0
	var distance:=to_player.length()
	var dir:=to_player.normalized()
	if distance<16:
		visual.rotation.y=lerp_angle(visual.rotation.y,atan2(-dir.x,-dir.z),dt*6)
	var walking:=false
	if stun>0:
		is_attacking=false
		attack_ring.visible=false
		visual.position.y=sin(stun*PI*8)*0.06
		velocity.x=0; velocity.z=0
	elif is_attacking:
		windup-=dt
		attack_ring.visible=true
		attack_ring.material_override.set_shader_parameter("strength",0.45+0.55*(1.0-windup/0.78))
		if windup<=0:
			is_attacking=false
			attack_ring.visible=false
			rest=0.95
			if distance<=2.55: player.take_hit(global_position)
	elif distance<2.2 and rest<=0:
		is_attacking=true
		windup=0.78
		velocity.x=0; velocity.z=0
	elif distance<16 and distance>1.8 and rest<=0:
		velocity.x=dir.x*2.15
		velocity.z=dir.z*2.15
		walking=true
	else:
		velocity.x=move_toward(velocity.x,0,dt*15)
		velocity.z=move_toward(velocity.z,0,dt*15)
	if not is_on_floor(): velocity.y-=16*dt
	else: velocity.y=-0.4
	move_and_slide()
	for i in 2:
		var a:=sin(clock*7.0+i*PI)*0.35 if walking else 0.0
		legs[i].rotation.x=lerpf(legs[i].rotation.x,a,dt*8)
		arms[i].rotation.x=lerpf(arms[i].rotation.x,-1.8 if is_attacking else -a,dt*9)
	core.scale=Vector3(0.27,0.33,0.13)*(1.0+0.12*sin(clock*5.0))
