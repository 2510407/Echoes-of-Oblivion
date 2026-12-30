class_name Art
extends RefCounted

static func mat(color: Color, roughness := 0.85, emission := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission
	return m

static func shader(path: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	return m

static func mesh(parent: Node3D, shape: Mesh, material: Material, pos := Vector3.ZERO, size := Vector3.ONE, rot := Vector3.ZERO) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = shape
	n.material_override = material
	n.position = pos
	n.scale = size
	n.rotation = rot
	parent.add_child(n)
	return n

static func box(parent: Node3D, pos: Vector3, size: Vector3, material: Material, rot := Vector3.ZERO) -> MeshInstance3D:
	var s := BoxMesh.new()
	s.size = size
	return mesh(parent,s,material,pos,Vector3.ONE,rot)

static func ball(parent: Node3D, pos: Vector3, size: Vector3, material: Material, rings := 6, segments := 12) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = 0.5
	s.height = 1.0
	s.radial_segments = segments
	s.rings = rings
	return mesh(parent,s,material,pos,size)

static func cone(parent: Node3D, pos: Vector3, height: float, lower: float, upper: float, material: Material, sides := 9) -> MeshInstance3D:
	var s := CylinderMesh.new()
	s.top_radius = upper
	s.bottom_radius = lower
	s.height = height
	s.radial_segments = sides
	s.rings = 1
	return mesh(parent,s,material,pos)

static func beam(parent: Node3D, a: Vector3, b: Vector3, width: float, material: Material, end_width := -1.0, sides := 7) -> MeshInstance3D:
	var n := cone(parent,(a+b)*0.5,a.distance_to(b),width,end_width if end_width >= 0.0 else width,material,sides)
	var dir := (b-a).normalized()
	n.quaternion = Quaternion(Vector3.UP, dir)
	return n

static func collider(parent: Node3D, pos: Vector3, size: Vector3, rot := Vector3.ZERO) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.position = pos
	b.rotation = rot
	var shape := BoxShape3D.new()
	shape.size = size
	var c := CollisionShape3D.new()
	c.shape = shape
	b.add_child(c)
	parent.add_child(b)
	return b

static func mesh_from_triangles(vertices: PackedVector3Array, colors := PackedColorArray(), uvs := PackedVector2Array()) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in vertices.size():
		if not colors.is_empty(): st.set_color(colors[i])
		if not uvs.is_empty(): st.set_uv(uvs[i])
		st.add_vertex(vertices[i])
	st.generate_normals()
	return st.commit()

static func rock_mesh(rng: RandomNumberGenerator, rings := 5, sides := 9) -> ArrayMesh:
	var pts: Array[Vector3] = []
	for j in range(rings+1):
		var a := PI * float(j) / rings
		for i in sides:
			var t := TAU*float(i)/sides
			var radius := rng.randf_range(0.83,1.13)
			pts.append(Vector3(sin(a)*cos(t)*radius, cos(a)*radius*0.76,sin(a)*sin(t)*radius))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in rings:
		for i in sides:
			var a := j*sides+i
			var b := j*sides+(i+1)%sides
			var c := (j+1)*sides+i
			var d := (j+1)*sides+(i+1)%sides
			for tri in [[a,c,b],[b,c,d]]:
				var tint := Color.WHITE * rng.randf_range(0.86,1.08)
				for k in tri:
					st.set_smooth_group(-1)
					st.set_color(tint)
					st.add_vertex(pts[k])
	st.generate_normals()
	return st.commit()

# Smooth, asymmetric crown mesh with smaller undulations for a painted silhouette.
static func canopy_mesh(rings: int,sides: int) -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var points: Array[Vector3]=[]
	for j in range(rings+1):
		var a:=PI*float(j)/rings
		for i in sides:
			var t:=TAU*float(i)/sides
			var r:=1.0+0.09*cos(t*5.0+a*3.0)*sin(a)+0.065*sin(t*9.0-a*4.0)*sin(a)
			points.append(Vector3(sin(a)*cos(t)*r,cos(a)*(0.84+0.07*cos(t*3.0)*sin(a)),sin(a)*sin(t)*r))
	for j in rings:
		for i in sides:
			var a:=j*sides+i
			var b:=j*sides+(i+1)%sides
			var c:=(j+1)*sides+i
			var d:=(j+1)*sides+(i+1)%sides
			for k: int in [a,c,b,b,c,d]:
				st.set_color(Color.WHITE)
				st.add_vertex(points[k])
	st.index()
	st.generate_normals()
	return st.commit()

static func multimesh(parent: Node3D, shape: Mesh, material: Material, transforms: Array[Transform3D], colors: Array[Color] = [], shadows := false) -> MultiMeshInstance3D:
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = not colors.is_empty()
	m.mesh = shape
	m.instance_count = transforms.size()
	for i in transforms.size():
		m.set_instance_transform(i,transforms[i])
		if m.use_colors: m.set_instance_color(i,colors[i])
	var n := MultiMeshInstance3D.new()
	n.multimesh = m
	n.material_override = material
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	return n

# Small spatial batches allow the camera to skip plants outside its frustum.
static func multimesh_cells(parent: Node3D,shape: Mesh,material: Material,transforms: Array[Transform3D],colors: Array[Color]=[],shadows:=false) -> void:
	var groups: Dictionary={}
	for i in transforms.size():
		var p:=transforms[i].origin
		var cell:=Vector2i(floori(p.x/20.0),floori(p.z/20.0))
		if not groups.has(cell): groups[cell]=[]
		groups[cell].append(i)
	for group: Array in groups.values():
		var local_transforms: Array[Transform3D]=[]
		var local_colors: Array[Color]=[]
		for index: int in group:
			local_transforms.append(transforms[index])
			if not colors.is_empty(): local_colors.append(colors[index])
		multimesh(parent,shape,material,local_transforms,local_colors,shadows)

# Bake many immobile props into material / spatial-cell batches. Keep collisions
# independent; never bake animated, shader-driven or MultiMesh geometry.
static func batch_static(root: Node3D, nature_only:=false) -> void:
	var groups: Dictionary={}
	var pending: Array[Node]=[root]
	while not pending.is_empty():
		var node: Node=pending.pop_back()
		for child in node.get_children(): pending.append(child)
		if not node is MeshInstance3D: continue
		var inst:=node as MeshInstance3D
		if not inst.mesh or not inst.material_override is StandardMaterial3D: continue
		if nature_only and inst.mesh is ArrayMesh: continue
		if inst.get_child_count()>0: continue
		# 20m cells preserve frustum culling. Same material shares a draw call.
		var global_pos:=inst.global_position
		var cell:=Vector2i(floori(global_pos.x/20.0),floori(global_pos.z/20.0))
		var key:="%s_%s_%s" % [inst.material_override.get_instance_id(),cell.x,cell.y]
		if not groups.has(key): groups[key]=[]
		groups[key].append(inst)
	var batch_root:=Node3D.new()
	batch_root.name="StaticMeshBatches"
	root.add_child(batch_root)
	for group: Array in groups.values():
		if group.size()<3: continue
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var source:=group[0] as MeshInstance3D
		var material:=source.material_override
		for inst: MeshInstance3D in group:
			var local_xform:=root.global_transform.affine_inverse()*inst.global_transform
			for index in inst.mesh.get_surface_count():
				st.append_from(inst.mesh,index,local_xform)
		var baked:=st.commit()
		if not baked: continue
		var result:=mesh(batch_root,baked,material)
		result.name="Batch"
		for inst: MeshInstance3D in group:
			inst.queue_free()

static func stylize_character(root: Node3D) -> void:
	var adapted: Dictionary={}
	var nodes: Array[Node]=[root]
	while not nodes.is_empty():
		var n: Node=nodes.pop_back()
		for child in n.get_children(): nodes.append(child)
		if not n is MeshInstance3D: continue
		var inst:=n as MeshInstance3D
		if not inst.material_override is StandardMaterial3D: continue
		var original:=inst.material_override as StandardMaterial3D
		var id:=original.get_instance_id()
		if not adapted.has(id):
			var material:=shader("res://shaders/toon.gdshader")
			material.set_shader_parameter("pigment",original.albedo_color)
			material.set_shader_parameter("luminosity",original.emission_energy_multiplier*0.6 if original.emission_enabled else 0.0)
			adapted[id]=material
		inst.material_override=adapted[id]
