extends Node

const Line=preload("res://line.gd")
const SOURCES:={
	&"music":preload("res://sound/last_train.ogg"),
	&"wind":preload("res://sound/breeze.wav"),
	&"motor":preload("res://sound/wheels.wav"),
	&"bell":preload("res://sound/bell.wav"),
	&"wood":preload("res://sound/wood.wav"),
	&"step":preload("res://sound/snow.wav"),
	&"brake":preload("res://sound/brake.wav"),
	&"stamp":preload("res://sound/stamp.wav"),
	&"sign":preload("res://sound/sign.wav"),
	&"stars":preload("res://sound/stars.wav"),
	&"tap":preload("res://sound/tap.wav"),
	&"whistle":preload("res://sound/whistle.wav")
}
var voices:={}
var active:=false
var muted:=false
var music:=true
var old_joint:Array[int]=[0,0,0,0]
var old_boot:=-1
var mile:=-1

func _ready():
	for part in SOURCES:
		var player:=AudioStreamPlayer.new()
		player.name=part
		player.stream=SOURCES[part].duplicate()
		if part in [&"wind",&"motor"]:
			var loop:AudioStreamWAV=player.stream
			loop.loop_mode=AudioStreamWAV.LOOP_FORWARD
			loop.loop_begin=0
			loop.loop_end=roundi(loop.get_length()*loop.mix_rate)
		elif part==&"music":
			var song:AudioStreamOggVorbis=player.stream
			song.loop=true
		else: player.max_polyphony=3
		voices[part]=player
		add_child(player)

func unlock():
	if muted or active: return
	active=true
	for i in [&"motor",&"wind",&"music"]:
		if i==&"music" and not music: continue
		var p:AudioStreamPlayer=voices[i]
		p.volume_db=-66
		p.play()

func mute(toggle:bool):
	muted=toggle
	active=false
	for p in voices.values(): p.stop()
	if not muted: unlock()

func melody(enabled:bool):
	music=enabled
	if not enabled: voices[&"music"].stop()
	elif active: voices[&"music"].play()

func cue(part:StringName,db:float=-10.,pitch:float=1.0):
	if not active: return
	var p:AudioStreamPlayer=voices[part]
	p.pitch_scale=pitch
	# Leave headroom for two legitimate chimes in the same signal window.
	p.volume_db=db-2.8
	p.play()

func _fade(part:StringName,db:float,rate:float):
	var p:AudioStreamPlayer=voices[part]
	p.volume_db=move_toward(p.volume_db,db,rate)

func mix(dt:float,speed:float,distance:float,steps:float,paused:bool,inside:bool,bridge:bool,powering:=true):
	if not active: return
	var pace:=clampf(speed/17.,0,1)
	var adjust:=-14.0 if paused else 0.0
	_fade(&"wind",adjust-29+pace*3.0-(6. if inside else 0.),dt*45)
	_fade(&"music",adjust-(14.5 if pace>.25 else 11.),dt*24)
	_fade(&"motor",adjust+lerpf(-51.,-17. if powering else -22.,smoothstep(.0,.57,pace)),dt*61)
	voices[&"motor"].pitch_scale=.532+pace*.981
	for axle in 4:
		var joint:=floori(Line.contact(distance,axle)/Line.JOINT_SPAN)
		if not paused and joint!=old_joint[axle] and speed>.91:
			var energy:=-30.+pace*5.+(4.5 if bridge else 0.)-(1.4 if axle%2 else 0.)
			cue(&"wood",energy,(.742 if bridge else 1.)+pace*.144)
		old_joint[axle]=joint
	var foot:=floori(steps/.674)
	if not paused and foot!=old_boot and old_boot>=0:
		cue(&"step",-15.,1.02 if foot%2==0 else .914)
	old_boot=foot

func _exit_tree():
	for p in voices.values(): p.stop()
	voices.clear()
