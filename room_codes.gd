extends RefCounted

const PROTOCOL="FF4"
const ALPHABET="ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const TTL_MS=600000
const EXPIRED="Room expired. Create a new one."
const UPDATE="Update Fourfold on both devices to play together."

static func normalize(raw:String) -> String:
	return raw.strip_edges().replace(" ","").replace("-","").to_upper()

static func valid(code:String) -> bool:
	if code.length()!=6: return false
	for c in code:
		if c not in ALPHABET: return false
	return true

# A leading digit marks a nearby room. A letter routes to the shared
# service. Never broadcast a code intended for the remote directory.
static func nearby(code:String) -> bool:
	return not code.is_empty() and code[0] in "23456789"

static func make_code(local=false) -> String:
	var bytes=Crypto.new().generate_random_bytes(6)
	var code=ALPHABET[24+bytes[0]%8 if local else bytes[0]%24]
	for i in range(1,6): code+=ALPHABET[bytes[i]%32]
	return code

static func configured() -> String:
	return str(ProjectSettings.get_setting("fourfold/friends/endpoint","")).strip_edges()

static func private_ipv4(ip:String) -> bool:
	if ":" in ip or not ip.is_valid_ip_address(): return false
	if ip.begins_with("10.") or ip.begins_with("192.168.") or ip.begins_with("127."): return true
	var b=ip.get_slice(".",1).to_int()
	return ip.begins_with("172.") and b>=16 and b<=31
