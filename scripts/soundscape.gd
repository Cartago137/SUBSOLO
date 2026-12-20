extends Node
## Small original PCM sounds; no music/third-party assets. Ambient wind and
## mechanical hum are quiet, and sound effects are independently triggered.
var world: Node3D
var wind: AudioStreamPlayer
var hum: AudioStreamPlayer
var foot: AudioStreamPlayer
var fx: AudioStreamPlayer
var hurt: AudioStreamPlayer
var step_clock := 0.0
var audio_on := true
const RATE := 22050

func sound(kind: String, seconds: float, looped: bool = false) -> AudioStreamWAV:
	var path := "res://generated/audio_%s.res" % kind
	if ResourceLoader.exists(path):
		return load(path)
	var count := int(RATE*seconds)
	var data := PackedByteArray()
	data.resize(count*2)
	var random := RandomNumberGenerator.new()
	random.seed = 8921+kind.hash()
	var smooth := 0.0
	for i in range(count):
		var t := float(i)/RATE
		var n := random.randf_range(-1.0,1.0)
		smooth = lerpf(smooth,n,0.014 if kind == "wind" else 0.12)
		var value := 0.0
		match kind:
			"wind": value = smooth*(0.32+0.15*sin(TAU*0.5*t))
			"hum": value = 0.15*sin(TAU*55.0*t)+0.028*sin(TAU*110.0*t)+smooth*0.05
			"step": value = (0.40*sin(TAU*72*t)+n*0.17)*exp(-t*15.0)*minf(t*180,1)
			"swing": value = smooth*0.55*sin(PI*clampf(t/seconds,0.0,1.0))*(0.7+0.3*sin(TAU*9*t))
			"hit": value = (sin(TAU*84*t)*0.38+n*0.18)*exp(-t*12)*minf(t*180,1)
		# Fade loop edges smoothly and keep very conservative amplitude.
		if looped:
			value *= minf(1.0,minf(float(i)/250.0,float(count-i)/250.0))
		data.encode_s16(i*2,int(clampf(value,-0.8,0.8)*32767))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = data
	if looped:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = count
	return stream

func make_player(stream: AudioStreamWAV, volume: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = volume
	add_child(p)
	return p

func _ready() -> void:
	wind = make_player(sound("wind",2.4,true),-25)
	hum = make_player(sound("hum",1.0,true),-55)
	foot = make_player(sound("step",0.18),-17)
	fx = make_player(sound("swing",0.28),-16)
	hurt = make_player(sound("hit",0.22),-13)
	if DisplayServer.get_name() != "headless":
		wind.play()
		hum.play()
	var cfg := ConfigFile.new()
	if cfg.load("user://subsolo_audio.cfg") == OK:
		audio_on = bool(cfg.get_value("audio","enabled",true))

func toggle() -> void:
	audio_on = not audio_on
	var cfg := ConfigFile.new()
	cfg.set_value("audio","enabled",audio_on)
	cfg.save("user://subsolo_audio.cfg")

func swing() -> void:
	if audio_on and DisplayServer.get_name() != "headless":
		fx.play()

func impact() -> void:
	if audio_on and DisplayServer.get_name() != "headless":
		hurt.play()

func _process(delta: float) -> void:
	if not is_instance_valid(world.player): return
	var inside: bool = world.in_bunker()
	wind.volume_db = lerpf(wind.volume_db,-26.0 if audio_on and not inside else -70.0,clampf(delta*3,0,1))
	hum.volume_db = lerpf(hum.volume_db,-28.0 if audio_on and inside else -70.0,clampf(delta*3,0,1))
	if audio_on and world.running and world.player.walking and DisplayServer.get_name() != "headless":
		step_clock -= delta
		if step_clock <= 0:
			step_clock = 0.27 if world.player.is_sprinting else 0.43
			foot.pitch_scale = randf_range(0.86,1.12)
			foot.play()
	else:
		step_clock = 0.0

func _exit_tree() -> void:
	for p in [wind,hum,foot,fx,hurt]:
		if is_instance_valid(p): p.stop()
