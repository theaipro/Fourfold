extends RefCounted

# Frames are counted from one. Active intervals are inclusive.
# first, last, total, cancel, reach, radius, damage, stun, push, lift, chi, stop, element
const DATA = {
	"rush":[7,8,22,10,1.55,0.73,42,24,8,10,15,3,""],
	"chase":[8,9,24,11,1.76,0.72,52,23,6,4,15,3,""],
	"flurry":[4,9,21,11,1.60,0.8,30,21,2,2,0,1,""],
	"meteor":[12,14,31,22,1.86,0.86,110,28,13,-28,0,5,""],
	"jab":[5,6,18,8,1.15,0.65,35,14,1,0,0,3,""],
	"cross":[6,7,21,9,1.4,0.7,40,16,1,0,0,3,""],
	"kick":[9,11,28,13,1.65,0.87,58,19,4,5,0,4,""],
	"heavy":[15,18,39,19,1.8,1.0,92,25,6,10,0,6,""],
	"earth":[9,12,33,12,2.45,1.05,65,25,1,11,25,5,"earth"],
	"air":[7,10,24,10,2.15,1.35,45,20,2,6,20,3,"air"],
	"fire":[8,10,30,13,2.0,1.0,100,20,9,-14,30,5,"fire"],
	"water":[10,13,32,15,7.5,0.65,38,19,0,0,20,3,"water"],
	"blast":[13,13,34,34,12,0.55,72,16,8,2,25,3,"fire"],
	"boulder":[19,19,42,42,14,0.9,108,22,9,4,35,6,"earth"],
	"vortex":[8,12,32,30,3.9,1.0,48,18,12,6,30,4,"air"],
	"ward":[9,9,34,33,0,0,0,0,0,0,35,0,"water"],
	"low":[7,9,23,11,1.2,0.5,38,15,2,0,0,3,""],
	"sweep":[12,15,34,17,1.82,0.5,58,14,4,0,0,5,""],
	"throw":[9,10,38,34,0.93,0.45,87,19,6,3,0,5,""],
	"feint":[5,5,10,8,0,0,0,0,0,0,0,0,""],
	"jet":[5,11,21,12,1.05,0.65,36,13,2,0,20,2,"fire"],
	"undertow":[13,16,34,17,4.5,0.55,54,15,3,0,25,4,"water"],
	"slip":[4,5,18,16,0,0,0,0,0,0,15,0,"air"],
	"brace":[3,4,25,19,0,0,0,0,0,0,20,0,"earth"],
	"breath":[14,26,42,27,4.2,1,89,18,8,0,35,4,"fire"],
	"ice":[17,17,37,34,12,0.42,67,24,2,0,30,4,"water"],
	"shear":[9,9,25,22,9,0.6,42,13,8,1,20,3,"air"],
	"wall":[12,12,31,26,0,0,0,0,0,0,35,0,"earth"],
	"palm":[6,8,21,9,1.5,0.8,45,14,3,0,15,3,"fire"],
	"ride":[6,9,22,15,1.2,0.55,32,12,2,0,15,2,"water"],
	"push":[8,10,29,13,2.9,1,43,17,19,3,25,4,"air"],
	"quarry":[18,21,44,24,1.65,1,108,21,8,3,30,6,"earth"],
	"vent":[6,8,30,20,2.4,1,38,14,10,3,25,3,"fire"],
	"turn":[4,5,21,18,0,0,0,0,0,0,20,0,"water"],
	"wind":[6,11,24,19,2.5,0.7,12,8,8,0,20,2,"air"],
	"ridge":[11,16,32,17,1.5,1,60,17,8,4,20,4,"earth"]
}
const FLASH=["rush","chase","flurry","meteor"]
const LAUNCHERS=["rush","kick","heavy","earth","air"]
const LINK=["jab","cross","water","chase","flurry"]+LAUNCHERS
const BASIC=["jab","cross","kick","heavy","low","sweep","throw","feint"]
const SKILLS=["fire","water","air","earth","blast","ward","vortex","boulder","jet","undertow","slip","brace","breath","ice","shear","wall","palm","ride","push","quarry","vent","turn","wind","ridge"]
const TITLES=["Furnace kick","River hook","Rising spiral","Fault step","Split flame","Restoring pool","Hollow vortex","Slingstone","Jet step","Undertow","Slipstream","Rooted brace","Kiln breath","Ice lance","Shear line","Rampart","Cinder palm","Current ride","Pressure palm","Quarry fist","Flash vent","Turning tide","Crosswind","Ridge ride"]
const SHOTS=["blast","boulder","shear","ice"]
const LOW=["sweep","low","undertow","ride","ridge"]
const ZONES={"water":Vector2(-5,0),"fire":Vector2(5,0),"earth":Vector2(-11,0),"air":Vector2(11,0)}
const PILLARS=[Vector2(-9,0),Vector2(9,0)]
# A read belongs to a connecting opener. A held string, its aerial links
# and extra victims of one swing share the same result.
const READ_TICKS=240
const DAMAGE_SCALE=[1.0,0.72,0.4]
const GUARD_SCALE=[1.0,0.60,0.25]
const FREE_BREAK_TICKS=26
const SPEED=8.5
const DRIVE=4.8
const JUMP_SPEED=13.65
const JUMP_GRAVITY=33.0
const DIVE_GRAVITY=41.0
const WEAVE_GUARD=18.0
var fighters=[]
var rocks=[]
var shots=[]
var events=[]
var history=[]
var tick=0
var size=1
var training=false
var endless=true
var winner=-1
var time_left=5940
var seed_id=0

func reset(n=1,lab=false):
	size=n
	training=lab
	fighters=[]
	history=[]
	events=[]
	shots=[]
	rocks=[]
	tick=0
	time_left=5940
	winner=-1
	for p in PILLARS:
		rocks.append({"p":p,"hp":3,"ttl":-1})
	for i in range(n*2):
		var side=i%2
		var p=Vector2((side*2-1)*((2.35 if lab else 2.8)+int(i/2)*1.6),0)
		fighters.append({"id":i,"side":side,"p":p,"v":Vector2.ZERO,"dir":Vector2.RIGHT*(1-side*2),
			"low":false,"armor":0,"reflect":0,"evade":0,"hp":1000,"chi":100.0,"guard":100.0,"state":"Idle","frame":0,"move":"","last":"","wait":0,"freeze":0,"chain_damage":0,
			"queue":"","buffer":0,"target":i^1,"hits":[],"combo":0,"damage":0,"received":0,"chain":0,"grace":0,"burn":0,
			"ward":0,"escape":0,"pull":0,"anchor":Vector2.ZERO,"charge":0,"zone":"","hold":false,"lag":0,
			"drive":0.0,"parry_cd":0,"jump_age":0,"diving":false,"air_dash":false,"dash_jump":false,"carry":0.0,
			"pattern":"","stale":0,"pattern_until":0,"flow":{},"reversal":0,"weave":0,
			"attacker":-1,"assisted":false,"element":"",
			"contact":false,"dash_cd":0,"guard_lock":0,"turn":0,"struck":"","from":p,"aim":p,"mark":-1,"counter":0,"slam":false,"reload":0,"last_damage":0,"juggles":0})

func flat(p):
	return Vector2(p.x,0)

func face(f):
	return f.dir

func enemy(f,cycle=false):
	var best=-1
	var nearest=INF
	for b in fighters:
		if b.side==f.side or b.hp<=0: continue
		if cycle and b.id==f.target: continue
		var d=b.p.distance_squared_to(f.p)
		if d<nearest:
			nearest=d
			best=b.id
	return best if best>=0 else f.target

func ai(f,style="fight"):
	var t=fighters[enemy(f)]
	var gap=flat(t.p-f.p)
	var d=gap.length()
	var a=""
	var g=false
	var m=Vector2.ZERO
	var k=tick+f.id*47
	if style=="guard": g=true
	if style=="mash" and k%7==0: a="light"
	if style=="fight":
		if d>1.65: m=gap.normalized()
		if d<1.2: m=-gap.normalized()*0.35
		if k%155<24: m=-gap.normalized()*0.45
		if wall(f.p,t.p)!=null and k%36==0: a="jump"
		g=d<3 and k%137<24
		if k%17==0 and not g:
			if d<2.7:
				a=["light","low","earth","air","fire","heavy","sweep","kick"][int(k/17)%8]
			elif d<8: a=["dash","water","blast","dash"][int(k/17)%4]
			else: a="boulder"
		if d<1.35 and t.state=="Guard" and k%18==0: a="throw"
		if f.move=="earth" and f.contact: a="air"
		if f.move=="air" and f.contact: a="fire"
		if f.move in LINK and f.contact and f.mark>=0 and f.move not in ["earth","air"] and f.queue=="":
			a="light"
		if f.received>=5 and (f.reversal>0 or f.chi>=45): a="escape"
		if f.reversal>0 and (f.assisted or f.received>=2): a="escape"
	return {"m":m,"a":a,"g":g,"target":t.id,"low":g and style=="fight" and t.move in LOW}

func emit(kind,p,dir=Vector2.DOWN,amount=0):
	seed_id+=1
	events.append([seed_id,kind,p,dir,amount])

func ground(p):
	if absf(p.x)>11.5: return minf(0.65,(absf(p.x)-11.5)*0.45)
	return 0.0

func wall(p,q,r=0.0):
	var line=flat(q-p)
	for rock in rocks:
		if rock.hp<=0: continue
		var t=clampf(flat(rock.p-p).dot(line)/maxf(0.001,line.length_squared()),0,1)
		var point=p.lerp(q,t)
		if point.y<2.0 and flat(point-rock.p).length()<0.78+r: return rock
	return null

func legal(p):
	var x=flat(p).limit_length(14.15)
	p.x=x.x
	for rock in rocks:
		if rock.hp<=0 or p.y>=2.0: continue
		var delta=flat(p-rock.p)
		if delta.length()<1.18:
			p+= (delta.normalized() if delta.length()>0.001 else Vector2.RIGHT)*(1.18-delta.length())
	p.y=maxf(p.y,ground(p))
	return p

func state(f,s,n=0):
	if s in ["Hitstun","Knockdown","Dash"]:
		f.jump_age=0
		f.diving=false
		f.drive=0.0
		f.carry=0.0
		f.dash_jump=false
	f.state=s
	f.frame=0
	f.wait=n
	f.move=""

# Only the server chooses a follow-up. A player can request Light, but cannot
# name a pursuit directly over the network or follow a blocked opener.
func linked(f):
	if f.mark<0 or f.mark>=fighters.size(): return false
	var b=fighters[f.mark]
	return b.hp>0 and b.state=="Hitstun" and b.grace<=0 and f.p.distance_to(b.p)<6.6 and wall(f.p+Vector2.DOWN,b.p+Vector2.DOWN)==null

func route(f,a):
	if a=="light" and f.move in LAUNCHERS: return "chase" if linked(f) else ""
	if f.move=="chase" and a in ["light","heavy"]: return ("flurry" if a=="light" else "meteor") if linked(f) else ""
	if f.move=="flurry" and a in ["light","heavy"]: return "meteor" if linked(f) else ""
	return a

func wake(f,k,start,finish):
	emit(k,start+Vector2.DOWN,f.dir)
	events.back().append_array([f.side,finish+Vector2.DOWN])

func set_path(f,a):
	var b=fighters[f.target]
	var gap=b.p-f.p
	if absf(gap.x)>0.03: f.dir=flat(gap).normalized()
	f.from=f.p
	f.v=Vector2.ZERO
	if a=="rush":
		f.dash_cd=27
		f.aim=f.p+f.dir*clampf(absf(gap.x)-1.15,0.0,5.5)
		f.aim.y+=clampf(gap.y,-1,1.25)
		f.aim=legal(f.aim)
		# A forward rush stops at cover. It cannot tunnel through a stone fin.
		var rock=wall(f.p,f.aim,0.40)
		if rock!=null: f.aim=legal(rock.p-f.dir*1.22)
	elif a=="chase":
		var beyond=b.p+f.dir*1.28
		if absf(beyond.x)>14.0 or wall(b.p,beyond,0.43)!=null:
			beyond=b.p-f.dir*1.23
		f.aim=legal(beyond+Vector2.DOWN*clampf(b.v.y*0.115,0.30,1.15))
		f.evade=6
	else:
		f.aim=legal(b.p-f.dir*1.14)
		f.aim.y=maxf(ground(f.aim),b.p.y+0.08)
	if a in ["rush","chase"]: wake(f,"rush" if a=="rush" else "blink",f.from,f.aim)

func travel(f):
	var t=f.frame
	var a=f.move
	var b=fighters[f.target]
	if a=="rush" and t<=7:
		var u=smoothstep(1,5,t)
		f.p=legal(f.from.lerp(f.aim,u)+Vector2.DOWN*(0.13*sin(u*PI)))
		return true
	if a=="chase" and t<=8:
		var u=smoothstep(1,5,t)
		f.p=legal(f.from.lerp(f.aim,u)+Vector2.DOWN*(0.52*sin(u*PI)))
		if t>=4 and absf(b.p.x-f.p.x)>0.02: f.dir=flat(b.p-f.p).normalized()
		return true
	if a=="flurry" and t<=10:
		var u=smoothstep(0,3,t)
		f.p=legal(f.from.lerp(f.aim,u)+Vector2.DOWN*(0.11*sin(PI*t/10.0)))
		return true
	if a=="meteor" and t<=12:
		var u=t/12.0
		f.p=legal(f.from.lerp(f.aim,smoothstep(0,1,u))+Vector2.DOWN*(1.31*sin(u*PI)))
		return true
	if a=="meteor" and t==13: f.v=Vector2.UP*17.5+f.dir*3
	return false

func skill(f,a):
	if a=="light":
		a="cross" if f.move=="jab" else ("kick" if f.move=="cross" else "jab")
	if not DATA.has(a): return false
	var data=DATA[a]
	var cost=data[10]
	if f.zone!="" and f.zone==data[12] and cost>0: cost-=10
	if a=="chase" and f.counter>0: cost=0
	if f.chi<cost: return false
	if f.move=="" or not f.contact or not linked(f):
		f.flow={"opener":a,"tier":-1}
	f.carry=clampf(f.drive,-SPEED,SPEED) if f.jump_age>0 else 0.0
	f.drive=0.0
	if a in FLASH or a=="air":
		f.jump_age=0
		f.diving=false
		f.carry=0.0
	f.counter=0
	if a in ["chase","flurry","meteor"]: f.target=f.mark
	f.chi-=cost
	f.reload=28
	state(f,("Heavy" if a=="heavy" else "LightCombo") if a in BASIC else "BendingCancel")
	if a in FLASH: f.state="Pursuit"
	f.move=a
	f.last=a
	f.hits=[]
	f.contact=false
	f.mark=-1
	if a in FLASH: set_path(f,a)
	f.queue=""
	f.buffer=0
	if a=="slip":
		f.grace=12
		f.evade=10
	if a=="air":
		f.v.y=9.0 if f.zone=="air" else 7.5
	if a!="blast" and a!="boulder": f.charge=0
	return true

func step(inputs):
	events=[]
	if winner>=0: return
	tick+=1
	if not training: time_left-=1
	var frozen=[]
	var poses=[]
	for f in fighters: poses.append([f.p,f.dir,f.state,f.frame,f.grace])
	history.append([poses])
	if history.size()>7: history.pop_front()
	for f in fighters:
		if f.hp<=0: continue
		if f.freeze>0: frozen.append(f.id)
		advance(f,inputs.get(f.id,{}))
	for f in fighters:
		if f.hp<=0: continue
		for b in fighters:
			if b.id<=f.id or b.hp<=0 or absf(b.p.y-f.p.y)>1.6: continue
			var gap=flat(b.p-f.p)
			var spacing=0.64 if f.side==b.side else 0.88
			if gap.length()<spacing and f.evade==0 and b.evade==0:
				var sep=(gap.normalized() if gap.length()>0.01 else Vector2.RIGHT)*(spacing-gap.length())*0.5
				f.p=legal(f.p-sep)
				b.p=legal(b.p+sep)
	for f in fighters:
		if f.move!="" and f.freeze<=0 and f.hp>0 and not f.id in frozen: attack(f)
	for s in shots.duplicate():
		projectile(s)
	for rock in rocks:
		if rock.ttl>0:
			rock.ttl-=1
			if rock.ttl==0: rock.hp=0
	var totals=[0,0]
	for f in fighters:
		if training and f.hp<=0:
			f.hp=1000
			state(f,"Recovery",12)
		totals[f.side]+=f.hp
	if not training and (totals.min()==0 or time_left<=0):
		winner=2 if totals[0]==totals[1] else (0 if totals[0]>totals[1] else 1)

# Input acceleration is independent from incoming knockback. Air steering
# carries a little speed past release, while ground braking takes two ticks.
func steer(drive,axis,airborne,low):
	if not airborne:
		if axis*drive<0: drive=0.0
		return move_toward(drive,axis*(2.8 if low else SPEED),DRIVE if absf(axis)>0.05 else 6.1)
	var accel=2.15 if drive*axis<0 else 1.32
	return move_toward(drive,axis*SPEED,accel if absf(axis)>0.05 else 0.36)

func advance(f,c):
	var m=c.get("m",Vector2.ZERO).limit_length(1.0)
	var a=c.get("a","")
	var target=c.get("target",f.target)
	if f.move not in FLASH and target>=0 and target<fighters.size() and fighters[target].side!=f.side: f.target=target
	if fighters[f.target].hp<=0: f.target=enemy(f)
	var b=fighters[f.target]
	var diff=flat(b.p-f.p)
	if a!="":
		f.queue=a
		f.buffer=9
	f.lag=clampi(c.get("lag",0),0,6)
	if f.pattern!="" and tick>=f.pattern_until:
		f.pattern=""
		f.stale=0
	if f.freeze>0:
		f.freeze-=1
		return
	f.frame+=1
	for key in ["armor","reflect","evade","grace","escape","ward","dash_cd","guard_lock","counter","reload","chain","burn","pull","reversal","weave","parry_cd"]:
		if f[key]>0: f[key]-=1
	if f.chain==0:
		f.received=0
		f.juggles=0
		f.attacker=-1
		f.assisted=false
		f.element=""
	if f.burn>0 and f.burn%20==0: f.hp=maxi(1,f.hp-6)
	f.zone=""
	for z in ZONES:
		if flat(f.p-ZONES[z]).length()<2.35: f.zone=z
	if f.reload==0: f.chi=minf(100,f.chi+0.26)
	if f.burn>0 and f.zone=="fire" and tick%60==0 and f.ward==0: f.hp=maxi(1,f.hp-4)
	if f.guard_lock==0 and f.state!="Guard": f.guard=minf(100,f.guard+0.45)
	if training and endless: f.chi=100.0
	if f.wait>0:
		f.wait-=1
		if f.wait==0:
			f.reversal=0
			if f.state=="Knockdown":
				state(f,"Recovery",12)
				f.grace=12
			else: state(f,"Idle")
	var floor_contact=f.p.y<=ground(f.p)+0.01
	if floor_contact: f.air_dash=false
	f.low=c.get("low",false) and floor_contact
	var free=f.state in ["Idle","Move","Guard","Parry"]
	if free and diff.length()>0.1:
		f.dir=diff.normalized() if c.get("lock",true) or m.length()<0.05 else m.normalized()
	if f.move!="":
		var info=DATA[f.move]
		if f.frame>info[2]:
			state(f,"Idle")
			free=true
	if f.move=="feint" and f.frame>=5 and (f.queue!="" or c.get("g",false)):
		state(f,"Idle")
		free=true
	if f.queue=="escape" and f.state in ["Hitstun","Knockdown"] and (f.reversal>0 or (f.escape==0 and f.chi>=45)):
		if f.reversal==0:
			f.chi-=45
			f.reload=35
			f.escape=360
		f.reversal=0
		f.chain=0
		f.grace=18
		f.pull=0
		f.queue=""
		f.slam=false
		var towards=flat(b.p-f.p).normalized()
		var exit=b.p+towards*1.65
		var old=f.p
		if f.p.distance_to(b.p)<4.6 and absf(exit.x)<14 and wall(f.p,exit,0.4)==null and towards!=Vector2.ZERO:
			f.p=legal(exit)
			f.dir=-towards
		f.v=-f.dir*8+Vector2.DOWN*3
		state(f,"Dash",9)
		wake(f,"blink",old,f.p)
	if f.state=="Dash" and f.dash_jump and f.wait<=5 and floor_contact and f.queue=="jump":
		f.drive=clampf(f.v.x,-SPEED,SPEED)
		f.v.x=0.0
		f.grace=0
		f.dash_jump=false
		state(f,"Idle")
		free=true
	if free:
		if c.get("g",false) and f.guard_lock==0:
			if not f.hold and f.parry_cd==0:
				f.parry_cd=14
				state(f,"Parry")
			elif f.state!="Parry" or f.frame>=4: f.state="Guard"
		else:
			f.state="Move" if m.length()>0.01 else "Idle"
	f.hold=c.get("g",false)
	var cancel=f.move!="" and f.frame>=DATA[f.move][3] and f.contact
	if cancel and f.queue=="" and f.move in LINK and c.get("follow",false) and linked(f):
		f.queue="light"
		f.buffer=1
	if f.buffer>0:
		f.buffer-=1
		a=f.queue
		var can_dash=f.dash_cd==0 and f.chi>=15 and (floor_contact or not f.air_dash)
		var whiff=f.move!="" and f.frame>DATA[f.move][1]+(7 if f.move in ["heavy","sweep","throw","quarry","rush","boulder"] else 2)
		if a=="light" and free and f.counter>0 and linked(f):
			if skill(f,"chase"): f.frame=1
		elif a=="dash" and free and can_dash and floor_contact and m.dot(diff.normalized())>0.6 and diff.length()>1.3:
			if skill(f,"rush"): f.frame=1
		elif a=="dash" and can_dash and (free or cancel or whiff):
			f.chi-=15
			f.reload=27
			f.dash_cd=27
			f.grace=8
			f.v=(m.normalized() if m.length()>0.1 else -f.dir)*19
			f.queue=""
			state(f,"Dash",12)
			f.dash_jump=floor_contact
			f.air_dash=not floor_contact
			emit("dash",f.p+Vector2.DOWN,f.v.normalized())
		elif free and a=="jump" and floor_contact:
			f.v.y=JUMP_SPEED
			f.jump_age=1
			f.diving=false
			f.queue=""
			f.low=false
			emit("lift",f.p,Vector2.DOWN)
		elif a=="jump" and not floor_contact:
			pass # Keep the input buffered for the last nine ticks before landing.
		elif free or (cancel and ((f.move in BASIC+["rush","chase","flurry"] and a in SKILLS+["light","heavy"]) or (f.move=="earth" and a in ["air","light"]) or (f.move=="air" and a in ["fire","light"]) or (f.move=="water" and a in ["light","heavy"]))):
			a=route(f,a)
			if a in ["blast","boulder"] and c.get("charged",false): f.charge=1
			else: f.charge=0
			if skill(f,a): f.frame=1
	if f.buffer<=0: f.queue=""
	if f.move in FLASH and travel(f): return
	var vel=Vector2.ZERO
	if f.state in ["Idle","Move"]:
		f.drive=steer(f.drive,m.x,not floor_contact,f.low)
		vel.x=f.drive
	elif f.state in ["Guard","Parry"]:
		f.drive=0.0
		vel=m*2.0
	elif f.move!="":
		if f.frame<=DATA[f.move][0]:
			if diff.length()>0.1 and c.get("lock",true): f.dir=diff.normalized()
			if f.move in BASIC+["fire","air","earth"] and diff.length()>1.25:
				vel=f.dir*(17 if f.move in ["fire","air"] else 6)
			if f.move=="fire" and f.p.y>ground(f.p)+0.2:
				f.v.y=-11.5 if f.jump_age>0 else -1.5
				if f.jump_age>0: f.diving=true
		if f.jump_age>0 and f.move in BASIC:
			f.carry*=0.9
			vel.x=clampf(vel.x+f.carry,-10.0,10.0)
	if f.move in ["jet","ridge","ride","slip"] and f.frame<=DATA[f.move][1]: vel=f.dir*(15 if f.move!="slip" else 19)
	if f.pull>0: f.v=(f.anchor-f.p)*60.0/float(f.pull)
	if f.jump_age>0:
		if f.jump_age>=4 and f.jump_age<=10 and not c.get("jump_hold",true):
			f.v.y=minf(f.v.y,6.3)
		if f.jump_age>=7 and f.v.y<=5 and c.get("low",false) and free and not f.diving:
			f.diving=true
			f.v.y=-15.0
			emit("drop",f.p+Vector2.DOWN,Vector2.UP)
		f.jump_age+=1
		f.v.y-=(JUMP_GRAVITY if f.v.y>0 else DIVE_GRAVITY)/60.0
	else: f.v.y-=28.0/60
	f.p=legal(f.p+(vel+f.v)/60.0)
	if f.p.y<=ground(f.p) and f.v.y<0:
		if f.jump_age>0:
			if f.diving: emit("land",f.p,Vector2.DOWN)
			f.jump_age=0
			f.diving=false
			f.carry=0.0
		f.v.y=0.0
		if f.slam:
			f.slam=false
			emit("crater",f.p,Vector2.DOWN)
			events.back().append(1-f.side)
			f.v.x*=0.32
			var rock=wall(f.p,f.p,1.1)
			if rock!=null: break_rock(rock,"heavy")
	if f.state!="Dash" and f.pull==0:
		f.v.x*=0.85

	if f.state=="Dash" and f.wait<=1: f.v=Vector2.ZERO


func break_rock(r,a):
	r.hp-=3 if a in ["earth","boulder","heavy"] else 1
	emit("shatter" if r.hp<=0 else "impact",r.p+Vector2.DOWN)

func attack(f):
	var a=f.move
	var d=DATA[a]
	if f.frame<d[0] or f.frame>d[1]: return
	var origin=f.p+Vector2.DOWN*1.0
	if a=="flurry":
		if f.frame not in [4,9]: return
		if f.frame==9: f.hits=[]
	if f.frame==d[0]:
		if not a in FLASH: emit(a,origin,f.dir)
		if a=="water":
			events.back().append(absf(fighters[f.target].p.x-f.p.x))
			# A timed hook douses the caster and catches incoming flame along its line.
			f.burn=0
			for shot in shots:
				var along=(shot.p-origin).dot(f.dir)
				if shot.a=="blast" and fighters[shot.owner].side!=f.side and along>0 and along<=d[4] and absf(shot.p.y-origin.y)<1.35 and wall(origin,shot.p)==null:
					emit("steam",shot.p,Vector2.DOWN)
					shots.erase(shot)
					break
		if a=="brace":
			f.armor=50
			return
		if a=="turn":
			f.reflect=18
			return
		if a in ["slip","feint"]: return
		if a=="ward":
			for ally in fighters:
				if ally.side==f.side and ally.hp>0 and ally.p.distance_to(f.p)<4:
					ally.hp=mini(1000,ally.hp+45)
					ally.ward=150
					ally.burn=0
			return
		if a in SHOTS:
			var aim=f.dir
			if flat(fighters[f.target].p-f.p).length()>0.5:
				aim=(f.dir*maxf(1,flat(fighters[f.target].p-f.p).length())+Vector2.DOWN*(fighters[f.target].p.y-f.p.y)).normalized()
			shots.append({"p":origin,"v":aim*(22 if a=="blast" else 15),"owner":f.id,"a":a,"ttl":75,"power":f.charge,"flow":f.flow})
			return
		if a in ["earth","wall"]:
			var p=flat(f.p+f.dir*(3.4 if a=="earth" else 1.7))
			if p.length()<13.7 and wall(f.p,p)==null:
				var clear=true
				for other in fighters:
					if flat(p-other.p).length()<1.2: clear=false
				if clear:
					var item={"p":p,"hp":2,"ttl":210}
					var slot=-1
					for i in range(PILLARS.size(),rocks.size()):
						if rocks[i].hp<=0: slot=i
					if slot>=0: rocks[slot]=item
					else: rocks.append(item)
		if a=="wall": return
		var ahead=wall(origin,origin+f.dir*d[4])
		if ahead!=null: break_rock(ahead,a)
	if a in ["brace","turn","slip","feint","ward","wall"]: return
	for b in fighters:
		if b.side==f.side or b.hp<=0 or b.id in f.hits: continue
		var sample=history[maxi(0,history.size()-1-f.lag)][0][b.id]
		if a in ["chase","flurry","meteor"] and b.id!=f.target: continue
		var pos=b.p if f.lag==0 or a in FLASH else sample[0]
		var delta=pos-f.p
		var along=flat(delta).dot(f.dir)
		var in_range=along>=-0.15 and along<=d[4]+0.45 and (flat(delta)-along*f.dir).length()<=d[5]+0.4
		if a in ["vent","vortex"]: in_range=flat(delta).length()<=d[4]
		if a in LOW and delta.y>0.5: continue
		if a=="throw" and (b.p.y>ground(b.p)+0.1 or absf(delta.y)>0.2 or along>1.18): continue
		if a in ["jab","cross","kick"] and b.low and b.state in ["Idle","Move","Guard"]: continue
		if not in_range or absf(delta.y)>(2.9 if a in ["air","fire","earth","water"] else 1.6): continue
		if wall(origin,pos+Vector2.DOWN)!=null: continue
		f.hits.append(b.id)
		strike(f,b,a,f.dir if not a in ["vent","vortex"] else flat(delta).normalized(),0,sample if f.lag>0 else [])
		if f.move=="": return

func projectile(s):
	var old=s.p
	s.p+=s.v/60.0
	s.ttl-=1
	var rock=wall(old,s.p,0.32)
	if rock!=null:
		break_rock(rock,s.a)
		shots.erase(s)
		return
	if s.ttl<=0 or flat(s.p).length()>15:
		shots.erase(s)
		return
	var f=fighters[s.owner]
	for b in fighters:
		if b.side==f.side or b.hp<=0: continue
		if (b.p+Vector2.DOWN).distance_to(s.p)>DATA[s.a][5]+0.55: continue
		if b.move=="wind" and b.frame<=11:
			shots.erase(s)
			emit("wind",s.p)
			return
		var read_shot=b.state=="Guard" and b.dir.dot(s.v)<0 and f.stale>=1 and f.pattern==s.a
		if b.state=="Parry" or (b.move=="vortex" and b.frame>=5 and b.frame<=15) or b.reflect>0 or b.ward>0 or read_shot:
			if read_shot: confirm_opener(f,s.flow)
			s.owner=b.id
			s.v=-s.v
			s.flow={"opener":s.a,"tier":-1}
			b.reflect=0
			b.ward=0
			emit("parry",s.p)
			return
		strike(f,b,s.a,flat(s.v).normalized(),s.power,[],s.flow)
		shots.erase(s)
		return

func confirm_opener(f,flow):
	if flow.tier<0:
		f.stale=mini(2,f.stale+1) if f.pattern==flow.opener else 0
		f.pattern=flow.opener
		f.pattern_until=tick+READ_TICKS
		flow.tier=f.stale
	return flow.tier

func strike(f,b,a,dir,power,sample,shot_flow={}):
	var d=DATA[a]
	var stance=b.state if sample.is_empty() else sample[2]
	if b.grace>0 or (not sample.is_empty() and sample[4]>0) or b.state=="Knockdown": return
	# A teammate cannot convert an established solo juggle into a late assist.
	if b.received>=4 and b.attacker!=f.id: return
	var front=b.dir.dot(-dir)>0.0
	var is_shot=a in SHOTS
	var flow=shot_flow if is_shot else f.flow
	if flow.is_empty(): flow={"opener":a,"tier":-1}
	var tier=confirm_opener(f,flow)
	# Sustained guard turns a third predictable melee opener into a counter.
	# An ordinary parry still requires the short timing window.
	if front and (stance=="Parry" or (stance=="Guard" and tier==2)) and not is_shot and a!="throw":
		f.struck="parry"
		state(f,"Hitstun",23)
		f.freeze=5
		b.chi=minf(100,b.chi+12)
		b.counter=14
		b.mark=f.id
		emit("parry",b.p+Vector2.DOWN,-dir)
		return
	if not is_shot:
		f.contact=tier<2
		f.freeze=d[11]
	if b.armor>0 and a in ["jab","cross","kick","low","palm","rush","jet"]:
		f.contact=false
		if a=="rush":
			f.v=-dir*6.0
			state(f,"Hitstun",14)
		b.armor=0
		emit("block",b.p+Vector2.DOWN)
		return
	if (front and stance=="Guard" and a!="throw" and (a not in LOW or b.low) and not (a in ["heavy","fire"] and b.low)) or b.ward>0:
		var force=105 if a=="quarry" else 70 if a in ["heavy","earth","boulder"] else 18
		if b.ward>0:
			b.ward=0
			force=0
		b.guard=maxf(0,b.guard-force*GUARD_SCALE[tier])
		b.v=dir*4
		if b.guard>0:
			emit("block",b.p+Vector2.DOWN,-dir)
			b.freeze=2
			return
		b.guard_lock=65
		emit("shatter",b.p+Vector2.DOWN,dir)
	# Switching hands mid-combo can't reset stun limits. An assist opens
	# a free escape immediately and the fourth contact ends a team juggle.
	if b.attacker>=0 and b.attacker!=f.id: b.assisted=true
	if b.attacker==f.id and b.element!="" and d[12]!="" and d[12]!=b.element and tier==0:
		f.guard=minf(100.0,f.guard+WEAVE_GUARD)
		f.guard_lock=maxi(0,f.guard_lock-int(WEAVE_GUARD))
		f.weave=42
	b.attacker=f.id
	b.element=d[12]
	var amount=int(d[6]*maxf(0.4,1.0-b.received*0.1)*(1.4 if power else 1.0)*DAMAGE_SCALE[tier]*(0.65 if b.assisted else 1.0))
	b.hp=maxi(0,b.hp-amount)
	b.received+=1
	b.chain=37
	f.combo=b.received
	b.chain_damage=(0 if b.received==1 else b.chain_damage)+amount
	f.damage=b.chain_damage
	f.last_damage=amount
	b.freeze=d[11]
	var height=1.0
	if a in LOW: height=0.34
	elif a in ["jab","cross","kick","palm","quarry"]: height=1.40
	elif a=="heavy": height=1.6
	if a in FLASH:
		var force=Vector2(dir.x,-1.55) if a=="meteor" else (Vector2(dir.x*0.38,1) if a=="rush" else dir)
		var cue={"rush":"launch","chase":"launch","flurry":"flurry","meteor":"meteor"}[a]
		var h={"rush":1.63,"flurry":1.23,"meteor":0.86,"chase":1.12}[a]
		emit(cue,b.p+Vector2(0,h)-dir*0.19,force,amount)
		events.back().append(f.side)
	else:
		emit("impact",b.p+Vector2(0,height)-dir*0.19,dir,amount)
	var capped=b.received>=7 or (b.assisted and b.received>=4)
	if not capped and b.move=="boulder" and b.frame<17 and a in ["jab","cross","kick"]: return
	if tier>0 or b.assisted or b.received>=5: b.reversal=FREE_BREAK_TICKS
	if not is_shot and tier<2 and (f.mark<0 or b.id==f.target): f.mark=b.id
	b.counter=0
	b.struck=a
	if a in FLASH and dir!=Vector2.ZERO: b.dir=-dir
	b.turn=1 if a=="throw" else 0
	b.v=dir*d[8]+Vector2.DOWN*d[9]
	b.pull=0
	if tier==2 and b.hp>0 and not capped:
		# A read still deals damage. It cannot restart pull, burn, knockdown
		# or pursuit pressure. The defender has eight protected action ticks.
		b.v=dir*3
		b.grace=14
		b.slam=false
		state(b,"Hitstun",6)
		return
	if a=="water":
		b.pull=7
		b.anchor=f.p+f.dir*1.18
	if d[12]=="fire": b.burn=82
	if d[12]=="water": f.burn=0
	if a in ["air","earth","heavy","kick"]: b.juggles+=1
	b.slam=a=="meteor" or (a=="fire" and b.p.y>0.7)
	if b.hp==0 or a in ["meteor","fire","boulder","throw","sweep","undertow"] or b.juggles>=3 or capped:
		state(b,"Knockdown",30)
		b.v.y=5.0 if a=="throw" else minf(b.v.y,0)
	else:
		state(b,"Hitstun",maxi(8,int(d[7]*(0.75 if tier==1 else 1.0))-b.received+1))

