extends SceneTree

const Caravan=preload("res://game/caravan.gd")
const Board=preload("res://game/board.gd")
var g:=Caravan.new()
var failures:=0

func check(ok:bool,what:String) -> void:
	if not ok:
		failures+=1
		printerr("FAIL ",what)

func resume() -> RefCounted:
	var saved:=Caravan.new()
	saved.file_base=g.file_base
	saved.restore()
	return saved

# Find a clean finishing swap and a gear match that leaves the guard standing.
func alternatives() -> Dictionary:
	var options:={}
	for move in g.board.moves():
		var probe:=Board.new()
		probe.tiles=g.board.tiles.duplicate()
		probe.rng.state=g.board.rng.state
		var totals:=[0,0,0,0,0]
		for wave in probe.swap(move[0],move[1],g.s.gravity):
			for i in 5: totals[i]+=wave.counts[i]
		var damage:int=totals[0]
		if damage>0 and totals[4]<3: options["finish"]=move
		if damage==0 and totals[4]>=3: options["order"]=move
	return options

func _initialize() -> void:
	g.file_base="user://deliveries-"+str(OS.get_process_id())
	g.fresh()
	g.board.rng.seed=19091
	g.s.route=6
	g.s.step=1
	g.battle("road")
	g.s.orders=[4]
	g.s.enemy=1
	g.s.intent=1
	var moves:=alternatives()
	for attempt in 50:
		if moves.size()==2: break
		g.board.generate()
		moves=alternatives()
	check(moves.size()==2,"one board offers two different decisions")
	if moves.size()==2:
		g.persist()
		var delayed:Caravan=resume()
		var hit:Array=moves.finish
		g.play(hit[0],hit[1])
		check(g.s.screen=="victory" and g.s.vouchers==0 and not g.report.strike,"quick victory despite open order")
		g=delayed
		var gears:Array=moves.order
		g.play(gears[0],gears[1])
		check(g.s.screen=="battle" and g.s.orders_done==1 and g.report.lost>0,"complete order and take announced strike")
		hit=alternatives().get("finish",[])
		check(not hit.is_empty(),"finisher after deliberate delay")
		if not hit.is_empty(): g.play(hit[0],hit[1])
		check(g.s.screen=="victory" and g.s.vouchers==1 and g.s.order_paid,"order pays one voucher on victory")
		g=resume()
		g.win()
		check(g.s.vouchers==1,"reopening victory never duplicates payment")
		g.after_victory()
		g.stop_at("forge")
		g.s.money=0
		g.buy_supplies(1)
		g=resume()
		g.buy_supplies(1)
		check(g.s.next_guard==6 and g.s.money==0 and g.s.vouchers==0,"voucher exchanged once without money")
	g.fresh()
	g.s.route=0
	g.s.step=1
	g.battle("road")
	g.win()
	g.after_victory()
	g=resume()
	check(g.s.screen=="reward" and g.s.starter_drawer and g.s.reward==[0,2,3],"three starter builds after bakery")
	g.claim(3)
	g=resume()
	g.claim(3)
	check(g.s.relics==[3] and g.s.step==2 and g.s.screen=="map","starter reward survives restart once")
	g.stop_at("baker")
	g=resume()
	check(g.s.step==3 and g.s.packed_bread,"baker supplies bread and opens forge road")
	g.stop_at("forge")
	g.buy_supplies(-1)
	g.claim(g.s.reward[0])
	g.stop_at("boss")
	g.s.hp=22
	var turns:int=g.s.turn
	check(g.eat_bread() and g.s.hp==28 and g.s.turn==turns,"bread restores six health without moving")
	g=resume()
	check(not g.eat_bread() and not g.s.packed_bread,"bread cannot be consumed twice after resume")
	g.s.step=2
	g.s.screen="map"
	g.stop_at("ferry")
	g=resume()
	check(g.s.step==4 and g.s.branch=="ferry" and not g.s.packed_bread,"ferry bypasses forge and drawer")
	g.s.unlocked=3
	g.new_run()
	check(g.s.reward==[0,2,3] and g.s.screen=="reward" and g.s.vouchers==0,"fresh run offers builds again")
	g.claim(2)
	check(g.s.relics==[2] and g.s.route==3 and g.s.step==0,"starter does not skip the first encounter")
	g.s.kit=4
	g.new_run()
	check(g.s.relics==[4] and g.s.screen=="map","selected workshop kit goes straight to road")
	for goal in ["lantern","ice","beacon","survive","cargo"]:
		g.battle("road")
		g.s.objective=goal
		g.s.chief=false
		g.s.enemy=0
		g.s.cargo=0
		check(not g.complete(),"unfinished delivery blocks victory: "+goal)
	for i in 2: DirAccess.remove_absolute(ProjectSettings.globalize_path(g.file_base+str(i)+".sav"))
	print("DELIVERY CHOICES failures ",failures)
	quit(1 if failures else 0)
