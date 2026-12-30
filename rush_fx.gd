extends RefCounted
const Discs=preload("res://discs.gd")

# All geometry is sampled from event age. A held training frame stays still
# and replaying a move does not depend on the frame rate or the random seed.
const INK := Color("151e32")
const EMBER := Color("e92916")
const FROST := Color("78eaff")
const GOLD := Color("ffac39")
const WHITE := Color("fffdf5")
var pen: Node2D

func _init(canvas: Node2D) -> void:
	pen = canvas

# A dry brush stroke with a broad root and a fading tip.
func _stroke(root: Vector2, tip: Vector2, width: float, paint: Color) -> void:
	if width <= 0.0 or paint.a < 0.009 or root.distance_squared_to(tip) < 0.25:
		return
	var edge := (tip - root).normalized().orthogonal() * width
	pen.draw_primitive([root + edge, root - edge, tip],
		[paint, paint, Color(paint, paint.a * 0.16)], [])
	pen.draw_line(root, tip, Color(paint, paint.a * 0.45), 0.85, true)

# Two lengths of a pressure ring, seen edge-on along the drive axis.
func _wave(center: Vector2, axis: Vector2, radius: float, ratio: float, tint: Color) -> void:
	if tint.a < 0.015:
		return
	var across := axis.orthogonal()
	for sign_y: float in [-1.0, 1.0]:
		var arc := PackedVector2Array()
		for i in range(17):
			var theta := 0.15 + i * 0.155
			var point := axis * cos(theta) * ratio + across * sin(theta) * sign_y
			arc.append(center + point * radius)
		pen.draw_polyline(arc, tint, maxf(1.0, radius * 0.026), true)

# The rush has two wakes. The broad outer wash separates from the thinner
# inner slashes, then both taper back into the silhouette at the exit.
func speed(a: Vector2, b: Vector2, side: int, t: float, scale_factor: float) -> void:
	var distance := a.distance_to(b)
	if distance < 3.0 or t >= 1.0 or scale_factor <= 0.0:
		return
	t = maxf(0.0, t)
	var axis := (b - a) / distance
	var across := axis.orthogonal()
	var pigment := INK if side == 0 else EMBER
	var light := FROST if side == 0 else GOLD
	var fade := 1.0 - smoothstep(0.16, 1.0, t)
	var s := minf(scale_factor, distance / 74.0)
	var front := a.lerp(b, 0.70 + smoothstep(0.0, 0.17, t) * 0.30)
	var tail := a.lerp(b, smoothstep(0.12, 1.06, t) * 0.86)
	var width := s * (13.0 + 29.0 * t)
	_stroke(front, tail, width * 1.58, Color(pigment, 0.11 * fade))
	for flank: float in [-1.0, 1.0]:
		var n: Vector2 = across * flank
		var bend := 1.0 + flank * 0.14
		var root := front - axis * 8.0 * s + n * width * bend
		var tip := tail + n * width * (1.6 + bend)
		_stroke(root, tip, s * 12.0 * fade, Color(pigment, 0.37 * fade))
		_stroke(root, tip.lerp(root, 0.17), s * 2.8, Color(light, 0.89 * fade))
		_stroke(root + n * s * 4.0, tip, s * 1.9, Color(WHITE, 0.96 * fade))
		# Split off staccato dry edges as the broad wake breaks apart.
		for j in range(5):
			var v := fposmod(j * 0.618 + 0.15 * flank, 1.0)
			var x := minf(0.96, 0.32 + v * 0.50 + t * 0.27)
			var off := n * (width + s * (7.0 + 6.2 * j)) * bend
			var end := tail.lerp(front, x) + off
			var span := distance * (0.11 + 0.41 * v) * fade
			_stroke(end, end - axis * span + n * s * 3.8, s * (2.0 - j * 0.23),
				Color(pigment if j % 2 else WHITE, 0.59 * fade))
	var radius := s * (21.0 + 69.0 * (1.0 - pow(1.0 - t, 3)))
	_wave(a.lerp(b, 0.12 + t * 0.16), axis, radius, 0.32, Color(WHITE, fade * 0.79))
	_wave(a.lerp(b, 0.14 + t * 0.15), axis, radius * 0.93, 0.29, Color(pigment, fade * 0.36))

# The contact spark burns off first. The following debris fan makes the
# launch direction legible even after both fighters have moved on.
func burst(p: Vector2, dir: Vector2, side: int, t: float, scale_factor: float) -> void:
	if t >= 1.0 or scale_factor <= 0.0:
		return
	t = maxf(0.0, t)
	var axis := dir.normalized() if dir.length_squared() > 0.0001 else Vector2.RIGHT
	var pigment := INK if side == 0 else EMBER
	var light := FROST if side == 0 else GOLD
	var s := scale_factor
	var core := 1.0 - smoothstep(0.04, 0.44, t)
	var travel := 1.0 - pow(1.0 - t, 2.6)
	var fade := 1.0 - smoothstep(0.19, 0.99, t)
	var radius := (13.0 + 77.0 * travel) * s
	_wave(p + axis * 12.0 * s * travel, axis, radius, 0.61, Color(WHITE, fade * 0.90))
	_wave(p + axis * 15.0 * s * travel, axis, radius * 1.05, 0.58, Color(light, fade * 0.76))
	for i in range(15):
		var seed := fposmod(0.19 + i * 0.618, 1.0)
		var ray := axis.rotated(-1.39 + 0.197 * i + 0.09 * seed)
		var reach := s * (61.0 + 95.0 * seed)
		var tip := p + ray * (7.0 * s + reach * travel) + Vector2.DOWN * 19.0 * s * t * t
		var tail := tip - ray * reach * (0.10 + 0.24 * seed) * fade
		var width := (0.94 + 2.5 * seed) * s
		_stroke(tip, tail, width, Color(pigment if i % 3 else light, fade * 0.84))
		_stroke(tip, tail, width * 0.44, Color(WHITE, fade))
	if core < 0.01:
		return
	for i in range(4, 0, -1):
		Discs.paint(pen,p, (9.0 + i * 9.0) * s, Color(light, 0.15 * core))
	for j in range(8):
		var ray := axis.rotated(j * 0.7854 + 0.11)
		var reach := s * core * (74.0 if j == 0 else (46.0 if j % 2 == 0 else 23.0))
		_stroke(p, p + ray * reach, s * 7.2 * core, Color(WHITE, core))
	Discs.paint(pen,p, 9.0 * s * core, Color(WHITE, core))
