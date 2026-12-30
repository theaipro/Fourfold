extends SceneTree
const Sim=preload("res://sim.gd")
const Motion=preload("res://motion.gd")
const Rig=preload("res://rig.gd")
var errors=0
var checks=0
var polygons=0
var state=""
var rig
func verify(ok,label):
	checks+=1
	if not ok:
		errors+=1
		if errors<10: push_error(state+" :: "+label)
func draw_set_transform(_p,_rot=0,_sz=Vector2.ONE): pass
func draw_texture_rect_region(tex,rect,src,_c):
	verify(rect.position.is_finite() and rect.size.x>0 and rect.size.x==rect.size.y and Rect2(Vector2.ZERO,tex.get_size()).encloses(src),"bad disc")
func draw_line(a,b,_c,w,_aa):
	verify(a.is_finite() and b.is_finite() and w>0,"bad stroke")
func draw_polyline(_v,_c,_w,_aa): pass
func draw_colored_polygon(points,_col):
	polygons+=1
	verify(Geometry2D.triangulate_polygon(points).size()>0,"invalid contour "+str(points))
func transitions():
	var s=Sim.new()
	s.reset()
	var m=Motion.new()
	var f=s.fighters[0]
	state="cross-up"
	m.update(f,s,1.0/60)
	var left=m.last[2]
	var right=m.last[3]
	s.step({0:{"m":Vector2.LEFT,"lock":false}})
	m.update(f,s,1.0/60)
	verify(m.face==-1 and m.pivot>0,"lost facing pivot")
	verify(absf(m.last[2].x+right.x)<6 and absf(m.last[3].x+left.x)<6,"ankles jumped")
	state="moving guard"
	var lift_seen=false
	for i in range(42):
		s.step({0:{"g":true,"m":Vector2.RIGHT}})
		m.update(f,s,1.0/60)
		if i>8 and minf(m.last[2].y,m.last[3].y)<-8: lift_seen=true
	verify(m.stage=="guardstep","guard failed to walk")
	verify(lift_seen,"guard both feet stuck")
	for strike in ["heavy","throw","water","jab","sweep","low","air","fire"]:
		state=strike+" reaction"
		s.reset()
		m=Motion.new()
		f=s.fighters[1]
		m.update(f,s,1.0/60)
		s.strike(s.fighters[0],f,strike,Vector2.RIGHT,0,[])
		var lifted=false
		var fell=false
		for n in range(68):
			s.step({})
			m.update(f,s,1.0/60)
			if f.p.y>0: lifted=true
			if m.key=="down" and m.last[1].y>-37: fell=true
			rig.draw_pose(f.p,1,f.side,m.last,m.key,m.time,m.face,1,m.flow)
		verify(f.struck==strike,"wrong impact type")
		if strike=="throw": verify(lifted and fell,"no throw arc")
		if strike in ["sweep","fire"]: verify(fell,"no grounded fall")
		verify(f.state=="Idle","did not recover")

func _initialize():
	rig=Rig.new(self)
	transitions()
	var sim=Sim.new()
	for key in Sim.DATA:
		var data=Sim.DATA[key]
		for side in [0,1]:
			var root=Motion.stance(side,0.35)
			for n in range(1,data[2]+1):
				state=key+" f"+str(n)+" team "+str(side)
				var q=Motion.attack(key,n,data,root,root)
				if n==data[0]: verify(q==Motion.pose(Motion.PATHS[key][1]),"contact pose")
				if n==data[2]: verify(q==root,"recovery")
				rig.draw_pose(Vector2.ZERO,1,side,q,key,n/60.0)
	sim.reset()
	var players=[Motion.new(),Motion.new()]
	var contacts=0
	var freezes=0
	for i in range(480):
		sim.step(preload("res://reel.gd").frame(i))
		for f in sim.fighters:
			state="reel "+str(i)+" team "+str(f.id)+" "+f.state
			var m=players[f.id]
			var prior=m.last
			var same=f.frame==m.old_frame and f.received==m.old_hit
			m.update(f,sim,1/60.0)
			if f.freeze>0 and same:
				freezes+=1
				verify(m.last==prior,"hitstop drift")
			if f.move!="" and f.frame==Sim.DATA[f.move][0] and f.freeze>0:
				contacts+=1
				var goal=Motion.pose(Motion.PATHS[f.move][1])
				verify(m.last[5].is_equal_approx(goal[5]),"held before impact")
			rig.draw_pose(f.p,1,f.side,m.last,m.key,m.time,m.face,1,m.flow)
	verify(contacts>0 and freezes>0,"rehearsal made no contact")
	var runner=Motion.new()
	for i in range(10):
		runner.phase=i/36.0
		var q=runner.travel(false,false)
		verify(is_equal_approx(q[2].x+i*244.0/36.0,244.0*0.38/2.0),"foot slid during stance")
	print("Motion validation: ",checks," checks, ",contacts," contact samples, ",freezes," held ticks, ",errors," failures")
	quit(1 if errors else 0)

