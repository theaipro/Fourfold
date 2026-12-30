extends RefCounted
const Discs=preload("res://discs.gd")
const Motion=preload("res://motion.gd")
const INK=Color("090b12")
const RED=Color("f52316")
const PEARL=Color("fffdfa")
var pen
var translucent=false

func _init(canvas): pen=canvas

func dot(p,r,c):
	Discs.paint(pen,p,r,c)

func stroke(a,b,r,c):
	pen.draw_line(a,b,c,2*r,true)
	if translucent: return
	dot(a,r,c)
	dot(b,r,c)

# Preserve the arc of the elbow and knee. Fold back toward the preferred
# direction close to the body instead of reversing the joint in one frame.
func hinge(a,b,reach,arm):
	var delta=b-a
	var length=maxf(delta.length(),0.1)
	var mid=(a+b)*0.5
	var normal=delta.orthogonal()/length
	if arm:
		var down=Vector2(-0.84,0.54)
		var sign_x=clampf(-delta.x/29.0,-1,1)
		normal=normal*sign_x+down*(1.0-absf(sign_x))
		if delta.y>5: normal=normal.lerp(Vector2(-1,0.12),smoothstep(5,39,delta.y))
	elif delta.y<23:
		normal=normal.lerp(Vector2(0.8,-0.45),1.0-smoothstep(-17,23,delta.y))
	var height=sqrt(maxf(0.0,reach*reach-length*length))*0.5
	return mid+normal*height

func leg(start,ankle,paint,key,far,down,ghost):
	var knee=hinge(start,ankle,104,false)
	if down>0: knee=knee.lerp(start.lerp(ankle,0.5)+Vector2(4,-9),down)
	var r=7.25 if far else 7.7
	stroke(start,knee,r+0.75,paint)
	stroke(knee,ankle,r,paint)
	var shin=(ankle-knee).normalized()
	var angle=clampf(shin.angle()-0.65,0.0,1.96)
	if key in ["kick","fire","sweep","chase","meteor"]: angle=shin.angle()
	var toe=Vector2.from_angle(angle*smoothstep(8,42,-ankle.y))
	stroke(ankle,ankle+toe*10-Vector2(0,0.6),6.45,paint)
	if not ghost and not far:
		pen.draw_line(knee.lerp(ankle,0.81),knee.lerp(ankle,0.88),Color("fff8e9"),15.6,true)

func arm(start,fist,paint,far,down,ghost):
	var elbow=hinge(start,fist,77,true)
	if down>0: elbow=elbow.lerp(start.lerp(fist,0.5)+Vector2(0,-8),down)
	var r=6.65 if far else 7.15
	stroke(start,elbow,r+0.35,paint)
	stroke(elbow,fist,r,paint)
	if ghost: return
	dot(fist,8.25,paint)
	var band=Color("bdc4cb") if far else PEARL
	var u=(fist-elbow).normalized()
	var n=u.orthogonal()
	if fist.distance_to(elbow)>17:
		pen.draw_line(fist-u*18,fist-u*9,band,r*2+0.6,true)
		pen.draw_line(fist-u*15-n*r,fist-u*12+n*r,Color(paint,0.36),1.3,true)
		pen.draw_line(fist-u*22,fist-u*20,band,r*2,true)

func gaze(head,pitch,key,t,side):
	if key in ["down","rise"]: return
	var a=Vector2.from_angle(pitch)
	var b=-a.orthogonal()
	var intensity=key in ["dash","heavy","fire","earth","water","air","jet","kick","rush","chase","flurry","meteor","quarry","cross","blast","push"]
	var blink=1.0
	if key in ["ready","guard"]:
		blink=0.15+0.85*smoothstep(0.0,0.065,absf(fposmod(t+0.46*side,3.73)-1.41))
	for j in range(2):
		var eye=head+a*(2+12*j)+b*2
		var tilt=(-1 if j==0 else 1)*(0.87 if intensity else 0.22)
		var up=Vector2.from_angle(pitch+tilt).orthogonal()
		var height=(3.35 if j==0 else 2.1)*blink
		var tint=Color("6aeaff") if side==0 else Color("ffb339")
		if intensity:
			for k in range(4): dot(eye,5+k*2.5,Color(tint,0.16-k*0.034))
		stroke(eye-up*height,eye+up*height,(2.7 if j==0 else 2.05)*sqrt(blink),PEARL)

func draw_pose(p,sz,side,q,key,clock,face=1,alpha=1.0,_speed=0.0,reflect=false):
	var ghost=alpha<0.99
	translucent=ghost
	var main=INK if side==0 else RED
	var rear=Color("303545") if side==0 else Color("b3181a")
	if ghost:
		main=Color(main,alpha)
		rear=main
	var size=Vector2(sz*face,sz*(-0.48 if reflect else 1.0))
	var angle=q[8] if q.size()>8 else 0.0
	var radians=angle*face*(-1.0 if reflect else 1.0)
	var pivot=q[0]*size
	pen.draw_set_transform(p+pivot-pivot.rotated(radians),radians,size)
	var hip=q[0]
	var collar=q[1]
	var spine=(collar-hip).normalized()
	var lateral=-spine.orthogonal()
	var down=clampf((44.0+collar.y)/29.0,0,1)
	var head=collar+spine*8+Vector2(3,-17).rotated(q[7])
	head.y=minf(head.y,-24)
	var far=collar-spine*6-lateral*q[6]*8
	var near=collar-spine*6+lateral*q[6]*8
	leg(hip-lateral*4,q[2],rear,key,true,down,ghost)
	arm(far,q[4],rear,true,down,ghost)
	leg(hip+lateral*4,q[3],main,key,false,down,ghost)
	stroke(hip,collar,10 if side==0 else 10.7,main)
	stroke(collar,head,7.6,main)
	dot(head,22.2,main)
	if not ghost: gaze(head,q[7],key,clock,side)
	arm(near,q[5],main,false,down,ghost)
	pen.draw_set_transform(Vector2.ZERO)

func figure(p,sz,side,key="ready",t=1.0,clock=0.0,face=1,ghost=1.0,prep=0.0):
	var home=Motion.stance(side,clock)
	var q=Motion.blend(home,Motion.pose(key),t) if key!="ready" else home
	if prep>0: q=Motion.blend(q,Motion.pose("chamber" if key=="kick" else "coil"),prep)
	draw_pose(p,sz,side,q,key,clock,face,ghost)
