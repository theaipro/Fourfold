extends SceneTree
# Headless touch input checks against the actual main scene and combat simulation.
var game
var pad
var errors=0
var checks=0

func _initialize():
	game=load("res://main.tscn").instantiate()
	root.add_child(game)
	call_deferred("run")

func check(ok,label):
	checks+=1
	if ok: print("PASS ",label)
	else:
		push_error(label)
		errors+=1

func point(key):
	return pad.pads[key][0]

func contact(id,p,down=true,cancel=false):
	var e=InputEventScreenTouch.new()
	e.index=id
	e.position=p
	e.pressed=down
	e.canceled=cancel
	pad.handle(e)

func swipe(id,p):
	var e=InputEventScreenDrag.new()
	e.index=id
	e.position=p
	pad.handle(e)

func tap(key):
	contact(3,point(key))
	contact(3,point(key),false)

func step_game():
	game._physics_process(1.0/60.0)

func run():
	game.set_process(false)
	game.set_physics_process(false)
	if game.hud==null:
		game.hud=load("res://hud.gd").new()
		game.add_child(game.hud)
		game.hud.game=game
		game.hud.build()
	if game.touch==null: game.touch=load("res://touch.gd").new(game)
	pad=game.touch
	for size in [Vector2(1280,720),Vector2(1600,720),Vector2(1560,720),Vector2(1280,960),Vector2(1280,800)]:
		var safe=Rect2(Vector2(85,22),size-Vector2(124,52))
		pad.layout(size,safe)
		var clean=true
		for key in pad.pads:
			var r=pad.pads[key][1]
			if not safe.encloses(Rect2(point(key)-Vector2.ONE*r,Vector2.ONE*2*r)): clean=false
			for other in pad.pads:
				if key!=other and point(key).distance_to(point(other))<r+pad.pads[other][1]: clean=false
		check(clean,"Safe area and separated buttons "+str(size))
		game.start(1,true)
		contact(7,pad.stick_home+Vector2.RIGHT*78)
		contact(2,point("dash"))
		if size.x==1280: step_game()
		swipe(2,point("light"))
		for i in range(54): step_game()
		check(game.sim.fighters[0].combo==5 and game.sim.fighters[1].struck=="meteor","Dash slide through meteor "+str(size))
		contact(7,pad.stick_home,false)
		contact(2,point("light"),false)
		check(pad.held.is_empty() and pad.stick==Vector2.ZERO,"Release both pointers")
	game.start(1,true)
	for i in range(24):
		var key=pad.ARTS[i%4]
		var center=point(key)
		var y=0 if i<8 else (1 if i<16 else -1)
		contact(6,pad.stick_home+Vector2(0,76*y))
		contact(9,center)
		if i%8>=4: swipe(9,center-Vector2(0,49))
		contact(9,center,false)
		var c=game.command()
		check(c.a==game.sim.SKILLS[i] and not c.charged,"Cast "+game.sim.SKILLS[i])
		contact(6,pad.stick_home,false)
	for key in ["fire","earth"]:
		contact(0,point(key))
		swipe(0,point(key)-Vector2(0,60))
		for i in range(26): step_game()
		contact(0,point(key),false)
		step_game()
		var f=game.sim.fighters[0]
		check(f.move==("blast" if key=="fire" else "boulder") and f.charge>0,"Charged "+key+" reaches simulation")
		game.start(1,true)
	contact(1,pad.stick_home+Vector2.LEFT*78)
	contact(5,point("guard"))
	var cmd=game.command()
	check(cmd.g and cmd.m.x< -0.98,"Guard with held movement")
	step_game()
	check(game.sim.fighters[0].state=="Parry","Parry window")
	for t in range(6): step_game()
	check(game.sim.fighters[0].state=="Guard","Continuous guard")
	contact(3,point("fire"))
	swipe(3,point("fire")-Vector2(0,49))
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(game.screen=="pause" and pad.held.is_empty() and game.charging=="","Background interrupts three pointers")
	var tick=game.sim.tick
	step_game()
	check(game.sim.tick==tick,"Offline simulation stays paused")
	game._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	game.back()
	cmd=game.command()
	check(game.screen=="play" and not cmd.g and not cmd.follow and cmd.m==Vector2.ZERO and cmd.a=="","Resume neutral")
	tap("guard")
	check(game.command().g and not game.command().g,"Tap shorter than one frame")
	contact(5,point("light"))
	contact(5,point("light"),false,true)
	check(not game.command().follow and game.pending=="","Canceled pointer")
	contact(6,pad.stick_home+Vector2.DOWN*75)
	tap("light")
	check(game.command().a=="low","Crouch plus light")
	swipe(6,pad.stick_home+Vector2.UP*75)
	tap("heavy")
	check(game.command().a=="throw","Up plus heavy")
	tap("cycle")
	check(not game.locked,"Solo aim toggle")
	tap("pause")
	check(game.screen=="pause","Tap pause")
	game.start(3,false)
	tap("cycle")
	check(game.target!=1 and game.target%2==1,"Team target change")
	tap("cycle")
	check(game.target==5,"Third opponent reachable in 3v3")
	game.start(1,true)
	var f=game.sim.fighters[0]
	f.state="Hitstun"
	f.wait=15
	tap("escape")
	step_game()
	check(f.escape>0 and f.state=="Dash","Break from hitstun")
	game.start(1,true)
	contact(8,pad.stick_home+Vector2(75,0))
	contact(3,point("dash"))
	step_game()
	swipe(3,point("light"))
	for i in range(20): step_game()
	contact(3,point("light"),false)
	tap("fire")
	for i in range(18): step_game()
	check(game.sim.fighters[1].struck=="fire","Touch elemental cancel into Fire")
	game.watch_duel()
	for i in range(32): step_game()
	var hp=game.sim.fighters[1].hp
	contact(0,Vector2(640,360))
	check(not game.demo and game.sim.tick==32 and game.sim.fighters[1].hp==hp and hp<1000,"Take over a live duel")
	game.start(1,true)
	pad.lab_open=false
	var lesson_button=pad.lab_targets()[1][0].get_center()
	contact(0,lesson_button)
	contact(0,lesson_button,false)
	check(game.practice.lesson==0,"Start drills through touch UI")
	tap("jump")
	for i in range(33): step_game()
	check(game.practice.passed>0,"Drill 1 short hop")
	for i in range(55): step_game()
	contact(3,point("jump"))
	for i in range(19): step_game()
	contact(7,pad.stick_home+Vector2.DOWN*74)
	for i in range(14): step_game()
	contact(3,point("jump"),false)
	contact(7,pad.stick_home,false)
	check(game.practice.lesson==1 and game.practice.passed>0,"Drill 2 fast fall with two fingers")
	for i in range(52): step_game()
	contact(4,point("guard"))
	for i in range(84): step_game()
	contact(4,point("guard"),false)
	check(game.practice.lesson==2 and game.practice.passed>0,"Drill 3 block the rush")
	for i in range(52): step_game()
	tap("earth")
	for i in range(10): step_game()
	tap("air")
	for i in range(20): step_game()
	check(game.practice.lesson==3 and game.practice.passed>0,"Drill 4 chain Earth into Air")
	for i in range(55): step_game()
	check(game.practice.lesson==-1,"Return to free training")
	print("Touch tests ",checks," failures ",errors)
	quit(errors)

