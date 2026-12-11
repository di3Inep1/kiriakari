extends RefCounted

const BankArt := preload("res://scripts/village_terraces.gd")
const Nature := preload("res://scripts/village_nature.gd")
const BANK := "school-east-bank"
const COURT := "school-courtyard"
const ENTRY := "school-entrance"
const HALL := "school-corridor"
const ARCHIVE := "archive"
const AISLE_SEAT := Vector2i(11,8)
const WING_DOORS := [Vector2i(4,2),Vector2i(11,2)]
const INSPECTION_CELLS := {"cls-mio-desk":AISLE_SEAT,"cls-shiori-desk":Vector2i(3,6),
	"inf-records":Vector2i(6,4),"go-tower-trail":Vector2i(16,2),
	"cor-speaker":Vector2i(13,2),"cor-window":Vector2i(7,3)}
enum Detail { BENCH, BEANS, BASIN, ARROW, LEAF, LANTERN, BOARDED, BOOTH_VIEW, SHUT_DOOR, HOOKS,
	SHOES, TRANSFER, FORMS, REGISTER, LEFT_DESK, RIGHT_DESK, CONSOLE, TAPES, GLASSES, SEEDLINGS, SCREEN,
	FOLDED_LEAF, FRESH_BOARDS, SHOE_CUPBOARD, CLASS_VIEW, CLINIC_VIEW, BRIDGE_WINDOW, CLOSURE_NOTICE,
	INTAKE, CLEANING_CART, BENCH_FRONT, LIBRARY_VIEW, HALL_VIEW, CLOAK_BENCH, WASHBASIN, MEDICAL_TROLLEY,
	WAITING_BENCH, RADIATOR, TRANSFER_DOOR, WALL_SCONCE, FERN }
const CONTACT_WIDTH := {Detail.BENCH:100,Detail.BEANS:82,Detail.BASIN:62,Detail.ARROW:18,Detail.LANTERN:16,
	Detail.SHOES:88,Detail.SHOE_CUPBOARD:85,Detail.REGISTER:57,Detail.LEFT_DESK:38,Detail.RIGHT_DESK:38,
	Detail.CONSOLE:86,Detail.TAPES:32,Detail.SCREEN:43,Detail.CLEANING_CART:34,Detail.CLOAK_BENCH:52,
	Detail.MEDICAL_TROLLEY:25,Detail.WAITING_BENCH:70,Detail.RADIATOR:46,Detail.FERN:25}
const NEW_ZONES := [BANK, COURT, ENTRY]
# Neighbours are physical doors. The archive's east door meets the teaching wing's west door.
const LINKS := {
	"town":[BANK], BANK:["town",COURT], COURT:[BANK,ENTRY], ENTRY:[COURT,ARCHIVE,HALL],
	ARCHIVE:[ENTRY,HALL], HALL:[ENTRY,ARCHIVE,"school-classroom","school-infirmary"],
	"school-classroom":[HALL], "school-infirmary":[HALL],
}
const FLOOR := "res://content/school-surfaces-64.png"
const FITTINGS := "res://content/school-fittings.png"
const LIBRARY_FITTINGS := "res://content/school-library-fittings.png"
const EXTERIOR := "res://content/school-frontages.png"
const RIVERBANK := "res://content/school-east-bank.png"
const YARD := "res://content/school-yard.png"
const DETAILS := "res://content/school-details.png"
const FIT_SIZES := [Vector2i(160,92),Vector2i(140,150),Vector2i(88,136),Vector2i(88,136),
	Vector2i(96,95),Vector2i(96,95),Vector2i(96,126),Vector2i(144,114),
	Vector2i(182,106),Vector2i(128,96),Vector2i(158,104),Vector2i(68,91),
	Vector2i(116,120),Vector2i(184,100),Vector2i(124,148),Vector2i(87,100),
	Vector2i(66,144),Vector2i(59,140),Vector2i(182,82),Vector2i(56,114),
	Vector2i(73,128),Vector2i(65,105),Vector2i(48,132),Vector2i(125,105)]
const ROOM_STYLE := {
	"pl-sch-window":[0,58,38],"pl-arch-bookshelf":[1,55,75],"pl-sch-sealed-door":[3,44,65],
	"pl-sch-desk":[4,38,37],"pl-sch-desk-messy":[5,38,37],"pl-sch-medcab":[6,43,52],
	"pl-arch-bulletin":[9,47,33],"pl-sch-console":[10,75,53],"pl-arch-reading-table":[12,52,48],
	"pl-arch-ledger-desk":[12,55,50],"pl-arch-front-desk":[13,123,55],"pl-arch-cabinet-locked":[14,54,65],
	"pl-arch-trolley":[15,28,31],"pl-sch-bed":[16,42,66],"pl-sch-mirror":[17,25,57],
	"pl-sch-blackboard":[18,96,42],"pl-arch-clock":[19,18,37],"pl-arch-filing-cabinet":[20,31,51],
	"pl-arch-chair":[21,20,28],"pl-arch-ladder":[22,18,53],"pl-arch-recorder-desk":[23,54,49],
}

static func install(maps: Dictionary, zones: Dictionary) -> void:
	maps[BANK] = east_bank()
	maps[COURT] = courtyard()
	maps[ENTRY] = entrance()
	zones[BANK] = {"name":"东岸坡路","sub":"","spawn":[2,11],"arrivalFrom":{"town":[2,11],COURT:[13,1]},
		"arrivalFacing":{"town":2,COURT:0},"objects":[
			BankArt.point("go-town","沿白栏过桥 · 下街",0,11,"exit"),BankArt.point("go-"+COURT,"坡顶小路 · 旧校门前",13,0,"exit"),
			BankArt.point("ch4-bank-rail","桥栏下的白漆",3,10),BankArt.point("ch4-bank-stone","挡土墙上的校界石",15,5)]}
	zones[COURT] = {"name":"旧校侧门与前院","sub":"","spawn":[7,13],"arrivalFrom":{BANK:[7,13],ENTRY:[13,7]},
		"arrivalFacing":{BANK:3,ENTRY:0},"objects":[
			BankArt.point("go-"+BANK,"下坡 · 东岸小桥",7,15,"exit",1),BankArt.point("go-"+ENTRY,"正面玄关",13,6,"exit"),
			BankArt.point("ch4-side-latch","侧门的小插销",7,11,"inspect"),BankArt.point("ch4-gate-crest","正门上的梅花校印",11,11),
			BankArt.point("ch4-yard-arrow","树下的避难路牌",6,8),BankArt.point("ch4-yard-beans","水槽边的班级豆圃",18,8)]}
	zones[ENTRY] = {"name":"旧校玄关","sub":"","spawn":[8,8],
		"arrivalFrom":{COURT:[8,8],ARCHIVE:[4,3],HALL:[12,3]},"arrivalFacing":{COURT:3,ARCHIVE:0,HALL:0},
		"objects":[BankArt.point("go-"+COURT,"换鞋处 · 前院",8,10,"exit"),
			BankArt.point("go-archive","西口 · 旧校书库",4,2,"exit"),BankArt.point("go-"+HALL,"东口 · 教学长廊",12,2,"exit"),
			BankArt.point("ch4-shoes","靠墙的小鞋柜",2,6),BankArt.point("ch4-directory","梅花校印 · 避难导向牌",8,2,"inspect")]}
	zones.town.arrivalFrom[BANK] = [33,14]
	zones.town.arrivalFacing[BANK] = 1
	zones.archive.arrivalFrom[ENTRY] = [10,15]
	zones.archive.arrivalFacing[ENTRY] = 3
	zones[HALL].linearArrivalFrom = zones[HALL].arrivalFrom.merged({ENTRY:[2,8],ARCHIVE:[1,5]},true)
	zones[HALL].linearArrivalFacing = zones[HALL].arrivalFacing.merged({ENTRY:3,ARCHIVE:2},true)
	zones[ARCHIVE].linearArrivalFrom = zones[ARCHIVE].arrivalFrom.merged({HALL:[17,6]},true)
	zones[ARCHIVE].linearArrivalFacing = zones[ARCHIVE].arrivalFacing.merged({HALL:1},true)
	for id: String in [ARCHIVE,HALL,"school-classroom","school-infirmary","school-broadcast"]:
		maps[id].linear_layout = school_room(maps[id],id)

static func blank(w: int, h: int, spawn: Array) -> Dictionary:
	var solids := []
	solids.resize(w*h)
	solids.fill(1)
	return {"width":w,"height":h,"spawn":spawn,"solids":solids,"gates":[],"lights":[],"draw_exit_fade":false,
		"buildings":[],"scenery":[],"props":[],"water":[]}

static func open_rect(m: Dictionary, rect: Rect2i) -> void:
	for y in range(rect.position.y,rect.end.y):
		for x in range(rect.position.x,rect.end.x):
			m.solids[y*int(m.width)+x] = 0

static func tiles(name: String, z: int, cells: Array) -> Dictionary:
	return {"name":name,"z":z,"cells":cells}

static func fixture(id: String, slot: int, x: float, foot: float, width: float, height: float) -> Dictionary:
	var size: Vector2i = FIT_SIZES[slot]
	var sheet := FITTINGS if slot<12 else LIBRARY_FITTINGS
	var item := {"id":id,"art":sheet.get_file().get_basename(),"region":[slot%4*192,floori((slot%12)/4.0)*160,size.x,size.y],
		"at":[x-width*.5,foot-height],"extent":[width,height],"depth":foot-1}
	if slot in [1,4,5,6,7,10,12,13,14,15,16,20,21,22,23]: item.contact_width = width
	return item

static func frontage(id: String, part: Rect2i, x: float, foot: float, width: int, height: int) -> Dictionary:
	return {"id":id,"art":EXTERIOR.get_file().get_basename(),"region":[part.position.x,part.position.y,part.size.x,part.size.y],
		"at":[x-width*.5,foot-height],"extent":[width,height],"depth":foot-1}

static func detail(id: String, slot: Detail, x: float, foot: float) -> Dictionary:
	var item := {"id":id,"art":DETAILS.get_file().get_basename(),"region":[int(slot)%6*256,floori(int(slot)/6.0)*192,256,192],
		"at":[x-64,foot-96],"extent":[128,96],"depth":foot-1}
	if CONTACT_WIDTH.has(slot): item.contact_width = CONTACT_WIDTH[slot]
	return item

static func wings_open(step: String) -> bool:
	return step in ["ch4_records","ch4_seal","ch4_report"]

static func school_gates(m: Dictionary, side_x: int, foot: int, left: int, right: int) -> void:
	var main_x := side_x + 128
	m.scenery.append(frontage("pedestrian-gate",Rect2i(320,320,240,180),side_x,foot,84,53))
	m.scenery.append(frontage("main-gate",Rect2i(0,320,310,180),main_x,foot,124,61))
	var leaf := detail("gate-on-latch",Detail.LEAF,side_x,foot-1)
	leaf.hideWhenFlag = "linearCh4SideGate"
	m.props.append(leaf)
	var folded := detail("gate-on-hinge",Detail.FOLDED_LEAF,side_x-15,foot-1)
	folded.showWhenFlag = "linearCh4SideGate"
	m.props.append(folded)
	for span: Array in [[left,side_x-41],[side_x+41,main_x-61],[main_x+61,right]]:
		var x: int = span[0]
		while x < int(span[1]):
			var w := mini(69,int(span[1])-x)
			var part := Rect2i(576,320,320,120)
			# Clip the final bay at its true picket spacing, beside the masonry.
			part.size.x = roundi(320.0*w/69)
			m.scenery.append(frontage("boundary-%d"%x,part,x+w*.5,foot,w,33))
			x += w

static func saya_at_latch(view: Node) -> void:
	var feet: Vector2 = view.feet(Vector2(7.78,11.7))
	var frame: Texture2D = view.actor_frame(7,1)
	var size := Vector2(56*frame.get_width()/float(frame.get_height()),56)
	view.sprite(view.shadow_texture,feet-Vector2(12,4),feet.y-2,Vector2(24,7))
	var saya: Sprite2D = view.sprite(frame,feet-Vector2(size.x*.5,size.y),feet.y,size)
	saya.name = "SayaAtSideGate"

static func river_gain(tile: Vector2i) -> float:
	var distance := maxi(tile.x-4,0) + maxi(11-tile.y,0)*1.25
	return clampf(1.0-distance/24.0,.04,1.0)

static func east_bank() -> Dictionary:
	var m := blank(24,16,[2,11])
	open_rect(m,Rect2i(0,11,8,1))
	open_rect(m,Rect2i(8,10,7,3))
	open_rect(m,Rect2i(12,1,3,11))
	open_rect(m,Rect2i(13,0,1,1))
	var bank := []
	var stairs := []
	var bridge := []
	for y in int(m.height):
		for x in int(m.width):
			bank.append([x,y,0,x,y])
	# The upper two rows are the path before the school, beyond the last riser.
	for y in range(2,11):
		for x in range(11,16):
			if y == 5 and x in [12,13,14]: continue
			stairs.append([x,y,1,x-11,BankArt.LOWER_APPROACH if y==10 else y%4])
	for x in range(6):
		for row in range(3):
			bridge.append([x,row+10,2,2 if x==5 else 1,row])
	m.tilemap = {"tile_size":32,"sources":[{"id":0,"atlas":RIVERBANK.get_file().get_basename()}],"layers":[tiles("Riverbank",-8,bank)]}
	m.tilemap_detail = BankArt.detail([FLOOR,BankArt.GRANITE,Nature.RIVER_BRIDGE],[
		tiles("BankBridge",-4,bridge),tiles("BankStairs",-3,stairs)])
	var abutment := frontage("bridge-stone-abutment",Rect2i(344,592,320,272),240,443,160,136)
	abutment.depth = -2
	m.scenery.append(abutment)
	var landing := frontage("granite-resting-platform",Rect2i(688,592,192,64),432,192,96,32)
	landing.depth = -2
	m.scenery.append(landing)
	for y in range(64,331,64):
		var length := mini(64,331-y)
		var drain := frontage("stone-drain-%d"%y,Rect2i(320,504,16,2*length),369,y+length,8,length)
		drain.depth = -1
		m.scenery.append(drain)
	var intake := detail("drain-grate",Detail.INTAKE,369,340)
	intake.depth = -.5
	m.scenery.append(intake)
	for x in [520,600]:
		var wall := frontage("retaining-wall-%d"%x,Rect2i(560,504,240,68),x,194,81,23)
		wall.depth = 171
		m.scenery.append(wall)
	m.scenery.append(frontage("bank-marker",Rect2i(904,320,43,92),495,187,21,44))
	m.scenery.append(detail("bridge-street-lamp",Detail.LANTERN,23,347))
	m.lights.append({"x":.22,"y":9.55,"radius":1.2,"power":.29})
	for info: Array in [[5,5,92],[19,11,115],[21,13,125]]:
		m.scenery.append(Nature.sprite_data("bank-tree-%d-%d"%[info[0],info[1]],Nature.HILLSIDE,Nature.CEDAR,
			Vector2(info[0]*32+16,info[1]*32+25),info[2]))
	return m

static func courtyard() -> Dictionary:
	var m := blank(23,16,[7,13])
	open_rect(m,Rect2i(2,7,19,4))
	open_rect(m,Rect2i(12,6,3,1))
	open_rect(m,Rect2i(7,11,1,1))
	open_rect(m,Rect2i(3,12,16,4))
	for cell: Vector2i in [Vector2i(3,8),Vector2i(4,8),Vector2i(5,8),Vector2i(6,8),
		Vector2i(17,8),Vector2i(18,8),Vector2i(19,8),Vector2i(20,8)]:
		m.solids[cell.y*23+cell.x] = 1
	m.gates.append({"cells":[[7,11]],"untilFlag":"linearCh4SideGate"})
	var cover := []
	for y in int(m.height):
		for x in int(m.width):
			cover.append([x,y,0,x,y])
	m.tilemap = {"tile_size":32,"sources":[{"id":0,"atlas":YARD.get_file().get_basename()}],"layers":[tiles("YardGravel",-8,cover)]}
	var steps := frontage("worn-porch-steps",Rect2i(344,504,208,86),432,239,100,43)
	steps.depth = -2
	m.scenery.append(steps)
	m.buildings.append(frontage("school-front",Rect2i(0,0,960,312),432,201,522,175))
	m.buildings.append(frontage("west-library-wing",Rect2i(0,504,320,320),160,222,145,170))
	m.buildings.append(frontage("east-class-wing",Rect2i(0,504,320,320),653,222,131,163))
	school_gates(m,240,373,0,736)
	var planter := detail("tree-bench",Detail.BENCH,143,277)
	planter.depth = 241
	m.scenery.append(planter)
	m.scenery.append(detail("evacuation-arrow",Detail.ARROW,205,277))
	m.scenery.append(detail("class-beans",Detail.BEANS,572,280))
	m.scenery.append(detail("school-basin",Detail.BASIN,647,278))
	m.scenery.append(Nature.sprite_data("bench-maple",Nature.HILLSIDE,Nature.MAPLE,Vector2(136,254),107))
	m.scenery.append(detail("front-of-tree-bench",Detail.BENCH_FRONT,143,277))
	for info: Array in [[1,7,91],[21,13,113],[1,15,86]]:
		m.scenery.append(Nature.sprite_data("yard-tree-%d-%d"%[info[0],info[1]],Nature.HILLSIDE,Nature.MAPLE,
			Vector2(info[0]*32+16,info[1]*32+20),info[2]))
	return m

static func entrance() -> Dictionary:
	var m := blank(17,11,[8,8])
	open_rect(m,Rect2i(1,3,15,7))
	for cell: Vector2i in [Vector2i(4,2),Vector2i(12,2),Vector2i(8,10)]:
		m.solids[cell.y*17+cell.x] = 0
	for x in [1,2,3,13,14,15]: m.solids[6*17+x] = 1
	interior_shell(m,ENTRY)
	m.scenery.append(detail("archive-passage",Detail.LIBRARY_VIEW,144,95))
	m.scenery.append(detail("teaching-passage",Detail.HALL_VIEW,400,95))
	m.scenery.append(fixture("evacuation-board",9,272,91,72,54))
	for x in [72,472]: m.scenery.append(fixture("entrance-window-%d"%x,0,x,88,53,34))
	m.scenery.append(detail("shoes-by-the-wall",Detail.SHOES,80,222))
	m.scenery.append(detail("closed-shoe-locker",Detail.SHOE_CUPBOARD,465,222))
	m.scenery.append({"id":"raised-shoe-threshold","art":FLOOR.get_file().get_basename(),"region":[0,512,64,8],
		"at":[32,222],"extent":[480,4],"depth":-1})
	m.scenery.append(detail("low-hooks-and-rope",Detail.HOOKS,200,93))
	var notice := detail("new-closure-notice",Detail.CLOSURE_NOTICE,320,85)
	notice.eras = ["0715"]
	m.props.append(notice)
	m.signs = [["书库",144,24],["教学翼",400,24]]
	return m

# Floors run beneath furniture. Cutaway walls leave the physical thresholds open.
static func interior_shell(m: Dictionary, id: String) -> void:
	m.draw_exit_fade = false
	var floor := []
	var walls := []
	var trim := []
	var w := int(m.width)
	var h := int(m.height)
	var left := 1 if id == ARCHIVE else 0
	var right := w-1-left
	var bottom := h-1-left
	for y in range(0,bottom+1):
		for x in range(left,right+1):
			var edge := x == left or x == right or y == bottom
			var opening := int(m.solids[y*w+x]) == 0
			var mat := 4 if id == HALL else 0
			if id == ENTRY and y >= 7: mat = 8
			if id == "school-broadcast" and y == 9: mat = 4
			if y > 2 or opening:
				floor.append([x,y,0,mat+x%4,y%4])
			if y in [1,2] and not (edge and opening):
				walls.append([x,y,0,x%4,3+y])
			if y == 0 or (edge and not opening):
				trim.append([x,y,0,0 if y == 0 or y == bottom else (1 if x==left else 2),8])
	m.tilemap = BankArt.detail([FLOOR],[tiles("SchoolFloor",-6,floor),tiles("Wainscot",-5,walls),tiles("TimberCutaway",-4,trim)])

static func school_room(base: Dictionary, id: String) -> Dictionary:
	var m := base.duplicate(true)
	var positions := {}
	if id == ARCHIVE:
		m.solids[6*int(m.width)+1] = 1
		m.solids[6*int(m.width)+18] = 0
		m.scenery.append(detail("archive-transfer-door",Detail.TRANSFER_DOOR,528,97))
		m.signs = [["侧门",528,24],["教学翼",559,214]]
		for x in [176,416]: m.scenery.append(fixture("library-window-%d"%x,0,x,84,51,32))
	if id == HALL:
		open_rect(m,Rect2i(0,5,3,1))
		m.solids[5*int(m.width)+21] = 1
		m.solids[9*int(m.width)+2] = 0
		for x in [9,15]: m.solids[7*int(m.width)+x] = 0
		for x in [3,4]: m.solids[7*int(m.width)+x] = 1
		m.scenery.append(detail("hall-waiting-bench",Detail.WAITING_BENCH,336,281))
		for x in [9,10,11]: m.solids[8*int(m.width)+x] = 1
		m.scenery.append(detail("hall-radiator",Detail.RADIATOR,240,122))
		for x in [6,7,8]: m.solids[3*int(m.width)+x] = 1
		m.gates.append({"cells":[[18,2]],"eras":["present","0715","0716","0717"]})
		m.signs = [["一年甲班",144,24],["保健室",368,24],["乙三 · 广播室",592,24],["书库",44,150],["玄关",80,308]]
		var speaker := fixture("speaker-leads",11,432,97,24,40)
		speaker.eras = ["present"]
		m.props.append(speaker)
		var live := fixture("speaker-connected",11,432,83,24,26)
		live.region[3] = 59
		live.eras = ["0715","0712"]
		m.props.append(live)
		var open_booth := detail("booth-in-sight",Detail.BOOTH_VIEW,592,97)
		open_booth.eras = ["0712"]
		m.props.append(open_booth)
		var fresh := detail("newly-nailed-boards",Detail.FRESH_BOARDS,592,97)
		fresh.eras = ["0715"]
		m.props.append(fresh)
	if id == "school-classroom":
		# Two ordered rows leave the centre and rear aisles open from the south door.
		positions = {"cls-desk-1":Vector2i(3,6),"cls-desk-3":Vector2i(7,6),"cls-desk-4":Vector2i(11,6),
			"cls-desk-5":Vector2i(3,8),"cls-desk-6":Vector2i(7,8),"cls-desk-8":AISLE_SEAT}
		m.props = m.props.filter(func(a: Dictionary): return a.id not in ["cls-desk-2","cls-desk-7"])
		open_rect(m,Rect2i(1,3,14,7))
		for cell: Vector2i in [Vector2i(1,3),Vector2i(14,3),Vector2i(7,4),Vector2i(8,4)]:
			m.solids[cell.y*int(m.width)+cell.x] = 1
		for cell: Vector2i in positions.values():
			m.solids[cell.y*int(m.width)+cell.x] = 1
		m.scenery.append(detail("window-bean-pot",Detail.SEEDLINGS,115,96))
		m.scenery.append(detail("classroom-bags",Detail.CLOAK_BENCH,448,318))
		for x in [13,14]: m.solids[9*int(m.width)+x] = 1
	if id == "school-infirmary":
		positions = {"inf-desk":Vector2i(6,4),"inf-bed-1":Vector2i(3,6),"inf-bed-2":Vector2i(10,6)}
		open_rect(m,Rect2i(1,3,12,6))
		m.scenery.append(detail("privacy-screen",Detail.SCREEN,382,224))
		m.scenery.append(detail("clinic-washbasin",Detail.WASHBASIN,272,118))
		m.scenery.append(detail("clinic-dressing-cart",Detail.MEDICAL_TROLLEY,48,222))
		for cell: Vector2i in [Vector2i(3,3),Vector2i(10,3),Vector2i(5,4),Vector2i(6,4),
			Vector2i(3,5),Vector2i(3,6),Vector2i(10,5),Vector2i(10,6),Vector2i(11,6),Vector2i(12,6)]:
			m.solids[cell.y*int(m.width)+cell.x] = 1
		m.solids[3*int(m.width)+8] = 1
		m.solids[6*int(m.width)+1] = 1
	if id == "school-broadcast":
		# The two witnesses stand beyond the sill on the corridor floor.
		open_rect(m,Rect2i(6,9,3,1))
		m.solids[5*int(m.width)+10] = 0
		m.solids[5*int(m.width)+8] = 1
		m.lights.append({"x":5.8,"y":2.9,"radius":1.55,"power":.19})
	interior_shell(m,id)
	var special := {"library-bulletin":Detail.FORMS,"ledger-desk":Detail.REGISTER,"cor-broadcast-seal":Detail.BOARDED,
		"cor-win-2":Detail.BRIDGE_WINDOW,"cor-trol1":Detail.CLEANING_CART,"cls-desk-1":Detail.LEFT_DESK,
		"cls-desk-8":Detail.RIGHT_DESK,"brd-console":Detail.CONSOLE,"brd-shelf":Detail.TAPES,
		"library-wall-light-0":Detail.WALL_SCONCE,"library-wall-light-1":Detail.WALL_SCONCE,
		"library-fern-west":Detail.FERN,"library-fern":Detail.FERN}
	for a: Dictionary in m.props:
		if not ROOM_STYLE.has(a.art) and not special.has(a.id): continue
		var style: Array = ROOM_STYLE.get(a.art,[])
		if a.id == "inf-desk": style = [7,63,49]
		var center := float(a.at[0])+float(a.extent[0])*.5
		var foot := float(a.at[1])+float(a.extent[1])
		if positions.has(a.id):
			var cell: Vector2i = positions[a.id]
			center = cell.x*32+16
			foot = (cell.y+1)*32-1
		if a.id == "cls-win-1": center = 112
		if a.id == "cor-clock":
			center = 432
			foot = 56
			style = [19,15,27]
		if a.id == "cor-win-2":
			center = 496
			foot = 85
		if a.id in ["cor-trol1","cor-chair"]:
			center = 112 if a.id == "cor-trol1" else 144
			foot = 251
		if a.id == "brd-chair":
			center = 274
			foot = 182
		if a.id == "cor-broadcast-seal":
			foot = 97
			a.eras = ["present","0716","0717"]
		if special.has(a.id):
			a.merge(detail(a.id,special[a.id],center,foot),true)
		else:
			a.merge(fixture(a.id,style[0],center,foot,style[1],style[2]),true)
		if a.has("variant"): a.variant = a.art
	return m

static func mount_signs(world: Node2D, map: Dictionary) -> void:
	for sign: Array in map.get("signs",[]):
		var label := Label.new()
		label.text = sign[0]
		label.add_theme_font_override("font",GameHUD.FONT)
		label.add_theme_font_size_override("font_size",27)
		label.add_theme_color_override("font_color",Color("#f0dfb2"))
		label.add_theme_stylebox_override("normal",GameHUD.pill_skin(Color("#39372e"),Color("#99866a"),1,5,1,0))
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.scale = Vector2(.5,.5)
		label.z_index = 200
		world.add_child(label)
		label.size = label.get_combined_minimum_size()
		label.position = (Vector2(sign[1],sign[2])-label.size*label.scale*.5).round()

static func stroke(world: Node2D, points: PackedVector2Array, width: float, tint: Color, z: int) -> void:
	var line := Line2D.new()
	line.points = points
	line.width = width
	line.default_color = tint
	line.z_index = z
	world.add_child(line)

static func dated_fittings(view: Node, rules: StoryRules) -> void:
	var world: Node2D = view.world
	var era := rules.active_era()
	var sheet := DETAILS.get_file().get_basename()
	if rules.state.zone == "school-broadcast":
		stroke(world,[Vector2(192,288),Vector2(288,288)],3,Color("#977b57"),-1)
		if rules.state.linear_step == "ch4_return":
			view.add_art(detail("glasses-at-desk-foot",Detail.GLASSES,203,166),sheet)
		return
	for cell: Vector2i in WING_DOORS:
		var portal := Detail.CLASS_VIEW if cell == WING_DOORS[0] else Detail.CLINIC_VIEW
		if not wings_open(rules.state.linear_step): portal = Detail.SHUT_DOOR
		view.add_art(detail("teaching-door-%d"%cell.x,portal,cell.x*32+16,97),sheet)
	if era == "present": return
	# The same splice runs from the clock to the west jamb in both memories.
	stroke(world,[Vector2(432,79),Vector2(432,90),Vector2(567,90),Vector2(567,72)],2,Color("#362f26"),164)
	if era == "0715":
		for pin: Vector2 in [Vector2(575,61),Vector2(607,61),Vector2(575,78),Vector2(607,78)]:
			stroke(world,[pin,pin+Vector2(1.7,0)],2,Color("#e9d8ab"),196)

static func bridge_paint(world: Node2D, start: Vector2, count: int) -> void:
	for i in count:
		var dash := start+Vector2(i*36,0)
		stroke(world,[dash,dash+Vector2(8,0)],1.7,Color("#c5c4b2"),-2)
