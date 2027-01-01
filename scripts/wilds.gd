class_name AshenWilds
extends Node3D

const BOUNDS:=Rect2(-33,65,108,70)
const FEN_ENTRY:=Vector3(64,0,78)
const FEN_RETURN:=Vector3(64,0,82.0)
const FEN_CAMPS:Array[Vector3]=[Vector3(42,0,98),Vector3(60,0,105),Vector3(51,0,84)]
const SPAWN:=Vector3(2,0,120.5)
const ENTRY:=Vector3(-2.1,0,72.0)
const RETURN:=Vector3(-2.1,0,75.4)
const KEEPER:=Vector3(-3.1,0,123.5)
const CAMPS:Array[Vector3]=[Vector3(-18,0,99),Vector3(18,0,96),Vector3(4,0,83)]
var rng:=RandomNumberGenerator.new()
var stone:ShaderMaterial
var slate:ShaderMaterial
var wood:Material
var timber:Material
var plaster:Material
var shingle:Material
var metal:StandardMaterial3D
var warm:StandardMaterial3D
var cloth:StandardMaterial3D
var fire:Node3D
var fire_light:OmniLight3D
var portal:Node3D
var portal_light:OmniLight3D
var portal_gem:MeshInstance3D
var foliage_data:Array[Transform3D]=[]
var foliage_colors:Array[Color]=[]
var trunk_data:Array[Transform3D]=[]
var trunk_colors:Array[Color]=[]
var rock_data:Array[Transform3D]=[]
var rock_colors:Array[Color]=[]
var grass_data:Array[Transform3D]=[]
var grass_colors:Array[Color]=[]
var blocked:Array[Vector3]=[]
var labels:Array[Label3D]=[]

static func road_x(z:float)->float:return 5.0*sin((z-100.0)*.10)

func _ready()->void:
	rng.seed=853131
	stone=CryptArt.stone(Color("#666c64"),.68,1.2)
	slate=CryptArt.stone(Color("#414f4f"),.42,1.35)
	wood=surface(Color("#776048"),.82)
	timber=surface(Color("#45352b"),.9)
	plaster=surface(Color("#b0a393"),.05)
	shingle=surface(Color("#555652"),.42)
	metal=Art.mat(Color("#67645a"),.72)
	warm=Art.mat(Color("#e7a65b"),.88,1.4)
	cloth=Art.mat(Color("#795548"))
	var ground:=PlaneMesh.new();ground.size=BOUNDS.size+Vector2(44,44)
	var mat:=Art.shader("res://shaders/wild_ground.gdshader")
	Art.mesh(self,ground,mat,Vector3(BOUNDS.get_center().x,0,BOUNDS.get_center().y))
	Art.collider(self,Vector3(21,-.22,100),Vector3(BOUNDS.size.x,.44,BOUNDS.size.y))
	# Natural borders conceal solid boundary collision, and the camera never sees
	# an untextured rectangular cutout while following the player.
	for x:float in [-33,75]:
		Art.collider(self,Vector3(x,1.1,100),Vector3(.55,2.2,70))
	for z:float in [65,135]:
		Art.collider(self,Vector3(21,1.1,z),Vector3(108,2.2,.55))
	# Village plaza and four distinct rooflines, all with proper collisions.
	cottage(Vector3(-8.3,0,127.1),Vector2(5.7,4.4),0.0,0)
	cottage(Vector3(7.4,0,128),Vector2(6.4,4.8),-.18,1)
	cottage(Vector3(-9.2,0,115.3),Vector2(4.8,3.8),.13,2)
	cottage(Vector3(10.8,0,116.3),Vector2(5.0,4.1),.28,0)
	for i in 8:
		var p:=Vector3(-5.2+float(i)*1.5,0,131.9)
		fence(p,1.46)
	well(Vector3(5.2,0,121.8))
	market(Vector3(-5.9,0,121.2))
	fire_pit(Vector3(-.6,0,125.2))
	waypost(Vector3(3.4,0,114.2))
	waypost(Vector3(0,0,95.6))
	# Small built-world details: uneven stone paving, supplies and warm lamps.
	village_detail()
	lantern(Vector3(-3.4,0,115.9));lantern(Vector3(6.5,0,124.3))
	lantern(Vector3(-5.4,0,128.8));lantern(Vector3(3,0,72.0))
	lantern(Vector3(-14.6,0,102.1))
	# Three open field sites, with low ruins that do not obscure combat.
	ruin(CAMPS[0],false)
	ruin(CAMPS[1],true)
	graveyard(CAMPS[2])
	entrance(ENTRY)
	# Broken walls, boulders and trees mostly outside the road corridor.
	scatter()
	build_fen()
	scatter_border()
	build_nature()
	# Batch scenery only, not animated lights/fire or the foliage MultiMeshes.
	Art.batch_static(self)
	for l:Label3D in labels:l.visible=true

func surface(col:Color,grain:float)->ShaderMaterial:
	var m:=Art.shader("res://shaders/wild_surface.gdshader")
	m.set_shader_parameter("pigment",col);m.set_shader_parameter("grain",grain)
	return m

func village_detail()->void:
	var cobble:=CryptArt.stone(Color("#60665c"),.47,1.5)
	for i in 104:
		var p:=Vector3(rng.randf_range(-6.2,7.2),0,rng.randf_range(117.0,129.7))
		if not free_at(p,.22):continue
		var sc:=rng.randf_range(.23,.57)
		CryptArt.block(self,p+Vector3.UP*.025,Vector3(sc,.06,sc*rng.randf_range(.6,1.5)),cobble,Vector3(0,rng.randf()*TAU,0))
	for p:Vector3 in [Vector3(-6.1,0,125.3),Vector3(5.9,0,125.4),Vector3(8.4,0,119.4),Vector3(-6.8,0,116.1)]:
		for j in 2:
			var n:=CryptArt.pivot(self,p+Vector3(j*.55,0,-j*.37));n.rotation.y=rng.randf()*TAU
			Art.cone(n,Vector3(0,.32,0),.64,.28,.30,wood,12)
			Art.cone(n,Vector3(0,.34,0),.37,.32,.32,wood,12)
			for y:float in [.14,.51]:Art.cone(n,Vector3(0,y,0),.054,.325,.325,metal,12)
			Art.cone(n,Vector3(0,.65,0),.06,.285,.285,timber,12)
			reserve(n.position,.34)
	for p:Vector3 in [Vector3(-4.65,0,125.9),Vector3(3.6,0,127.4),Vector3(-5.1,0,118.1)]:
		var n:=CryptArt.pivot(self,p)
		for i in 2:
			Art.box(n,Vector3(i*.65,.27,0),Vector3(.6,.54,.61),wood)
			for x:float in [-.23,.23]:Art.box(n,Vector3(i*.65+x,.27,.319),Vector3(.06,.54,.05),timber)
			Art.box(n,Vector3(i*.65,.27,.33),Vector3(.64,.07,.06),timber,Vector3(0,0,.62))
		reserve(p,.6)

func lantern(p:Vector3)->void:
	var n:=CryptArt.pivot(self,p)
	CryptArt.block(n,Vector3(0,.12,0),Vector3(.45,.24,.42),stone)
	Art.box(n,Vector3(0,1.16,0),Vector3(.14,2.15,.14),timber)
	Art.beam(n,Vector3(0,2.15,0),Vector3(.45,2.15,0),.055,timber,.055,5)
	Art.beam(n,Vector3(.45,2.15,0),Vector3(.45,1.89,0),.035,metal,.035,6)
	CryptArt.block(n,Vector3(.45,1.71,0),Vector3(.34,.38,.32),warm)
	for x:float in [-.17,.17]:
		for z:float in [-.16,.16]:Art.box(n,Vector3(.45+x,1.71,z),Vector3(.037,.41,.037),metal)
	CryptArt.block(n,Vector3(.45,1.48,0),Vector3(.41,.09,.39),metal)
	CryptArt.block(n,Vector3(.45,1.95,0),Vector3(.44,.12,.42),metal)
	var l:=OmniLight3D.new();l.position=Vector3(.45,1.7,0);l.light_color=Color("#ffb55e");l.light_energy=1.5;l.omni_range=4.2
	n.add_child(l);reserve(p,.26)

func scatter_border()->void:
	# Dress the scenery beyond the collision boundary so the fixed camera sees
	# forest and dark ridgelines rather than the edge of a ground plane.
	for i in 100:
		var side:=i%4
		var p:=Vector3.ZERO
		match side:
			0:p=Vector3(rng.randf_range(-42,84),0,rng.randf_range(58,63.5))
			1:p=Vector3(rng.randf_range(-42,84),0,rng.randf_range(136.5,144))
			2:p=Vector3(rng.randf_range(-43,-34),0,rng.randf_range(61,140))
			3:p=Vector3(rng.randf_range(76,84),0,rng.randf_range(61,140))
		var h:=rng.randf_range(3.2,6.2);var w:=h*rng.randf_range(.32,.41)
		if i%3==0:
			rock_data.append(Transform3D(Basis.from_euler(Vector3(0,rng.randf()*TAU,0)).scaled(Vector3(w*1.8,h*.65,w*1.5)),p+Vector3.UP*h*.26))
			rock_colors.append(Color(.59,.69,.64))
		else:
			foliage_data.append(Transform3D(Basis.from_euler(Vector3(0,rng.randf()*TAU,0)).scaled(Vector3(w,h,w)),p))
			foliage_colors.append(Color(.76,.84,.72))
			trunk_data.append(Transform3D(Basis.IDENTITY.scaled(Vector3(h*.11,h,h*.11)),p))
			trunk_colors.append(Color(.7,.72,.69))

func has_ground(p:Vector3)->bool:return BOUNDS.has_point(Vector2(p.x,p.z))

func nearest_ground(p:Vector3)->Vector3:
	return Vector3(clampf(p.x,BOUNDS.position.x+.6,BOUNDS.end.x-.6),0,clampf(p.z,BOUNDS.position.y+.6,BOUNDS.end.y-.6))

func location_name(p:Vector3)->String:
	if p.x>34:
		if p.distance_to(FEN_ENTRY)<9:return "DROWNED SANCTUM APPROACH"
		if p.distance_to(FEN_CAMPS[0])<8:return "SUNKEN CAUSEWAY"
		if p.distance_to(FEN_CAMPS[1])<9:return "WEEPING STONES"
		if p.distance_to(FEN_CAMPS[2])<8:return "ROTWOOD MARSH"
		return "BLACKFEN REACH"
	if p.z>112:return "EMBERHOLLOW"
	if p.distance_to(CAMPS[0])<10:return "THE BROKEN WATCH"
	if p.distance_to(CAMPS[1])<10:return "OLD OATH SHRINE"
	if p.distance_to(CAMPS[2])<8:return "MOURNING GROVE"
	if p.z<78:return "ASHEN CRYPT APPROACH"
	return "CINDERWOOD"

func reserve(p:Vector3,r:float)->void:blocked.append(Vector3(p.x,r,p.z))

func free_at(p:Vector3,margin:float=0.0)->bool:
	for b in blocked:
		if Vector2(p.x-b.x,p.z-b.z).length()<b.y+margin:return false
	return true

func label_at(p:Vector3,txt:String,col:Color=Color("#e3c78d"))->void:
	var l:=Label3D.new();l.text=txt;l.font_size=48;l.pixel_size=.0055
	l.billboard=BaseMaterial3D.BILLBOARD_ENABLED;l.modulate=col;l.outline_size=9
	l.position=p;l.no_depth_test=false
	add_child(l);labels.append(l)

func roof_mesh(parent:Node3D,w:float,d:float,base:float,h:float,mat:Material)->void:
	var vertices:=PackedVector3Array()
	var a:=Vector3(-w/2,base,-d/2);var b:=Vector3(w/2,base,-d/2)
	var c:=Vector3(-w/2,base,d/2);var e:=Vector3(w/2,base,d/2)
	var ridge_a:=Vector3(0,base+h,-d/2);var ridge_b:=Vector3(0,base+h,d/2)
	for v:Vector3 in [a,ridge_b,c,a,ridge_a,ridge_b,b,ridge_b,ridge_a,b,e,ridge_b,a,b,ridge_a,c,ridge_b,e]:
		vertices.append(v)
	Art.mesh(parent,Art.mesh_from_triangles(vertices),mat)

func cottage(p:Vector3,sz:Vector2,rot:float,variant:int)->void:
	var n:=CryptArt.pivot(self,p);n.rotation.y=rot
	var w:=sz.x;var d:=sz.y
	var base:=2.15 if variant==2 else 2.6
	reserve(p,maxf(w,d)*.63)
	CryptArt.block(n,Vector3(0,.24,0),Vector3(w+.36,.48,d+.36),stone)
	Art.box(n,Vector3(0,base*.5+.23,0),Vector3(w,base,d),plaster if variant!=1 else wood)
	# Stone skirting, dark oak uprights and diagonal braces, raised planks.
	for side:float in [-1,1]:
		for x:float in [-w*.46,w*.46]:
			Art.box(n,Vector3(x,base*.5+.22,side*(d*.5+.025)),Vector3(.18,base,.15),timber)
		for z:float in [-d*.45,d*.45]:
			Art.box(n,Vector3(side*(w*.5+.025),base*.5+.22,z),Vector3(.15,base,.18),timber)
		for y:float in [.5,base+.16]:
			Art.box(n,Vector3(0,y,side*(d*.5+.04)),Vector3(w+.13,.16,.16),timber)
			Art.box(n,Vector3(side*(w*.5+.04),y,0),Vector3(.16,.16,d+.12),timber)
		var face:=side*(d*.5+.072)
		for x:float in [-w*.26,w*.26]:
			# Windows glow from within, not floating light blocks.
			CryptArt.block(n,Vector3(x,1.56,face),Vector3(.88,.91,.15),timber)
			Art.box(n,Vector3(x,1.56,face+side*.082),Vector3(.63,.65,.025),warm)
			Art.box(n,Vector3(x,1.56,face+side*.10),Vector3(.055,.68,.035),timber)
			Art.box(n,Vector3(x,1.56,face+side*.10),Vector3(.68,.055,.035),timber)
			Art.box(n,Vector3(x,1.08,face),Vector3(1.0,.13,.32),wood)
	for side:float in [-1,1]:
		var xx:=side*(w*.5+.06)
		for z:float in [-d*.27,d*.27]:
			Art.box(n,Vector3(xx,1.48,z),Vector3(.15,.79,.82),timber)
			Art.box(n,Vector3(xx+side*.08,1.48,z),Vector3(.032,.54,.58),warm)
			Art.box(n,Vector3(xx+side*.10,1.48,z),Vector3(.05,.55,.055),timber)
			Art.box(n,Vector3(xx+side*.10,1.48,z),Vector3(.05,.055,.60),timber)
			Art.box(n,Vector3(xx,1.04,z),Vector3(.32,.13,.93),wood)
		Art.beam(n,Vector3(xx,.55,-d*.45),Vector3(xx,base+.13,d*.45),.085,timber,.085,4)
		Art.box(n,Vector3(xx,base*.5,0),Vector3(.14,base,.16),timber)
	# Actual roof planes plus shingle bands and ridge beam.
	var rw:=w+.66;var rd:=d+.74;var roof_h:=1.38 if variant!=2 else 1.05
	roof_mesh(n,rw,rd,base+.22,roof_h,shingle)
	var slope:=atan2(roof_h,rw*.5)
	var slen:=sqrt(pow(rw*.5,2)+roof_h*roof_h)
	for sign_value:float in [-1,1]:
		for row in 7:
			var f:float=(float(row)+.5)/7.0
			var x:=sign_value*rw*.5*f
			var y:=base+.23+roof_h*(1-f)
			var rot_z:float=-sign_value*slope
			for col in 9:
				var zz:float=-rd*.5+(float(col)+.5)*rd/9.
				zz+=.06*sin(float(row)*PI*.5)
				CryptArt.block(n,Vector3(x,y+.062,zz),Vector3(slen/7+.033,.062,rd/9.-.012),shingle,Vector3(0,0,rot_z))
		for z:float in [-rd*.5,rd*.5]:
			Art.beam(n,Vector3(0,base+.24+roof_h,z),Vector3(sign_value*rw*.5,base+.24,z),.105,timber,.08,4)
	Art.beam(n,Vector3(0,base+.29+roof_h,-rd*.51),Vector3(0,base+.29+roof_h,rd*.51),.11,timber,.11,5)
	# Front door, steps and chimney.
	var z:=d*.5+.11
	CryptArt.block(n,Vector3(0,1.03,z),Vector3(.87,1.74,.19),timber)
	for j in 5:Art.box(n,Vector3((j-2)*.145,1.04,z+.106),Vector3(.135,1.50,.035),wood)
	Art.box(n,Vector3(.27,1.03,z+.14),Vector3(.07,.12,.05),metal)
	CryptArt.block(n,Vector3(0,.12,z+.25),Vector3(1.28,.24,.61),stone)
	CryptArt.block(n,Vector3(-w*.26,base+1.3,-d*.2),Vector3(.62,1.30,.58),stone)
	CryptArt.block(n,Vector3(-w*.26,base+1.98,-d*.2),Vector3(.77,.18,.72),slate)
	Art.collider(n,Vector3(0,base*.5,0),Vector3(w,base+.4,d))
	for k in 2:
		var sack_p:=Vector3(w*.5+.43,0,-d*.25+k*.7)
		Art.ball(n,sack_p+Vector3.UP*.27,Vector3(.63,.50,.53),wood,5,8)

func fence(p:Vector3,length:float)->void:
	var n:=CryptArt.pivot(self,p)
	for x:float in [-length*.5,length*.5]:
		Art.box(n,Vector3(x,.53,0),Vector3(.18,1.06,.18),timber)
		Art.cone(n,Vector3(x,1.13,0),.19,.135,0.,wood,4)
	for h:float in [.32,.75]:Art.box(n,Vector3(0,h,0),Vector3(length,.13,.11),wood)
	Art.collider(n,Vector3(0,.48,0),Vector3(length,1.,.16))

func well(p:Vector3)->void:
	reserve(p,1.15)
	var n:=CryptArt.pivot(self,p)
	for j in 12:
		var a:=TAU*j/12.0
		for i in 2:
			CryptArt.block(n,Vector3(sin(a)*.74,.18+i*.33,cos(a)*.74),Vector3(.41,.31,.32),stone,Vector3(0,a,0))
		CryptArt.block(n,Vector3(sin(a)*.74,.76,cos(a)*.74),Vector3(.45,.17,.40),slate,Vector3(0,a,0))
	Art.cone(n,Vector3(0,.30,0),.05,.60,.60,Art.mat(Color("#273b3b")),18)
	for x:float in [-.82,.82]:Art.box(n,Vector3(x,1.33,0),Vector3(.14,2.3,.14),wood)
	Art.beam(n,Vector3(-.95,2.08,0),Vector3(.95,2.08,0),.08,timber,.08,6)
	roof_mesh(n,2.2,1.7,2.15,.69,shingle)
	Art.collider(n,Vector3(0,.45,0),Vector3(1.7,.9,1.7))

func market(p:Vector3)->void:
	reserve(p,1.6)
	var n:=CryptArt.pivot(self,p)
	for x:float in [-1.14,1.14]:
		for z:float in [-.83,.83]:Art.box(n,Vector3(x,1.05,z),Vector3(.13,2.1,.13),timber)
	Art.box(n,Vector3(0,.75,0),Vector3(2.45,.16,1.55),wood)
	var canopy:=Art.box(n,Vector3(0,2.05,0),Vector3(2.75,.075,2.05),cloth,Vector3(.13,0,.04))
	for j in 5:
		Art.box(n,Vector3((j-2)*.52,1.91,.99),Vector3(.49,.29,.06),cloth)
	for j in 4:
		Art.cone(n,Vector3(-.80+j*.5,1.00,.12),.35,.13,.095,warm if j==3 else stone,9)
		Art.ball(n,Vector3(-.8+j*.5,1.20,.12),Vector3(.16,.12,.16),wood,4,7)
	Art.collider(n,Vector3(0,.45,0),Vector3(2.5,.9,1.6))

func fire_pit(p:Vector3)->void:
	reserve(p,.95)
	var n:=CryptArt.pivot(self,p)
	for j in 10:
		var a:=TAU*j/10.
		CryptArt.block(n,Vector3(cos(a)*.67,.13,sin(a)*.67),Vector3(.4,.28,.39),stone,Vector3(0,a,0))
	for j in 3:
		var a:=TAU*j/3.
		Art.beam(n,Vector3(cos(a)*.45,.13,sin(a)*.45),Vector3(-cos(a)*.45,.30,-sin(a)*.45),.10,timber,.08,7)
	fire=CryptArt.pivot(n,Vector3(0,.28,0))
	for j in 3:
		var q:=QuadMesh.new();q.size=Vector2(.87,.98)
		var fm:=Art.shader("res://shaders/wild_flame.gdshader");fm.set_shader_parameter("phase",float(j)*2.2)
		var flame_mesh:=Art.mesh(fire,q,fm,Vector3(0,.42,0),Vector3.ONE,Vector3(0,float(j)*PI/3.,0))
		flame_mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var glow:=PlaneMesh.new();glow.size=Vector2(3.6,3.6)
	var halo:=Art.shader("res://shaders/halo.gdshader");halo.set_shader_parameter("glow_color",Color(1.,.48,.16,.18))
	Art.mesh(self,glow,halo,p+Vector3.UP*.028).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fire_light=OmniLight3D.new();fire_light.position=Vector3(0,.94,0);fire_light.omni_range=6.5;fire_light.light_color=Color("#ffaf66");fire_light.light_energy=1.8
	n.add_child(fire_light)
	Art.collider(n,Vector3(0,.25,0),Vector3(1.35,.5,1.35))

func waypost(p:Vector3)->void:
	var n:=CryptArt.pivot(self,p)
	Art.box(n,Vector3(0,1.0,0),Vector3(.16,2.,.17),timber)
	for i in 2:
		Art.box(n,Vector3(.26-i*.52,1.75-i*.35,0),Vector3(.91,.22,.10),wood,Vector3(0,.18,i*.10))
		Art.cone(n,Vector3(.73-i*1.46,1.75-i*.35,0),.24,.15,.0,wood,4).rotation.z=-PI/2 if i==0 else PI/2

func ruin(p:Vector3,shrine:bool)->void:
	reserve(p,5.4)
	var n:=CryptArt.pivot(self,p)
	for x in range(-3,4):
		for z in range(-2,3):
			if rng.randf()>.12:CryptArt.block(n,Vector3(x*1.04,.038,z*1.04),Vector3(1.01,.085,1.01),slate)
	for side:float in [-1,1]:
		for j in 5:
			var high:=rng.randi_range(1,3)
			for k in high:
				CryptArt.block(n,Vector3(side*3.6,.22+k*.42,-2.0+j*.83),Vector3(.62,.41,.80),stone,Vector3(0,rng.randf_range(-.04,.04),0))
			Art.collider(n,Vector3(side*3.6,.40,-2+j*.83),Vector3(.63,.8,.8))
		for j in 4:
			var y:=.23+j*.44
			CryptArt.block(n,Vector3(side*2.3,y,-2.75),Vector3(.67,.43,.67),stone)
		Art.collider(n,Vector3(side*2.3,.8,-2.75),Vector3(.68,1.6,.68))
	if shrine:
		CryptArt.block(n,Vector3(0,.19,-1.6),Vector3(1.78,.36,1.52),stone)
		CryptArt.block(n,Vector3(0,.65,-1.6),Vector3(1.21,.56,1.08),slate)
		Art.ball(n,Vector3(0,1.13,-1.6),Vector3(.31,.56,.31),Art.mat(Color("#94bcca"),.44,.6),5,8)
		Art.collider(n,Vector3(0,.5,-1.6),Vector3(1.6,1.,1.4))
	else:
		Art.beam(n,Vector3(-.9,.05,-1.7),Vector3(.8,.49,-2.3),.18,timber,.11,7)
		for i in 4:CryptArt.block(n,Vector3(-1.9+i*.55,.16,-2.45),Vector3(.45,.32,.49),stone,Vector3(0,rng.randf()*TAU,.17))

func graveyard(p:Vector3)->void:
	reserve(p,4.2)
	for i in 9:
		var x:=p.x+float(i%3-1)*2.1
		var z:=p.z+float(floori(i/3.0)-1)*1.65
		if i==4:continue
		var r:=rng.randf_range(-.16,.16)
		CryptArt.block(self,Vector3(x,.11,z),Vector3(.82,.22,.63),stone)
		CryptArt.block(self,Vector3(x,.58,z),Vector3(.55,.94,.22),slate,Vector3(r,0,r*.5))
		CryptArt.block(self,Vector3(x,1.06,z),Vector3(.60,.18,.23),stone,Vector3(0,0,r))
		Art.collider(self,Vector3(x,.43,z),Vector3(.60,.87,.30))
		Art.box(self,Vector3(x,.70,z+.125),Vector3(.07,.46,.028),metal)
		Art.box(self,Vector3(x,.81,z+.125),Vector3(.32,.07,.028),metal)

func entrance(p:Vector3)->void:
	reserve(p,4.1)
	var n:=CryptArt.pivot(self,p)
	# Monumental crypt gate, facing the village road. The trigger is in front;
	# the approach remains open even before any field fights.
	for side:float in [-1,1]:
		for j in 5:
			CryptArt.block(n,Vector3(side*1.65,.25+j*.50,-.95),Vector3(.74,.49,1.02),stone)
		CryptArt.block(n,Vector3(side*1.65,.15,-.95),Vector3(1.0,.30,1.26),slate)
		for j in 3:
			CryptArt.block(n,Vector3(side*(2.3+j*.69),.33,-.95),Vector3(.68,.65,1.10),stone)
		Art.collider(n,Vector3(side*1.65,1.25,-.95),Vector3(.86,2.5,1.1))
	for j in 13:
		var a:=PI*(j+.5)/13.
		var q:=Vector3(cos(a)*1.65,2.5+sin(a)*1.65,-.95)
		CryptArt.block(n,q,Vector3(.49,.64,1.01),stone,Vector3(0,0,a-PI/2.0))
	CryptArt.block(n,Vector3(0,4.36,-.95),Vector3(.7,.56,1.18),slate)
	for j in 5:
		CryptArt.block(n,Vector3(0,.018,-.5+j*.43),Vector3(2.9,.07,.41),stone)
	# Dark doorway behind shimmering sigil.
	Art.box(n,Vector3(0,1.2,-1.29),Vector3(2.53,2.4,.13),Art.mat(Color("#111e24")))
	portal=CryptArt.pivot(n,Vector3(0,1.40,-.72))
	portal_gem=Art.ball(portal,Vector3.ZERO,Vector3(.33,.63,.31),Art.mat(Color("#8fddcf"),.25,1.7),4,8)
	var ring:=TorusMesh.new();ring.inner_radius=.65;ring.outer_radius=.69
	Art.mesh(portal,ring,Art.mat(Color("#6fc8bb"),.45,.9),Vector3.ZERO,Vector3.ONE,Vector3(PI/2.0,0,0))
	portal_light=OmniLight3D.new();portal_light.position=Vector3(0,1.5,.2);portal_light.light_color=Color("#8bdbcd");portal_light.light_energy=1.45;portal_light.omni_range=4.6;n.add_child(portal_light)
	label_at(p+Vector3(0,4.65,-.6),"ASHEN CRYPT")
	Art.collider(n,Vector3(0,1.1,-1.3),Vector3(2.55,2.2,.35))

func scatter()->void:
	for i in 370:
		var p:=Vector3(rng.randf_range(-34,34),0,rng.randf_range(64,136))
		var border:=absf(p.x)>28 or p.z<68 or p.z>132
		if absf(p.x-road_x(p.z))<3.8 or (absf(p.z-99.0)<4.2 and absf(p.x)<34) or (p.z>111 and absf(p.x)<15) or not free_at(p,1.0):continue
		if not border and rng.randf()<.30:continue
		if i%5==0:
			var sc:=rng.randf_range(.58,1.46)
			if border:sc*=1.5
			rock_data.append(Transform3D(Basis.from_euler(Vector3(rng.randf_range(-.3,.3),rng.randf()*TAU,0)).scaled(Vector3(sc*1.35,sc*.68,sc*.99)),p+Vector3.UP*sc*.32))
			rock_colors.append(Color(rng.randf_range(.67,1.0),rng.randf_range(.70,1.0),.86))
			if sc>.8:
				Art.collider(self,p+Vector3.UP*.36,Vector3(sc*1.45,.75,sc*1.14));reserve(p,sc*.65)
		else:
			var h:=rng.randf_range(2.5,4.9)
			var w:=h*rng.randf_range(.29,.39)
			var b:=Basis.from_euler(Vector3(0,rng.randf()*TAU,0)).scaled(Vector3(w,h,w))
			foliage_data.append(Transform3D(b,p))
			var shade:=rng.randf_range(.67,1.18)
			foliage_colors.append(Color(shade,shade,shade*.86))
			trunk_data.append(Transform3D(Basis.IDENTITY.scaled(Vector3(h*.11,h,h*.11)),p))
			trunk_colors.append(Color(shade,shade*.91,shade*.83))
			Art.collider(self,p+Vector3.UP*.48,Vector3(.33,.96,.33))
			reserve(p,w*.42)
	for i in 3300:
		var p:=Vector3(rng.randf_range(-32,32),.008,rng.randf_range(66,134))
		if absf(p.x-road_x(p.z))<2.25 or (absf(p.z-99.0)<2.4 and absf(p.x)<23) or (p.z>112 and absf(p.x)<12) or not free_at(p):continue
		var scale_value:=rng.randf_range(.31,.83)
		grass_data.append(Transform3D(Basis.from_euler(Vector3(0,rng.randf()*TAU,0)).scaled(Vector3.ONE*scale_value),p))
		var shade:=rng.randf_range(.66,1.04)
		grass_colors.append(Color(shade,shade,rng.randf_range(.64,1.07)))
	for i in 310:
		var pp:=Vector3(rng.randf_range(-31,31),0,rng.randf_range(66,134))
		if not free_at(pp,.15) or absf(pp.x-road_x(pp.z))<1.4:continue
		var sc:=rng.randf_range(.16,.39)
		rock_data.append(Transform3D(Basis.from_euler(Vector3(.18,rng.randf()*TAU,.1)).scaled(Vector3(sc,sc*.55,sc*.88)),pp+Vector3.UP*sc*.24))
		rock_colors.append(Color(.57,.65,.55))
	# Irregular landmark rocks and deadwood near roads.
	for p:Vector3 in [Vector3(-7,0,109),Vector3(9,0,104),Vector3(-8,0,87),Vector3(7,0,76),Vector3(-12,0,80)]:
		if free_at(p,1.):
			dead_tree(p)

func dead_tree(p:Vector3)->void:
	Art.beam(self,p,p+Vector3(.28,2.7,.08),.18,timber,.055,8)
	for i in 4:
		var side:float=-1.0 if i%2==0 else 1.0
		var a:=p+Vector3(.18,1.15+i*.35,.035)
		var b:=a+Vector3(side*(.65-i*.07),.42,.18)
		Art.beam(self,a,b,.083,wood,.023,6)
		Art.beam(self,b,b+Vector3(side*.21,.44,-.19),.024,timber,.001,5)
	Art.collider(self,p+Vector3.UP*.5,Vector3(.38,1.,.38))

func pine_mesh()->ArrayMesh:
	var verts:=PackedVector3Array()
	# Needle crowns made from overlapping jagged skirts, not plain cones.
	for layer in 4:
		var center:float=.29+layer*.155
		var radius:float=.79-layer*.15
		var points:Array[Vector3]=[]
		var sides:=12
		for j in sides:
			var a:=TAU*j/float(sides)
			var rr:=radius*(1.0+.11*sin(j*7.3+layer*4.9))
			points.append(Vector3(cos(a)*rr,center+.033*sin(j*4.0+layer),sin(a)*rr))
		for j in sides:
			var a:=points[j];var b:=points[(j+1)%sides]
			var mid:=Vector3((a.x+b.x)*.47,center+.09,(a.z+b.z)*.47)
			var top:=Vector3(.035*layer,center+.29,0)
			for q:Vector3 in [a,b,mid,a,mid,top,mid,b,top,b,a,Vector3(0,center+.045,0)]:verts.append(q)
	return Art.mesh_from_triangles(verts)

func grass_mesh()->ArrayMesh:
	var verts:=PackedVector3Array()
	for j in 7:
		var ang:=j*2.399;var base:=Vector3(cos(ang)*.16,0,sin(ang)*.16)
		var h:=.48+.18*sin(j*3.0);var tip:=base+Vector3(cos(ang)*.25,h,sin(ang)*.25)
		var w:=Vector3(-sin(ang),0,cos(ang))*.054
		for q:Vector3 in [base-w,base+w,tip]:verts.append(q)
	return Art.mesh_from_triangles(verts)

func build_nature()->void:
	var leaves:=Art.shader("res://shaders/wild_foliage.gdshader");leaves.set_shader_parameter("tint",Color("#3b5141"));leaves.set_shader_parameter("sway",.025)
	Art.multimesh_cells(self,pine_mesh(),leaves,foliage_data,foliage_colors,true)
	var trunk:=CylinderMesh.new();trunk.height=1.;trunk.bottom_radius=.65;trunk.top_radius=.13;trunk.radial_segments=8;trunk.rings=1
	# mesh centred around 0, so use transform offsets for tree roots.
	for i in trunk_data.size():
		var t:=trunk_data[i];t.origin.y=t.basis.y.length()*.32
		t.basis.y*=.64;trunk_data[i]=t
	var bark:=Art.mat(Color("#625243"));bark.vertex_color_use_as_albedo=true
	Art.multimesh_cells(self,trunk,bark,trunk_data,trunk_colors,true)
	var rock_mat:=Art.mat(Color("#5d665e"));rock_mat.vertex_color_use_as_albedo=true
	Art.multimesh_cells(self,Art.rock_mesh(rng,5,9),rock_mat,rock_data,rock_colors,true)
	var grass_mat:=Art.shader("res://shaders/wild_foliage.gdshader")
	grass_mat.set_shader_parameter("tint",Color("#657757"));grass_mat.set_shader_parameter("sway",.16);grass_mat.set_shader_parameter("grass",1.)
	Art.multimesh_cells(self,grass_mesh(),grass_mat,grass_data,grass_colors,false)

func _process(_dt:float)->void:
	var t:=Time.get_ticks_msec()*.001
	if is_instance_valid(fire):
		fire.scale=Vector3(.9+.13*sin(t*7.3),1.+.16*sin(t*9.2),1.+.09*cos(t*8.0))
		fire_light.light_energy=1.75+.20*sin(t*7.2)
	if is_instance_valid(portal):
		portal_gem.rotation.y=t*.70
		portal_gem.position.y=.055*sin(t*2.)
		portal_light.light_energy=1.38+.16*sin(t*2.3)


func build_fen()->void:
	# Keep the east road, the three encounter clearings and the entrance unobstructed.
	for p:Vector3 in FEN_CAMPS:reserve(p,5.6)
	reserve(FEN_ENTRY,5.0)
	var reed_mat:=Art.shader("res://shaders/wild_foliage.gdshader")
	reed_mat.set_shader_parameter("tint",Color("#84936b"));reed_mat.set_shader_parameter("sway",.20);reed_mat.set_shader_parameter("grass",1.0)
	var reeds:Array[Transform3D]=[];var reed_cols:Array[Color]=[]
	var water:=Art.shader("res://shaders/fen_water.gdshader")
	# Dark, irregular pools are shallow visual water, not gaps in the nav floor.
	for data:Array in [[Vector3(44,0,116),Vector2(7,8)],[Vector3(65,0,120),Vector2(8,7)],[Vector3(42,0,77),Vector2(5,7)],[Vector3(71,0,93),Vector2(4,6)]]:
		var p:Vector3=data[0];var extent:Vector2=data[1]
		var vertices:=PackedVector3Array()
		for j in 28:
			var a:=float(j)*TAU/28.;var b:=float(j+1)*TAU/28.
			vertices.append(Vector3.ZERO)
			vertices.append(Vector3(cos(b)*extent.x*(.85+.12*sin(b*4.)),0,sin(b)*extent.y*(.85+.12*sin(b*4.))))
			vertices.append(Vector3(cos(a)*extent.x*(.85+.12*sin(a*4.)),0,sin(a)*extent.y*(.85+.12*sin(a*4.))))
		var n:=Art.mesh(self,Art.mesh_from_triangles(vertices),water,p+Vector3.UP*.014)
		n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for j in 65:
			var a:=rng.randf()*TAU;var f:=rng.randf_range(.76,1.06)
			var q:=p+Vector3(cos(a)*extent.x*f,.01,sin(a)*extent.y*f)
			reeds.append(Transform3D(Basis.from_euler(Vector3(0,a,0)).scaled(Vector3(.7,rng.randf_range(.67,1.5),.7)),q))
			reed_cols.append(Color(.78,.92,.68))
	# Sunken causeway: staggered blocks, low broken walls and lanterns.
	for i in 15:
		var x:=32.5+i*1.22
		CryptArt.block(self,Vector3(x,.015,99+sin(x*.15)*2.5),Vector3(1.18,.08,3.4),stone,Vector3(0,rng.randf_range(-.08,.08),0))
	for side:float in [-1,1]:
		for i in 5:
			var x:=38.0+i*1.35
			var z:=99+sin(x*.15)*2.5+side*2.3
			CryptArt.block(self,Vector3(x,.22,z),Vector3(1.25,.44, .58),slate)
	lantern(Vector3(33.8,0,101.6));lantern(Vector3(52,0,96.7));lantern(Vector3(60,0,81.0))
	# Standing stones with copper-green runes.
	for j in 7:
		var a:=TAU*j/7.0
		var p:=FEN_CAMPS[1]+Vector3(cos(a)*4.45,0,sin(a)*4.45)
		var h:=rng.randf_range(1.45,2.8)
		var n:=CryptArt.pivot(self,p);n.rotation.y=-a
		CryptArt.block(n,Vector3(0,h*.5,0),Vector3(.75,h,.62),slate,Vector3(.08,0,rng.randf_range(-.17,.17)))
		Art.box(n,Vector3(0,h*.61,-.34),Vector3(.065,.51,.04),Art.mat(Color("#a3c4ae"),.62,.45),Vector3(0,0,.2))
		Art.collider(n,Vector3(0,.75,0),Vector3(.7,1.5,.64))
	# A flooded shrine portal distinct from the stone arch of the crypt.
	var gate:=CryptArt.pivot(self,FEN_ENTRY)
	for side:float in [-1,1]:
		for j in 6:CryptArt.block(gate,Vector3(side*(1.75-j*.075),.26+j*.50,-1.0),Vector3(.73,.49,.89),slate,Vector3(0,0,side*.11))
		Art.collider(gate,Vector3(side*1.55,1.2,-1.),Vector3(.85,2.4,1.1))
		for j in 3:CryptArt.block(gate,Vector3(side*(2.4+j*.66),.3,-1.0),Vector3(.62,.6,.9),stone)
	for j in 6:
		CryptArt.block(gate,Vector3(-1.4+j*.56,3.21+sin(float(j)*PI/5)*.35,-1.0),Vector3(.63,.52,.92),slate)
	Art.box(gate,Vector3(0,1.35,-1.3),Vector3(2.65,2.7,.18),Art.mat(Color("#0d2529")))
	Art.collider(gate,Vector3(0,1.15,-1.3),Vector3(2.7,2.3,.28))
	var ring:=TorusMesh.new();ring.inner_radius=.78;ring.outer_radius=.84;ring.rings=40;ring.ring_segments=6
	Art.mesh(gate,ring,Art.mat(Color("#96d6ba"),.37,1.4),Vector3(0,1.46,-.95),Vector3.ONE,Vector3(PI*.5,0,0))
	Art.ball(gate,Vector3(0,1.46,-.87),Vector3(.43,.85,.38),Art.mat(Color("#b1e4c6"),.35,1.6),4,7)
	for j in 3:CryptArt.block(gate,Vector3(0,.02,.12+j*.50),Vector3(3.3,.08,.48),stone)
	label_at(FEN_ENTRY+Vector3(0,3.9,-.75),"DROWNED SANCTUM")
	for j in 210:
		var p:=Vector3(rng.randf_range(34,74),0,rng.randf_range(66,134))
		if absf(p.z-(99+sin(p.x*.15)*2.5))<3.2 or (p.x>59 and p.x<68 and p.z<101) or not free_at(p,.8):continue
		if j%4==0:
			var h:=rng.randf_range(2.1,4.4)
			# Twisted, leafless marsh trees.
			Art.beam(self,p,p+Vector3(.24,h,.08),.15,timber,.02,8)
			for k in 3:
				var side:float=-1 if k%2==0 else 1
				var q:=p+Vector3(.12,h*(.43+k*.16),.03)
				Art.beam(self,q,q+Vector3(side*.8,.65,.26),.075,wood,.01,5)
			Art.collider(self,p+Vector3.UP*.5,Vector3(.35,1,.35));reserve(p,.48)
		elif j%4==1:
			var sc:=rng.randf_range(.5,1.25)
			rock_data.append(Transform3D(Basis.IDENTITY.scaled(Vector3(sc,sc*.66,sc*.9)),p+Vector3.UP*sc*.27));rock_colors.append(Color(.68,.87,.75))
		else:
			reeds.append(Transform3D(Basis.from_euler(Vector3(0,rng.randf()*TAU,0)).scaled(Vector3(.75,rng.randf_range(.7,1.4),.75)),p));reed_cols.append(Color(.82,.94,.72))
	Art.multimesh_cells(self,grass_mesh(),reed_mat,reeds,reed_cols,false)
