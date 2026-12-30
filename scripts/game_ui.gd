class_name GameUI
extends CanvasLayer

signal new_game
signal continue_game
signal resume_game
signal back_to_title
signal language_changed
signal quit_game
signal confirm_story

const INK:=Color("#e9eee0")
const GOLD:=Color("#cab784")
const MINT:=Color("#a5d7c3")
const FAINT:=Color("#b7c3b7")
var korean:=false
var root: Control
var overlay: Control
var hud: Control
var story: Control
var hp_label: Label
var stamina_bar: ProgressBar
var objective: Label
var detail: Label
var marker: Label
var interaction: Label
var distance_label: Label
var compass: Label
var title_text: Label
var toast_label: Label
var toast_timer:=0.0
var story_speaker: Label
var story_body: Label
var story_hint: Label
var body_font: SystemFont
var title_font: SystemFont
var has_save:=false

func _ready() -> void:
	body_font=SystemFont.new()
	body_font.font_names=PackedStringArray(["Noto Sans","Noto Sans CJK KR","Malgun Gothic","Arial","sans-serif"])
	title_font=SystemFont.new()
	title_font.font_names=PackedStringArray(["Noto Serif Display","Georgia","Times New Roman","serif"])
	root=Control.new()
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter=Control.MOUSE_FILTER_IGNORE
	overlay=Control.new()
	root.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
	hud=Control.new()
	root.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
	story=Control.new()
	root.add_child(story)
	story.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	story.mouse_filter=Control.MOUSE_FILTER_IGNORE
	build_hud()
	build_story()
	hud.hide(); story.hide()

func tr_text(en: String,ko: String) -> String:
	return ko if korean else en

func clear(parent: Node) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

func rect(parent: Control,x: float,y: float,w: float,h: float,col: Color) -> ColorRect:
	var n:=ColorRect.new()
	parent.add_child(n)
	n.position=Vector2(x,y)
	n.size=Vector2(w,h)
	n.color=col
	n.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return n

func label(parent: Control,txt: String,x: float,y: float,w: float,h: float,size_value: int,col:=INK,serif:=false,alignment:=HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var n:=Label.new()
	parent.add_child(n)
	n.position=Vector2(x,y)
	n.size=Vector2(w,h)
	n.text=txt
	n.add_theme_font_override("font",title_font if serif else body_font)
	n.add_theme_font_size_override("font_size",size_value)
	n.add_theme_color_override("font_color",col)
	n.add_theme_color_override("font_shadow_color",Color(0.025,0.06,0.065,0.85))
	n.add_theme_constant_override("shadow_offset_x",1)
	n.add_theme_constant_override("shadow_offset_y",2)
	n.horizontal_alignment=alignment
	n.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	n.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return n

func gradient(parent: Control,x: float,y: float,w: float,h: float,vertical:=false,reverse:=false,strength:=0.9) -> TextureRect:
	var g:=Gradient.new()
	var dark:=Color(0.025,0.065,0.073,strength)
	var clear_color:=Color(0.025,0.065,0.073,0.0)
	g.colors=PackedColorArray([clear_color,dark] if reverse else [dark,clear_color])
	var tex:=GradientTexture2D.new()
	tex.gradient=g
	tex.width=128
	tex.height=128
	tex.fill_from=Vector2(0,0)
	tex.fill_to=Vector2(0,1) if vertical else Vector2(1,0)
	var n:=TextureRect.new()
	parent.add_child(n); n.texture=tex; n.position=Vector2(x,y); n.size=Vector2(w,h)
	n.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	n.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return n

func style(color: Color,border: Color,width:=0) -> StyleBoxFlat:
	var n:=StyleBoxFlat.new()
	n.bg_color=color
	n.border_color=border
	n.border_width_left=width
	n.border_width_top=width
	n.border_width_right=width
	n.border_width_bottom=width
	n.content_margin_left=15
	n.content_margin_right=15
	return n

func button(parent: Control,txt: String,x: float,y: float,w: float,h: float,action: Callable,primary:=false) -> Button:
	var n:=Button.new()
	parent.add_child(n); n.text=txt; n.position=Vector2(x,y); n.size=Vector2(w,h)
	n.add_theme_font_override("font",body_font)
	n.add_theme_font_size_override("font_size",19)
	n.add_theme_color_override("font_color",INK)
	n.add_theme_color_override("font_hover_color",Color.WHITE)
	n.add_theme_stylebox_override("normal",style(Color(0.12,0.23,0.22,0.91) if primary else Color(0.05,0.11,0.13,0.65),GOLD if primary else Color(0.46,0.56,0.52,0.48),1))
	n.add_theme_stylebox_override("hover",style(Color(0.25,0.38,0.33,0.96),MINT,1))
	n.add_theme_stylebox_override("pressed",style(Color(0.14,0.29,0.28),MINT,2))
	n.add_theme_stylebox_override("focus",style(Color(0.18,0.32,0.28,0.65),GOLD,2))
	n.pressed.connect(action)
	return n

func show_title(saved: bool) -> void:
	has_save=saved
	hud.hide(); story.hide(); overlay.show()
	clear(overlay)
	gradient(overlay,0,0,840,720,false,false,0.98)
	gradient(overlay,0,0,1280,180,true,false,0.45)
	gradient(overlay,0,550,1280,170,true,true,0.74)
	label(overlay,"A  S T O R Y   O F   T H E   F O R G O T T E N",68,55,680,35,13,GOLD)
	label(overlay,"E C H O E S",61,108,700,98,68,INK,true)
	label(overlay,"O F   O B L I V I O N",65,198,710,70,41,INK,true)
	rect(overlay,70,287,300,1.4,GOLD)
	label(overlay,tr_text("The world forgets. You remember.","세상은 잊고, 너는 기억한다."),70,302,625,49,20,FAINT)
	var first:=button(overlay,tr_text("Begin journey","여정 시작"),70,395,305,52,func(): new_game.emit(),true)
	if saved:
		button(overlay,tr_text("Continue","이어하기"),70,455,305,48,func(): continue_game.emit())
	button(overlay,tr_text("Language   /   한국어","Language   /   English"),70,514 if saved else 455,305,44,func(): language_changed.emit())
	button(overlay,tr_text("Quit","종료"),70,568 if saved else 511,305,44,func(): quit_game.emit())
	label(overlay,"PROLOGUE   •   BUILD 0.2.0",70,663,500,28,13,FAINT)
	label(overlay,"E C H O E S   /   I N D E P E N D E N T   P R O J E C T",670,665,555,25,11,GOLD,false,HORIZONTAL_ALIGNMENT_RIGHT)
	first.grab_focus()

func bar_style(color: Color) -> StyleBoxFlat:
	var n:=StyleBoxFlat.new()
	n.bg_color=color
	n.set_corner_radius_all(3)
	n.content_margin_left=0
	n.content_margin_right=0
	n.content_margin_top=0
	n.content_margin_bottom=0
	return n

func build_hud() -> void:
	clear(hud)
	gradient(hud,0,0,1280,143,true,false,0.54)
	gradient(hud,0,623,1280,97,true,true,0.43)
	label(hud,"V A L E   O F   A S H",30,17,380,29,13,GOLD)
	hp_label=label(hud,"",29,44,330,28,23,Color("#edd1a1"))
	stamina_bar=ProgressBar.new()
	hud.add_child(stamina_bar)
	stamina_bar.min_value=0; stamina_bar.max_value=100; stamina_bar.value=100
	stamina_bar.show_percentage=false
	stamina_bar.add_theme_stylebox_override("background",bar_style(Color(0.06,0.11,0.13,0.78)))
	stamina_bar.add_theme_stylebox_override("fill",bar_style(MINT))
	stamina_bar.position=Vector2(32,82); stamina_bar.size=Vector2(119,6)
	compass=label(hud,"N",420,13,440,24,15,INK,false,HORIZONTAL_ALIGNMENT_CENTER)
	rect(hud,610,42,60,1.5,GOLD)
	marker=label(hud,"",440,48,400,24,13,GOLD,false,HORIZONTAL_ALIGNMENT_CENTER)
	objective=label(hud,"",911,19,335,26,14,GOLD,false,HORIZONTAL_ALIGNMENT_RIGHT)
	detail=label(hud,"",853,49,393,42,15,INK,false,HORIZONTAL_ALIGNMENT_RIGHT)
	detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	distance_label=label(hud,"",975,91,270,20,11,FAINT,false,HORIZONTAL_ALIGNMENT_RIGHT)
	interaction=label(hud,"",300,549,680,42,21,INK,false,HORIZONTAL_ALIGNMENT_CENTER)
	toast_label=label(hud,"",280,146,720,44,17,MINT,false,HORIZONTAL_ALIGNMENT_CENTER)
	label(hud,tr_text("WASD  Move     Mouse  Camera     SPACE  Jump     SHIFT  Sprint     CTRL  Dodge     LMB  Attack","WASD  이동     마우스  시점     SPACE  점프     SHIFT  달리기     CTRL  회피     클릭  공격"),30,674,1110,29,12,INK)
	label(hud,"ESC  /  v0.2.0",1090,674,162,29,11,GOLD,false,HORIZONTAL_ALIGNMENT_RIGHT)

func show_hud() -> void:
	clear(overlay)
	overlay.hide()
	story.hide()
	hud.show()
	build_hud()

func build_story() -> void:
	clear(story)
	gradient(story,0,0,1280,140,true,false,0.87)
	gradient(story,0,360,1280,360,true,true,0.99)
	rect(story,0,0,1280,43,Color("#091315"))
	rect(story,0,675,1280,45,Color("#091315"))
	rect(story,157,490,2,140,GOLD)
	story_speaker=label(story,"",180,480,930,35,16,GOLD)
	story_body=label(story,"",178,526,920,104,25,INK,true)
	story_body.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	story_hint=label(story,"",900,634,205,30,14,FAINT,false,HORIZONTAL_ALIGNMENT_RIGHT)
	button(story,"›",1122,606,48,47,func():confirm_story.emit())

func show_story(speaker:String,body:String) -> void:
	overlay.hide(); hud.hide(); story.show()
	story_speaker.text=speaker
	story_body.text=body
	story_hint.text=tr_text("E  /  Continue","E  /  계속")

func show_pause() -> void:
	hud.hide(); story.hide(); overlay.show(); clear(overlay)
	rect(overlay,0,0,1280,720,Color(0.025,0.06,0.07,0.74))
	gradient(overlay,0,0,700,720,false,false,0.72)
	label(overlay,tr_text("Journey paused","여정 일시 정지"),68,103,850,84,52,INK,true)
	rect(overlay,70,205,235,1.5,GOLD)
	var b:=button(overlay,tr_text("Resume","계속하기"),70,268,320,52,func():resume_game.emit(),true)
	button(overlay,tr_text("Return to title","타이틀로 돌아가기"),70,331,320,52,func():back_to_title.emit())
	button(overlay,tr_text("Quit","종료"),70,394,320,52,func():quit_game.emit())
	label(overlay,tr_text("Your journey is saved at each recovered echo.","복원한 기억은 자동으로 저장됩니다."),70,483,620,42,17,FAINT)
	b.grab_focus()

func show_ending() -> void:
	hud.hide(); story.hide(); overlay.show(); clear(overlay)
	rect(overlay,0,0,1280,720,Color(0.03,0.06,0.08,0.80))
	label(overlay,tr_text("THE FIRST MEMORY","첫 번째 기억"),90,180,1100,72,42,INK,true,HORIZONTAL_ALIGNMENT_CENTER)
	label(overlay,tr_text("END OF PROLOGUE","프롤로그 끝"),90,267,1100,33,18,GOLD,false,HORIZONTAL_ALIGNMENT_CENTER)
	label(overlay,tr_text("You remembered the valley. Who will remember you?","너는 계곡을 기억했다. 누가 너를 기억할 것인가?"),130,325,1020,58,25,FAINT,true,HORIZONTAL_ALIGNMENT_CENTER)
	var b:=button(overlay,tr_text("Return to title","타이틀로 돌아가기"),487,460,306,53,func():back_to_title.emit(),true)
	b.grab_focus()

func update_hud(health: int,stamina: float,goal: String,goal_detail: String,dist: float,bearing: float,near: String) -> void:
	hp_label.text=" ◆".repeat(health)+" ◇".repeat(5-health)
	stamina_bar.value=stamina
	objective.text=goal
	detail.text=goal_detail
	distance_label.text=""
	marker.text=(("◀" if bearing>16 else ("▶" if bearing< -16 else "◇"))+"   %d m" % roundi(dist)) if dist>=0 else ""
	compass.text="—    ·    ·    |    ·    ·    —"
	marker.position.x=440+clampf(-bearing*1.8,-180.0,180.0)
	interaction.text=near

func toast(message: String) -> void:
	toast_label.text=message
	toast_timer=3.2

func _process(dt: float) -> void:
	if toast_timer>0:
		toast_timer=maxf(0,toast_timer-dt)
		toast_label.modulate.a=clampf(toast_timer,0,1)
	else:
		toast_label.text=""
