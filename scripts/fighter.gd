class_name CryptFighter
extends CharacterBody3D

signal struck(attacker:CryptFighter,style:String)
signal killed(victim:CryptFighter)
signal hurt(victim:CryptFighter,damage:float)
var kind:="hero"
var pattern_index:=0
var phase:=1
var lunge_left:=0.0
var lunge_hit:=false
var attack_target:=Vector3.ZERO
var class_id:="warden"
var attack_speed:=1.0
var guard_time:=0.0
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
var attack_direction:=Vector3.FORWARD
var defense:=0.0
var knock_time:=0.0
var knock_dir:=Vector3.ZERO

func _ready()->void:
	name=kind.capitalize()
	collision_layer=2 if kind=="hero" else 4
	collision_mask=1|4 if kind=="hero" else 1|2|4
	floor_snap_length=0.20
	safe_margin=0.007
	var shape:=CapsuleShape3D.new()
	shape.radius=.55 if is_boss() else .36 if kind=="hound" else .30
	shape.height=2.65 if is_boss() else .88 if kind=="hound" else 1.66
	var c:=CollisionShape3D.new();c.shape=shape;c.position.y=shape.height*0.5
	add_child(c)
	if kind=="hero":
		var spec:=RPGData.data(class_id)
		max_hp=float(spec.hp);damage=float(spec.power);speed=float(spec.speed)
	elif kind=="boss":
		max_hp=290;damage=23;speed=2.5
	elif kind=="fen_boss":
		max_hp=650;damage=32;speed=2.8
	elif kind=="hound":
		max_hp=65;damage=14;speed=5.1
	elif kind=="hexer":
		max_hp=92;damage=13;speed=2.55
	elif kind=="bulwark":
		max_hp=155;damage=20;speed=2.35;defense=3
	elif kind=="archer":
		max_hp=54;damage=12;speed=2.7
	elif kind=="guard":
		max_hp=88;damage=15;speed=2.9
	elif kind!="hero":
		max_hp=54;damage=11;speed=3.25
	hp=max_hp
	if kind=="hound":build_hound()
	else:build_model()
	shadow_disc=CryptArt.soft_shadow(self,1.35 if is_boss() else .95 if kind=="hound" else .8)
	age=randf()*PI
	ai_delay=randf()*0.32

func is_boss()->bool:return kind in ["boss","fen_boss"]

func display_name()->String:
	match kind:
		"ashbound":return "ASHBOUND"
		"guard":return "GRAVE GUARD"
		"archer":return "ASHEN ACOLYTE"
		"boss":return "THE ASHEN KEEPER"
		"hound":return "MIRE HOUND"
		"hexer":return "FEN HEXER"
		"bulwark":return "DROWNED BULWARK"
		"fen_boss":return "VESKAR, THE HOLLOW ROOT"
		_:return kind.to_upper()

func build_hound()->void:
	model=CryptArt.pivot(self)
	var skin:=CharacterArt.forged(Color("#536752"),.05)
	var hide_mat:=Art.mat(Color("#303c36"),.86)
	var bone:=Art.mat(Color("#c6c9a3"),.72)
	var moss:=Art.mat(Color("#859971"),.76)
	var eye:=Art.mat(Color("#b5ed8e"),.42,1.7)
	# Long shoulders, angular haunches, exposed rib armour and a low skull.
	chest=CryptArt.pivot(model,Vector3(0,.64,-.13))
	Art.ball(chest,Vector3(0,.035,0),Vector3(.59,.63,.90),hide_mat,7,12)
	Art.ball(chest,Vector3(0,-.035,.45),Vector3(.44,.43,.54),skin,6,10)
	for j in 5:
		var z:=.12+j*.113
		for side:float in [-1,1]:
			var pts:Array[Vector3]=[Vector3(0,.27,z),Vector3(side*.22,.19,z),Vector3(side*.26,-.04,z),Vector3(side*.12,-.18,z)]
			CharacterArt.curve(chest,pts,.034,bone,.32,6)
		Art.cone(chest,Vector3(0,.35,z),.20,.065,.005,moss,6).rotation.x=-.3
	head=CryptArt.pivot(chest,Vector3(0,.025,-.49))
	Art.ball(head,Vector3(0,.02,-.10),Vector3(.37,.34,.43),skin,6,10)
	Art.ball(head,Vector3(0,-.07,-.30),Vector3(.24,.18,.38),bone,5,9)
	Art.ball(head,Vector3(0,-.105,-.31),Vector3(.23,.055,.32),hide_mat,4,8)
	for side:float in [-1,1]:
		Art.ball(head,Vector3(side*.145,.063,-.20),Vector3(.085,.069,.072),eye,5,8)
		Art.beam(head,Vector3(side*.11,.15,-.02),Vector3(side*.20,.38,.09),.09,skin,.008,6)
		for j in 3:Art.cone(head,Vector3(side*.09,-.10,-.22-j*.09),.13,.025,0.,bone,5).rotation.z=PI
	for z:float in [-.27,.45]:
		for side:float in [-1,1]:
			var leg:=CryptArt.pivot(model,Vector3(side*.22,.63,z))
			var knee:=CryptArt.pivot(leg,Vector3(0,-.29,.07 if z>0 else -.04))
			var foot:=CryptArt.pivot(knee,Vector3(0,-.27,-.08))
			legs.append(leg);knees.append(knee);feet.append(foot)
			Art.beam(leg,Vector3.ZERO,knee.position,.09,skin,.055,7)
			Art.ball(knee,Vector3.ZERO,Vector3(.14,.15,.14),bone,5,8)
			Art.beam(knee,Vector3.ZERO,foot.position,.064,hide_mat,.04,7)
			Art.ball(foot,Vector3(0,-.032,-.035),Vector3(.17,.105,.25),skin,5,9)
			for claw in 3:Art.beam(foot,Vector3((claw-1)*.044,-.03,-.09),Vector3((claw-1)*.044,-.06,-.17),.022,bone,.004,5)
	cloak=CryptArt.pivot(chest,Vector3(0,.03,.69))
	CharacterArt.curve(cloak,[Vector3.ZERO,Vector3(.03,.04,.21),Vector3(.07,.12,.41),Vector3(.12,.20,.57)],.065,skin,.92,7)
	var rig:Array[Node3D]=[model,chest,head,cloak]
	rig.append_array(legs);rig.append_array(knees);rig.append_array(feet)
	CharacterArt.batch_rig(model,rig)

func animate_hound(dt:float,s:float)->void:
	var amp:=clampf(s/5.1,0.,1.)
	animation_phase+=dt*(2.6+s*2.1)
	chest.position.y=.64+sin(animation_phase*2.)*.055*amp
	chest.rotation.x=sin(animation_phase)*.04*amp
	head.rotation.x=-.10+sin(animation_phase*2.)*.06*amp
	cloak.rotation.y=sin(animation_phase)*.25
	for i in 4:
		var phase_offset:=0.0 if i in [0,3] else PI
		var f:=sin(animation_phase+phase_offset)*amp
		legs[i].rotation.x=lerpf(legs[i].rotation.x,f*.78,dt*19.)
		knees[i].rotation.x=lerpf(knees[i].rotation.x,-maxf(0.,f)*.72,dt*20.)
	if attack_time>0 and not strike_done:
		var t:=1.0-attack_time/attack_total
		chest.position.y-=.13*sin(t*PI)
		head.rotation.x=-.22
	if lunge_left>0:
		chest.position.y+=.14
		head.rotation.x=-.18

func build_model()->void:
	var npc:=kind=="npc"
	var is_hero:=kind=="hero" or npc
	var boss:=is_boss()
	var fen:=kind=="fen_boss"
	var guard:=kind in ["guard","bulwark"]
	var archer:=kind in ["archer","hexer"]
	var hexer:=kind=="hexer"
	var mage:=kind=="hero" and class_id=="emberweaver"
	var ranger:=kind=="hero" and class_id=="veilstrider"
	var armored:=is_hero or boss or guard
	var cloth_color:=Color("#765344") if npc else Color("#32636a") if is_hero else (Color("#693a30") if boss else Color("#514740") if guard else Color("#4b5553"))
	if mage:cloth_color=Color("#8e4532")
	if ranger:cloth_color=Color("#596d40")
	if hexer:cloth_color=Color("#506f54")
	if kind=="bulwark":cloth_color=Color("#3a5c59")
	if fen:cloth_color=Color("#3d594e")
	var cloth_mat:=Art.shader("res://shaders/cloth.gdshader");cloth_mat.set_shader_parameter("tint",cloth_color)
	var cloth_dark:=Art.mat(Color("#223437") if is_hero else Color("#272826"))
	var leather:=CharacterArt.forged(Color("#594438") if is_hero else Color("#423429"),0.0)
	var leather_light:=CharacterArt.forged(Color("#93724d") if is_hero else Color("#69513b"),0.05)
	var skin:=Art.mat(Color("#c0a187"))
	var steel:=CharacterArt.forged(Color("#a1b6bf") if is_hero else Color("#8a8678"))
	var iron:=CharacterArt.forged(Color("#50666f") if is_hero else Color("#514a40"))
	var edge:=CharacterArt.forged(Color("#b7c5c6") if is_hero else Color("#958e70"))
	var brass:=CharacterArt.forged(Color("#b48a4d") if is_hero else Color("#a27850"),0.5)
	var bone:=Art.mat(Color("#c6bc9b"),0.68)
	var bone_dark:=Art.mat(Color("#86765e"))
	var abyss:=Art.mat(Color("#151619"))
	var eye:=Art.mat(Color("#b5e6a0") if fen or hexer else Color("#e1a35d") if not boss else Color("#ec6253"),0.8,1.6)
	model=CryptArt.pivot(self)
	if boss:model.scale=Vector3.ONE*(1.86 if fen else 1.62)
	if kind=="bulwark":model.scale=Vector3(1.17,1.14,1.17)
	if hexer:model.scale=Vector3(.92,1.11,.92)
	original_scale=model.scale
	hips=CryptArt.pivot(model,Vector3(0,0.82,0))
	chest=CryptArt.pivot(hips,Vector3(0,0.08,0))
	CharacterArt.formed(hips,Vector3.ZERO,[Vector4(-.13,.18,.12,0),Vector4(-.08,.23,.14,0),Vector4(.06,.21,.13,0),Vector4(.12,.16,.11,0)],leather if armored else bone)
	if armored:
		CharacterArt.formed(chest,Vector3.ZERO,[Vector4(-.05,.16,.12,0),Vector4(.08,.19,.145,.005),Vector4(.24,.28,.18,.015),Vector4(.37,.27,.17,.012),Vector4(.43,.17,.115,0),Vector4(.46,.10,.085,0)],cloth_mat,16)
		var cuirass:=CharacterArt.plate(chest,Vector3(0,.26,-.145),.34 if mage else .40 if ranger else .61 if boss else .48,.28 if mage else .37,.065 if mage or ranger else .095,iron,brass)
		CharacterArt.plate(cuirass,Vector3(0,-.04,-.09),.19,.25,.036,steel,edge)
		for j in range(1 if mage else 2 if ranger else 3):
			CharacterArt.plate(chest,Vector3(0,.075-j*.055,-.145),.31+j*.015,.10,.05,iron,edge)
		for side:float in [-1,1]:
			if not mage:CharacterArt.plate(hips,Vector3(side*.17,-.17,-.06),.15 if ranger else .22,.26 if ranger else .32,.06,iron,brass,Vector3(-.09,side*.35,side*.13))
			Art.beam(chest,Vector3(side*.21,.39,.15),Vector3(side*.13,.09,.14),.027,leather,.024,5)
			Art.ball(chest,Vector3(side*.19,.36,-.22),Vector3(.075,.075,.04),brass,6,10)
		Art.beam(chest,Vector3(-.22,.43,-.18),Vector3(.17,.01,-.19),.034,leather_light,.026,5)
		# Long split textile panels under hip armour.
		for side:float in [-1,1]:
			CharacterArt.formed(hips,Vector3(side*.13,-.12,.025),[Vector4(-.55 if mage else -.38,.14 if mage else .11,.055,.015),Vector4(-.15,.14,.085,.006),Vector4(.04,.13,.09,0)],cloth_mat,10,Vector3(.08,0,side*.08))
	else:
		Art.beam(chest,Vector3(0,-.055,.025),Vector3(0,.44,.035),.047,bone_dark,.053,8)
		for j in 6:
			var y:=.065+float(j)*.054
			var w:=.20-absf(2.7-j)*.025
			for side:float in [-1,1]:
				var pts:Array[Vector3]=[Vector3(side*.025,y,.065),Vector3(side*w*.72,y+.023,.065),Vector3(side*w,y-.01,-.012),Vector3(side*w*.66,y-.03,-.105),Vector3(side*.045,y-.016,-.112)]
				CharacterArt.curve(chest,pts,.020,bone,.22)
		Art.beam(chest,Vector3(0,.07,-.112),Vector3(0,.38,-.13),.029,bone,.022,7)
		Art.beam(chest,Vector3(-.22,.39,.005),Vector3(.22,.39,.005),.042,bone,.032,8)
		for side:float in [-1,1]:
			CharacterArt.plate(chest,Vector3(side*.145,.30,.08),.17,.22,.045,bone_dark,bone)
		# Ragged sash; visible exposed ribs distinguish light enemies.
		Art.beam(chest,Vector3(-.2,.31,-.11),Vector3(.17,.03,-.12),.043,cloth_mat,.025,6)
	CharacterArt.formed(hips,Vector3.ZERO,[Vector4(.043,.237,.145,0),Vector4(.10,.239,.148,0),Vector4(.12,.225,.143,0)],leather_light,16)
	CryptArt.block(hips,Vector3(0,.085,-.16),Vector3(.13,.105,.055),brass)
	CryptArt.block(hips,Vector3(0,.085,-.196),Vector3(.07,.057,.02),cloth_dark)
	CryptArt.block(hips,Vector3(.24,-.025,.05),Vector3(.16,.22,.16),leather,Vector3(.12,0,.12))
	for side:float in [-1,1]:
		Art.ball(hips,Vector3(side*.09,.084,-.15),Vector3(.035,.035,.025),brass,4,7)
	head=CryptArt.pivot(chest,Vector3(0,.46,0))
	Art.cone(head,Vector3(0,.02,0),.12,.075,.066,skin if is_hero else bone,10)
	if is_hero:
		# Fitted hood with an angular silhouette and open face under brim.
		CharacterArt.formed(head,Vector3(0,.15,.035),[Vector4(-.16,.09,.075,.00),Vector4(-.105,.16,.14,.00),Vector4(.025,.178,.17,.01),Vector4(.14,.147,.145,.028),Vector4(.215,.056,.077,.058),Vector4(.23,.001,.001,.09)],cloth_mat,18)
		Art.ball(head,Vector3(0,.125,-.075),Vector3(.245,.30,.12),abyss,9,15)
		CharacterArt.formed(head,Vector3(0,.12,-.11),[Vector4(-.12,.014,.025,-.012),Vector4(-.065,.078,.056,-.025),Vector4(.005,.097,.067,-.011),Vector4(.08,.083,.072,.009),Vector4(.125,.045,.04,.022)],skin,12)
		Art.ball(head,Vector3(0,.24,-.175),Vector3(.31,.13,.14),cloth_dark,7,14)
		for side:float in [-1,1]:
			var rim:Array[Vector3]=[Vector3(0,.30,-.16),Vector3(side*.115,.265,-.17),Vector3(side*.14,.15,-.16),Vector3(side*.105,.028,-.125)]
			CharacterArt.curve(head,rim,.024,cloth_mat,.20)
			Art.beam(head,Vector3(side*.044,.165,-.187),Vector3(side*.085,.17,-.18),.011,leather,.009,5)
			Art.ball(head,Vector3(side*.051,.143,-.177),Vector3(.035,.018,.018),abyss,5,8)
		Art.ball(head,Vector3(0,.10,-.188),Vector3(.04,.055,.039),skin,5,8)
		Art.ball(head,Vector3(0,.025,-.16),Vector3(.093,.023,.05),leather,5,9)
		CharacterArt.formed(chest,Vector3(0,.42,0),[Vector4(-.075,.21,.16,0),Vector4(0,.19,.145,0),Vector4(.08,.10,.10,0)],cloth_mat,16)
	else:
		# A hollow brow, angular jaws, separate teeth and visible cheek bones.
		CharacterArt.formed(head,Vector3(0,.14,.018),[Vector4(-.09,.078,.078,-.025),Vector4(-.035,.13,.115,0),Vector4(.065,.14,.14,.012),Vector4(.145,.103,.12,.018),Vector4(.17,.035,.05,.012),Vector4(.174,.001,.001,.012)],bone,16)
		Art.ball(head,Vector3(0,.049,-.08),Vector3(.17,.09,.15),bone_dark,6,10)
		for side:float in [-1,1]:
			Art.ball(head,Vector3(side*.059,.153,-.118),Vector3(.095,.092,.058),abyss,7,12)
			Art.beam(head,Vector3(side*.013,.198,-.138),Vector3(side*.114,.211,-.101),.025,bone,.018,7)
			Art.ball(head,Vector3(side*.060,.15,-.153),Vector3(.036,.025,.02),eye,5,8)
			Art.beam(head,Vector3(side*.11,.118,-.10),Vector3(side*.08,.063,-.13),.029,bone,.017,7)
			Art.beam(head,Vector3(side*.10,.065,-.055),Vector3(side*.063,-.006,-.107),.023,bone,.015)
		Art.ball(head,Vector3(0,.095,-.132),Vector3(.056,.068,.031),abyss,5,9)
		for i in 6:
			var x:float=(i-2.5)*.022
			CryptArt.block(head,Vector3(x,.040,-.157),Vector3(.019,.039,.022),bone)
			CryptArt.block(head,Vector3(x,.005,-.139),Vector3(.018,.026,.021),bone)
		if boss or guard:
			CharacterArt.formed(head,Vector3(0,.2,.022),[Vector4(-.035,.154,.153,0),Vector4(.02,.169,.15,0),Vector4(.12,.137,.13,.025),Vector4(.17,.048,.055,.015)],iron,12)
			for side:float in [-1,1]:
				CharacterArt.plate(head,Vector3(side*.13,.106,-.03),.12,.20,.05,iron,brass,Vector3(0,side*.75,0))
				if boss:
					var horn:Array[Vector3]=[Vector3(side*.14,.24,0),Vector3(side*.23,.30,.015),Vector3(side*.29,.43,.03),Vector3(side*.26,.54,.04)]
					CharacterArt.curve(head,horn,.063,brass,.97,9)
			if boss:CharacterArt.plate(head,Vector3(0,.26,-.148),.12,.19,.06,brass,edge)
			if fen:
				for side:float in [-1,1]:
					for j in range(3):
						var pt:=Vector3(side*(.23+j*.025),.29+j*.085,.035)
						Art.beam(head,pt,pt+Vector3(side*(.23-j*.04),.20+j*.04,.04-j*.04),.036,bone,.004,6)
				Art.ball(chest,Vector3(0,.24,-.27),Vector3(.16,.24,.11),eye,5,8)
		elif archer:
			CharacterArt.formed(head,Vector3(0,.2,.06),[Vector4(-.09,.16,.14,0),Vector4(.06,.17,.15,0),Vector4(.17,.115,.10,.07),Vector4(.20,.002,.002,.05)],cloth_mat,16)
	if mage:
		var rune:=Art.mat(Color("#f3a660"),.45,.85)
		Art.ball(chest,Vector3(0,.28,-.25),Vector3(.15,.19,.08),rune,5,8)
		var circlet:Array[Vector3]=[Vector3(-.13,.23,-.16),Vector3(-.06,.29,-.21),Vector3(0,.32,-.23),Vector3(.06,.29,-.21),Vector3(.13,.23,-.16)]
		CharacterArt.curve(head,circlet,.017,brass,.9,6)
		Art.ball(head,Vector3(0,.29,-.235),Vector3(.05,.075,.035),rune,5,8)
	if ranger:
		Art.ball(head,Vector3(0,.025,-.15),Vector3(.22,.16,.115),cloth_dark,8,12)
		var quiver:=CryptArt.pivot(chest,Vector3(.21,.19,.21))
		quiver.rotation.z=-.42
		Art.cone(quiver,Vector3.ZERO,.55,.084,.12,leather,10)
		Art.cone(quiver,Vector3(0,.24,0),.07,.13,.13,brass,10)
		for j in 4:
			var x:float=(j-1.5)*.043
			Art.beam(quiver,Vector3(x,.12,0),Vector3(x,.52+float(j%2)*.065,0),.014,edge,.012,5)
			Art.beam(quiver,Vector3(x,.43,0),Vector3(x,.54,.037),.026,cloth_mat,.008,5)
	if hexer:
		for side:float in [-1,1]:
			Art.beam(head,Vector3(side*.12,.25,.06),Vector3(side*.20,.40,.10),.045,bone,.004,6)
		Art.ball(head,Vector3(0,.09,-.14),Vector3(.16,.12,.055),cloth_mat,6,10)
	cloak=CryptArt.pivot(chest,Vector3(0,.37,.16))
	if is_hero or boss or guard or archer:
		Art.mesh(cloak,cape_mesh(),cloth_mat)
		for side:float in [-1,1]:
			var trim_pts:Array[Vector3]=[Vector3(side*.23,-.025,.1),Vector3(side*.25,-.27,.15),Vector3(side*.3,-.51,.19),Vector3(side*.32,-.76,.22)]
			CharacterArt.curve(cloak,trim_pts,.011,brass if armored else leather_light,.12)
	for side:float in [-1,1]:
		var leg:=CryptArt.pivot(hips,Vector3(side*.125,-.01,0))
		var knee:=CryptArt.pivot(leg,Vector3(0,-.36,0))
		var foot:=CryptArt.pivot(knee,Vector3(0,-.375,-.04))
		legs.append(leg);knees.append(knee);feet.append(foot)
		if armored:
			CharacterArt.formed(leg,Vector3.ZERO,[Vector4(-.35,.064,.065,0),Vector4(-.24,.081,.084,.01),Vector4(-.09,.11,.103,0),Vector4(.00,.106,.10,0)],leather)
			CharacterArt.plate(leg,Vector3(0,-.17,-.07),.17,.25,.055,iron,edge)
			CharacterArt.plate(knee,Vector3(0,-.005,-.082),.19,.18,.065,steel,brass)
			CharacterArt.formed(knee,Vector3.ZERO,[Vector4(-.35,.078,.079,0),Vector4(-.25,.09,.087,0),Vector4(-.07,.077,.083,0)],leather,12)
			CharacterArt.plate(knee,Vector3(0,-.19,-.072),.16,.27,.055,iron,edge)
		else:
			Art.beam(leg,Vector3(0,-.03,0),Vector3(0,-.34,0),.048,bone,.049,9)
			Art.ball(knee,Vector3(0,0,0),Vector3(.13,.14,.13),bone,6,10)
			for i in [-1,1]:Art.beam(knee,Vector3(i*.029,-.04,0),Vector3(i*.021,-.32,0),.026,bone,.025,7)
			Art.cone(knee,Vector3(0,-.24,0),.075,.078,.071,cloth_mat,10)
		CryptArt.block(foot,Vector3(0,-.035,-.015),Vector3(.19,.08,.30),cloth_dark)
		CharacterArt.formed(foot,Vector3(0,.01,-.036),[Vector4(-.04,.095,.145,-.02),Vector4(.015,.092,.143,-.02),Vector4(.07,.068,.106,.012)],leather if armored else bone,12)
		if armored:CharacterArt.plate(foot,Vector3(0,.022,-.128),.17,.09,.045,iron,edge,Vector3(-.45,0,0))
		var arm:=CryptArt.pivot(chest,Vector3(side*.275,.36,0))
		var elbow:=CryptArt.pivot(arm,Vector3(0,-.265,0))
		arms.append(arm);elbows.append(elbow)
		Art.ball(arm,Vector3(0,-.035,0),Vector3(.21,.20,.22),cloth_mat if armored else bone,8,14)
		if armored:
			for j in (1 if mage else 2 if ranger else 3):
				CharacterArt.plate(arm,Vector3(side*.045,-.015-j*.059,-.079),.28-j*.035,.15,.085,iron,brass,Vector3(.12,side*.36,side*.14))
			if boss:Art.beam(arm,Vector3(side*.07,.05,0),Vector3(side*.24,.20,0),.07,steel,0.002,6)
		Art.cone(arm,Vector3(0,-.16,0),.23,.06,.079,leather if armored else bone,10)
		Art.ball(elbow,Vector3(0,0,0),Vector3(.13,.13,.13),leather if armored else bone,5,10)
		if armored:
			CharacterArt.formed(elbow,Vector3.ZERO,[Vector4(-.23,.067,.073,0),Vector4(-.12,.085,.083,0),Vector4(-.02,.065,.065,0)],leather,10)
			CharacterArt.plate(elbow,Vector3(0,-.13,-.067),.16,.21,.055,iron,brass)
		else:
			for i in [-1,1]:Art.beam(elbow,Vector3(i*.024,-.018,0),Vector3(i*.019,-.20,0),.023,bone,.022,7)
		Art.ball(elbow,Vector3(0,-.245,0),Vector3(.125,.15,.12),leather if armored else bone,6,12)
		for j in 3:Art.ball(elbow,Vector3(-.037+j*.037,-.263,-.047),Vector3(.038,.065,.043),iron if armored else bone,4,8)
		if side>0:
			blade=CryptArt.pivot(elbow,Vector3(0,-.25,-.035))
			blade.rotation.x=-PI/2.0
			if npc:
				Art.beam(blade,Vector3(0,-.65,0),Vector3(0,.75,0),.047,leather,.039,8)
				Art.ball(blade,Vector3(0,.78,0),Vector3(.12,.14,.12),brass,5,8)
			elif archer or mage:
				# Rune staff: held by its centre and cast from the glowing head.
				Art.beam(blade,Vector3(0,-.45,0),Vector3(0,.66,0),.041,leather,.045,8)
				for k in 4:Art.cone(blade,Vector3(0,.40+k*.05,0),.026,.053,.053,brass,8)
				var p:Array[Vector3]=[Vector3(-.06,.65,0),Vector3(-.17,.79,0),Vector3(-.09,.94,0),Vector3(0,1.0,0),Vector3(.09,.94,0),Vector3(.17,.79,0),Vector3(.06,.65,0)]
				CharacterArt.curve(blade,p,.037,iron,.05,7)
				Art.ball(blade,Vector3(0,.83,0),Vector3(.13,.19,.13),eye,5,8)
			elif fen:
				# Long hooked root-scepter with a green relic core.
				Art.beam(blade,Vector3(0,-.39,0),Vector3(0,1.17,0),.075,leather,.052,9)
				for side_value:float in [-1,1]:
					var hook:Array[Vector3]=[Vector3(0,.87,0),Vector3(side_value*.22,1.09,0),Vector3(side_value*.26,1.33,0),Vector3(side_value*.13,1.48,0)]
					CharacterArt.curve(blade,hook,.065,brass,.85,8)
				Art.ball(blade,Vector3(0,1.23,0),Vector3(.29,.42,.29),eye,5,8)
			elif ranger:
				var bow_points:Array[Vector3]=[Vector3(0,-.73,-.14),Vector3(0,-.50,.10),Vector3(0,-.22,.16),Vector3.ZERO,Vector3(0,.22,.16),Vector3(0,.50,.10),Vector3(0,.73,-.14)]
				CharacterArt.curve(blade,bow_points,.043,leather_light,.5,8)
				Art.beam(blade,bow_points[0],bow_points[-1],.009,edge,.009,5)
				Art.beam(blade,Vector3(0,-.12,0),Vector3(0,.12,0),.053,iron,.053,8)
			else:CharacterArt.sword(blade,1.04 if is_hero else 1.28 if boss else .78,steel,edge,brass,leather,boss)
		elif guard or boss or (kind=="hero" and class_id=="warden"):
			var shield:=CryptArt.pivot(elbow,Vector3(-.06,-.115,-.10));shield.rotation.y=.25
			CharacterArt.plate(shield,Vector3.ZERO,.42 if guard else .46,.60,.15,iron,brass)
			CharacterArt.plate(shield,Vector3(0,.02,-.115),.16,.36,.055,steel,edge)
			for x:float in [-.13,.13]:Art.ball(shield,Vector3(x,.18,-.09),Vector3(.065,.065,.06),brass,5,8)
	var rig:Array[Node3D]=[model,hips,chest,head,cloak,blade]
	rig.append_array(arms);rig.append_array(elbows);rig.append_array(legs);rig.append_array(knees);rig.append_array(feet)
	CharacterArt.batch_rig(model,rig)

func cape_mesh()->ArrayMesh:
	var v:=PackedVector3Array();var uv:=PackedVector2Array()
	var pts:Array[Vector3]=[]
	for j in 7:
		var f:=float(j)/6.0
		for i in 7:
			var u:=float(i)/6.0
			var x:=(u-0.5)*(0.47+0.18*f)
			pts.append(Vector3(x,-f*(0.82-0.06*cos(u*TAU*2)),0.10+0.12*f+cos(u*TAU*2)*0.052*f))
	for j in 6:
		for i in 6:
			for k:int in [j*7+i,j*7+i+1,(j+1)*7+i,j*7+i+1,(j+1)*7+i+1,(j+1)*7+i]:
				v.append(pts[k]);uv.append(Vector2(float(k%7)/6.0,float(k/7)/6.0))
	return Art.mesh_from_triangles(v,PackedColorArray(),uv)

func attack(style:="slash",direction:=Vector3.ZERO)->bool:
	if dead or not enabled or attack_cooldown>0 or dodge_time>0: return false
	if direction.length_squared()>0.05:facing=direction.normalized()
	attack_style=style
	attack_direction=facing
	attack_total=0.46 if style=="slash" else (0.66 if style=="cleave" else 0.9)
	if kind=="hero":attack_total/=attack_speed
	if is_boss():attack_total=1.18 if style in ["rush","rot","storm"] else 1.02
	if kind=="hound" and style=="rush":attack_total=.80
	if kind=="hexer" and style=="hex":attack_total=1.12
	if kind=="bulwark" and style=="slam":attack_total=.98
	attack_time=attack_total
	attack_cooldown=attack_total+0.05
	strike_done=false
	combo=(combo+1)%3
	return true

func dodge(dir:Vector3)->bool:
	if dead or dodge_time>0 or (attack_time>0 and not strike_done):return false
	attack_time=0;strike_done=true;attack_cooldown=minf(attack_cooldown,.13)
	if dir.length_squared()>0.03:facing=dir.normalized()
	dodge_time=0.31;invulnerable=0.39;return true

func receive_hit(amount:float,source:Vector3)->bool:
	if dead or invulnerable>0:return false
	amount=amount*(100.0/(100.0+defense*5.0))
	if kind=="bulwark" and attack_time<=0:
		var incoming:=source-global_position;incoming.y=0.
		if incoming.length_squared()>.01 and incoming.normalized().dot(facing)>.29:amount*=.50
	if guard_time>0:amount*=.55
	hp=maxf(0,hp-amount)
	hurt_time=0.19
	if kind not in ["hero","boss","fen_boss","npc","bulwark"]:
		knock_dir=(global_position-source);knock_dir.y=0.;knock_dir=knock_dir.normalized()
		knock_time=.13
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
	if hitstop>0:
		hitstop=maxf(0.0,hitstop-dt)
		return
	guard_time=maxf(0,guard_time-dt)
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
	if attack_time>0:
		if kind=="hero":
			var progress:=1.0-attack_time/attack_total
			var speed_factor:=(0.65 if class_id!="warden" else 0.38) if attack_style=="slash" else 0.25
			if progress>0.46:speed_factor=lerpf(speed_factor,1.0,smoothstep(0.46,0.94,progress))
			move_dir*=speed_factor
			facing=attack_direction
		else:move_dir=Vector3.ZERO
	if lunge_left>0:
		lunge_left=maxf(0.0,lunge_left-dt);move_dir=attack_direction*(12.0/speed);facing=attack_direction
	elif dodge_time>0:
		move_dir=facing*2.55
	elif attack_time<=0 and move_dir.length_squared()>0.012:
		facing=move_dir.normalized()
	if knock_time>0.0:
		knock_time=maxf(0.,knock_time-dt)
		move_dir=move_dir*.45+knock_dir*knock_time*3.0
	velocity.x=move_toward(velocity.x,move_dir.x*speed,dt*(250.0 if lunge_left>0 else 44.0))
	velocity.z=move_toward(velocity.z,move_dir.z*speed,dt*(250.0 if lunge_left>0 else 44.0))
	velocity.y=-0.6
	move_and_slide()
	model.rotation.y=lerp_angle(model.rotation.y,atan2(-facing.x,-facing.z),1.0-exp(-dt*18.0))
	animate(dt,Vector2(velocity.x,velocity.z).length())

func animate(dt:float,s:float)->void:
	if kind=="hound":animate_hound(dt,s);return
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
		if attack_style in ["cleave","slam","rush","storm"]:
			chest.rotation.x=-0.21*sin(t*PI)
			arms[1].rotation.x=lerpf(-2.55,-0.35,swing)
			arms[1].rotation.z=-0.45-0.65*sin(swing*PI)
			arms[0].rotation.x=-1.15+0.6*swing
		elif attack_style in ["shot","fan","hex","rot"]:
			chest.rotation.y=-0.28
			arms[1].rotation=Vector3(-1.72+0.8*swing,0.0,-0.26)
			elbows[1].rotation.x=-0.6
		if kind=="hero" and class_id!="warden":
			chest.rotation.y=-.25 if class_id=="emberweaver" else -.65
			arms[1].rotation=Vector3(-1.5+0.48*swing,0,-.28)
			elbows[1].rotation.x=-.34
			arms[0].rotation=Vector3(-1.15,-.35,.28)
			if blade:blade.rotation.x=0.0 if class_id=="veilstrider" else -.35
		elif blade:blade.rotation.x=-PI/2.0+sin(swing*PI)*0.35
	else: chest.rotation.y=lerpf(chest.rotation.y,0.0,dt*13)
	if dodge_time>0:
		chest.rotation.x=-0.55
		hips.position.y-=0.10
	if cloak:
		cloak.rotation.x=lerpf(cloak.rotation.x,-0.08-0.62*amp,dt*9)
		cloak.rotation.z=wave*0.07*amp
	if hurt_time>0:
		chest.rotation.z+=sin(hurt_time*20.0)*0.18
		chest.rotation.x+=sin(hurt_time/.19*PI)*.21
