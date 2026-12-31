class_name CharacterArt
extends RefCounted

static var material_cache:Dictionary={}
static func forged(color:Color,metallic:=0.65)->ShaderMaterial:
	var key:=str(color)+str(metallic)
	if material_cache.has(key):return material_cache[key]
	var m:=Art.shader("res://shaders/forged.gdshader")
	m.set_shader_parameter("tint",color)
	m.set_shader_parameter("metallicness",metallic)
	material_cache[key]=m
	return m

# Sculpted cross sections, not just a stack of capsules. Each ring is
# (height, half width, half depth, centre depth).
static func formed(parent:Node3D,pos:Vector3,rings:Array,mat:Material,sides:=12,rot:=Vector3.ZERO)->MeshInstance3D:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var points:Array[Vector3]=[]
	for r:Vector4 in rings:
		for i in sides:
			var t:=TAU*float(i)/sides
			points.append(Vector3(cos(t)*r.y,r.x,sin(t)*r.z+r.w))
	for j in range(rings.size()-1):
		for i in sides:
			var a:=j*sides+i;var b:=j*sides+(i+1)%sides
			var c:=(j+1)*sides+i;var d:=(j+1)*sides+(i+1)%sides
			for k in [a,b,c,b,d,c]:
				st.set_smooth_group(0)
				st.add_vertex(points[k])
	st.index();st.generate_normals()
	return Art.mesh(parent,st.commit(),mat,pos,Vector3.ONE,rot)

# Continuous swept curve for ribs, hood seams and bow limbs.
static func curve(parent:Node3D,pts:Array[Vector3],radius:float,mat:Material,taper:=0.0,sides:=7)->MeshInstance3D:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var vertices:Array[Vector3]=[]
	for j in pts.size():
		var tangent:=(pts[mini(j+1,pts.size()-1)]-pts[maxi(j-1,0)]).normalized()
		var up:=Vector3.UP if absf(tangent.dot(Vector3.UP))<0.90 else Vector3.RIGHT
		var x:=tangent.cross(up).normalized();var z:=tangent.cross(x).normalized()
		var r:=radius*(1.0-taper*float(j)/(pts.size()-1))
		for i in sides:
			var a:=TAU*i/float(sides)
			vertices.append(pts[j]+(x*cos(a)+z*sin(a))*r)
	for j in range(pts.size()-1):
		for i in sides:
			var a:=j*sides+i;var b:=j*sides+(i+1)%sides;var c:=(j+1)*sides+i;var d:=(j+1)*sides+(i+1)%sides
			for k in [a,c,b,b,c,d]:
				st.set_smooth_group(0);st.add_vertex(vertices[k])
	st.index();st.generate_normals()
	return Art.mesh(parent,st.commit(),mat)

# Rigid armour, tapered and faceted with a raised centre ridge.
static func plate(parent:Node3D,pos:Vector3,w:float,h:float,d:float,mat:Material,trim:Material,rot:=Vector3.ZERO)->Node3D:
	var n:=CryptArt.pivot(parent,pos);n.rotation=rot
	var outline:Array[Vector2]=[Vector2(-w*.43,h*.5),Vector2(w*.43,h*.5),Vector2(w*.5,h*.22),Vector2(w*.35,-h*.25),Vector2(0,-h*.5),Vector2(-w*.35,-h*.25),Vector2(-w*.5,h*.22)]
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in outline.size():
		var a2:=outline[i];var b2:=outline[(i+1)%outline.size()]
		var a:=Vector3(a2.x,a2.y,-d*.25)
		var b:=Vector3(b2.x,b2.y,-d*.25)
		var c:=Vector3(0,0,-d)
		CryptArt.triangle(st,a,b,c,Vector3((a.x+b.x)*.8,(a.y+b.y)*.8,-d).normalized())
		CryptArt.triangle(st,a,Vector3(a.x,a.y,d*.18),b,Vector3(a.x,a.y,0).normalized())
		CryptArt.triangle(st,b,Vector3(a.x,a.y,d*.18),Vector3(b.x,b.y,d*.18),Vector3(a.x,a.y,0).normalized())
	Art.mesh(n,st.commit(),mat)
	var pts:Array[Vector3]=[]
	for p in outline:pts.append(Vector3(p.x,p.y,-d*.25-.006))
	pts.append(pts[0]);curve(n,pts,0.008,trim)
	return n

static func sword(parent:Node3D,l:float,steel:Material,edge:Material,brass:Material,grip:Material,heavy:=false)->void:
	var w:=0.13 if heavy else 0.083
	Art.cone(parent,Vector3(0,0.015,0),0.23,0.04,0.04,grip,10)
	for i in 5:Art.cone(parent,Vector3(0,-.084+i*.045,0),.013,.045,.045,brass,9)
	Art.ball(parent,Vector3(0,-.135,0),Vector3(.105,.095,.105),brass,6,10)
	Art.beam(parent,Vector3(-w*2.0,.09,0),Vector3(0,.17,0),.036,brass,.047,6)
	Art.beam(parent,Vector3(0,.17,0),Vector3(w*2.0,.09,0),.047,brass,.036,6)
	# Diamond cross section with distinct cutting edges and fuller.
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sections:Array[Vector2]=[Vector2(.17,w*.85),Vector2(.27,w),Vector2(l*.80+.17,w*.75),Vector2(l+.17,0.002)]
	for j in range(sections.size()-1):
		var a:=sections[j];var b:=sections[j+1]
		for k in 4:
			var t:=float(k)*PI*.5;var u:=float(k+1)*PI*.5
			var p:=Vector3(a.y*cos(t),a.x,sin(t)*.036)
			var q:=Vector3(a.y*cos(u),a.x,sin(u)*.036)
			var r:=Vector3(b.y*cos(t),b.x,sin(t)*.036)
			var s:=Vector3(b.y*cos(u),b.x,sin(u)*.036)
			var normal:=Vector3(cos((t+u)*.5),.04,sin((t+u)*.5)).normalized()
			CryptArt.quad(st,p,q,s,r,normal)
	Art.mesh(parent,st.commit(),steel)
	for side:float in [-1,1]:
		Art.beam(parent,Vector3(w*side,.27,0),Vector3(w*.75*side,l*.80+.17,0),.010,edge,.006,5)
		Art.beam(parent,Vector3(w*.75*side,l*.80+.17,0),Vector3(0,l+.17,0),.006,edge,0.001,5)
	Art.beam(parent,Vector3(0,.29,-.038),Vector3(0,l*.68+.17,-.038),.013,grip,.005,5)

# Batch direct rigid parts per bone/material; keep the animated hierarchy intact.
static func gather_rigid(root:Node3D,node:Node3D,moving:Array[Node3D],groups:Dictionary)->void:
	for child in node.get_children():
		if child is MeshInstance3D and child.mesh and child.material_override:
			var key:int=child.material_override.get_instance_id()
			if not groups.has(key):groups[key]=[]
			groups[key].append(child)
		elif child is Node3D and child not in moving:gather_rigid(root,child,moving,groups)

static func batch_rig(root:Node3D,moving:Array[Node3D])->void:
	# Each animated bone and its rigid descendants are a batch, not one
	# draw call for every rivet, tooth or plate.
	for node in moving:
		var groups:Dictionary={}
		gather_rigid(node,node,moving,groups)
		for group:Array in groups.values():
			if group.size()<2:continue
			var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var mat:Material=group[0].material_override
			for inst:MeshInstance3D in group:
				var local_transform:=node.global_transform.affine_inverse()*inst.global_transform
				for i in inst.mesh.get_surface_count():st.append_from(inst.mesh,i,local_transform)
			Art.mesh(node,st.commit(),mat)
			for inst:MeshInstance3D in group:inst.queue_free()
