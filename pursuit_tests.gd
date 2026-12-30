extends SceneTree
const Sim=preload("res://sim.gd")
var errors=0
var checks=0
var sim=Sim.new()

func check(ok,msg):
	checks+=1
	if not ok:
		errors+=1
		push_error(msg)
	else: print("PASS ",msg)

func rush(t,hold=true):
	return {"a":"dash" if t==0 else "","m":Vector2.RIGHT if t<=2 else Vector2.ZERO,"follow":hold and t>=1}

func run():
	sim.reset()
	var times=[]
	var side_switch=false
	var rings=0
	var spent=0.0
	var a=sim.fighters[0]
	var b=sim.fighters[1]
	for t in range(90):
		var hp=b.hp
		sim.step({0:rush(t)})
		if t==13: spent=100.0-a.chi
		if b.hp!=hp and b.freeze>0: times.append(t+1)
		if a.move=="chase" and a.p.x>b.p.x and a.dir.x<0: side_switch=true
		for e in sim.events:
			if e[1]=="crater": rings+=1
	check(times==[7,20,29,35,49],"Five contact ticks "+str(times))
	check(side_switch,"Crossover ends facing the opponent")
	check(rings==1 and is_zero_approx(b.p.y),"One slam shockwave on landing")
	check(is_equal_approx(spent,30.0),"Rush and crossing consume 30 chi")
	sim.reset()
	for t in range(50): sim.step({0:rush(t,false)})
	check(sim.fighters[0].combo==1 and sim.fighters[0].chi>=85,"Release stops at launcher")
	sim.reset()
	for t in range(34): sim.step({0:rush(t),1:{"g":true}})
	check(sim.fighters[1].hp==1000 and sim.fighters[0].chi>=85,"Guard stops pursuit")
	sim.reset()
	for t in range(45): sim.step({0:rush(t),1:{"a":"escape" if t==8 else ""}})
	check(sim.fighters[0].combo==1 and sim.fighters[1].escape>0,"Escape breaks attack lock")
	sim.reset()
	sim.fighters[0].chi=15
	for t in range(36): sim.step({0:rush(t)})
	check(sim.fighters[0].combo==1 and sim.fighters[0].chi>=0,"Cannot pursue without chi")
	sim.reset()
	sim.rocks[1].p=Vector2.ZERO
	for t in range(25): sim.step({0:rush(t)})
	check(sim.fighters[1].hp==1000 and sim.fighters[0].p.x<0,"Rush stops at cover")
	sim.reset()
	sim.fighters[1].chi=0
	for t in range(28):
		sim.step({0:rush(t),1:{"g":t>=5 and t<=8,"a":"light" if t==9 else ""}})
	check(sim.fighters[1].hp==1000 and sim.fighters[1].combo==1 and sim.fighters[1].chi>=12,"Free parry counter at zero starting chi")
	sim.reset()
	for t in range(52):
		var c=rush(t,t<20)
		if t==21: c.a="heavy"
		sim.step({0:c})
	check(sim.fighters[0].combo==3 and sim.fighters[1].struck=="meteor","Heavy skips two air hits")
	sim.reset()
	for t in range(40):
		var c=rush(t,t<20)
		if t==21: c.a="fire"
		sim.step({0:c})
	check(sim.fighters[1].struck=="fire","Fire replaces the air flurry")
	sim.reset()
	sim.fighters[0].p.x=1.42
	for t in range(86):
		sim.step({0:{"a":"light" if t==0 else "","follow":true}})
	check(sim.fighters[0].combo==7 and sim.fighters[1].state=="Knockdown","Close string has seven hits and a hard end")
	sim=Sim.new()
	sim.reset()
	var digest=[]
	for t in range(480):
		sim.step(preload("res://reel.gd").frame(t))
		if not sim.events.is_empty(): digest.append([t,sim.events.duplicate(true)])
	var repeat=Sim.new()
	repeat.reset()
	var replay=[]
	for t in range(480):
		repeat.step(preload("res://reel.gd").frame(t))
		if not repeat.events.is_empty(): replay.append([t,repeat.events.duplicate(true)])
	check(replay==digest and repeat.fighters==sim.fighters,"Rehearsal reproduces every event and end state")
	print("Pursuit tests ",checks," failures ",errors)
	quit(errors)
func _initialize():
	run()
