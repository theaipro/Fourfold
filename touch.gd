extends RefCounted
const Discs=preload("res://discs.gd")
# The pad owns pointer IDs, not combat or physics. It produces the same
# actions and axes as a mouse, keyboard or controller.
const ARTS=["fire","water","air","earth"]
const INK=Color("111827")
const CHALK=Color("fffcf3")
const GLASS=Color("101828bb")
const SKY=Color("81f7e0")
const AMBER=Color("ffcd69")
var game
var h
var safe=Rect2(0,0,1280,720)
var offset=Vector2.ZERO
var extent=Vector2(1280,720)
var pads={}
var held={}
var pulse={}
var stick=Vector2.ZERO
var stick_base=Vector2.ZERO
var stick_home=Vector2.ZERO
var direction=0
var lab_open=false
var previous=""
var assist=""
var timer=0.0
var alt_charging=false
var guard_tap=false
var origin=Vector2.ZERO
var scale_factor=1.0

func _init(root):
	game=root
	h=game.hud

func layout(size,usable):
	if extent!=size or safe!=usable:
		release_all()
	extent=size
	offset=(size-Vector2(1280,720))*0.5
	safe=usable
	origin=safe.position
	scale_factor=minf(1.0,minf(safe.size.x/1170.0,safe.size.y/664.0))
	var k=scale_factor
	var left=Vector2(safe.position.x,safe.end.y)
	var right=safe.end
	stick_home=left+Vector2(155,-151)*k
	if not pressed("stick"): stick_base=stick_home
	pads={
		"guard":[left+Vector2(332,-91)*k,55*k,"GUARD"],
		"escape":[left+Vector2(323,-209)*k,45*k,"BREAK"],
		"light":[right-Vector2(98,105)*k,68*k,"LIGHT"],
		"heavy":[right-Vector2(94,239)*k,54*k,"HEAVY"],
		"dash":[right-Vector2(236,91)*k,53*k,"DASH"],
		"jump":[right-Vector2(226,208)*k,50*k,"JUMP"],
		"pause":[Vector2(safe.end.x-53*k,safe.position.y+55*k),38*k,"II"],
		"cycle":[Vector2(safe.position.x+54*k,safe.position.y+55*k),38*k,"AIM"]
	}
	for i in range(4):
		var p=right-Vector2(352+110*(i%2),80+112*int(i/2))*k
		pads[ARTS[i]]=[p,47*k,ARTS[i].to_upper()]

func pressed(key):
	for item in held.values():
		if item.key==key: return true
	return false

func release_all():
	held.clear()
	pulse.clear()
	stick=Vector2.ZERO
	direction=0
	stick_base=stick_home
	alt_charging=false
	guard_tap=false
	assist=""
	timer=0
	game.pending=""
	game.charging=""
	game.charged=false
	game.held=0

func tick(dt):
	for k in pulse.keys():
		pulse[k]-=dt
		if pulse[k]<=0: pulse.erase(k)
	timer=maxf(0,timer-dt)
	if game.screen!=previous:
		if previous=="play" and game.screen!="play": release_all()
		previous=game.screen
	if not game.sim.training: lab_open=false

func axis(p):
	var v=((p-stick_base)/(77.0*scale_factor)).limit_length(1)
	var x=clampf((absf(v.x)-0.13)/0.70,0.0,1.0)
	stick=Vector2(signf(v.x)*x,v.y)
	direction=0 if absf(v.y)<0.58 else int(signf(v.y))

func nearest(p):
	var best=""
	var ratio=1.15
	for key in pads:
		var d=p.distance_to(pads[key][0])/pads[key][1]
		if d<ratio:
			best=key
			ratio=d
	return best

func vibrate(ms):
	if game.controls.rumble and OS.has_feature("android"):
		Input.vibrate_handheld(ms)

func art_name(key,high,stance):
	var index=ARTS.find(key)+(4 if high else 0)+(8 if stance>0 else (16 if stance<0 else 0))
	return game.sim.SKILLS[index]

func action(key,stance):
	if key=="pause":
		release_all()
		game.back()
		return
	if key=="cycle":
		if game.sim.size==1: key="lock"
	if key in ARTS: return
	if key in ["light","heavy"] and stance!=0:
		key=(("low" if stance>0 else "feint") if key=="light" else ("sweep" if stance>0 else "throw"))
	if key=="guard":
		guard_tap=true
		return
	game.use_action(key)

func menu_press(p):
	var local=p-offset
	if game.screen=="guide":
		if p.x>safe.end.x-103 and p.y<safe.position.y+90: game.back()
		else: game.page_number=posmod(game.page_number+(-1 if local.x<470 else 1),17)
		return
	if game.screen=="online" and h.online.touch_field(p): return
	for i in range(h.buttons.size()):
		if h.buttons[i][0].has_point(local):
			h.focus=i
			h.choose(h.buttons[i][1])
			return

func handle(e):
	var id=e.index
	var p=e.position
	var start=e is InputEventScreenTouch and e.pressed
	if start:
		if game.screen!="play" or game.sim.winner>=0:
			menu_press(p)
			return
		if game.demo:
			if p.x>safe.end.x-145 and p.y<safe.position.y+100: game.back()
			else:
				game.demo=false
				game.feedback()
			return
		if game.sim.training:
			for entry in lab_targets():
				if entry[0].has_point(p):
					if entry[1]=="panel": lab_open=not lab_open
					else: game.lab(entry[1])
					return
		var key=nearest(p)
		if key=="" and p.x<safe.position.x+safe.size.x*0.37 and p.y>safe.position.y+safe.size.y*0.37 and not pressed("stick"):
			key="stick"
		if key=="" or pressed(key): return
		if key in ARTS and held.values().any(func(f): return f.key in ARTS): return
		if key=="stick":
			if p.distance_to(stick_home)>142*scale_factor:
				stick_base=p.clamp(origin+Vector2(84,156)*scale_factor,safe.end-Vector2(86,88)*scale_factor)
			axis(p)
		else:
			pulse[key]=0.14
			vibrate(10 if key!="heavy" else 16)
		held[id]={"key":key,"start":p,"alt":false,"dir":direction}
		if key in ARTS: preview(held[id])
		elif key!="stick": action(key,direction)
		return
	if not held.has(id): return
	var finger=held[id]
	var k=finger.key
	if e is InputEventScreenDrag:
		if k=="stick":
			axis(p)
		elif k in ARTS and not finger.alt and p.y<finger.start.y-32*scale_factor:
			finger.alt=true
			var move=art_name(k,true,finger.dir)
			if move in ["blast","boulder"]:
				game.use_action(move)
				alt_charging=true
			preview(finger)
			vibrate(17)
		elif k=="dash" and nearest(p)=="light" and not pressed("light"):
			finger.key="light"
			finger.dir=0
			pulse.light=0.14
			if game.pending!="dash": game.use_action("light")
		return
	if e.canceled:
		release_all()
		return
	held.erase(id)
	if k=="stick":
		stick=Vector2.ZERO
		direction=0
		stick_base=stick_home
	elif k in ARTS:
		var move=art_name(k,finger.alt,finger.dir)
		if finger.alt and move in ["blast","boulder"]:
			alt_charging=false
		else: game.use_action(move)
		pulse[k]=0.18
		timer=0.55

func preview(finger):
	var k=art_name(finger.key,finger.alt,finger.dir)
	assist=game.sim.TITLES[game.sim.SKILLS.find(k)].to_upper()
	if not finger.alt: assist+="    ↑ ALT"
	timer=1.5

func lab_targets():
	var x=safe.position.x+18
	var y=safe.position.y+112
	var entries=[[Rect2(x,y,118,56),"panel","LAB   −" if lab_open else "LAB   +"]]
	if not lab_open: entries.append([Rect2(x+126,y,122,56),"coach","END" if game.practice.lesson>=0 else "DRILLS"])
	if lab_open:
		var actions=["reset","dummy","boxes","infinite","record","play","speed","freeze","step"]
		var names=["RESET","CPU","BOX","CHI","REC","LOOP","SPEED","HOLD","STEP"]
		for i in range(actions.size()): entries.append([Rect2(x+104*(i%3),y+62+int(i/3)*62,99,57),actions[i],names[i]])
	return entries

func title(s,p,n,c):
	var font=h.bold
	var w=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,n).x
	h.draw_string(font,p+Vector2(-w*0.5,n*0.34),s,HORIZONTAL_ALIGNMENT_LEFT,-1,n,c)

func circle(p,r,c):
	Discs.paint(h,p,r,c)

func ring(p,r,c,width=2.0):
	h.draw_arc(p,r,0,TAU,54,c,width,true)

func draw_pad(key):
	var item=pads[key]
	var p=item[0]-offset
	var r=item[1]
	var k=scale_factor
	var on=pressed(key) or pulse.has(key)
	var is_art=key in ARTS
	var color=h.TINT[ARTS.find(key)] if is_art else (AMBER if key in ["heavy","escape"] else SKY)
	var active=key=="light" or on
	var shade=Color("111825ba") if not active else Color("111825e6")
	if on: circle(p,r+7*k,Color(color,0.3))
	circle(p,r,shade)
	ring(p,r-1.5,color if active or is_art else Color("ffffff91"),(4.0 if on else 2.1)*k)
	if is_art:
		h.icon(ARTS.find(key),p-Vector2(0,9*k),19*k,color)
		title(item[2],p+Vector2(0,21*k),int(15*k),CHALK)
	elif key=="pause":
		for j in [-1,1]: h.draw_line(p+Vector2(j*7,-12)*k,p+Vector2(j*7,12)*k,CHALK,7*k,true)
	elif key=="cycle":
		ring(p,12*k,CHALK)
		circle(p,4.0*k,SKY if game.locked else AMBER)
		for j in range(4):
			var v=Vector2.from_angle(j*PI/2)*k
			h.draw_line(p+v*9,p+v*19,CHALK,2.0,true)
	else:
		var s=item[2]
		if key=="light" and direction!=0: s="LOW" if direction==1 else "FEINT"
		if key=="heavy" and direction!=0: s="SWEEP" if direction==1 else "THROW"
		if key=="escape":
			var f=game.sim.fighters[game.me]
			if f.reversal>0:
				s="FREE"
				ring(p,r+3,SKY,4)
			elif f.escape>0: s="%.1fs"%(f.escape/60.0)
		title(s,p,int((22 if key=="light" else 17)*k),color if on or key=="light" else CHALK)
		if key=="light": title("HOLD",p+Vector2(0,27*k),int(13*k),CHALK)

func draw():
	var s=game.sim
	var f=s.fighters[game.me]
	var rival=s.fighters[game.target]
	var left=safe.position-offset
	var right=safe.end-offset
	var mid=(left.x+right.x)*0.5
	var k=scale_factor
	var w=minf(480,(safe.size.x-330)*0.5)
	var top=left.y+25
	for j in [0,1]:
		var unit=f if j==0 else rival
		var x=mid-62-w if j==0 else mid+62
		var col=SKY if unit.side==0 else Color("ff6048")
		h.rect(x,top,w,60,Color("0c1521cd"))
		var hp=w*unit.hp/1000.0
		h.rect(x+j*(w-hp),top+34,hp,12,col)
		h.rect(x+j*(w-0.59*w*unit.chi/100.0),top+50,0.59*w*unit.chi/100.0,5,AMBER)
		var gw=0.39*w*unit.guard/100.0
		h.rect(x+(1-j)*(w-gw),top+50,gw,5,CHALK)
		var name=("INK" if unit.side==0 else "EMBER")+"  /  "+str(unit.id+1)
		if game.net.live: name=game.net.labels.get(unit.id,"CPU").to_upper()+"   /   "+str(game.net.wins[unit.side])
		h.txt(name,x+12,top+24,18,CHALK,true)
		var line=h.cue(unit,j)
		if line!="":
			var edge=x+w*0.5
			h.rect(edge-114,top+61,228,28,GLASS)
			title(line,Vector2(edge,top+75),16,SKY if unit.reversal>0 or unit.weave>0 else AMBER)
		h.txt(str(unit.hp),x+w-63,top+24,18,CHALK,true)
	title("∞" if s.training else str(ceili(s.time_left/60.0)),Vector2(mid,top+27),42,INK)
	if game.locked and s.size>1:
		var point=game.world.screen(rival.p+Vector2.DOWN*2.08)
		h.draw_colored_polygon([point+Vector2(-10,-13),point+Vector2(10,-13),point],AMBER)
	if f.combo>1 and rival.chain>0:
		title("%d HIT"%f.combo,Vector2(mid,top+84),27,INK)
	var base=stick_base-offset
	circle(base,108*k,Color("1118285d"))
	ring(base,106*k,Color("ffffff9a"),2.0)
	for j in range(4):
		var v=Vector2.from_angle(j*PI/2)
		for sign_y in [-1,1]:
			h.draw_line(base+v*94*k,base+v*79*k+v.orthogonal()*sign_y*13*k,CHALK,3.3,true)
	var tip=base+stick.limit_length(1)*70*k
	circle(tip,44*k,GLASS)
	ring(tip,43*k,SKY if pressed("stick") else CHALK,3.0)
	for key in pads: draw_pad(key)
	var info=""
	if timer>0: info=assist
	elif game.charging!="": info=game.charging.to_upper()
	elif f.counter>0: info="LIGHT   /   COUNTER"
	elif f.move in s.FLASH: info=f.move.to_upper()
	elif f.zone!="": info=f.zone.to_upper()+"   −10 CHI"
	if info!="":
		var center=minf(mid,right.x-656*k)
		h.rect(center-137*k,right.y-62,274*k,40,GLASS)
		title(info,Vector2(center,right.y-42),int(16*k),CHALK)
		if game.charging!="": h.rect(center-137*k,right.y-26,274*k*game.held/42.0,4,AMBER)
	if s.training:
		if game.practice.lesson>=0 and not lab_open:
			game.practice.draw(h,mid-236,top+105,472)
		for b in lab_targets():
			var pos=b[0].position-offset
			h.rect(pos.x,pos.y,b[0].size.x,b[0].size.y,GLASS)
			title(b[2],pos+b[0].size*0.5,17,AMBER if b[1]=="panel" else CHALK)
		if lab_open:
			var data=s.DATA.get(f.move,[])
			var phase=f.state.to_upper()
			if f.freeze>0: phase="HITSTOP"
			elif not data.is_empty(): phase="START" if f.frame<data[0] else ("ACTIVE" if f.frame<=data[1] else "RECOVER")
			var label=game.names[game.dummy].to_upper()+"   "+phase+"   F"+str(f.frame)
			h.rect(left.x+145,left.y+112,300,56,GLASS)
			title(label,left+Vector2(295,130),16,SKY)
			title(("HOLD" if game.held_frame else "1/"+str(game.slow)+"×")+"    /    "+str(f.last_damage)+" DMG",left+Vector2(295,152),14,CHALK)

