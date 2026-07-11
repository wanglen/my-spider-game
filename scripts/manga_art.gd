class_name MangaArt
extends RefCounted

## Procedural color-manga / cel-ink sprites (bold outlines, flat fills, soft shade bands).

const INK := Color(0.08, 0.06, 0.1, 1.0)
const PAPER := Color(0, 0, 0, 0)

static func spider_texture(pose: String, frame: int = 0, evolved: bool = false) -> ImageTexture:
	var img := Image.create(96, 96, false, Image.FORMAT_RGBA8)
	img.fill(PAPER)
	_draw_spider(img, pose, frame, evolved)
	var tex := ImageTexture.create_from_image(img)
	return tex


static func enemy_texture(frame: int = 0) -> ImageTexture:
	var img := Image.create(80, 80, false, Image.FORMAT_RGBA8)
	img.fill(PAPER)
	_draw_enemy(img, frame)
	var tex := ImageTexture.create_from_image(img)
	return tex


static func _draw_spider(img: Image, pose: String, frame: int, evolved: bool) -> void:
	var body := Color(0.72, 0.22, 0.28) if not evolved else Color(0.55, 0.2, 0.78)
	var shade := Color(0.42, 0.1, 0.16) if not evolved else Color(0.32, 0.08, 0.5)
	var belly := Color(0.92, 0.55, 0.62) if not evolved else Color(0.78, 0.5, 0.95)
	var accent := Color(0.95, 0.85, 0.35) if not evolved else Color(0.55, 0.9, 1.0)

	var bob := 0
	var lean := 0
	var stretch_y := 0
	match pose:
		"idle":
			bob = 1 if (frame % 2) == 1 else 0
		"walk":
			bob = 1 if (frame % 2) == 0 else -1
		"attack":
			lean = -6
			bob = -1
		"jump":
			stretch_y = -4
			bob = -2

	var cx := 48 + lean
	var cy := 52 + bob + stretch_y

	# Legs (back to front) — thick manga ink strokes with colored mid-fill.
	var leg_phase := frame % 4
	for i in 8:
		var side := -1 if i < 4 else 1
		var idx := i % 4
		var base_ang := deg_to_rad(-35.0 - idx * 28.0)
		var swing := 0.0
		if pose == "walk":
			swing = deg_to_rad(14.0) * (1.0 if ((idx + leg_phase) % 2) == 0 else -1.0)
		elif pose == "attack":
			swing = deg_to_rad(-18.0)
		elif pose == "jump":
			swing = deg_to_rad(22.0)
		var ang := base_ang + swing
		var root := Vector2(cx + side * 10, cy - 2)
		var mid := root + Vector2(cos(ang) * side * 16, sin(ang) * 10)
		var tip := mid + Vector2(cos(ang + 0.55) * side * 14, sin(ang + 0.55) * 16)
		_stroke_polyline(img, [root, mid, tip], INK, 5)
		_stroke_polyline(img, [root, mid, tip], body.lerp(Color.WHITE, 0.15), 2)

	# Abdomen
	_fill_ellipse(img, cx, cy + 8, 22, 18, shade)
	_fill_ellipse(img, cx - 2, cy + 6, 18, 14, body)
	_fill_ellipse(img, cx - 4, cy + 4, 10, 8, belly)
	_stroke_ellipse(img, cx, cy + 8, 22, 18, INK, 3)

	# Pattern mark on abdomen (manga panel accent)
	_fill_ellipse(img, cx + 2, cy + 10, 5, 7, accent)
	_stroke_ellipse(img, cx + 2, cy + 10, 5, 7, INK, 2)

	# Cephalothorax / head
	_fill_ellipse(img, cx - 14, cy - 6, 14, 12, shade)
	_fill_ellipse(img, cx - 15, cy - 7, 12, 10, body)
	_stroke_ellipse(img, cx - 14, cy - 6, 14, 12, INK, 3)

	# Manga eyes (large, shiny, colored)
	var eye_y := cy - 8
	_fill_ellipse(img, cx - 20, eye_y, 5, 6, Color.WHITE)
	_fill_ellipse(img, cx - 12, eye_y, 5, 6, Color.WHITE)
	_fill_ellipse(img, cx - 19, eye_y + 1, 3, 4, accent)
	_fill_ellipse(img, cx - 11, eye_y + 1, 3, 4, accent)
	_fill_ellipse(img, cx - 18, eye_y, 1, 1, Color.WHITE)
	_fill_ellipse(img, cx - 10, eye_y, 1, 1, Color.WHITE)
	_stroke_ellipse(img, cx - 20, eye_y, 5, 6, INK, 2)
	_stroke_ellipse(img, cx - 12, eye_y, 5, 6, INK, 2)

	# Tiny side eyes
	_fill_ellipse(img, cx - 24, eye_y + 4, 2, 2, accent)
	_fill_ellipse(img, cx - 8, eye_y + 4, 2, 2, accent)
	_set(img, cx - 24, eye_y + 4, INK)
	_set(img, cx - 8, eye_y + 4, INK)

	# Chelicerae / fangs
	_stroke_polyline(img, [Vector2(cx - 22, cy - 1), Vector2(cx - 24, cy + 5)], INK, 3)
	_stroke_polyline(img, [Vector2(cx - 10, cy - 1), Vector2(cx - 8, cy + 5)], INK, 3)
	_set(img, cx - 24, cy + 5, Color(0.95, 0.35, 0.45))
	_set(img, cx - 8, cy + 5, Color(0.95, 0.35, 0.45))


static func _draw_enemy(img: Image, frame: int) -> void:
	var body := Color(0.42, 0.16, 0.62)
	var shade := Color(0.22, 0.06, 0.38)
	var glow := Color(0.75, 0.35, 0.95)
	var bounce := 1 if (frame % 2) == 1 else 0
	var cx := 40
	var cy := 42 - bounce

	# Soft manga shadow on ground
	_fill_ellipse(img, 40, 68, 18, 5, Color(0.08, 0.05, 0.12, 0.35))

	# Body blob — cel bands
	_fill_ellipse(img, cx, cy + 2, 26, 24, shade)
	_fill_ellipse(img, cx - 2, cy, 22, 20, body)
	_fill_ellipse(img, cx - 6, cy - 6, 10, 8, glow.lerp(Color.WHITE, 0.35))
	_stroke_ellipse(img, cx, cy + 2, 26, 24, INK, 3)

	# Angry manga eyes
	_stroke_polyline(img, [Vector2(cx - 12, cy - 6), Vector2(cx - 4, cy - 2)], INK, 3)
	_stroke_polyline(img, [Vector2(cx + 12, cy - 6), Vector2(cx + 4, cy - 2)], INK, 3)
	_fill_ellipse(img, cx - 8, cy, 4, 5, Color.WHITE)
	_fill_ellipse(img, cx + 8, cy, 4, 5, Color.WHITE)
	_fill_ellipse(img, cx - 7, cy + 1, 2, 3, Color(0.95, 0.2, 0.35))
	_fill_ellipse(img, cx + 9, cy + 1, 2, 3, Color(0.95, 0.2, 0.35))
	_stroke_ellipse(img, cx - 8, cy, 4, 5, INK, 2)
	_stroke_ellipse(img, cx + 8, cy, 4, 5, INK, 2)

	# Mouth
	_stroke_polyline(img, [Vector2(cx - 6, cy + 10), Vector2(cx, cy + 14), Vector2(cx + 6, cy + 10)], INK, 3)
	_fill_ellipse(img, cx, cy + 12, 3, 2, Color(0.15, 0.02, 0.08))


static func _set(img: Image, x: int, y: int, color: Color) -> void:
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
				# distance to ellipse edge (approx)
				var edge := absf(sqrt(d) - 1.0)
				var px := float(x - cx)
				var py := float(y - cy)
				var approx := edge * maxf(float(rx), float(ry))
				if approx * approx <= float(t2):
					_set(img, x, y, color)
			elif d > 0.82:
				_set(img, x, y, color)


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
					_set(img, int(round(p.x)) + ox, int(round(p.y)) + oy, color)
