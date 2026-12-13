extends SceneTree

const Board=preload("res://game/board.gd")
const Caravan=preload("res://game/caravan.gd")
const Driver=preload("res://tests/driver.gd")
var failures:=0
var checks:=0

func check(ok:bool,what:String) -> void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",what)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var b:=Board.new()
	b.rng.seed=7391
	for seed_id in 160:
		b.generate()
		check(b.lines().is_empty(),"clean initial layout")
		var m:=b.moves()
		check(not m.is_empty(),"playable initial layout")
		var snapshot:=b.tiles.duplicate()
		for p in 48:
			if p%7<6 and not b.valid(p,p+1):
				check(b.swap(p,p+1).is_empty() and b.tiles==snapshot,"invalid swap leaves board intact")
				break
		var mv:Array=m[seed_id%m.size()]
		check(not b.swap(mv[0],mv[1]).is_empty(),"enumerated move resolves")
		check(b.lines().is_empty() and not b.moves(true).is_empty(),"cascade settles")
		b.tiles[8]=25
		b.tiles[17]=10+b.color_of(b.tiles[17])
		b.shuffle_safe()
		check(b.tiles[8]==25 and b.lines().is_empty() and not b.moves(true).is_empty(),"shuffle retains cargo and remains playable")
	b.tiles=[]
	for i in 49: b.tiles.append((i%7+i/7)%5)
	check(b.moves().is_empty(),"known dead board")
	b.shuffle_safe()
	check(not b.moves().is_empty() and b.lines().is_empty(),"dead board rescued")
	for a in range(1,5):
		for z in range(1,5):
			b.generate()
			b.tiles[24]=5*a
			b.tiles[25]=5*z+2
			var w:=b.swap(24,25)
			check(w.size()>0 and w[0].hit.size()>=7 and b.lines().is_empty(),"special pair %d/%d"%[a,z])
	for shape in [1,2,3,4]:
		b.tiles=[]
		for i in 49: b.tiles.append((i%7+i/7)%5)
		var pattern:Array={1:[21,22,23,24],2:[3,10,17,24],3:[16,17,18,24,31],4:[21,22,23,24,25]}[shape]
		for p in pattern: b.tiles[p]=4
		var matches:=b.groups()
		check(matches.any(func(group):return group.shape==shape),"shape %d"%shape)
	var g:=Caravan.new()
	g.file_base="user://unit-"+str(OS.get_process_id())
	g.fresh()
	g.board.rng.seed=18733
	g.start_tutorial()
	for i in 3:
		var pair:Array=g.s.lesson_path[i]
		check(g.play(pair[1],pair[0]),"tutorial accepts reversed taps")
	check(g.s.screen=="battle" and g.s.step==1 and g.s.turn==0,"lesson flows into fight")
	check(g.s.first_fight and not g.rule_on(0),"the first fight has no bell yet")
	var clone:=Caravan.new()
	clone.file_base=g.file_base
	check(clone.restore() and clone.s==g.s and clone.board.tiles==g.board.tiles,"reload exact committed state")
	var start:=g.s.duplicate(true)
	var initial:=g.board.tiles.duplicate()
	var rng_state:=g.board.rng.state
	var preview:=g.preview(0)
	check(g.s==start and g.board.tiles==initial and g.board.rng.state==rng_state,"tool preview pure")
	check(g.use_tool(0) and g.board.tiles==preview.tiles and g.s.turn==1,"tool preview matches execution")
	g.s.charge=0
	check(not g.use_tool(0) and g.s.turn==1,"empty charge rejected")
	g.reward()
	var id:int=g.s.reward[0]
	g.claim(id)
	clone=Caravan.new()
	clone.file_base=g.file_base
	clone.restore()
	clone.claim(id)
	check(clone.s.screen=="map" and clone.s.relics.count(id)==1,"reward reload idempotent")
	g.s.route=2
	g.s.step=4
	g.battle("boss")
	var intent:int=g.s.intent
	g.s.mark=48
	var w:={"counts":[0,0,0,3,0],"hit":[0,1,2],"made":{}}
	g.apply_turn([w,w,w,w],false)
	check(g.s.intent==intent-1 and g.s.turn==1,"four cascades cost exactly one tick")
	# every third strike is heavy
	var still:={"counts":[0,0,0,0,0],"hit":[0,1,2],"made":{}}
	g.s.route=1
	g.s.step=1
	g.battle("road")
	g.s.hits=2
	check(g.heavy_next() and g.forecast_damage()==ceili(g.s.power*1.5),"third strike is heavy")
	# the last ember keeps Mara standing once and hands back one use of the tool
	g.s.hp=3
	g.s.armor=0
	g.s.charge=0
	g.s.ember=true
	g.s.intent=1
	g.s.mark=48
	g.apply_turn([still],false)
	check(g.s.hp==1 and not g.s.ember and g.s.charge==Caravan.COST and g.s.screen=="battle" and g.report.get("ember",false),"last ember saves Mara once")
	check(g.s.intent==3 and not g.heavy_next(),"plain strike follows a heavy one")
	g.s.intent=1
	g.s.mark=48
	g.apply_turn([still],false)
	check(g.s.screen=="defeat","second deadly strike ends the run")
	# the bell rings from the second fight of the first road
	g.new_run(false)
	g.s.route=0
	g.s.step=4
	g.battle("boss")
	check(not g.s.first_fight and g.rule_on(0),"the bell comes in after the first fight")
	# a strap holds while armour takes a quarter of the strike
	g.new_run(false)
	g.s.route=12
	g.s.step=1
	g.battle("road")
	var blow:=g.forecast_damage()
	g.s.armor=ceili(blow/4.0)
	g.s.intent=1
	g.apply_turn([still],false)
	check(g.s.objective=="cargo" and g.s.cargo==g.s.straps,"armour for a quarter of the strike saves the strap")
	g.s.armor=0
	g.s.intent=1
	g.apply_turn([still],false)
	check(g.s.cargo==g.s.straps-1,"bare strike breaks a strap")
	g.s.difficulty=2
	g.battle("road")
	check(g.s.straps==4,"the storm adds a strap")
	g.s.difficulty=1
	# a wick lit on the strike turn halves the blow instead of stopping it
	g.new_run(false)
	g.s.route=15
	g.s.step=1
	g.battle("road")
	check(g.s.objective=="beacon" and g.s.needed==7,"a road beacon fight has seven wicks")
	var full:=g.forecast_damage()
	g.s.armor=0
	g.s.intent=1
	var hp_before:int=g.s.hp
	var lit:={"counts":[0,0,0,0,0],"hit":[g.s.beacons[0]],"made":{}}
	g.apply_turn([lit],false)
	check(g.s.progress==1 and g.report.get("softened",false) and hp_before-g.s.hp==ceili(full/2.0),"a lit wick takes half the strike")
	# the counter
	g.s.screen="shop"
	g.s.money=20
	g.s.wax=0
	g.open_counter()
	var deal:int=g.s.offers[0]
	check(g.s.offers.size()==3 and deal in [0,1],"counter always has a wax deal")
	check(g.trade(deal) and g.s.wax==Caravan.OFFERS[deal][3] and g.s.money==20-Caravan.OFFERS[deal][1],"a deal trades coins for wax")
	check(not g.trade(deal),"each deal is struck once")
	g.s.money=0
	check(not g.trade(g.s.offers[1]),"no coins, no deal")
	for i in 2:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(g.file_base+str(i)+".sav"))
	print("RULE CHECKS ",checks," FAILURES ",failures)
	quit(1 if failures else 0)

