class_name CryptArt
extends RefCounted

static var cube_mesh: ArrayMesh
static var stone_mats: Dictionary = {}

static func bevel_box() -> ArrayMesh:
	if cube_mesh: return cube_mesh
	# A bevelled unit box, triangles with explicit flat face normals.
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var planes: Array[Vector3]=[Vector3.RIGHT,Vector3.LEFT,Vector3.UP,Vector3.DOWN,Vector3.BACK,Vector3.FORWARD]
	var b:=0.43
	# Six broad faces.
	for n in planes:
		var a:=Vector3.UP if absf(n.y)<0.5 else Vector3.RIGHT
		var u:=a.cross(n).normalized()
		var v:=n.cross(u).normalized()
		quad(st,n*0.5-u*b-v*b,n*0.5+u*b-v*b,n*0.5+u*b+v*b,n*0.5-u*b+v*b,n)
	# Twelve sloped edge bands.
	for i in range(planes.size()):
		for j in range(i+1,planes.size()):
			var n:=planes[i]; var m:=planes[j]
			if absf(n.dot(m))>0.1: continue
			var t:=n.cross(m).normalized()
			quad(st,n*0.5+m*b-t*b,n*b+m*0.5-t*b,n*b+m*0.5+t*b,n*0.5+m*b+t*b,(n+m).normalized())
	# Eight triangular bevel corners.
	for x: float in [-1.0,1.0]:
		for y: float in [-1.0,1.0]:
			for z: float in [-1.0,1.0]:
				var p:=Vector3(x,y,z)*b
				var a:=p+Vector3(x*0.07,0,0)
				var c:=p+Vector3(0,y*0.07,0)
				var d:=p+Vector3(0,0,z*0.07)
				triangle(st,a,c,d,Vector3(x,y,z).normalized())
	cube_mesh=st.commit()
	return cube_mesh

static func triangle(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,n:Vector3) -> void:
	var list: Array[Vector3]=[a,b,c]
	if (b-a).cross(c-a).dot(n)>0.0: list=[a,c,b]
	for p in list:
		st.set_normal(n)
		st.set_color(Color.WHITE)
		st.set_uv(Vector2(p.x+p.z,p.y+p.z))
		st.add_vertex(p)

static func quad(st:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,n:Vector3) -> void:
	triangle(st,a,b,c,n)
	triangle(st,a,c,d,n)

static func stone(color:Color,moss:=0.24,texture_scale:=1.0) -> ShaderMaterial:
	var key:=str(color)+str(moss)+str(texture_scale)
	if stone_mats.has(key): return stone_mats[key]
	var mat:=Art.shader("res://shaders/masonry.gdshader")
	mat.set_shader_parameter("pigment",color)
	mat.set_shader_parameter("moss",moss)
	mat.set_shader_parameter("tex_scale",texture_scale)
	stone_mats[key]=mat
	return mat

static func block(parent:Node3D,p:Vector3,s:Vector3,mat:Material,rot:=Vector3.ZERO) -> MeshInstance3D:
	return Art.mesh(parent,bevel_box(),mat,p,s,rot)

static func pivot(parent:Node3D,p:=Vector3.ZERO) -> Node3D:
	var n:=Node3D.new()
	n.position=p
	parent.add_child(n)
	return n

static func multi_blocks(parent:Node3D,material:Material,trans:Array[Transform3D],colors:Array[Color]=[],shadows:=true) -> MultiMeshInstance3D:
	return Art.multimesh(parent,bevel_box(),material,trans,colors,shadows)

static func soft_shadow(parent:Node3D,radius:float) -> MeshInstance3D:
	var p:=PlaneMesh.new(); p.size=Vector2.ONE*radius*2.0
	var n:=Art.mesh(parent,p,Art.shader("res://shaders/contact.gdshader"),Vector3(0,0.035,0))
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n
