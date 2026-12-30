extends RefCounted

# Four sizes on one white alpha atlas keep rounded joints smooth. Reuse one
# quad per disc instead of tessellating both edges of every circle every frame.
static var atlas: ImageTexture
static var sources=[Rect2(160,64,16,16),Rect2(128,64,32,32),Rect2(128,0,64,64),Rect2(0,0,128,128)]

static func prepare():
	var img=Image.create(192,128,false,Image.FORMAT_RGBA8)
	img.fill(Color(1,1,1,0))
	for region in sources:
		var half=region.size.x*0.5
		for y in int(region.size.y):
			for x in int(region.size.x):
				var distance=Vector2(x+0.5-half,y+0.5-half).length()
				var alpha=clampf(half-1.0-distance,0,1)
				img.set_pixel(int(region.position.x)+x,int(region.position.y)+y,Color(1,1,1,alpha))
	atlas=ImageTexture.create_from_image(img)

static func paint(canvas,p:Vector2,r:float,c:Color):
	if r<=0 or c.a<=0: return
	if atlas==null: prepare()
	var src:Rect2=sources[0 if r<6 else (1 if r<15 else (2 if r<33 else 3))]
	var d=Vector2.ONE*r*src.size.x/(src.size.x-3.0)
	canvas.draw_texture_rect_region(atlas,Rect2(p-d,d*2.0),src,c)
