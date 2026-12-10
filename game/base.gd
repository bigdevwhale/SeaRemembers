extends RefCounted

# Port buildings bought with pearls. Each level is a permanent bonus for every sea.
const FORGE:=0
const INFIRMARY:=1
const GARDEN:=2
const SONAR:=3
const SHIPYARD:=4
const BUILDINGS:=["Кузница","Лазарет","Оранжерея","Сонарная","Верфь"]
const NOTES:=[
	["Каждое море начинается с искрового шара.","И ещё с мультизалпом."],
	["+1 ячейка корпуса.","+2 ячейки корпуса."],
	["Опыт в бою +20%.","Опыт +40%.","Опыт +60%."],
	["Резонанс заряжен на 15% в начале волны.","На 30%."],
	["Открывает батискаф «Близнецы».","Открывает батискаф «Колокол»."],
]
const COSTS:=[[40,120],[60,160],[30,90,200],[50,140],[80,220]]

static func max_level(i:int)->int:
	return COSTS[i].size()

static func bonus(levels:Array,i:int)->int:
	return levels[i] if i<levels.size() else 0

static func cost(levels:Array,i:int)->int:
	return COSTS[i][levels[i]] if levels[i]<max_level(i) else -1
