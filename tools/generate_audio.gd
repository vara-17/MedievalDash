extends SceneTree

# Crea la música y los efectos de assets/audio/ a partir de texto, sin grabar
# nada: suma ondas que imitan un laúd, una flauta, campanas y tambores.
# Las melodías son propias del juego y están en tools/music_scores.json.
#
# Uso (desde la carpeta del proyecto):
#   /Applications/Godot.app/Contents/MacOS/Godot --headless --path . -s tools/generate_audio.gd
# Opciones (después de "--"):
#   --only=taberna,coin   solo esos archivos (por defecto, todo)
# Después, abre el proyecto en Godot (o usa --import) para que los importe.
#
# Formato de una canción en music_scores.json:
#   tempo    corcheas por minuto; "bar", corcheas por compás
#   form     orden en que suenan las partes; al acabar vuelve a empezar
#   parts    compases: [acorde, notas]. "D5*3" es un re de 3 corcheas; "." es silencio
#   melody   instrumento de la melodía: lute, flute o bell
#   pattern  acompañamiento, un número por corchea: 0 fundamental, 1 quinta,
#            2 octava, 3 tercera alta, 4 quinta alta; "." es silencio
#   bass     por corchea: r fundamental, f quinta
#   drum, tamb, anvil, clop   percusión: x fuerte, o suave

const SCORES_PATH := "res://tools/music_scores.json"
const MUSIC_DIR := "res://assets/audio/music/%s.wav"
const SFX_DIR := "res://assets/audio/sfx/%s.wav"
const RATE := 22050
const SEMITONES := {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
# Volumen medio al que se igualan todos, sin pasar del pico máximo.
const MUSIC_LEVEL := 0.1
const SFX_LEVEL := 0.18
const MAX_PEAK := 0.85
# Eco de sala: retrasos en muestras, cuánto se repite y cuánto se oye.
const ECHO_DELAYS := [1103, 1289, 1447, 1613]
const ECHO_FEEDBACK := 0.7
const ECHO_LEVEL := 0.10

var rng := RandomNumberGenerator.new()
var notes: Dictionary = {}


func _initialize() -> void:
	var only: PackedStringArray = []
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			only = arg.trim_prefix("--only=").split(",")
	var scores = JSON.parse_string(FileAccess.get_file_as_string(SCORES_PATH))
	if not scores is Dictionary:
		push_error("No se pudo leer %s" % SCORES_PATH)
		quit(1)
		return
	var ok := true
	for id: String in scores:
		if only.is_empty() or only.has(id):
			ok = _make_song(id, scores[id]) and ok
	var effects := _effects()
	for id: String in effects:
		if only.is_empty() or only.has(id):
			rng.seed = id.hash()
			_save(SFX_DIR % id, _normalized(effects[id].call(), SFX_LEVEL), false)
	quit(0 if ok else 1)


# --- Música ---

func _make_song(id: String, song: Dictionary) -> bool:
	rng.seed = id.hash()
	notes.clear()
	var bars: Array = []
	for part in song["form"]:
		bars.append_array(song["parts"][part])
	var per_bar := int(song["bar"])
	var step := 60.0 / float(song["tempo"]) * RATE
	var mix := PackedFloat32Array()
	mix.resize(roundi(step * per_bar * bars.size()))
	var pattern: PackedStringArray = str(song["pattern"]).split(" ")
	for b in bars.size():
		var chord := _chord(str(bars[b][0]))
		var at := b * per_bar
		var used := 0
		for token in str(bars[b][1]).split(" "):
			var length := int(token.get_slice("*", 1)) if token.contains("*") else 1
			if not token.begins_with("."):
				var gain := 0.62 if used == 0 else 0.52
				_add_note(mix, str(song["melody"]), _pitch(token.get_slice("*", 0)), length * step / RATE, roundi((at + used) * step), gain)
			used += length
		if used != per_bar or pattern.size() != per_bar:
			push_error("%s, compás %d: %d corcheas en vez de %d" % [id, b + 1, used, per_bar])
			return false
		for i in per_bar:
			var start := roundi((at + i) * step)
			if pattern[i] != ".":
				_add_note(mix, "lute", chord[int(pattern[i])], 1.0, start, 0.24 if i == 0 else 0.19)
			match _mark(song, "bass", i):
				"r": _add_note(mix, "bass", chord[0] - 12, 1.0, start, 0.42)
				"f": _add_note(mix, "bass", chord[1] - 12, 1.0, start, 0.34)
			for kind in ["drum", "tamb", "anvil", "clop"]:
				var mark := _mark(song, kind, i)
				if mark != ".":
					_add_note(mix, kind, 0, 0.0, start, {"drum": 0.5, "tamb": 0.10, "anvil": 0.05, "clop": 0.22}[kind] * (1.0 if mark == "x" else 0.55))
	_save(MUSIC_DIR % id, _normalized(_with_echo(mix), MUSIC_LEVEL), true)
	return true


func _mark(song: Dictionary, key: String, i: int) -> String:
	return str(song[key])[i] if song.has(key) else "."


# Número de nota (como en MIDI: 69 es la de 440 Hz) de "F#5", "Bb4"...
func _pitch(note: String) -> int:
	var semitone: int = SEMITONES[note[0]]
	if note.contains("#"):
		semitone += 1
	elif note.contains("b"):
		semitone -= 1
	return semitone + 12 * (int(note[-1]) + 1)


# Notas del acorde "Dm", "Bb"...: fundamental, quinta, octava, tercera y quinta altas.
func _chord(chord_name: String) -> Array[int]:
	var root := _pitch(chord_name.trim_suffix("m") + "3")
	if root >= 57:
		root -= 12
	var third := 3 if chord_name.ends_with("m") else 4
	return [root, root + 7, root + 12, root + 12 + third, root + 19]


# Suma una nota; lo que pasa del final sigue por el principio, para que la
# canción se repita sin corte. Cada nota distinta se calcula una sola vez.
func _add_note(mix: PackedFloat32Array, kind: String, pitch: int, seconds: float, start: int, gain: float) -> void:
	var key := "%s:%d:%.2f" % [kind, pitch, seconds]
	if not notes.has(key):
		notes[key] = _instrument(kind, 440.0 * pow(2.0, (pitch - 69) / 12.0), seconds)
	var sound: PackedFloat32Array = notes[key]
	var total := mix.size()
	var level := gain * rng.randf_range(0.92, 1.0)
	var at := start % total
	for v in sound:
		mix[at] += v * level
		at += 1
		if at == total:
			at = 0


func _with_echo(dry: PackedFloat32Array) -> PackedFloat32Array:
	var wet := dry.duplicate()
	var total := dry.size()
	for d: int in ECHO_DELAYS:
		var line := PackedFloat32Array()
		line.resize(d)
		var at := 0
		var soft := 0.0
		# Dos vueltas: la primera solo llena el eco, para que el principio ya lo tenga.
		for turn in 2:
			for i in total:
				var out := line[at]
				soft = soft * 0.45 + out * 0.55
				line[at] = dry[i] + soft * ECHO_FEEDBACK
				at += 1
				if at == d:
					at = 0
				if turn == 1:
					wet[i] += out * ECHO_LEVEL
	return wet


# --- Instrumentos ---

func _instrument(kind: String, freq: float, seconds: float) -> PackedFloat32Array:
	match kind:
		"flute": return _flute(freq, seconds)
		"bell": return _partials(1.6, [[freq, 0.7, 3.0], [freq * 2.0, 0.25, 4.5], [freq * 4.0, 0.12, 9.0]])
		"bass": return _partials(1.1, [[freq, 0.8, 3.0], [freq * 2.0, 0.3, 5.0], [freq * 3.0, 0.1, 7.0]])
		"drum": return _mixed([_sweep(120.0, 62.0, 0.28, 14.0), _noise(0.03, 90.0, 0.5)])
		"tamb": return _noise(0.12, 38.0, 0.0)
		"anvil": return _metal(0.5)
		"clop": return _partials(0.09, [[780.0, 0.7, 60.0], [1240.0, 0.3, 80.0]])
	return _lute(freq)


# Cuerda pulsada: los armónicos altos se apagan antes.
func _lute(freq: float) -> PackedFloat32Array:
	var parts: Array = []
	for k in range(1, 8):
		if freq * k < RATE * 0.45:
			parts.append([freq * k, sin(PI * k * 0.21) / k * 1.6, 2.4 + 1.3 * k])
	return _partials(1.5, parts)


# Nota sostenida con un poco de vibrato y de aire.
func _flute(freq: float, seconds: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int((seconds + 0.08) * RATE))
	var phase := 0.0
	for i in out.size():
		var t := i / float(RATE)
		var vibrato := 1.0 + 0.004 * sin(TAU * 5.0 * t) * clampf((t - 0.2) * 4.0, 0.0, 1.0)
		phase += TAU * freq * vibrato / RATE
		var env := minf(t / 0.045, 1.0) * clampf((seconds + 0.08 - t) / 0.12, 0.0, 1.0) * (0.8 + 0.2 * exp(-t * 4.0))
		out[i] = (sin(phase) * 0.62 + sin(phase * 2.0) * 0.16 + sin(phase * 3.0) * 0.07 + rng.randf_range(-0.012, 0.012)) * env
	return out


# Suma de tonos que se apagan: [frecuencia, volumen, rapidez con que se apaga].
func _partials(seconds: float, parts: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(seconds * RATE))
	for part in parts:
		var w: float = TAU * float(part[0]) / RATE
		var decay := exp(-float(part[2]) / RATE)
		var env := float(part[1])
		for i in out.size():
			out[i] += sin(w * i) * env
			env *= decay
	return _faded(out)


func _metal(seconds: float) -> PackedFloat32Array:
	return _partials(seconds, [[1650.0, 0.5, 9.0], [2480.0, 0.4, 11.0], [3890.0, 0.35, 15.0], [5310.0, 0.2, 22.0], [820.0, 0.2, 18.0]])


# Tono que va de una frecuencia a otra.
func _sweep(from: float, to: float, seconds: float, decay: float, harsh: float = 0.0) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(seconds * RATE))
	var phase := 0.0
	for i in out.size():
		var t := i / float(RATE)
		phase += TAU * lerpf(from, to, t / seconds) / RATE
		out[i] = (sin(phase) + harsh * (sin(phase * 2.0) * 0.5 + sin(phase * 3.0) * 0.4 + sin(phase * 4.0) * 0.25)) * exp(-t * decay)
	return _faded(out)


# Ruido que se apaga; "soft" cerca de 1 lo hace más grave.
func _noise(seconds: float, decay: float, soft: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(seconds * RATE))
	var low := 0.0
	var before := 0.0
	for i in out.size():
		var v := rng.randf_range(-1.0, 1.0)
		low = low * soft + v * (1.0 - soft)
		out[i] = (low if soft > 0.0 else (v - before) * 0.5) * exp(-i / float(RATE) * decay)
		before = v
	return _faded(out)


# Entrada y salida suaves, para que no haga "clic".
func _faded(sound: PackedFloat32Array) -> PackedFloat32Array:
	var size := sound.size()
	for i in mini(40, size):
		sound[i] *= i / 40.0
	for i in mini(200, size):
		sound[size - 1 - i] *= i / 200.0
	return sound


# Junta sonidos. Cada uno es un sonido, o [sonido, segundo en que empieza, volumen].
func _mixed(sounds: Array) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for entry in sounds:
		var sound: PackedFloat32Array = entry[0] if entry is Array else entry
		var start := int(float(entry[1]) * RATE) if entry is Array else 0
		var gain := float(entry[2]) if entry is Array else 1.0
		if out.size() < start + sound.size():
			out.resize(start + sound.size())
		for i in sound.size():
			out[start + i] += sound[i] * gain
	return out


# --- Efectos ---

# Melodía corta: notas separadas "gap" segundos.
func _tune(kind: String, names: String, gap: float, last: float = 0.5) -> PackedFloat32Array:
	var sounds: Array = []
	var list := names.split(" ")
	for i in list.size():
		var seconds := last if i == list.size() - 1 else gap
		sounds.append([_instrument(kind, 440.0 * pow(2.0, (_pitch(list[i]) - 69) / 12.0), seconds), i * gap, 0.6])
	return _mixed(sounds)


func _cut(sound: PackedFloat32Array, seconds: float) -> PackedFloat32Array:
	return _faded(sound.slice(0, int(seconds * RATE)))


func _effects() -> Dictionary:
	return {
		# Interfaz
		"click": func() -> PackedFloat32Array: return _partials(0.1, [[420.0, 0.8, 45.0], [910.0, 0.3, 70.0]]),
		"tap": func() -> PackedFloat32Array: return _partials(0.05, [[640.0, 0.8, 90.0], [1300.0, 0.2, 120.0]]),
		"denied": func() -> PackedFloat32Array: return _mixed([_sweep(170.0, 120.0, 0.14, 12.0, 0.4), [_sweep(140.0, 95.0, 0.2, 10.0, 0.4), 0.15, 1.0]]),
		"energy": func() -> PackedFloat32Array: return _tune("bell", "D5 F#5 A5 D6", 0.08),
		# Clientes
		"select": func() -> PackedFloat32Array: return _cut(_tune("lute", "A5", 0.1), 0.35),
		"seat": func() -> PackedFloat32Array: return _cut(_tune("lute", "D5 A5", 0.07), 0.45),
		"call": func() -> PackedFloat32Array: return _cut(_tune("flute", "G5 C6", 0.09, 0.12), 0.32),
		"coin": func() -> PackedFloat32Array: return _mixed([
			_partials(0.12, [[2093.0, 0.5, 30.0], [3350.0, 0.3, 40.0]]),
			[_partials(0.45, [[2637.0, 0.6, 11.0], [4220.0, 0.3, 16.0], [6100.0, 0.12, 25.0]]), 0.06, 1.0]]),
		"angry": func() -> PackedFloat32Array: return _mixed([_sweep(260.0, 200.0, 0.16, 5.0, 0.8), [_sweep(215.0, 120.0, 0.34, 5.0, 0.8), 0.17, 1.0]]),
		# Trabajo
		"order": func() -> PackedFloat32Array: return _cut(_tune("lute", "G5 B5", 0.08), 0.4),
		"pickup": func() -> PackedFloat32Array: return _sweep(380.0, 760.0, 0.09, 14.0),
		"serve": func() -> PackedFloat32Array: return _mixed([_sweep(210.0, 130.0, 0.12, 22.0), [_cut(_tune("lute", "C6", 0.1), 0.3), 0.03, 0.7]]),
		"ready": func() -> PackedFloat32Array: return _partials(0.9, [[1318.5, 0.6, 5.0], [2637.0, 0.3, 7.0], [3955.0, 0.15, 12.0]]),
		"anvil": func() -> PackedFloat32Array: return _mixed([_metal(0.6), [_metal(0.6), 0.2, 0.6]]),
		"work": func() -> PackedFloat32Array: return _mixed([_noise(0.2, 12.0, 0.55), [_noise(0.24, 11.0, 0.65), 0.2, 1.0]]),
		"splash": func() -> PackedFloat32Array: return _mixed([_sweep(300.0, 900.0, 0.08, 18.0), [_sweep(420.0, 1150.0, 0.07, 20.0), 0.07, 0.6], [_noise(0.18, 22.0, 0.6), 0.0, 0.35]]),
		"burnt": func() -> PackedFloat32Array: return _mixed([_noise(0.7, 5.0, 0.3), [_sweep(240.0, 110.0, 0.4, 6.0, 0.6), 0.05, 0.5]]),
		# Nivel
		"tick": func() -> PackedFloat32Array: return _partials(0.05, [[1050.0, 0.8, 85.0], [2100.0, 0.2, 120.0]]),
		"star": func() -> PackedFloat32Array: return _partials(0.9, [[1046.5, 0.6, 5.0], [2093.0, 0.3, 6.5], [4186.0, 0.12, 12.0]]),
		"win": func() -> PackedFloat32Array: return _mixed([_tune("flute", "G4 C5 E5 G5", 0.13, 0.7), [_tune("lute", "C4 E4 G4 C5", 0.13), 0.0, 0.8], [_instrument("drum", 0.0, 0.0), 0.0, 0.6], [_instrument("drum", 0.0, 0.0), 0.39, 0.8]]),
		"lose": func() -> PackedFloat32Array: return _mixed([_tune("flute", "E5 D5 C5 A4", 0.24, 0.7), [_tune("lute", "A3 E3", 0.48), 0.0, 0.7]]),
	}


# --- Archivos ---

func _normalized(sound: PackedFloat32Array, level: float) -> PackedFloat32Array:
	var top := 0.0001
	var power := 0.0
	for v in sound:
		top = maxf(top, absf(v))
		power += v * v
	var average := maxf(sqrt(power / sound.size()), 0.0001)
	var gain := minf(level / average, MAX_PEAK / top)
	for i in sound.size():
		sound[i] *= gain
	return sound


# WAV mono de 16 bits. Con "loop" se marca para repetirse entero (bloque "smpl"),
# que Godot detecta al importarlo.
func _save(path: String, sound: PackedFloat32Array, loop: bool) -> void:
	var data := PackedByteArray()
	data.resize(sound.size() * 2)
	for i in sound.size():
		data.encode_s16(i * 2, roundi(clampf(sound[i], -1.0, 1.0) * 32767.0))
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_error("No se pudo escribir %s" % path)
		return
	file.store_buffer("RIFF".to_ascii_buffer())
	file.store_32(36 + data.size() + (68 if loop else 0))
	file.store_buffer("WAVEfmt ".to_ascii_buffer())
	file.store_32(16)
	file.store_16(1)
	file.store_16(1)
	file.store_32(RATE)
	file.store_32(RATE * 2)
	file.store_16(2)
	file.store_16(16)
	if loop:
		file.store_buffer("smpl".to_ascii_buffer())
		file.store_32(60)
		for v: int in [0, 0, roundi(1e9 / RATE), 60, 0, 0, 0, 1, 0, 0, 0, 0, sound.size() - 1, 0, 0]:
			file.store_32(v)
	file.store_buffer("data".to_ascii_buffer())
	file.store_32(data.size())
	file.store_buffer(data)
	print("%s  %.1f s" % [path, sound.size() / float(RATE)])
