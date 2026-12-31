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
var selected_index:=-1
var selected_slot:="weapon"
var portrait:Texture2D
var attack_power:=18
var armor:=0
var attack_touch_id:=-1
var attack_held:=false

const INK:=Color("#e5dfd0")
const GOLD:=Color("#d4ba89")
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
	var bg:=Color("#49382a") if accent else Color("#292722")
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
	frame_rect(r,Color("#201b18") if cd<=0 else Color("#191c1b"),Color("#9e8052") if cd<=0 else Color("#55564e"))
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
		text_at("ARPG PROTOTYPE   /   v0.4.0",Vector2(x,wh.y-30),12,MUTE,true)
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
	var base:=wh.y-27
	var resource_x:=28.0 if touch_mode else wh.x*.5-333
	var resource_y:=base-59
	var health_w:=203.0
	frame_rect(Rect2(resource_x-10,resource_y-18,health_w+20,88),Color("#191715"),Color("#7e6949"))
	text_at("LIFE",Vector2(resource_x,resource_y-1),10,GOLD)
	text_at("%d / %d"%[ceili(hp),ceili(hp_max)],Vector2(resource_x+health_w-65,resource_y-1),12,INK)
	bar(Rect2(resource_x,resource_y+5,health_w,18),hp,hp_max,Color("#ac3538"),"")
	text_at("ESSENCE",Vector2(resource_x,resource_y+38),10,GOLD)
	bar(Rect2(resource_x,resource_y+42,health_w,12),essence,essence_max,Color("#3b8390"),"")
	var xp_left:=resource_x;var xp_y:=resource_y+60
	bar(Rect2(xp_left,xp_y,health_w,5),xp,xp_next,GOLD,"")
	if touch_mode:
		var jcenter:=Vector2(118,wh.y-175) if joy_id<0 else joy_origin
		draw_circle(jcenter,56,Color(.08,.07,.05,.72))
		draw_arc(jcenter,59,0,TAU,48,Color("#6f5b41"),2,true)
		draw_arc(jcenter,54,0,TAU,48,Color(0.72,0.72,0.62,0.60),2,true)
		draw_circle(jcenter+(Vector2.ZERO if joy_id<0 else joystick*35),23,Color(.60,.51,.34,.70))
		var r:=wh.x-86
		skill("slash",Rect2(r-6,wh.y-116,72,72),"ATTACK",cooldown,Color("#e5c08d"),"")
		skill("cleave",Rect2(r-89,wh.y-159,66,66),"CLEAVE",cleave_cd,Color("#f4b066"),"")
		skill("dodge",Rect2(r-162,wh.y-94,63,63),"EVADE",dodge_cd,TEAL,"")
		skill("potion",Rect2(r-8,wh.y-191,62,62),str(potions),0,Color("#dc8781"),"")
		skill("inventory",Rect2(wh.x-63,wh.y-252,43,43),"BAG",0,GOLD,"")
	else:
		var x:=wh.x*0.5-90
		frame_rect(Rect2(x-10,wh.y-94,280,81),Color("#151617"),Color("#6f5e43"))
		skill("slash",Rect2(x,wh.y-83,60,61),"ATTACK",cooldown,Color("#e5c08d"),"LMB")
		skill("cleave",Rect2(x+68,wh.y-83,60,61),"CLEAVE",cleave_cd,Color("#f5a765"),"Q")
		skill("dodge",Rect2(x+136,wh.y-83,60,61),"EVADE",dodge_cd,TEAL,"SHIFT")
		skill("potion",Rect2(x+204,wh.y-83,60,61),str(potions),0,Color("#db8680"),"R")
		skill("inventory",Rect2(wh.x-75,wh.y-75,50,50),"BAG",0,GOLD,"I")
		text_at("WASD / Click to move",Vector2(wh.x-222,wh.y-91),12,MUTE)
	text_at("v0.4.0",Vector2(wh.x-67,wh.y-10),10,MUTE)
	if inventory_open:draw_inventory(wh)

func rarity_color(item:Dictionary)->Color:
	match str(item.get("rarity","common")):
		"rare":return Color("#e6b96a")
		"uncommon":return Color("#83b9d0")
		_:return Color("#d6d0bd")

func polygon_shape(points:Array[Vector2],c:Color)->void:
	draw_colored_polygon(PackedVector2Array(points),c)

func item_icon(name:String,c:Vector2,s:float,tint:Color,ghost:=false)->void:
	var m:=Color("#75888b") if not ghost else Color("#77746b")
	var e:=Color("#d2d7cb") if not ghost else Color("#918c7e")
	var b:=Color("#ba9152") if not ghost else Color("#7b776b")
	var d:=Color("#323c40") if not ghost else Color("#484640")
	if name=="sword":
		var top:=c+Vector2(s*.34,-s*.42);var base:=c+Vector2(-s*.14,s*.13)
		var axis:=(top-base).normalized();var normal:=Vector2(-axis.y,axis.x)
		polygon_shape([top,base+normal*s*.095,base,base-normal*s*.095],m)
		polygon_shape([top,base,base-normal*s*.095],e)
		draw_line(base-normal*s*.20,base+normal*s*.20,b,s*.07,true)
		draw_line(base-axis*s*.04,base-axis*s*.31,Color("#624737") if not ghost else d,s*.075,true)
		draw_circle(base-axis*s*.34,s*.062,b)
		draw_line(top,base,e,s*.025,true)
	elif name=="helm":
		polygon_shape([c+Vector2(-s*.31,s*.17),c+Vector2(-s*.28,-s*.18),c+Vector2(-s*.12,-s*.36),c+Vector2(s*.12,-s*.36),c+Vector2(s*.29,-s*.18),c+Vector2(s*.31,s*.17),c+Vector2(s*.18,s*.31),c+Vector2(-s*.18,s*.31)],m)
		polygon_shape([c+Vector2(-s*.28,-s*.18),c+Vector2(0,-s*.41),c+Vector2(s*.28,-s*.18),c+Vector2(0,-s*.1)],e)
		polygon_shape([c+Vector2(-s*.25,-s*.04),c+Vector2(-s*.04,s*.03),c+Vector2(-s*.09,s*.22),c+Vector2(-s*.24,s*.16)],d)
		polygon_shape([c+Vector2(s*.25,-s*.04),c+Vector2(s*.04,s*.03),c+Vector2(s*.09,s*.22),c+Vector2(s*.24,s*.16)],d)
		draw_line(c+Vector2(0,-s*.35),c+Vector2(0,s*.30),b,s*.056,true)
	elif name=="armor":
		var pts:Array[Vector2]=[c+Vector2(-s*.14,-s*.32),c+Vector2(-s*.39,-s*.22),c+Vector2(-s*.42,-s*.02),c+Vector2(-s*.26,s*.06),c+Vector2(-s*.20,s*.31),c+Vector2(0,s*.42),c+Vector2(s*.20,s*.31),c+Vector2(s*.26,s*.06),c+Vector2(s*.42,-s*.02),c+Vector2(s*.39,-s*.22),c+Vector2(s*.14,-s*.32),c+Vector2(0,-s*.20)]
		polygon_shape(pts,d)
		polygon_shape([c+Vector2(-s*.28,-s*.18),c+Vector2(0,-s*.09),c+Vector2(s*.28,-s*.18),c+Vector2(s*.20,s*.25),c+Vector2(0,s*.36),c+Vector2(-s*.20,s*.25)],m)
		for sign_value:float in [-1,1]:
			polygon_shape([c+Vector2(sign_value*s*.13,-s*.32),c+Vector2(sign_value*s*.39,-s*.22),c+Vector2(sign_value*s*.42,-s*.02),c+Vector2(sign_value*s*.27,s*.02),c+Vector2(sign_value*s*.20,-s*.15)],e if sign_value<0 else m)
			draw_line(c+Vector2(0,s*.07),c+Vector2(sign_value*s*.22,-s*.09),b,s*.037,true)
		draw_line(c+Vector2(0,-s*.13),c+Vector2(0,s*.29),e,s*.026,true)
	else:
		draw_arc(c+Vector2(0,-s*.11),s*.28,-PI*.9,-PI*.1,28,b,s*.035,true)
		polygon_shape([c+Vector2(0,-s*.27),c+Vector2(s*.24,0),c+Vector2(0,s*.35),c+Vector2(-s*.24,0)],b)
		polygon_shape([c+Vector2(0,-s*.18),c+Vector2(s*.16,0),c+Vector2(0,s*.24),c+Vector2(-s*.16,0)],tint.darkened(.27) if not ghost else d)
		polygon_shape([c+Vector2(0,-s*.18),c+Vector2(s*.16,0),c+Vector2(0,s*.085)],tint.lightened(.35) if not ghost else m)
		draw_circle(c+Vector2(0,-s*.32),s*.049,b)

func frame_rect(r:Rect2,fill:Color,border:Color)->void:
	panel(r,fill,border,2)
	draw_rect(r.grow(-4),Color(border.r,border.g,border.b,.27),false,1)
	for corner:Vector2 in [r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)]:
		var sign_x:float=1.0 if corner.x==r.position.x else -1.0
		var sign_y:float=1.0 if corner.y==r.position.y else -1.0
		draw_line(corner,corner+Vector2(sign_x*13,0),border.lightened(.18),2,true)
		draw_line(corner,corner+Vector2(0,sign_y*13),border.lightened(.18),2,true)

func slot_card(r:Rect2,item:Dictionary,slot:String,selected:bool,interactive_key:String)->void:
	var filled:=not item.is_empty()
	var col:=rarity_color(item) if filled else Color("#53534d")
	var bg:=Color("#292829") if filled else Color("#161817")
	if filled:bg=bg.lerp(col.darkened(.78),.28)
	frame_rect(r,bg,Color("#e9cc8c") if selected else col.darkened(.29))
	if filled:
		draw_rect(Rect2(r.position+Vector2(4,4),Vector2(r.size.x-8,3)),col)
		# Subtle square highlight, independent of the item art.
		draw_rect(Rect2(r.position+Vector2(5,7),Vector2(r.size.x-10,r.size.y*.29)),Color(1,1,1,.035))
	item_icon(str(item.get("icon",slot)),r.get_center(),r.size.x*.69,col,not filled)
	if interactive_key!="":active_buttons[interactive_key]=r

func draw_inventory(wh:Vector2)->void:
	# Distinct original character folio: character, gear, backpack, and comparison.
	active_buttons.clear()
	draw_rect(Rect2(Vector2.ZERO,wh),Color(.009,.009,.010,.84))
	var r:=Rect2(46,32,wh.x-92,wh.y-64)
	frame_rect(r,Color("#1b1a19"),Color("#92754e"))
	var left:=Rect2(r.position+Vector2(16,70),Vector2(r.size.x*.45-23,r.size.y-86))
	var right:=Rect2(Vector2(left.end.x+14,left.position.y),Vector2(r.end.x-left.end.x-30,left.size.y))
	draw_rect(Rect2(r.position+Vector2(7,7),Vector2(r.size.x-14,54)),Color("#25211e"))
	text_at("THE WANDERER",r.position+Vector2(26,38),24,GOLD,false,serif)
	text_at("LEVEL %d"%level,r.position+Vector2(300,37),14,INK)
	var title_x:=right.position.x+14
	text_at("RELIC SATCHEL",Vector2(title_x,r.position.y+37),24,GOLD,false,serif)
	var capacity:=str(items.size())+" / 20"
	text_at(capacity,Vector2(right.end.x-105,r.position.y+37),15,MUTE)
	button("close_inventory",Rect2(r.end.x-48,r.position.y+11,37,36),"×")
	rule(Vector2(r.position.x+18,r.position.y+60),Vector2(r.end.x-18,r.position.y+60),Color("#756448"))
	frame_rect(left,Color("#111412"),Color("#514b3b"))
	frame_rect(right,Color("#141514"),Color("#514b3b"))
	# Radial portrait backdrop, rendered by the same 3D model.
	var cc:=Vector2(left.get_center().x,left.position.y+197)
	for n in range(10,0,-1):draw_circle(cc,13.0*n,Color(.20,.22,.20,.045))
	draw_arc(cc,130,PI*.13,TAU+PI*.13,80,Color("#5b5848"),1,true)
	if portrait:
		draw_texture_rect(portrait,Rect2(cc.x-151,left.position.y+5,302,394),false)
	else:
		text_at("WANDERER",cc,17,MUTE,true,serif)
	var gear_w:=84.0
	var slots:Array[String]=["head","chest","weapon","relic"]
	for i in slots.size():
		var slot:=slots[i]
		var sx:=left.position.x+16 if i<2 else left.end.x-gear_w-16
		var sy:=left.position.y+53+(i%2)*137
		var sr:=Rect2(sx,sy,gear_w,gear_w)
		var item:Dictionary=equipment.get(slot,{})
		var fallback:="helm" if slot=="head" else "armor" if slot=="chest" else "sword" if slot=="weapon" else "relic"
		slot_card(sr,item,fallback,selected_slot==slot,"slot_"+slot)
		text_at(slot.to_upper(),Vector2(sr.get_center().x,sr.end.y+18),12,MUTE,true)
	# Readable stat strip beneath character.
	var stat_y:=left.end.y-125
	rule(Vector2(left.position.x+15,stat_y),Vector2(left.end.x-15,stat_y),Color("#716146"))
	var names:Array[String]=["STRIKE POWER","ARMOR","VITALITY"]
	var values:Array[String]=[str(attack_power),str(armor),str(roundi(hp_max))]
	for i in 3:
		var x:=left.position.x+left.size.x*(i+.5)/3.0
		text_at(values[i],Vector2(x,stat_y+42),29,GOLD,true,serif)
		text_at(names[i],Vector2(x,stat_y+65),12,MUTE,true)
		if i<2:rule(Vector2(left.position.x+left.size.x*(i+1)/3.0,stat_y+14),Vector2(left.position.x+left.size.x*(i+1)/3.0,stat_y+70),Color("#423f36"))
	text_at("%d ASH     •     %d HEALING DRAUGHTS"%[coins,potions],Vector2(left.get_center().x,left.end.y-19),14,GOLD,true)
	# Backpack grid is a full 5 x 4; empty cells retain real capacity.
	var cell:=minf(76.0,(right.size.x-90)/5)
	var gap:=7.0
	var gx:=right.position.x+(right.size.x-(cell*5+gap*4))/2.0
	var gy:=right.position.y+16
	for i in 20:
		var slot_r:=Rect2(gx+(i%5)*(cell+gap),gy+floori(i/5.0)*(cell+gap),cell,cell)
		if i<items.size():slot_card(slot_r,items[i],str(items[i].get("icon","sword")),selected_index==i,"item_"+str(i))
		else:frame_rect(slot_r,Color("#191b19"),Color("#3f4038"))
	var detail_y:=gy+4*cell+3*gap+15
	var detail:=Rect2(right.position.x+15,detail_y,right.size.x-30,right.end.y-detail_y-14)
	frame_rect(detail,Color("#24211d"),Color("#6a5b43"))
	var selected:Dictionary={}
	var bag_selected:=selected_index>=0 and selected_index<items.size()
	if bag_selected:selected=items[selected_index]
	elif selected_slot!="":selected=equipment.get(selected_slot,{})
	if selected.is_empty():
		text_at("Select an item or equipment slot.",detail.position+Vector2(15,33),17,INK)
		text_at("Compare and equip recovered gear.",detail.position+Vector2(15,58),14,MUTE)
	else:
		var col:=rarity_color(selected)
		text_at(str(selected.get("name","Relic")),detail.position+Vector2(15,27),21,col,false,serif)
		var status:="IN SATCHEL" if bag_selected else "EQUIPPED"
		text_at(str(selected.get("rarity","common")).to_upper()+"  /  "+str(selected.get("slot","weapon")).to_upper()+"  /  "+status,detail.position+Vector2(15,47),11,MUTE)
		var line_y:=detail.position.y+65
		var equipped:Dictionary=equipment.get(str(selected.get("slot","weapon")),{})
		for k:String in ["power","armor","vitality"]:
			var value:=int(selected.get(k,0))
			var old:=int(equipped.get(k,0))
			if value==0 and (old==0 or not bag_selected):continue
			var label_name:="Strike power" if k=="power" else "Armor" if k=="armor" else "Vitality"
			text_at("+%d %s"%[value,label_name],Vector2(detail.position.x+15,line_y),15,INK)
			if bag_selected:
				var diff:=value-old
				if diff!=0:text_at(("+%d" if diff>0 else "%d")%diff,Vector2(detail.position.x+185,line_y),14,Color("#a2c89f") if diff>0 else Color("#d98476"))
			line_y+=21
		if bag_selected:
			button("equip_selected",Rect2(detail.end.x-155,detail.end.y-49,140,37),"EQUIP",true)
		elif selected_slot!="weapon" and items.size()<20:
			button("unequip_selected",Rect2(detail.end.x-155,detail.end.y-49,140,37),"UNEQUIP",false)

func clear_controls()->void:
	joy_id=-1;joystick=Vector2.ZERO;attack_touch_id=-1;attack_held=false

func button_at(p:Vector2)->String:
	var keys:=active_buttons.keys()
	keys.reverse()
	for key:String in keys:
		if inventory_open and not (key.begins_with("item_") or key.begins_with("slot_") or key in ["equip_selected","unequip_selected","close_inventory"]):continue
		if (active_buttons[key] as Rect2).has_point(p):return key
	return ""

func _input(event:InputEvent)->void:
	if event is InputEventScreenTouch:
		touch_mode=true
		var touch:=event as InputEventScreenTouch
		if touch.pressed:
			var action:=button_at(touch.position)
			if action!="":
				if action=="slash":attack_touch_id=touch.index;attack_held=true
				command.emit(action)
				get_viewport().set_input_as_handled()
				return
			if mode=="play" and not inventory_open and touch.position.x<size.x*0.46 and touch.position.y>size.y*0.45 and joy_id<0:
				joy_id=touch.index;joy_origin=touch.position;joy_pos=touch.position;joystick=Vector2.ZERO
				get_viewport().set_input_as_handled()
		elif touch.index==attack_touch_id:
			attack_touch_id=-1;attack_held=false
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
