extends SceneTree
const Game=preload("res://game/main.gd")
var app

func _initialize():
	run.call_deferred()

func touch_at(p:Vector2,pressed:bool):
	var event:=InputEventScreenTouch.new()
	event.position=p
	event.index=0
	event.pressed=pressed
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await process_frame

func run():
	app=Game.new()
	app.g.file_base="user://touch-"+str(OS.get_process_id())
	root.add_child(app)
	app.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await process_frame
	app.g.start_tutorial()
	app.render()
	await process_frame
	for i in 2:
		var pair:Array=app.S.lesson_path[i]
		var transform:Transform2D=root.get_final_transform()*app.field.get_global_transform()
		var a:Vector2=transform*app.field.center(pair[0])
		var b:Vector2=transform*app.field.center(pair[1])
		await touch_at(a,true)
		if i==0:
			var move:=InputEventScreenDrag.new()
			move.index=0
			move.position=b
			move.relative=b-a
			Input.parse_input_event(move)
			Input.flush_buffered_events()
		else:
			await touch_at(a,false)
			await touch_at(b,true)
		await touch_at(b,false)
		await create_timer(2.1).timeout
		if app.S.tutorial!=i+2:
			printerr("Touch failed on lesson ",i+1," still ",app.S.tutorial)
			quit(1)
			return
	for i in 2: DirAccess.remove_absolute(ProjectSettings.globalize_path(app.g.file_base+str(i)+".sav"))
	print("NATIVE TOUCH EVENT SWIPE AND TWO TAPS PASSED")
	quit(0)

