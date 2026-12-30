extends SceneTree
const Sim=preload("res://sim.gd")
var tests=0
var errs=0
var s=Sim.new()

func check(value,label):
	tests+=1
	if not value:
		errs+=1
		push_error(label)
	else: print("PASS ",label)

func decide(f,style):
	var b=s.fighters[s.enemy(f)]
	var x=signf(b.p.x-f.p.x)
	var d=absf(b.p.x-f.p.x)
	var t=s.tick+f.id*4
	var c={"m":Vector2.RIGHT*x if d>1.1 else Vector2.ZERO,"a":"","target":b.id}
	match style:
		"mix": return s.ai(f)
		"guard":
			c.m=Vector2.ZERO
			c.g=true
			c.low=b.move in s.LOW
		"jump":
			c.low=t%47>29
			c.jump_hold=true
			if t%9==0: c.a="jump"
			if t%30==2: c.a="dash"
		"zone":
			c.m=Vector2.LEFT*x if d<6 else Vector2.ZERO
			if t%39==0: c.a="blast"
		"pressure":
			if t%18==0: c.a=["light","low","throw","heavy"][int(t/18)%4]
			if f.move=="jab" and f.contact: c.a="earth"
			if f.move=="earth" and f.contact: c.a="air"
			if f.move=="air" and f.contact: c.a="fire"
			if f.reversal>0: c.a="escape"
		_:
			if style=="dash" or style=="light": c.follow=true
			if t%10==0: c.a=style
	return c

func duel(kind,other,n,edge,flip):
	s.reset(n,false)
	if edge:
		s.fighters[0].p=Vector2(-14,0.65)
		s.fighters[1].p=Vector2(-12.7,0.52)
	var worst=0
	var peak=0
	var valid=true
	var last_attacker=-1
	var changes=0
	var prev_hp=[]
	for f in s.fighters: prev_hp.append(f.hp)
	var assist=0
	for t in range(1800):
		var data={}
		for f in s.fighters: data[f.id]=decide(f,kind if f.side==flip else other)
		s.step(data)
		for f in s.fighters:
			if f.assisted: assist=maxi(assist,f.received)
			worst=maxi(worst,f.received)
			peak=maxi(peak,f.damage)
			valid=valid and f.hp>=0 and f.hp<=1000 and f.chi>=0 and f.chi<=100 and f.p.is_finite() and absf(f.p.x)<15.5
			if f.hp<prev_hp[f.id] and f.freeze>0:
				if last_attacker>=0 and last_attacker==f.side: changes+=1
				last_attacker=1-f.side
			prev_hp[f.id]=f.hp
		if s.winner>=0: break
	check(valid and worst<=7 and assist<=4,"%s vs %s %dv%d hp %d/%d peak %d chain %d assist %d reversals %d ticks %d"%[kind,other,n,n,s.fighters[flip].hp,s.fighters[1-flip].hp,peak,worst,assist,changes,s.tick])
	return [s.winner,s.fighters[flip].hp,s.fighters[1-flip].hp]

func counters():
	for n in [1,2,3]:
		s.reset(n)
		for t in range(240): s.step({})
		check(s.fighters.all(func(f):return f.hp==1000),"No passive spawn damage in format "+str(n))
	s.reset()
	s.fighters[0].burn=74
	for t in range(15):
		s.step({0:{"a":"water" if t==0 else ""},1:{"a":"blast" if t==0 else ""}})
	check(s.fighters[0].burn==0,"Water cast douses existing burn")
	s.reset()
	var caught=false
	for t in range(52):
		s.step({0:{"a":"water" if t==6 else ""},1:{"a":"blast" if t==0 else ""}})
		for e in s.events:
			if e[1]=="steam": caught=true
	check(caught and s.fighters[0].hp==1000,"Timed hook catches a travelling fireball")
	s.reset()
	for t in range(60): s.step({0:{"a":"vortex" if t==14 else ""},1:{"a":"blast" if t==0 else ""}})
	check(s.fighters[0].hp==1000 and s.fighters[1].hp<1000,"Timed vortex reverses a projectile")
	s.reset()
	for t in range(9): s.step({0:{"a":"brace" if t==0 else ""},1:{"a":"dash" if t==0 else "","m":Vector2.LEFT}})
	check(s.fighters[0].hp==1000 and s.fighters[1].state=="Hitstun","Earth brace stops a rush")
	s.reset()
	for t in range(45): s.step({0:{"a":"jump" if t==0 else ("fire" if t==18 else ""),"jump_hold":true,"m":Vector2.RIGHT}})
	check(s.fighters[1].hp<1000,"Fire dive reaches a grounded opponent")
	s.reset()
	for t in range(50): s.step({0:{"a":"jump" if t in [0,43] else "","jump_hold":true}})
	check(s.fighters[0].jump_age>0 and s.fighters[0].v.y>0,"Buffered second jump on landing")

func _initialize():
	counters()
	for kind in ["light","heavy","dash","water","air","earth","fire","zone","jump","pressure","guard"]:
		for flip in [0,1]:
			var result=duel(kind,"mix",1,false,flip)
			if kind not in ["pressure","guard","jump"]: check(result[0]!=flip,"No solo spam win "+kind+" side "+str(flip))
	duel("pressure","guard",1,false,1)
	duel("zone","guard",1,false,0)
	duel("light","mix",1,true,0)
	duel("dash","mix",1,true,1)
	duel("pressure","mix",2,false,0)
	duel("dash","mix",3,false,1)
	duel("mix","mix",3,false,0)
	print("Sparring tests ",tests," failures ",errs)
	quit(errs)
