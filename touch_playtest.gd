extends SceneTree
# Run graphically with --fixed-fps 60 --script touch_playtest.gd -- --touch
var g
var frame=0
var fail=0
var count=0
var was_tick=0
func _initialize():
	g=load("res://main.tscn").instantiate()
	root.add_child(g)

func test(ok,label):
	count+=1
	if ok: print("PASS ",label)
	else:
		fail+=1
		push_error(label)

func send(id,p,down=true):
	var e=InputEventScreenTouch.new()
	e.pressed=down
	e.index=id
	e.position=p
	root.push_input(e,true)

func drag(id,p):
	var e=InputEventScreenDrag.new()
	e.index=id
	e.position=p
	root.push_input(e,true)

func menu(key):
	for b in g.hud.buttons:
		if b[1]==key:
			var p=b[0].get_center()+g.touch.offset
			send(0,p)
			send(0,p,false)
			return
	test(false,"Missing "+key)

func shot(name):
	await RenderingServer.frame_post_draw
	if "--save" in g.args: print("CAPTURE ",name," ",root.get_texture().get_image().save_png("docs/Touch-"+name+".png"))

func _physics_process(_dt):
	frame+=1
	var t=g.touch
	if t==null:
		push_error("Run without --headless and add -- --touch")
		quit(1)
		return true
	if frame==6: menu("settings")
	if frame==9:
		test(g.screen=="settings","Touch guide")
		shot("Guide")
	if frame==11: menu("back")
	if frame==14: menu("lab")
	if frame==19:
		test(g.sim.training and g.screen=="play","Tap training")
		for f in g.sim.fighters:
			var foot=g.world.screen(f.p)+t.offset
			test(t.nearest(foot)=="" and foot.distance_to(t.stick_home)>108*t.scale_factor,"Visible feet "+str(f.id))
		shot("Stance")
	if frame==20:
		send(2,t.stick_home+Vector2(80,0))
		send(8,t.pads.dash[0])
	if frame==21: drag(8,t.pads.light[0])
	if frame==30: test(t.pressed("light") and t.stick.x>0.9,"Two live touch IDs")
	if frame==40:
		test(g.sim.fighters[0].combo==2,"Launcher to aerial cross")
		shot("Pursuit")
	if frame==70:
		test(g.sim.fighters[0].combo==5,"Five contacts from one swipe")
		shot("Meteor")
	if frame==75:
		send(1,t.pads.pause[0])
		send(1,t.pads.pause[0],false)
		was_tick=g.sim.tick
	if frame==79:
		test(g.screen=="pause" and t.held.is_empty() and g.sim.tick==was_tick,"Pause in flight")
		menu("resume")
	if frame==83:
		test(g.screen=="play" and g.sim.tick>was_tick,"Resume after touch")
		send(7,t.lab_targets()[0][0].get_center())
		send(7,t.lab_targets()[0][0].get_center(),false)
	if frame==85:
		test(t.lab_open,"Lab panel")
		shot("Lab")
	if frame==88:
		var p=t.lab_targets()[1][0].get_center()
		send(0,p)
		send(0,p,false)
	if frame==90: test(g.sim.tick<4 and g.sim.fighters[1].hp==1000,"Lab reset")
	if frame==92: g.back()
	if frame==95: menu("home")
	if frame==99: menu("team")
	if frame==102: menu("team")
	if frame==106: menu("fight")
	if frame==113:
		test(g.sim.fighters.size()==6 and g.screen=="play","3v3 via touch menu")
		send(0,t.pads.cycle[0])
		send(0,t.pads.cycle[0],false)
	if frame==117:
		test(g.target==3,"3v3 retarget")
		print("Screen test ",count," failures ",fail)
		quit(fail)
	return false

