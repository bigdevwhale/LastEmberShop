extends SceneTree

# Plays the campaign with the test driver and reports how tense the fights are.
const Caravan=preload("res://game/caravan.gd")
const Driver=preload("res://tests/driver.gd")

func _initialize() -> void:
	run.call_deferred()

func play(difficulty:int,seed_value:int,routes:int) -> Dictionary:
	var g:=Caravan.new()
	g.file_base="user://balance-"+str(OS.get_process_id())
	g.fresh()
	g.s.difficulty=difficulty
	g.board.rng.seed=seed_value
	var m:={"fights":0,"defeats":0,"clean":0,"turns":0,"hits":0,"lost":0,"low":0,"actions":0}
	var start_hp:=0
	for action in 12000:
		m.actions=action
		match str(g.s.screen):
			"comic": g.advance_comic(0)
			"battle":
				if not g.s.tutorial and g.s.turn==0: start_hp=g.s.hp
				if g.s.turn>160: break
				var mv:=Driver.suggest(g,false,true)
				if mv.is_empty() or not g.play(mv[0],mv[1]): break
				if g.s.screen in ["victory","defeat"] and g.s.last_path!="lesson":
					m.fights+=1
					m.turns+=g.s.turn
					m.hits+=g.s.hits
					m.lost+=g.s.get("lost_hp",0)
					if g.s.hits==0: m.clean+=1
					if g.s.screen=="victory" and g.s.hp*2<g.max_hp(): m.low+=1
			"victory": g.after_victory()
			"defeat":
				m.defeats+=1
				g.new_run()
			"map":
				if g.s.route>=routes: break
				var path="boss" if g.s.step==4 else "road"
				if g.s.step==2:
					if g.neighbors_at_fork(): path="baker"
					elif g.s.branch=="elite": path="forge"
					else: path="rest"
				if g.s.step==3 and g.s.money>=6: path="forge"
				if g.s.step==1 and g.s.route%3==2 and g.s.hp>20: path="elite"
				g.stop_at(path)
			"reward": g.claim(-1 if g.s.reward.is_empty() else g.s.reward[0])
			"forge": g.buy_supplies(2 if g.s.hp<g.max_hp()-8 and g.s.money>=3 else (0 if g.s.money>=6 else -1))
			"replace": g.replace_relic(g.s.relics[0])
			"shop":
				g.repair()
				for u in ["hull","purse","oil","hook"]: g.buy_upgrade(u)
				g.continue_road()
			"choice": g.finish(0)
			"credits": g.s.screen="shop"
	for i in 2: DirAccess.remove_absolute(ProjectSettings.globalize_path(g.file_base+str(i)+".sav"))
	m.route=g.s.route
	return m

func run() -> void:
	var routes:=24
	for difficulty in [0,1,2]:
		var total:={"fights":0,"defeats":0,"clean":0,"turns":0,"hits":0,"lost":0,"low":0}
		var reached:=[]
		for seed_value in [119302,5521,90817]:
			var m:=play(difficulty,seed_value,routes)
			reached.append(m.route)
			for k in total: total[k]+=m[k]
		var f:float=maxf(1,total.fights)
		print("DIFFICULTY %d fights %d defeats %d | clean wins %.0f%% | turns/fight %.1f | strikes/fight %.2f | hp lost/fight %.1f | won below half hp %.0f%% | routes reached %s"%[difficulty,total.fights,total.defeats,100.0*total.clean/f,total.turns/f,total.hits/f,total.lost/f,100.0*total.low/f,str(reached)])
	quit(0)
