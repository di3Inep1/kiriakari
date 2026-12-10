extends Node2D

const NightTrain := preload("res://scripts/night_train.gd")
const COACH := preload("res://content/station-night-train.png")
const VESTIBULE := preload("res://content/train-vestibule.png")
# The playable bay is beside the cab: two windows between this door and the coach end.
const DOOR := Rect2i(725,69,64,98)
const STOP_X := 138.0
const CAST := [8,5,6,7,0]
const STATION_IDS := ["st-aoi","st-riku","st-soma","st-saya"]
const QUEUE := [Vector2(477,348),Vector2(516,365),Vector2(545,345),Vector2(600,322),Vector2(629,326)]
const SAYA := 3
const MIO := 4
const MIO_ENTRANCE := Vector2(743, 359)

var train := Sprite2D.new()
var doors := ShaderMaterial.new()
var people: Array[Sprite2D] = []
var commuters: Array[Sprite2D] = []
var platforms: Array[Vector2] = []
var disembarking := false
var sill := Vector2.ZERO
var view: Node2D

func stage(map: Node2D, arrival: bool, hero_at: Vector2) -> void:
	view = map
	disembarking = arrival
	name = "RailwaySequence"
	# Each raised apron meets the bottom of the open door and hides the wheels.
	var platform_edge_y := 182.0 if arrival else 288.0
	train.texture = COACH
	train.centered = false
	train.scale = Vector2(.5,.5)
	train.position = Vector2(STOP_X - (85.0 if arrival else 890.0),platform_edge_y - DOOR.end.y*.5)
	train.z_index = roundi(platform_edge_y*2)
	train.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	doors.shader = preload("res://scripts/train_door.gdshader")
	set_opening(0.0)
	doors.set_shader_parameter("vestibule",VESTIBULE)
	doors.set_shader_parameter("door_px",Vector4(DOOR.position.x,DOOR.position.y,DOOR.size.x,DOOR.size.y))
	train.material = doors
	add_child(train)
	sill = Vector2(STOP_X + DOOR.get_center().x*.5, train.position.y + DOOR.end.y*.5)
	if not arrival:
		var beam := Sprite2D.new()
		beam.texture = view.glow_texture
		beam.position = Vector2(994,55)
		beam.self_modulate = Color(1,.86,.54,.70)
		beam.scale = Vector2(2.8,1.6)
		beam.material = CanvasItemMaterial.new()
		beam.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		train.add_child(beam)
	for i in CAST.size():
		var actor := Sprite2D.new()
		actor.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		add_child(actor)
		var platform: Vector2 = QUEUE[i]
		if arrival:
			platform = hero_at if i == STATION_IDS.size() else view.actors[STATION_IDS[i]].anchor
		platforms.append(platform)
		people.append(actor)
		var waiting_direction: int = [2,2,1,3,3][i]
		pose(i,platform,0 if arrival else waiting_direction,0.0)
		actor.visible = not arrival
	if not arrival:
		NightTrain.passenger(self, NightTrain.Pose.PHONE, Vector2(706,196))
		commuters.append(NightTrain.passenger(self, NightTrain.Pose.PARENT_WAIT, Vector2(366,342)))
		commuters.append(NightTrain.passenger(self, NightTrain.Pose.CHILD_WAIT, Vector2(388,344)))
		commuters.append(NightTrain.passenger(self, NightTrain.Pose.PAPER_WAIT, Vector2(768,332)))
		pose(MIO, MIO_ENTRANCE, 1, 0.0)

func wave(pose_id: NightTrain.Pose) -> void:
	people[SAYA].texture = NightTrain.frame(pose_id)

func meet_saya(progress: float) -> void:
	var foot := MIO_ENTRANCE.lerp(QUEUE[MIO], progress)
	pose(MIO, foot, 1, MIO_ENTRANCE.distance_to(foot) if progress < 1.0 else 0.0)

func greeting_still() -> void:
	meet_saya(1.0)
	wave(NightTrain.Pose.SAYA_WAVE)

func pose(i: int, foot: Vector2, facing: int, walked: float) -> void:
	var actor := people[i]
	var id: int = CAST[i]
	if walked > 0 and view.STRIDES.has(id):
		actor.texture = view.party_frame(id,facing,1 + int(walked/3.3) % (view.MIO_FRAME_COUNT-1))
	elif id == 7 and walked > 0:
		actor.texture = view.cropped(view.SAYA_FOLLOW,5,4,1+int(walked/9.0)%4,facing)
	else:
		actor.texture = view.actor_frame(id,facing)
	var ratio := 56.0 / actor.texture.get_height()
	actor.scale = Vector2(ratio,ratio)
	var bob := sin(walked*.21) if walked > 0 else 0.0
	actor.position = (foot - Vector2(0,28+absf(bob))).round()
	actor.z_index = maxi(train.z_index+1,roundi(foot.y*2))

func walk(distance: float, i: int, path: Curve2D) -> void:
	var length := path.get_baked_length()
	var at := path.sample_baked(distance)
	var delta := path.sample_baked(minf(length,distance+1)) - path.sample_baked(maxf(0,distance-1))
	var facing := (2 if delta.x > 0 else 1) if absf(delta.x) > absf(delta.y) else (0 if delta.y > 0 else 3)
	var door_distance := distance if disembarking else length-distance
	var actor := people[i] if i < people.size() else commuters[i - people.size()]
	actor.visible = door_distance > .5
	actor.modulate.a = clampf(door_distance/6,0,1)
	if i < people.size():
		pose(i,at,facing,0.0 if distance >= length else distance)
	else:
		var traveler := i - people.size()
		var stride: int = [NightTrain.Pose.PARENT_STEP,NightTrain.Pose.CHILD_STEP,NightTrain.Pose.PAPER_STEP][traveler]
		stride += 5 * (int(distance / 7.0) % 2)
		if traveler == 2 and facing == 3:
			stride = NightTrain.Pose.PAPER_BACK
		if actor.get_meta("pose",-1) != stride:
			actor.texture = NightTrain.frame(stride)
			actor.set_meta("pose",stride)
		actor.position = (at - Vector2(0, 28 + absf(sin(distance * 0.22)))).round()
		actor.z_index = maxi(train.z_index + 1, roundi(at.y * 2))

func set_opening(value: float) -> void:
	doors.set_shader_parameter("opening",value)

func animate(sound: Callable, finished: Callable) -> void:
	var sequence := create_tween()
	if not disembarking:
		sequence.tween_callback(pose.bind(SAYA, QUEUE[SAYA], 2, 0.0))
		sequence.tween_interval(0.22)
		sequence.tween_callback(wave.bind(NightTrain.Pose.SAYA_WAVE))
		sequence.tween_method(meet_saya, 0.0, 1.0, 1.4)
		sequence.parallel().tween_callback(wave.bind(NightTrain.Pose.SAYA_WAVE_OUT)).set_delay(0.24)
		sequence.parallel().tween_callback(wave.bind(NightTrain.Pose.SAYA_WAVE)).set_delay(0.53)
		sequence.tween_interval(0.30)
		sequence.tween_callback(pose.bind(SAYA, QUEUE[SAYA], 3, 0.0))
		sequence.tween_callback(pose.bind(MIO, QUEUE[MIO], 3, 0.0))
		sequence.tween_callback(sound.bind("train_horn", -8.0))
	sequence.tween_property(train,"position:x",STOP_X,.65 if disembarking else 2.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	sequence.tween_interval(.2)
	sequence.tween_callback(sound.bind("door",-4.0))
	sequence.tween_method(set_opening,0.0,1.0,.45)
	sequence.tween_interval(.18)
	for i in people.size() + commuters.size():
		var path := Curve2D.new()
		var start: Vector2 = platforms[i] if i < people.size() else commuters[i - people.size()].position + Vector2(0,28)
		var threshold := sill + Vector2(7 if i == people.size() + 1 else 0, 0)
		var near_door := threshold + Vector2(0,46)
		var entry := Vector2(threshold.x,start.y)
		var route := [sill,near_door,Vector2(start.x,start.y-24),start] if disembarking else [start,entry,near_door,threshold]
		for at: Vector2 in route:
			if path.point_count == 0 or path.get_point_position(path.point_count-1) != at:
				path.add_point(at)
		var length := path.get_baked_length()
		var delay := i * 0.39
		if not disembarking:
			delay = 1.0 + delay if i < people.size() else (i - people.size()) * 0.10
		if i > 0: sequence.parallel()
		sequence.tween_method(walk.bind(i,path),0.0,length,length/152.0).set_delay(delay)
		if i < people.size():
			sequence.parallel().tween_callback(sound.bind("step_wood",-13.0)).set_delay(delay + (.22 if disembarking else length/152.0-.12))
	sequence.tween_callback(sound.bind("door",-6.0))
	sequence.tween_method(set_opening,1.0,0.0,.42)
	if disembarking:
		sequence.tween_interval(.20)
		sequence.tween_property(train,"position:x",1120.0,1.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	sequence.tween_callback(finished)
