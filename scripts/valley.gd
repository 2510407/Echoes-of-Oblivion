class_name Valley
extends Node3D

const WORLD_SEED := 518330
const BOUNDS := 94.0
const START := Vector2(0,42)
const VILLAGE := Vector2(5,9)
const GATE := Vector2(0,-53)
const POND := Vector2(-26,15)
var rng := RandomNumberGenerator.new()
var terrain_noise := FastNoiseLite.new()
var detail_noise := FastNoiseLite.new()
var memories: Array[Node3D] = []
var guardian_points: Array[Vector3] = []
var shrine: Node3D
var stone: StandardMaterial3D
var stone_dark: StandardMaterial3D
var trim: StandardMaterial3D
var moss: StandardMaterial3D
var plaster: StandardMaterial3D
var timber: StandardMaterial3D
var roof: StandardMaterial3D
var metal: StandardMaterial3D
var tile_alt: StandardMaterial3D
var glass_mat: StandardMaterial3D
var amber_glass: StandardMaterial3D
var teal: StandardMaterial3D
var nature: Node3D
var structures: Node3D
var effects: Node3D

func path_x(z: float) -> float:
	return sin((z-42.0)*0.095)*3.8 + sin((z-42.0)*0.045)*1.4

func height_at(x: float,z: float) -> float:
	var noise := terrain_noise.get_noise_2d(x,z)*3.1 + detail_noise.get_noise_2d(x,z)*0.46
	var path_weight := smoothstep(2.4,11.0,abs(x-path_x(z)))
	var h := noise*lerpf(0.18,1.0,path_weight)+0.9*sin(z*0.043)+0.45*cos(x*0.063)
	var sides := smoothstep(26.0,96.0,abs(x))
	h += sides*(5.8 + 3.0*sin(z*0.065+x*0.038))
	var pond := Vector2(x,z).distance_to(POND)
	h = lerpf(-1.35,h,smoothstep(8.0,17.0,pond))
	var gate_distance := Vector2(x,z).distance_to(GATE)
	h = lerpf(0.0,h,smoothstep(8.0,20.0,gate_distance))
	return h

func ground(p: Vector2) -> Vector3:
	# Interpolate the exact triangle used by the visible/collision terrain.
	var step:=1.5
	var x:=floorf(p.x/step)*step
	var z:=floorf(p.y/step)*step
	var u:=(p.x-x)/step
	var v:=(p.y-z)/step
	var a:=height_at(x,z)
	var b:=height_at(x+step,z)
	var c:=height_at(x,z+step)
	var d:=height_at(x+step,z+step)
	var h:=a+(b-a)*u+(c-a)*v if u+v<=1.0 else d+(c-d)*(1.0-u)+(b-d)*(1.0-v)
	return Vector3(p.x,h,p.y)

func _ready() -> void:
	rng.seed= WORLD_SEED
	terrain_noise.seed=WORLD_SEED
	terrain_noise.frequency=0.028
	terrain_noise.fractal_octaves=3
	detail_noise.seed=WORLD_SEED+18
	detail_noise.frequency=0.19
	stone=Art.mat(Color("#b5b7a2"))
	stone_dark=Art.mat(Color("#737e76"))
	trim=Art.mat(Color("#d0c9ad"))
	moss=Art.mat(Color("#69754d"))
	plaster=Art.mat(Color("#c2b89b"))
	timber=Art.mat(Color("#5e4938"))
	roof=Art.mat(Color("#774737"))
	metal=Art.mat(Color("#6e817b"),0.45)
	tile_alt=Art.mat(Color("#9a5b43"))
	glass_mat=Art.mat(Color("#243b39"))
	amber_glass=Art.mat(Color("#ffdf88"),0.8,0.45)
	teal=Art.mat(Color("#73e7d3"),0.45,1.4)
	nature=Node3D.new()
	nature.name="Foliage_and_terrain"
	add_child(nature)
	structures=Node3D.new()
	structures.name="Handcrafted_landmarks"
	add_child(structures)
	effects=Node3D.new()
	add_child(effects)
	build_terrain()
	build_mountains()
	build_water()
	build_village()
	build_ruin()
	build_nature()
	build_landmarks()
	build_dust()
	Art.batch_static(structures)
	Art.batch_static(nature, true)

func ground_color(x: float,z: float) -> Color:
	var n := (terrain_noise.get_noise_2d(x+27,z-15)+1.0)*0.5
	var broad := Color("#4d743e").lerp(Color("#7e984e"),n)
	var wet := smoothstep(7.0,15.0,Vector2(x,z).distance_to(POND))
	broad=Color("#84866c").lerp(broad,wet)
	var path := 1.0-smoothstep(1.15,2.65,abs(x-path_x(z)))
	var village_mask := (1.0-smoothstep(5.0,12.0,Vector2(x,z).distance_to(VILLAGE)))*0.52
	var gate_mask := 1.0-smoothstep(5.0,11.0,Vector2(x,z).distance_to(GATE))
	return broad.lerp(Color("#b19b72"), maxf(path,maxf(village_mask,gate_mask*0.72)))

func build_terrain() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var step := 1.5
	var count := 128
	for j in count:
		for i in count:
			var x := (float(i)-count*0.5)*step
			var z := (float(j)-count*0.5)*step
			for q: Vector2 in [Vector2(x,z),Vector2(x+step,z),Vector2(x,z+step),Vector2(x+step,z),Vector2(x+step,z+step),Vector2(x,z+step)]:
				st.set_color(ground_color(q.x,q.y))
				st.set_uv(q/192.0)
				st.add_vertex(Vector3(q.x,height_at(q.x,q.y),q.y))
	st.index()
	st.generate_normals()
	var m := st.commit()
	var n := Art.mesh(nature,m,Art.shader("res://shaders/terrain.gdshader"))
	n.name="Valley ground"
	n.create_trimesh_collision()
	# Walkable region is fenced by distant cliffs and invisible boundary colliders.
	for sign_value: float in [-1.0,1.0]:
		Art.collider(self,Vector3(sign_value*94,5,0),Vector3(2,32,190))
		Art.collider(self,Vector3(0,5,sign_value*94),Vector3(190,32,2))

func build_mountains() -> void:
	# Connected ridgelines with a foot, summit and backslope, not a wall of triangles.
	for layer in 3:
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rings:=9
		var segments:=144
		var points: Array[Vector3]=[]
		var colors:=PackedColorArray()
		var radius:=141.0+layer*80.0
		for j in range(rings+1):
			var profile:=float(j)/rings
			for i in range(segments+1):
				var theta:=TAU*float(i)/segments
				var dir:=Vector2(cos(theta),sin(theta))
				var peak:=25.0+layer*10.0+19.0*pow(0.5+0.5*sin(theta*3.0+layer*1.7),2.0)
				peak+=11.0*sin(theta*7.0+layer)+4.5*sin(theta*15.0+layer*2.0)
				var ridge:=radius+9.0*sin(theta*4.0+layer*0.8)+5.0*sin(theta*9.0)
				var r:=ridge+(profile-0.48)*(92.0+layer*15.0)
				var hill:=pow(sin(profile*PI),1.75)
				var h:=-5.0+peak*hill+5.0*sin(theta*11.0+profile*4.0)*hill
				points.append(Vector3(dir.x*r,h,dir.y*r))
				var bottom:=Color("#5b7974").lerp(Color("#819ea8"),layer*0.34)
				var summit:=Color("#7b969c").lerp(Color("#adc3cf"),layer*0.35)
				var tint:=bottom.lerp(summit,smoothstep(0.18,0.92,hill))
				colors.append(tint.darkened(0.06+0.06*sin(theta*13.0+profile*3.0)))
		for j in rings:
			for i in segments:
				var a:=j*(segments+1)+i
				var b:=a+1
				var c:=a+segments+1
				var d:=c+1
				for k: int in [a,c,b,b,c,d]:
					st.set_color(colors[k])
					st.add_vertex(points[k])
		st.index()
		st.generate_normals()
		var m:=Art.mat(Color.WHITE)
		m.vertex_color_use_as_albedo=true
		m.cull_mode=BaseMaterial3D.CULL_DISABLED
		# The distant landscape is color-graded independently from foreground sun.
		m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		Art.mesh(nature,st.commit(),m)

func build_water() -> void:
	var water := PlaneMesh.new()
	water.size = Vector2(31,31)
	water.subdivide_width=35
	water.subdivide_depth=35
	var n := Art.mesh(nature,water,Art.shader("res://shaders/water.gdshader"),Vector3(POND.x,-0.68,POND.y))
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Shoreline reeds and small stones.
	var reed := Art.mat(Color("#9b9c55"))
	for i in 35:
		var t := rng.randf_range(0,TAU)
		var p := POND+Vector2(cos(t),sin(t))*rng.randf_range(10.2,13.0)
		var base := ground(p)
		for j in 3:
			var offset:=Vector3(rng.randf_range(-0.24,0.24),0,rng.randf_range(-0.24,0.24))
			Art.beam(nature,base+offset,base+offset+Vector3(rng.randf_range(-0.12,0.12),rng.randf_range(0.52,1.28),0.1),0.025,reed,0.008,4)
	# Pier and upright posts at the shore.
	var dock_base:=Vector3(-14.0,-0.24,15.0)
	for i in range(12):
		var p := dock_base+Vector3(-0.48*i,0,0)
		Art.box(structures,p,Vector3(0.44,0.16,2.15),timber)
		Art.collider(structures,p,Vector3(0.44,0.16,2.15))
		if i%3==0:
			for s: float in [-1.0,1.0]:
				Art.cone(structures,p+Vector3(0,-0.55,s*0.88),1.55,0.12,0.13,timber)

func build_village() -> void:
	for data in [[Vector2(10,12),0.25,1.0],[Vector2(-8,3),-0.3,0.85],[Vector2(10,-4),0.12,0.82],[Vector2(-8,22),0.45,0.72]]:
		build_house(data[0],data[1],data[2])
	var well := ground(Vector2(3,7))
	var n := Node3D.new()
	n.position=well
	structures.add_child(n)
	for i in 14:
		var angle:=TAU*float(i)/14
		for j in 3:
			var stone_angle:=angle+(j%2)*0.12
			Art.box(n,Vector3(cos(stone_angle)*1.05,0.2+j*0.26,sin(stone_angle)*1.05),Vector3(0.56,0.24,0.49),stone,Vector3(0,-stone_angle,0))
	Art.cone(n,Vector3(0,0.65,0),0.04,0.8,0.8,stone_dark,18)
	for i in [-1,1]:
		Art.box(n,Vector3(i*0.97,1.55,0),Vector3(0.15,2.1,0.15),timber)
	Art.beam(n,Vector3(-1.24,2.56,0),Vector3(1.24,2.56,0),0.12,timber)
	Art.collider(n,Vector3(0,0.45,0),Vector3(2.15,0.9,2.15))
	for i in 11:
		var z:=26.0-i*3.1
		var x:=path_x(z)+3.2
		var p:=ground(Vector2(x,z))
		if i%2==0: lantern(p)
		else: Art.box(structures,p+Vector3(0,0.19,0),Vector3(0.58,0.38,0.72),stone_dark,Vector3(0,rng.randf_range(-0.4,0.4),0))
	# Low walls with broken segments.
	for side: float in [-1.0,1.0]:
		for i in 9:
			if i in [3,4,7]: continue
			var p:=ground(Vector2(side*5.0,19-i*1.0))
			for j in 2:
				Art.box(structures,p+Vector3(0,0.22+j*0.42,0),Vector3(0.66,0.40,0.96),stone_dark,Vector3(0,rng.randf_range(-0.09,0.09),0))
			Art.collider(structures,p+Vector3(0,0.40,0),Vector3(0.66,0.8,0.96))

func build_house(p: Vector2,yaw: float,s: float) -> void:
	var n := Node3D.new()
	n.position=ground(p)
	n.rotation.y=yaw
	n.scale=Vector3.ONE*s
	structures.add_child(n)
	var w:=5.6
	var d:=4.6
	# Visible foundation follows the hill, with individually staggered stone courses.
	var mortar:=Art.mat(Color("#696c63"))
	var masonry:=Art.mat(Color("#929387"))
	Art.box(n,Vector3(0,0.17,0),Vector3(w+0.22,0.6,d+0.25),stone_dark)
	Art.box(n,Vector3(0,1.72,0),Vector3(w,2.8,d),plaster)
	for side: float in [-1.0,1.0]:
		for row in 2:
			var y:=-0.055+row*0.27
			for j in 8:
				var x:=-2.55+j*0.73+(row%2)*0.08
				Art.box(n,Vector3(x,y,side*2.438),Vector3(0.68,0.23,0.08),stone if j%3==0 else masonry)
			for j in 6:
				var z:=-1.94+j*0.75+(row%2)*0.09
				Art.box(n,Vector3(side*2.92,y,z),Vector3(0.07,0.23,0.70),masonry if j%3==0 else stone_dark)
		# Side elevations: posts, horizontal rails, diagonal braces, inset windows.
		var x:=side*2.83
		for h: float in [0.61,1.39,2.96]:
			Art.box(n,Vector3(x,h,0),Vector3(0.14,0.13,4.63),timber)
		for z: float in [-1.55,0.0,1.55]:
			Art.box(n,Vector3(x,1.78,z),Vector3(0.14,2.52,0.14),timber)
		for z: float in [-0.76,0.76]:
			Art.box(n,Vector3(side*2.87,2.06,z),Vector3(0.13,0.96,0.97),timber)
			Art.box(n,Vector3(side*2.95,2.06,z),Vector3(0.06,0.76,0.74),glass_mat)
			Art.box(n,Vector3(side*2.99,2.06,z),Vector3(0.05,0.77,0.055),trim)
			Art.box(n,Vector3(side*2.99,2.06,z),Vector3(0.05,0.05,0.75),trim)
			Art.box(n,Vector3(side*2.99,1.55,z),Vector3(0.24,0.12,1.10),stone)
			for k in [-1,1]:
				Art.box(n,Vector3(side*2.96,2.06,z+k*0.56),Vector3(0.10,0.84,0.20),timber)
		Art.beam(n,Vector3(x,0.69,-2.19),Vector3(x,1.30,-1.60),0.065,timber,0.065,4)
		Art.beam(n,Vector3(x,0.69,2.19),Vector3(x,1.30,1.60),0.065,timber,0.065,4)
	Art.collider(n,Vector3(0,1.55,0),Vector3(w,3.1,d))
	for x: float in [-2.72,2.72]:
		for z: float in [-2.24,2.24]:
			Art.box(n,Vector3(x,1.7,z),Vector3(0.17,2.95,0.17),timber)
	for z: float in [-2.33,2.33]:
		for h: float in [0.59,2.96,1.91]:
			Art.box(n,Vector3(0,h,z),Vector3(5.62,0.15,0.13),timber)
		for x: float in [-1.88,1.88]:
			Art.box(n,Vector3(x,1.73,z*1.005),Vector3(0.15,1.03,0.18),timber)
			Art.box(n,Vector3(x,1.76,z*1.012),Vector3(0.88,0.92,0.13),stone_dark)
			Art.box(n,Vector3(x,1.77,z*1.036),Vector3(0.69,0.74,0.10),glass_mat)
			Art.box(n,Vector3(x,1.77,z*1.06),Vector3(0.075,0.74,0.07),trim)
			Art.box(n,Vector3(x,1.77,z*1.06),Vector3(0.69,0.075,0.07),trim)
	Art.box(n,Vector3(0,1.15,2.36),Vector3(1.24,2.06,0.14),timber)
	Art.box(n,Vector3(0.42,1.11,2.46),Vector3(0.07,0.10,0.07),metal)
	# Gables and individually layered roof shingles.
	var gable:=PackedVector3Array([Vector3(-2.8,3.12,2.30),Vector3(2.8,3.12,2.30),Vector3(0,4.68,2.30),Vector3(2.8,3.12,-2.30),Vector3(-2.8,3.12,-2.30),Vector3(0,4.68,-2.30)])
	var gm:=Art.mat(Color("#c5b99b"))
	gm.cull_mode=BaseMaterial3D.CULL_DISABLED
	Art.mesh(n,Art.mesh_from_triangles(gable),gm)
	for side: float in [-1.0,1.0]:
		var angle:=side*-0.50
		for row in 7:
			for j in 9:
				var x:=side*(0.23+row*0.46)
				var y:=4.68-absf(x)*0.55
				var z:=-2.42+j*0.60+(row%2)*0.08
				var tile_mat:=roof if (j*3+row*5)%7<5 else tile_alt
				Art.box(n,Vector3(x,y,z),Vector3(0.55,0.095,0.63),tile_mat,Vector3(0,0,angle))
		Art.beam(n,Vector3(side*3.08,3.0,-2.75),Vector3(side*3.08,3.0,2.75),0.11,timber)
	Art.beam(n,Vector3(0,4.76,-2.76),Vector3(0,4.76,2.76),0.13,roof)
	Art.box(n,Vector3(1.67,4.42,-1.2),Vector3(0.52,1.31,0.55),mortar)
	for row in 5:
		var by:=3.91+row*0.25
		for side: float in [-1.0,1.0]:
			for j in 2:
				var offset:=-0.135+j*0.27+(0.025 if row%2==0 else -0.025)
				Art.box(n,Vector3(1.67+offset,by,-1.2+side*0.28),Vector3(0.25,0.22,0.10),masonry if (row+j)%3==0 else stone_dark)
				Art.box(n,Vector3(1.67+side*0.28,by,-1.2+offset),Vector3(0.10,0.22,0.25),stone_dark if (row+j)%3==0 else masonry)
	Art.box(n,Vector3(1.67,5.10,-1.2),Vector3(0.70,0.14,0.70),trim)
	Art.box(n,Vector3(1.67,5.18,-1.2),Vector3(0.39,0.045,0.39),mortar)
	for side: float in [-1.0,1.0]:
		Art.beam(n,Vector3(0,4.65,side*2.42),Vector3(-3.04,3.02,side*2.42),0.07,timber,0.07,4)
		Art.beam(n,Vector3(0,4.65,side*2.42),Vector3(3.04,3.02,side*2.42),0.07,timber,0.07,4)
		Art.box(n,Vector3(0,3.69,side*2.36),Vector3(0.13,1.12,0.12),timber)
		Art.box(n,Vector3(0,3.70,side*2.44),Vector3(0.44,0.46,0.12),glass_mat)
		Art.box(n,Vector3(0,3.70,side*2.52),Vector3(0.06,0.46,0.07),trim)
	# Crates, beams and overgrown stone entrance.
	for i in 2:
		var crate:=Vector3(2.1-i*0.75,0.35,2.92)
		Art.box(n,crate,Vector3.ONE*0.62,timber)
		Art.box(n,crate+Vector3(0,0,0.32),Vector3(0.72,0.08,0.05),trim,Vector3(0,0,0.72))
	Art.box(n,Vector3(0,0.24,2.69),Vector3(1.58,0.34,0.6),stone)
	Art.collider(n,Vector3(0,0.24,2.69),Vector3(1.58,0.34,0.6))

func lantern(p: Vector3) -> void:
	Art.cone(structures,p+Vector3(0,0.8,0),1.6,0.075,0.06,timber,6)
	Art.box(structures,p+Vector3(0,1.65,0),Vector3(0.34,0.43,0.34),metal)
	Art.box(structures,p+Vector3(0,1.65,0),Vector3(0.28,0.31,0.35),amber_glass)
	Art.cone(structures,p+Vector3(0,1.95,0),0.23,0.27,0.035,metal,4)

func pillar(parent: Node3D,p: Vector3,h: float) -> void:
	Art.box(parent,p+Vector3(0,0.2,0),Vector3(1.62,0.40,1.62),stone_dark)
	Art.box(parent,p+Vector3(0,0.49,0),Vector3(1.36,0.22,1.36),trim)
	for i in range(int(h/0.59)):
		var y:=0.85+i*0.59
		Art.box(parent,p+Vector3(0,y,0),Vector3(1.04,0.56,1.04),stone,Vector3(0,rng.randf_range(-0.025,0.025),0))
		if i%3==0: Art.box(parent,p+Vector3(0,y+0.14,0.535),Vector3(0.79,0.10,0.025),stone_dark)
	Art.box(parent,p+Vector3(0,h+0.40,0),Vector3(1.46,0.34,1.46),trim)
	Art.collider(parent,p+Vector3(0,h*0.5,0),Vector3(1.18,h+0.6,1.18))

func build_ruin() -> void:
	var base:=ground(GATE)
	var n:=Node3D.new()
	n.position=base
	structures.add_child(n)
	for i in 3:
		var w:=13.0-i*1.25
		var d:=11.0-i*1.3
		var p:=Vector3(0,0.12+i*0.24,0)
		Art.box(n,p,Vector3(w,0.25,d),stone_dark if i==0 else stone)
		if i==2: Art.collider(n,p,Vector3(w,0.25,d))
	# Inclined invisible approach aligned with visible steps.
	Art.collider(n,Vector3(0,0.26,5.0),Vector3(5.0,0.22,3.0),Vector3(0.23,0,0))
	for x: float in [-3.2,3.2]:
		pillar(n,Vector3(x,0.72,0),4.2)
	for i in 13:
		var a:=float(i)*PI/12.0
		var p:=Vector3(cos(a)*3.2,5.15+sin(a)*3.2,0)
		Art.box(n,p,Vector3(0.91,1.07,1.25),trim if i%3==0 else stone,Vector3(0,0,a-PI*0.5))
		Art.box(n,p+Vector3(0,0,0.67),Vector3(0.65,0.87,0.10),stone_dark,Vector3(0,0,a-PI*0.5))
	# Broken colonnades and mossy wall.
	for side: float in [-1.0,1.0]:
		for i in 4:
			var p:=ground(GATE+Vector2(side*(7.2+i*2.0),-1.2-i*1.3))
			pillar(structures,p,rng.randf_range(0.8,3.5))
		for i in 8:
			var p:=ground(GATE+Vector2(side*(5.0+i*0.85),3.8))
			if i in [2,6]: continue
			for j in range(2+(i%3)):
				Art.box(structures,p+Vector3(0,0.28+j*0.52,0),Vector3(0.82,0.5,0.85),stone_dark,Vector3(0,rng.randf_range(-0.09,0.09),0))
			Art.collider(structures,p+Vector3(0,0.5,0),Vector3(0.82,1,0.84))
	var bridge:=ground(Vector2(path_x(-28),-28))
	for i in 5:
		var position_on_bridge:=bridge+Vector3(0,0.09,-1.25*i)
		Art.box(structures,position_on_bridge,Vector3(4.5,0.18,1.18),stone)
	# Central shrine.
	shrine = Node3D.new()
	shrine.name="Oblivion Gate"
	shrine.position=base+Vector3(0,0.72,-0.18)
	effects.add_child(shrine)
	Art.cone(shrine,Vector3(0,0.10,0),0.20,1.23,1.1,trim,10)
	Art.cone(shrine,Vector3(0,0.65,0),0.90,0.53,0.34,stone_dark,8)
	Art.cone(shrine,Vector3(0,1.2,0),0.20,0.68,0.46,trim,8)
	var r:=Art.ball(shrine,Vector3(0,1.70,0),Vector3(0.46,0.78,0.46),teal,3,5)
	r.name="Core"
	make_sigil(shrine,4.4,0.16)
	for g: Vector2 in [Vector2(0,-42),Vector2(-4,-37)]:
		guardian_points.append(ground(g))

func make_sigil(parent: Node3D,size_value: float,y: float) -> MeshInstance3D:
	var p:=PlaneMesh.new()
	p.size=Vector2.ONE*size_value
	var m:=Art.shader("res://shaders/sigil.gdshader")
	var n:=Art.mesh(parent,p,m,Vector3(0,y,0))
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n

func build_landmarks() -> void:
	for data in [[Vector2(-2,31),"1"],[Vector2(3,7.0),"2"],[Vector2(5,-28),"3"]]:
		var p:=ground(data[0])
		if data[1]=="2": p+=Vector3(-2.0,0,0)
		var marker:=Node3D.new()
		marker.name="Memory"+data[1]
		marker.position=p
		effects.add_child(marker)
		memories.append(marker)
		Art.cone(marker,Vector3(0,0.08,0),0.17,0.90,0.80,stone,8)
		Art.cone(marker,Vector3(0,0.50,0),0.78,0.48,0.35,stone_dark,6)
		Art.cone(marker,Vector3(0,0.92,0),0.15,0.52,0.37,trim,8)
		var shard:=Art.ball(marker,Vector3(0,1.50,0),Vector3(0.40,0.85,0.34),teal,3,5)
		shard.name="Shard"
		make_sigil(marker,2.9,0.11)
		var lamp:=OmniLight3D.new()
		lamp.light_color=Color("#80e9d1")
		lamp.light_energy=0.65
		lamp.omni_range=4
		lamp.position=Vector3(0,1.5,0)
		marker.add_child(lamp)
		for j in 3:
			var a:=TAU*j/3.0
			Art.cone(marker,Vector3(cos(a)*0.75,0.32,sin(a)*0.75),0.64,0.10,0.06,trim,5)
	# Trail signpost.
	var sign_p:=ground(Vector2(3.8,36))
	Art.cone(structures,sign_p+Vector3(0,0.9,0),1.8,0.09,0.08,timber,6)
	Art.box(structures,sign_p+Vector3(0.28,1.56,0),Vector3(0.94,0.29,0.13),timber,Vector3(0,0,-0.09))

func grass_mesh() -> ArrayMesh:
	var vertices:=PackedVector3Array()
	var uv:=PackedVector2Array()
	for j in 7:
		var a:=TAU*j/7.0
		var dir:=Vector3(cos(a),0,sin(a))
		var cross_dir:=Vector3(-sin(a),0,cos(a))
		var base:=dir*rng.randf_range(0.02,0.19)
		var h:=rng.randf_range(0.23,0.67)
		var width:=rng.randf_range(0.012,0.035)
		var mid:=base+dir*0.09+Vector3.UP*h*0.5
		var tip:=base+dir*rng.randf_range(0.12,0.28)+Vector3.UP*h
		for p: Vector3 in [base-cross_dir*width,mid-cross_dir*width*0.65,base+cross_dir*width,base+cross_dir*width,mid-cross_dir*width*0.65,mid+cross_dir*width*0.65,mid-cross_dir*width*0.65,tip,mid+cross_dir*width*0.65]:
			vertices.append(p)
			uv.append(Vector2(0.5,p.y/h))
	return Art.mesh_from_triangles(vertices,PackedColorArray(),uv)

func build_nature() -> void:
	var grass_trans: Array[Transform3D]=[]
	var grass_colors: Array[Color]=[]
	var flower_trans: Array[Transform3D]=[]
	var flower_colors: Array[Color]=[]
	for i in 40000:
		var x:=rng.randf_range(-83,83)
		var z:=rng.randf_range(-86,75)
		var p:=Vector2(x,z)
		if absf(x-path_x(z))<rng.randf_range(1.30,2.5): continue
		if p.distance_to(POND)<13.0 or p.distance_to(GATE)<9.0: continue
		if p.distance_to(VILLAGE)<8.5 and rng.randf()<0.8: continue
		if absf(x)>57 and rng.randf()<0.64: continue
		var g:=ground(p)
		var s:=rng.randf_range(0.55,1.26)
		var basis:=Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3(s,s*rng.randf_range(0.7,1.22),s))
		grass_trans.append(Transform3D(basis,g+Vector3(0,-0.035,0)))
		var c:=Color("#49733d").lerp(Color("#9ba351"),rng.randf_range(0.05,0.85))
		grass_colors.append(c)
		if i%29==0:
			flower_trans.append(Transform3D(basis,g+Vector3(0,0.21*s,0)))
			flower_colors.append([Color("#f8e7ac"),Color("#c6b2e0"),Color("#e3c46b"),Color("#fdf4db")][rng.randi_range(0,3)])
	Art.multimesh_cells(nature,grass_mesh(),Art.shader("res://shaders/grass.gdshader"),grass_trans,grass_colors)
	var bloom:=SurfaceTool.new()
	bloom.begin(Mesh.PRIMITIVE_TRIANGLES)
	var petal_mesh:=SphereMesh.new()
	petal_mesh.height=0.047
	petal_mesh.radius=0.075
	petal_mesh.radial_segments=7
	petal_mesh.rings=3
	for j in 5:
		var a:=TAU*j/5.0
		bloom.append_from(petal_mesh,0,Transform3D(Basis(Vector3.UP,-a),Vector3(cos(a)*0.086,0,sin(a)*0.086)))
	var flower_mat:=Art.mat(Color.WHITE)
	flower_mat.vertex_color_use_as_albedo=true
	Art.multimesh_cells(nature,bloom.commit(),flower_mat,flower_trans,flower_colors)
	var center_mesh:=SphereMesh.new()
	center_mesh.height=0.07
	center_mesh.radius=0.044
	center_mesh.rings=3
	center_mesh.radial_segments=8
	Art.multimesh_cells(nature,center_mesh,Art.mat(Color("#e1b95d")),flower_trans)
	var stems: Array[Transform3D]=[]
	for t in flower_trans:
		var stem:=t
		stem.origin.y-=0.12*t.basis.get_scale().y
		stems.append(stem)
	var stem_mesh:=CylinderMesh.new()
	stem_mesh.height=0.26
	stem_mesh.top_radius=0.009
	stem_mesh.bottom_radius=0.013
	stem_mesh.radial_segments=5
	Art.multimesh_cells(nature,stem_mesh,Art.mat(Color("#527343")),stems)
	var rock_shape:=Art.rock_mesh(rng)
	var rock_mat:=Art.mat(Color("#89948a"))
	rock_mat.vertex_color_use_as_albedo=true
	rock_mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	var rock_trans: Array[Transform3D]=[]
	var rock_colors: Array[Color]=[]
	for i in 360:
		var p:=Vector2(rng.randf_range(-84,84),rng.randf_range(-85,73))
		if absf(p.x-path_x(p.y))<3.0 or p.distance_to(GATE)<10 or p.distance_to(VILLAGE)<11: continue
		if p.distance_to(POND)<9: continue
		var scale_value:=rng.randf_range(0.25,1.45) if absf(p.x)<46 else rng.randf_range(1.0,4.3)
		var scale_vec:=Vector3(scale_value*1.2,scale_value*0.65,scale_value)
		rock_trans.append(Transform3D(Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(scale_vec),ground(p)+Vector3(0,scale_value*0.12,0)))
		rock_colors.append(Color.WHITE.lerp(Color("#92a47c"),rng.randf()*0.6))
	Art.multimesh_cells(nature,rock_shape,rock_mat,rock_trans,rock_colors,true)
	var trees: Array[Vector2]=[Vector2(-9,35),Vector2(9,40),Vector2(14,25),Vector2(-13,27),Vector2(-19,0),Vector2(16,-14),Vector2(-10,-18),Vector2(13,-30)]
	for i in 156:
		var p:=Vector2(rng.randf_range(-82,82),rng.randf_range(-88,70))
		if absf(p.x-path_x(p.y))<8 or p.distance_to(POND)<16 or p.distance_to(GATE)<15 or p.distance_to(VILLAGE)<14: continue
		if absf(p.x)<21 and rng.randf()<0.68: continue
		trees.append(p)
	var foliage:=Art.canopy_mesh(7,13)
	var leafmat:=Art.shader("res://shaders/foliage.gdshader")
	var leafmat2:=Art.shader("res://shaders/foliage.gdshader")
	leafmat.set_shader_parameter("base_color",Color("#42663d"))
	leafmat2.set_shader_parameter("base_color",Color("#68854a"))
	var bark:=Art.mat(Color("#685641"))
	var trunk_mat:=Art.mat(Color("#504d39"))
	var crown1: Array[Transform3D]=[]
	var crown2: Array[Transform3D]=[]
	for p in trees:
		var base:=ground(p)
		var h:=rng.randf_range(3.3,6.7)
		var radius:=h*0.075
		var lean:=Vector3(rng.randf_range(-0.4,0.4),0,rng.randf_range(-0.4,0.4))
		var end:=base+Vector3.UP*h*0.88+lean
		Art.beam(nature,base,base+Vector3.UP*h*0.55+lean*0.4,radius,bark,radius*0.6,7)
		Art.beam(nature,base+Vector3.UP*h*0.55+lean*0.4,end,radius*0.64,bark,radius*0.13,7)
		Art.collider(nature,base+Vector3.UP*h*0.40,Vector3(radius*1.7,h*0.8,radius*1.7))
		for j in 4:
			var root_angle:=j*TAU/4.0+0.3
			var root_xz:=Vector2(cos(root_angle),sin(root_angle))*radius*2.8
			Art.beam(nature,base+Vector3.UP*0.27,ground(p+root_xz),radius*0.46,bark,0.02,6)
		for j in 6:
			var a:=j*TAU/6.0+rng.randf_range(-0.22,0.22)
			var branch:=Vector3(cos(a)*h*0.27,h*rng.randf_range(0.68,0.85),sin(a)*h*0.27)
			Art.beam(nature,base+Vector3.UP*h*0.48,base+branch,radius*0.42,trunk_mat,radius*0.08,6)
			var sz:=h*rng.randf_range(0.25,0.37)
			var t:=Transform3D(Basis(Vector3.UP,a).scaled(Vector3(sz*1.13,sz*0.86,sz)),base+branch+Vector3.UP*0.5)
			crown1.append(t)
			var top:=Transform3D(Basis(Vector3.UP,a+1.0).scaled(Vector3(sz*0.80,sz*0.75,sz*0.87)),base+branch+Vector3.UP*1.08+Vector3(cos(a)*0.15,0,sin(a)*0.15))
			crown2.append(top)
		crown2.append(Transform3D(Basis.IDENTITY.scaled(Vector3(h*0.31,h*0.27,h*0.31)),end+Vector3.UP*0.52))
	# Low brush at the edge of the meadow adds depth without blocking the path.
	var shrub1: Array[Transform3D]=[]
	var shrub2: Array[Transform3D]=[]
	for i in 260:
		var p:=Vector2(rng.randf_range(-55,55),rng.randf_range(-77,69))
		if absf(p.x-path_x(p.y))<3.5 or p.distance_to(VILLAGE)<12 or p.distance_to(POND)<15 or p.distance_to(GATE)<14: continue
		var r:=rng.randf_range(0.30,0.84)
		shrub1.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(r,r*0.59,r)),ground(p)+Vector3.UP*r*0.29))
		shrub2.append(Transform3D(Basis(Vector3.UP,rng.randf()*TAU).scaled(Vector3(r*0.63,r*0.66,r*0.68)),ground(p)+Vector3(r*0.3,r*0.58,0)))
	Art.multimesh_cells(nature,foliage,leafmat,crown1,[],true)
	Art.multimesh_cells(nature,foliage,leafmat2,crown2,[],true)
	Art.multimesh_cells(nature,foliage,leafmat,shrub1)
	Art.multimesh_cells(nature,foliage,leafmat2,shrub2)

func build_dust() -> void:
	var particles:=GPUParticles3D.new()
	particles.amount=96
	particles.lifetime=13
	particles.visibility_aabb=AABB(Vector3(-55,-3,-75),Vector3(110,25,130))
	var particle_material:=ParticleProcessMaterial.new()
	particle_material.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
	particle_material.emission_box_extents=Vector3(35,3,50)
	particle_material.direction=Vector3(1,0.12,-0.2)
	particle_material.spread=20
	particle_material.initial_velocity_min=0.2
	particle_material.initial_velocity_max=0.55
	particle_material.gravity=Vector3(0,0.018,0)
	particle_material.scale_min=0.6
	particle_material.scale_max=1.25
	particles.process_material=particle_material
	var quad:=QuadMesh.new()
	quad.size=Vector2(0.075,0.075)
	var material:=Art.mat(Color("#e5eab8"),0.8,0.5)
	material.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	quad.material=material
	particles.draw_pass_1=quad
	particles.position=Vector3(0,4,-8)
	effects.add_child(particles)

func _process(delta: float) -> void:
	var t:=Time.get_ticks_msec()*0.001
	for i in memories.size():
		var shard:=memories[i].get_node_or_null("Shard") as Node3D
		if shard:
			shard.rotation.y+=delta*0.7
			shard.position.y=1.48+sin(t*1.8+i)*0.12
	if shrine:
		var core:=shrine.get_node_or_null("Core") as Node3D
		if core:
			core.rotation.y+=delta*0.5
			core.position.y=1.74+sin(t*1.4)*0.10
