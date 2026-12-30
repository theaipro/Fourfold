extends SceneTree
var fails=0
var checks=0
var rooms=[]
var hub=preload("res://hub.gd").new()

func branch():
	var folder=Node.new()
	folder.name="Device"+str(rooms.size())
	root.add_child(folder)
	set_multiplayer(SceneMultiplayer.new(),folder.get_path())
	var scene=load("res://main.tscn").instantiate()
	scene.is_room=true
	folder.add_child(scene)
	scene.is_room=false
	scene.net.local_only=true
	scene.net.nickname="Player "+str(rooms.size())
	scene.net.hub_address="127.0.0.1:35240"
	rooms.append(scene)
	return scene

func _initialize():
	root.add_child(hub)
	call_deferred("check_flow")

func check(cond,desc):
	checks+=1
	if cond: print("PASS ",desc)
	else:
		push_error(desc)
		fails+=1
	return cond

func until(cond,delay=2000):
	var timeout=Time.get_ticks_msec()+delay
	while not cond.call() and Time.get_ticks_msec()<timeout:
		await process_frame
	return cond.call()

func finish():
	for scene in rooms:
		scene.net.close()
		var parent=scene.get_parent()
		set_multiplayer(null,parent.get_path())
		parent.free()
	for code in hub.rooms.keys(): hub.retire(code)
	hub.free()
	print("Room tests ",checks," failures ",fails)
	quit(fails)

func check_flow():
	var pc=branch()
	var mobile=branch()
	var extra=branch()
	pc.net.port=35390
	pc.net.host(2,false,pc.net.new_code())
	extra.net.join_server("127.0.0.1:35390#WRONG0")
	check(await until(func(): return extra.status=="Wrong room code."),"Wrong invite rejected")
	check(pc.net.labels.size()==1,"Rejected peer has no fighter")
	mobile.net.join_invite(pc.net.invite(),false)
	if not check(await until(func():return mobile.net.labels.size()==2),"Direct invite connects through ENet"):
		finish()
		return
	check(mobile.me==1 and mobile.sim.size==2 and mobile.net.labels[0]==pc.net.nickname,"Named opposing seats, correct format")
	mobile.net.choose("start")
	pc.net.choose("start")
	await create_timer(0.12).timeout
	check(pc.net.start_at==0 and not pc.net.live,"Cannot start without guest consent")
	mobile.net.choose("side")
	check(await until(func():return mobile.me==2 and pc.net.labels.has(2)),"Can play together against CPU")
	mobile.net.choose("side")
	check(await until(func():return mobile.me==1),"Can return to opposing side")
	mobile.net.choose("ready")
	check(await until(func():return pc.net.can_start()),"Both participants ready")
	pc.net.choose("start")
	check(await until(func():return mobile.net.start_at>0),"Both see countdown")
	check(await until(func():return mobile.net.latest_tick>0,4000),"Direct match delivers snapshots")
	pc.net.close()
	mobile.net.close()
	await process_frame
	if not check(hub.setup(null,35240,true),"Self-hosted directory"):
		finish()
		return
	pc.net.configured_endpoint=pc.net.hub_address
	mobile.net.configured_endpoint=mobile.net.hub_address
	pc.net.create_friends(1)
	if not check(await until(func():return pc.screen=="lobby" and pc.net.token!=""),"Create room through hub"):
		finish()
		return
	mobile.net.join_friends(pc.net.room_code.to_lower())
	if not check(await until(func():return mobile.net.token!="" and pc.net.labels.size()==2),"Join with six-character code"):
		finish()
		return
	var server=hub.rooms[pc.net.room_code].game
	mobile.net.choose("ready")
	await until(func():return pc.net.can_start())
	pc.net.choose("start")
	check(await until(func():return pc.net.latest_tick>=2 and mobile.net.latest_tick>=2,4500),"Friends start on same server tick stream")
	mobile.pending="water"
	check(await until(func():return pc.sim.fighters[0].hp<1000 and pc.sim.fighters[0].hp==mobile.sim.fighters[0].hp),"Remote Water lands on both clients")
	for j in range(2):
		await create_timer(0.83).timeout
		mobile.pending="water"
		check(await until(func():return pc.sim.fighters[1].stale==j+1),"Repeat indicator replicated tier "+str(j+1))
	check(server.sim.fighters[0].hp==pc.sim.fighters[0].hp,"Health matches authoritative simulation")
	mobile.net.choose("concede")
	check(await until(func():return pc.sim.winner==0 and mobile.sim.winner==0 and pc.net.wins[0]==1),"Shared result and score")
	pc.net.choose("rematch")
	check(await until(func():return mobile.net.rematches.get(0,false)) and server.net.round_id==1,"One vote cannot restart")
	mobile.net.choose("rematch")
	check(await until(func():return mobile.net.round_id==2 and pc.net.round_id==2 and pc.net.latest_tick>0),"Two votes start round two")
	check(mobile.sim.fighters[0].hp==1000 and mobile.sim.winner<0 and mobile.net.wins[0]==1,"Reset health, keep set score")
	var token=mobile.net.token
	mobile.net.lost()
	check(await until(func():return mobile.net.token!="" and mobile.net.token!=token and mobile.net.latest_tick>0,5500),"Reconnect obtains fresh ticket")
	check(mobile.me==1 and mobile.net.round_id==2 and mobile.net.wins==[1,0],"Reconnect restores seat and score")
	finish()
