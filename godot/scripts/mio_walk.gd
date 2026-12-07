extends RefCounted

# The painted walk has three keys per foot (contact -> recoil -> passing).
# Columns 4 and 8 are neutral standing poses, so skip them for fluid transfer.
const KEYS := [1, 2, 3, 5, 6, 7]
const FRAME_COUNT := 7
const HEAD_END := [52, 51, 51, 53]
const WAIST_LINE := 77

static func build(sheet: Image, idle: AtlasTexture, facing: int) -> Array[Texture2D]:
	var rest := Rect2i(idle.region)
	var frames: Array[Texture2D] = [idle]
	var head_end: int = HEAD_END[facing]
	for column: int in KEYS:
		var origin := Vector2i(column * rest.size.x, rest.position.y)
		var pose := sheet.get_region(Rect2i(origin, rest.size))
		# Keep the crisp hand-painted body, arms, skirt and planted steps intact;
		# only normalize the head region from idle so head scale never pops.
		pose.blit_rect(sheet, Rect2i(rest.position, Vector2i(rest.size.x, head_end)), Vector2i.ZERO)
		frames.append(ImageTexture.create_from_image(pose))
	return frames
