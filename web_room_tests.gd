extends "res://room_tests.gd"

func check_flow():
	var pc=branch()
	var mobile=branch()
	hub.web_rooms=true
	if not check(hub.setup(null,35621,true),"Self-hosted directory"):
		finish()
		return
	pc.net.configured_endpoint="http://127.0.0.1:35620"
	mobile.net.configured_endpoint="http://127.0.0.1:35620"
	pc.net.join_friends("AAAAAA")
	check(await until(func():return "not found" in pc.status),"Web lookup rejects missing room")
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
	check(server.net.ping_delay.size()==2,"Measured WebSocket latency for both peers")
	check(server.sim.fighters[0].hp==pc.sim.fighters[0].hp,"Health matches authoritative simulation")
	mobile.net.choose("concede")
	check(await until(func():return pc.sim.winner==0 and mobile.sim.winner==0 and pc.net.wins[0]==1),"Shared result and score")
	pc.net.choose("rematch")
	check(await until(func():return mobile.net.rematches.get(0,false)) and server.net.round_id==1,"One vote cannot restart")
	mobile.net.choose("rematch")
	check(await until(func():return mobile.net.round_id==2 and pc.net.round_id==2 and pc.net.latest_tick>0),"Two votes start round two")
	check(mobile.sim.fighters[0].hp==1000 and mobile.sim.winner<0 and mobile.net.wins[0]==1,"Reset health, keep set score")
	await create_timer(0.35).timeout
	var token=mobile.net.token
	mobile.net.lost()
	check(await until(func():return mobile.net.token!="" and mobile.net.token!=token and mobile.net.latest_tick>0 and mobile.net.wins==[1,0],12000),"Reconnect rotates seat token after delayed socket release")
	check(mobile.me==1 and mobile.net.round_id==2 and mobile.net.wins==[1,0],"Reconnect restores seat and score")
	finish()
