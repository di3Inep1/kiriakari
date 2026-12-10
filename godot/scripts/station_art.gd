extends RefCounted

const PLATFORM := "res://content/station-platform-64.png"
const HOUSE := "res://content/station-west-facade.png"
const SHED := "res://content/station-east-facade.png"
const OFFICE_ROOM := "res://content/station-office-64.png"
const OFFICE_FURNITURE := "res://content/station-office-furniture-64.png"
const OFFICE_WAITING := "res://content/station-office-waiting-props.png"
const OFFICE_RUG := "res://content/station-office-waiting-rug.png"
const SHED_ROOM := "res://content/station-shed-64.png"
const COUNTER := "res://content/station-ticket-counter.png"
const TOOLBOX := "res://content/station-toolbox-closed.png"
const OPEN_TOOLBOX := "res://content/station-toolbox-open.png"
const Nature := preload("res://scripts/village_nature.gd")
const Terraces := preload("res://scripts/village_terraces.gd")
const FITTINGS := "res://content/station-platform-fittings.png"
const DEPARTURE_GROUND := "res://content/departure-platform-64.png"
const DEPARTURE_SHELTER := "res://content/departure-shelter.png"
const DEPARTURE_SKYLINE := "res://content/departure-skyline.png"
const FIXTURES := {
	"clock": Rect2i(0,0,38,140), "fg-timetable": Rect2i(480,160,78,74),
	"sign": Rect2i(384,0,106,106), "bench": Rect2i(0,160,168,82),
	"fg-west-lamp": Rect2i(192,160,36,144), "fg-east-lamp": Rect2i(192,160,36,144),
	"buffer": Rect2i(384,160,52,116),
}

# A cinematic set at the origin. It has no playable zone or save coordinates.
static func departure_platform() -> Dictionary:
	var apron := []
	var rails := []
	# Tile rows from the far apron, over the track bed, to the passengers.
	var courses := [1,2,3,4,5,1,6,-1,-1,0,1,2,3,4,5,1]
	for y in courses.size():
		var offset := 2 if y < 7 else 9 # Stagger the joints and drains on opposite platforms.
		for x in 36:
			if courses[y] == -1:
				rails.append([x,y,0,x%8,y])
			else:
				apron.append([x,y,0,(x+offset)%18,courses[y]])
	var shelter := {"id":"departure-shelter","art":DEPARTURE_SHELTER.get_file().get_basename(),"at":[333,66],"extent":[416,125],"depth":191}
	var map := {"width":36,"height":16,"props":[],"buildings":[shelter],"scenery":[],
		"lights":[{"x":13,"y":4,"radius":2.8,"power":.23},{"x":20,"y":4,"radius":2.8,"power":.23}],"water":[],
		"tilemap":Terraces.detail([DEPARTURE_GROUND],[{"name":"DepartureApron","z":-7,"cells":apron},{"name":"DepartureRails","z":-6,"cells":rails}])}
	map.scenery.append({"id":"distant-city","art":DEPARTURE_SKYLINE.get_file().get_basename(),
		"at":[0,-32],"depth":-1})
	for x in [236,844]:
		map.scenery.append(Nature.sprite_data("platform-light-%d"%x,FITTINGS,FIXTURES["fg-east-lamp"],Vector2(x,190),21))
	for x in [308,774]:
		map.scenery.append(Nature.sprite_data("near-bench-%d"%x,FITTINGS,FIXTURES.bench,Vector2(x,422),84))
	return map

static func station_exterior(platform: Dictionary) -> void:
	var soil := []
	var track := []
	var paving := []
	var retaining := []
	var stairs := []
	var path := []
	for y in int(platform.height):
		for x in int(platform.width):
			soil.append([x,y,0,x,y])
			if y >= 2 and y < 5 and x >= 9:
				track.append([x,y,1,x,y-2])
			elif y >= 5 and y <= 14:
				paving.append([x,y,1,x,y-2])
			if y >= 14 and y < 17 and x >= 1 and x < 31:
				# Each slope has its own continuous section, meeting behind the stair.
				var sx := x-1 if x < 23 else x-13
				retaining.append([x,y,2,sx,7+y-14])
			if y >= 19 and x >= 21 and x <= 25:
				path.append([x,y,1,x-21,y-19])
	platform.tilemap = Terraces.detail([Nature.FLOOR, PLATFORM, Terraces.CLIFF, Terraces.GRANITE], [
		{"name":"WoodlandFloor","z":-8,"cells":soil},
		{"name":"RockBank","z":-7,"cells":retaining},
		{"name":"TrackBed","z":-6,"cells":track},
		{"name":"VillagePath","z":-6,"cells":path},
		{"name":"PlatformStone","z":-5,"cells":paving},
		{"name":"ExitSteps","z":-4,"cells":stairs}])
	for y in range(13,21):
		var course := (y-15+4)%4
		if y == 13: course = Terraces.UPPER_APPROACH
		if y == 14: course = Terraces.FIRST_TREAD
		if y == 19: course = Terraces.LAST_TREAD
		if y == 20: course = Terraces.LOWER_APPROACH
		Terraces.stair_row(stairs,23,y,course,3)
	var cleared_plants := ["n-bush-2","n-hydra-3","sw-fern-2","sw-bush-1","sw-reeds-2","sw-hydra-3"]
	platform.scenery = platform.scenery.filter(func(p): return p.id not in cleared_plants)
	Nature.retarget_plants(platform)
	for entries: Array in [platform.scenery,platform.props]:
		for asset: Dictionary in entries:
			var foot := Vector2(asset.at[0]+asset.extent[0]*0.5,asset.at[1]+asset.extent[1])
			if FIXTURES.has(asset.id):
				if asset.id == "buffer": foot = Vector2(341,157)
				Terraces.fit_sprite(asset,FITTINGS,FIXTURES[asset.id],foot.x,foot.y)
				asset.variant = asset.art
				if asset.id == "fg-timetable":
					asset.echoVariant = true
					asset.variant_region = [192,0,78,74]
			elif asset.id in ["lantern-l","lantern-r"]:
				Terraces.fit_sprite(asset,Nature.PORCHES,Nature.LANTERN,foot.x,foot.y)
			elif asset.id == "e-tree-1":
				asset.at[1] -= 59
				asset.depth -= 59
			elif asset.id in ["n-tree-2","n-tree-5","n-tree-9","n-hydra-2","sw-reeds-1"]:
				asset.at[1] -= 13
				asset.depth -= 13
	for building: Dictionary in platform.buildings:
		if building.id == "station-house":
			Terraces.fit_sprite(building,HOUSE,Rect2i(0,0,512,205),192,248)
		elif building.id == "station-shed-bldg":
			Terraces.fit_sprite(building,SHED,Rect2i(0,0,234,193),902,352)
	Nature.plantings(platform,[
		[Nature.Plant.IVY,78,252,40],[Nature.Plant.FERN,308,244,27],
		[Nature.Plant.IVY,317,177,32],[Nature.Plant.REEDS,422,102,31],
		[Nature.Plant.IVY,645,107,54],[Nature.Plant.FERN,941,106,36],
		[Nature.Plant.IVY,965,351,36],[Nature.Plant.IVY,63,475,70],
		[Nature.Plant.IVY,335,479,67],[Nature.Plant.IVY,652,476,52],
		[Nature.Plant.FERN,827,477,34],[Nature.Plant.IVY,948,473,67]])
	platform.lights = [
		platform_light(Vector2(160,211),.16,2.6),platform_light(Vector2(208,223),.13,1.9),
		platform_light(Vector2(400,225),.19,2.2),platform_light(Vector2(784,225),.19,2.2),
		platform_light(Vector2(920,318),.14,1.8),platform_light(Vector2(688,500),.14,1.8),
		platform_light(Vector2(816,500),.14,1.8)]

static func platform_light(at: Vector2, power: float, radius: float) -> Dictionary:
	return {"x":at.x/32.0-0.5,"y":at.y/32.0-0.57,"radius":radius,"power":power}

static func install(maps: Dictionary) -> void:
	fit_ticket_barrier(maps.station)
	var platform: Dictionary = maps.station.duplicate(true)
	station_exterior(platform)
	maps.station.linear_layout = platform

	var office := interior(maps["station-office"], OFFICE_ROOM)
	office.scenery.clear()
	office.scenery.append({"id":"waiting-rug", "art":OFFICE_RUG.get_file().get_basename(),
		"at":[275,139], "region":[0,0,250,176], "extent":[125,88], "depth":-1})
	for y in range(3,9):
		for x in range(1,13):
			office.solids[y * 14 + x] = 0
	office.props = office.props.filter(func(item): return item.id != "fg-screen")
	for prop: Dictionary in office.props:
		match prop.id:
			"lamp-cabinet":
				office_sprite(office, prop, Rect2i(4,4,2,1), OFFICE_FURNITURE, Rect2i(0,0,114,130))
				prop.variant_region = [128,0,114,130]
			"fg-desk":
				office_sprite(office, prop, Rect2i(1,4,2,1), OFFICE_FURNITURE, Rect2i(256,0,104,90))
			"fg-counter":
				office_sprite(office, prop, Rect2i(6,4,1,1), COUNTER, Rect2i(0,0,60,53))
			"office-ticket-0716":
				prop.at = [209,131]
				prop.extent = [11.2,8]
				prop.depth = 155
			"fg-lighting":
				office_sprite(office, prop, Rect2i(1,6,2,1), OFFICE_FURNITURE, Rect2i(384,0,112,91))
			"fg-bench":
				office_sprite(office, prop, Rect2i(12,4,1,3), OFFICE_WAITING, Rect2i(0,0,62,165))
			"fg-wardrobe":
				office_sprite(office, prop, Rect2i(1,7,1,2), OFFICE_WAITING, Rect2i(96,0,40,123))
				prop.at[0] -= 4
			"parcel-shelf":
				office_sprite(office, prop, Rect2i(8,3,2,1), OFFICE_FURNITURE, Rect2i(256,144,106,69))
			"fg-sideboard":
				office_sprite(office, prop, Rect2i(10,6,1,1), OFFICE_WAITING, Rect2i(192,0,50,74))
			"fg-luggage":
				office_sprite(office, prop, Rect2i(10,3,1,1), OFFICE_WAITING, Rect2i(0,192,54,45))
			"fg-umbrellas":
				office_sprite(office, prop, Rect2i(7,8,1,1), OFFICE_WAITING, Rect2i(96,192,28,68))
			"fg-plant":
				office_sprite(office, prop, Rect2i(3,8,1,1), OFFICE_WAITING, Rect2i(192,192,42,62))
	maps["station-office"].linear_layout = office

	var shed := interior(maps["station-shed"], SHED_ROOM)
	shed.props = shed.props.filter(func(item): return item.id in ["shed-toolbox","shed-parcel"])
	for prop: Dictionary in shed.props:
		if prop.id == "shed-toolbox":
			prop.art = TOOLBOX.get_file().get_basename()
			prop.variant = OPEN_TOOLBOX.get_file().get_basename()
			prop.at = [162,78]
			prop.extent = [59,48]
			prop.depth = 126
	maps["station-shed"].linear_layout = shed

static func fit_ticket_barrier(platform: Dictionary) -> void:
	platform.scenery = platform.scenery.filter(func(p): return p.art != "pl-ext-railing")
	# Both leaves hinge on the centers of the terminal railing posts at x=720 and x=784.
	for x in [48,144,240,336,432,528,624,784,880]:
		var start := maxi(x,51)
		var end := mini(x+96,974)
		var crop := Rect2i((start-x)*2,320,(end-start)*2,58)
		platform.scenery.append(Nature.sprite_data("iron-rail-%d"%x,FITTINGS,crop,Vector2((start+end)*.5,441),end-start))
	for prop: Dictionary in platform.props:
		if prop.id == "ticket-gate":
			Terraces.fit_sprite(prop,FITTINGS,Rect2i(192,320,154,78),752,441)
			prop.variant = prop.art
			prop.variant_region = [384,320,154,78]
			prop.depth = 441

static func office_sprite(room: Dictionary, prop: Dictionary, footprint: Rect2i, texture: String, region: Rect2i) -> void:
	for y in range(footprint.position.y, footprint.end.y):
		for x in range(footprint.position.x, footprint.end.x):
			room.solids[y * int(room.width) + x] = 1
	# The cropped art is authored at two texture pixels per world pixel.
	# Keep this scale independent of the furniture's collision footprint.
	var size := Vector2(region.size) * 0.5
	var center := (footprint.position.x + footprint.end.x) * 16
	var foot := footprint.end.y * 32 - 6
	prop.at = [center - size.x / 2.0, foot - size.y]
	prop.extent = [size.x, size.y]
	prop.depth = foot
	prop.art = texture.get_file().get_basename()
	prop.variant = prop.art
	prop.region = [region.position.x, region.position.y, region.size.x, region.size.y]

static func dress_weather(world: Node2D, zone: String, rainy: bool, still: bool) -> void:
	var material := ShaderMaterial.new()
	material.shader = preload("res://scripts/station_weather.gdshader")
	material.set_shader_parameter("still", still)
	match zone:
		"station":
			if rainy:
				weather_patch(world,Rect2(64,193,896,221),material,-3)
		"station-office":
			material.set_shader_parameter("surface", 1 if rainy else 2)
			for pane in [Vector2(70,92),Vector2(97,122),Vector2(197,222),Vector2(228,254)]:
				for row in [Vector2(34,58),Vector2(64,90)]:
					weather_patch(world,Rect2(pane.x,row.x,pane.y-pane.x,row.y-row.x),material,-4)
		"station-shed":
			if rainy:
				material.set_shader_parameter("surface",3)
				weather_patch(world,Rect2(130,53,28,71),material,-3)

static func weather_patch(world: Node2D, area: Rect2, material: ShaderMaterial, depth: int) -> void:
	var patch := ColorRect.new()
	patch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	patch.position = area.position
	patch.size = area.size
	patch.material = material
	patch.z_index = depth
	world.add_child(patch)

static func interior(original: Dictionary, art: String) -> Dictionary:
	var room: Dictionary = original.duplicate(true)
	var cells := []
	for y in int(room.height):
		for x in int(room.width):
			cells.append([x,y,0,x,y])
	room.tilemap = tile_layer(art, "Room", -6, cells)
	return room

static func tile_layer(art: String, layer_name: String, depth: int, cells: Array) -> Dictionary:
	return {"tile_size":64, "sources":[{"id":0,"atlas":art.get_file().get_basename()}],
		"layers":[{"name":layer_name,"z":depth,"cells":cells}]}
