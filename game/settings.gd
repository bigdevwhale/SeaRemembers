extends RefCounted

# Player preferences shared by the port, the battle and the archive.
const PATH:="user://settings.cfg"
const KEYS:=["sound","music","vibration","hints","lefty"]
const TITLES:=["Звуки","Музыка","Вибрация","Подсказки Ники","Режим для левши"]
const NOTES:=["Удары, сонар и интерфейс","Тихая тема каждого моря","Отклик на урон и точный приём","Короткие советы в начале волн","Реактор слева, излучатели справа"]
# Options that start switched off.
const OFF_BY_DEFAULT:=["lefty"]
static var values:Dictionary={}
static var loaded:=false

static func ensure()->void:
	if loaded:return
	loaded=true
	var c:=ConfigFile.new()
	var found:=c.load(PATH)==OK
	for key in KEYS:
		values[key]=bool(c.get_value("settings",key,not key in OFF_BY_DEFAULT))
	if not found:
		# Earlier versions kept only the sound switch in the archive save.
		var legacy:=ConfigFile.new()
		if legacy.load("user://harbor.cfg")==OK:values["sound"]=bool(legacy.get_value("settings","audio",true))

static func get_flag(key:String)->bool:
	ensure()
	return values.get(key,not key in OFF_BY_DEFAULT)

static func set_flag(key:String,on:bool)->void:
	ensure()
	values[key]=on
	var c:=ConfigFile.new()
	c.load(PATH)
	for k in KEYS:c.set_value("settings",k,values[k])
	c.save(PATH)

static func vibrate(ms:int)->void:
	if get_flag("vibration") and OS.has_feature("mobile"):Input.vibrate_handheld(ms)

# One-time notes, such as the prologue having been shown.
static func noted(key:String)->bool:
	var c:=ConfigFile.new()
	c.load(PATH)
	return bool(c.get_value("notes",key,false))

static func note(key:String)->void:
	ensure()
	var c:=ConfigFile.new()
	c.load(PATH)
	for k in KEYS:c.set_value("settings",k,values[k])
	c.set_value("notes",key,true)
	c.save(PATH)
