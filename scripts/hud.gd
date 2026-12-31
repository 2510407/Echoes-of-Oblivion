class_name CryptHUD
extends Control

signal command(name:String)
var mode:="title"
var touch_mode:=false
var joy_id:=-1
var joy_origin:=Vector2.ZERO
var joy_pos:=Vector2.ZERO
var joystick:=Vector2.ZERO
var hp:=100.0
var hp_max:=100.0
var essence:=60.0
var essence_max:=60.0
var xp:=0
var xp_next:=40
var level:=1
var coins:=0
var potions:=3
var objective:="Explore the Ashen Crypt"
var subtitle:="Descend into the forgotten vault."
var toast_text:=""
var toast_timer:=0.0
var boss_hp:=0.0
var boss_max:=0.0
var boss_name:=""
var room_index:=0
var cooldown:=0.0
var cleave_cd:=0.0
var dodge_cd:=0.0
var inventory_open:=false
var items:Array[Dictionary]=[]
var equipment:Dictionary={}
var kills:=0
var font:Font
var serif:Font
var active_buttons:Dictionary={}
var message:=""

const INK:=Color("#e5dfd0")
const GOLD:=Color("#c9b083")
const TEAL:=Color("#79c0b6")
const DARK:=Color("#141c1e")
const MUTE:=Color("#a4adab")
const RED:=Color("#ae514e")
const MANA:=Color("#458e9c")

func _ready()->void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	touch_mode=DisplayServer.is_touchscreen_available()
	font=ThemeDB.fallback_font
	var sf:=SystemFont.new()
	sf.font_names=PackedStringArray(["Georgia","Noto Serif","DejaVu Serif","serif"])
	serif=sf

func notify(txt:String)->void:toast_text=txt;toast_timer=3.6

func _process(dt:float)->void:
	toast_timer=maxf(0,toast_timer-dt)
	queue_redraw()

func panel(r:Rect2,fill:Color,edge:Color=Color("#514a3e"),radius:=5)->void:
	var box:=StyleBoxFlat.new()
	box.bg_color=fill;box.border_color=edge
	box.set_border_width_all(1);box.set_corner_radius_all(radius)
	draw_style_box(box,r)

func text_at(txt:String,p:Vector2,sz:=16,col:=INK,center:=false,face:Font=null)->void:
	var f:=font if face==null else face
	var x:=p.x
	if center: x-=f.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x/2.0
	draw_string(f,Vector2(x+1,p.y+2),txt,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,Color(0,0,0,0.65))
	draw_string(f,Vector2(x,p.y),txt,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,col)

func rule(a:Vector2,b:Vector2,c:Color=GOLD)->void:draw_line(a,b,c,1.0,true)

func bar(r:Rect2,value:float,maxv:float,c:Color,label_text:String)->void:
	panel(r,Color(0.02,0.035,0.04,0.87),Color(0.61,0.53,0.41,0.72),3)
	var inside:=r.grow(-3)
	inside.size.x*=clampf(value/maxf(maxv,0.001),0.0,1.0)
	if inside.size.x>0:
		draw_rect(inside,c)
		draw_rect(Rect2(inside.position,Vector2(inside.size.x,2)),c.lightened(0.22))
	if label_text!="":text_at(label_text,Vector2(r.get_center().x,r.position.y-5),12,INK,true)

func button(key:String,r:Rect2,txt:String,accent:=false)->void:
	active_buttons[key]=r
	var bg:=Color(0.11,0.20,0.20,0.96) if accent else Color(0.04,0.075,0.08,0.94)
	panel(r,bg,GOLD if accent else Color("#676052"),3)
	text_at(txt,r.get_center()+Vector2(0,6),17,GOLD if accent else INK,true)

func icon(name:String,center:Vector2,s:float,color:Color)->void:
	match name:
		"slash":
			draw_line(center+Vector2(-s*.32,s*.31),center+Vector2(s*.30,-s*.31),color,3,true)
			draw_line(center+Vector2(-s*.38,s*.08),center+Vector2(-s*.08,s*.38),color,2,true)
			draw_line(center+Vector2(s*.2,-s*.30),center+Vector2(s*.33,-s*.42),color,3,true)
		"cleave":
			draw_arc(center,s*.30,PI*.12,PI*1.47,24,color,4,true)
			draw_arc(center,s*.19,PI*.22,PI*1.32,20,color,2,true)
			draw_line(center,center+Vector2(s*.23,-s*.23),color,2,true)
		"dodge":
			for i in 3:
				var p:=center+Vector2(-s*.24+i*s*.16,0)
				draw_line(p+Vector2(-s*.05,-s*.20),p+Vector2(s*.12,0),color,3,true)
				draw_line(p+Vector2(s*.12,0),p+Vector2(-s*.05,s*.20),color,3,true)
		"potion":
			draw_arc(center+Vector2(0,s*.095),s*.22,-PI*.35,PI*1.35,26,color,2,true)
			draw_line(center+Vector2(-s*.105,-s*.10),center+Vector2(-s*.075,-s*.33),color,2,true)
			draw_line(center+Vector2(s*.105,-s*.10),center+Vector2(s*.075,-s*.33),color,2,true)
			draw_line(center+Vector2(-s*.12,-s*.33),center+Vector2(s*.12,-s*.33),color,3,true)
			draw_line(center+Vector2(-s*.18,s*.12),center+Vector2(s*.18,s*.12),color,2,true)
		"inventory":
			draw_rect(Rect2(center-Vector2(s*.20,s*.20),Vector2(s*.40,s*.40)),color,false,2)
			rule(center+Vector2(-s*.20,0),center+Vector2(s*.20,0),color)
			rule(center+Vector2(0,-s*.20),center+Vector2(0,s*.20),color)
		_:
			draw_circle(center,s*.12,color)

func skill(key:String,r:Rect2,txt:String,cd:float,color:Color,shortcut:String)->void:
	active_buttons[key]=r
	panel(r,Color(0.028,0.047,0.05,0.89),Color("#8a795d") if cd<=0 else Color("#4b5453"),5)
	var c:=r.get_center()
	icon(key,c+Vector2(0,-4),minf(r.size.x,r.size.y)*0.77,color if cd<=0 else color.darkened(0.6))
	if cd>0:
		draw_rect(Rect2(r.position,Vector2(r.size.x,r.size.y*clampf(cd/2.5,0,1))),Color(0.0,0.01,0.015,0.50))
		text_at("%.1f"%cd,c+Vector2(0,5),17,INK,true)
	else:text_at(txt,Vector2(c.x,r.end.y-6),10,MUTE,true)
	if shortcut!="":text_at(shortcut,r.position+Vector2(6,13),10,GOLD)

func _draw()->void:
	var wh:=size
	if wh.x<1:return
	active_buttons.clear()
	if mode=="title":
		draw_rect(Rect2(Vector2.ZERO,wh),Color(0.009,0.016,0.020,0.48))
		for i in 24:
			var a:=0.58*pow(1.0-float(i)/24.0,2)
			draw_rect(Rect2(i*wh.x/48.0,0,wh.x/48.0+1,wh.y),Color(0.01,0.022,0.027,a))
		var x:=wh.x*0.5
		text_at("E C H O E S   O F",Vector2(x,wh.y*0.28),30,GOLD,true,serif)
		text_at("O B L I V I O N",Vector2(x,wh.y*0.28+76),65,INK,true,serif)
		rule(Vector2(x-165,wh.y*0.28+100),Vector2(x+165,wh.y*0.28+100),Color("#9b885e"))
		text_at("THE ASHEN CRYPT",Vector2(x,wh.y*0.28+130),17,GOLD,true)
		text_at("The world has forgotten your name.",Vector2(x,wh.y*0.28+165),16,MUTE,true)
		button("start",Rect2(x-165,wh.y*0.68,330,55),"DESCEND",true)
		text_at("ARPG PROTOTYPE   /   v0.3.0",Vector2(x,wh.y-30),12,MUTE,true)
		return
	if mode=="dead" or mode=="victory":
		draw_rect(Rect2(Vector2.ZERO,wh),Color(0.005,0.015,0.019,0.75))
		var x:=wh.x*0.5
		text_at("THE CRYPT REMEMBERS" if mode=="victory" else "YOU WERE FORGOTTEN",Vector2(x,wh.y*0.39),43,GOLD,true,serif)
		text_at("Enemies defeated: %d    |    Level %d"%[kills,level],Vector2(x,wh.y*0.48),18,INK,true)
		button("restart",Rect2(x-145,wh.y*0.61,290,49),"RESTART DESCENT",true)
		return
	# Compact top vignette: no large rectangular obstruction.
	for i in 10:
		draw_rect(Rect2(0,i*9,wh.x,9),Color(0.01,0.018,0.022,0.035*(10-i)))
	text_at("A S H E N   C R Y P T",Vector2(26,31),15,GOLD)
	text_at("LEVEL %d   /   %d ASH"%[level,coins],Vector2(26,53),12,MUTE)
	var rx:=wh.x-27
	var ow:=font.get_string_size(objective,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x
	text_at(objective,Vector2(rx-ow,31),17,GOLD)
	var sw:=font.get_string_size(subtitle,HORIZONTAL_ALIGNMENT_LEFT,-1,13).x
	text_at(subtitle,Vector2(rx-sw,52),13,INK)
	for i in 3:
		var p:=Vector2(rx-51+i*25,71)
		draw_circle(p,5.2,GOLD if i<=room_index else Color("#586563"))
		if i<2:rule(p+Vector2(6,0),p+Vector2(19,0),Color("#767765"))
	if boss_max>0:
		var r:=Rect2(wh.x*0.5-200,83,400,12)
		bar(r,boss_hp,boss_max,RED,boss_name)
	if toast_timer>0:
		var w:=minf(500,font.get_string_size(toast_text,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+38)
		panel(Rect2(wh.x/2-w/2,117,w,36),Color(0.025,0.055,0.058,0.78),Color(0.58,0.55,0.41,0.5))
		text_at(toast_text,Vector2(wh.x/2,140),15,TEAL,true)
	var base:=wh.y-31
	bar(Rect2(27,base-27,211,14),hp,hp_max,RED,"%d / %d"%[ceili(hp),ceili(hp_max)])
	bar(Rect2(27,base-7,211,10),essence,essence_max,MANA,"")
	bar(Rect2(27,base+9,211,4),xp,xp_next,GOLD,"")
	if touch_mode:
		var jcenter:=Vector2(118,wh.y-151) if joy_id<0 else joy_origin
		draw_circle(jcenter,54,Color(0.02,0.05,0.06,0.48))
		draw_arc(jcenter,54,0,TAU,48,Color(0.72,0.72,0.62,0.60),2,true)
		draw_circle(jcenter+(Vector2.ZERO if joy_id<0 else joystick*35),23,Color(0.39,0.63,0.62,0.50))
		var r:=wh.x-86
		skill("slash",Rect2(r-6,wh.y-116,72,72),"ATTACK",cooldown,Color("#e5c08d"),"")
		skill("cleave",Rect2(r-89,wh.y-159,66,66),"CLEAVE",cleave_cd,Color("#f4b066"),"")
		skill("dodge",Rect2(r-162,wh.y-94,63,63),"EVADE",dodge_cd,TEAL,"")
		skill("potion",Rect2(r-8,wh.y-191,62,62),str(potions),0,Color("#dc8781"),"")
		skill("inventory",Rect2(wh.x-63,wh.y-252,43,43),"BAG",0,GOLD,"")
	else:
		var x:=wh.x*0.5-132
		skill("slash",Rect2(x,wh.y-83,60,61),"ATTACK",cooldown,Color("#e5c08d"),"LMB")
		skill("cleave",Rect2(x+68,wh.y-83,60,61),"CLEAVE",cleave_cd,Color("#f5a765"),"Q")
		skill("dodge",Rect2(x+136,wh.y-83,60,61),"EVADE",dodge_cd,TEAL,"SHIFT")
		skill("potion",Rect2(x+204,wh.y-83,60,61),str(potions),0,Color("#db8680"),"R")
		skill("inventory",Rect2(wh.x-75,wh.y-75,50,50),"BAG",0,GOLD,"I")
		text_at("WASD / Click to move",Vector2(wh.x-222,wh.y-91),12,MUTE)
	text_at("v0.3.0",Vector2(wh.x-67,wh.y-10),10,MUTE)
	if inventory_open:draw_inventory(wh)

func draw_inventory(wh:Vector2)->void:
	var w:=minf(470,wh.x-28);var h:=minf(510,wh.y-100)
	var r:=Rect2((wh.x-w)*0.5,(wh.y-h)*0.5,w,h)
	draw_rect(Rect2(Vector2.ZERO,wh),Color(0.0,0.0,0.0,0.62))
	panel(r,Color("#142324"),GOLD,6)
	text_at("RELICS & EQUIPMENT",r.position+Vector2(22,36),20,GOLD,false,serif)
	button("close_inventory",Rect2(r.end.x-45,r.position.y+10,34,32),"×")
	var equipped_name:=str(equipment.get("name","Wanderer's Blade"))
	text_at("WIELDING  "+equipped_name,r.position+Vector2(22,73),14,TEAL)
	text_at("Collect relics from fallen enemies. Tap to equip.",r.position+Vector2(22,100),13,MUTE)
	rule(r.position+Vector2(20,114),Vector2(r.end.x-20,r.position.y+114),Color("#4b5e5b"))
	var total:=mini(items.size(),7)
	for i in total:
		var item:Dictionary=items[i]
		var y:=r.position.y+126+i*48.0
		var row:=Rect2(r.position.x+18,y,r.size.x-36,42)
		panel(row,Color("#1b3030"),Color("#53675d"))
		active_buttons["equip_"+str(i)]=row
		var col:Color=Color("#c8c7ae") if item.get("rarity","common")=="common" else Color("#81c9c0")
		text_at(str(item.get("name","Relic")),row.position+Vector2(10,17),14,col)
		text_at("+%d strike power"%int(item.get("bonus",0)),row.position+Vector2(10,34),12,MUTE)
		text_at("EQUIP",Vector2(row.end.x-63,y+26),12,GOLD)
	if total==0:text_at("No relics found yet.",r.position+Vector2(26,161),15,MUTE)

func button_at(p:Vector2)->String:
	var keys:=active_buttons.keys()
	keys.reverse()
	for key:String in keys:
		if inventory_open and not key.begins_with("equip_") and key!="close_inventory":continue
		if (active_buttons[key] as Rect2).has_point(p):return key
	return ""

func _input(event:InputEvent)->void:
	if event is InputEventScreenTouch:
		touch_mode=true
		var touch:=event as InputEventScreenTouch
		if touch.pressed:
			var action:=button_at(touch.position)
			if action!="":
				command.emit(action)
				get_viewport().set_input_as_handled()
				return
			if mode=="play" and not inventory_open and touch.position.x<size.x*0.46 and touch.position.y>size.y*0.45 and joy_id<0:
				joy_id=touch.index;joy_origin=touch.position;joy_pos=touch.position;joystick=Vector2.ZERO
				get_viewport().set_input_as_handled()
		elif touch.index==joy_id:
			joy_id=-1;joystick=Vector2.ZERO
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index==joy_id:
		joy_pos=event.position
		joystick=((joy_pos-joy_origin)/55.0).limit_length(1.0)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var action:=button_at(event.position)
		if action!="":
			command.emit(action)
			get_viewport().set_input_as_handled()
