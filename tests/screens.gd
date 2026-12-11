extends SceneTree

const Game=preload("res://game/main.gd")
const Driver=preload("res://tests/driver.gd")
var app
var profile: String
var failed:=false
var shot_dir:="res://build/screens/"
var compact:=false

func _initialize() -> void:
	run.call_deferred()

func wait_frames(n:=2) -> void:
	for i in n: await process_frame

func click(at:Vector2,down:bool) -> void:
	var ev:=InputEventMouseButton.new()
	ev.button_index=MOUSE_BUTTON_LEFT
	ev.pressed=down
	ev.position=at
	ev.global_position=at
	root.push_input(ev,true)

# A first-visit note covers the screen once: photograph it, then close it.
func clear_tip() -> void:
	if app.tip_open=="": return
	var key:String=app.tip_open
	await shot("tip-"+key)
	for node in app.canvas.get_children():
		if node is Button and node.text in ["Got it","Понятно"]:
			var at:Vector2=node.get_global_rect().get_center()
			click(at,true)
			click(at,false)
			await wait_frames()
	check(app.tip_open=="" and key in app.S.tips,"first-visit note "+key+" closes and stays closed")

func tap_button(fragment:String) -> bool:
	await clear_tip()
	for node in app.canvas.get_children():
		if node is Button and fragment in node.text and not node.disabled:
			var at:Vector2=node.get_global_rect().get_center()
			click(at,true)
			click(at,false)
			await wait_frames()
			return true
	printerr("No button ",fragment," on ",app.S.screen," / ",app.overlay)
	failed=true
	return false

func shot(name:String) -> void:
	await wait_frames(2)
	await RenderingServer.frame_post_draw
	var im:=root.get_texture().get_image()
	if im and not im.is_empty():
		im.save_png(shot_dir+name+".png")
	else:
		printerr("Empty screenshot ",name)
		failed=true

func check(ok:bool,msg:String) -> void:
	if not ok:
		failed=true
		printerr("FAIL ",msg)

func turn(pair:Array,swipe:bool) -> void:
	var f=app.field
	var a:Vector2=f.get_global_transform()*f.center(pair[0])
	var b:Vector2=f.get_global_transform()*f.center(pair[1])
	click(a,true)
	if swipe:
		click(b,false)
	else:
		click(a,false)
		click(b,true)
		click(b,false)
	await wait_frames()
	var guard:=Time.get_ticks_msec()+8000
	while app.busy and Time.get_ticks_msec()<guard: await process_frame
	await create_timer(0.18,true,false,true).timeout

func run() -> void:
	compact="--compact" in OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(shot_dir))
	profile="user://screen-"+str(OS.get_process_id())
	app=Game.new()
	app.g.file_base=profile
	root.add_child(app)
	app.S.theme_chosen=true
	app.S.dark=false # screenshots stay light whatever the system theme
	app.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await wait_frames(5)
	if "--guards" in OS.get_cmdline_user_args():
		for district in 8:
			app.S.route=district*3
			app.S.step=2
			app.S.screen="map"
			app.render()
			var preview:Array=app.path_info("elite")
			app.choose_path("elite")
			check(app.S.guard==district and preview[0]==app.foe_art(app.S.guard,false),"atlas matches battle portrait")
			await shot("guard-"+str(district))
		done()
		return
	if "--story" in OS.get_cmdline_user_args():
		await story_screens()
		done()
		return
	if "--motion" in OS.get_cmdline_user_args():
		# frames caught in the middle of a move: tiles in flight, then the last ember
		app.g.new_run(false)
		app.S.relics=[3]
		app.S.route=4
		app.S.step=1
		app.S.screen="map"
		app.g.board.rng.seed=4411
		app.g.battle("road",false)
		app.render()
		await wait_frames(3)
		var first:Array=Driver.suggest(app.g)
		var f=app.field
		click(f.get_global_transform()*f.center(first[0]),true)
		click(f.get_global_transform()*f.center(first[1]),false)
		await create_timer(0.36,true,false,true).timeout
		await shot("40-tiles-in-flight")
		while app.busy: await process_frame
		app.S.hp=2
		app.S.armor=0
		app.S.intent=1
		app.S.hits=2
		app.render()
		await shot("41-heavy-strike")
		# a move away from the root, so nothing calls the strike off
		var second:Array=[]
		for mv in app.g.board.moves():
			var trial=app.g.get_script().new()
			trial.dry=true
			trial.s=app.S.duplicate(true)
			trial.board.tiles=app.g.board.tiles.duplicate()
			trial.board.rng.state=app.g.board.rng.state
			trial.play(mv[0],mv[1])
			if trial.report.get("ember",false):
				second=mv
				break
		check(not second.is_empty(),"a move that lets the strike land")
		f=app.field
		click(f.get_global_transform()*f.center(second[0]),true)
		click(f.get_global_transform()*f.center(second[1]),false)
		var limit:=Time.get_ticks_msec()+6000
		while not app.g.report.get("ember",false) and Time.get_ticks_msec()<limit: await process_frame
		check(app.g.report.get("ember",false),"the last ember lit")
		while app.busy and Time.get_ticks_msec()<limit:
			await process_frame
			for node in app.canvas.get_children():
				if node is Label and ("уголёк!" in node.text):
					await shot("42-last-ember")
					limit=0
					break
		while app.busy: await process_frame
		await shot("43-after-ember")
		done()
		return
	if compact:
		await shot("compact-ru-prologue")
		await tap_button("Русский / English")
		await shot("compact-en-prologue")
		await tap_button("Skip")
		await shot("compact-en-board")
		await tap_button("Ⅱ")
		await tap_button("Русский")
		await tap_button("Продолжить")
		await shot("compact-ru-board")
		await tap_button("Памятка")
		await shot("compact-ru-guide")
		done()
		return
	await shot("01-prologue")
	await tap_button("Дальше")
	await shot("01b-prologue-jan")
	await tap_button("Дальше")
	await shot("01c-prologue-embers")
	await tap_button("Дальше")
	await shot("01d-prologue-dome")
	await tap_button("Дальше")
	await shot("01e-prologue-guards")
	await tap_button("Подъехать к воротам")
	await shot("02-mara")
	await tap_button("Постучать")
	await tap_button("Присмотреться")
	await shot("02-lantern")
	await tap_button("Зажечь фонарь")
	app.g.board.rng.state=app.S.rng
	for n in 3:
		if app.S.screen!="battle" or not app.S.tutorial: break
		await turn(app.S.lesson_path[app.S.tutorial-1],n%2==0)
	check(app.S.screen=="battle" and app.S.seen_intro and app.S.step==1,"tutorial by two taps and swipe")
	if failed:
		done()
		return
	await shot("03-battle")
	await tap_button("Памятка")
	await shot("26-guide-coals")
	await tap_button("Особые")
	await tap_button("Взрыв")
	check(app.rules_tab==1 and app.rules_item==1,"field guide opens blast diagram")
	await tap_button("Испытать")
	await shot("13-guide-blast")
	await tap_button("Страж")
	await shot("14-guide-foe")
	await tap_button("Сумка")
	await shot("27-guide-pack")
	await tap_button("Вернуться")
	check(app.overlay=="" and app.S.screen=="battle","field guide returns to fight")
	var prev:Array=app.g.board.tiles.duplicate()
	var turn_id:int=app.S.turn
	await tap_button("Ⅱ")
	await shot("15-pause-battle")
	await tap_button("Дорожный журнал")
	await shot("18-mail")
	await tap_button("О Маре")
	await shot("19-mara-profile")
	await tap_button("Дальше")
	await tap_button("Дальше")
	await tap_button("В журнал")
	for node in app.canvas.get_children():
		if node is Button and node.accessibility_name=="Детский фонарь":
			var spot:Vector2=node.get_global_rect().get_center()
			click(spot,true)
			click(spot,false)
			await wait_frames()
			break
	check(app.overlay=="read","open the featured letter")
	await tap_button("Пропустить")
	await tap_button("К привалу")
	await tap_button("English")
	await tap_button("Continue")
	check(app.g.board.tiles==prev and app.S.turn==turn_id,"midfight language")
	await shot("04-battle-en")
	await tap_button("Rules")
	await shot("28-guide-en")
	await tap_button("Return")
	await tap_button("Tongs")
	if app.tool_mode:
		var at:Vector2=app.field.get_global_transform()*app.field.center(0)
		click(at,true)
		click(at,false)
		await wait_frames()
		await shot("05-tool-preview")
		var pos_btn:=Vector2.ZERO
		for n in app.canvas.get_children():
			if n is Button and "Use tool" in n.text: pos_btn=n.get_global_rect().get_center()
		click(pos_btn,true)
		click(pos_btn,false)
		click(pos_btn,true)
		click(pos_btn,false)
		await create_timer(2.0).timeout
		check(app.S.turn==turn_id+1,"double confirmation spends one turn")
	var guard:=0
	while app.S.screen=="battle" and guard<60:
		await turn(Driver.suggest(app.g),false)
		guard+=1
	check(app.S.screen=="victory","first victory via field")
	var bakery_heading:=false
	for node in app.canvas.get_children():
		if node is Label and node.text=="The oven is lit": bakery_heading=true
	check(bakery_heading,"first delivery shows the bakery")
	await shot("06-victory")
	if failed:
		done()
		return
	await tap_button("Ⅱ")
	await tap_button("Русский")
	await tap_button("Продолжить")
	await shot("delivery-ru")
	await tap_button("Выбрать реликвию")
	check(app.S.reward==[0,2,3] and app.S.starter_drawer,"first delivery opens three builds")
	await shot("starter-relics-ru")
	await tap_button("Взять в дорогу")
	check(app.S.relics==[0] and app.S.step==2,"starter relic leads to the neighbours")
	await shot("fork-ru")
	await tap_button("Ⅱ")
	await tap_button("English")
	await tap_button("Continue")
	await shot("07-atlas")
	# Route cards have visual labels over native buttons.
	await row(0)
	check(app.S.screen=="map" and app.S.packed_bread and app.S.step==3,"baker supplies bread and opens the forge road")
	await row(1)
	check(app.S.screen=="forge","baker road visits forge")
	await tap_button("Leave without buying")
	check(app.S.screen=="reward","forge road reaches relic drawer")
	await clear_tip()
	await shot("08-reward")
	await tap_button("Ⅱ")
	await tap_button("Русский")
	await shot("16-camp")
	await tap_button("Продолжить")
	await shot("17-crate")
	await tap_button("Ⅱ")
	await tap_button("English")
	await tap_button("Continue")
	await tap_button("Pack this relic")
	await row(0)
	check(app.S.chief and app.S.screen=="battle","opening elite Bell Keeper")
	check(app.S.battle_bread,"bread reaches the next fight")
	await tap_button("Ⅱ")
	await tap_button("Русский")
	await tap_button("Продолжить")
	await shot("09-bell")
	var phase_two:=false
	for n in 90:
		if app.S.screen!="battle": break
		await turn(Driver.suggest(app.g),true)
		if app.S.phase==2 and app.S.screen=="battle" and not phase_two:
			await shot("10-bell-phase-two")
			phase_two=true
	check(app.S.screen=="victory","beat bell keeper")
	await tap_button("Ⅱ")
	await tap_button("English")
	await tap_button("Continue")
	await tap_button("Return to the shop")
	check(app.S.screen=="comic" and app.S.comic==10,"first route reveals Mara’s memory")
	await tap_button("Next")
	await tap_button("Return to the shop")
	await shot("11-shop")
	await tap_button("Upgrades")
	await shot("11b-shop-upgrades")
	await tap_button("Tools")
	await row(0)
	check(app.S.repairs==1,"repair unlocked bellows")
	await tap_button("Begin a new run")
	# Replay with a cascade build after playing the first route with counterattacks.
	for node in app.canvas.get_children():
		if node is Button and node.accessibility_name=="Echo Spring":
			var spot:Vector2=node.get_global_rect().get_center()
			click(spot,true)
			click(spot,false)
			await wait_frames()
			break
	await tap_button("Pack this relic")
	check(app.S.route==1 and app.S.screen=="map" and app.S.relics==[3],"next run at next unfinished route with a different build")
	# Continue the actual run. Prefer coins over defence and take fights at each fork.
	app.g.board.rng.seed=921
	Engine.time_scale=3.0
	for action in 400:
		match str(app.S.screen):
			"defeat": break
			"map": await row(0)
			"battle": await turn(Driver.suggest(app.g,true),action%2==0)
			"victory":
				var next_text:="Return to the shop" if app.S.step==4 else ("Open the drawer" if app.S.step==3 else "Choose a road")
				await tap_button(next_text)
			"reward": await tap_button("Pack this relic")
			"forge": await tap_button("Leave without buying")
			"replace": await tap_button("Trade relics")
			"shop": await tap_button("Travel on")
			"comic": await tap_button("Skip")
		if app.S.screen=="defeat" or failed: break
	Engine.time_scale=1.0
	check(app.S.screen=="defeat","defeat through board input")
	await shot("12-defeat")
	await tap_button("Begin a new run")
	await tap_button("Pack this relic")
	check(app.S.screen=="map" and app.S.hp==32 and app.S.repairs==1,"defeat retry retains repairs")
	done()

func row(which:int) -> void:
	await clear_tip()
	var i:=0
	for n in app.canvas.get_children():
		if n is Button and n.text=="":
			if i==which:
				var at:Vector2=n.get_global_rect().get_center()
				click(at,true)
				click(at,false)
				await wait_frames()
				return
			i+=1
	check(false,"missing choice card")

func story_screens() -> void:
	# a new town greets Mara once, then hands over to the road
	app.S.route=3
	app.S.step=0
	app.S.screen="map"
	app.g.greet_town()
	app.render()
	await shot("19b-arrival")
	await tap_button("Дальше")
	await shot("19c-arrival-guard")
	await tap_button("В путь")
	check(app.S.screen=="map" and 41 in app.S.memories,"arrival plays once and returns to the road")
	app.g.greet_town()
	check(app.S.screen=="map","arrival does not repeat")
	# the town chief speaks before the fight
	app.S.step=4
	app.S.route=5
	app.g.board.rng.seed=77
	app.g.battle("boss")
	app.render()
	await shot("19d-boss-words")
	app.S.route=6
	app.S.step=4
	app.S.screen="map"
	app.g.open_memory(14,"shop")
	app.render()
	await tap_button("Дальше")
	await tap_button("Дальше")
	await shot("20-ferry-choice")
	var coins:int=app.S.money
	await tap_button("Провести паром")
	check(app.S.screen=="shop" and app.S.money==coins+5,"rowing pays the promised fare")
	app.S.route=12
	app.S.step=0
	app.g.battle("road")
	app.g.board.rng.seed=901
	app.render()
	Engine.time_scale=3.0
	for move in 60:
		if app.S.screen!="battle": break
		await turn(Driver.suggest(app.g),move%2==0)
	check(app.S.screen=="victory","deliver mail through the cargo battle")
	await tap_button("Вскрыть конверт")
	await tap_button("Дальше")
	await shot("21-post")
	await tap_button("Дальше")
	await tap_button("Послать сестре")
	check(app.S.screen=="map" and app.S.decisions[18]==0,"post returns to the saved fork")
	app.S.money=9
	app.S.vouchers=0
	app.g.stop_at("forge")
	app.render()
	await shot("22-forge")
	await row(1)
	check(app.S.money==5 and app.S.next_guard==6,"purchase through shop drawer")
	app.S.route=23
	app.S.step=4
	app.S.hp=32
	app.S.upgrades={"hook":1}
	app.S.relics=[8,11,12,14]
	app.g.battle("boss")
	app.render()
	await shot("30-relic-strip")
	app.S.screen="reward"
	app.S.reward=[12,13,15]
	app.inspected_relic=13
	app.render()
	await shot("29-new-relics")
	app.S.screen="battle"
	app.S.reward=[]
	app.overlay="pause"
	app.render()
	await shot("31-pause-difficulty")
	app.S.dark=true
	app.render()
	await shot("32-dark-pause")
	app.overlay=""
	app.render()
	await shot("33-dark-battle")
	app.S.screen="map"
	app.render()
	await shot("34-dark-atlas")
	app.S.screen="shop"
	app.render()
	await shot("35-dark-shop")
	app.S.dark=false
	app.S.screen="battle"
	app.overlay=""
	app.render()
	for move in 90:
		if app.S.screen!="battle": break
		await turn(Driver.suggest(app.g),move%2==1)
	check(app.S.screen=="victory","finish the final boss on the board")
	if failed: return
	await tap_button("Вернуться в лавку")
	await tap_button("Дальше")
	await tap_button("Закрыть письмо")
	check(app.S.screen=="choice","last letter opens final choice")
	var fork:Dictionary=app.S.duplicate(true)
	await shot("23-final-choice")
	await tap_button("Разделить огонь")
	check(app.S.screen=="comic" and app.S.ending==0,"sharing ending opens the epilogue")
	await shot("24-ending-shared")
	await tap_button("Дальше")
	await shot("24b-epilogue-shared")
	await tap_button("Дальше")
	await tap_button("Последняя страница")
	check(app.S.screen=="credits","epilogue leads to the credits")
	await tap_button("Титры и благодарности")
	check(app.overlay=="colophon","credits are accessible")
	await tap_button("К эпилогу")
	await tap_button("Отправиться в путь")
	await tap_button("Ехать дальше")
	check(app.S.route==24 and app.S.screen=="map","endless map after credits")
	app.g.s=fork
	app.S.lang=1
	app.render()
	await tap_button("Keep the hearth")
	await shot("25-ending-hearth")
	await tap_button("Next")
	await tap_button("Next")
	await shot("25b-epilogue-hearth")
	await tap_button("The last page")
	check(app.S.screen=="credits" and app.S.ending==1,"hearth ending through normal UI")
	Engine.time_scale=1.0

func done() -> void:
	for i in 2:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(profile+str(i)+".sav"))
	print("SCREEN PASS ",not failed," SIZE ",root.size)
	quit(1 if failed else 0)

