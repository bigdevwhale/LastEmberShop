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
	for i in 2:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(g.file_base+str(i)+".sav"))
	print("RULE CHECKS ",checks," FAILURES ",failures)
	quit(1 if failures else 0)

