extends RefCounted

const ROOM := "res://content/class-sunset.png"
const PLAIN := "res://content/class-plain.png"
const BOOKS := "res://content/class-blue.png"
const MIO := "res://content/class-mio.png"
const BAG := "res://content/class-bag.png"
const CASE := "res://content/class-green.png"
const PODIUM := "res://content/class-podium.png"

# The north fixtures are part of the wall. Only furniture with a walkable
# row behind it needs an independent depth. Keep the original save coordinates.
static func install(maps: Dictionary) -> void:
	var room: Dictionary = maps["prologue-school"].duplicate(true)
	var tiles := []
	for y in int(room.height):
		for x in int(room.width):
			tiles.append([x,y,0,x,y])
	room.tilemap = {"tile_size":64,"sources":[{"id":0,"atlas":ROOM.get_file().get_basename()}],
		"layers":[{"name":"Sunset","z":-6,"cells":tiles}]}
	room.props.clear()
	room.lights = [{"x":4,"y":4,"radius":4.5,"power":0.08}]
	furniture(room,"pro-podium",PODIUM,10,4)
	var desks := [[3,5,BAG],[6,5,BOOKS],[3,7,MIO],[6,7,CASE],
		[9,7,PLAIN],[3,9,PLAIN],[6,9,BAG],[9,9,BOOKS]]
	for i in desks.size():
		furniture(room,"pro-desk-%d" % (i+1),desks[i][2],desks[i][0],desks[i][1])
	maps["prologue-school"].linear_layout = room

static func furniture(room: Dictionary, id: String, art: String, x: int, y: int) -> void:
	var size: Vector2 = load(art).get_size() * 0.5
	var base := (y+1)*32-2
	room.props.append({"id":id,"art":art.get_file().get_basename(),
		"at":[x*32+16-size.x*0.5,base-size.y],"extent":[size.x,size.y],"depth":base-1})

static func mark_notebook(desk: Sprite2D) -> void:
	# Local desk texels. The reader sits south of the page, pen on the left.
	var notes := Node2D.new()
	notes.draw.connect(func():
		var ink := Color("#414667b5")
		notes.draw_rect(Rect2(41,8,9,2),ink)
		notes.draw_rect(Rect2(40,11,13,1),Color("#ad665882"))
		for mark: Rect2 in [Rect2(40,14,5,1),Rect2(47,14,6,1),Rect2(40,17,9,1),
			Rect2(51,17,3,1),Rect2(40,20,6,1),Rect2(24,9,8,1),Rect2(26,12,5,1)]:
			notes.draw_rect(mark,ink)
		notes.draw_line(Vector2(16,20),Vector2(20,21),Color("#48517466"),1.6,true))
	desk.add_child(notes)

static func pin_timetable(world: Node2D) -> void:
	var paper := Node2D.new()
	paper.position = Vector2(460,49)
	paper.z_index = -2
	paper.draw.connect(func():
		paper.draw_rect(Rect2(1,1,16,28),Color("#563732"))
		paper.draw_rect(Rect2(0,0,16,28),Color("#ffeaca"))
		paper.draw_rect(Rect2(2,4,12,3),Color("#495e6c"))
		for y in range(10,24,3):
			paper.draw_rect(Rect2(3,y,4,1),Color("#625754"))
			paper.draw_rect(Rect2(9,y,4,1),Color("#625754"))
		paper.draw_rect(Rect2(2,24,12,1),Color("#ac4138"))
		paper.draw_circle(Vector2(8,2),1.3,Color("#be4737")))
	world.add_child(paper)
