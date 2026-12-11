extends Node

var enabled := true
var music_enabled := true
var notes := {}
var voices: Array[AudioStreamPlayer] = []
var channel := 0
var music: AudioStreamPlayer
var themes := {}
var theme_key := ""

const MUSIC_RATE := 11025
const MUSIC_SECONDS := 8.0
# Godot 4.5 mixes a forward loop up to and including the loop_end frame, so a loop that ends at the
# last frame reads past the buffer and crashes on Android. Silent frames after the loop keep it inside.
const LOOP_GUARD := 64
# Root notes per sea, so every course has its own colour.
const ROOTS := [110.0, 123.47, 98.0, 130.81, 116.54, 103.83, 138.59, 92.5, 146.83, 87.31]
const MINOR := [0, 3, 7, 10, 12, 15]
const MAJOR := [0, 4, 7, 11, 12, 16]

func _ready() -> void:
	for i in 4:
		var player:=AudioStreamPlayer.new()
		add_child(player)
		voices.append(player)
	music=AudioStreamPlayer.new()
	music.volume_db=-15.0
	add_child(music)
	for entry in [["ping",550,0.54],["glass",790,0.35],["bell",320,1.3],["lock",145,0.28],["wave",78,0.85],["clear",435,1.1],["shot",220,.09],["hit",410,.07],["pop",110,.18]]:
		notes[entry[0]]=make_note(entry[1],entry[2])

func make_note(frequency: float, duration: float) -> AudioStreamWAV:
	var sample_rate:=22050
	var frames:=int(duration*sample_rate)
	var data:=PackedByteArray()
	data.resize(frames*2)
	for i in frames:
		var time:=float(i)/sample_rate
		var phase:=TAU*frequency*time
		var envelope:=minf(1,time/0.009)*pow(maxf(0,1-time/duration),2.8)
		var sample:=(sin(phase)+0.31*sin(phase*2.013)+0.09*sin(phase*3.97))*envelope
		data.encode_s16(i*2,int(sample*4700))
	var stream:=AudioStreamWAV.new()
	stream.format=AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate=sample_rate
	stream.data=data
	return stream

# A quiet looping pad with a slow pentatonic bell line. Guardian fights add a pulse.
func make_theme(world: int, boss: bool) -> AudioStreamWAV:
	var root: float = ROOTS[world % ROOTS.size()]
	var scale: Array = MINOR if world % 3 != 1 else MAJOR
	var frames := int(MUSIC_SECONDS*MUSIC_RATE)
	var data := PackedByteArray()
	data.resize((frames+LOOP_GUARD)*2)
	data.fill(0)
	var chord := [0, 2, 1, 3]
	var step := 0.5 if not boss else 0.25
	for i in frames:
		var t := float(i)/MUSIC_RATE
		var bar := int(t/2.0) % 4
		var base: float = root*pow(2.0, float(scale[chord[bar]])/12.0)
		var swell := 0.55+0.45*sin(TAU*t/MUSIC_SECONDS)
		var pad := (sin(TAU*base*t)+0.6*sin(TAU*base*1.5*t)+0.35*sin(TAU*base*2.0*t+1.3))*0.32*swell
		var beat := fmod(t, step)
		var index := (int(t/step)*3+world) % scale.size()
		var bell_freq: float = root*4.0*pow(2.0, float(scale[index])/12.0)
		var bell := sin(TAU*bell_freq*beat)*exp(-beat*7.0)*(0.22 if int(t/step) % 2 == 0 else 0.12)
		var pulse := 0.0
		if boss:
			var kick := fmod(t, 0.5)
			pulse = sin(TAU*(55.0+40.0*exp(-kick*30.0))*kick)*exp(-kick*9.0)*0.5
		# Fade the loop edges so the seam is silent.
		var edge := minf(1.0, minf(t, MUSIC_SECONDS-t)/0.05)
		data.encode_s16(i*2, int(clampf((pad+bell+pulse)*edge, -1.0, 1.0)*9000))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MUSIC_RATE
	stream.data = data
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = frames
	return stream

func play_music(world: int, boss := false) -> void:
	var key := "%d:%s" % [world, boss]
	if not music_enabled:
		stop_music()
		theme_key = key
		return
	if theme_key == key and music.playing:
		return
	theme_key = key
	if not themes.has(key):
		themes[key] = make_theme(world, boss)
	music.stream = themes[key]
	music.play()

func stop_music() -> void:
	if music:
		music.stop()

func set_music(on: bool) -> void:
	music_enabled = on
	if not on:
		stop_music()

func play_note(which: String) -> void:
	if not enabled or voices.is_empty():
		return
	var player:=voices[channel]
	channel=(channel+1)%voices.size()
	player.stream=notes[which]
	player.play()

func _exit_tree() -> void:
	for player in voices:
		player.stop()
		player.stream=null
	if music:
		music.stop()
		music.stream=null
