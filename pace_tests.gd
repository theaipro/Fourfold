extends SceneTree
var sim=preload("res://sim.gd").new()
var a
var b
var failed=0

func pair():
	sim.reset(1,true)
	sim.endless=false
	a=sim.fighters[0]
	b=sim.fighters[1]
	a.p=Vector2(-6,0)
	b.p=Vector2(6,0)

func test(ok,label):
	if not ok:
		failed+=1
		push_error(label)
	else: print("PASS ",label)

func hop(length,drop):
	pair()
	var apex=0.0
	var frame=0
	for i in range(90):
		sim.step({0:{"a":"jump" if i==0 else "","jump_hold":i<length,"low":i>=drop}})
		if a.p.y>apex:
			apex=a.p.y
			frame=i+1
		if i>1 and a.p.y<=0.001:
			print("hop hold=",length," drop=",drop," apex=",snappedf(apex,0.001)," peak tick=",frame," land=",i+1)
			return i+1
	return 90

func traversal():
	pair()
	var acc=[]
	var run=0
	for i in range(90):
		var old=a.p.x
		sim.step({0:{"m":Vector2.RIGHT}})
		if i<5: acc.append(snappedf((a.p.x-old)*60,0.01))
		if a.p.x>=0:
			run=i+1
			break
	var x=a.p.x
	for i in range(6): sim.step({})
	print("first 5 speeds ",acc," traverse 6 units=",run," coast=",snappedf(a.p.x-x,0.001))
	pair()
	sim.step({0:{"a":"dash","m":Vector2.LEFT}})
	var ok=0
	for i in range(24):
		sim.step({0:{"a":"jump" if i==6 else "","jump_hold":true}})
		if a.v.y>1 and ok==0: ok=i+2
	print("backdash into buffered jump tick=",ok)
	pair()
	for i in range(20): sim.step({0:{"m":Vector2.RIGHT,"a":"jump" if i==4 else "","jump_hold":true}})
	x=a.p.x
	for i in range(6): sim.step({0:{"jump_hold":true}})
	print("air travel over 6 ticks after release ",snappedf(a.p.x-x,0.001))
	pair()
	var input=[]
	for i in range(60):
		sim.step({0:{"a":"heavy" if i==0 else ("dash" if i==18 else ""),"m":Vector2.LEFT}})
		if a.state=="Dash" and input.is_empty(): input.append(i+1)
	print("heavy whiff dash tick=",input)
	return run

func route():
	pair()
	a.p.x=-2.8
	b.p.x=2.8
	var times=[]
	for t in range(75):
		var hp=b.hp
		sim.step({0:{"a":"dash" if t==0 else "","m":Vector2.RIGHT if t<3 else Vector2.ZERO,"follow":t>=1}})
		if b.hp<hp: times.append(t+1)
	print("pursuit ",times," damage=",1000-b.hp)
	pair()
	a.p=Vector2(-2,0)
	b.p=Vector2(-0.65,0)
	var hits=[]
	for i in range(450):
		var hp=b.hp
		sim.step({0:{"a":"light" if i==0 else "","follow":true}})
		if b.hp<hp: hits.append(i+1)
	print("hold light contacts ",hits," damage=",a.damage)
	pair()
	var start=Time.get_ticks_usec()
	for t in range(3000):
		if sim.tick%500==499: pair()
		sim.step({0:sim.ai(a),1:sim.ai(b)})
	print("simulation us per tick ",(Time.get_ticks_usec()-start)/3000.0)

func _initialize():
	var run=traversal()
	var short=hop(3,99)
	var full=hop(90,99)
	var down=hop(90,18)
	route()
	if not "--baseline" in OS.get_cmdline_user_args():
		test(run<53,"Quicker traversal")
		test(full>=short+8,"Tap and hold reach distinct arcs")
		test(down+5<full,"Down lands earlier")
	quit(failed)

