extends SceneTree
var g
var n=0
var errors=0
func _initialize():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)
	

func begin():
	g.start(1,true)
	g.capture="docs/Training-Frame.png"
	g.lab("speed")
	g.lab("speed")
	print("started training ",g.slow)

func check(ok,label):
	if not ok:
		errors+=1
		push_error(label)
	else: print("PASS ",label)

func _physics_process(_d):
	n+=1
	if n==1: begin()
	if n==9:
		check(g.sim.tick==2,"quarter speed")
		g.lab("freeze")
		g.pending="water"
	if n==12:
		check(g.sim.tick==2,"freeze")
		g.lab("step")
	if n==13:
		check(g.sim.tick==3 and g.sim.fighters[0].frame==1,"step with queued attack")
	if n>=14 and n<=22: g.lab("step")
	if n==25:
		check(g.sim.tick==12 and g.sim.fighters[0].frame==10 and g.sim.fighters[1].hp==962,"hold first active frame")
		if DisplayServer.get_name()=="headless":
			g.lab("freeze")
			g.lab("speed")
	if n==28 and DisplayServer.get_name()=="headless":
		check(g.sim.tick==15,"resume")
		quit(errors)
	return false
