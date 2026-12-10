extends RefCounted

const Board = preload("res://game/board.gd")

# blind hides the refill order, like a human who cannot see the tiles still to fall.
static func suggest(g,losing:=false,blind:=false) -> Array:
	if g.s.tutorial: return g.s.lesson_path[g.s.tutorial-1]
	var best:=[]
	var high:=-1e30
	var s: Dictionary=g.s
	for mv in g.board.moves():
		var b:=Board.new()
		b.tiles=g.board.tiles.duplicate()
		b.rng.state=g.board.rng.state
		if blind: b.rng.seed=int(g.s.turn)*7919+mv[0]*31+mv[1]
		var waves:=b.swap(mv[0],mv[1],s.gravity)
		var points:=0.0
		for wave in waves:
			var c:Array=wave.counts
			points+=g.coal_damage()*c[0]+0.15*(c[1]+c[2])+0.12*c[4]+0.10*c[3]+wave.made.size()
			points+=0.8*mini(c[2],g.max_hp()-s.hp)
			if s.intent<=2: points+=1.1*mini(c[1],maxi(0,g.forecast_damage()-s.armor))
			if s.rule in [0,1] and g.touches(wave.hit,s.mark): points+=1.3
			if s.objective=="ice":
				for p in s.ice:
					if g.touches(wave.hit,p): points+=16
			if s.objective=="beacon" and s.progress<s.needed and g.touches(wave.hit,s.beacons[s.progress]): points+=32
			if s.objective=="survive": points+=1.5*(c[1]+c[2])
		if s.objective=="lantern":
			if b.delivered: points+=1000
			else:
				var p:int=g.board.tiles.find(Board.LANTERN)
				var future:int=b.tiles.find(Board.LANTERN)
				points+=45*(int(future/7)-int(p/7))
				for w in waves:
					for h in w.hit:
						if h>p: points+=1.5/(absi(h%7-p%7)+1)
		if losing:
			points=0.0
			for wave in waves:
				var c:Array=wave.counts
				points-=14*c[1]+18*c[2]+2*c[0]
				if g.touches(wave.hit,s.mark): points-=100
			if b.delivered: points-=80
		if points>high:
			high=points
			best=mv
	return best

