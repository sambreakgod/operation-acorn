class_name Catalog
extends RefCounted

# Weapon profiles use metres, seconds and degrees.
const GUNS = {
	"Thorn": { "name":"Thorncaster", "effect":"thorn", "damage":70, "speed":76, "delay":0.76, "spread":0.46, "mag":4, "reload":1.54, "ammo":"Arrows", "pellets":1, "kick":1.8, "gravity":3.0 },
	"Bow": { "name":"Twig bow", "damage":68, "speed":42, "delay":0.25, "spread":0.5, "mag":1, "reload":0.62, "ammo":"Arrows", "pellets":1, "kick":0.24, "gravity":8.0 },
	"Launcher": { "name":"Acorn-cap launcher", "damage":74, "speed":28, "delay":0.74, "spread":2.1, "mag":2, "reload":2.24, "ammo":"Cap", "pellets":1, "kick":3.9, "gravity":12.0, "blast":4.8 },
	"Blaster": { "name":"Firefly blaster", "damage":42, "speed":62, "delay":0.34, "spread":0.8, "mag":8, "reload":1.48, "ammo":"Cells", "pellets":1, "kick":0.45, "blast":1.65 },
	"Tactical": { "name":"Briar carbine", "damage":23, "speed":132, "delay":0.087, "spread":1.02, "mag":24, "reload":1.6, "ammo":"Seeds", "pellets":1, "kick":0.54 },
	"Precision": { "name":"Yew longrifle", "damage":108, "speed":185, "delay":1.12, "spread":0.17, "mag":4, "reload":1.99, "ammo":"Seeds", "pellets":1, "kick":3.0 },
	"Cannon": { "name":"Mooncap cannon", "effect":"pulse", "damage":146, "speed":41, "delay":1.35, "spread":1.7, "mag":3, "reload":2.56, "ammo":"Cells", "pellets":1, "kick":4.5, "blast":5.4 },
	"Sling": { "name":"Wooden slingshot", "damage":34, "speed":50, "delay":0.49, "spread":1.1, "mag":5, "reload":1.05, "ammo":"Pebbles", "pellets":1, "kick":0.8 },
	"Pistol": { "name":"Acorn pistol", "damage":27, "speed":88, "delay":0.21, "spread":1.6, "mag":10, "reload":1.3, "ammo":"Seeds", "pellets":1, "kick":1.1 },
	"Scatter": { "name":"Pinecone shotgun", "damage":16, "speed":66, "delay":0.86, "spread":6.2, "mag":3, "reload":2.0, "ammo":"Cones", "pellets":8, "kick":3.6 },
	"Rifle": { "name":"Oakheart rifle", "damage":20, "speed":114, "delay":0.116, "spread":1.25, "mag":18, "reload":1.85, "ammo":"Seeds", "pellets":1, "kick":0.64 },
	"Royal": { "name":"Golden Nutcracker", "effect":"arc", "damage":92, "speed":145, "delay":0.56, "spread":0.35, "mag":6, "reload":1.5, "ammo":"Seeds", "pellets":1, "kick":2.4 }
}
# mass, purchase cost per unit, rarity, purpose
const PLANS={
	"Tactical plan":{"gun":"Tactical","cost":{"Bark plate":2,"Seeds":12,"Cap":2},"site":"Honeybell cellar"},
	"Precision plan":{"gun":"Precision","cost":{"Bark plate":3,"Amber":1},"site":"Clover End cellar"},
	"Cannon plan":{"gun":"Cannon","cost":{"Cells":10,"Royal jelly":1,"Amber":1},"site":"Queen's Hollow"}
}
const PLATE_HP=25
const PLATE_LIMIT=3
const PACK_BONUS=18
const RECIPES={
	"Medicine":{
		"Energy nut":[1,{"Seeds":6}],
		"Bandage":[2,{"Fibre":3}],
		"Medkit":[1,{"Bandage":1,"Wild honey":1}],
		"Antidote":[2,{"Wild honey":1,"Spider silk":1}]
	},
	"Ammunition":{
		"Arrows":[10,{"Fibre":2,"Scrap":1}],
		"Cones":[6,{"Scrap":1,"Seeds":4}],
		"Cells":[20,{"Battery":1}],
		"Acorn grenade":[2,{"Cap":1,"Scrap":1}]
	},
	"Equipment":{
		"Bark plate":[2,{"Beetle shell":1,"Fibre":2}],
		"Helmet":[1,{"Beetle shell":2,"Scrap":1}],
		"Vest":[1,{"Beetle shell":3,"Spider silk":2}],
		"Pack":[1,{"Spider silk":2,"Fibre":4,"Scrap":1}]
	}
}
const SOURCES={
	"Fibre":"Forward supply or red X crates",
	"Wild honey":"Mushroom Grove or Field Hospital",
	"Spider silk":"Spiders or the Fallen Log",
	"Beetle shell":"Stag beetles or ladybirds",
	"Scrap":"Insects or red X crates",
	"Seeds":"General Nibbles or supply caches",
	"Bandage":"Craft with fibre or visit Doctor Hazel",
	"Battery":"Rusty Red or the Scrap Heap",
	"Cap":"General Nibbles or the Pond"
}
const TIERS=["Common","Uncommon","Rare","Epic","Legendary"]
const CHARMS={
	"Breeze feather":"First supply bird",
	"Hunter fang":"Crowned hunt",
	"Queen heart":"Ant Queen"
}
const ARMOUR=["Helmet","Vest"]
const ITEMS = {
	"Breeze feather":[.2,70,2,"Stamina recovers 25% faster"],
	"Hunter fang":[.3,145,3,"Eliminations restore 6 HP"],
	"Queen heart":[.4,320,4,"Survive one lethal hit per raid at 1 HP"],
	"Fibre":[.08,4,0,"Weave bandages, arrows and packs"],
	"Wild honey":[.2,9,1,"Mix medkits and antidotes"],
	"Spider silk":[.12,12,1,"Bind vests, packs and antidotes"],
	"Beetle shell":[.35,11,1,"Reinforce armour and helmets"],
	"Tactical plan":[.12,125,3,"Reusable rifle blueprint • extract in pack"],
	"Precision plan":[.12,140,3,"Reusable sniper blueprint • extract in pack"],
	"Cannon plan":[.12,215,4,"Reusable cannon blueprint • extract in pack"],
	"Bow":[1,22,0,"Silent arcing shot • one arrow per draw"],
	"Arrows":[.06,2,0,"Twig bow ammunition"],
	"Launcher":[3.6,80,1,"Arcing caps • 4.8 m blast"],
	"Blaster":[2.2,120,2,"Electric splash • 1.65 m radius"],
	"Cells":[.07,3,2,"Glowing sap • firefly and mooncap fuel"],
	"Tactical":[2.4,250,3,"Rapid automatic fire"],
	"Precision":[3.8,260,3,"Deep zoom • slow bolt action"],
	"Cannon":[4.5,530,4,"Spore blast • snares nearby enemies"],
	"Sling":[0,0,0,"Issued • elastic five-stone feed"],
	"Pebbles":[0,0,0,"Issued • slingshot ammunition"],
	"Dressing":[0,0,0,"Issued bandage • stops bleeding +35 HP"],
	"Pistol":[1,35,0,"Sidearm • quick follow-up shots"],
	"Scatter":[3,75,1,"Eight pellets • close range"],
	"Rifle":[3,115,2,"Automatic • medium range"],
	"Thorn":[2.2,375,4,"Crowned hunt • Thorns briefly root enemies"],
	"Royal":[3,450,4,"Gold round arcs to a nearby enemy"],
	"Seeds":[0.03,1,0,"Pistol, rifle and Nutcracker rounds"],
	"Cones":[0.15,3,1,"Pinecone shotgun shells"],
	"Bark plate":[.55,14,1,"Fit for +25 armour this raid • up to three"],
	"Acorn grenade":[.35,18,1,"Extra throw after the two free acorns"],
	"Vest":[2,58,1,"Worn automatically • absorbs damage"],
	"Helmet":[1,38,1,"Worn automatically • extra protection"],
	"Pack":[1,65,2,"Field rucksack • +18 kg"],
	"Grip":[0.35,62,1,"Fitted automatically • 25% less recoil"],
	"Quick loader":[0.55,90,2,"Fitted automatically • 20% faster reload time"],
	"Moss wrap":[0.2,29,1,"Fitted automatically • 35% smaller noise radius"],
	"Royal resin":[0.45,370,4,"Fitted automatically • 12% more damage"],
	"Sight":[0.4,55,2,"Rangefinder • closer aim • 30% less spread"],
	"Bandage":[0.3,9,0,"Stops bleeding • restores 35 HP"],
	"Medkit":[0.8,22,1,"Stops bleeding • restores 75 HP"],
	"Antidote":[0.2,10,1,"Clears venom and webs • restores 15 HP"],
	"Energy nut":[0.2,7,0,"Restores stamina • restores 10 HP"],
	"Decoy":[0.5,15,1,"Throw a noisy lure with G"],
	"Scrap":[0.6,14,0,"Salvaged metal • workshop stock"],
	"Cap":[0.3,24,1,"Acorn caps • launcher ammunition"],
	"Battery":[1,64,2,"Power cell • valuable salvage"],
	"Honey pearl":[.35,180,3,"Grove treasure • sell for 90 acorns"],
	"Sun plume":[.2,240,4,"Canopy treasure • sell for 120 acorns"],
	"Star crystal":[.55,260,4,"Cavern treasure • sell for 130 acorns"],
	"Amber":[0.5,105,3,"Fossilised sap • vault treasure"],
	"Royal jelly":[0.5,235,4,"Queen gland • exclusive salvage"],
	"Acorns":[0.02,1,0,"Banked on return"]
}
# Materials come from storage. Only the presence of a part in the active bag
# matters, so duplicate loot cannot multiply a weapon bonus.
const PARTS={
	"Sight":{"cost":{"Scrap":3},"stat":"spread","factor":.70,"label":"Spread","unit":"°"},
	"Grip":{"cost":{"Scrap":2,"Cap":1},"stat":"kick","factor":.75,"label":"Recoil","unit":"°"},
	"Quick loader":{"cost":{"Battery":1,"Scrap":2},"stat":"reload","factor":.80,"label":"Reload","unit":" s"},
	"Moss wrap":{"cost":{"Bandage":1,"Scrap":1},"stat":"noise","factor":.65,"label":"Noise","unit":" m"},
	"Royal resin":{"cost":{"Royal jelly":1,"Amber":1},"stat":"damage","factor":1.12,"label":"Damage","unit":""}
}

static func tier(id):
	return TIERS[ITEMS[id][2]]

static func goals(id):
	return [2,5,10] if id in ARMOUR else [3,8,18]

static func rank(id,records):
	var n=0
	for goal in goals(id):
		if records.get(id,0)>=goal: n+=1
	return n

static func weapon_stats(id,gear,combat,records={}):
	var w=GUNS[id].duplicate()
	var level=rank(id,records)
	if level>=1: w.kick*=.90
	if level>=2: w.reload*=.90
	if level>=3: w.damage*=1.10
	w.noise={"Sling":11.0,"Bow":6.0}.get(id,26.0)
	w.spread*=1.0-combat*.06
	w.kick*=1.0-combat*.06
	w.reload*=1.0-combat*.055
	for part in PARTS:
		if gear.has(part):
			var rule=PARTS[part]
			w[rule.stat]*=rule.factor
	return w

const MEDS = {"Dressing":35,"Bandage":35,"Medkit":75,"Antidote":15,"Energy nut":10}
const SHOPS = {
	"General Nibbles":["Pistol","Bow","Scatter","Launcher","Rifle","Blaster","Seeds","Cones","Arrows","Cap","Cells"],
	"Doctor Hazel":["Bandage","Medkit","Antidote","Energy nut"],
	"Rusty Red":["Scrap","Sight","Battery"],
	"Big Barry":["Vest","Helmet","Pack","Bark plate"],
	"Captain Beak":["Decoy","Acorn grenade"],
	"Old Nut":["Pouch upgrade"]
}
const SPECIES = {
	"Red":[28,1.0,1.3,100,100,"Fast climber",0],
	"Grey":[38,0.93,1.0,100,100,"Heavy hauler",0],
	"Black":[32,1.0,1.0,85,100,"Quiet paws",1],
	"Flying":[30,1.0,1.0,100,85,"Hold jump to glide",2],
	"Fox":[34,1.0,0.8,100,100,"Double melee damage",3]
}
const CONTRACTS = {
	"First flight":["escapes",1,45],
	"Pest control":["kills",8,65],
	"Survey patrol":["explored",6,50],
	"Graveyard shift":["night",1,90],
	"Regicide":["queens",1,180]
}
const COLORS = ["c3c8bf","92d689","80c9ff","d396ff","ffca60"]
static func title(id):
	return GUNS[id].name if id in GUNS else {"Cap":"Acorn cap","Cells":"Sap cells"}.get(id,id)

static func color(id):
	return Color(COLORS[ITEMS[id][2]])

static func add(items, id, count=1):
	items[id] = items.get(id,0) + count
	if items[id] <= 0:
		items.erase(id)

static func mass(items):
	var total = 0.0
	for id in items:
		total += items[id]*ITEMS[id][0]
	return total
