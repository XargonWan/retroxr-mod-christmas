extends RefCounted

# Original four-note chime, synthesized once. No external samples or imports.
static var sound: AudioStreamWAV

static func play(box: Node3D) -> void:
	if not sound:
		const RATE := 24000
		var bytes := PackedByteArray()
		bytes.resize(RATE*2)
		for i in RATE:
			var sample := 0.0
			for j in 4:
				var t := float(i)/RATE - j*.078
				if t < 0:
					break
				var phase: float = TAU * [1046.5,1318.51,1567.98,2093.0][j] * t
				sample += (sin(phase)+.28*sin(phase*2.013))*minf(1,t*250)*exp(-9*t)
			bytes.encode_s16(i*2,roundi(sample*10500))
		sound = AudioStreamWAV.new()
		sound.mix_rate = RATE
		sound.format = AudioStreamWAV.FORMAT_16_BITS
		sound.data = bytes
	var player := AudioStreamPlayer3D.new()
	player.stream = sound
	player.volume_db = -9
	player.max_distance = 6
	box.add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
