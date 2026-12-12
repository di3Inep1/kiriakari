extends RefCounted

const MIO := 0
const RIKU := 5
const SOMA := 6
const SAYA := 7
const AOI := 8
const CAST := [MIO, SAYA, RIKU, AOI, SOMA]

static func leader(state: Dictionary) -> int:
	match state.get("linear_step", ""):
		"ch4_test": return SOMA
		"ch4_echo", "ch4_return", "ch4_report", "ch4_complete": return SAYA
		"bucket_search", "dry_well", "ask_water", "river_water", "deliver", "film": return RIKU
		"ch3_route", "ch3_ascent", "ch3_confirm", "ch3_court", "ch3_hall", "ch3_warning", "ch3_share", "ch3_shop", "ch3_south", "ch3_well", "ch3_reunited": return AOI
	return MIO

static func memory(state: Dictionary) -> bool:
	var stage: String = state.get("linear_step", "")
	return stage == "interlude" or (stage == "ch3_interlude" and not state.get("flags", {}).get("linearCh3WindowMemory", false))

static func missing(state: Dictionary, actor: int) -> bool:
	var stage: String = state.get("linear_step", "")
	if actor == RIKU:
		return stage in ["aftermath", "discovery", "complete", "interlude", "interlude_search", "interlude_complete"] or stage.begins_with("ch3_") or stage.begins_with("ch4_")
	if actor == AOI:
		return stage in ["ch3_search", "ch3_complete", "ch3_interlude"] or stage.begins_with("ch4_")
	return actor == SOMA and stage in ["ch4_echo", "ch4_return", "ch4_report", "ch4_complete"]

# Membership is reconstructed from the saved scene, including older saves without party metadata.
static func members(state: Dictionary) -> Array:
	var stage: String = state.get("linear_step", "")
	var zone: String = state.get("zone", "")
	var flags: Dictionary = state.get("flags", {})
	var first := leader(state)
	if memory(state): return []
	if zone == "prologue-mio-room" or (zone == "prologue-school" and not flags.get("proAgreed")): return [MIO]
	if zone == "station-office": return [MIO, SAYA]
	if zone == "station-shed": return [MIO]
	if stage == "fog":
		var found := [MIO]
		for pair in [[SAYA,"fogFoundSaya1"], [AOI,"fogFoundAoi1"], [SOMA,"fogFoundSoma1"]]:
			if flags.get(pair[1]): found.append(pair[0])
		return found
	if stage == "ch3_find_aoi": return [MIO, SAYA, SOMA]
	if stage in ["search_riku", "interlude_search"]: return [MIO, SAYA]
	if stage == "calendar" or (stage == "workshop" and flags.get("linearWorkshopKnotReady")): return [MIO, SAYA, RIKU]
	if first == RIKU: return [RIKU]
	if zone == "shrine-hall" and stage == "ch3_share": return [AOI, MIO, SAYA]
	if stage == "ch3_warning": return [AOI]
	if zone == "school-broadcast" and stage == "ch4_test": return [SOMA]
	if stage in ["aftermath", "discovery", "complete"] and flags.get("linearShutterSearched") and flags.get("linearSlopeSearched"):
		return [MIO, SAYA, AOI]
	var result := [first]
	for actor: int in CAST:
		if actor != first and not missing(state, actor): result.append(actor)
	return result

static func owner(state: Dictionary, item: String) -> int:
	match item:
		"rikuDV": return MIO if state.get("linear_step") == "calendar" else RIKU
		"rikuPhone", "wellBucket", "waterJar": return RIKU
		"aoiPhone", "rustedCharm", "lampReceipt": return AOI
		"dryCloth": return SAYA
		"townMap": return SAYA if state.get("linear_step") == "ch4_complete" else SOMA
	return MIO

static func gear(state: Dictionary, actor: int) -> Array:
	if actor not in members(state): return []
	var items: Array = state.get("items", []).duplicate()
	items.append_array(["rikuDV","aoiPhone","townMap"])
	var stage: String = state.get("linear_step", "")
	var flags: Dictionary = state.get("flags", {})
	if stage in ["arrival","station","workshop"]: items.append("rikuPhone")
	if flags.get("linearWorkshopKnotReady") or stage in ["search_riku", "calendar"]: items.append("dryCloth")
	if flags.get("linearPendantFound"): items.append("rustedCharm")
	if flags.get("linearCh3RiteSolved"): items.append("lampReceipt")
	return items.filter(func(item): return owner(state, item) == actor)
