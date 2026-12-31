class_name RPGData
extends RefCounted

const CLASSES={
	"warden":{"name":"Oathwarden","title":"Steel & conviction","desc":"Close-range fighter • shields of resolve","hp":120,"power":18,"speed":4.4,"resource":"RESOLVE","color":"#83bfbc","weapon":"Vowkeeper Blade","icon":"sword","skills":["CRESCENT","SUNDER","BASTION"]},
	"emberweaver":{"name":"Emberweaver","title":"Ash & sorcery","desc":"Ranged caster • area damage","hp":85,"power":16,"speed":4.35,"resource":"EMBER","color":"#f2a16c","weapon":"Ashglass Staff","icon":"staff","skills":["CINDER","IGNITE","STARFALL"]},
	"veilstrider":{"name":"Veilstrider","title":"Silence & precision","desc":"Ranged hunter • mobile attacks","hp":95,"power":17,"speed":4.85,"resource":"FOCUS","color":"#b2cf8e","weapon":"Thornveil Bow","icon":"bow","skills":["ARROW","VOLLEY","PIERCE"]}}
const ORDER=["warden","emberweaver","veilstrider"]
const KEYS=["power","haste","crit","leech","secondary","signature","ultimate","recovery","vitality","armor","regen","capacity"]
const STAT_LABELS={"power":"Strike power","armor":"Armor","vitality":"Maximum life","crit":"Critical chance","haste":"Attack speed","regen":"Resource / sec","capacity":"Resource capacity","leech":"Life on hit","skill":"Skill damage","move":"Move speed"}
const PERCENT=["crit","haste","skill","move"]
const NAMES={
	"warden":["Tempered Edge","Quickening","Executioner","Blood Oath","Sunder Forge","Bastion","Unbroken Oath","Last Stand","Iron Heart","Bulwark","Quiet Resolve","Deep Vow"],
	"emberweaver":["Hot Spark","Kindling","Wildfire","Vital Flame","Ignition","Starfall","Falling Sun","Afterglow","Ashen Vessel","Coal Ward","Living Ember","Fire Within"],
	"veilstrider":["True Aim","Quickdraw","Deadeye","Harvest","Thorn Volley","Piercing Gale","Wind's Wrath","Silent Rhythm","Wild Endurance","Hideguard","Still Breath","Deep Focus"]}
const DESC=["+8% all strike damage per rank","+6% attack speed per rank","+5% critical chance per rank","+2 life on hit per rank","+12% secondary damage per rank","Unlock signature skill","+20% signature damage per rank","-10% signature cooldown per rank","+10 maximum life per rank","+3 armor per rank","+1.5 resource per second per rank","+8 resource capacity per rank"]
static func data(id:String)->Dictionary:return CLASSES.get(id,CLASSES.warden)
static func rank(tree:Dictionary,key:String)->int:return int(tree.get(key,0))
static func points(tree:Dictionary,level:int)->int:
	var total:=level
	for value in tree.values():total-=int(value)
	return maxi(0,total)
static func limit(i:int)->int:return 1 if i==5 else 3
static func min_level(i:int)->int:return [1,2,3,4][i%4]
static func can_learn(tree:Dictionary,level:int,i:int)->bool:
	return i>=0 and i<KEYS.size() and points(tree,level)>0 and rank(tree,KEYS[i])<limit(i) and level>=min_level(i) and (i%4==0 or rank(tree,KEYS[i-1])>0)
static func stat_text(key:String,value:int)->String:
	return "%+d%s %s"%[value,"%" if key in PERCENT else "",STAT_LABELS.get(key,key)]
