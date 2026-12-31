class_name AshenDungeon
extends Node3D

const TILE:=1.55
const ROOMS:Array[Rect2i]=[Rect2i(-5,3,11,8),Rect2i(-6,-10,13,10),Rect2i(-6,-24,13,10)]
const HALLS:Array[Rect2i]=[Rect2i(-1,0,3,3),Rect2i(0,-14,3,4)]
const SPAWN:=Vector3(0,0,12.4)
var walkable: Dictionary={}
var rng:=RandomNumberGenerator.new()
var torch_roots:Array[Node3D]=[]
var torch_lights:Array[OmniLight3D]=[]
var flames:Array[Node3D]=[]
var blockers:Array[StaticBody3D]=[]
var stone:ShaderMaterial
var wall_mat:ShaderMaterial
var dark_mat:ShaderMaterial
var wood:StandardMaterial3D
var iron:StandardMaterial3D
var gold:StandardMaterial3D
var ember:StandardMaterial3D
var core:StandardMaterial3D
var floor_trans:Array[Transform3D]=[]
var floor_colors:Array[Color]=[]
var wall_trans:Array[Transform3D]=[]
var wall_colors:Array[Color]=[]
var trim_trans:Array[Transform3D]=[]
var trim_colors:Array[Color]=[]
var debris_trans:Array[Transform3D]=[]
var debris_colors:Array[Color]=[]
var gate_nodes:Array[Node3D]=[]

func _ready() -> void:
	rng.seed=140712
	stone=CryptArt.stone(Color("#5b5b55"),0.55,1.05)
	wall_mat=CryptArt.stone(Color("#565b59"),0.38,1.1)
	dark_mat=CryptArt.stone(Color("#3b4543"),0.35,0.9)
	wood=Art.mat(Color("#614b39"))
	iron=Art.mat(Color("#394748"),0.46)
	gold=Art.mat(Color("#a88d58"),0.56)
	ember=Art.mat(Color("#ff8c33"),0.85,1.4)
	core=Art.mat(Color("#ffe0a1"),0.9,2.8)
	for rect in ROOMS+HALLS:
		for x in range(rect.position.x,rect.end.x):
			for z in range(rect.position.y,rect.end.y): walkable[Vector2i(x,z)]=true
		# Continuous collision floor under the individual slab meshes.
		var mid:=Vector3((rect.position.x+rect.end.x-1)*TILE*0.5,-0.18,(rect.position.y+rect.end.y-1)*TILE*0.5)
		Art.collider(self,mid,Vector3(rect.size.x*TILE,0.36,rect.size.y*TILE))
		Art.box(self,mid,Vector3(rect.size.x*TILE,0.25,rect.size.y*TILE),dark_mat)
	for cell:Vector2i in walkable:
		var p:=world(cell)
		var size:=Vector3(TILE-0.028,rng.randf_range(0.13,0.19),TILE-0.029)
		var brightness:=rng.randf_range(0.73,1.0)
		add_block(floor_trans,floor_colors,p+Vector3(0,-size.y/2.0+0.002,0),size,Color(brightness,brightness,brightness*0.94),Vector3(0,rng.randf_range(-0.007,0.007),0))
		for side:Vector2i in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
			if not walkable.has(cell+side): boundary(cell,side)
		if rng.randf()<0.13: chips(p)
	CryptArt.multi_blocks(self,stone,floor_trans,floor_colors,false)
	CryptArt.multi_blocks(self,wall_mat,wall_trans,wall_colors)
	CryptArt.multi_blocks(self,dark_mat,trim_trans,trim_colors)
	CryptArt.multi_blocks(self,wall_mat,debris_trans,debris_colors)
	# Structural arches mark transitions between chambers; front is intentionally
	# cut away to protect combat visibility from the fixed camera.
	arch(Vector3(0,0,3.85),4.5)
	arch(Vector3(TILE,0,-16.0),4.5)
	for p:Vector3 in [Vector3(-6.5,0,8.4),Vector3(6.5,0,4.7),Vector3(-6.5,0,-3.1),Vector3(7.7,0,-9.3),Vector3(-6.6,0,-25),Vector3(7.8,0,-29.0)]:
		pillar(p)
	for p:Vector3 in [Vector3(-5,0,13.5),Vector3(5.9,0,9.5),Vector3(-7.6,0,-9.5),Vector3(8.0,0,-4),Vector3(-6.5,0,-32),Vector3(7,0,-20)]:
		crate(p,0.72)
		if rng.randf()<0.7: crate(p+Vector3(0.0,0.72,0.0),0.58)
	# An original broken reliquary and brass inlay in the final chamber.
	reliquary(Vector3(0,0,-34))
	# Bake only immobile scenery, before adding moving flames and unlockable gates.
	Art.batch_static(self)
	for p:Vector3 in [Vector3(-6.5,0,8.4),Vector3(6.5,0,4.7),Vector3(-6.5,0,-3.1),Vector3(7.7,0,-9.3),Vector3(-6.6,0,-25),Vector3(7.8,0,-29.0)]:
		torch(p+Vector3(0.0,1.45,0.47))
	for i in 2:
		var z:=2.6 if i==0 else -15.6
		var x:=0.0 if i==0 else TILE
		barred_gate(Vector3(x,0,z))

func world(cell:Vector2i)->Vector3:
	return Vector3(cell.x*TILE,0,cell.y*TILE)

func has_ground(p:Vector3)->bool:
	return walkable.has(Vector2i(roundi(p.x/TILE),roundi(p.z/TILE)))

func nearest_ground(p:Vector3)->Vector3:
	var c:=Vector2i(roundi(p.x/TILE),roundi(p.z/TILE))
	if walkable.has(c): return Vector3(p.x,0,p.z)
	var best:=Vector3.ZERO;var best_d:=INF
	for cell:Vector2i in walkable:
		var q:=world(cell)
		var d:=q.distance_squared_to(p)
		if d<best_d: best_d=d;best=q
	return best

func add_block(ts:Array[Transform3D],cs:Array[Color],p:Vector3,s:Vector3,c:Color,rotation:=Vector3.ZERO)->void:
	ts.append(Transform3D(Basis.from_euler(rotation).scaled(s),p))
	cs.append(c)

func boundary(cell:Vector2i,side:Vector2i)->void:
	var p:=world(cell)+Vector3(side.x,0,side.y)*TILE*0.5
	# View direction +X/+Z: low cutaway on near sides, taller rear walls.
	var tall:=side.x<0 or side.y<0
	var courses:=6 if tall else 1
	var width:=0.44 if tall else 0.32
	var axis:=Vector3(side.y,0,side.x)
	var wall_height:=courses*0.47
	var sz:=Vector3(width,wall_height,TILE+0.08) if side.x!=0 else Vector3(TILE+0.08,wall_height,width)
	Art.collider(self,p+Vector3(0,0.9,0),Vector3(sz.x,1.8,sz.z))
	for row in courses:
		for col in 2:
			var delta:float=(float(col)-0.5)*TILE*0.5
			var q:=p+axis*delta+Vector3(0,0.23+row*0.47,0)
			var s:=Vector3(width,0.455,TILE*0.50-0.024) if side.x!=0 else Vector3(TILE*0.50-0.024,0.455,width)
			var k:=rng.randf_range(0.72,1.0)
			add_block(wall_trans,wall_colors,q,s,Color(k,k,k*0.98))
	var cap:=Vector3(width+0.14,0.14,TILE+0.05) if side.x!=0 else Vector3(TILE+0.05,0.14,width+0.14)
	add_block(trim_trans,trim_colors,p+Vector3(0,wall_height+0.04,0),cap,Color.WHITE)

func chips(p:Vector3)->void:
	for i in rng.randi_range(1,3):
		var s:=rng.randf_range(0.075,0.19)
		add_block(debris_trans,debris_colors,p+Vector3(rng.randf_range(-0.64,0.64),s*0.25,rng.randf_range(-0.64,0.64)),Vector3(s,s*0.55,s*0.83),Color(0.78,0.82,0.79),Vector3(0,rng.randf()*TAU,0))

func pillar(p:Vector3)->void:
	CryptArt.block(self,p+Vector3(0,0.13,0),Vector3(1.02,0.26,1.02),dark_mat)
	CryptArt.block(self,p+Vector3(0,0.36,0),Vector3(0.86,0.24,0.86),stone)
	for i in 5:
		CryptArt.block(self,p+Vector3(0,0.64+i*0.42,0),Vector3(0.62,0.40,0.62),wall_mat)
	CryptArt.block(self,p+Vector3(0,2.65,0),Vector3(0.83,0.19,0.83),stone)
	CryptArt.block(self,p+Vector3(0,2.83,0),Vector3(1.02,0.19,1.02),dark_mat)
	Art.collider(self,p+Vector3(0,1.0,0),Vector3(0.7,2,0.7))

func arch(p:Vector3,width:float)->void:
	var radius:=width/2.0
	for side:float in [-1,1]:
		for j in 4:
			CryptArt.block(self,p+Vector3(side*(radius+0.24),0.24+j*0.47,0),Vector3(0.51,0.45,0.68),wall_mat)
		CryptArt.block(self,p+Vector3(side*(radius+0.24),1.91,0),Vector3(0.77,0.18,0.84),dark_mat)
	for j in 12:
		var a:float=PI*(float(j)+0.5)/12.0
		var pos:=p+Vector3(cos(a)*(radius+0.23),1.95+sin(a)*(radius+0.23),0)
		CryptArt.block(self,pos,Vector3(0.59,0.57,0.72),stone,Vector3(0,0,a-PI/2.0))
	# Keystone, intentionally a distinct silhouette.
	CryptArt.block(self,p+Vector3(0,1.95+radius+0.32,0),Vector3(0.54,0.78,0.84),dark_mat)

func torch(p:Vector3)->void:
	var n:=CryptArt.pivot(self,p)
	torch_roots.append(n)
	Art.box(n,Vector3(0,0.1,-0.07),Vector3(0.22,0.37,0.10),iron)
	Art.beam(n,Vector3(0,-0.08,0),Vector3(0,0.51,0.25),0.065,wood,0.08)
	Art.cone(n,Vector3(0,0.43,0.25),0.18,0.10,0.18,iron,8)
	for i in 5:
		var ang:=TAU*i/5.0
		Art.beam(n,Vector3(cos(ang)*0.12,0.42,sin(ang)*0.12+0.25),Vector3(cos(ang)*0.17,0.61,sin(ang)*0.17+0.25),0.026,iron)
	var fire:=CryptArt.pivot(n,Vector3(0,0.63,0.25))
	flames.append(fire)
	Art.ball(fire,Vector3(0,0.08,0),Vector3(0.30,0.58,0.27),ember,5,9)
	Art.ball(fire,Vector3(0,0.03,0),Vector3(0.18,0.35,0.17),core,5,9)
	Art.cone(fire,Vector3(0.035,0.34,0),0.32,0.12,0.0,ember,7)
	var l:=OmniLight3D.new()
	l.position=Vector3(0,0.73,0.46)
	l.light_color=Color("#ffb66c")
	l.light_energy=2.0
	l.omni_range=6.4
	l.omni_attenuation=1.5
	l.shadow_enabled=false
	n.add_child(l); torch_lights.append(l)
	var plane:=PlaneMesh.new();plane.size=Vector2(5.8,5.8)
	var halo:=Art.shader("res://shaders/halo.gdshader")
	halo.set_shader_parameter("glow_color",Color(1.0,0.47,0.15,0.15))
	var g:=Art.mesh(self,plane,halo,Vector3(p.x,0.025,p.z))
	g.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func crate(p:Vector3,s:float)->void:
	CryptArt.block(self,p+Vector3.UP*s*0.5,Vector3.ONE*s,wood)
	for dir:float in [-1.0,1.0]:
		for j:float in [-0.39,0.39]:
			Art.box(self,p+Vector3(j*s,s*0.5,dir*s*0.51),Vector3(s*0.10,s*0.92,s*0.06),iron)
			Art.box(self,p+Vector3(dir*s*0.51,s*0.5,j*s),Vector3(s*0.06,s*0.92,s*0.10),iron)
		for y:float in [0.10,0.90]:
			Art.box(self,p+Vector3(0,s*y,dir*s*0.51),Vector3(s*0.94,s*0.10,s*0.06),iron)
		Art.box(self,p+Vector3(0,s*0.50,dir*s*0.52),Vector3(s*0.97,s*0.085,s*0.055),iron,Vector3(0,0,dir*0.76))
	Art.collider(self,p+Vector3.UP*s*0.5,Vector3.ONE*s)

func reliquary(p:Vector3)->void:
	CryptArt.block(self,p+Vector3(0,0.14,0),Vector3(2.7,0.28,1.6),stone)
	CryptArt.block(self,p+Vector3(0,0.53,0),Vector3(2.2,0.50,1.2),dark_mat)
	CryptArt.block(self,p+Vector3(0,0.88,0),Vector3(2.34,0.21,1.34),stone)
	for i in 6:
		Art.box(self,p+Vector3(-0.83+i*0.33,0.52,0.616),Vector3(0.085,0.35,0.035),gold)
	Art.ball(self,p+Vector3(0,1.34,0),Vector3(0.45,0.74,0.45),Art.mat(Color("#80ccc1"),0.3,0.9),4,6)
	Art.collider(self,p+Vector3(0,0.5,0),Vector3(2.5,1,1.4))

func barred_gate(p:Vector3)->void:
	var n:=CryptArt.pivot(self,p)
	gate_nodes.append(n)
	for j in 9:
		var x:=float(j-4)*0.48
		Art.cone(n,Vector3(x,1.25,0),2.5,0.05,0.05,iron,5)
		Art.cone(n,Vector3(x,2.66,0),0.29,0.1,0.0,iron,5)
	for h in [0.3,1.35,2.3]:
		Art.box(n,Vector3(0,h,0),Vector3(4.2,0.09,0.12),iron)
	var c:=Art.collider(n,Vector3(0,1.2,0),Vector3(4.6,2.6,0.38))
	blockers.append(c)

func unlock_gate(index:int)->void:
	if index<0 or index>=gate_nodes.size() or not gate_nodes[index].visible:return
	gate_nodes[index].hide()
	blockers[index].collision_layer=0
	blockers[index].collision_mask=0

func _process(_dt:float)->void:
	var t:=Time.get_ticks_msec()*0.001
	for i in flames.size():
		flames[i].scale=Vector3(0.88+0.13*sin(t*9+i*2),0.9+0.21*sin(t*6.7+i),0.9+0.11*cos(t*8.7+i))
		flames[i].rotation.z=0.09*sin(t*5.4+i)
		torch_lights[i].light_energy=1.85+0.16*sin(t*8.6+i*0.9)
