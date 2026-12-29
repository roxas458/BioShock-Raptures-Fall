extends RefCounted

# Wall time includes waits for presentation, VSync and frame spikes that
# Engine FPS and the fixed physics delta can hide. No per-frame I/O.
class SampleWindow:
	const SIZE:=480
	var samples:=PackedInt64Array()
	var count:=0
	var cursor:=0

	func _init() -> void:
		samples.resize(SIZE)

	func record(usec: int) -> void:
		samples[cursor]=usec
		cursor=(cursor+1)%SIZE
		count=mini(SIZE,count+1)

	func summary() -> String:
		if not count: return "no samples"
		var sorted:=samples.slice(0,count)
		sorted.sort()
		var sum:=0
		var stalls:=0
		for duration in sorted:
			sum+=duration
			if duration>50000: stalls+=1
		return "%d samples, %.1f/s, median %.2f ms, p95 %.2f ms, max %.2f ms, >50 ms %d"%[
			count,count*1e6/maxi(sum,1),sorted[count/2]*.001,sorted[ceili(.95*count)-1]*.001,sorted[-1]*.001,stalls]

var play:=SampleWindow.new()
var menu:=SampleWindow.new()
var packets:=SampleWindow.new()
var last_frame:=0
var last_packet:=0
var was_menu:=false

func frame(in_menu: bool) -> void:
	var now:=Time.get_ticks_usec()
	if last_frame>0 and was_menu==in_menu:
		(menu if in_menu else play).record(now-last_frame)
	was_menu=in_menu
	last_frame=now

func packet() -> void:
	var now:=Time.get_ticks_usec()
	if last_packet>0: packets.record(now-last_packet)
	last_packet=now

func save(game: Node) -> bool:
	var port:=game.get_viewport()
	var lines:=PackedStringArray([
		"Rapture's Fall %s | %s | %s"%[ProjectSettings.get_setting("application/config/version"),OS.get_name(),Time.get_datetime_string_from_system()],
		"%s | %s | %s"%[RenderingServer.get_video_adapter_name(),RenderingServer.get_current_rendering_method(),RenderingServer.get_current_rendering_driver_name()],
		"Viewport %s | 3D scale %d%% | AA %s | vsync %s"%[port.size,Prefs.resolution,Prefs.video_value(2),Prefs.vsync],
		"Display %s | mode %d | effective scale %.3f | cap %d | FXAA %s"%[Prefs.display.label(),Prefs.display.mode,port.scaling_3d_scale,Prefs.fps_limit,Prefs.fxaa],
		"Shadows %s | SSAO %s | SSR %s | glow %s"%[Prefs.shadows,game.level.env.ssao_enabled,game.level.env.ssr_enabled,game.level.env.glow_enabled],
		"%s | players %d | enemies %d | wave %d | district %d"%[game.mode,game.players.size(),game.foes.size(),game.watch.wave if game.watch else 0,FloorPlan.area(game.me.position) if game.me else -1],
		"Gameplay    "+play.summary(),
		"Esc         "+menu.summary(),
		"Last frame physics %.2f ms | draws %d | visible primitives %d | shadow primitives %d"%[
			Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000.,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			port.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
			port.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)]
	])
	if game.mode=="client":
		lines.append("Host RTT %d ms | completed snapshots %s"%[game.ping,packets.summary()])
	var file:=FileAccess.open("user://FrameReport.txt",FileAccess.WRITE)
	if not file: return false
	file.store_string("\n".join(lines)+"\n")
	file.flush()
	last_frame=0
	return file.get_error()==OK
