extends RefCounted

const Trip = preload("res://trip.gd")
const PATH = "user://snowline47.json"
var memory:={}
var file_failed:=false
var enabled:=true

func load_data():
	var data={}
	if enabled and FileAccess.file_exists(PATH):
		var f:=FileAccess.open(PATH,FileAccess.READ)
		if f and f.get_length()<8192:
			data=JSON.parse_string(f.get_as_text())
	if data is Dictionary and data.has("journey"):
		if Trip.new().restore(data.journey): memory=data.journey
	return data if data is Dictionary else {}

func restore(game):
	var data:Dictionary=load_data()
	game.saved=not memory.is_empty() and game.trip.restore(memory)
	var preferences:Dictionary={
		"english":false,"calm":false,"eco":OS.has_feature("web") or OS.has_feature("mobile"),
		"music":true,"sound":true,"assist":true
	}
	for key in preferences:
		if data.get(key) is bool: preferences[key]=data[key]
	game.book.english=preferences.english
	game.audio.muted=not preferences.sound
	game.audio.music=preferences.music
	game.eco=preferences.eco
	game.calm=preferences.calm
	game.trip.assisted=preferences.assist
	if OS.has_feature("web"):
		var win=JavaScriptBridge.get_interface("window")
		if win:
			if win.snowLanguage in ["sk","en"]: game.book.english=win.snowLanguage=="en"
			if win.snowStill==true: game.calm=true
	if "--english" in OS.get_cmdline_user_args(): game.book.english=true

func commit(game,save_game:bool):
	if save_game:
		memory=game.trip.checkpoint()
		game.saved=true
	var data:={
		"english":game.book.english,"calm":game.calm,"eco":game.eco,
		"music":game.audio.music,"sound":not game.audio.muted,"assist":game.trip.assisted
	}
	if not memory.is_empty():
		memory.assist=game.trip.assisted
		data.journey=memory
	if enabled:
		var output:=JSON.stringify(data)
		var file:=FileAccess.open(PATH,FileAccess.WRITE)
		file_failed=not file or not file.store_string(output)
		if file:
			file.flush()
			file.close()
		if not file_failed: file_failed=FileAccess.get_file_as_string(PATH)!=output
