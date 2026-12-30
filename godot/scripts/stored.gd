class_name Stored extends RefCounted
## The ground of a course as a file: heights, and how far everything is, packed without loss into about a third of what plain ZSTD makes of it.
## The numbers are rounded to steps (tools/bake.gd). With so much added that all of them lie between two powers of two, the bytes of a float count those steps evenly,
## and a lossless picture with a dot for each float packs that very well. Pictures and Transform3D do the work, as a loop over millions of numbers would keep you waiting.
const SIGN := 0x57464647
const HIGH := 1536.0 ## added to heights: from -512 to 512 will do
const FAR := 160.0 ## and to distances: from -32 to 96

static func write(path: String, w: int, h: int, grid: PackedFloat32Array, field: PackedFloat32Array, paths: Array) -> void:
	ProjectSettings.set_setting("rendering/textures/webp_compression/compression_method", 6); ProjectSettings.set_setting("rendering/textures/webp_compression/lossless_compression_factor", 100.0)
	var n := w * h
	var one := PackedFloat32Array(); one.resize(n)
	for i in n: one[i] = grid[i] + HIGH
	var four := PackedFloat32Array(); four.resize(n * 4) # one kind of distance after the other
	for k in 4: for i in n: four[k * n + i] = field[i * 4 + k] + FAR
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_32(SIGN)
	for q: Array in [[one, h], [four, h * 4]]:
		var b := Image.create_from_data(w, q[1], false, Image.FORMAT_RGBA8, q[0].to_byte_array()).save_webp_to_buffer(false)
		f.store_32(b.size()); f.store_buffer(b)
	f.store_32(paths.size())
	for p in paths: f.store_var(p)
	f.close()

## grid, field and paths. Older files, and the first course, whose numbers are not rounded, are plain.
static func read(path: String, w: int, h: int) -> Dictionary:
	var n := w * h
	var f := FileAccess.open(path, FileAccess.READ)
	var out := {paths = []}
	if f.get_32() == SIGN:
		out.grid = _less(_floats(f), n, HIGH)
		var rows := Image.create_from_data(n, 4, false, Image.FORMAT_RF, _floats(f)) # four long rows, turned into four columns
		rows.rotate_90(CLOCKWISE); rows.flip_x()
		out.field = _less(rows.get_data(), n * 4, FAR)
	else:
		f = FileAccess.open_compressed(path, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
		out.grid = f.get_buffer(n * 4).to_float32_array()
		out.field = f.get_buffer(n * 16).to_float32_array()
	for i in f.get_32(): out.paths.append(f.get_var())
	return out

static func _floats(f: FileAccess) -> PackedByteArray:
	var img := Image.new()
	img.load_webp_from_buffer(f.get_buffer(f.get_32()))
	if img.get_format() != Image.FORMAT_RGBA8: img.convert(Image.FORMAT_RGBA8)
	return img.get_data()

static func _less(b: PackedByteArray, n: int, by: float) -> PackedFloat32Array:
	b.resize(ceili(n / 3.0) * 12)
	var out := (Transform3D(Basis.IDENTITY, Vector3.ONE * -by) * b.to_vector3_array()).to_byte_array().to_float32_array()
	out.resize(n)
	return out
