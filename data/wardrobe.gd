extends RefCounted

const DEFAULT={"Coat":"Natural","Pattern":"Plain","Outfit":"Pathfinder"}
const COATS={"Natural":"","Honey":"ffae39","Cocoa":"884024","Snow":"f7ead7","Ash":"7686a3","Midnight":"352a50"}
const PATTERNS=["Plain","Blaze","Bandit","Freckles"]
# Cloth, trim, neckerchief, achievement and target.
const SETS={
	"Pathfinder":["167876","29a484","ef283a","",0],
	"Sunburst":["ed6527","ffd43a","1467ab","",0],
	"Fern patrol":["336242","9aca35","f6ba36","escapes",1],
	"Night watch":["322960","956cee","31d7e4","kills",8],
	"Veteran":["364837","c69a49","8e2032","harvest",7],
	"Royal guard":["8b2442","ffc639","5d245d","queens",1]}

static func unlocked(style,stats):
	var rule=SETS[style.Outfit]
	return rule[4]==0 or stats.get(rule[3],0)>=rule[4]

static func valid(style,stats):
	if not style is Dictionary or style.size()!=3: return false
	for key in DEFAULT:
		if style.get(key) not in options(key): return false
	return unlocked(style,stats)

static func options(key):
	if key=="Coat": return COATS.keys()
	if key=="Pattern": return PATTERNS
	return SETS.keys()
