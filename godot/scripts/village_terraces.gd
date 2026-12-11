extends RefCounted

# Install preview-only districts beside the classic world. The lower street
# keeps its coordinates for save files, fog targets, and workshop exits.
const W := 27
const H := 17
const STUDIO := "res://content/village-studio.png"
const SLATE := "res://content/village-slate-64.png"
const COBBLES := "res://content/village-lower-cobbles-64.png"
const GRAVEL := "res://content/village-lane-gravel-64.png"
const GRANITE := "res://content/village-granite-stairs-64.png"
const SOUTH_LANDING := "res://content/village-south-landing-64.png"
const SOUTH_CORNER := "res://content/village-south-corner-64.png"
const SOUTH_RISE := "res://content/village-south-rise-64.png"
const CLIFF := "res://content/village-rock-terraces-64.png"
const FRONTAGES := "res://content/village-frontages-64.png"
const WELL := "res://content/village-stone-well-64.png"
const WORKSHOP := "res://content/village-lantern-workshop-64.png"
const CHARGER_FOCUS := Vector2(111,200)
const SOUTHEAST_ROOM := "res://content/village-southeast-interior-64.png"
const SOUTHEAST_PROPS := "res://content/village-southeast-furniture.png"
const SHRINE_ART := "res://content/village-shrine-structures.png"
const SHRINE_COURT := "res://content/village-shrine-court-64.png"
const HALL_ROOM := "res://content/shrine-hall-interior-64.png"
const HALL_FURNITURE := "res://content/shrine-hall-furniture-64.png"
const HALL_REGIONS := {
	"sh-altar": Rect2i(0,0,128,150), "sh-desk": Rect2i(0,160,120,88),
	"sh-miko": Rect2i(136,160,120,130),
}
const VILLAGE_DETAILS := "res://content/village-cherries-keepsakes.png"
const KEEPSAKE_REGIONS := {
	"pl-town-crane": Rect2i(0,240,42,54), "pl-well-strap": Rect2i(64,240,28,52),
	"pl-rubble-ribbon": Rect2i(112,240,68,48),
	"pl-shrine-sakura-west": Rect2i(0,0,234,232), "pl-shrine-sakura-east": Rect2i(240,0,234,232),
}
const WORKSHOP_PROPS := "res://content/village-workshop-furnishings.png"
const SHRINE_REGIONS := {
	"pl-shrine-haiden": Rect2i(0,0,422,296), "pl-shrine-chozuya": Rect2i(432,0,108,108),
	"pl-shrine-hokora": Rect2i(544,0,72,116), "pl-shrine-ema": Rect2i(432,128,112,118),
	"pl-shrine-omikuji": Rect2i(548,128,112,114), "pl-shrine-toro": Rect2i(624,0,50,112),
	"pl-shrine-fox-west": Rect2i(0,304,55,92), "pl-shrine-fox-east": Rect2i(64,304,55,92),
	"pl-shrine-altar-unlit": Rect2i(128,304,160,82),
}
const WORKSHOP_REGIONS := {
	"pl-ws-paper-shelf": Rect2i(0,0,112,88), "pl-ws-drying-rack": Rect2i(128,0,106,85),
	"pl-ws-paste-bench": Rect2i(256,0,112,82), "pl-ws-stool": Rect2i(0,112,44,52),
	"pl-ws-pattern-desk": Rect2i(64,112,84,94), "pl-ws-paper-basket": Rect2i(160,112,56,78),
	"pl-ws-pattern-board": Rect2i(224,112,116,82), "pl-ws-side-shelf": Rect2i(352,112,40,148),
	"pl-ws-repair-broken": Rect2i(0,272,108,88), "pl-office-wall-lamp": Rect2i(256,272,30,58),
	"pl-ws-doormat": Rect2i(304,272,56,32),
}
const WIND_CHIME := "res://content/village-wind-chime.png"
const Nature := preload("res://scripts/village_nature.gd")
const UPPER_APPROACH := 4
const FIRST_TREAD := 5
const LAST_TREAD := 6
const LOWER_APPROACH := 7

static func point(action: String, label: String, x: int, y: int, mark := "scenery", spread := 0) -> Dictionary:
	var cells := []
	for u in range(x-spread, x+spread+1):
		cells.append([u, y])
	return {"id": action, "action": action, "name": label, "mark": mark, "cells": cells,
		"x": x, "y": y, "focusAt": [x*32+16, y*32+18]}

const SOUTH_BRIDGE := Vector2i(24,31)
const SOUTH_WALL := Vector2i(13,22)
const SOUTH_WALL_CELLS := [[12,22],[13,22]]
const EAST_BRIDGE := Vector2i(34,14)
const SLOPE := "village-station-slope"
const SLOPE_FOG := Vector2i(6,5)
const SLOPE_TOWN_ENTRY := [24,8]
const SHRINE_FOG := Vector2i(8,3)
const EAVES_FOCUS := Vector2(883,296)
const SLOPE_WOODS := "res://content/station-slope-vista.png"
const SLOPE_CEDARS := "res://content/station-slope-cedars.png"
const SLOPE_RAIL := "res://content/station-slope-handrail.png"

static func fog_crossing(action: String) -> Dictionary:
	var east := action == "go-archive"
	var tile := EAST_BRIDGE if east else SOUTH_BRIDGE
	return point(action, "东口小桥 · 桥面没入雾中" if east else "渡灯桥西桥头 · 雾封桥面", tile.x, tile.y, "inspect")

static func south_wall(action: String, label: String) -> Dictionary:
	var wall := point(action, label, SOUTH_WALL.x, SOUTH_WALL.y, "inspect")
	wall.cells = SOUTH_WALL_CELLS.duplicate(true)
	wall.focusAt = [436,727]
	return wall

static func extend_south_approach(lower: Dictionary) -> void:
	var width := int(lower.width)
	var old_height := int(lower.height)
	lower.height = 36
	for y in range(old_height, lower.height):
		for x in width:
			lower.solids.append(1)
	for y in range(old_height-1,33):
		for x in range(18,24 if y >= 30 else 21):
			lower.solids[y*width+x] = 0
	for y in range(13,16):
		for x in range(EAST_BRIDGE.x,width):
			lower.solids[y*width+x] = 1

static func install(maps: Dictionary, zones: Dictionary) -> void:
	maps[SLOPE] = station_slope()
	var forest_exit := point("go-town","林缘 · 下街西口",26,8,"exit")
	forest_exit.cells = [[26,7],[26,8],[26,9]]
	zones[SLOPE] = {"name":"车站折坡","sub":"","spawn":SLOPE_TOWN_ENTRY,
		"arrivalFrom":{"station":[6,2],"town":SLOPE_TOWN_ENTRY}, "arrivalFacing":{"station":0,"town":1},
		"objects":[point("go-station","上坡 · 雾灯站",6,1,"exit",1),
			forest_exit, point("slope-rail","折坡的铁栏",8,6)]}
	zones.station.arrivalFrom[SLOPE] = [23,18]
	zones.station.arrivalFacing[SLOPE] = 3
	zones.town.arrivalFrom[SLOPE] = [3,14]
	zones.town.arrivalFacing[SLOPE] = 2
	var lower: Dictionary = maps.town.duplicate(true)
	lower.scenery = lower.scenery.filter(func(p): return p.id != "shrine-torii")
	lower.props = lower.props.filter(func(p): return p.id != "se-rockslide-top" and not p.id.ends_with("-rockslide-mid"))
	# The linear festival visit is before the western wall falls on the night of the 16th.
	for fixture: Dictionary in lower.gates + lower.props:
		if "-rockslide" in str(fixture.get("id", "")):
			fixture.eras.erase("0716")
		if fixture.get("id", "") == "sw-rockslide":
			fixture.cells = SOUTH_WALL_CELLS.duplicate(true)
	var granite := []
	var cobbles := []
	for layer: Dictionary in lower.tilemap.layers:
		if layer.name == "Street":
			for cell: Array in layer.cells:
				# Clear the older, wider approach behind the stair cheeks.
				if cell[1] <= 8 and cell[0] >= 16 and cell[0] <= 21:
					continue
				# Keep the old paving out of the stair and its woodland verge.
				if cell[1] >= 24 and cell[0] >= 5 and cell[0] <= (21 if cell[1] == 24 else 23):
					continue
				cobbles.append([cell[0],cell[1],0,cell[0],cell[1]])
	extend_south_approach(lower)
	lower.south_rise_tiles = 1
	stair_row(granite, 18, 0, 3)
	for y in range(1, 9):
		for x in range(17, 20):
			lower.solids[y*36+x] = int(y==1)
		for x in [16,20]:
			lower.solids[y*36+x] = 1
		stair_row(granite, 18, y, LAST_TREAD if y == 8 else (y-1)%4)
	stair_row(granite, 18, 9, LOWER_APPROACH)
	var landing := []
	for y in range(4):
		for x in range(21):
			landing.append([4+x,21+y,3,x,y])
	var corner := []
	for y in range(5):
		for x in range(7):
			corner.append([9+x,19+y,5,x,y])
	# The alley turns north between the wooden eaves and the garden wall.
	for y in [21,22]:
		for x in [12,13]:
			lower.solids[y*36+x] = 0
		lower.solids[y*36+14] = 1
	lower.solids[23*36+11] = 0
	lower.solids[20*36+12] = 0
	for x in [12,13]:
		lower.solids[19*36+x] = 1
	# The top of the bank overlaps the low street. Its north lip hides the
	# feet of actors behind it, with an open notch for the stair mouth.
	var bank := []
	var rim := []
	for y in range(11):
		for x in range(28):
			bank.append([4+x,23+y,4,x,y])
	for x in range(28):
		rim.append([4+x,24,4,x,11])
	lower.tilemap_detail = detail([COBBLES, GRANITE, Nature.FLOOR, SOUTH_LANDING, SOUTH_RISE, SOUTH_CORNER], [
		{"name":"Cobbles","z":-5,"cells":cobbles},
		{"name":"SouthLanding","z":-2,"cells":landing},
		{"name":"SouthCorner","z":-1,"cells":corner},
		{"name":"SouthBank","z":-1,"cells":bank},
		{"name":"SouthBankRim","z":1600,"cells":rim},
		{"name":"Granite","z":0,"cells":granite},
	])
	# The original route and the linear lower street use the same four doorways.
	for building: Dictionary in lower.buildings:
		match building.id:
			"town-west-house":
				fit_sprite(building, FRONTAGES, Rect2i(0,0,440,273), 240, 288)
				building.closed_region = [336,600,440,273]
			"town-east-house":
				fit_sprite(building,FRONTAGES,Rect2i(928,0,432,245),892,288)
			"town-sw-house":
				fit_sprite(building,FRONTAGES,Rect2i(0,304,440,269),272,768)
			"town-se-house":
				fit_sprite(building,FRONTAGES,Rect2i(464,304,368,210),914,768)
	maps.town.buildings = lower.buildings.duplicate(true)
	for house: Dictionary in lower.buildings:
		if house.id == "town-sw-house":
			house.at[1] -= 16
			house.depth -= 16
			var shutter := Nature.sprite_data("south-house-shutter",FRONTAGES,Rect2i(275,445,124,71),Vector2(214,724),59)
			shutter.eras = ["present"]
			shutter.depth = house.depth + 1
			lower.props.append(shutter)
		elif house.id == "town-east-house":
			fit_sprite(house,"res://content/east-eaves-veranda.png",Rect2i(0,0,512,282),892,332)
			house.depth = 282 # Feet on the raised boards overlap the front wall.
	for prop: Dictionary in maps.town.props:
		if prop.id == "eave-crane":
			prop.at[1] = 235
			prop.thread = [880,222,240]
	for prop: Dictionary in lower.props:
		if prop.id in ["town-well-wet", "town-well-dry"]:
			# Two states share the same stone lip and its notch.
			fit_sprite(prop, WELL, Rect2i(112 if prop.id == "town-well-dry" else 0,0,100,135), 496, 668)
			prop.variant = prop.art
		elif prop.id == "sw-rockslide-top":
			prop.merge(Nature.sprite_data(prop.id,Nature.PORCHES,Rect2i(288,280,120,156),Vector2(434,739),64),true)
			prop.variant = prop.art
		elif prop.id == "sw-rockslide-bot":
			prop.merge(Nature.sprite_data(prop.id,Nature.PORCHES,Rect2i(170,280,91,160),Vector2(401,738),35),true)
			prop.variant = prop.art
		elif prop.id == "town-rubble-ribbon":
			prop.merge(Nature.sprite_data(prop.id,VILLAGE_DETAILS,KEEPSAKE_REGIONS["pl-rubble-ribbon"],Vector2(431,741),21),true)
			prop.depth = 738.5 # The upper edge of the ribbon stays underneath the larger slab.
			prop.variant = prop.art
		elif prop.id.ends_with("-rockslide-bot"):
			fit_sprite(prop,Nature.PORCHES,Rect2i(288,280,120,156),752,800)
			prop.variant = prop.art
	Nature.lower(lower)
	replace_fixtures(lower)
	maps.town.linear_layout = lower
	var workshop: Dictionary = maps["town-workshop"]
	install_room_floor(workshop, WORKSHOP, "LanternWorkshop")
	replace_fixtures(workshop)
	furnish_southeast_shop(maps["town-se-shop"], zones["town-se-shop"])
	furnish_shrine_hall(maps["shrine-hall"])
	zones["shrine-hall"].arrivalFacing["village-shrine"] = 3
	for upper in [false,true]:
		var key := "village-upper" if upper else "village-lane"
		var down := 13 if upper else 5
		var up := 8 if upper else 20
		var prev := "village-lane" if upper else "town"
		var next := "village-shrine" if upper else "village-upper"
		var objects := [
			point("go-"+prev,"下坡 · 坡中巷" if upper else "下坡 · 下街",down,15,"exit",1),
			point("go-"+next,"上坡 · 月见神社" if upper else "上坡 · 上街",up,1,"exit",1),
		]
		if upper:
			var photo := point("village-photo","照相馆的橱窗",22,6,"inspect",2)
			photo.focusAt = [753,184] # Lower-right edge of the central street photograph.
			objects.append(photo)
			objects.append(point("village-tree","老树",14,6))
			objects.append(point("village-view","眺望下街",6,11,"scenery",2))
		else:
			objects.append(point("village-rail","坡边的岩台",13,11,"scenery",4))
			var chime := point("village-eaves","檐下的风铃",5,6,"scenery",2)
			chime.focusAt = [176,171]
			objects.append(chime)
		maps[key] = terrace(upper,down,up)
		zones[key] = {"name":"上街" if upper else "坡中巷", "sub":"", "objects":objects,
			"spawn":[down,14], "arrivalFrom":{prev:[down,14],next:[up,2]},
			"arrivalFacing":{prev:3,next:0}}
	var precinct: Dictionary = maps.shrine.duplicate(true)
	precinct.gates.clear()
	var soil := []
	var courtyard := []
	for y in int(precinct.height):
		for x in int(precinct.width):
			soil.append([x,y,0,x,y])
			if y >= 6 and x >= 3 and x < 24:
				courtyard.append([x,y,1,x,y])
	precinct.tilemap = detail([Nature.FLOOR, SHRINE_COURT], [
		{"name":"WoodlandFloor","z":-7,"cells":soil},
		{"name":"Courtyard","z":-5,"cells":courtyard}])
	var approach := []
	stair_row(approach, 14, 22, UPPER_APPROACH, 0)
	stair_row(approach, 14, 23, FIRST_TREAD, 0)
	precinct.tilemap_detail = detail([GRANITE], [{"name":"Granite","z":-2,"cells":approach}])
	Nature.retarget_plants(precinct)
	replace_fixtures(precinct)
	maps["village-shrine"] = precinct
	zones["village-shrine"] = {"name":"月见神社","sub":"","spawn":[14,21],
		"arrivalFacing":{"village-upper":3}, "objects":[
			point("go-village-upper","下山 · 上街",14,22,"exit",1),
			point("village-hall","拜殿",14,8,"inspect"),
			point("village-lookout","俯看上街",11,21,"scenery",1),
			point("village-basin","手水舍",7,17)]}

static func install_room_floor(room: Dictionary, texture: String, layer_name: String) -> void:
	var cells := []
	for y in int(room.height):
		for x in int(room.width):
			cells.append([x,y,0,x,y])
	room.tilemap = detail([texture], [{"name":layer_name,"z":-6,"cells":cells}])

static func furnish_shrine_hall(room: Dictionary) -> void:
	var hall := room.duplicate(true)
	install_room_floor(hall, HALL_ROOM, "ShrineHall")
	for prop: Dictionary in hall.props:
		if not HALL_REGIONS.has(prop.id):
			continue
		var center_x: float = prop.at[0] + prop.extent[0] * 0.5
		var foot_y: float = prop.at[1] + prop.extent[1]
		fit_sprite(prop, HALL_FURNITURE, HALL_REGIONS[prop.id], center_x, foot_y)
		if prop.id == "sh-altar":
			prop.clearFlag = "linearCh3RiteSolved"
			prop.variant = prop.art
			prop.variant_region = [136,0,128,150]
	hall.lights = [{"x":7.03,"y":2.2,"radius":1.65,"power":0.14},
		{"x":7.97,"y":2.2,"radius":1.65,"power":0.14}]
	room.linear_layout = hall

static func shop_furniture(id: String, region: Rect2i, center_x: int, foot_y: int) -> Dictionary:
	var prop := {"id":id,"depth":foot_y-1}
	fit_sprite(prop, SOUTHEAST_PROPS, region, center_x, foot_y)
	prop.variant = prop.art
	return prop

static func furnish_southeast_shop(room: Dictionary, zone: Dictionary) -> void:
	install_room_floor(room, SOUTHEAST_ROOM, "SoutheastShop")
	room.props = [
		shop_furniture("shop-counter",Rect2i(0,0,206,112),142,127),
		shop_furniture("paper-rack",Rect2i(218,0,116,164),59,126),
		shop_furniture("standing-lamp",Rect2i(352,0,50,100),244,120),
		shop_furniture("waiting-stools",Rect2i(0,176,124,92),96,214),
		shop_furniture("packing-bench",Rect2i(140,176,62,116),208,217),
		shop_furniture("shipping-crates",Rect2i(218,176,120,100),55,253),
		shop_furniture("window-sill",Rect2i(0,304,156,54),215,272),
	]
	room.lights = [{"x":2.34,"y":0.52,"radius":2.25,"power":0.15},
		{"x":7.12,"y":2.23,"radius":2.0,"power":0.15}]
	for target: Dictionary in zone.objects:
		match target.id:
			"se-shop-counter": target.focusAt = [119,89]
			"se-lantern-rack": target.focusAt = [67,79]
			"se-stools": target.focusAt = [96,177]
	var dishes := point("se-window-dishes","窗边的碗碟",6,8)
	dishes.cells.append([7,8])
	dishes.focusAt = [216,254]
	dishes.sceneText = "木板支开了。左边摞着几只旧碟，右边搁着一只碗。碗口和碟沿都是同一圈蓝。"
	zone.objects.append(dishes)

static func terrace(upper: bool, down: int, up: int) -> Dictionary:
	var cells := []
	var paving := []
	var granite := []
	var cliffs := []
	var solid := []
	var m := {"width":W,"height":H,"spawn":[down,14],"solids":solid,"gates":[],
		"lights":[],"buildings":[],"scenery":[],"props":[],"water":[],
		"tilemap":detail([Nature.FLOOR],[{"name":"Terrace","z":-7,"cells":cells}])}
	for y in H:
		for x in W:
			var walk := x >= 2 and x < 25
			var band := 10 if upper else 0
			if y < 6:
				walk = y > 0 and absi(x-up) <= 1
				if y >= 3:
					cliffs.append([x,y,2,x,band+7+y-3])
			elif y >= 11:
				walk = y < 16 and absi(x-down) <= 1
			else:
				walk = walk and not ((not upper and x>=22 and y>=8) or (upper and x<=3 and y>=9))
			if y >= 10:
				cliffs.append([x,y,2,x,band+y-10])
			if walk and y >= 6 and y <= 10:
				paving.append([x,y,0,x-2,y-6])
			else:
				cells.append([x,y,0,x,y])
			solid.append(0 if walk else 1)
	for y in range(0,6):
		stair_row(granite, up, y, LAST_TREAD if y == 5 else y%4)
	stair_row(granite, up, 6, LOWER_APPROACH)
	stair_row(granite, down, 10, UPPER_APPROACH)
	for y in range(11,17):
		var course := y%4
		if y == 11:
			course = FIRST_TREAD
		stair_row(granite, down, y, course)
	m.tilemap_detail = detail([SLATE if upper else GRAVEL, GRANITE, CLIFF], [
		{"name":"Slate" if upper else "LaneGravel", "z":-6,"cells":paving},
		{"name":"RockFace","z":-4,"cells":cliffs},
		{"name":"Granite","z":-3,"cells":granite},
	])
	if upper:
		var studio := art(m,"studio",STUDIO.get_file().get_basename(),21,6,256,144,4,3)
		fit_sprite(studio, STUDIO, Rect2i(0,0,512,317), 688, 224)
		art(m,"old-tree","pl-ext-maple",14,6,132,132,0,0)
		var gate := art(m,"gate","",up,3,116,99)
		fit_sprite(gate,Nature.PORCHES,Rect2i(450,280,232,198),up*32+16,128)
		solid[3*W+up-1] = 1
		solid[3*W+up+1] = 1
		art(m,"west-flowers","pl-ext-hydrangea-pale",3,10,62,56)
		art(m,"east-garden","pl-ext-hydrangea-blue",24,10,50,44,0,0)
		var house := art(m,"west","",3,6,148,100,1,2)
		fit_sprite(house,FRONTAGES,Rect2i(0,600,296,234),112,224)
	else:
		var house := art(m,"west",FRONTAGES.get_file().get_basename(),5,6,224,126,3,3)
		fit_sprite(house, FRONTAGES, Rect2i(464,0,448,276), 176, 224)
		m.scenery.append({"id":"eave-wind-chime","art":WIND_CHIME.get_file().get_basename(),
			"at":[168,150],"extent":[16,30],"depth":224,"region":[0,0,32,60]})
		var east := art(m,"east","",13,6,218,117,3,3)
		fit_sprite(east,FRONTAGES,Rect2i(864,304,440,269),432,224)
		art(m,"garden-tree","pl-ext-maple",24,9,105,110)
		art(m,"garden-rock","pl-ext-rocks",22,9,47,49)
		art(m,"garden-flowers","pl-ext-hydrangea",23,10,78,54)
		art(m,"garden-fern","pl-ext-fern-a",22,8,39,36)
		art(m,"porch-flower","pl-ext-hydrangea-blue",9,6,46,41,0,0)
	for x in [1,4,11,16,23,25]:
		if absi(x-up)<3:
			continue
		art(m,"grove%d"%x,"pl-ext-cedar-tall" if x%2 else "pl-ext-pine-twin",x,3,89,128)
	for x in [1,25]:
		art(m,"border%d"%x,"pl-ext-cypress",x,9,78,93)
	for x in [up-2,up+2]:
		art(m,"shrub%d"%x,"pl-ext-hydrangea-blue",x,5,47,39)
	for x in [down-2,down+2]:
		art(m,"lamp%d"%x,"pl-town-lamp",x,11,24,65)
		m.lights.append({"x":x,"y":10.4,"power":0.16,"radius":2.6})
	m.lights.append({"x":21 if upper else 5,"y":6,"power":0.14,"radius":2.8})
	Nature.terrace(m, upper)
	return m

static func station_slope() -> Dictionary:
	var floor_cells := []
	var gravel := []
	var stairs := []
	var solids := []
	var map := {"width":W,"height":H,"spawn":SLOPE_TOWN_ENTRY,"solids":solids,"gates":[],
		"lights":[],"buildings":[],"scenery":[],"props":[],"water":[]}
	for y in H:
		for x in W:
			var landing := y >= 7 and y <= 9 and x >= 5
			var upper := y >= 1 and y <= 6 and absi(x-6) <= 1
			solids.append(int(not (landing or upper)))
			if landing:
				gravel.append([x,y,0,x,y])
			else:
				floor_cells.append([x,y,0,x,y])
	for y in range(7):
		stair_row(stairs,6,y,LAST_TREAD if y == 6 else y%4,0)
	stair_row(stairs,6,7,LOWER_APPROACH,0)
	map.tilemap = detail([SLOPE_WOODS],[
		{"name":"WoodlandFloor","z":-7,"cells":floor_cells},
		{"name":"SlopePath","z":-4,"cells":gravel}])
	map.tilemap.tile_size = 32
	map.tilemap_detail = detail([GRANITE],[{"name":"Granite","z":-3,"cells":stairs}])
	for x in [252,348,444,540,636,732]:
		map.scenery.append(Nature.sprite_data("iron-rail-%d"%x,"station-platform-fittings",Rect2i(0,320,192,58),Vector2(x+48,224),96))
	map.scenery.append(Nature.sprite_data("lower-street-sign",FRONTAGES,Rect2i(175,100,90,40),Vector2(799,222),35))
	map.scenery.append({"id":"upper-handrail","art":SLOPE_RAIL.get_file().get_basename(),"at":[248,69],
		"extent":[12,150],"depth":98})
	for cell: Vector2i in [Vector2i(8,6),Vector2i(25,6)]:
		art(map,"lamp-%d"%cell.x,"pl-town-lamp",cell.x,cell.y,22,58)
		map.lights.append({"x":cell.x,"y":cell.y-.6,"power":.23 if cell.x == 8 else .13,"radius":2.4 if cell.x == 8 else 1.5})
	Nature.retarget_plants(map)
	# x and y are root contacts. Complete silhouettes sort with actors by foot height.
	for tree: Vector4i in [Vector4i(173,415,91,2),Vector4i(246,405,113,0),Vector4i(383,417,83,1),
		Vector4i(474,397,104,2),Vector4i(579,437,107,0),Vector4i(690,404,94,1),Vector4i(831,418,113,2),
		Vector4i(123,506,110,0),Vector4i(279,491,103,1),Vector4i(393,536,120,0),Vector4i(513,489,96,1),
		Vector4i(654,533,121,2),Vector4i(765,488,99,0),Vector4i(873,535,119,1),
		Vector4i(217,580,120,2),Vector4i(485,584,108,1),Vector4i(774,583,118,0)]:
		var crown := Nature.sprite_data("cedar-%d"%tree.x,SLOPE_CEDARS,Rect2i(tree.w*128,0,128,144),Vector2(tree.x,tree.y),tree.z)
		crown.flip_h = tree.x % 2 == 1
		map.scenery.append(crown)
	return map

static func stair_row(cells: Array, axis: int, row: int, atlas_row: int, source := 1) -> void:
	# Columns 1–3 are treads. Outer columns are adjoining curb and earth.
	for column in range(5):
		cells.append([axis+column-2,row,source,column,atlas_row])

static func art(m: Dictionary,id: String,key: String,x: int,y: int,w: int,h: int,left := -1,right := -1) -> Dictionary:
	var base := (y+1)*32
	var asset := {"id":id,"art":key,"at":[x*32+16-w*0.5,base-h],"extent":[w,h],"depth":base-1}
	m.scenery.append(asset)
	if left>=0:
		for u in range(x-left,x+right+1):
			m.solids[y*W+u] = 1
	return asset

static func fit_sprite(asset: Dictionary, texture: String, region: Rect2i, center_x: float, foot_y: float) -> void:
	# A scene's footprint is independent of the cropped artwork.
	var size := Vector2(region.size) * 0.5
	asset.art = texture.get_file().get_basename()
	asset.region = [region.position.x, region.position.y, region.size.x, region.size.y]
	asset.extent = [size.x,size.y]
	asset.at = [center_x-size.x*0.5,foot_y-size.y]

static func replace_fixtures(room: Dictionary) -> void:
	for group: Array in [room.buildings, room.scenery, room.props]:
		for asset: Dictionary in group:
			var foot := Vector2(asset.at[0] + asset.extent[0] * .5, asset.at[1] + asset.extent[1])
			if KEEPSAKE_REGIONS.has(asset.art):
				fit_sprite(asset, VILLAGE_DETAILS, KEEPSAKE_REGIONS[asset.art], foot.x, foot.y)
			elif SHRINE_REGIONS.has(asset.art):
				fit_sprite(asset, SHRINE_ART, SHRINE_REGIONS[asset.art], foot.x, foot.y)
			elif WORKSHOP_REGIONS.has(asset.art):
				fit_sprite(asset, WORKSHOP_PROPS, WORKSHOP_REGIONS[asset.art], foot.x, foot.y)
			elif asset.id == "entrance-torii":
				asset.merge(Nature.sprite_data(asset.id, Nature.PORCHES, Rect2i(450,280,232,198), foot, 96),true)
			elif asset.id == "workshop-entry-fern":
				fit_sprite(asset, "res://content/station-office-waiting-props.png", Rect2i(192,192,42,62), foot.x, foot.y)
			else:
				continue
			if asset.has("variant"):
				asset.variant = asset.art
			if asset.id == "eave-crane":
				asset.at[1] += 14
				asset.thread = [884,222,248]
			elif asset.id == "repair-bench":
				asset.variant_region = [128,272,108,88]
			elif asset.id == "shrine-altar":
				asset.variant_region = [304,304,160,82]

static func dress_workshop_charger(view: Node, charging: bool) -> void:
	# The old kettle sits behind the workbench. The phone rests on the adjoining stool.
	view.add_art({"at":[77,151], "extent":[29,29], "region":[2,73,52,52], "depth":180}, "pl-rsw-2")
	var outlet := Node2D.new()
	outlet.name = "WorkshopCharger"
	outlet.position = CHARGER_FOCUS
	outlet.z_index = 446 # Just above the stool's surface, below anyone walking in front.
	view.world.add_child(outlet)
	outlet.draw.connect(func():
		outlet.draw_line(Vector2(-2,3), Vector2(5,1), Color("#734d31"))
		outlet.draw_polyline(PackedVector2Array([Vector2(-9,-7),Vector2(-15,-8),Vector2(-20,-16)]),Color("#5b4936"),1.0)
		outlet.draw_rect(Rect2(-9,-8,7,4), Color("#433629"))
		outlet.draw_rect(Rect2(-9,-8,7,3), Color("#c4ad83"))
		outlet.draw_rect(Rect2(-8,-7,1,1), Color("#4b4135"))
		outlet.draw_rect(Rect2(-5,-7,1,1), Color("#4b4135")))
	var handset := Node2D.new()
	handset.name = "Handset"
	outlet.add_child(handset)
	handset.visible = charging
	handset.draw.connect(func():
		handset.draw_polyline(PackedVector2Array([Vector2(-6,-6),Vector2(-9,-4),Vector2(-8,1),Vector2(-3,2)]),Color("#c1b8a8"),1.0))
	var phone := Sprite2D.new()
	phone.texture = preload("res://content/mio-room-phone.png")
	phone.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	phone.scale = Vector2(.62,.48)
	phone.rotation = -.18
	phone.position = Vector2(1,0)
	var resting := Color("#506261")
	phone.modulate = resting
	handset.add_child(phone)
	handset.visibility_changed.connect(func():
		if handset.is_visible_in_tree():
			phone.modulate = Color("#b0ddd2")
			if not view.reduced_motion:
				var dim := phone.create_tween()
				dim.tween_interval(.65)
				dim.tween_property(phone, "modulate", resting, .4))

static func detail(assets: Array, layers: Array) -> Dictionary:
	var sources := []
	for index in assets.size():
		sources.append({"id":index, "atlas":str(assets[index]).get_file().get_basename()})
	return {"tile_size":64, "sources":sources, "layers":layers}
