class_name Ground
## Ask the valley about any spot: how high, how wet, what is underfoot. Works without any scene loaded.
## The files are made by tools/valley.py. x east, z south, metres, the middle of the map is 0,0.

const SIZE := 2048
static var heights: PackedFloat32Array = _unpack()
static var kinds: Image = _picture("res://art/ground/kinds.png")   ## r field, g road 1 or footpath .5, b forest, a snow
static var river: Image = _picture("res://art/ground/river.png")   ## r gravel, g water depth / 4 m, b white water
static var world: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json"))

static var snow_lies := func(x: float, z: float) -> bool: return kind(x, z).a > 0.5          ## season.gd puts its own here; naming Season would load it before the valley

## height.bin is 17 MB, height_packed.bin 5: how high each row begins, and then only how the slope changes from metre to metre, in steps of a millimetre.
## Threads of its own: this may run on a loading thread, and one that waits for its own pool could wait for ever.
static func _unpack() -> PackedFloat32Array:
	var all := FileAccess.get_file_as_bytes("res://art/ground/height_packed.bin").decompress(SIZE * 4 + SIZE * SIZE * 2, FileAccess.COMPRESSION_DEFLATE)
	var workers: Array[Thread] = []; var count := clampi(OS.get_processor_count(), 1, 8)
	for n in count: workers.append(Thread.new()); workers[n].start(_rows.bind(all, n * SIZE / count, (n + 1) * SIZE / count))
	var out := PackedFloat32Array()
	for worker in workers: out.append_array(worker.wait_to_finish())
	return out

static func _rows(all: PackedByteArray, from: int, to: int) -> PackedFloat32Array:
	var out := PackedFloat32Array(); out.resize((to - from) * SIZE)
	var k := 0; var low := SIZE * 4 + from * SIZE; var high := low + SIZE * SIZE
	for row in range(from, to):
		var h := all.decode_s32(row * 4); var slope := 0
		for x in SIZE:
			slope += all[low] + (all[high] << 8) - 32768; h += slope; out[k] = h / 1024.0
			k += 1; low += 1; high += 1
	return out

static func _picture(path: String) -> Image:
	var file := load(path)
	var image: Image = file if file is Image else (file as Texture2D).get_image()
	if image.is_compressed():
		image.decompress()
	return image

static func height(x: float, z: float) -> float:
	var u := clampf(x + SIZE / 2.0, 0.0, SIZE - 1.001)
	var v := clampf(z + SIZE / 2.0, 0.0, SIZE - 1.001)
	var i := int(u)
	var j := int(v)
	var k := j * SIZE + i
	return lerpf(lerpf(heights[k], heights[k + 1], u - i), lerpf(heights[k + SIZE], heights[k + SIZE + 1], u - i), v - j)

static func on(x: float, z: float) -> Vector3:
	return Vector3(x, height(x, z), z)

static func normal(x: float, z: float) -> Vector3:
	return Vector3(height(x - 1, z) - height(x + 1, z), 2.0, height(x, z - 1) - height(x, z + 1)).normalized()

static func _at(image: Image, x: float, z: float) -> Color:
	return image.get_pixel(clampi(int(x) + SIZE / 2, 0, SIZE - 1), clampi(int(z) + SIZE / 2, 0, SIZE - 1))

static func kind(x: float, z: float) -> Color:
	return _at(kinds, x, z)

static func water_depth(x: float, z: float) -> float:
	var pond: Array = world.pond
	var p := Vector2((x - pond[0]) / pond[3], (z - pond[2]) / pond[4]).length()
	return maxf(_at(river, x, z).g * 4.0, pond[1] - height(x, z) if p < 1.2 else 0.0)

## What footsteps and tyres sound like here: water, snow, dirt, stone, gravel, mud, leaves, grass.
static func surface(x: float, z: float) -> String:
	var k := kind(x, z)
	if water_depth(x, z) > 0.05: return "water"
	if k.g > 0.7: return "dirt"
	if k.g > 0.25: return "stone"
	if _at(river, x, z).r > 0.5: return "gravel"
	if snow_lies.call(x, z): return "snow"
	if k.r > 0.5: return "mud"
	return "leaves" if k.b > 0.5 else "grass"
