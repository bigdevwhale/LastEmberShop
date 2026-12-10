extends SceneTree

const Caravan=preload("res://game/caravan.gd")
const Guards=preload("res://game/road_guards.gd")
var g:=Caravan.new()
var failures:=0

func check(ok:bool,what:String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL ",what)

func wave(counts:Array,made:Dictionary={}) -> Dictionary:
	return {"counts":counts,"hit":[],"made":made}

func start_fight(id:int) -> void:
	g.fresh()
	g.s.screen="map"
	g.s.route=id*3
	g.s.step=2
	g.stop_at("elite")
	check(g.s.screen=="battle" and g.s.guard==id and not g.s.chief,"elite fork spawns guard "+str(id))
	g.s.enemy=100
	g.s.orders=[]
	g.s.intent=2
	g.s.seal=2

func _initialize() -> void:
	g.file_base="user://guard-test-"+str(OS.get_process_id())
	var quiet:=[wave([0,0,0,0,0])]
	for id in 8:
		start_fight(id)
		var waves:=[wave([0,0,0,0,0])]
		var before_power:=g.forecast_damage()
		var ice:int=g.s.ice.size()
		match id:
			Guards.ROOK: waves=[wave([0,0,0,3,0])]
			Guards.BOAR: waves=[wave([0,3,0,0,0])]
			Guards.SNAIL: waves=[wave([0,0,0,3,0]),wave([0,0,0,0,3])]
			Guards.MAGPIE: waves=[wave([0,0,0,0,3])]
			Guards.TOAD: waves=[wave([3,0,0,0,0])]
			Guards.OWL: waves=[wave([0,0,0,4,0],{20:8})]
			Guards.LYNX:
				g.s.intent=3
				g.apply_turn([wave([3,0,0,0,0])],false)
				check(g.s.enemy==97 and not g.s.countered,"mirror absorbs three")
				waves=[wave([3,0,0,0,0]),wave([0,0,0,3,0])]
		g.apply_turn(waves,id==Guards.CRAB)
		check(g.s.countered and g.report.get("counter",-1)==id,"counter after cascade "+str(id))
		match id:
			Guards.ROOK: check(g.forecast_damage()==before_power-3,"rook forecast")
			Guards.BOAR: check(g.s.enemy==96,"boar recoil; shields deal no damage")
			Guards.CRAB: check(g.s.enemy==94,"crab takes tool recoil")
			Guards.SNAIL: check(g.s.ice.size()==ice-1 and g.s.enemy==97,"snail chips one extra ice")
			Guards.OWL: check(g.forecast_damage()==0,"owl forecast")
			Guards.LYNX: check(g.s.enemy==91,"mixed turn bypasses mirror")
		var resume:=Caravan.new()
		resume.file_base=g.file_base
		resume.restore()
		check(resume.s.guard==id and resume.s.countered and resume.s.intent==g.s.intent,"save retains counter")
		g=resume
		var coins:int=g.s.money
		var charge:int=g.s.charge
		g.apply_turn(quiet,false)
		check(g.report.strike and not g.report.has("counter") and not g.s.countered,"rearms once after strike")
		if id==Guards.MAGPIE: check(g.s.money==coins,"gears prevented theft")
		if id==Guards.TOAD: check(g.s.charge==charge,"coals prevented drain")
		if id==Guards.OWL: check(g.report.lost==0 and g.s.hits==1,"silent beat counts")
		if id==Guards.ROOK: check(g.report.lost==before_power-3,"rook uses forecast")
		g.s.intent=1
		# keep Mara healthy so the last ember does not light and hand back a tool charge
		g.s.hp=g.max_hp()
		g.apply_turn(quiet,false)
		if id==Guards.MAGPIE: check(g.s.money==coins-3,"unprotected purse loses coins")
		if id==Guards.TOAD: check(g.s.charge==charge-3,"unprotected tool loses charge")
		g.s.step=4
		g.s.route=id*3+2
		g.battle("boss")
		check(g.s.chief and g.s.guard==-1,"boss keeps its own rules")
	g.s.erase("guard")
	g.s.erase("countered")
	g.persist()
	var legacy:=Caravan.new()
	legacy.file_base=g.file_base
	legacy.restore()
	check(legacy.s.guard==-1 and not legacy.s.countered,"legacy battle keeps previous enemy")
	for i in 2: DirAccess.remove_absolute(ProjectSettings.globalize_path(g.file_base+str(i)+".sav"))
	print("ROAD GUARDS failures ",failures)
	quit(1 if failures else 0)
