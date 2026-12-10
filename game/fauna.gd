extends RefCounted

enum Move { MARKSMAN, DIVER, BURST, ARMOR, FAN, WEAVER, MENDER, PHASE }
const FIRST:=5
const COMMON:=["Медуза-фонарь","Скат-перехватчик","Шипастая мина","Панцирный краб"]
# Name, behavior, base hull, descent speed, radius and identifying color.
const SPECIES:=[
	["Кальмар-сигнальщик",Move.MARKSMAN,5,7.2,17,"d999f6"],
	["Ледяной ёж",Move.BURST,4,6.6,17,"99e7ff"],
	["Угольный рак",Move.ARMOR,8,7.8,19,"ff9861"],
	["Лиственный дракон",Move.WEAVER,6,9.4,18,"99db76"],
	["Медный звонарь",Move.FAN,5,6.1,17,"ffc878"],
	["Костяная мурена",Move.DIVER,5,10.8,16,"eee0b7"],
	["Алая актиния",Move.MENDER,6,6.5,19,"ff9fb2"],
	["Рельсовый иглобрюх",Move.DIVER,7,9.5,18,"82bdff"],
	["Смоляной наутилус",Move.PHASE,7,6.2,19,"ffd165"],
	["Шпилевой угорь",Move.WEAVER,5,11.3,17,"bb9fff"],
	["Чернильный писарь",Move.FAN,6,7.1,17,"98c9f5"],
	["Пила-ломовик",Move.ARMOR,9,9.3,20,"ff9e7b"],
	["Жемчужница",Move.MENDER,8,5.9,19,"bce8ff"],
	["Песчаный хвостокол",Move.DIVER,6,11.5,18,"f4c888"],
	["Лопастная коловратка",Move.BURST,5,10.0,16,"acdf79"],
	["Споровый зонтик",Move.MENDER,5,8.4,18,"e2a1ff"],
	["Заводной мечехвост",Move.MARKSMAN,9,7.5,19,"ff997a"],
	["Глазурная крылатка",Move.BURST,5,8.2,17,"f4eee6"],
	["Полярный крылан",Move.PHASE,6,9.6,18,"8cf2c8"],
	["Звёздный удильщик",Move.FAN,8,7.7,20,"f8d785"]
]
const TIPS:=[
	"Смените полосу после прицельного выстрела.",
	"Пунктир выдаёт рывок. Уходите вбок.",
	"Разбейте его в гуще стаи для цепного взрыва.",
	"Бейте от борта, чтобы обойти лобовую броню.",
	"Между тремя снарядами веера есть просвет.",
	"Бейте поперёк змейки широким залпом.",
	"Сначала сбейте лекаря: он чинит соседей.",
	"Дождитесь, пока погаснет кольцо щита."
]
const LEGACY_MOVES:=[Move.MARKSMAN,Move.DIVER,Move.BURST,Move.ARMOR]
const BOSS_TIPS:=["Уходите с подсвеченной полосы.","Пройдите в просвет веера.","Уходите от двух столбов.","Найдите просвет в широком веере.","Между тремя лучами есть проход."]
const PATTERNS:=[0,1,2,4,3,0,1,2,4,3,1,2,4,0,3,1,2,3,4,3]

static func behavior(kind:int)->int:
	return LEGACY_MOVES[kind] if kind<FIRST else SPECIES[kind-FIRST][1]

static func title(kind:int)->String:
	return COMMON[kind] if kind<FIRST else SPECIES[kind-FIRST][0]

static func tip(kind:int)->String:
	return TIPS[behavior(kind)]

static func color(kind:int)->Color:
	return Color(SPECIES[kind-FIRST][5])

static func roster(world:int,station:int)->Array:
	# Two coastal species migrate with the course; residents and visiting schools change by station.
	var resident:=FIRST+world
	var visiting_world:int=world+[-1,1,3][station%3]
	if visiting_world<0:visiting_world=2
	var visitor:=FIRST+posmod(visiting_world,SPECIES.size())
	return [resident,visitor,(world+station)%4,(world+station+1)%4]

# Every species met on the course so far, counting all stations of the seas behind.
static func known(current:int,stations:Array)->Dictionary:
	var met:={}
	for w in range(0,current+1):
		for st in stations[w].size():
			for kind in roster(w,st):met[kind]=true
	return met

static func contact(pool:Array,formation:int,column:int,wave:int)->int:
	return pool[(column+formation+wave)%pool.size()]
