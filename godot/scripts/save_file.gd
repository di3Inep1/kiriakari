class_name SaveFile
extends RefCounted

static func decode(path: String) -> Variant:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null
	var parser := JSON.new()
	return parser.data if parser.parse(file.get_as_text()) == OK else null

static func read(path: String, validate := Callable()) -> Variant:
	for candidate: String in [path, path + ".backup"]:
		var value: Variant = decode(candidate)
		if value != null and (not validate.is_valid() or validate.call(value)):
			return value
	return null

static func write(path: String, value: Variant, validate := Callable()) -> bool:
	var absolute := ProjectSettings.globalize_path(path)
	var temporary := absolute + ".tmp"
	var file := FileAccess.open(temporary, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(value))
	file.flush()
	var status := file.get_error()
	file.close()
	if status != OK:
		return false

	var previous: Variant = decode(path)
	if previous != null and (not validate.is_valid() or validate.call(previous)):
		var backup_staging := absolute + ".backup.tmp"
		if DirAccess.copy_absolute(absolute, backup_staging) != OK:
			return false
		if DirAccess.rename_absolute(backup_staging, absolute + ".backup") != OK:
			return false
	return DirAccess.rename_absolute(temporary, absolute) == OK
