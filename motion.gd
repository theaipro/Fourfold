extends RefCounted

# Authoring coordinates in local pixels, y up. Pivot, collar, back/front ankles,
# far/near hands, shoulder turn, head pitch. The drawing rig solves the hinges.
const KEYS={
	"compress":[-15,44,17,83,-65,6,45,6,53,81,-15,14,0.8,0.45],
	"flashrun":[8,51,64,73,-84,19,44,6,-15,42,-5,14,-0.58,0.35],
	"loadupper":[17,54,51,95,-66,9,50,6,72,113,18,34,-0.8,0.23],
	"launcher":[27,85,66,128,-48,15,47,6,2,97,112,195,1,-0.45],
	"vault":[14,103,26,160,-57,52,68,91,-29,107,37,232,0.86,-0.35],
	"fold":[9,78,41,111,-40,32,38,82,-12,63,81,97,0.49,0.33],
	"bolt":[0,78,59,96,-93,39,-75,17,-23,114,-23,61,0.69,0.26],
	"hang":[-6,80,-19,133,-43,6,25,82,-89,122,37,139,-0.49,0.1],
	"skyheel":[4,103,-44,129,-73,40,110,110,-96,76,8,148,-0.75,0.02],
	"scissor":[-1,96,-33,139,-72,24,64,67,-93,141,12,121,0.2,0.22],
	"airjab":[10,81,49,114,-62,37,42,35,65,128,137,134,0.81,0.16],
	"reload":[-5,83,24,132,-47,36,58,66,-26,107,66,134,0.14,0.34],
	"aircross":[18,82,62,117,-63,18,42,24,151,112,43,84,-1,0.3],
	"wheel":[-9,88,4,138,-51,53,40,72,-22,85,41,91,1,0.38],
	"windmill":[2,96,-27,140,-59,26,55,182,-88,108,31,162,-0.77,0.22],
	"axe":[-1,95,-42,135,-71,26,89,37,-112,102,16,137,-0.72,0.28],
	"drop":[3,89,8,145,-60,46,54,8,-66,101,68,171,0.68,0.30],
	"skip":[-16,40,-58,72,-58,6,65,24,-92,8,-14,117,-0.6,-0.64],
	"sent":[0,87,-54,92,78,36,81,100,-78,26,-4,41,0.95,-0.44],
	"airhit":[9,82,-35,116,-18,21,84,39,24,144,50,92,-0.41,-0.65],
	"grounded":[-6,17,-61,22,81,6,51,44,-115,6,-7,18,-0.2,-1.34],
	"jab_load":[-9,78,1,132,-57,6,52,6,38,145,57,127,-0.08,0.07],
	"catch":[6,76,27,125,-57,6,52,6,48,142,62,116,0.44,0.19],
	"drive":[16,68,48,111,-64,10,58,6,106,127,44,118,-0.77,0.2],
	"windkick":[-6,89,-25,137,-13,6,48,91,-70,102,23,142,0.2,0.16],
	"snap":[-3,76,-37,117,-55,6,62,7,6,132,39,92,-0.54,-0.61],
	"shins":[-13,56,22,95,-63,6,28,36,-40,77,71,51,0.51,0.41],
	"lift":[8,101,-40,142,-56,34,67,49,-87,108,6,88,-0.69,-0.69],
	"snared":[-11,67,35,106,-73,6,44,18,86,74,-28,130,0.42,0.31],
	"offbalance":[-14,68,49,98,-78,38,40,6,86,63,84,105,-0.6,0.32],
	"trip":[-12,41,-48,79,-23,13,91,72,-103,32,3,98,0.21,-0.49],
	"flung":[-4,72,-41,37,72,101,10,158,-104,51,-22,10,-0.67,-1.29],
	"bracefall":[-2,23,-56,30,31,86,90,56,-107,8,-26,62,-0.25,-1.41],
	"spring":[-6,46,38,68,-65,8,41,6,15,8,79,48,0.72,0.32],
	"ready":[-8,80,4,134,-61,6,52,6,37,140,69,128,0.31,0.09],
	"watch":[-5,71,15,124,-68,6,53,6,76,127,51,152,-0.37,0.16],
	"guard":[-8,72,13,123,-58,6,49,6,33,155,48,141,-0.22,0.21],
	"parry":[-19,76,-12,130,-62,6,39,6,15,125,54,165,0.56,-0.09],
	"duck":[-17,43,12,88,-62,6,45,6,34,113,57,91,0,0.22],
	"guard_low":[-20,42,9,84,-67,6,47,6,35,107,59,58,0.17,0.19],
	"dash":[9,50,63,74,-84,10,49,6,-15,46,2,17,0.65,0.22],
	"backdash":[-17,64,-47,115,12,25,63,6,2,115,23,89,-0.4,-0.13],
	"airborne":[-6,92,14,146,-56,53,44,55,18,161,73,136,0.25,0.15],
	"jump":[-8,97,4,153,-41,17,48,79,-41,108,49,198,0.55,-0.18],
	"fall":[-6,80,21,131,-76,43,48,15,-52,144,64,95,0.5,0.19],
	"land":[-9,42,35,79,-74,6,45,6,-22,106,53,12,0.3,0.32],
	"jab":[10,80,39,131,-56,7,57,6,56,134,124,144,1.0,0.11],
	"cross":[16,75,56,119,-55,14,58,6,139,134,48,94,-1.0,0.06],
	"kick":[-1,97,-34,141,-12,6,102,131,-101,116,5,146,-0.2,0.16],
	"heavy":[15,96,34,151,-44,14,44,6,45,118,81,222,1,-0.27],
	"low":[7,43,47,83,-70,6,57,6,52,92,125,56,0.84,0.13],
	"sweep":[-4,35,-50,68,-57,6,101,13,-84,9,0,99,-0.5,0.03],
	"throw":[21,64,64,102,-52,7,61,6,84,62,99,135,0.0,0.31],
	"feint":[-11,69,24,117,-61,6,54,6,41,125,77,106,0.37,0.09],
	"fire":[4,100,-29,146,-30,10,108,92,-86,112,13,161,-0.1,0.31],
	"palm":[14,71,47,118,-65,7,64,6,8,96,130,117,0.9,0.10],
	"blast":[9,60,44,106,-66,6,67,6,111,102,122,134,0.3,0.08],
	"breath":[-5,67,31,110,-70,6,60,6,-35,81,69,76,0.22,-0.08],
	"vent":[-4,75,-11,131,-68,6,65,6,-81,162,60,147,0.21,-0.18],
	"jet":[9,52,58,80,-85,14,53,6,2,44,138,91,0.83,0.22],
	"water":[-22,71,-41,126,-64,6,56,6,-98,88,29,148,0.7,-0.01],
	"turn":[-15,77,-19,134,-63,6,54,6,-58,191,49,110,0.23,0.14],
	"ward":[-2,64,-4,122,-67,6,66,6,-68,152,59,165,0,0.0],
	"ice":[9,79,25,135,-55,6,53,6,-44,149,106,151,1,-0.04],
	"undertow":[-16,45,13,89,-64,6,74,6,-60,78,76,43,0.45,0.15],
	"ride":[7,36,56,64,-83,7,80,6,-12,41,114,88,0.2,0.1],
	"air":[-4,94,-19,149,-42,13,36,77,-84,123,22,218,0.74,-0.25],
	"vortex":[-1,85,11,144,-57,6,59,6,-62,171,77,108,0.22,0.02],
	"push":[12,80,43,129,-48,6,67,6,105,100,119,150,0.2,0.09],
	"wind":[0,91,-16,145,-22,6,60,49,-74,98,46,191,0.33,0.03],
	"slip":[14,44,68,66,-82,6,68,6,2,40,119,30,-0.2,0.25],
	"shear":[4,83,32,132,-52,8,50,6,-31,97,112,121,0.9,0.07],
	"earth":[-1,53,14,111,-74,6,74,6,-29,139,73,159,0.59,0.1],
	"wall":[-9,57,-10,115,-75,6,64,6,8,185,55,164,0.2,-0.16],
	"boulder":[-12,61,-35,114,-68,6,61,6,-75,171,22,157,-0.34,-0.19],
	"brace":[0,55,9,112,-73,6,73,6,42,145,48,77,0.4,0.21],
	"quarry":[19,54,61,94,-70,6,78,6,14,68,143,107,1,0.16],
	"ridge":[14,47,51,91,-75,12,70,6,2,67,100,52,0.8,0.18],
	"hurt":[-5,78,-47,118,-58,6,59,6,-104,77,8,89,-0.2,-0.46],
	"crumple":[-9,54,28,93,-65,6,49,6,64,65,6,51,0.33,0.5],
	"tumble":[-8,68,-64,79,24,123,56,91,-116,49,-58,140,-0.38,-0.8],
	"down":[-2,15,-60,16,72,6,98,13,-91,8,-9,8,-0.2,-1.37],
	"rise":[-23,28,-40,78,-56,6,55,6,-85,10,25,56,0.28,0.13],
	"coil":[-22,66,-17,124,-64,6,49,6,-49,86,37,139,-0.65,0.08],
	"chamber":[-7,94,-23,149,-23,6,34,73,-15,129,38,161,0.32,0.10],
	"windup":[-24,69,-43,123,-70,6,51,6,-102,154,6,99,-0.8,-0.19],
	"stamp":[-19,83,-27,140,-52,6,36,48,-61,174,19,177,-0.15,0.08],
	"gather":[-14,51,17,96,-70,6,62,6,-24,44,57,42,0.1,0.3],
	"draw":[-23,72,-34,130,-69,6,40,6,-71,101,-6,155,0.01,-0.05],
	"reach":[10,79,46,127,-58,7,58,6,70,94,117,160,0.9,0.02],
	"rotate":[-8,80,-14,139,-59,6,52,6,27,169,-54,106,-0.9,0.18],
	"recoil":[1,68,29,121,-58,7,60,6,6,85,61,119,0.04,0.21],
	"plant":[12,62,53,105,-69,7,63,6,13,72,72,54,0.48,0.26],
	"apex":[-6,93,-25,147,-22,22,72,151,-89,127,17,162,0.18,0.1],
	"follow":[0,74,33,119,-58,8,65,6,-26,89,97,79,0.2,0.23]
}
# Each move travels through its own load, release and return silhouettes.
const PATHS={
	"rush":["compress","launcher","vault"], "chase":["hang","skyheel","scissor"],
	"flurry":["fold","airjab","aircross"], "meteor":["wheel","axe","drop"],
	"jab":["jab_load","jab","catch"],"cross":["coil","cross","drive"],
	"heavy":["gather","heavy","reach"],"kick":["chamber","kick","windkick"],
	"sweep":["land","sweep","duck"],"throw":["reach","throw","plant"],
	"low":["duck","low","guard_low"],"feint":["coil","feint","guard"],
	"air":["rotate","air","airborne"],"fire":["apex","fire","land"],
	"water":["reach","water","draw"],"earth":["stamp","earth","brace"],
	"vortex":["rotate","vortex","wind"],"wall":["gather","wall","guard"],
	"jet":["coil","jet","plant"],"undertow":["windup","undertow","duck"],
	"ridge":["brace","ridge","gather"],"boulder":["boulder","quarry","plant"],
	"blast":["draw","blast","follow"],"ward":["gather","ward","turn"],
	"slip":["rotate","slip","guard_low"],"turn":["water","turn","rotate"],
	"brace":["coil","brace","guard_low"],"push":["coil","push","follow"],
	"quarry":["windup","quarry","plant"],"breath":["draw","breath","recoil"],
	"vent":["duck","vent","ward"],"ice":["rotate","ice","water"],
	"ride":["gather","ride","plant"],"palm":["coil","palm","follow"],
	"shear":["wind","shear","turn"],"wind":["chamber","wind","rotate"]
}
const SUPPORT=["kick","sweep","earth","air","fire","undertow"]
var last=[]
var stage=""
var base=[]
var phase=0.0
var age=0.0
var time=0.0
var flow=0.0
var last_x=0.0
var face=1
var last_tick=-1
var key="ready"
var trail=[]
var old_pos=Vector2.ZERO
var old_frame=-1
var old_hit=-1
var landing=0.0
var pivot=0.0
var pivot_pose=[]
var last_move=""
var brake=0.0

var dust=[]
var was_air=false
var ground_age=0.0
var blocked=0.0
var last_dir=0
var last_hp=1000

static func pose(name):
	var v=KEYS.get(name,KEYS.ready)
	return [Vector2(v[0],-v[1]),Vector2(v[2],-v[3]),Vector2(v[4],-v[5]),Vector2(v[6],-v[7]),Vector2(v[8],-v[9]),Vector2(v[10],-v[11]),float(v[12]),float(v[13])]

static func blend(a,b,u):
	var q=[]
	for i in range(8): q.append(lerp(a[i],b[i],clampf(u,0,1)))
	return q

static func stance(side,t):
	var q=pose("ready" if side==0 else "watch")
	var beat=sin(t*(3.8 if side==0 else 4.6))
	var sway=sin(t*2.4+side)
	q[0]+=Vector2(4*sway,2.5*beat)
	q[1]+=Vector2(6*sway,3.2*beat)
	q[4]+=Vector2(5*sway+sin(t*6),3.7*beat)
	q[5]+=Vector2(7*sway,5*sin(t*3.6-0.48))
	q[6]+=sway*0.2
	return q

# Movement is driven by distance. During support the ankle retreats exactly
# as far as the root advances. The opposite leg swings through a lifted arc.
func travel(backwards,low,careful=false,side=0):
	var q=pose("guard_low" if low else ("guard" if backwards else "dash"))
	var step=phase*TAU
	var stride=96 if careful else (144 if low or backwards else 244)
	var support=0.56 if careful else (0.52 if low or backwards else 0.38)
	var wave=sin(step)
	if careful:
		q=pose("guard_low" if low else "guard")
		q[0]+=Vector2(wave*3,3*cos(2*step))
		q[1]+=Vector2(wave*5,3*cos(2*step+0.4))
	elif not low:
		q[0]=Vector2(1,-81+5*cos(2*step))
		q[1]=Vector2(-12 if backwards else 43,-120+6*cos(2*step+0.36))
	for i in range(2):
		var u=fposmod(phase+i*0.5,1.0)
		var length=support*stride
		var dx=length*(0.5-u/support)
		var h=0.0
		if u>support:
			var t=(u-support)/(1.0-support)
			dx=length*(smoothstep(0.0,1.0,t)-0.5)-sin(TAU*t)*(4 if careful else 14)
			h=sin(t*PI)*(13 if careful else (23 if backwards or low else 53))*(1.0+0.27*cos(t*PI))
		if backwards: dx=-dx
		if low or backwards or careful: dx+=(-48 if i==0 else 48) if careful else (-31 if i==0 else 31)
		q[2+i]=Vector2(dx,-6-h)
		var pump=sin(step-1.18+PI*i)
		if not backwards and not low and not careful:
			# Each lead hand has a different line through the running cycle.
			q[4+i]=q[1]+(Vector2(-44+27*pump,38-20*pump) if side==0 else Vector2(6+58*pump,13-35*pump))
		else:
			q[4+i].x+=pump*8
	q[6]=wave*(0.24 if careful else 0.86)
	return q

# Authored keys on the actual simulation clock. Angles rotate the entire
# skeleton around the pelvis. A held impact never advances this timeline.
const RUSH_KEYS={
	"rush":[[0,"base"],[1,"compress"],[3,"flashrun"],[5,"loadupper"],[7,"launcher"],[9,"launcher"],[12,"vault"],[16,"catch"],[22,"rest"]],
	"chase":[[0,"base"],[1,"fold"],[3,"bolt"],[5,"hang"],[6,"hang"],[8,"skyheel"],[10,"skyheel"],[14,"scissor"],[18,"airborne"],[24,"rest"]],
	"flurry":[[0,"base"],[2,"fold"],[4,"airjab"],[5,"airjab"],[7,"reload"],[9,"aircross"],[10,"aircross"],[14,"scissor"],[21,"rest"]],
	"meteor":[[0,"base"],[2,"fold"],[4,"wheel"],[7,"wheel"],[9,"windmill"],[10,"windmill"],[12,"axe"],[14,"axe"],[17,"drop"],[20,"land"],[24,"spring"],[31,"rest"]]
}

static func key_pose(k,initial,rest):
	if k=="base": return initial
	if k=="rest": return rest
	return pose(k)

static func rush_pose(a,frame,initial,rest):
	var seq=RUSH_KEYS[a]
	for j in range(1,seq.size()):
		var l=seq[j-1]
		var r=seq[j]
		if frame>r[0]: continue
		var v=float(frame-l[0])/(r[0]-l[0])
		var q=blend(key_pose(l[1],initial,rest),key_pose(r[1],initial,rest),smoothstep(0,1,v))
		if a=="meteor" and frame>=2 and frame<10:
			q.append(TAU*smoothstep(1.8,10.1,frame))
		if a=="rush" and frame==6: q[5].x+=30
		if a=="chase" and frame==7: q[3]+=Vector2(12,-24)
		if a=="meteor" and frame==11: q[3].x+=28
		if a=="flurry" and frame==8: q[4].y-=23
		return q
	return rest.duplicate()

static func attack(a,frame,d,initial,rest):
	if a in RUSH_KEYS:
		if frame==d[0]: return pose(PATHS[a][1])
		if frame>=d[2]: return rest.duplicate()
		return rush_pose(a,frame,initial,rest)
	var path=PATHS[a]
	var chamber=pose(path[0])
	var hit=pose(path[1])
	var follow=pose(path[2])
	if frame>=d[2]: return rest.duplicate()
	if frame==d[0]: return hit
	var peak=float(d[0])
	var load_time=peak*(0.37 if a in ["jab","cross","palm"] else 0.53)
	var q=[]
	if frame<=load_time:
		q=blend(initial,chamber,smoothstep(0,load_time,frame))
	elif frame<=peak:
		var v=clampf((frame-load_time)/(peak-load_time),0,1)
		for i in range(8):
			var amt=1.0-pow(1.0-v,2.0) if i in [0,2,6] else smoothstep(0.0,1.0,v)
			if i in [4,5]: amt=pow(v,1.38)
			var value=lerp(chamber[i],hit[i],amt)
			if i in [4,5] and a in ["air","vortex","water","turn","ward","shear","boulder"]:
				value.y-=sin(PI*v)*(34 if i==5 else 17)
			if i==3 and a in SUPPORT:
				value.y-=sin(PI*v)*(8 if a=="earth" else 19)
				if a=="kick": value.x+=sin(PI*v)*18
			if a=="heavy" and i==5: value.x+=sin(PI*v)*33
			if a=="cross" and i==4: value.y-=sin(PI*v)*13
			if a=="sweep" and i==3: value.y=minf(value.y+sin(PI*v)*23,-7.0)
			q.append(value)
	elif frame<=d[1]:
		q=hit
		var drive=sin((frame-peak)/(d[1]-peak+1.0)*PI)
		q[1].x+=drive*3
		q[4 if a=="cross" else (3 if a in ["kick","fire","sweep"] else 5)].x+=drive*4
	else:
		var u=(frame-d[1])/float(d[2]-d[1])
		var w=0.34 if a!="kick" else 0.37
		q=blend(hit,follow,smoothstep(0,w,u)) if u<w else blend(follow,rest,smoothstep(w,1,u))
	return q

# Reflect the old stance into the new facing space. Swap ankle roles
# so the support foot stays in place when the opponent crosses over.
static func reverse_pose(src):
	var q=src.duplicate()
	for j in range(6): q[j].x=-q[j].x
	q[2]=Vector2(-src[3].x,src[3].y)
	q[3]=Vector2(-src[2].x,src[2].y)
	q[6]=-src[6]
	q[7]=-src[7]
	return q

static func reaction(move):
	if move in ["rush"]: return "lift"
	if move in ["chase"]: return "sent"
	if move=="flurry": return "airhit"
	if move in ["jab","kick","cross","palm","quarry"]: return "snap"
	if move in ["low","ride","ridge"]: return "shins"
	if move in ["heavy","earth","air","vent","vortex"]: return "lift"
	if move=="water": return "snared"
	if move=="parry": return "offbalance"
	if move in ["blast","breath","push","shear","ice"]: return "crumple"
	return "hurt"

func fall_pose(f,airborne):
	if f.struck=="meteor":
		if airborne: return blend(pose("sent"),pose("tumble"),smoothstep(0,6,age))
		if ground_age<4: return blend(pose("skip"),pose("grounded"),smoothstep(0,4,ground_age))
		return blend(pose("grounded"),pose("down"),smoothstep(4,12,ground_age))
	var thrown=f.struck=="throw"
	var trip=f.struck in ["sweep","undertow"]
	var release=pose("offbalance" if thrown else ("trip" if trip else "hurt"))
	var spin=pose("flung" if thrown else "tumble")
	if airborne:
		if thrown: return blend(release,spin,smoothstep(1,16,age))
		return blend(release,spin,smoothstep(1,8,age))
	var a=ground_age
	var flat=pose("down")
	if a<4: return blend(release if age<=a else spin,pose("bracefall"),smoothstep(0,4,a))
	var q=blend(pose("bracefall"),flat,smoothstep(4,12,a))
	q[0].y-=sin(PI*clampf((a-4)/7,0,1))*6.0
	return q

func puff(p,dir,amount):
	dust.append([p,dir,time,amount])
	if dust.size()>5: dust.pop_front()

func update(f,sim,_dt):
	var facing=1 if f.dir.x>=0 else -1
	var dx=(f.p.x-last_x)*96.0*facing
	if last_tick==sim.tick: return
	var ticks=clampi(sim.tick-last_tick,1,6)
	var past_pos=old_pos
	old_pos=f.p
	var reset=last_tick<0 or sim.tick<last_tick or (absf(dx)>125 and f.move not in RUSH_KEYS)
	last_x=f.p.x
	last_tick=sim.tick
	var flip=not reset and facing!=face and not last.is_empty()
	if reset:
		dust.clear()
		pivot=0
		brake=0
		was_air=false
		ground_age=0
		last=[]
		trail.clear()
		dx=0.0
		stage=""
	if flip:
		last=reverse_pose(last)
		pivot_pose=last.duplicate()
		pivot=7
		trail.clear()
		stage=""
		flow=-flow
	face=facing
	var impact_hold=f.freeze>0 and f.frame==old_frame and old_hit==f.received and last_move==f.state+f.move and last_hp==f.hp and not last.is_empty()
	last_move=f.state+f.move
	last_hp=f.hp
	old_frame=f.frame
	old_hit=f.received
	if impact_hold: return
	var delta=ticks/60.0
	time+=delta
	flow=lerpf(flow,clampf(dx/ticks/10.88,-1.6,1.6),1-exp(-delta*19))
	var airborne=f.p.y>sim.ground(f.p)+0.025
	var just_landed=was_air and not airborne
	var rest=stance(f.side,time+f.id*0.83)
	was_air=airborne
	while not dust.is_empty() and time-dust.front()[2]>0.24: dust.pop_front()
	if just_landed: puff(f.p,0,1.35 if f.state=="Knockdown" else 0.88)
	if f.freeze>0 and f.state in ["Guard","Parry"]: blocked=7
	if f.state=="Hitstun": pivot=0
	var name=f.state+f.move
	key="ready"
	if f.hp<=0 or f.state=="Knockdown": key="down"
	elif f.state=="Recovery": key="rise"
	elif f.state=="Hitstun": key="hurt"
	elif f.state=="Dash": key="dash" if dx>=0 else "backdash"
	elif f.move!="": key=f.move
	elif airborne: key="jump" if f.v.y>0 else "fall"
	elif f.low: key="guard_low" if f.state in ["Guard","Parry"] else "duck"
	elif f.state in ["Guard","Parry"]: key=f.state.to_lower()
	elif f.state=="Move": key="run" if dx>=0 else "retreat"
	if f.move=="" and not key in ["hurt","down","rise"]: name=key
	var stepping=key in ["guard","guard_low","duck"] and absf(dx)>0.06 and f.freeze==0
	if stepping: name+="step"
	if key in ["hurt","down"]: name+=str(f.received)+f.struck
	var changed=stage!=name
	if changed:
		landing=0.0
		age=0.0
		base=rest if last.is_empty() else last.duplicate()
		if key=="down": ground_age=0
		if key in ["dash","backdash"] and not airborne: puff(f.p,-face if key=="dash" else face,1.06)
		if stage in ["run","retreat"] and key in ["ready","run","retreat","guard"] and not airborne:
			brake=8
			puff(f.p+Vector2(face*0.39,0),face,0.55)
		else: brake=0
		if just_landed and key in ["ready","run","retreat"]:
			landing=1.0
		stage=name
	age+=ticks
	var q=rest
	if f.move!="" and key==f.move:
		q=attack(key,f.frame,sim.DATA[key],base,rest)
		if airborne and key not in RUSH_KEYS and key not in ["air","fire","kick","wind"]:
			q[2].y-=35
			q[3].y-=18
	elif key=="down":
		ground_age=0 if airborne else ground_age+ticks
		if ground_age==4 and not just_landed: puff(f.p,0,1.15)
		q=fall_pose(f,airborne)
	elif key=="rise":
		if age<=4: q=blend(base,pose("rise"),smoothstep(0,4,age))
		elif age<=7: q=blend(pose("rise"),pose("spring"),smoothstep(4,7,age))
		else: q=blend(pose("spring"),rest,smoothstep(7,12,age))
	elif key=="hurt":
		var hurt=pose(reaction(f.struck))
		if f.struck=="flurry" and f.received%2==0: hurt=pose("crumple")
		if f.struck in ["rush","chase"]: hurt=blend(hurt,pose("sent"),smoothstep(1,8,age))
		if airborne:
			hurt=blend(hurt,pose("tumble"),clampf(0.34-f.v.y*0.04,0.05,0.76))
		q=blend(hurt,pose("recoil"),smoothstep(4,17,age)*0.64)
		q[1].x-=6*sin(minf(age,9)*PI/9.0)
	elif key in ["dash","backdash"]:
		var dash=pose(key)
		q=blend(base,dash,smoothstep(0,3,age)) if age<4 else blend(dash,rest,smoothstep(8,14,age))
	elif key in ["jump","fall"]:
		q=blend(pose("airborne"),pose(key),clampf(absf(f.v.y)/9,0,1))
		if f.get("diving",false):
			q[0].x+=7
			q[1].x+=14
			q[2]+=Vector2(-8,-20)
			q[3]+=Vector2(8,3)
			q[4]+=Vector2(-6,-18)
		else:
			q[1].x+=f.get("drive",0.0)*face*0.7
		q=blend(base,q,smoothstep(0,4,age))
	else:
		if key in ["run","retreat"] or stepping:
			var back=dx<0
			var short_step=stepping or (absf(dx)/ticks<5.6 and key=="run")
			var stride=96.0 if short_step else (144.0 if back else 244.0)
			if changed or last_dir!=signf(dx):
				phase=0.50 if not back else 0.0
				last_dir=signf(dx)
			var prev=phase
			phase=fposmod(phase+absf(dx)/stride,1)
			q=travel(back,key in ["duck","guard_low"],short_step,f.side)
			if not short_step and not back and floori(prev*2)!=floori(phase*2):
				puff(f.p+Vector2(0.38*face,0),-face,0.42)
		elif key!="ready": q=pose(key)
		if landing>0 and age<10:
			q=blend(base,pose("land"),smoothstep(0,3,age)) if age<=3 else blend(pose("land"),q,smoothstep(3,10,age))
		else:
			q=blend(base,q,smoothstep(0,2 if key=="parry" else 5,age))
		if not stepping and key in ["ready","guard","parry","duck","guard_low"] and f.p.y<=sim.ground(f.p):
			for j in [2,3]:
				if q[j].y< -8: q[j].y=lerpf(q[j].y,-6,clampf(age/3.0,0,1))
	if brake>0:
		var weight=sin(PI*(1.0-brake/9.0))
		q[0]+=Vector2(6,12)*weight
		q[1]+=Vector2(10,8)*weight
		q[4].x-=16*weight
		q[5].y-=9*weight
		brake=maxf(0,brake-ticks)
	if blocked>0:
		if key in ["guard","guard_low","parry"]:
			var recoil=blocked/7.0
			for j in [1,4,5]: q[j]+=Vector2(-12,5)*recoil
			q[7]-=0.12*recoil
		blocked=maxf(0,blocked-ticks)
	if pivot>0:
		if key in ["ready","run","retreat","guard","guard_low","duck","jump","fall"]:
			var u=1.0-pivot/8.0
			q=blend(pivot_pose,q,smoothstep(0,1,u))
			var bend=sin(PI*u)
			q[0].y+=10*bend
			q[1].y+=8*bend
			q[5].y-=22*bend
			q[4].y+=17*bend
			q[6]+=0.74*bend
			q[3].y-=15*bend
			pivot=maxf(0,pivot-ticks)
		else: pivot=0
	if not last.is_empty() and key in ["rush","chase","flurry","meteor","dash","backdash","jet","slip","ride","kick","fire","heavy","cross","sweep","air","quarry","jab","run"]:
		trail.push_front([last.duplicate(),past_pos,time,face])
	while not trail.is_empty() and (trail.size()>5 or time-trail.back()[2]>0.081): trail.pop_back()
	last=q

