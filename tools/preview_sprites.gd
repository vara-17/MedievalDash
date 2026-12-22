extends SceneTree

# Guarda los sprites de scripts/art/sprite_data.gd como PNG ampliados, para
# verlos sin abrir el juego. El fondo es a cuadros para que se note lo
# transparente; la letra X (tinte) se pinta con el color de --tint.
#
# Uso (desde la carpeta del proyecto):
#   /Applications/Godot.app/Contents/MacOS/Godot --headless --path . -s tools/preview_sprites.gd -- --sprite=customer
# Opciones (después de "--"):
#   --sprite=a,b      solo esos sprites (por defecto, todos)
#   --scale=8         píxeles de pantalla por píxel del sprite (por defecto 8)
#   --tint=e07a2f     color de la X en hexadecimal (por defecto un rojo suave)
#   --out=carpeta     dónde guardar, ruta absoluta o res://... (por defecto .godot/sprite_preview, que no va a git)
#   --sheet           además, una hoja con todos juntos (sheet.png)
const SHEET_COLUMNS := 8
const SHEET_GAP := 4
const CHECKER_A := Color("d8d8de")
const CHECKER_B := Color("b8b8c2")

var scale_factor := 8
var tint := Color.from_hsv(0.0, 0.5, 1.0)
var out_dir := "res://.godot/sprite_preview"
var only: PackedStringArray = []
var sheet := false


func _initialize() -> void:
	_read_args()
	var names := _sprite_names()
	if not only.is_empty():
		names = only
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	var images: Array[Image] = []
	for sprite_name in names:
		var img := _render(sprite_name, scale_factor)
		if img == null:
			continue
		var path := ProjectSettings.globalize_path(out_dir.path_join(sprite_name + ".png"))
		img.save_png(path)
		print("%s  %dx%d  %s" % [sprite_name, floori(img.get_width() / float(scale_factor)), floori(img.get_height() / float(scale_factor)), path])
		images.append(_render(sprite_name, 4))
	if sheet and not images.is_empty():
		var path := ProjectSettings.globalize_path(out_dir.path_join("sheet.png"))
		_make_sheet(images).save_png(path)
		print("hoja (%d por fila, en el orden de arriba): %s" % [SHEET_COLUMNS, path])
	quit()


func _read_args() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--sprite="):
			only = arg.trim_prefix("--sprite=").split(",", false)
		elif arg.begins_with("--scale="):
			scale_factor = maxi(1, int(arg.trim_prefix("--scale=")))
		elif arg.begins_with("--tint="):
			tint = Color(arg.trim_prefix("--tint="))
		elif arg.begins_with("--out="):
			out_dir = arg.trim_prefix("--out=")
		elif arg == "--sheet":
			sheet = true


# Nombres de los sprites, leídos de los casos del match de SpriteData.rows().
func _sprite_names() -> PackedStringArray:
	var names: PackedStringArray = []
	var source := FileAccess.get_file_as_string("res://scripts/art/sprite_data.gd")
	var regex := RegEx.create_from_string("(?m)^\\t\\t\"([a-z0-9_]+)\":")
	for m in regex.search_all(source):
		names.append(m.get_string(1))
	return names


func _render(sprite_name: String, factor: int) -> Image:
	var rows: Array = SpriteData.rows(sprite_name)
	if rows.is_empty():
		push_error("Sprite no encontrado: %s" % sprite_name)
		return null
	var w := 0
	for r in rows:
		w = maxi(w, String(r).length())
	var h := rows.size()
	var img := Image.create(w * factor, h * factor, false, Image.FORMAT_RGBA8)
	for y in h:
		var row: String = rows[y]
		if row.length() != w:
			push_warning("Sprite '%s' fila %d: mide %d y debería medir %d" % [sprite_name, y, row.length(), w])
		for x in w:
			var ch := row[x] if x < row.length() else "."
			var color: Color = CHECKER_A if (x + y) % 2 == 0 else CHECKER_B
			if ch == "X":
				color = tint
			elif SpriteFactory.PALETTE.has(ch):
				color = SpriteFactory.PALETTE[ch]
			elif ch != ".":
				push_warning("Sprite '%s': letra desconocida '%s'" % [sprite_name, ch])
			img.fill_rect(Rect2i(x * factor, y * factor, factor, factor), color)
	return img


func _make_sheet(images: Array[Image]) -> Image:
	var cell := 0
	for img in images:
		cell = maxi(cell, maxi(img.get_width(), img.get_height()))
	var cols := mini(SHEET_COLUMNS, images.size())
	var rows := ceili(images.size() / float(cols))
	var step := cell + SHEET_GAP
	var out := Image.create(cols * step + SHEET_GAP, rows * step + SHEET_GAP, false, Image.FORMAT_RGBA8)
	out.fill(SpriteFactory.PALETTE["K"])
	for i in images.size():
		var img := images[i]
		var at := Vector2i(SHEET_GAP + (i % cols) * step, SHEET_GAP + floori(i / float(cols)) * step)
		out.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), at)
	return out
