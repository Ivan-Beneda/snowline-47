extends SceneTree
# Run with the same Godot build as the export template. Include this notice
# next to the executable and link it below the web canvas.

func _initialize():
	var info:=Engine.get_version_info()
	var text:="Snowline 47   /   Third-party notices\n\n"
	text+="Godot Engine "+info.string+"\nhttps://godotengine.org/license/\n\n"
	text+=Engine.get_license_text()+"\n\n"
	for font in ["barlow-condensed","bitter"]:
		var p:="res://type/%s-OFL.txt"%font
		if not FileAccess.file_exists(p):
			printerr("Missing font licence ",font)
			quit(1)
			return
		text+="\n"+font.to_upper()+"\n\n"+FileAccess.get_file_as_string(p)+"\n"
	text+="\nGodot Engine components\n\n"
	for part in Engine.get_copyright_info():
		text+="\n"+part.name+"\n"
		for entry in part.parts:
			for pattern in entry.files: text+="  "+pattern+"\n"
			for author in entry.copyright: text+="  "+author+"\n"
			text+="  Licence: "+entry.license+"\n"
	var terms:=Engine.get_license_info()
	for key in terms:
		text+="\n\n"+key+"\n\n"+terms[key]+"\n"
	var output:=ProjectSettings.globalize_path("res://").path_join("../dist/THIRD-PARTY.txt").simplify_path()
	DirAccess.make_dir_recursive_absolute(output.get_base_dir())
	if not FileAccess.file_exists(output) or FileAccess.get_file_as_string(output)!=text:
		var file:=FileAccess.open(output,FileAccess.WRITE)
		if not file or not file.store_string(text):
			quit(2)
			return
		file.close()
	var success:=FileAccess.get_file_as_string(output)==text and terms.size()>0
	print("Licences ",terms.size()," equivalent ",success)
	quit(0 if success else 1)
