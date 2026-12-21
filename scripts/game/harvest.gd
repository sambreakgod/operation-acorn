extends RefCounted

const TITLES=["First Nuts","Missing in Action","Bugger Off","The Great Nut Robbery","Going Underground","Nightfall","Squirrels Gone Nuts"]
const BRIEFS=[
	["GEN. CHESTNUT","Every winter store in Oakwood is empty.","Grab the forward crate and clear the path.","Even the emergency biscuits are gone."],
	["PIP   /   SIGNALS","The last patrol never made it home.","Trace their radio to Mushroom Grove,","then find their field notes at the fallen log."],
	["PIP   /   SIGNALS","The patrol saw ants wearing our uniforms.","Clear the outpost and destroy the relay.","Bring back whatever's in its memory."],
	["PIP   /   SIGNALS","Those dispatches list a beetle convoy.","Stop the carrier and search the wreck.","Look for the delivery address."],
	["PIP   /   SIGNALS","The manifest points below Burrow Gate.","Head north to Heartstone and copy the ledger.","Use a green lift to reach the rescue bird."],
	["GEN. CHESTNUT","Forget the ledger. That's an order.","The Queen comes out at dusk. Take her down.","And keep the radio OFF."],
	["PIP   /   OPEN CHANNEL","The Queen kept receipts. Chestnut sold our food","to keep the war going. Recover the reserves,","stop him and hold the ring for the eagle."]]
const ENDINGS=[
	"The crate has a patrol tag sewn into the lining. Pip recognises her brother’s number.",
	"“We’re alive. Followed the ants west. Tell Mam I’ve got both gloves.”",
	"The relay was broadcasting convoy routes on a military frequency. Ours.",
	"The cargo was marked FOREIGN AID. Someone crossed out the word FOREIGN.",
	"Every entry is signed G.C. The last payment is due tonight.",
	"QUEEN   /   “Stolen? I paid Chestnut for every nut. Peace would cost him his job.”",
	"Pip plays the receipts over Oakwood radio. By sunrise every family has a sack of nuts."]
var chapter:int
var step=0
var objective=""
var point=Vector3.ZERO
var target
var ready=false
var marker
var relay
var last_pos=Vector3.ZERO

func _init(index):
	chapter=index

func mark(r,line,p,radio):
	objective=line
	point=p
	marker.position=p+Vector3.UP*2.6
	marker.text="◆  "+line
	r.message(radio)
	r.sound.play("ping")

func begin(r):
	marker=Label3D.new()
	marker.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	marker.modulate=Color("ffdf57")
	marker.font_size=46
	marker.outline_size=10
	marker.visibility_range_end=42
	r.add_child(marker)
	match chapter:
		0: mark(r,"Loot crate",Oakwood.at(Vector2(.85,63)),"Pip: Follow the gold arrow. Take supplies.")
		1: mark(r,"Find patrol",Oakwood.at(Vector2(-18,46)),"Pip: I can hear breathing on channel four.")
		2:
			var p=Oakwood.at(Vector2(-36,23))
			relay=Node3D.new()
			r.add_child(relay)
			relay.position=p
			var m=Carve.new()
			m.block(Vector3.UP*.6,Vector3(1,1.2,1),"943936")
			m.beam(Vector3.UP,Vector3.UP*3,.11,.06,"fff29a")
			for y in [2,2.5,3]: m.block(Vector3.UP*y,Vector3(1.4,.1,.1),"ffcf40")
			m.attach(relay)
			mark(r,"Reach relay",p,"Pip: Get close and plant a charge.")
		3:
			r.events.woods.convoy(r,Oakwood.at(Vector2(8,40)))
			track(r,r.events.woods.carrier,"Stop convoy","Pip: Hit the beetle with the gold flag.")
		4: mark(r,"Copy ledger",Vector3(0,-20,18),"Pip: Follow the north walkway to Heartstone.")
		5:
			r.clock.dusk=35
			r.clock.queen_at=60
			r.clock.night=75
			mark(r,"Queen at 09:00",Oakwood.at(Vector2(1,-52)),"Pip: One minute until she surfaces. Load up.")
		6: mark(r,"Take reserves",Oakwood.at(Vector2(42,-22)),"Pip: The winter sacks are at Scrap Heap.")

func track(r,unit,line,radio):
	target=unit
	last_pos=unit.position
	mark(r,line,last_pos,radio)

func clear_goal(r,radio):
	ready=true
	marker.hide()
	r.supply=null
	r.message(radio)
	r.sound.play("confirm")

func looted(r,label):
	if chapter==0 and step==0 and label=="Forward supply":
		step=1
		track(r,r.spawn("Ant",Oakwood.at(Vector2(9,56))+Vector3.UP),"Stop scout","Pip: Shoot the scout before it signals.")

func tick(r):
	if ready: return
	if is_instance_valid(target):
		last_pos=target.position
		point=last_pos
		marker.position=point+Vector3.UP*2.6
		if not target.dead: return
	var here=r.player.position.distance_to(point)<4
	match chapter:
		0:
			if step==1: clear_goal(r,"Pip: Call the bird and stay in its ring.")
		1:
			if here and step==0:
				step=1
				mark(r,"Patrol notes",Oakwood.at(Vector2(15,34)),"Patrol: Pinned down! We hid the notes by the log.")
			elif here: clear_goal(r,"Pip: That's his writing. Get those notes home.")
		2:
			if step==0 and here:
				step=1
				r.burst(point+Vector3.UP)
				relay.queue_free()
				track(r,r.spawn("Stag",point+Vector3(3,1,0)),"Clear guard","Pip: Charge blown. Drop the relay guard!")
			elif step==1: clear_goal(r,"Pip: Signal down. Bring the memory chip back.")
		3:
			if step==0:
				step=1
				target=null
				mark(r,"Search wreck",last_pos,"Pip: Get close to recover the manifest.")
			elif here: clear_goal(r,"Pip: Burrow Gate? That's our own depot.")
		4:
			if here: clear_goal(r,"Pip: Ledger copied. Green lift, then bird.")
		5:
			if step==0 and is_instance_valid(r.queen):
				step=1
				track(r,r.queen,"Defeat Queen","Queen: You have no idea who sent you.")
			elif step==1: clear_goal(r,"Queen: Take my receipts. Ask Chestnut.")
		6:
			if step==0 and here:
				step=1
				var boss=r.spawn("Rival",Oakwood.at(Vector2(42,-31))+Vector3.UP)
				boss.hp=420.0
				boss.max_hp=boss.hp
				boss.armour.fit(boss,80)
				boss.visual.beret()
				r.sound.play("boss")
				track(r,boss,"Gen. Chestnut","Chestnut: No war, no general. Nothing personal.")
			elif step==1: clear_goal(r,"Pip: Reserves secured. Defend the pickup!")

static func briefing(m):
	var count=m.profile.data.stats.harvest
	var i=m.chapter
	m.label("THE LAST HARVEST",85,148,680,34,m.GOLD,m.title_font)
	m.label("◆  OAKWOOD VETERAN" if count==7 else "%d / 7   EXTRACTED"%count,788,160,400,20,m.GOLD,m.heavy,2)
	for j in 7:
		var title=TITLES[j] if j<=count else "Classified"
		var btn=m.button(("✓ " if j<count else "%02d  "%(j+1))+title,85,212+j*53,366,m.select_chapter.bind(j),j==i,47)
		btn.disabled=j>count
	m.panel(480,212,710,365,Color("09291f"))
	m.label("CHAPTER %02d    /    "%(i+1)+BRIEFS[i][0],506,235,653,19,m.GOLD,m.heavy)
	for j in 3: m.label(BRIEFS[i][j+1],506,289+39*j,665,23,m.PAPER,m.heavy)
	m.label("Extract alive after your objective. Ten minutes per sortie.",506,435,680,19,m.GOLD)
	m.label("Loan kit • Your packed gear stays home. Field loot stays behind.",506,472,690,17,m.FAINT)
	m.label("First clear   +50 acorns" if i>=count else "Replay   •   Reward collected",506,518,656,20,m.PAPER,m.heavy)
	m.button("Deploy    ›",895,603,295,m.main.deploy.bind(2 if i==4 else 0,i),true,54)
