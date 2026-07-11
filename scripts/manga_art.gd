class_name MangaArt
extends RefCounted

## Procedural color-manga / Option D shonen skin sprites for 3D albedo + billboards.

const INK := Color(0.05, 0.03, 0.08, 1.0)
const PAPER := Color(0, 0, 0, 0)


static func spider_skin_texture() -> ImageTexture:
	## Seamless-ish painted skin used as albedo on the Quaternius mesh (Option D).
	var img := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.14, 0.05, 0.22, 1.0))
	for y in 256:
		for x in 256:
			var u := float(x) / 255.0
			var v := float(y) / 255.0
			var n := _noise(u * 7.0, v * 7.0)
			var blot := _noise(u * 3.0 + 2.0, v * 3.0 - 1.0)
			var base := Color(0.16, 0.06, 0.26).lerp(Color(0.28, 0.1, 0.4), blot)
			# Magenta highlight streaks (lit comic paint).
			var hi := smoothstep(0.55, 0.9, u * 0.6 + (1.0 - v) * 0.7 + n * 0.2)
			base = base.lerp(Color(0.85, 0.35, 0.95), hi * 0.55)
			# Purple shadow pockets.
			var sh := smoothstep(0.45, 0.85, (1.0 - u) * 0.5 + v * 0.5 + n * 0.15)
			base = base.lerp(Color(0.08, 0.02, 0.14), sh * 0.5)
			# Manga hatch in darker zones.
			if sh > 0.35 and int((x + y) / 3) % 2 == 0:
				base = base.darkened(0.18)
			# Speckle
			if n > 0.82:
				base = base.lightened(0.08)
			img.set_pixel(x, y, base)
	# Accent “eye paint” blobs (red-orange) in UV corners for accent materials to sample.
	_fill_ellipse(img, 48, 48, 18, 14, Color(1.0, 0.25, 0.12, 1.0))
	_fill_ellipse(img, 48, 48, 8, 6, Color(1.0, 0.55, 0.2, 1.0))
	_stroke_ellipse(img, 48, 48, 18, 14, INK, 2)
	return ImageTexture.create_from_image(img)


static func spider_texture(pose: String, frame: int = 0, evolved: bool = false) -> ImageTexture:
	var img := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	img.fill(PAPER)
	_draw_spider_d(img, pose, frame, evolved)
	return ImageTexture.create_from_image(img)


static func enemy_texture(frame: int = 0) -> ImageTexture:
	var img := Image.create(80, 80, false, Image.FORMAT_RGBA8)
	img.fill(PAPER)
	_draw_enemy(img, frame)
	return ImageTexture.create_from_image(img)


static func _draw_spider_d(img: Image, pose: String, frame: int, evolved: bool) -> void:
	var body := Color(0.2, 0.08, 0.28) if not evolved else Color(0.16, 0.04, 0.26)
	var shade := Color(0.1, 0.03, 0.18)
	var lit := Color(0.88, 0.38, 0.98)
	var eye := Color(1.0, 0.28, 0.1)

	var bob := 0
	var lean := 0
	match pose:
		"idle":
			bob = 1 if (frame % 2) == 1 else 0
		"walk":
			bob = 1 if (frame % 2) == 0 else -1
		"attack":
			lean = -8
		"jump":
			bob = -3

	var cx := 64 + lean
	var cy := 70 + bob

	var leg_phase := frame % 4
	for i in 8:
		var side := -1 if i < 4 else 1
		var idx := i % 4
		var base_ang := deg_to_rad(-35.0 - idx * 28.0)
		var swing := 0.0
		if pose == "walk":
			swing = deg_to_rad(14.0) * (1.0 if ((idx + leg_phase) % 2) == 0 else -1.0)
		var ang := base_ang + swing
		var root := Vector2(cx + side * 12, cy - 2)
		var mid := root + Vector2(cos(ang) * side * 20, sin(ang) * 12)
		var tip := mid + Vector2(cos(ang + 0.55) * side * 16, sin(ang + 0.55) * 18)
		_stroke_polyline(img, [root, mid, tip], INK, 6)
		_stroke_polyline(img, [root, mid, tip], lit.lerp(body, 0.35), 3)
		_stroke_polyline(img, [root, mid], shade, 2)

	_fill_ellipse(img, cx, cy + 10, 28, 22, shade)
	_fill_ellipse(img, cx - 3, cy + 6, 24, 18, body)
	_fill_ellipse(img, cx + 6, cy + 2, 14, 10, lit)
	# Hatch on shade side
	for hy in range(cy - 4, cy + 28, 3):
		_stroke_polyline(img, [Vector2(cx - 22, hy), Vector2(cx - 6, hy + 2)], Color(0.05, 0.02, 0.1, 0.7), 1)
	_stroke_ellipse(img, cx, cy + 10, 28, 22, INK, 4)

	_fill_ellipse(img, cx - 18, cy - 8, 16, 14, shade)
	_fill_ellipse(img, cx - 20, cy - 10, 14, 12, body)
	_fill_ellipse(img, cx - 14, cy - 14, 6, 4, lit)
	_stroke_ellipse(img, cx - 18, cy - 8, 16, 14, INK, 4)

	# Eyes
	for ox in [-26, -18, -10, -4]:
		_fill_ellipse(img, cx + ox, cy - 10, 4, 5, eye)
		_fill_ellipse(img, cx + ox, cy - 11, 2, 2, Color(1.0, 0.7, 0.3))
		_stroke_ellipse(img, cx + ox, cy - 10, 4, 5, INK, 2)

	# Spec star on head
	_put_pixel(img, cx - 16, cy - 16, Color.WHITE)
	_put_pixel(img, cx - 15, cy - 16, Color.WHITE)
	_put_pixel(img, cx - 16, cy - 15, Color.WHITE)
	_put_pixel(img, cx - 16, cy - 17, Color.WHITE)


static func _draw_enemy(img: Image, frame: int) -> void:
	var body := Color(0.42, 0.16, 0.62)
	var shade := Color(0.18, 0.05, 0.32)
	var bounce := 1 if (frame % 2) == 1 else 0
	var cx := 40
	var cy := 42 - bounce
	_fill_ellipse(img, 40, 68, 18, 5, Color(0.08, 0.05, 0.12, 0.35))
	_fill_ellipse(img, cx, cy + 2, 26, 24, shade)
	_fill_ellipse(img, cx - 2, cy, 22, 20, body)
	_fill_ellipse(img, cx + 4, cy - 4, 10, 8, Color(0.85, 0.4, 1.0))
	_stroke_ellipse(img, cx, cy + 2, 26, 24, INK, 3)
	_fill_ellipse(img, cx - 8, cy, 4, 5, Color.WHITE)
	_fill_ellipse(img, cx + 8, cy, 4, 5, Color.WHITE)
	_fill_ellipse(img, cx - 7, cy + 1, 2, 3, Color(0.95, 0.2, 0.35))
	_fill_ellipse(img, cx + 9, cy + 1, 2, 3, Color(0.95, 0.2, 0.35))


static func _noise(x: float, y: float) -> float:
	var n := sin(Vector2(x, y).dot(Vector2(12.9898, 78.233))) * 43758.5453
	return n - floorf(n)


static func _put_pixel(img: Image, x: int, y: int, color: Color) -> void:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return
	img.set_pixel(x, y, color)


static func _blend(img: Image, x: int, y: int, color: Color) -> void:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return
	if color.a >= 0.99:
		img.set_pixel(x, y, color)
		return
	var dst := img.get_pixel(x, y)
	var a := color.a
	img.set_pixel(x, y, Color(
		lerpf(dst.r, color.r, a),
		lerpf(dst.g, color.g, a),
		lerpf(dst.b, color.b, a),
		clampf(dst.a + a, 0.0, 1.0)
	))


static func _fill_ellipse(img: Image, cx: int, cy: int, rx: int, ry: int, color: Color) -> void:
	for y in range(cy - ry, cy + ry + 1):
		for x in range(cx - rx, cx + rx + 1):
			var nx := float(x - cx) / float(maxi(rx, 1))
			var ny := float(y - cy) / float(maxi(ry, 1))
			if nx * nx + ny * ny <= 1.0:
				_blend(img, x, y, color)


static func _stroke_ellipse(img: Image, cx: int, cy: int, rx: int, ry: int, color: Color, thickness: int) -> void:
	var t2 := thickness * thickness
	for y in range(cy - ry - thickness, cy + ry + thickness + 1):
		for x in range(cx - rx - thickness, cx + rx + thickness + 1):
			var nx := float(x - cx) / float(maxi(rx, 1))
			var ny := float(y - cy) / float(maxi(ry, 1))
			var d := nx * nx + ny * ny
			if d > 1.0:
				var edge := absf(sqrt(d) - 1.0)
				var approx := edge * maxf(float(rx), float(ry))
				if approx * approx <= float(t2):
					_put_pixel(img, x, y, color)
			elif d > 0.82:
				_put_pixel(img, x, y, color)


static func _stroke_polyline(img: Image, points: Array, color: Color, thickness: int) -> void:
	for i in range(points.size() - 1):
		_stroke_segment(img, points[i], points[i + 1], color, thickness)


static func _stroke_segment(img: Image, a: Vector2, b: Vector2, color: Color, thickness: int) -> void:
	var steps := int(ceili(a.distance_to(b))) + 1
	var r := thickness / 2
	for i in steps + 1:
		var t := float(i) / float(maxi(steps, 1))
		var p := a.lerp(b, t)
		for oy in range(-r, r + 1):
			for ox in range(-r, r + 1):
				if ox * ox + oy * oy <= r * r + 1:
					_put_pixel(img, int(round(p.x)) + ox, int(round(p.y)) + oy, color)
