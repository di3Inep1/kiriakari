extends RefCounted

# The cuts are in pixels inside a 72 × 112 cell of the party sprite sheet.
const LEG_CUTS := {
	3: [97, 96, 96, 98],
	6: [82, 82, 82, 82],
	7: [89, 88, 88, 89],
	5: [86, 86, 86, 86],
	8: [89, 88, 88, 89],
}
const REACH := [0.85, 0.35, -0.25, -0.85, -0.55, -0.10, 0.35, 0.70]
const LIFT := [0, 0, 0, 0, 1, 3, 3, 1]
const BODY_RISE := [0, 1, 1, 0, 0, 1, 1, 0]
const ARM_SWING := [-1, 0, 1, 1, 1, 0, -1, -1]
const SHOE_ROWS := 7
const FRAME_COUNT := 8

static func build(poses: Array[AtlasTexture], actor: int) -> Array[Texture2D]:
	var result: Array[Texture2D] = []
	for direction: int in poses.size():
		var pose := poses[direction]
		var source := pose.atlas.get_image().get_region(Rect2i(pose.region))
		source.convert(Image.FORMAT_RGBA8)
		var shade := source.duplicate() as Image
		shade.adjust_bcs(0.82, 1.0, 0.92)
		result.append(pose)
		for index: int in range(FRAME_COUNT):
			result.append(ImageTexture.create_from_image(draw_frame(source, shade, actor, direction, index)))
	return result

static func draw_frame(source: Image, shade: Image, actor: int, direction: int, index: int) -> Image:
	var size := source.get_size()
	var stride: int = 3 if actor == 3 else (6 if actor == 5 else 5)
	var hip: int = LEG_CUTS[actor][direction]
	var body_rise: int = BODY_RISE[index]
	var other_step := (index + 4) % FRAME_COUNT
	var pose := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	if direction in [1, 2]:
		var side := -1 if direction == 1 else 1
		var leg_band := source.get_region(Rect2i(0, hip, size.x, size.y - hip)).get_used_rect()
		var leg_x := maxi(0, leg_band.position.x - 1)
		var leg_w := mini(size.x - leg_x, leg_band.size.x + 2)
		var leg := Rect2i(leg_x, hip, leg_w, size.y - hip)
		# Draw the shaded far leg first, then the crisp near leg.
		draw_side_leg(pose, shade, leg, side * stride * REACH[other_step], LIFT[other_step], body_rise)
		draw_side_leg(pose, source, leg, side * stride * REACH[index], LIFT[index], body_rise)
		pose.blend_rect(source, Rect2i(0, body_rise, size.x, hip + 2 - body_rise), Vector2i.ZERO)
	else:
		var mid := floori(size.x * 0.5)
		var left := Rect2i(0, hip, mid, size.y - hip)
		var right := Rect2i(mid, hip, size.x - mid, size.y - hip)
		draw_front_leg(pose, shade if LIFT[other_step] >= 2 else source, right, LIFT[other_step], body_rise)
		draw_front_leg(pose, shade if LIFT[index] >= 2 else source, left, LIFT[index], body_rise)
		# Composite upper torso center cleanly, with subtle 1px counter-swing on outer sleeves.
		var swing: int = ARM_SWING[index]
		var arm_top := 70 if (actor == 8 and direction == 3) else 66
		var left_arm_end := 20
		var right_arm_start := 52
		# Head + upper shoulders above arms
		pose.blend_rect(source, Rect2i(0, body_rise, size.x, arm_top - body_rise), Vector2i.ZERO)
		# Center torso between arms
		pose.blend_rect(source, Rect2i(left_arm_end, arm_top, right_arm_start - left_arm_end, hip + 2 - arm_top),
			Vector2i(left_arm_end, arm_top - body_rise))
		# Outer left & right arms counter-swing gently by +/- 1px
		var arm_h := hip + 1 - arm_top
		pose.blend_rect(source, Rect2i(0, arm_top, left_arm_end, arm_h),
			Vector2i(0, arm_top - body_rise + swing))
		pose.blend_rect(source, Rect2i(right_arm_start, arm_top, size.x - right_arm_start, arm_h),
			Vector2i(right_arm_start, arm_top - body_rise - swing))
	return pose

static func draw_side_leg(pose: Image, source: Image, leg: Rect2i, reach: float, lift: int, body_rise: int) -> void:
	var length := leg.size.y
	var shoe_h := mini(SHOE_ROWS, maxi(1, length - 4))
	var upper_src_h := length - shoe_h
	var upper_dst_h := maxi(1, upper_src_h + body_rise - lift)
	var foot_x := leg.position.x + roundi(reach)
	for row: int in range(upper_dst_h):
		var along := float(row) / float(maxi(1, upper_dst_h))
		var source_y := leg.position.y + mini(upper_src_h - 1, roundi(along * float(upper_src_h - 1)))
		var x := leg.position.x + roundi(reach * along)
		var y := leg.position.y - body_rise + row
		if y >= 0 and y < pose.get_height():
			pose.blend_rect(source, Rect2i(leg.position.x, source_y, leg.size.x, 1), Vector2i(x, y))
	# Keep the shoe crisp and un-squashed at its exact pixel height.
	var shoe_y := leg.position.y - body_rise + upper_dst_h
	pose.blend_rect(source, Rect2i(leg.position.x, leg.position.y + upper_src_h, leg.size.x, shoe_h),
		Vector2i(foot_x, shoe_y))

static func draw_front_leg(pose: Image, source: Image, leg: Rect2i, lift: int, body_rise: int) -> void:
	var length := leg.size.y
	var shoe_h := mini(SHOE_ROWS, maxi(1, length - 4))
	var upper_src_h := length - shoe_h
	var upper_dst_h := maxi(1, upper_src_h + body_rise - lift)
	for row: int in range(upper_dst_h):
		var along := float(row) / float(maxi(1, upper_dst_h))
		var source_y := leg.position.y + mini(upper_src_h - 1, roundi(along * float(upper_src_h - 1)))
		var y := leg.position.y - body_rise + row
		if y >= 0 and y < pose.get_height():
			pose.blend_rect(source, Rect2i(leg.position.x, source_y, leg.size.x, 1), Vector2i(leg.position.x, y))
	var shoe_y := leg.position.y - body_rise + upper_dst_h
	pose.blend_rect(source, Rect2i(leg.position.x, leg.position.y + upper_src_h, leg.size.x, shoe_h),
		Vector2i(leg.position.x, shoe_y))
