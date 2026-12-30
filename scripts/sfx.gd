class_name GameSFX
extends Node

var clips: Dictionary={}
var rng:=RandomNumberGenerator.new()
var volume:=0.65

func _ready() -> void:
	rng.seed=7704
	for sound in ["step","swing","hit","memory","click","wind"]:
		clips[sound]=make(sound)

func make(kind: String) -> AudioStreamWAV:
	var rate:=22050
	var secs: float={"step":0.105,"swing":0.26,"hit":0.24,"memory":0.75,"click":0.12,"wind":5.0}[kind]
	var count:=int(rate*secs)
	var bytes:=PackedByteArray()
	bytes.resize(count*2)
	var noise:=0.0
	var phase:=0.0
	for i in count:
		var t:=float(i)/rate
		var x:=t/secs
		noise=lerpf(noise,rng.randf_range(-1.0,1.0),0.14 if kind=="wind" else 0.38)
		var e:=sin(PI*x)*exp(-2.3*x)
		var sample:=0.0
		match kind:
			"step": sample=(noise*0.6+sin(TAU*63.0*t)*0.31)*e*0.6
			"swing": sample=(noise*0.85+sin(TAU*80.0*t)*0.12)*sin(PI*x)*0.32
			"hit": sample=(noise*0.55+sin(TAU*62.0*t)*0.45)*e*0.85
			"memory":
				phase+=TAU*(650.0-400.0*x)/rate
				sample=(noise*0.16+sin(phase)*0.2+sin(phase*1.73)*0.08)*sin(PI*x)*0.65
			"click": sample=(sin(TAU*180*t)*0.20+noise*0.25)*e
			"wind": sample=noise*(0.18+sin(PI*x)*0.12)*0.25
		bytes.encode_s16(i*2,int(clampf(sample,-1,1)*32767.0))
	var a:=AudioStreamWAV.new()
	a.format=AudioStreamWAV.FORMAT_16_BITS
	a.mix_rate=rate
	a.data=bytes
	if kind=="wind":
		a.loop_mode=AudioStreamWAV.LOOP_FORWARD
		a.loop_begin=0
		a.loop_end=count
	return a

func play(kind: String,gain:=1.0) -> void:
	if DisplayServer.get_name()=="headless" or not clips.has(kind): return
	var p:=AudioStreamPlayer.new()
	p.stream=clips[kind]
	p.volume_db=linear_to_db(maxf(0.001,volume*gain))
	p.pitch_scale=rng.randf_range(0.92,1.08) if kind=="step" else 1.0
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()
