extends SceneTree

# Run with --headless --script latency_tests.gd. Use the real clock, not
# --fixed-fps. This sends opaque ENet datagrams over loopback in both
# directions. No public sockets, discovery or user profile writes.
const LOCAL="127.0.0.1"
const HOST_PORT=35600
const GUEST_PORT=35601
const RELAY_PORT=35602
const BASE_DELAY=50
const JITTER=12
const LOSE_EVERY=31
const MainScene=preload("res://main.tscn")

var rooms=[]
var front=PacketPeerUDP.new()
var back=PacketPeerUDP.new()
var guest_port=0
var relay_active=false
var transit=[]
var packets=[0,0]
var losses=[0,0]
var actual_ms=[0,0]
var delivered=[0,0]
var errors=0
var checks=0
var failures=0

func _initialize():
	Engine.max_fps=240
	create_timer(45.0).timeout.connect(func():
		push_error("Latency suite timed out")
		quit(1))
	call_deferred("run")

func receive(socket,way,now):
	while socket.get_available_packet_count()>0:
		var data=socket.get_packet()
		if socket.get_packet_ip()!=LOCAL: continue
		var port=socket.get_packet_port()
		if way==0: guest_port=port
		elif port!=HOST_PORT or guest_port==0: continue
		packets[way]+=1
		# Independent deterministic schedules. No special cases for reliable
		# traffic, attacks or snapshots. ENet itself must recover lost RPCs.
		var serial=packets[way]
		if (serial+way*7)%LOSE_EVERY==0:
			losses[way]+=1
			continue
		var jitter=(serial*17+way*9)%(2*JITTER+1)-JITTER
		transit.append([now+BASE_DELAY+jitter,now,way,HOST_PORT if way==0 else guest_port,data])

func _process(_delta):
	if not relay_active: return false
	var now=Time.get_ticks_msec()
	receive(front,0,now)
	receive(back,1,now)
	var later=[]
	for entry in transit:
		if entry[0]>now:
			later.append(entry)
			continue
		var way=entry[2]
		var socket=back if way==0 else front
		if socket.set_dest_address(LOCAL,entry[3])!=OK or socket.put_packet(entry[4])!=OK:
			errors+=1
			continue
		delivered[way]+=1
		actual_ms[way]+=now-entry[1]
	transit=later
	return false

func branch(label):
	var folder=Node.new()
	folder.name=label
	root.add_child(folder)
	set_multiplayer(SceneMultiplayer.new(),folder.get_path())
	var game=MainScene.instantiate()
	game.is_room=true
	folder.add_child(game)
	game.is_room=false
	game.net.local_only=true
	game.net.nickname=label
	rooms.append(game)
	return game

func check(cond,label):
	checks+=1
	if cond: print("PASS ",label)
	else:
		failures+=1
		push_error(label)
	return cond

func until(cond,delay=3000):
	var deadline=Time.get_ticks_msec()+delay
	while not cond.call() and Time.get_ticks_msec()<deadline: await process_frame
	return cond.call()

func contact(pad,key,pressed):
	var ev=InputEventScreenTouch.new()
	ev.index=2
	ev.position=pad.stick_home+Vector2.LEFT*78 if key=="stick" else pad.pads[key][0]
	ev.pressed=pressed
	pad.handle(ev)

func finish():
	relay_active=false
	for way in range(2):
		print("WIRE ",["guest to host","host to guest"][way]," packets=",packets[way],
			" dropped=",losses[way]," delivered=",delivered[way],
			" mean relay ms=%.1f"%(actual_ms[way]/float(maxi(1,delivered[way]))))
	for scene in rooms:
		scene.net.close()
		var parent=scene.get_parent()
		set_multiplayer(null,parent.get_path())
		parent.free()
	front.close()
	back.close()
	print("Latency tests ",checks," failures ",failures)
	quit(failures)

func run():
	if not check(front.bind(GUEST_PORT,LOCAL)==OK and back.bind(RELAY_PORT,LOCAL)==OK,"Loopback latency relay ready"):
		finish()
		return
	relay_active=true
	var pc=branch("Host")
	var guest=branch("Guest")
	var pad=preload("res://touch.gd").new(guest)
	guest.touch=pad
	pad.layout(Vector2(1600,720),Rect2(0,0,1600,720))
	pc.net.port=HOST_PORT
	var code=pc.net.new_code()
	pc.net.host(1,false,code)
	guest.net.join_server("%s:%d#%s"%[LOCAL,GUEST_PORT,code])
	if not check(await until(func():return guest.net.labels.size()==2 and guest.me==1,6500),"Guest joins private match through delayed ENet"):
		finish()
		return
	guest.net.choose("ready")
	if not check(await until(func():return pc.net.can_start()),"Guest readiness reaches host"):
		finish()
		return
	pc.net.choose("start")
	if not check(await until(func():return pc.net.live and guest.net.live and guest.net.latest_tick>=1,5500),"Countdown starts the round and delivers snapshots"):
		finish()
		return
	var remote=pc.sim.fighters[1]
	var own=guest.sim.fighters[1]
	var start_x=remote.p.x
	contact(pad,"stick",true)
	check(await until(func():return own.p.x<start_x-0.03 and is_equal_approx(remote.p.x,start_x),500),"Movement predicts locally before the host sees the stick")
	check(await until(func():return remote.p.x<start_x-0.6),"Movement is accepted on the host")
	contact(pad,"stick",false)
	var released=guest.net.local_seq
	check(await until(func():return not guest.net.pending.is_empty() and guest.net.pending[0][0]>released and remote.drive==0 and own.drive==0 and remote.p.distance_to(own.p)<0.01),"After input release and acknowledgment the positions converge")
	print("POSITION host=",remote.p," guest=",own.p," pending=",guest.net.pending.size())
	contact(pad,"guard",true)
	check(await until(func():return remote.state=="Guard" and own.state=="Guard"),"Held Guard reaches both devices")
	pc.pending="water"
	check(await until(func():return remote.guard<100 and is_equal_approx(remote.guard,own.guard) and own.hp==1000 and remote.hp==1000),"Guest blocks host Water without losing health")
	contact(pad,"guard",false)
	check(await until(func():return remote.state=="Idle" and own.state=="Idle" and pc.sim.fighters[0].move==""),"Guard release clears on both devices")
	contact(pad,"water",true)
	contact(pad,"water",false)
	check(await until(func():return pc.sim.fighters[0].hp==962 and guest.sim.fighters[0].hp==962 and own.pattern=="water"),"One guest tap delivers one 38 damage hook and replicates the opener")
	check(await until(func():return pc.sim.fighters[0].state=="Idle" and remote.state=="Idle" and pc.sim.fighters[0].p.distance_to(remote.p)<1.6),"Hook closes the distance")
	pc.pending="light"
	check(await until(func():return remote.hp==965 and own.hp==965 and own.struck=="jab"),"Host jab reaches the guest with the correct damage and reaction")
	guest.net.choose("concede")
	check(await until(func():return guest.sim.winner==0 and pc.sim.winner==0 and guest.net.wins==[1,0] and pc.net.wins==guest.net.wins),"Round result and score agree")
	pc.net.choose("rematch")
	check(await until(func():return guest.net.rematches.get(0,false) and guest.net.round_id==1),"One vote waits for the guest")
	guest.net.choose("rematch")
	if not check(await until(func():return guest.net.round_id==2 and guest.net.latest_tick>1 and pc.net.round_id==2 and guest.sim.winner<0 and guest.sim.fighters[1].hp==1000),"Second vote restarts with reset health"):
		finish()
		return
	var ticket=guest.net.token
	guest.net.lost()
	check(await until(func():return guest.net.token!="" and guest.net.token!=ticket and guest.net.latest_tick>0 and guest.net.live,8500),"Reconnection exchanges the reserved seat ticket")
	# Roster and world data use different ENet channels. The first resumed
	# snapshot can legitimately arrive before the reliable roster message.
	check(await until(func():return guest.me==1 and guest.net.round_id==2 and guest.net.wins==[1,0] and guest.net.labels==pc.net.labels and guest.net.labels.size()==2),"Reconnection preserves opponent, round and score")
	check(errors==0 and losses[0]>0 and losses[1]>0 and actual_ms[0]>=delivered[0]*(BASE_DELAY-JITTER) and actual_ms[1]>=delivered[1]*(BASE_DELAY-JITTER),"Real packets delayed and dropped in both directions")
	finish()
