extends SceneTree

# Store screenshots: the same six scenes in Russian and English (docs/screenshots/<lang>/).
const Game=preload("res://game/main.gd")
var app

func _initialize() -> void:
	run.call_deferred()

func shot(path:String) -> void:
	for i in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)

func scene(name:String) -> void:
	var s:Dictionary=app.S
	app.overlay=""
	match name:
		"1-prologue":
			s.screen="comic"; s.comic=-1; s.page=0
		"2-battle":
			s.upgrades={}; s.route=0; s.step=4; s.relics=[0,3]; s.hp=27; s.screen="map"
			app.g.board.rng.seed=4471
			app.g.battle("boss")
			s.intent=1
		"3-road":
			s.upgrades={}; s.route=4; s.step=1; s.branch=""; s.hp=24; s.money=9; s.screen="map"
		"4-relics":
			s.screen="reward"; s.reward=[13,4,15]; s.starter_drawer=false; app.inspected_relic=13
		"5-workshop":
			s.screen="shop"; s.wax=9; s.repairs=2; s.letters=[0,1,2]; s.upgrades={"hull":1}; app.shop_tab=1
		"6-daybreak":
			s.screen="credits"; s.ending=0; s.won=74; s.letters=[0,1,2,3,4,5,6,7]; s.time_log=[8100.0,2400.0,1500.0,2700.0]
	app.render()

func run() -> void:
	app=Game.new()
	app.g.file_base="user://promo-"+str(OS.get_process_id())
	root.add_child(app)
	app.S.theme_chosen=true
	app.S.dark=false # screenshots stay light whatever the system theme
	app.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in 5: await process_frame
	for lang in ["ru","en"]:
		var dir:String="res://docs/screenshots/"+lang+"/"
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
		app.S.lang=0 if lang=="ru" else 1
		app.S.seen_intro=true
		for name in ["1-prologue","2-battle","3-road","4-relics","5-workshop","6-daybreak"]:
			scene(name)
			await shot(dir+name+".png")
	for i in 2: DirAccess.remove_absolute(ProjectSettings.globalize_path(app.g.file_base+str(i)+".sav"))
	print("PROMO DONE")
	quit(0)
