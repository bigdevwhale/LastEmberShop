extends SceneTree

const Caravan=preload("res://game/caravan.gd")
const Driver=preload("res://tests/driver.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var g:=Caravan.new()
	g.file_base="user://campaign-"+str(OS.get_process_id())
	g.fresh()
	g.board.rng.seed=119302
	var completed:=0
	var turns:=0
	var battles:=0
	var losses:=0
	var endings_ok:=false
	var endless_ok:=false
	var objectives:={}
	var boss_ids:={}
	var prior_route:=-1
	var phases:={}
	for action in 8000:
		match str(g.s.screen):
			"comic": g.advance_comic(0)
			"battle":
				if not g.s.tutorial and g.s.turn==0:
					battles+=1
					objectives[g.s.objective]=true
					if g.s.chief: boss_ids[g.district()]=true
				if g.s.chief and g.s.phase==2: phases[g.district()]=true
				if g.s.turn>140:
					printerr("Stalled ",g.s.route," ",g.s.objective)
					quit(1)
					return
				var mv:=Driver.suggest(g)
				if mv.is_empty() or not g.play(mv[0],mv[1]):
					printerr("Unplayable route ",g.s.route)
					quit(1)
					return
				turns+=1
			"victory": g.after_victory()
			"defeat":
				losses+=1
				g.new_run()
			"map":
				if g.s.route!=prior_route:
					print("Route ",g.s.route+1,"; battles ",battles,"; turns ",turns)
					prior_route=g.s.route
				if g.s.route==25:
					endless_ok=true
					break
				var path="boss" if g.s.step==4 else "road"
				if g.s.step==2:
					if g.neighbors_at_fork(): path="baker"
					elif g.s.branch=="elite": path="forge"
					else: path="rest"
				if g.s.step==3 and g.s.route%2 and g.s.money>=6: path="forge"
				if g.s.step==1 and g.s.route%3==2: path="elite"
				g.stop_at(path)
			"reward": g.claim(-1 if g.s.reward.is_empty() else g.s.reward[0])
			"forge": g.buy_supplies(0 if g.s.money>=6 else -1)
			"replace": g.replace_relic(g.s.relics[0])
			"shop":
				completed+=1
				g.repair()
				g.continue_road()
			"choice":
				var fork:=Caravan.new()
				fork.file_base=g.file_base
				fork.restore()
				fork.finish(1)
				g.finish(0)
				endings_ok=g.s.ending==0 and fork.s.ending==1 and g.s.screen=="comic" and fork.s.screen=="comic" and g.s.comic==8
			"credits": g.s.screen="shop"
		if endless_ok: break
	var ok:bool=completed>=25 and objectives.size()==6 and boss_ids.size()==8 and phases.size()==8 and g.s.letters.size()==8 and g.s.memories.filter(func(m): return m<40).size()==16 and g.s.memories.filter(func(m): return m>40).size()==7 and g.s.decisions.size()==2 and endings_ok and endless_ok
	print("CAMPAIGN PASS ",ok," routes ",completed," fights ",battles," turns ",turns," defeats ",losses," objectives ",objectives.keys()," second phases ",phases.keys())
	for i in 2: DirAccess.remove_absolute(ProjectSettings.globalize_path(g.file_base+str(i)+".sav"))
	quit(0 if ok else 1)

