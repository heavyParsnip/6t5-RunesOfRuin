extends Node

@export_group("Spells")
@export var wind_around: AudioStream
@export var wind_there: AudioStream
@export var wind_below: AudioStream
@export var fire_around: AudioStream
@export var fire_there: AudioStream
@export var fire_below: AudioStream

@export_group("Player")
@export var player_step: AudioStream

@export_group("Mechanisms and Objects")
@export var bomb_explosion: AudioStream
@export var stone_door: AudioStream
@export var grate_slide: AudioStream
@export var leyline_activate: AudioStream
@export var rock_break: AudioStream
@export var switch_click: AudioStream
@export var torch_burn: AudioStream
@export var crate_burn: AudioStream

var single_streams: Dictionary = {}
var looping_streams: Dictionary = {}

# Preserve the imported clip when one file is used for both a loop and a one-shot.
func playback_stream(clip: AudioStream, looping: bool) -> AudioStream:
	var cache := looping_streams if looping else single_streams
	if cache.has(clip):
		return cache[clip]
	var stream := clip.duplicate() as AudioStream
	if stream is AudioStreamWAV:
		if looping and stream.loop_mode == AudioStreamWAV.LOOP_DISABLED:
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			stream.loop_begin = 0
			stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
		elif !looping:
			stream.loop_mode = AudioStreamWAV.LOOP_DISABLED
	elif stream is AudioStreamOggVorbis or stream is AudioStreamMP3:
		stream.set("loop", looping)
	cache[clip] = stream
	return stream

func play_once(source: Node2D, clip: AudioStream) -> void:
	var scene := get_tree().current_scene
	if clip == null or scene == null:
		return
	var voice := AudioStreamPlayer2D.new()
	voice.stream = playback_stream(clip, false)
	scene.add_child(voice)
	voice.global_position = source.global_position
	voice.finished.connect(voice.queue_free)
	voice.play()

func set_loop(source: Node2D, channel: StringName, clip: AudioStream, active: bool) -> void:
	var voice := source.get_node_or_null(NodePath(channel)) as AudioStreamPlayer2D
	if !active:
		if voice:
			voice.stop()
		return
	if clip == null:
		return
	if voice == null:
		voice = AudioStreamPlayer2D.new()
		voice.name = channel
		voice.stream = playback_stream(clip, true)
		source.add_child(voice)
	if !voice.playing:
		voice.play()
