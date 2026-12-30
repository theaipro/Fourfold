extends SceneTree

const Sim=preload("res://sim.gd")
var sim=Sim.new()
var a
var b
var checks=0
var failures=0

func check(ok,label):
	checks+=1
	if ok:
		print("PASS ",label)
	else:
		failures+=1
		push_error(label)

func pair(n=1):
	sim.reset(n,true)
	sim.endless=false
	a=sim.fighters[0]
	b=sim.fighters[1]
	space()

# Re-create a fixed spacing between exchanges without resetting resources,
# pressure, move memory, or simulation time.
func space(distance=1.35):
	a.p=Vector2.ZERO
	b.p=Vector2.RIGHT*distance
	a.v=Vector2.ZERO
	b.v=Vector2.ZERO

func wait_for(n):
	for i in range(n): sim.step({})

func opener(move,guard=false,n=56,distance=1.35):
	space(distance)
	# Center the projectile test clear of the passive damage in the fire zone.
	if move=="blast":
		a.p.x-=4
		b.p.x-=4
	for t in range(n):
		sim.step({0:{"a":move if t==0 else ""},1:{"g":guard}})

func finish_string():
	space()
	for t in range(136):
		sim.step({0:{"a":"light" if t==0 else "","follow":true}})
	return [a.combo,a.damage,a.pattern,a.stale]

func pressure():
	pair()
	var strings=[finish_string(),finish_string(),finish_string()]
	print("Held Light (contacts, damage, opener, repeats): ",strings)
	check(strings[0][0]==7 and strings[0][2]=="jab" and strings[0][3]==0,"A fresh held Light keeps all seven contacts")
	check(strings[1][3]==1 and strings[1][1]<strings[0][1],"Linked attacks never conceal a repeated opener")
	check(strings[2][3]==2 and strings[2][0]==1 and strings[2][1]==14,"Third held Light cannot start another string")
	pair()
	var damages=[]
	for i in range(3):
		opener("light")
		damages.append(a.last_damage)
	check(damages==[35,25,14],"Repeat damage "+str(damages))
	opener("feint",false,12)
	opener("heavy",false,42,6.5)
	check(a.pattern=="jab" and a.stale==2,"Feints and deliberate misses do not reset reads")
	opener("low")
	check(a.pattern=="low" and a.stale==0 and a.last_damage==38,"A connecting new opener restores full damage")
	opener("low")
	check(a.stale==1,"Low can be read as well")
	wait_for(Sim.READ_TICKS)
	check(a.stale==0 and a.pattern=="","A read expires after disengaging")
	opener("low")
	check(a.last_damage==38,"The same move regains full strength after expiry")
	pair()
	var count=[]
	for i in range(3):
		space(4.8)
		for t in range(103):
			sim.step({0:{"a":"dash" if t==0 else "","m":Vector2.RIGHT if t<=2 else Vector2.ZERO,"follow":t>=1}})
		count.append(a.combo)
	check(count[0]==5 and count[2]==1 and a.stale==2,"Repeated forward dashes stop launching "+str(count))

func guard_reads():
	pair()
	opener("light",true,5)
	var front_guard=b.guard
	wait_for(42)
	b.guard=100
	opener("light",true,5)
	check(front_guard==82 and b.guard>front_guard and b.guard<100,"Repeated pressure costs the defender less guard")
	wait_for(42)
	b.chi=0
	b.reload=60
	opener("light",true,5)
	check(a.state=="Hitstun" and b.hp==1000 and b.counter>0 and b.chi==12,"Held front guard counters the third read")
	sim.step({1:{"a":"light"}})
	check(b.move=="chase","The defender can convert a read into an aerial counter")
	pair()
	opener("blast",true,65,4.5)
	opener("blast",true,65,4.5)
	opener("blast",true,65,4.5)
	check(a.hp<1000 and b.hp==1000 and a.stale==2,"Holding guard reflects repeated fireballs back into their owner")
	pair()
	for i in range(3):
		opener("water",false,10,4.5)
		if i<2: wait_for(50)
	check(b.pull==0 and b.grace==14 and b.wait==6,"A fully read hook cannot drag or trap")
	wait_for(9)
	check(b.state=="Idle" and b.grace==8,"Protected action window after a read")
	sim.step({1:{"a":"light"}})
	check(b.move=="jab" and b.grace>0,"The window allows an immediate answer")
	pair()
	opener("throw",true,60,1.0)
	check(a.stale==0 and b.hp==913,"Fresh throws still beat passive guard")
	pair()
	opener("low",true)
	check(b.hp==962,"Fresh lows still beat high guard")

func breaks():
	pair()
	sim.step({1:{"g":true}})
	check(b.state=="Parry","First tap opens parry")
	sim.step({})
	sim.step({1:{"g":true}})
	check(b.state=="Guard","Rapid retaps block without restarting parry")
	wait_for(14)
	sim.step({1:{"g":true}})
	check(b.state=="Parry","Timed guard regains parry")
	pair()
	b.chi=0
	b.reload=150
	b.escape=250
	opener("light",false,5)
	sim.step({1:{"a":"escape"}})
	wait_for(4)
	check(b.state=="Hitstun" and b.reversal==0,"No free escape against an ordinary first hit")
	wait_for(40)
	opener("light",false,5)
	check(b.reversal>0 and b.chi==0 and b.escape>0,"Repeat opens a free break even on cooldown")
	var cd=b.escape
	sim.step({1:{"a":"escape"}})
	wait_for(4)
	check(b.state=="Dash" and b.grace>0 and b.reversal==0 and b.chi==0 and b.escape<=cd,"Buffered free escape consumes the opportunity without spending chi")
	pair()
	b.chi=0
	b.reload=180
	for t in range(80):
		sim.step({0:{"a":"light" if t==0 else "","follow":true}})
		if b.reversal>0: break
	check(b.received==5 and b.reversal>0,"Fifth contact grants a break during a fresh Light chain")
	sim.step({1:{"a":"escape"}})
	wait_for(9)
	check(a.combo==5 and b.chi==0 and b.escape==0 and b.grace>0,"A zero-chi break cuts off the final two hits")
	pair()
	opener("light")
	opener("light")
	check(b.reversal==0 and b.state=="Idle","Unused break windows do not carry into neutral")

func variety():
	pair()
	a.guard=15
	a.guard_lock=80
	sim.step({0:{"a":"earth"}})
	wait_for(8)
	check(b.received==1 and a.weave==0,"One elemental hit gives no weaving reward")
	sim.step({0:{"a":"air"}})
	for t in range(40):
		sim.step({})
		if b.received==2: break
	check(b.received==2 and a.guard==33 and a.weave>0,"Earth to Air restores 18 guard")
	sim.step({0:{"a":"fire"}})
	for t in range(40):
		sim.step({})
		if b.received==3: break
	check(b.received==3 and a.guard==51 and a.chi==25,"Air to Fire restores guard while preserving the 75-chi cost")
	wait_for(70)
	check(a.weave==0,"Weave feedback expires")
	pair()
	a.guard=55
	a.guard_lock=150
	opener("water")
	opener("fire")
	check(a.weave==0 and a.guard==55,"Unrelated single hits cannot farm a weave bonus")

func team_pressure():
	pair(3)
	# Resolve overlapping attacks in a single server tick. Hitstop must
	# not allow extra attackers to bypass the victim's shared combo limit.
	var initial_hp=b.hp
	sim.strike(a,b,"jab",Vector2.RIGHT,0,[])
	sim.strike(sim.fighters[2],b,"cross",Vector2.RIGHT,0,[])
	check(b.assisted and b.reversal>0 and initial_hp-b.hp==58,"An assist opens Break and scales damage immediately")
	sim.strike(sim.fighters[4],b,"low",Vector2.RIGHT,0,[])
	sim.strike(a,b,"jab",Vector2.RIGHT,0,[])
	var after=b.hp
	sim.strike(sim.fighters[2],b,"heavy",Vector2.RIGHT,0,[])
	check(b.received==4 and b.hp==after and b.state=="Knockdown","A fourth team hit ends the combo and blocks a fifth")
	wait_for(55)
	check(not b.assisted and b.reversal==0 and b.attacker==-1 and b.received==0,"Team pressure clears on recovery")
	pair(2)
	b.p=Vector2(1,0)
	sim.fighters[3].p=Vector2(2,0)
	sim.step({0:{"a":"vortex"}})
	wait_for(7)
	check(b.hp==952 and sim.fighters[3].hp==952 and a.stale==0,"One area strike on two rivals counts as a single opener")

func _initialize():
	pressure()
	guard_reads()
	breaks()
	variety()
	team_pressure()
	print("Balance tests ",checks," failures ",failures)
	quit(failures)
