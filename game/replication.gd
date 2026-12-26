class_name Replication
extends RefCounted

# Small independent datagrams. Ignore incomplete ticks rather than stalling on a lost part.
const PART := 1100
var incomplete := {}
var newest := 0

static func encode(rows: Array) -> Array[PackedByteArray]:
	var data := var_to_bytes(rows).compress(FileAccess.COMPRESSION_DEFLATE)
	var packets: Array[PackedByteArray] = []
	for offset in range(0,data.size(),PART):
		packets.append(data.slice(offset,mini(offset+PART,data.size())))
	return packets

func accept(frame: int,index: int,count: int,packet: PackedByteArray) -> Array:
	if frame<=newest or count<1 or count>20 or index<0 or index>=count: return []
	for old: int in incomplete.keys():
		if old<frame-3: incomplete.erase(old)
	if not incomplete.has(frame): incomplete[frame] = {}
	var parts: Dictionary = incomplete[frame]
	parts[index] = packet
	if parts.size()!=count: return []
	var data := PackedByteArray()
	for i in count:
		if not parts.has(i): return []
		data.append_array(parts[i])
	incomplete.erase(frame)
	newest = frame
	return bytes_to_var(data.decompress_dynamic(262144,FileAccess.COMPRESSION_DEFLATE))
