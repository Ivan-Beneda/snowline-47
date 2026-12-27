extends RefCounted

const Trip = preload("res://trip.gd")
const Ledger=preload("res://ledger.gd")
const PATH="user://snowline47.json"
const DOWN="user://snowline47-valley.json"
const RED="user://snowline47-switch.json"
var verification:=false
var memory:={}
var file_failed:=false
var enabled:=true

func path(name:String)->String:
	return name.replace("snowline47","snowline47-verify") if verification else name

# Web saves also have a synchronous copy. Godot commits IDBFS later in its
# frame loop. Reloading during the arrival animation can interrupt that sync.
# Keep the normal files, including unnumbered saves from earlier versions.
static func decode(raw)->Dictionary:
	if not raw is String or raw.length()>=8192 or raw.to_utf8_buffer().size()>=8192: return {}
	var parser:=JSON.new()
	if raw.is_empty() or parser.parse(raw)!=OK: return {}
	var record=parser.data
	if not record is Dictionary: return {}
	if not Trip.valid_number(record.get("revision",0),0,9007199254740991): return {}
	return record

static func web_store():
	if OS.has_feature("web"):
		var win=JavaScriptBridge.get_interface("window")
		if win and win.snowReadTicket and win.snowWriteTicket: return win
	return null

func read(name:String)->Dictionary:
	if not enabled: return {}
	var file_name:=path(name)
	var disk:={}
	if FileAccess.file_exists(file_name):
		var file:=FileAccess.open(file_name,FileAccess.READ)
		if file:
			if file.get_length()<8192: disk=decode(file.get_as_text())
			file.close()
	var win=web_store()
	if win:
		var mirror:=decode(win.snowReadTicket(file_name))
		# When the browser refuses a mirror write, the disk advances on
		# its own. Never let a stale (even higher scoring) ticket win.
		if mirror.get("revision",0)>disk.get("revision",0): return mirror
	return disk

func write(name:String,data:Dictionary):
	if not enabled: return
	var win=web_store()
	var file_name:=path(name)
	var record:=data.duplicate()
	if win:
		var previous:=int(read(name).get("revision",0))
		record["revision"]=previous+1
	var output:=JSON.stringify(record)
	if output.to_utf8_buffer().size()>=8192:
		file_failed=true
		return
	var backed_up:bool=win!=null and win.snowWriteTicket(file_name,output)==true
	var file:=FileAccess.open(file_name,FileAccess.WRITE)
	var written:bool=file!=null and file.store_string(output)
	if file:
		file.flush()
		file.close()
	if written: written=FileAccess.get_file_as_string(file_name)==output
	file_failed=not backed_up and (not written or not OS.is_userfs_persistent())

func load_data()->Dictionary:
	var data:=read(PATH)
	var check:=Trip.new()
	memory=check.checkpoint() if check.restore(data.get("journey")) else {}
	return data

func restore(game):
	var data:Dictionary=load_data()
	game.saved=not memory.is_empty() and game.trip.restore(memory)
	game.return_session=Ledger.restore(read(DOWN),false)
	game.crew_session=Ledger.restore(read(RED),true)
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
	if save_game and (game.trip.homeward or game.trip.relief):
		var data:=Ledger.snapshot(game.trip)
		var repair:bool=game.trip.relief!=null
		if not Ledger.restore(data,repair):
			file_failed=true
			return
		write(RED if repair else DOWN,data)
		return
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
	write(PATH,data)
