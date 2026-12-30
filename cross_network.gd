extends "res://room_tests.gd"

func check_flow():
	var device=branch()
	var args=OS.get_cmdline_user_args()
	if args.size()!=2 or not args[0].begins_with("https://"):
		check(false,"Specify a secure service URL and host or code")
		finish()
		return
	device.net.configured_endpoint=args[0]
	var host=args[1]=="host"
	device.net.nickname="WindowsQA" if host else "LinuxQA"
	if host:
		device.net.create_friends(1)
	else:
		device.net.join_friends(args[1])
	if not check(await until(func():return device.net.token!="" or (device.net.mode=="offline" and device.status!=""),94000) and device.net.token!="","Assigned room seat"):
		print("Notice ",device.status.left(90))
		finish()
		return
	if host:
		print("QA_LOBBY ",device.net.room_code)
		if not check(await until(func():return device.net.can_start() and device.net.labels.get(1)=="LinuxQA",250000),"Remote guest ready"):
			finish()
			return
		device.net.choose("start")
	else: device.net.choose("ready")
	if not check(await until(func():return device.net.latest_tick>0,12000),"Started round"):
		finish()
		return
	if not host: device.pending="water"
	check(await until(func():return device.sim.fighters[0].hp<1000,5000),"Water crossed networks")
	print("HEALTH ",device.sim.fighters[0].hp)
	if not host:
		await create_timer(0.7).timeout
		device.net.choose("concede")
	check(await until(func():return device.sim.winner==0 and device.net.wins[0]==1,7500),"Shared score")
	device.net.choose("rematch")
	check(await until(func():return device.net.round_id==2 and device.net.latest_tick>0,9000),"Both voted for round two")
	if not host:
		await create_timer(0.35).timeout
		var ticket=device.net.token
		device.net.lost()
		check(await until(func():return device.net.token!="" and device.net.token!=ticket and device.net.latest_tick>0 and device.net.round_id==2 and device.net.wins==[1,0],19000),"Public reconnect into round two")
	else:
		check(await until(func():return device.net.labels.size()<2,7500),"Observed guest disconnect")
		check(await until(func():return device.net.labels.size()==2,19500),"Guest returned")
		await create_timer(1.2).timeout
	finish()
