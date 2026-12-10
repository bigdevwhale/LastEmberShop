extends SceneTree

const Game=preload("res://game/main.gd")
const Caravan=preload("res://game/caravan.gd")
var checks:=0
var failures:=0
func check(ok:bool,what:String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",what)

func _initialize() -> void:
	go.call_deferred()

func go() -> void:
	var a=Game.new()
	var path:="user://checkpoint-"+str(OS.get_process_id())
	a.g.file_base=path
	root.add_child(a)
	a.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await process_frame
	var g:Caravan=a.g
	g.s.route=7
	g.s.step=0
	g.battle("clock")
	a.render()
	var start:float=g.s.timer
	a._process(0.2)
	check(g.s.timer<start,"optional clock runs")
	a._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	var paused:float=g.s.timer
	a._process(9.0)
	check(g.s.timer==paused,"background freezes optional timer")
	var resume:=Caravan.new()
	resume.file_base=path
	resume.restore()
	check(resume.s.timer==paused and resume.board.tiles==g.board.tiles and resume.s.intent==g.s.intent,"suspend checkpoint")
	a._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	a.overlay="pause"
	a._process(1.0)
	check(g.s.timer==paused,"camp freezes optional timer")
	a.overlay=""
	a._process(0.1)
	check(g.s.timer<paused,"resume clock")
	var before:int=g.s.turn
	for tool in 3:
		g.s.tool=tool
		g.s.charge=18
		var cell:=-1
		for i in 49:
			if g.tool_legal(i):
				cell=i
				break
		var preview:=g.preview(cell)
		var prior:=g.board.tiles.duplicate()
		a.tool_mode=true
		a.tool_target=cell
		a.render()
		a.back()
		check(g.s.turn==before and prior==g.board.tiles and g.s.charge==18,"cancel leaves state for tool %d"%tool)
		check(g.use_tool(cell) and g.board.tiles==preview.tiles,"preview equals applied board for tool %d"%tool)
		before=g.s.turn
		var reloaded:=Caravan.new()
		reloaded.file_base=path
		reloaded.restore()
		check(reloaded.s==g.s and reloaded.board.rng.state==g.board.rng.state,"turn checkpoint includes RNG")
	g.s.relics=[1,2,3]
	g.s.reward=[5,6]
	g.s.screen="reward"
	g.claim(5)
	resume=Caravan.new()
	resume.file_base=path
	resume.restore()
	check(resume.s.screen=="replace" and resume.s.pending==5,"resume unfinished reward swap")
	resume.replace_relic(2)
	resume.replace_relic(1)
	check(resume.s.relics==[1,5,3],"only one shelf changed")
	var saved:=resume.s.duplicate(true)
	resume.s.money+=2
	resume.persist()
	var f:=FileAccess.open(path+str(resume.sequence%2)+".sav",FileAccess.WRITE)
	f.store_var(["incomplete"])
	f.close()
	var repair:=Caravan.new()
	repair.file_base=path
	repair.restore()
	check(repair.s==saved,"corrupt latest save falls back to prior complete turn")
	repair.s.route=7
	repair.s.screen="map"
	repair.s.step=2
	repair.s.money=7
	repair.stop_at("forge")
	g=Caravan.new()
	g.file_base=path
	g.restore()
	check(g.s.screen=="forge" and g.s.money==7,"buying supplies can resume before payment")
	g.buy_supplies(1)
	g.buy_supplies(1)
	check(g.s.step==3 and g.s.money==3 and g.s.next_guard==6,"one purchase per visit")
	g.open_memory(14,"shop")
	g.advance_comic(0)
	g.advance_comic(0)
	check(g.s.decisions[14]==0 and g.s.next_guard==10,"ferry choice stacks once with lining")
	g.battle("road")
	check(g.s.armor==10 and g.s.next_guard==0,"next fight receives the promised armour")
	g.battle("road")
	check(g.s.armor==0,"the same lining cannot pay out again")
	g.s.route=12
	g.s.step=0
	g.battle("road")
	g.s.cargo=2
	g.win()
	g.after_victory()
	check(g.s.screen=="comic" and g.s.comic==18 and g.s.mail_straps==2,"cargo delivery unlocks the actual letter")
	g.s.page=2
	g.persist()
	repair=Caravan.new()
	repair.file_base=path
	repair.restore()
	check(repair.s.page==2 and repair.s.story_return=="map","letter resumes at its saved page")
	repair.advance_comic(1)
	check(repair.s.screen=="map" and repair.s.step==1 and repair.s.decisions[18]==1,"letter answer resumes route")
	repair.s.unlocked=15
	for field in ["memories","decisions","story_return","next_guard"]: repair.s.erase(field)
	repair.persist()
	g=Caravan.new()
	g.file_base=path
	g.restore()
	check(g.s.memories.size()==10 and g.s.decisions.is_empty() and g.s.step==1,"old saves gain past chapters without invented answers")
	for district in 8:
		g.s.route=district*3+1
		g.s.step=4
		g.battle("boss")
		var wax:int=g.s.wax
		g.s.errand=g.errand_target()
		g.win()
		check(g.s.wax==wax+4,"optional town errand grants two extra wax")
	for i in 2: DirAccess.remove_absolute(ProjectSettings.globalize_path(path+str(i)+".sav"))
	print("CHECKPOINTS ",checks," FAILURES ",failures)
	quit(1 if failures else 0)

