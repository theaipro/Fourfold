extends Node2D
const Discs=preload("res://discs.gd")
const Motion=preload("res://motion.gd")
var players=[]
const Rig=preload("res://rig.gd")
var hit_push=0.0
var rush=preload("res://rush_fx.gd").new(self)
const FX={"fire":Color("ec4422"),"water":Color("108ac8"),"air":Color("138b81"),"earth":Color("9c5426")}
var sim
var clock=0.0
var shake=0.0
var strength=1.0
var focus_x=0.0
var lift=0.0
var zoom=104.0
var effects=[]
var rig=Rig.new(self)
var menu=true
var boxes=false
var me=0
var offset=Vector2.ZERO
var locked=true
var sheet=-1
var book
var backdrop
var extent=Vector2(1280,720)
var pad_clearance=0.0

func build(model):
	sim=model
	book=preload("res://book.gd").new(self)
	backdrop=Sprite2D.new()
	backdrop.texture=preload("res://ash_lake.png")
	backdrop.scale=Vector2(1342.0/1672.0,758.0/940.0)
	backdrop.centered=false
	add_child(backdrop)
	backdrop.show_behind_parent=true

func screen(p):
	return Vector2(640+(p.x-focus_x)*zoom,550-pad_clearance+lift-p.y*zoom)+offset

func show_event(e):
	if e[1] in ["lift","land","drop","steam"]:
		effects.append([e,0.0,0.27 if e[1]=="steam" else 0.16])
		return
	if e[1] in ["jab","cross","kick","low","sweep","heavy","throw","feint"]: return
	if e[1] in ["rush","blink","flurry","launch","meteor","crater"]:
		if e[1]=="crater" or e[1]=="meteor":
			shake=9 if e[1]=="crater" else 6.5
			if strength>0: hit_push=20.0
		elif e[1]=="launch": shake=4.5
		effects.append([e,0.0,0.34 if e[1]=="crater" else (0.225 if e[1] in ["rush","blink"] else 0.165)])
		return
	if e[1] in ["impact","shatter","parry"]:
		shake=6.5 if e[4]>=60 else 3.7
		if e[4]>=55 and strength>0: hit_push=18.0
	effects.append([e,0.0,0.18 if e[1] in ["impact","jab","cross","kick","low"] else 0.36])

func sample_poses():
	while players.size()<sim.fighters.size(): players.append(Motion.new())
	for f in sim.fighters: players[f.id].update(f,sim,1.0/60)

func sync(delta,id,lock,home,debug):
	clock+=delta
	sample_poses()
	menu=home
	boxes=debug
	me=id
	locked=lock
	var lo=INF
	var hi=-INF
	var high=0.0
	var floor_y=INF
	var flying=false
	for f in sim.fighters:
		if f.hp<=0: continue
		lo=minf(lo,f.p.x)
		hi=maxf(hi,f.p.x)
		floor_y=minf(floor_y,f.p.y)
		high=maxf(high,f.p.y+clampf(f.v.y*0.05,0,0.55))
		if f.move in sim.FLASH: flying=true
	if hi<lo: lo=-2; hi=2
	var close=1.0-smoothstep(2.3,7.2,hi-lo)
	var track=clampf(minf(high*0.70,floor_y+0.35)-0.33,0,1.75)
	lift=lerpf(lift,track*96,1-exp(-delta*(14 if track*96>lift else 21)))
	lift=minf(lift,floor_y*zoom+38.0)
	var ceiling=(411.0-pad_clearance+lift)/(high+2.1)
	var goal=minf(132.0+close*21.0+hit_push,minf(1068.0/(hi-lo+2.6),ceiling))
	if sim.training: goal=minf(goal,140.0)
	zoom=lerpf(zoom,goal,1-exp(-delta*(16 if goal<zoom else 8)))
	zoom=minf(zoom,ceiling+11)
	hit_push=move_toward(hit_push,0,delta*62)
	focus_x=lerpf(focus_x,(lo+hi)*0.5,1-exp(-delta*(19 if flying else 13)))
	var margin=555.0/zoom-0.7
	if hi-lo<=margin*2: focus_x=clampf(focus_x,hi-margin,lo+margin)
	for e in effects.duplicate():
		e[1]+=delta
		if e[1]>=e[2]: effects.erase(e)
	shake=move_toward(shake,0,delta*34)
	offset=Vector2(sin(clock*177),cos(clock*136))*shake*strength
	var push=clampf(lift/155.0,0,1)
	var cover=maxf(extent.x/1280.0,extent.y/720.0)
	var shift=0.0 if menu else pad_clearance*0.68
	cover=maxf(cover,(extent.y+2*shift+8)/758.0)
	backdrop.scale=Vector2(1342.0/1672.0,758.0/940.0)*(1.0+0.11*push)*cover
	backdrop.position=Vector2(640,360)-backdrop.texture.get_size()*backdrop.scale*0.5+Vector2(-focus_x*1.6,58*push-shift)+offset*0.28
	queue_redraw()

func shard(p,r,col):
	var v=[Vector2(-0.8,-0.48),Vector2(-0.15,-1),Vector2(0.73,-0.63),Vector2(1,0.21),Vector2(0.23,0.9),Vector2(-0.76,0.7)]
	for i in range(v.size()): v[i]=p+v[i]*r
	draw_colored_polygon(v,col)
	draw_colored_polygon([v[0],v[1],v[2],p],col.lightened(0.36))
	draw_colored_polygon([p,v[2],v[3],v[4]],col.darkened(0.34))

func ribbon(points,w,c):
	# Smooth variable-width strips. Each edge is a continuous antialiased contour.
	var left=PackedVector2Array()
	var right=PackedVector2Array()
	for i in range(points.size()):
		var u=i/float(points.size()-1)
		var tangent=points[mini(i+1,points.size()-1)]-points[maxi(0,i-1)]
		var n=tangent.normalized().orthogonal()
		var wide=w*0.52*pow(maxf(0.01,sin(u*PI)),0.75)
		left.append(points[i]+n*wide)
		right.append(points[i]-n*wide)
		if i>0 and points[i].distance_squared_to(points[i-1])>0.2:
			draw_primitive([left[i-1],left[i],right[i],right[i-1]],[c,c,c,c],[])
	draw_polyline(left,Color(c,c.a*0.68),1,true)
	draw_polyline(right,Color(c,c.a*0.68),1,true)

func flash(p,r,tint,fade):
	for k in range(8,0,-1):
		Discs.paint(self,p,r*k/8.0,Color(tint,(0.125-0.013*k)*fade))

func art(tag,p,dir,t,s=1.0,span=0.0):
	var el=sim.DATA.get(tag,[""]).back()
	if tag in FX: el=tag
	var alpha=clampf((1.0-t)*3.0,0,1)
	var c=Color(FX.get(el,Color("fff5cb")),alpha)
	var white=Color("fff6d8",alpha)
	var size=0.5+0.5*sin(t*PI)
	draw_set_transform(p,0,Vector2(dir*s,s))
	if tag=="vent":
		for j in range(20):
			var v=Vector2.from_angle(TAU*j/20)
			draw_colored_polygon([v*28,v.orthogonal()*10+v*57,v*(85+24*sin(j*6.13+t*12)),v*54-v.orthogonal()*8],c if j%2 else Color("ff9226",alpha))
	elif tag=="jet":
		for j in range(6):
			var start=Vector2(-30,14+j*9)
			draw_colored_polygon([start,start+Vector2(-120+j*13,sin(j)*24),start+Vector2(8,14)],c if j%2 else Color("ffac1a",alpha))
	elif tag=="palm":
		Discs.paint(self,Vector2(66,-21),34*size,c)
		Discs.paint(self,Vector2(64,-22),20*size,Color("ffcf58",alpha))
		draw_arc(Vector2(69,-21),57,-1.4,1.2,28,c,7,true)
	elif tag=="ice" or tag=="shear":
		for j in range(3):
			var x=70+j*7
			var y=-23+12*j
			draw_colored_polygon([Vector2(-33,y),Vector2(x,y-8),Vector2(x+53,y),Vector2(x,y+5)],c if j!=1 else Color("65d5dc",alpha))
	elif tag=="turn" or tag=="ward":
		for i in range(4):
			var angle=t*6+1.57*i
			draw_arc(Vector2(-28,0),70+i*5,angle,angle+(2.9 if tag=="ward" else 1.34),36,c if i%2 else Color("67c9fa",alpha),6,true)
		if tag=="ward":
			draw_line(Vector2(68,-12),Vector2(68,18),c,9)
			draw_line(Vector2(53,3),Vector2(83,3),c,9)
	elif tag=="quarry" or tag=="boulder" or tag=="brace":
		if tag=="boulder": shard(Vector2(77,-16),51*size,Color("975634",alpha))
		elif tag=="quarry": shard(Vector2(61,-15),31*size,Color("865032",alpha))
		else:
			for a in [-1,1]:
				for j in range(3): shard(Vector2(-42+a*(52+j*7),j*31-8),18,c)
	elif tag in ["push","slip","wind"]:
		for j in range(4):
			var x=23*j
			if tag=="slip":
				draw_line(Vector2(-175,48-j*16),Vector2(-16+x,31-j*13),c,3,true)
			else:
				draw_arc(Vector2(x-47,0),81,-1.1+t*0.32,1.1+t*0.32,30,c if j%2 else white,4,true)
	elif el=="fire":
		for j in range(7):
			var pts=[]
			for i in range(19):
				var u=i/18.0
				var reach=span if span>0 else 157.0
				var y=sin(u*8+j+t*10)*(6+j*2)+cos(j*4.1)*(14+u*24)-u*u*38
				if tag=="fire": y+=65*u-33
				if tag=="blast": y+=(-22 if j%2 else 24)*u
				pts.append(Vector2(-22+u*reach*(1-j*0.069)*size,y))
			ribbon(pts,28-j*2,Color([Color("cc3023"),Color("fc571c"),Color("ff9f1c"),Color("ffef9c")][mini(j/2,3)],alpha))
	elif el=="water":
		for j in range(4):
			var pts=[]
			for i in range(41):
				var u=i/40.0
				var x=u*(span if span>0 else 187.0)
				var y=35*sin(u*6+t*4+j*0.14)-u*26+j*5
				if tag=="water" and span>0: y=-52*(1-u)+36*sin(u*TAU+t*4)*sin(PI*u)+j*4
				if tag=="undertow": y=48+sin(u*10+t*3)*12+j*7
				if tag=="ride": x-=119; y=64+cos(u*6+t*3)*10+j*5
				pts.append(Vector2(x,y))
			if j==0:
				ribbon(pts,56,Color("78eafa",alpha*0.23))
				for m in range(1,19):
					var u=fmod(m*0.137+t*0.66,1.0)
					var d=pts[int(39*u)]+Vector2(0,sin(m*11)*29*sin(u*PI))
					Discs.paint(self,d,1.2+absf(sin(m))*1.5,white if m%3 else c)
			ribbon(pts,20-j*3,c if j<2 else (Color("68d9fa",alpha) if j==2 else white))
		if tag in ["ward","turn"]: draw_arc(Vector2.ZERO,76,-2,3.1,48,c,6,true)
	elif el=="air":
		for j in range(5):
			var pts=[]
			for i in range(32):
				var u=i/31.0
				var a=u*PI*1.66+t*6+j*1.9
				pts.append(Vector2(32+cos(a)*(72+j*6),sin(a)*26+48-j*27-u*30))
			ribbon(pts,6 if j%2 else 4,white if j%2 else c)
	elif el=="earth" or tag=="shatter":
		for i in range(10):
			var u=(i+1)/10.0
			var q=Vector2(12+u*145,65-absf(sin(i*3.8))*122*size+80*t*t)
			shard(q,(7+11*absf(sin(i*3.3)))*size,Color("815039",alpha))
		if tag in ["earth","wall","ridge"]:
			for i in range(3):
				var x=40+i*30
				var h=(65+i*25)*size
				draw_colored_polygon([Vector2(x,90),Vector2(x+13,90-h),Vector2(x+32,79-h),Vector2(x+38,90)],Color("684435",alpha))
				draw_line(Vector2(x+13,90-h),Vector2(x+32,79-h),Color("ffc677",alpha),4)
	elif tag in ["impact","parry","block"]:
		var hot=tag=="impact"
		var color=Color("ff7728") if hot else Color("46dcff")
		var f=(1-t)*(1-t)
		flash(Vector2.ZERO,79,color,f)
		if hot:
			for i in range(12):
				var v=Vector2.from_angle(-1.53+i*0.279)
				var start=v*(18+t*(91+i*3))
				var end=start+v*f*(40+32*cos(i*3.7))
				draw_colored_polygon([start-v.orthogonal()*1.95,end,start+v.orthogonal()*1.95],Color("f0571d",alpha))
				draw_line(start,end,Color("ffef9c",alpha),1.5,true)
		for j in range(9 if hot else 4):
			var v=Vector2.from_angle(j*2.39996)
			var r=(22+absf(sin(j*17))*54)*size
			var n=v.orthogonal()
			draw_colored_polygon([v*5-n*4,v*r,v*7+n*5],Color("fffef0",alpha) if j%3 else Color(color,alpha))
		Discs.paint(self,Vector2.ZERO,maxf(0.2,10*f),Color("fffef0",alpha))
		for k in range(3):
			var a=k*TAU/3.0+t
			draw_arc(Vector2.ZERO,74*t+14,a,a+1.61,19,Color("fffdea",f),1+2*f,true)
		if tag=="parry": draw_arc(Vector2.ZERO,88*t+14,0,TAU,45,Color("52c5df",alpha),6,true)
	else:
		for j in range(3):
			draw_arc(Vector2(-6,14),44+j*8,-1.1+t,0.64+t,21,white,3-j*0.8,true)
	if el in FX:
		for j in range(12):
			var v=Vector2.from_angle(-2.6+fmod(j*5.33,4.3))
			var q=v*(45+t*88)+Vector2(50,0)
			draw_line(q,q+v*(3+j%5),white if j%2 else c,1.7,true)
	draw_set_transform(Vector2.ZERO)

func foot_dust(anim,s):
	for marker in anim.dust:
		var t=clampf((anim.time-marker[2])/0.24,0,1)
		var origin=screen(marker[0])
		var force=marker[3]*s
		var fade=1-t
		for i in range(8):
			var heading=marker[1] if marker[1]!=0 else (-1 if i%2==0 else 1)
			var d=(11+i*9)*heading
			var h=9+(i*17)%23
			var offset_x=d*(0.26+0.74*(1-fade*fade))
			var offset_y=-sin(PI*t)*h*0.63-2
			var tip=origin+Vector2(offset_x,offset_y)*force
			var tint=Color("ffe2ab",0.77*fade) if i%3 else Color("734336",0.76*fade)
			draw_line(tip,tip+Vector2(-d*0.41*fade,3*fade)*force,tint,maxf(0.8,force*3.0*fade),true)
		if marker[1]==0:
			draw_set_transform(origin,0,Vector2(force,force*0.11))
			draw_arc(Vector2.ZERO,30+90*t,0,TAU,35,Color("ffedbb",fade*0.76),3.5,true)
			draw_set_transform(Vector2.ZERO)

func sweep_curve(points):
	# Subdivide the trailing edge while keeping the contact point exact.
	for _k in range(2):
		var path=PackedVector2Array([points[0]])
		for i in range(1,points.size()):
			path.append(points[i-1].lerp(points[i],0.25))
			path.append(points[i-1].lerp(points[i],0.75))
		path.append(points[-1])
		points=path
	return points

func actor(f):
	var p=screen(f.p)
	var scale_factor=zoom/96.0
	var face=1 if f.dir.x>=0 else -1
	var q=screen(Vector2(f.p.x,sim.ground(f.p)))
	draw_set_transform(q,0,Vector2(scale_factor,0.08*scale_factor))
	for i in range(5): Discs.paint(self,Vector2.ZERO,75-i*10,Color("22213221"))
	draw_set_transform(Vector2.ZERO)
	var anim=players[f.id]
	var key=anim.key
	if anim.last.is_empty(): return
	var depth=maxf(0,f.p.y-sim.ground(f.p))
	if depth<1.55:
		rig.draw_pose(q+Vector2(0,depth*zoom*0.48),scale_factor,f.side,anim.last,key,anim.time,face,0.095*(1-depth/1.55),0,true)
	foot_dust(anim,scale_factor)
	if key in ["run","dash","backdash","jet","slip","ride"] and anim.trail.size()>=2:
		var col=Color("171a27") if f.side==0 else Color("f42b12")
		var drift=screen(anim.trail.back()[1])-p
		if drift.length()>18:
			var u=drift.normalized()
			var n=u.orthogonal()
			for j in range(7):
				var a=p+anim.last[1]*Vector2(face,1)*scale_factor+n*float(j*8-19)
				var dist=drift.length()*(0.53+0.24*cos(j*6+clock*13))
				draw_colored_polygon([a-n*1.6,a+u*dist,a+n*1.6],Color(col,0.12 if key=="run" else 0.36))
	if key in ["dash","backdash","jet","slip","ride"] or (key in ["rush","chase"] and f.frame<=5) or (key=="meteor" and f.frame<=10):
		for j in range(anim.trail.size()-1,0,-2):
			var past=anim.trail[j]
			rig.draw_pose(screen(past[1]),scale_factor,f.side,past[0],key,past[2],past[3],0.120-0.016*j)
	elif key in ["kick","heavy","sweep","fire","cross","jab","air","quarry","rush","chase","meteor","flurry"] and f.move!="" and f.frame<=sim.DATA[f.move][1]+2:
		var idx=3 if key in ["kick","fire","sweep","chase","meteor"] else (4 if key=="cross" or (key=="flurry" and f.frame>=7) else 5)
		var locus=PackedVector2Array()
		for j in range(anim.trail.size()-1,-1,-1):
			var past=anim.trail[j]
			var joint=past[0][idx]
			if past[0].size()>8: joint=past[0][0]+(joint-past[0][0]).rotated(past[0][8])
			locus.append(screen(past[1])+joint*Vector2(past[3],1)*scale_factor)
		locus.append(p+anim.last[idx]*Vector2(face,1)*scale_factor)
		if locus.size()>2 and locus[0].distance_to(locus[-1])>18:
			locus=sweep_curve(locus)
			ribbon(locus,(22 if key=="meteor" else 14)*scale_factor,Color("202739a8") if f.side==0 else Color("fb2719af"))
			ribbon(locus,3*scale_factor,Color("fff7d5ef"))
	rig.draw_pose(p,scale_factor,f.side,anim.last,key,anim.time,face,1.0,anim.flow)
	# Show the limb gathering energy before the actual hitbox becomes active.
	if f.move in sim.DATA and f.frame>0 and f.frame<sim.DATA[f.move][0]:
		var element=sim.DATA[f.move][12]
		if element!="" or f.move in ["heavy","rush","throw"]:
			var color=FX.get(element,Color("fa8829"))
			var u=float(f.frame)/sim.DATA[f.move][0]
			var tip=anim.last[3 if f.move in ["jet","fire"] else 5]
			var source=p+tip*Vector2(face,1)*scale_factor
			Discs.paint(self,source,scale_factor*(16.0-4*u),Color(color,0.15+0.30*u))
			draw_arc(source,(24-12*u)*scale_factor,-PI*0.5,TAU*u-PI*0.5,14,Color(color,0.95),2.5,true)
	if f.diving and f.jump_age>0 and f.move=="":
		for i in [-1,1]:
			var tail=p+Vector2(i*32,-96)*scale_factor
			draw_line(tail,tail+Vector2(-i*9,-72)*scale_factor,Color("427d978c"),2.3,true)
	if f.ward>0 or f.reflect>0 or f.armor>0:
		draw_arc(p-Vector2(0,zoom),zoom*1.02,0,TAU,64,Color("b15f25") if f.armor>0 else Color("219dd8"),4,true)
	if f.burn>0:
		for j in range(7):
			var u=fmod(clock*2+j*0.25,1)
			var point=p-Vector2(cos(j*7.2)*30,zoom*u*1.6)
			draw_line(point,point+Vector2(3,-9),Color("ff6726"),3,true)
	if boxes:
		var hh=1.28 if f.low else 1.86
		draw_rect(Rect2(p.x-zoom*0.35,p.y-zoom*hh,zoom*0.7,hh*zoom),Color(0,0.71,0.5,0.23))
		if sim.DATA.has(key):
			var d=sim.DATA[key]
			if f.frame>=d[0] and f.frame<=d[1] and (key!="flurry" or f.frame in [4,9]):
				var r=(d[4]+0.45)*zoom
				draw_rect(Rect2(p.x-(r if face<0 else 0),p.y-zoom*(0.65 if key in sim.LOW else 1.8),r,zoom*(0.62 if key in sim.LOW else 1.42)),Color(1,0.1,0.1,0.36))

func shockwave(p,t):
	var s=zoom/96.0
	var force=(1-pow(1-t,3))*s
	var fade=1-t
	for j in range(3):
		draw_set_transform(p,0,Vector2(1,0.11))
		draw_arc(Vector2.ZERO,force*(238-38*j),0,TAU,56,Color("fffbed",0.84*fade),1+4*fade,true)
	draw_set_transform(Vector2.ZERO)
	for side in [-1,1]:
		for j in range(13):
			var d=34+fmod(63.8*j,202)
			var h=20+fmod(39.5*j,84)
			var point=p+Vector2(side*d*force,-sin(PI*t)*h*s)
			var edge=Vector2(side*0.45,-0.89).rotated(sin(6*t+j))*s*fade
			var c=Color("333442",fade) if j%2 else Color("fff9ed",fade)
			draw_line(point,point+edge*(6+j),c,1.3+j*0.24,true)
			if j%3==0:
				var base=p+Vector2(side*d*force,0)
				var white=Color("fffcf6",fade*0.72)
				draw_primitive([p,base,base+Vector2(33*side,-h)*s*fade],[white,white,Color("ffffff00")],[])

func _draw():
	if sheet>=0:
		book.paint(sheet)
		return
	for i in range(47):
		var depth=0.4+fmod(i*0.382,1.0)
		var p=Vector2(fposmod(i*173-clock*depth*44-focus_x*depth*12,1340)-26,111+fposmod(i*63+clock*depth*24+7*cos(clock*2.0+i),497))
		draw_line(p,p+Vector2(depth*2.8,-1.7),Color("ffffff95") if i%4 else Color("64565763"),1.6*depth,true)
	if menu:
		for side in [0,1]:
			var home=Motion.stance(side,clock+side*1.3)
			var spot=Vector2(681+side*391,569)
			rig.draw_pose(spot,1.96,side,home,"ready",clock,1-side*2,0.115,0,true)
			rig.draw_pose(spot,1.96,side,home,"ready",clock,1-side*2)
		return
	for z in sim.ZONES:
		var p=screen(sim.ZONES[z])
		var c=FX[z]
		for j in range(4):
			var w=zoom*(1.74+j*0.14)
			draw_line(p+Vector2(-w,5+j*2),p+Vector2(w,5+j*2),Color(c,0.25-j*0.052),1.5,true)
		for j in range(9):
			var u=fmod(clock*0.7+j*0.32,1)
			var a=p+Vector2(zoom*0.47*(j-4),-u*31)
			draw_line(a,a+Vector2(2,-4),Color(c,0.68*(1-u)),2,true)
	for edge in [-1,1]:
		var lip=screen(Vector2(11.5*edge,0))
		var outer=screen(Vector2(13*edge,0.65))
		var end=outer+Vector2(zoom*edge*9,0)
		draw_colored_polygon([lip,outer,end,end+Vector2(0,zoom),lip+Vector2(0,zoom)],Color("313642"))
		draw_polyline([lip,outer,end],Color("c69c68"),4)
	for rock in sim.rocks:
		if rock.hp<=0: continue
		var p=screen(rock.p)
		if p.x< -120 or p.x>1400: continue
		draw_set_transform(p,0,Vector2.ONE*zoom/100)
		# Three fractured basalt fins share the same collision footprint.
		for i in range(3):
			var x=i*39-59
			var h=(137+52*sin(i*2.7+0.7))*(0.5+rock.hp/6.0)
			var steel=Color("626471") if i!=1 else Color("797984")
			draw_colored_polygon([Vector2(x,0),Vector2(x+3,12-h),Vector2(x+25,-h),Vector2(x+41,4-h),Vector2(x+44,0)],steel)
			draw_colored_polygon([Vector2(x+23,0),Vector2(x+25,-h),Vector2(x+41,4-h),Vector2(x+44,0)],Color("464858"))
			draw_colored_polygon([Vector2(x+3,12-h),Vector2(x+25,-h),Vector2(x+41,4-h),Vector2(x+23,18-h)],Color("c2babc"))
			if rock.hp<3:
				draw_polyline([Vector2(x+3,-h*0.41),Vector2(x+26,-h*0.54),Vector2(x+23,-h*0.46),Vector2(x+42,-h*0.51)],Color("282838"),2,true)
		draw_set_transform(Vector2.ZERO)
	for e in effects:
		var v=e[0]
		if v[1] in ["rush","blink"]:
			var u=e[1]/e[2]
			var tip=v[2].lerp(v[6],smoothstep(0.05,0.34,u))
			rush.speed(screen(v[2]),screen(tip),v[5],u,zoom/96.0)
		if v[1]=="crater": shockwave(screen(v[2]),e[1]/e[2])
	for f in sim.fighters:
		if f.id!=me: actor(f)
	actor(sim.fighters[me])
	for s in sim.shots:
		var p=screen(s.p)
		if s.a=="boulder": shard(p,zoom*0.64,Color("8c5236"))
		else:
			art(s.a,p,-signf(s.v.x),fmod(clock*2,0.6),zoom/195)
			Discs.paint(self,p,zoom*0.25,FX[sim.DATA[s.a][12]])
	for e in effects:
		var ev=e[0]
		var tag=ev[1]
		var span=0.0
		var dir=1 if ev[3].x>=0 else -1
		var origin=screen(ev[2])
		if tag in ["rush","blink","crater"]: continue
		if tag in ["lift","drop","land","steam"]:
			var u=e[1]/e[2]
			var steam=tag=="steam"
			var wash=Color("e9ffff") if steam else Color("2b627c")
			for i in range(6 if steam else 3):
				for side in [-1,1]:
					var marker=origin+Vector2(side*(i+2)*(u*10+5),-u*(18+i*8))*zoom/100
					if steam:
						Discs.paint(self,marker,(9+u*13)*zoom/100,Color(wash,0.80*(1-u)))
					else:
						draw_line(marker,marker+Vector2(side*(12+i*4),-3),Color(wash,(1-u)*0.67),2.1,true)
			continue
		if tag in ["flurry","launch","meteor"]:
			var factor=0.74 if tag=="flurry" else (1.35 if tag=="meteor" else 1.0)
			rush.burst(origin,Vector2(ev[3].x,-ev[3].y),ev[5],e[1]/e[2],factor*zoom/96)
			continue
		if tag in ["water","undertow","breath"]:
			span=sim.DATA[tag][4]*96
			if tag=="water":
				origin.x+=dir*zoom*0.23
				if ev.size()>5: span=clampf(ev[5]*96-22,50,span)
		if tag in sim.SHOTS: continue
		if tag=="fire": origin+=Vector2(dir*0.78,-0.1)*zoom
		if tag in ["jab","cross","kick","heavy"]: origin+=Vector2(dir*0.92,-0.35)*zoom
		art(tag,origin,dir,e[1]/e[2],zoom/96,span)

