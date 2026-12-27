extends "res://tests/ride.gd"

# A complete rendered return ticket without storing every image. Keep selected
# full-size plates on request. The desktop and WebGL builds run separately.
const Press=preload("res://press.gd")
var snapshots:=0
var panels:=0
var first_hitch:=true
var names:={}
const SAVE:=["first","platform","album0","album4","talk1","cab0","bridge0-1",
	"mail0","approach3","pause","arrival0","end_sk3","summit","power0-1","span0-0",
	"ring1-0-2","lamps2","request2","lit3","home2","dawn","settings","focus","calm"]

func grab(name:String,wait:int=8):
	if first_hitch:
		first_hitch=false
		await process_frame
		var signatures:={}
		for stamp in Press.HOLES:
			var bits:=0
			for i in stamp:
				verify(i>=0 and i<9,"within grid")
				bits|=1<<i
			verify(not signatures.has(bits) and stamp.size()==4,"stamp signature")
			signatures[bits]=true
		verify(signatures.size()==5,"five distinct stamps")
		verify(game.home and not game.storage.enabled,"no real player save")
		await process_frame
		await RenderingServer.frame_post_draw
		tap(KEY_DOWN)
		verify(game.hud.keyboard and game.hud.focus=="new","first journey")
		await grab("focus")
		tap(KEY_DOWN)
		verify(game.hud.focus=="crew","next service")
		tap(KEY_RIGHT)
		tap(KEY_RIGHT)
		verify(game.hud.focus=="settings","settings focus")
		tap(KEY_ENTER)
		await grab("settings")
		verify(game.panel=="settings","settings opened")
		await pointer("calm")
		await grab("calm")
		verify(game.hud.reduced,"reduce motion")
		await pointer("calm")
		await pointer("back")
		verify(not game.calm and game.home,"return from settings")
	for step in mini(wait,3): await process_frame
	await RenderingServer.frame_post_draw
	panels+=1
	var hud=game.hud
	var v:Vector2=hud.get_viewport_rect().size
	verify(is_equal_approx(hud.unit,hud.fitted_unit(v)),"fit")
	verify(not names.has(name),"distinct frame")
	names[name]=true
	for item in hud.hits:
		var at:Vector2=item.rect.get_center()*hud.unit
		verify(hud.find_hit(at)==item.id,"lookup "+item.id)
	if game.overlay:
		verify(hud.hits.is_empty(),"panorama does not capture taps")
	elif not game.panel and game.trip.mode==Mode.MOVING:
		for id in ["camera","pause","brake","drive","bell"]:
			verify(hud.controls.has(id),"operating "+id)
			if not hud.controls.has(id): return
			verify(hud.controls[id].get_center().y>hud.h*.58,"controls on desk")
		verify(hud.controls.drive.position.x>hud.controls.bell.position.x,"traction right")
		verify(hud.controls.brake.position.x<hud.controls.bell.position.x,"brake left")
		var camera:Camera3D=game.world.camera
		game.world.display_trip(game,.0)
		var orientation:=camera.global_basis
		game.world.display_trip(game,.0)
		verify(camera.global_basis.is_equal_approx(orientation),"no lens drift")
	if name in SAVE and "--plates" in OS.get_cmdline_user_args():
		var file:=target.path_join(name+".png")
		verify(not FileAccess.file_exists(file),"fresh output")
		if FileAccess.file_exists(file): return
		var picture:=root.get_texture().get_image()
		verify(not picture.is_empty() and picture.save_png(file)==OK,"save "+name)
		verify(Image.load_from_file(file).get_size()==picture.get_size(),"read "+name)
		snapshots+=1
	if name=="guide2": print("Ticket inspector ",panels," states, ",snapshots," plates")
