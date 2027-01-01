class_name FenSanctum
extends Node3D
## Branching, flooded temple. The two side-court seals release its northern gate.
const TILE:=1.5
const ORIGIN:=Vector3(120,0,-60)
const SPAWN:=ORIGIN+Vector3(0,0,12)
const EXIT:=ORIGIN+Vector3(0,0,13)
const BOSS_EXIT:=ORIGIN+Vector3(3,0,-19.5)
const BOUNDS:=Rect2(94,-84,52,42)
const ROOMS:Array[Rect2i]=[Rect2i(-4,3,9,7),Rect2i(-16,0,7,11),Rect2i(10,0,7,11),Rect2i(-7,-15,15,12)]
const HALLS:Array[Rect2i]=[Rect2i(-9,5,5,3),Rect2i(5,5,5,3),Rect2i(-1,-3,3,6)]
var walkable:Dictionary={}
var rng:=RandomNumberGenerator.new()
var stone:ShaderMaterial
var walls:ShaderMaterial
var trim:ShaderMaterial
var bronze:Material
var wet:Material
var floor_ts:Array[Transform3D]=[]
var floor_cols:Array[Color]=[]
var wall_ts:Array[Transform3D]=[]
var wall_cols:Array[Color]=[]
var gate:Node3D
var gate_body:StaticBody3D
var seals:Array[MeshInstance3D]=[]
var lamps:Array[OmniLight3D]=[]

func _ready()->void:
	rng.seed=69583
	stone=CryptArt.stone(Color("#465d59"),.64,1.45)
	walls=CryptArt.stone(Color("#43534f"),.45,1.25)
	trim=CryptArt.stone(Color("#303e3d"),.35,1.15)
	bronze=CharacterArt.forged(Color("#6a8c7b"),.53)
	wet=Art.shader("res://shaders/fen_water.gdshader")
	for rect in ROOMS+HALLS:
		for x in range(rect.position.x,rect.end.x):
			for z in range(rect.position.y,rect.end.y):walkable[Vector2i(x,z)]=true
		var mid:=Vector3((rect.position.x+rect.end.x-1)*TILE*.5,-.18,(rect.position.y+rect.end.y-1)*TILE*.5)
		var dimensions:=Vector3(rect.size.x*TILE,.36,rect.size.y*TILE)
		Art.collider(self,mid,dimensions)
		Art.box(self,mid,dimensions,trim)
	var water:=PlaneMesh.new();water.size=Vector2(66,56)
	Art.mesh(self,water,wet,Vector3(0,-.24,-4))
	for cell:Vector2i in walkable:
		var p:=Vector3(cell.x*TILE,0,cell.y*TILE)
		var brightness:=rng.randf_range(.65,1.08)
		floor_ts.append(Transform3D(Basis.IDENTITY.scaled(Vector3(TILE-.055,.19,TILE-.055)),p+Vector3.UP*-.092))
		floor_cols.append(Color(brightness*.88,brightness,brightness*.95))
		for side:Vector2i in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
			if not walkable.has(cell+side):boundary(cell,side)
	CryptArt.multi_blocks(self,stone,floor_ts,floor_cols,false)
	CryptArt.multi_blocks(self,walls,wall_ts,wall_cols)
	# A sunken circular mosaic in the boss court and broken stone apses.
	for radius:float in [2.8,4.7,7.1]:
		var m:=TorusMesh.new();m.inner_radius=radius-.06;m.outer_radius=radius;m.rings=56;m.ring_segments=5
		Art.mesh(self,m,bronze,Vector3(0,.021,-14.2),Vector3(1,.09,1))
	for i in 12:
		var ang:=i*TAU/12.0
		var p:=Vector3(cos(ang)*6.5,.035,-14.2+sin(ang)*6.5)
		Art.box(self,p,Vector3(.13,.035,.8),bronze,Vector3(0,-ang,0))
	for p:Vector3 in [Vector3(-5,0,5),Vector3(5,0,5),Vector3(-20,0,1.5),Vector3(20,0,1.5),Vector3(-9,0,-8),Vector3(9,0,-8),Vector3(-8,0,-20),Vector3(8,0,-20)]:
		column(p)
	altar(Vector3(-18,0,2.3));altar(Vector3(18,0,2.3))
	# Stairs and an original broken devotional sculpture.
	for j in 3:CryptArt.block(self,Vector3(0,.09+j*.12,-21.1-j*.24),Vector3(3.4-j*.4,.18,1.3),trim)
	CryptArt.block(self,Vector3(0,.67,-21.3),Vector3(1.25,.65,.9),walls)
	Art.ball(self,Vector3(0,1.19,-21.3),Vector3(.76,.92,.7),stone,5,9)
	for side:float in [-1,1]:
		Art.beam(self,Vector3(side*.33,.94,-21.3),Vector3(side*.97,1.4,-21.25),.14,stone,.045,7)
	Art.batch_static(self)
	build_gate()
	for p:Vector3 in [Vector3(-5,0,5),Vector3(5,0,5),Vector3(-20,0,1.5),Vector3(20,0,1.5),Vector3(-9,0,-8),Vector3(9,0,-8),Vector3(-8,0,-20),Vector3(8,0,-20)]:
		wisp(p+Vector3.UP*1.7)

func boundary(cell:Vector2i,side:Vector2i)->void:
	var p:=Vector3(cell.x,0,cell.y)*TILE+Vector3(side.x,0,side.y)*TILE*.5
	var tall:=side.x<0 or side.y<0
	var courses:=5 if tall else 1
	var dim:=Vector3(.43,.46,TILE+.06) if side.x!=0 else Vector3(TILE+.06,.46,.43)
	for j in courses:
		var q:=p+Vector3.UP*(.23+j*.46)
		wall_ts.append(Transform3D(Basis.IDENTITY.scaled(dim),q))
		var val:=rng.randf_range(.69,1.08)
		wall_cols.append(Color(val*.9,val,val*.96))
	Art.collider(self,p+Vector3.UP*.9,Vector3(dim.x,1.8,dim.z))

func column(p:Vector3)->void:
	CryptArt.block(self,p+Vector3.UP*.19,Vector3(.95,.38,.95),trim)
	for j in 5:
		Art.cone(self,p+Vector3.UP*(.48+j*.40),.41,.34,.30,walls,10)
	CryptArt.block(self,p+Vector3.UP*2.48,Vector3(.88,.26,.88),trim)
	Art.collider(self,p+Vector3.UP*1.1,Vector3(.68,2.2,.68))

func altar(p:Vector3)->void:
	CryptArt.block(self,p+Vector3.UP*.12,Vector3(2.6,.24,1.7),trim)
	CryptArt.block(self,p+Vector3.UP*.51,Vector3(1.8,.63,1.02),walls)
	CryptArt.block(self,p+Vector3.UP*.91,Vector3(2.05,.18,1.15),bronze)
	Art.collider(self,p+Vector3.UP*.42,Vector3(2.0,.85,1.2))
	var gem:=Art.ball(self,p+Vector3.UP*1.38,Vector3(.46,.66,.46),Art.mat(Color("#df8857"),.42,1.3),4,7)
	gem.set_meta("unbatched",true)
	seals.append(gem)
	var sigil:=TorusMesh.new();sigil.inner_radius=.74;sigil.outer_radius=.80;sigil.rings=32;sigil.ring_segments=5
	Art.mesh(self,sigil,bronze,p+Vector3.UP*.025,Vector3(1,.10,1))

func wisp(p:Vector3)->void:
	var n:=CryptArt.pivot(self,p)
	Art.ball(n,Vector3.ZERO,Vector3(.25,.44,.25),Art.mat(Color("#9de6da"),.3,1.5),5,8)
	var light:=OmniLight3D.new();light.light_color=Color("#8cddd8");light.light_energy=1.7;light.omni_range=5.7
	n.add_child(light);lamps.append(light)

func build_gate()->void:
	gate=CryptArt.pivot(self,Vector3(0,0,0))
	for x in range(-4,5):
		var p:=Vector3(x*.49,1.22,0)
		Art.cone(gate,p,2.45,.06,.06,bronze,6)
		Art.cone(gate,p+Vector3.UP*1.32,.25,.10,0.,bronze,5)
	for y:float in [.28,1.23,2.3]:Art.box(gate,Vector3(0,y,0),Vector3(4.5,.095,.13),bronze)
	for x:float in [-1,1]:
		Art.ball(gate,Vector3(x*.7,1.35,-.09),Vector3(.24,.32,.19),Art.mat(Color("#dd8052"),.35,1.0),4,7)
	gate_body=Art.collider(gate,Vector3(0,1.2,0),Vector3(4.5,2.4,.35))

func set_seal(i:int)->void:
	if i>=0 and i<seals.size() and is_instance_valid(seals[i]):
		seals[i].material_override=Art.mat(Color("#8bded0"),.35,1.45)

func unlock()->void:
	gate.hide();gate_body.collision_layer=0;gate_body.collision_mask=0

func has_ground(p:Vector3)->bool:
	var q:=p-ORIGIN
	return walkable.has(Vector2i(roundi(q.x/TILE),roundi(q.z/TILE)))

func nearest_ground(p:Vector3)->Vector3:
	if has_ground(p):return Vector3(p.x,0,p.z)
	var best:=SPAWN;var dist:=INF
	for c:Vector2i in walkable:
		var q:=ORIGIN+Vector3(c.x*TILE,0,c.y*TILE)
		var d:=q.distance_squared_to(p)
		if d<dist:dist=d;best=q
	return best

func _process(_dt:float)->void:
	var t:=Time.get_ticks_msec()*.001
	for i in lamps.size():lamps[i].light_energy=1.55+.17*sin(t*4.2+i*1.2)
