extends RefCounted

const FLOOR := "res://content/village-woodland-floor-64.png"
const VERGE := "res://content/village-terrace-verges-64.png"
const FOLIAGE := "res://content/village-vegetation-64.png"
const PORCHES := "res://content/village-porches.png"
const RIVER_BRIDGE := "res://content/village-river-bridge-64.png"
const LANTERN := Rect2i(0,304,53,132)
const HILLSIDE := "res://content/village-hillside-props.png"
const CEDAR := Rect2i(0,0,144,248)
const TWIN_CEDAR := Rect2i(224,0,142,248)
const MAPLE := Rect2i(448,0,216,212)
const PINE := Rect2i(672,0,216,222)
const BOULDERS := Rect2i(0,256,216,170)
const BENCH_BACK := Rect2i(224,256,216,108)
const BENCH_SIDE := Rect2i(448,256,95,248)
const NOTICE := Rect2i(672,256,216,204)
const HILLSIDE_REGIONS := {
	"pl-ext-cedar-tall": CEDAR, "pl-ext-pine-twin": TWIN_CEDAR,
	"pl-ext-maple": MAPLE, "pl-ext-cypress": PINE, "pl-ext-boulder": BOULDERS,
	"pl-town-notice": NOTICE,
}
const WATER := preload("res://content/village-creek-water-64.png")
const CREEK := preload("res://scripts/village_creek.gdshader")

enum Plant { FLOWERS, FERN, SHRUB, REEDS, STONES, IVY }

const PLANT_REGIONS := [
	Rect2i(0,0,150,85), Rect2i(176,0,148,84), Rect2i(352,0,144,87),
	Rect2i(0,144,130,102), Rect2i(176,144,148,72), Rect2i(352,144,152,59),
]
const REPLACE_PLANTS := {
	"pl-ext-hydrangea": Plant.FLOWERS, "pl-ext-hydrangea-blue": Plant.FLOWERS,
	"pl-ext-hydrangea-pale": Plant.FLOWERS, "pl-ext-fern-a": Plant.FERN,
	"pl-ext-fern-b": Plant.FERN, "pl-ext-bush": Plant.SHRUB,
	"pl-ext-reeds": Plant.REEDS, "pl-ext-rocks": Plant.STONES,
}

static func lower(map: Dictionary) -> void:
	var cover := []
	for y in int(map.height):
		for x in int(map.width):
			cover.append([x,y,2,x,y % 26])
	var bridge := []
	for layer: Dictionary in map.tilemap.layers:
		if layer.name == "Structure":
			for tile: Array in layer.cells:
				bridge.append([tile[0],tile[1],0,tile[0]-33,tile[1]-13])
	# A longer west-to-east span over the widening southern reach.
	for y in range(30,33):
		for x in range(24,32):
			bridge.append([x,y-int(map.south_rise_tiles),0,0 if x == 24 else (2 if x == 31 else 1),y-30])
	map.tilemap = {"tile_size":64,"sources":[{"id":0,"atlas":RIVER_BRIDGE.get_file().get_basename()}],
		"layers":[{"name":"Structure","z":-3,"cells":bridge}]}
	map.tilemap_detail.layers.push_front({"name":"WoodlandFloor","z":-7,"cells":cover})
	# The shallow bank ends just beyond the player's approach on column 33.
	map.east_river = Rect2(720,0,int(map.width)*32-720,int(map.height)*32)
	retarget_plants(map)
	# Keep the garden on the wall cap, clear of the classmates' feet in the lane.
	for item: Dictionary in map.scenery:
		match item.id:
			"tm-rk1": item.merge(sprite_data(item.id,HILLSIDE,BOULDERS,Vector2(471,700),29),true)
			"tm-h2": item.merge(sprite_data(item.id,FOLIAGE,PLANT_REGIONS[Plant.FLOWERS],Vector2(472,677),37),true)
			"ts-f1": item.merge(sprite_data(item.id,FOLIAGE,PLANT_REGIONS[Plant.FERN],Vector2(459,693),32),true)
			"ts-h1": item.merge(sprite_data(item.id,FOLIAGE,PLANT_REGIONS[Plant.SHRUB],Vector2(449,665),39),true)
	plantings(map, [
		[Plant.IVY, 115,294,64], [Plant.IVY, 358,289,72],
		[Plant.FERN, 363,258,49], [Plant.IVY, 422,318,69],
		[Plant.FERN, 533,234,39], [Plant.IVY, 521,280,31],
		[Plant.IVY, 670,255,33], [Plant.FLOWERS, 684,288,53],
		[Plant.SHRUB, 760,290,55], [Plant.IVY, 794,315,54],
		[Plant.IVY, 276,555,80], [Plant.FERN, 364,586,61],
		[Plant.IVY, 444,587,57], [Plant.IVY, 692,572,57],
		[Plant.IVY, 783,555,72], [Plant.FERN, 900,610,63],
		[Plant.IVY, 1003,572,69], [Plant.REEDS, 1056,526,38],
		[Plant.STONES, 1063,542,28], [Plant.STONES, 1060,594,45],
		[Plant.IVY, 1036,615,46], [Plant.REEDS, 1066,686,42],
		[Plant.REEDS, 1071,766,36], [Plant.IVY, 1002,703,67],
		[Plant.FERN, 498,853,38], [Plant.SHRUB, 514,889,46], [Plant.IVY, 725,853,30],
		[Plant.FLOWERS, 723,890,46], [Plant.REEDS, 789,916,36], [Plant.STONES, 749,920,30],
		[Plant.REEDS, 786,1077,57], [Plant.STONES, 691,1084,61], [Plant.FERN, 603,1089,65],
		[Plant.SHRUB, 481,999,69], [Plant.REEDS, 808,1106,44],
		[Plant.IVY, 170,812,52], [Plant.IVY, 343,808,47], [Plant.IVY, 509,804,31],
		[Plant.FERN, 757,841,42], [Plant.IVY, 459,707,23],
		[Plant.FERN, 205,906,38], [Plant.STONES, 346,901,31], [Plant.FERN, 266,871,48],
	])
	map.scenery.append(sprite_data("approach-cedars",HILLSIDE,TWIN_CEDAR,Vector2(421,969),98))
	map.scenery.append(sprite_data("approach-cedar",HILLSIDE,CEDAR,Vector2(410,1052),76))
	map.scenery.append(sprite_data("bend-rocks",HILLSIDE,BOULDERS,Vector2(547,1057),77))
	var baskets := sprite_data("lantern-supplies",PORCHES,Rect2i(64,304,96,52),Vector2(334,287),40.0)
	baskets.depth = 290
	map.scenery.append(baskets)

static func terrace(map: Dictionary, upper: bool) -> void:
	var edge := []
	for tile: Array in map.tilemap_detail.layers[0].cells:
		edge.append([tile[0],tile[1],3,tile[3],tile[4] + (5 if upper else 0)])
	map.tilemap_detail.sources.append({"id":3, "atlas":VERGE.get_file().get_basename()})
	map.tilemap_detail.layers.append({"name":"TerraceVerge", "z":-5, "cells":edge})
	retarget_plants(map)
	if upper:
		# Long axis north/south, seat opens west toward the photo shop forecourt.
		map.scenery.append(sprite_data("east-bench",HILLSIDE,BENCH_SIDE,Vector2(752,349),25.0))
		for y in [9,10]:
			map.solids[y * int(map.width) + 23] = 1
		plantings(map, [
			[Plant.FERN, 195,170,57], [Plant.IVY, 163,199,53],
			[Plant.IVY, 346,197,65], [Plant.SHRUB, 445,221,56],
			[Plant.IVY, 500,227,54], [Plant.IVY, 835,219,64],
			[Plant.FERN, 123,319,43], [Plant.FLOWERS, 101,337,72],
			[Plant.IVY, 64,353,87], [Plant.IVY, 206,365,61],
			[Plant.IVY, 562,368,65], [Plant.IVY, 672,365,72],
			[Plant.STONES, 808,352,58], [Plant.FERN, 820,328,64],
			[Plant.IVY, 796,371,61],
		])
	else:
		# The back faces the rock edge; the seat is accessible from row 9.
		map.scenery.append(sprite_data("overlook-bench",HILLSIDE,BENCH_BACK,Vector2(336,351),83.0))
		for x in [9,10,11]:
			map.solids[10 * int(map.width) + x] = 1
		plantings(map, [
			[Plant.IVY, 59,224,64], [Plant.FERN, 73,208,48],
			[Plant.IVY, 286,225,49], [Plant.FLOWERS, 314,224,60],
			[Plant.IVY, 538,230,57], [Plant.FERN, 566,220,51],
			[Plant.IVY, 707,209,43], [Plant.IVY, 811,226,64],
			[Plant.SHRUB, 795,272,73], [Plant.IVY, 714,295,72],
			[Plant.FERN, 737,324,75], [Plant.STONES, 820,344,71],
			[Plant.IVY, 768,365,83], [Plant.IVY, 480,369,68],
			[Plant.IVY, 277,365,57], [Plant.IVY, 60,366,78],
		])

static func retarget_plants(map: Dictionary) -> void:
	for entries: Array in [map.scenery, map.props]:
		for placement: Dictionary in entries:
			var key: String = placement.art
			if key != "pl-town-lamp" and not HILLSIDE_REGIONS.has(key) and not REPLACE_PLANTS.has(key):
				continue
			var region: Rect2i
			var atlas := FOLIAGE
			var width: float = placement.extent[0]
			if key == "pl-town-lamp":
				atlas = PORCHES
				region = LANTERN
			elif HILLSIDE_REGIONS.has(key):
				atlas = HILLSIDE
				region = HILLSIDE_REGIONS[key]
				width = minf(width, float(placement.extent[1])*region.size.x/region.size.y)
			else:
				region = PLANT_REGIONS[REPLACE_PLANTS[key]]
			var foot := Vector2(placement.at[0]+placement.extent[0]*0.5, placement.at[1]+placement.extent[1])
			var updated := sprite_data(placement.id,atlas,region,foot,width)
			updated.depth = placement.depth
			updated.flip_h = key != "pl-town-notice" and int(foot.x) % 3 == 0
			if placement.get("variant","") == key:
				placement.variant = updated.art
			placement.merge(updated,true)

static func plantings(map: Dictionary, positions: Array) -> void:
	for index in positions.size():
		var entry: Array = positions[index]
		var asset := sprite_data("wild-plant-%d" % index, FOLIAGE, PLANT_REGIONS[entry[0]], Vector2(entry[1],entry[2]),entry[3])
		asset.flip_h = index % 2 == 1
		if entry[0] == Plant.IVY:
			asset.depth = -1.0
		map.scenery.append(asset)

static func sprite_data(id: String, texture: String, region: Rect2i, contact: Vector2, width: float) -> Dictionary:
	var size := Vector2(region.size) * (width / region.size.x)
	return {"id":id,"art":texture.get_file().get_basename(),
		"region":[region.position.x,region.position.y,region.size.x,region.size.y],
		"at":[contact.x-size.x*0.5,contact.y-size.y],"extent":[size.x,size.y],"depth":contact.y}

static func draw_river(world: Node2D, channel: Rect2, rainy: bool, still: bool) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = CREEK
	material.set_shader_parameter("water_tex", WATER)
	material.set_shader_parameter("channel_size", channel.size)
	material.set_shader_parameter("rainy", rainy)
	material.set_shader_parameter("calm", float(still))
	var patch := ColorRect.new()
	patch.name = "EastRiver"
	patch.position = channel.position
	patch.size = channel.size
	patch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	patch.z_index = -4
	patch.material = material
	world.add_child(patch)
	return material
