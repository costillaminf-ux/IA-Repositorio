class_name ProceduralAudio
extends Node

func generate_sfx(sfx_type: String, params: Dictionary) -> AudioStream:
	match sfx_type:
		"beep":
			return _generate_beep(
				params.get("dur", 0.1),
				params.get("freq", 440),
				params.get("vol", 0.3)
			)
		"sweep":
			return _generate_sweep(
				params.get("dur", 0.3),
				params.get("freq_start", 200),
				params.get("freq_end", 800),
				params.get("vol", 0.3)
			)
		"noise":
			return _generate_noise(
				params.get("dur", 0.3),
				params.get("vol", 0.3)
			)
		"tone":
			return _generate_tone(
				params.get("dur", 1.0),
				params.get("freq", 440),
				params.get("vol", 0.3),
				params.get("harmonics", true)
			)
	return _generate_beep(0.1, 440, 0.3)

func generate_beep(duration: float, frequency: float, volume: float) -> AudioStream:
	return _generate_beep(duration, frequency, volume)

func generate_ambient_track(duration: float, base_freq: float, is_combat: bool = false) -> AudioStream:
	return _generate_ambient(duration, base_freq, is_combat)

func _generate_beep(duration: float, frequency: float, volume: float) -> AudioStream:
	var sample_rate = 22050
	var frames = int(sample_rate * duration)
	var data = PackedFloat32Array()
	data.resize(frames)
	
	var envelope = _get_envelope(frames, 0.05, 0.1, 0.5, 0.85)
	
	for i in range(frames):
		var t = float(i) / sample_rate
		var sample = sin(2.0 * PI * frequency * t)
		
		# Apply envelope
		sample *= envelope[i]
		
		# Apply volume with click filter
		var click_filter = 1.0 - exp(-i * 5.0 / sample_rate)
		sample *= click_filter * volume
		
		data[i] = clamp(sample, -1.0, 1.0)
	
	return _create_stream(data, sample_rate)

func _generate_sweep(duration: float, freq_start: float, freq_end: float, volume: float) -> AudioStream:
	var sample_rate = 22050
	var frames = int(sample_rate * duration)
	var data = PackedFloat32Array()
	data.resize(frames)
	
	var envelope = _get_envelope(frames, 0.05, 0.1, 0.5, 0.9)
	
	for i in range(frames):
		var t = float(i) / sample_rate
		var progress = float(i) / frames
		var freq = lerp(freq_start, freq_end, progress)
		var sample = sin(2.0 * PI * freq * t)
		
		sample *= envelope[i]
		var click_filter = 1.0 - exp(-i * 5.0 / sample_rate)
		sample *= click_filter * volume
		
		data[i] = clamp(sample, -1.0, 1.0)
	
	return _create_stream(data, sample_rate)

func _generate_noise(duration: float, volume: float) -> AudioStream:
	var sample_rate = 11025
	var frames = int(sample_rate * duration)
	var data = PackedFloat32Array()
	data.resize(frames)
	
	var envelope = _get_envelope(frames, 0.02, 0.05, 0.3, 0.9)
	
	for i in range(frames):
		var sample = randf_range(-1.0, 1.0)
		sample *= envelope[i]
		sample *= volume
		data[i] = clamp(sample * 0.3, -1.0, 1.0)
	
	return _create_stream(data, sample_rate)

func _generate_tone(duration: float, frequency: float, volume: float, harmonics: bool) -> AudioStream:
	var sample_rate = 22050
	var frames = int(sample_rate * duration)
	var data = PackedFloat32Array()
	data.resize(frames)
	
	var envelope = _get_envelope(frames, 0.1, 0.2, 0.4, 0.7)
	
	for i in range(frames):
		var t = float(i) / sample_rate
		var sample = sin(2.0 * PI * frequency * t)
		
		if harmonics:
			sample += 0.5 * sin(2.0 * PI * frequency * 2.0 * t)
			sample += 0.25 * sin(2.0 * PI * frequency * 3.0 * t)
			sample += 0.125 * sin(2.0 * PI * frequency * 4.0 * t)
			sample /= 1.875
		
		sample *= envelope[i]
		var click_filter = 1.0 - exp(-i * 10.0 / sample_rate)
		sample *= click_filter * volume
		
		data[i] = clamp(sample, -1.0, 1.0)
	
	return _create_stream(data, sample_rate)

func _generate_ambient(duration: float, base_freq: float, is_combat: bool) -> AudioStream:
	var sample_rate = 11025
	var frames = int(sample_rate * duration)
	var data = PackedFloat32Array()
	data.resize(frames)
	
	var envelope = _get_envelope(frames, 0.05, 0.1, 0.1, 0.95)
	
	for i in range(frames):
		var t = float(i) / sample_rate
		var progress = float(i) / frames
		
		# Multiple layers for richness
		var layer1 = sin(2.0 * PI * base_freq * t)
		var layer2 = 0.4 * sin(2.0 * PI * base_freq * 0.5 * t + 0.5)
		var layer3 = 0.2 * sin(2.0 * PI * base_freq * 1.5 * t * (1.0 + 0.05 * sin(t * 0.5)))
		
		# Slow modulation
		var mod = 1.0 + 0.1 * sin(t * 0.2)
		var sample = (layer1 * 0.5 + layer2 + layer3) * mod
		
		if is_combat:
			var tension = 1.0 + 0.3 * sin(t * 1.5)
			sample *= tension
		
		# Noise for texture
		sample += randf_range(-0.03, 0.03)
		
		sample *= envelope[i]
		sample *= 0.15
		
		data[i] = clamp(sample, -1.0, 1.0)
	
	return _create_stream(data, sample_rate)

func _get_envelope(frames: int, attack_pct: float, decay_pct: float, sustain_pct: float, release_pct: float) -> PackedFloat32Array:
	var envelope = PackedFloat32Array()
	envelope.resize(frames)
	
	var attack_frames = int(frames * attack_pct)
	var decay_frames = int(frames * decay_pct)
	var sustain_frames = int(frames * sustain_pct)
	var release_start = frames - int(frames * release_pct)
	
	for i in range(frames):
		if i < attack_frames:
			envelope[i] = float(i) / attack_frames
		elif i < attack_frames + decay_frames:
			var decay_progress = float(i - attack_frames) / decay_frames
			envelope[i] = 1.0 - decay_progress * 0.5
		elif i < release_start:
			envelope[i] = 0.5
		else:
			var release_progress = float(i - release_start) / (frames - release_start)
			envelope[i] = 0.5 * (1.0 - release_progress)
	
	return envelope

func _create_stream(data: PackedFloat32Array, sample_rate: int) -> AudioStream:
	var stream = AudioStreamGenerator.new()
	stream.mix_rate = sample_rate
	stream.buffer_length = float(data.size()) / float(sample_rate) + 0.1
	
	var playback = AudioStreamGeneratorPlayback.new()
	var frames_to_fill = int(stream.buffer_length * sample_rate)
	var buffer = PackedVector2Array()
	buffer.resize(frames_to_fill)
	
	for i in range(min(data.size(), frames_to_fill)):
		buffer[i] = Vector2(data[i], data[i])
	
	for i in range(data.size(), frames_to_fill):
		buffer[i] = Vector2(0, 0)
	
	return stream
