extends Node2D
const SKY=Color("efcc9e")
const HAZE=Color("fde9c5")
const DARK=Color("263640")
var rng=RandomNumberGenerator.new()
var sun=Vector2(842,229)

func poly(pts,c): draw_colored_polygon(PackedVector2Array(pts),c)
func rect(x,y,w,h,c): draw_rect(Rect2(x,y,w,h),c)

func ridge(layer,y,c):
	var noise=FastNoiseLite.new()
	noise.seed=81+layer*23
	noise.frequency=0.0065
	noise.fractal_octaves=5
	var line=PackedVector2Array()
	for x in range(-40,1325,3):
		var h=noise.get_noise_1d(x)*137+noise.get_noise_1d(x*2.7)*30
		var k=pow(absf(x-640.0)/640.0,2)
		var top=y-h-k*(86+layer*9)
		line.append(Vector2(x,top))
		if layer>0 and rng.randf()<0.3:
			draw_line(Vector2(x,top),Vector2(x,top-rng.randf_range(1,9)),c,1.1)
	var path=line.duplicate()
	path.append(Vector2(1330,700))
	path.append(Vector2(-45,700))
	poly(path,c)
	for i in range(1,line.size(),3):
		var p=line[i]
		var end=p+Vector2(-rng.randf_range(-9,42),rng.randf_range(15,89))
		poly([p,line[i-1],end],Color(HAZE,0.05))
	for i in range(52):
		var p=Vector2(rng.randf_range(0,1280),y+rng.randf_range(-15,90))
		var w=rng.randf_range(15,200)
		poly([p-Vector2(w,0),p+Vector2(0,-rng.randf_range(2,12)),p+Vector2(w,1)],Color(HAZE,0.13))

func pine(x,y,s,c):
	draw_line(Vector2(x,y),Vector2(x-4*s,y-66*s),c,3*s)
	for i in range(9):
		var q=Vector2(x-i*s*0.47,y-(15+i*6)*s)
		var span=(24-i*2)*s
		poly([q+Vector2(-span,6*s),q+Vector2(0,-s*17),q+Vector2(span,6*s),q+Vector2(3*s,s)],c)

func temple(x,y,s,c):
	draw_line(Vector2(x,y),Vector2(x,y-157*s),c,2*s)
	for i in range(4):
		var w=(42-6*i)*s
		var h=y-i*27*s
		rect(x-0.56*w,h-28*s,w*1.12,29*s,c)
		for j in range(-2,3):
			rect(x+j*w*0.18-1.3*s,h-17*s,2.6*s,9*s,SKY)
		var q=Vector2(x,h-22*s)
		for a in [-1,1]:
			poly([q,q+Vector2(a*w,-2*s),q+Vector2(a*w*1.15,-10*s),q+Vector2(a*w*0.79,-8*s),q+Vector2(0,-(20 if i<3 else 34)*s)],c)

func branch(root,angle,length,width,depth):
	var q=root+Vector2.from_angle(angle)*length
	draw_line(root,q,DARK,width,true)
	if depth<=1:
		for j in range(10):
			var p=q+Vector2(rng.randf_range(-28,28),rng.randf_range(-15,14))
			var tint=[Color("a63728"),Color("c04b2d"),Color("dd6b3a"),Color("682b31")][rng.randi_range(0,3)]
			var w=rng.randf_range(4,16)
			poly([p+Vector2(-w,1),p+Vector2(-2,-w*0.47),p+Vector2(w,-3),p+Vector2(w*0.4,3),p+Vector2(-w*0.7,4)],tint)
		return
	for signum in [-1,1]:
		branch(q,angle+signum*rng.randf_range(0.22,0.73),length*rng.randf_range(0.59,0.81),width*0.63,depth-1)

func _draw():
	rng.seed=7714
	for i in range(150):
		rect(-24,i*4-25,1330,4.1,Color("e99b6c").lerp(HAZE,smoothstep(0,85,i)))
	draw_circle(sun,101,Color("db4b2b"),true,-1,true)
	for i in range(27):
		var p=Vector2(rng.randf_range(0,1280),rng.randf_range(80,327))
		var w=rng.randf_range(54,330)
		poly([p-Vector2(w,0),p-Vector2(0,rng.randf_range(1,7)),p+Vector2(w*0.82,1),p+Vector2(-0.4*w,3)],Color(HAZE,0.46))
	ridge(0,304,Color("dca981"))
	ridge(1,361,Color("c18d72"))
	ridge(2,424,Color("a27d70"))
	temple(1068,365,1.12,Color("735856"))
	temple(175,375,0.66,Color("80635c"))
	for i in range(80):
		var x=rng.randf_range(-30,1310)
		if x<266 or x>970: pine(x,430-pow(absf(x-640)/640,3)*92,rng.randf_range(0.28,0.97),Color("765c58"))
	ridge(3,468,Color("756363"))
	for i in range(60):
		rect(-30,380+i*2,1350,2.1,Color(HAZE,i/94.0))
	rect(-30,499,1350,90,Color("c8ab90"))
	for i in range(270):
		rect(rng.randf_range(-20,1300),rng.randf_range(500,560),rng.randf_range(6,148),rng.randf_range(0.4,2.5),Color(HAZE,rng.randf_range(0.12,0.78)))
	for i in range(16):
		var p=Vector2(rng.randf_range(420,710),rng.randf_range(144,246))
		var w=rng.randf_range(4,10)
		draw_polyline([p+Vector2(-w,-w*0.45),p,p+Vector2(w,-w*0.25)],Color("684b41"),1.5,true)
	branch(Vector2(1344,508),-1.93,164,27,6)
	branch(Vector2(-82,490),-1.03,137,22,6)
	for i in range(4600):
		var p=Vector2(rng.randf_range(0,1280),rng.randf_range(0,551))
		draw_line(p,p+Vector2(rng.randf_range(1,4),0.3),Color(DARK,0.07),0.75)
	rect(-36,551,1360,200,Color("121b26"))
	for i in range(-1,17):
		var x=i*91.0
		var y=554+rng.randf_range(0,7)
		var h=rng.randf_range(25,56)
		poly([Vector2(x,y),Vector2(x+89,y),Vector2(x+85,y+h*0.69),Vector2(x+30,y+h),Vector2(x+3,y+h*0.67)],Color("2c3640"))
		rect(x,550,89,5,Color("4f4948"))
		rect(x,550,89,1.7,Color("cba77f"))
		for j in range(12):
			var p=Vector2(x+rng.randf_range(2,79),y+rng.randf_range(1,29))
			draw_line(p,p+Vector2(rng.randf_range(-2,12),-3),Color("1c2632"),1.8)
	for i in range(80):
		var x=rng.randf_range(-10,1290)
		if x>150 and x<1130: continue
		var p=Vector2(x,551)
		poly([p,p+Vector2(rng.randf_range(-29,29),-rng.randf_range(4,30)),p+Vector2(4,1)],DARK)

