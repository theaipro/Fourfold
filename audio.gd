extends Node

const RATE = 22050
const LENGTHS = {
	"rush": 0.155, "launch": 0.215, "flurry": 0.068,
	"meteor": 0.240, "crater": 0.490, "blink": 0.133
}

var sounds={}
var voices=[]
var cursor=0
var taps: Array[AudioStreamWAV] = []
var tap_index = 0
var rng = RandomNumberGenerator.new()

func _ready():
	rng.seed = 40833
	for i in range(10):
		var v=AudioStreamPlayer2D.new()
		v.max_distance=2400
		v.panning_strength=0.8
		add_child(v)
		voices.append(v)
	for k in ["impact","swipe","parry","shatter","fire","water","air","earth","menu"]:
		var stream=AudioStreamWAV.new()
		stream.format=AudioStreamWAV.FORMAT_16_BITS
		stream.mix_rate=RATE
		var length={"impact":0.21,"swipe":0.16,"parry":0.32,"shatter":0.46,"menu":0.08}.get(k,0.37)
		var buf=PackedByteArray()
		buf.resize(2*int(length*RATE))
		var noise=0.0
		for i in range(buf.size()/2):
			var t=i/float(RATE)
			var u=t/length
			noise=lerpf(noise,rng.randf_range(-1,1),0.19)
			var value=noise
			match k:
				"impact","earth": value=0.45*sin(t*TAU*(126-75*u))+noise*1.6
				"air","swipe": value=noise*sin(PI*u)*2
				"parry": value=0.22*(sin(t*7621)+sin(t*9467))+noise
				"shatter","fire": value=2.3*noise+0.22*sin(t*375)
				"water": value=noise+0.19*sin(t*(1500+sin(t*52)*185))
				"menu": value=sin(t*1850)*0.19
			buf.encode_s16(i*2,clampi(int(value*(1-u)*(1-u)*24600),-32000,32000))
		stream.data=buf
		sounds[k]=stream
	for k in LENGTHS:
		sounds[k]=_rush_sound(k)
	# Separate samples stop closely spaced strikes from sounding like a loop.
	taps.assign([sounds.flurry, _rush_sound("flurry", 1), _rush_sound("flurry", 2)])

# Bake short mono transients once. The attack and release are independent
# of the render frame rate, including when the screen freezes on a hit.
func _rush_sound(kind: String, variant: int = 0) -> AudioStreamWAV:
	var length: float = LENGTHS[kind]
	var count := int(RATE * length)
	var buf := PackedByteArray()
	buf.resize(count * 2)
	var body := 0.0
	var grit := 0.0
	for i in range(count):
		var t := float(i) / RATE
		var u := float(i) / (count - 1)
		var white := rng.randf_range(-1.0, 1.0)
		body = lerpf(body, white, 0.047)
		grit = lerpf(grit, white, 0.51)
		var air := grit - body
		var snap := white - grit
		var sample := 0.0
		match kind:
			"rush":
				# A veil of air tightens to a brief pressure snap and passes.
				var gust := sin(PI * sqrt(u)) * (1.0 - u)
				sample = gust * (1.12 * air + 1.3 * body)
				sample += 0.4 * snap * exp(-absf(u - 0.24) * 56.0)
				sample += 0.18 * gust * sin(TAU * t * (780.0 - 370.0 * u))
			"launch":
				var lift := sin(PI * u)
				var kick := exp(-t * 32.0)
				sample = kick * (0.7 * sin(TAU * t * (164.0 - 112.0 * u)) + 0.63 * grit)
				sample += lift * (0.59 * air + 0.23 * sin(TAU * t * (120.0 + 310.0 * u)))
			"flurry":
				# A 68 ms crack clears the next strike at a five-tick cadence.
				var pitch := 290.0 + variant * 39.0
				sample = (1.4 * snap + 0.57 * white) * exp(-t * 194.0)
				sample += (0.73 * sin(TAU * t * (pitch - 135.0 * u)) + 0.84 * grit) * exp(-t * 59.0)
			"meteor":
				# Falling sweep. The landing transient is a separate event.
				var dive := sin(PI * u * u)
				sample = dive * (0.86 * air + 0.39 * sin(TAU * t * (610.0 - 284.0 * u)))
				sample += 0.68 * body * sin(PI * u)
			"crater":
				var shock := exp(-t * 9.3)
				sample = shock * (0.84 * sin(TAU * (49.0 * t + 2.13 * (1.0 - exp(-58.0 * t)))) + body * 2.2)
				sample += grit * exp(-t * 54.0)
				# Irregular secondary cracks fall behind the pressure wave.
				var chips := exp(-absf(t - 0.046) * 89.0) + exp(-absf(t - 0.101) * 136.0)
				chips += 0.60 * exp(-absf(t - 0.163) * 80.0) + 0.43 * exp(-absf(t - 0.247) * 110.0)
				sample += chips * (0.71 * air + 0.34 * snap)
			"blink":
				var fold := exp(-absf(t - 0.039) * 78.0)
				var exit := exp(-absf(t - 0.077) * 68.0)
				sample = fold * (air + 0.41 * sin(TAU * t * (670.0 + 980.0 * u)))
				sample += exit * (0.78 * snap + 0.57 * sin(TAU * t * (1140.0 - 546.0 * u)))
		var edge := minf(1.0, minf(t * 1700.0, (1.0 - u) * length * 140.0))
		buf.encode_s16(i * 2, int(20800.0 * tanh(sample) * edge))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = buf
	return wav

func play(k,pan=0.0):
	var v=voices[cursor]
	v.position=get_viewport().get_visible_rect().get_center()+Vector2(clampf(pan,-1,1)*420,0)
	cursor=(cursor+1)%voices.size()
	if k=="flurry":
		v.stream=taps[tap_index]
		tap_index=(tap_index+1)%taps.size()
	else:
		v.stream=sounds.get(k,sounds.swipe)
	var active=0
	for other in voices:
		if other.playing: active+=1
	# Leave room for the standard impact under a special, and for team hits.
	v.volume_db=-5.0-1.35*maxi(active-1,0)
	if k in ["lift","land","drop","steam"]: v.volume_db-=10.0
	v.pitch_scale=rng.randf_range(0.94,1.06)*(1.28 if k in ["lift","drop"] else (0.74 if k=="land" else 1.0))
	v.play()

