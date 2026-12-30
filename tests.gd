extends SceneTree

var sim=preload("res://sim.gd").new()
var failures=[]
func check(cond,label):
	if not cond:
		failures.append(label)
		push_error("FAIL "+label)
	else: print("PASS ",label)

func pair(dist=1.4):
	sim.reset(1,true)
	sim.endless=false
	sim.fighters[0].p=Vector2.ZERO
	sim.fighters[1].p=Vector2.RIGHT*dist

func input_step(a="",b={}):
	sim.step({0:{"a":a},1:b})

func frames(n):
	for i in range(n): input_step()

func chain(actions):
	var f=sim.fighters[0]
	var b=sim.fighters[1]
	var count=0
	for a in actions:
		input_step(a)
		for j in range(45):
			if b.received>count: break
			input_step()
		count=b.received
		print("  ",a," tick ",sim.tick," hits ",count," damage ",f.damage," state ",b.state," height ",b.p.y)
	return count

func _initialize():
	pair()
	var hits=chain(["light","light","earth","air","fire"])
	check(hits==5 and sim.fighters[1].state=="Knockdown" and sim.fighters[0].chi==25,"Earth pursuit and Fire slam")
	pair(4.8)
	check(chain(["water","light","light"])==3,"Water confirm into cross")
	pair()
	input_step("light")
	frames(3)
	input_step("",{"g":true})
	check(sim.fighters[0].state=="Hitstun" and sim.fighters[1].hp==1000,"Parry")
	pair()
	for i in range(19): input_step("heavy" if i==0 else "",{"g":true})
	check(sim.fighters[1].guard<100 and sim.fighters[1].hp==1000,"Block heavy")
	pair()
	input_step("light")
	frames(5)
	for i in range(6): input_step("",{"a":"escape"})
	check(sim.fighters[1].escape>0,"Hitstun escape")
	pair()
	input_step("light")
	frames(4)
	input_step("dash")
	frames(7)
	check(sim.fighters[0].state=="Dash","Dash cancel")
	pair(8)
	sim.rocks[0].p=Vector2.RIGHT*4
	input_step("boulder")
	frames(54)
	check(sim.rocks[0].hp<=0 and sim.fighters[1].hp==1000,"Boulder breaks cover")
	pair(5)
	input_step("blast")
	frames(33)
	check(sim.fighters[1].hp<1000 and sim.fighters[1].burn>0,"Fireball and burn")
	pair()
	sim.fighters[0].hp=800
	input_step("ward")
	frames(10)
	check(sim.fighters[0].ward>0 and sim.fighters[0].hp==845,"Water ward")
	pair()
	for i in range(9): input_step("light" if i==0 else "",{"low":true})
	check(sim.fighters[1].hp==1000,"High jab misses crouch")
	pair()
	for i in range(17): input_step("sweep" if i==0 else "",{"g":true})
	check(sim.fighters[1].state=="Knockdown","Sweep beats standing guard")
	pair()
	for i in range(17): input_step("sweep" if i==0 else "",{"g":true,"low":true})
	check(sim.fighters[1].hp==1000 and sim.fighters[1].guard<100,"Low guard stops sweep")
	pair(1)
	for i in range(13): input_step("throw" if i==0 else "",{"g":true})
	check(sim.fighters[1].hp==913 and sim.fighters[1].turn==1,"Inside throw beats block")
	pair()
	input_step("feint")
	frames(3)
	input_step("light")
	check(sim.fighters[0].move=="jab","Feint branches on frame five")
	pair()
	input_step("slip")
	frames(10)
	check(sim.fighters[0].p.x>sim.fighters[1].p.x,"Air changes sides")
	pair(2.0)
	input_step("wall")
	frames(14)
	check(sim.rocks.size()==2,"Do not enclose an opponent")
	pair(4.5)
	input_step("wall")
	frames(14)
	check(sim.rocks.size()==3,"Temporary wall on clear ground")
	pair(4.5)
	for i in range(45): input_step("blast" if i==0 else "",{"a":"turn" if i==13 else ""})
	check(sim.fighters[0].hp<1000 and sim.fighters[1].hp==1000,"Water reflection returns fireball")
	var unique={}
	for key in sim.SKILLS:
		pair(1.7)
		input_step(key)
		unique[sim.fighters[0].move]=true
		frames(65)
	check(unique.size()==24 and not unique.has(""),"All 24 techniques enter and complete")
	for size in [1,2,3]:
		sim.reset(size)
		for i in range(6000):
			var cmds={}
			for f in sim.fighters: cmds[f.id]=sim.ai(f)
			sim.step(cmds)
			if sim.winner>=0: break
		check(sim.winner>=0 and sim.fighters.size()==size*2,"CPU %dv%d round concludes"%[size,size])
	print("Failures ",failures)
	quit(failures.size())

