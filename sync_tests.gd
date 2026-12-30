extends SceneTree

# Synthetic tests for latency and reconciliation, without an internet connection.
const Sim=preload("res://sim.gd")
const Network=preload("res://net.gd")
var checks=0
var failures=0

func check(ok,label):
	checks+=1
	if ok: print("PASS ",label)
	else:
		push_error(label)
		failures+=1

func delayed_jab(delay,protected_now):
	var sim=Sim.new()
	sim.reset(1,true)
	var a=sim.fighters[0]
	var b=sim.fighters[1]
	a.p=Vector2.ZERO
	b.p=Vector2(1.24,0)
	for t in range(6):
		if t==3:
			b.p.x=3.0
			if protected_now: b.grace=12
		sim.step({0:{"a":"light" if t==0 else "","lag":delay}})
	check(a.lag==clampi(delay,0,6),"Bounded compensation for input "+str(delay))
	return b.hp

func packet(s):
	var all=[]
	for fighter in s.fighters:
		var row=[]
		for field in Network.FIELDS: row.append(fighter[field])
		all.append(row)
	return var_to_bytes([all,s.rocks,s.shots,[],s.time_left,s.winner])

func _initialize():
	check(delayed_jab(0,false)==1000,"Present position misses a retreat")
	check(delayed_jab(4,false)==965,"Four ticks of melee history catch the retreat")
	check(delayed_jab(99,true)==1000,"Current invulnerability beats a past hit")
	var server=Sim.new()
	var client=Sim.new()
	server.reset(1,true)
	client.reset(1,true)
	var net=Network.new()
	net.game={"me":0,"sim":client}
	net.mode="client"
	net.round_id=2
	net.live=true
	net.token="test"
	var start=client.fighters[0].p
	for i in range(2): server.step({0:{"m":Vector2.RIGHT}})
	var raw=packet(server)
	var buf=raw.compress(FileAccess.COMPRESSION_ZSTD)
	for i in range(1,7):
		net.pending.append([i,1.0,false])
		net.predict(client.fighters[0],net.pending.back())
	check(client.fighters[0].p.x>start.x,"Local input advances before acknowledgment")
	client.fighters[0].p.x+=1.5
	net.snapshot(2,2,2,buf,raw.size(),2)
	for i in range(4): server.step({0:{"m":Vector2.RIGHT}})
	check(net.pending.size()==4 and client.fighters[0].p.is_equal_approx(server.fighters[0].p),"Correction replays only four unacknowledged inputs")
	var final=packet(server)
	net.snapshot(2,6,6,final.compress(FileAccess.COMPRESSION_ZSTD),final.size(),2)
	check(net.pending.is_empty() and client.fighters[0].p==server.fighters[0].p,"Full acknowledgment leaves no drift")
	net.snapshot(2,2,2,buf,raw.size(),2)
	net.snapshot(1,240,2,buf,raw.size(),2)
	check(net.latest_tick==6 and client.fighters[0].p==server.fighters[0].p,"Late snapshots and previous-round data discarded")
	net.commands[0]={"at":0,"m":Vector2.RIGHT,"g":true}
	client.tick=16
	check(net.remote(0).is_empty(),"Missing motion packets release stale movement and guard")
	net.free()
	print("Sync tests ",checks," failures ",failures)
	quit(failures)
