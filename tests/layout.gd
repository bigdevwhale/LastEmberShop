extends SceneTree
const Game=preload("res://game/main.gd")
class MeasuredGame extends Game:
	func pos(n:Control,x:float,y:float,w:float,h:float) -> void:
		super.pos(n,x,y,w,h)
		n.set_meta("allocated",Vector2(w,h))
var app
var warnings:=[]
var layouts:=0
func _initialize():
	run.call_deferred()

func inspect_screen():
	app.render()
	await process_frame
	layouts+=1
	for n in app.canvas.get_children():
		if n is Label or n is Button:
			var r:Rect2=n.get_rect()
			var allocated:Vector2=n.get_meta("allocated",r.size)
			if r.size.x>allocated.x+1 or r.size.y>allocated.y+1:
				var issue=[app.S.screen,app.overlay,n.text,allocated,r.size]
				if issue not in warnings: warnings.append(issue)
			if r.end.y>app.H+1 or r.end.x>541 or r.position.y<0:
				warnings.append([app.S.screen,app.S.lang,n.text,r])
			if n is Button and not n.text.is_empty():
				var font:Font=n.get_theme_font("font")
				var width:=font.get_string_size(n.text,HORIZONTAL_ALIGNMENT_LEFT,-1,n.get_theme_font_size("font_size")).x
				if width>r.size.x-10: warnings.append(["button",app.S.lang,n.text,r.size.x,width])

func run():
	app=MeasuredGame.new()
	app.g.file_base="user://layout-"+str(OS.get_process_id())
	root.add_child(app)
	app.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await process_frame
	for lang in 2:
		app.S.lang=lang
		app.S.screen="comic"
		app.S.comic=-1
		for page in app.comic_frames(-1).size():
			app.S.page=page
			await inspect_screen()
		app.S.screen="map"
		for route in range(25):
			app.S.route=route
			for step in 5:
				app.S.step=step
				for branch in (["road","elite","letter"] if step==2 else ["road"]):
					app.S.branch=branch
					await inspect_screen()
		for d in 8:
			app.S.route=d*3+1
			app.S.step=2
			app.g.battle("elite")
			app.S.battle_bread=true
			await inspect_screen()
			app.overlay="rules"
			app.rules_tab=2
			await inspect_screen()
			app.overlay=""
			app.S.route=d*3+2
			app.S.step=4
			app.g.battle("boss")
			app.S.phase=2
			await inspect_screen()
			app.S.screen="victory"
			await inspect_screen()
			app.S.screen="battle"
			app.overlay="rules"
			for tab in 4:
				app.rules_tab=tab
				app.rules_item=0
				await inspect_screen()
			app.overlay=""
			app.S.screen="map"
			await inspect_screen()
			app.S.comic=d
			app.S.screen="comic"
			app.S.page=0
			await inspect_screen()
			app.S.page=1
			await inspect_screen()
		app.S.repairs=3
		app.S.relics=[0,5,7]
		app.S.reward=[2,3,6]
		app.S.pending=3
		app.S.ending=1
		app.S.letters=[0,1,2,3,4,5,6,7]
		app.S.decisions={14:0,18:0}
		app.S.mail_straps=1
		app.S.screen="comic"
		for id in range(9,26)+range(41,48)+[8]:
			app.S.comic=id
			for page in app.comic_frames(id).size():
				app.S.page=page
				await inspect_screen()
		for view in ["victory","defeat","shop","forge","reward","replace","choice","credits"]:
			app.S.screen=view
			await inspect_screen()
		app.S.screen="victory"
		app.S.route=0
		app.S.step=1
		app.S.order_paid=true
		app.S.stats={0:11}
		await inspect_screen()
		app.g.open_starter_drawer()
		await inspect_screen()
		app.S.starter_drawer=false
		app.S.screen="reward"
		for id in 8:
			app.S.reward=[id]
			app.inspected_relic=id
			await inspect_screen()
		for o in ["pause","journal"]:
			app.overlay=o
			await inspect_screen()
		app.overlay=""
	if warnings: printerr("LAYOUT FAIL ",warnings)
	print("LAYOUTS ",layouts," SIZE ",root.size," WARNINGS ",warnings.size())
	for i in 2: DirAccess.remove_absolute(ProjectSettings.globalize_path(app.g.file_base+str(i)+".sav"))
	quit(0 if warnings.is_empty() else 1)

