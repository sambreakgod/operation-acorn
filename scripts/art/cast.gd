extends RefCounted
# Snapshot IDs are shared with tools/web/field.js. Only the checked names here
# can select a costume. The player wardrobe and its unlocks are untouched.
const RIVALS=["Nutorious","Cheeky Chops","Captain Cashew","Bramble","Pecan Pete","Hazel",
	"Bush Bandit","Duchess","Pipkin","Scurry","Biscuit","Walnut"]
# Species, coat, face marking and uniform.
const LOOKS={
	"Nutorious":["Black","Natural","Plain","Night watch"],
	"Cheeky Chops":["Red","Honey","Freckles","Sunburst"],
	"Captain Cashew":["Grey","Natural","Plain","Night watch"],
	"Bramble":["Red","Cocoa","Plain","Fern patrol"],
	"Pecan Pete":["Fox","Natural","Freckles","Veteran"],
	"Hazel":["Red","Natural","Blaze","Pathfinder"],
	"Bush Bandit":["Grey","Ash","Bandit","Fern patrol"],
	"Duchess":["Grey","Snow","Plain","Royal guard"],
	"Pipkin":["Red","Honey","Blaze","Sunburst"],
	"Scurry":["Black","Midnight","Plain","Night watch"],
	"Biscuit":["Red","Honey","Freckles","Sunburst"],
	"Walnut":["Black","Cocoa","Plain","Veteran"],
	"General Nibbles":["Grey","Natural","Plain","Veteran"],
	"Doctor Hazel":["Red","Natural","Blaze","Pathfinder"],
	"Rusty Red":["Fox","Natural","Freckles","Sunburst"],
	"Big Barry":["Black","Cocoa","Plain","Night watch"],
	"Old Nut":["Grey","Natural","Plain","Fern patrol"]
}
const Hero=preload("res://scripts/art/hero.gd")
const BRASS=Color("f9b745a0")
const IVORY="fff2cf"
const LEATHER="693027"
const INK="261928"
static var costumes={}

# Single surface per attachment, shared between repeated spawns and previews.
static func dress(actor,id,weapon):
	var style=LOOKS[id]
	actor.build(style[0],weapon,{"Coat":style[1],"Pattern":style[2],"Outfit":style[3]},true)
	if not costumes.has(id):
		var hat=Carve.new()
		var coat=Carve.new()
		cut(hat,coat,id)
		costumes[id]=[hat.bake(),coat.bake()]
	var meshes=costumes[id]
	var accessory=MeshInstance3D.new()
	accessory.mesh=meshes[0]
	accessory.material_override=Hero.finish
	actor.head.add_child(accessory)
	actor.set_costume(accessory)
	var jacket=MeshInstance3D.new()
	jacket.mesh=meshes[1]
	jacket.material_override=Hero.finish
	actor.body.add_child(jacket)

# The frame owns the portrait, including its lights. Draw once per menu
# refresh. No viewport or tick remains after closing.
static func portrait(ui,id,x,y,w,h):
	var frame=TextureRect.new()
	frame.mouse_filter=Control.MOUSE_FILTER_IGNORE
	frame.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	ui.place(frame,x,y,w,h)
	var view=SubViewport.new()
	view.world_3d=World3D.new()
	view.size=Vector2i(w*2,h*2)
	view.transparent_bg=true
	view.render_target_update_mode=SubViewport.UPDATE_ONCE
	frame.add_child(view)
	frame.texture=view.get_texture()
	var camera=Camera3D.new()
	view.add_child(camera)
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.size=2.32 if id=="Captain Beak" else 2.64
	camera.position=Vector3(.105,1.085,5) if id=="Captain Beak" else Vector3(.2,1.195,5)
	var key=DirectionalLight3D.new()
	view.add_child(key)
	key.rotation_degrees=Vector3(-28,26,0)
	key.light_energy=1.13
	var rim=DirectionalLight3D.new()
	view.add_child(rim)
	rim.rotation_degrees=Vector3(-22,-125,0)
	rim.light_color=Color("ffdc99")
	rim.light_energy=1.6
	var actor
	if id=="Captain Beak":
		actor=Hero.piece(view,["trader",id],eagle)
	else:
		actor=preload("res://scenes/squirrel.tscn").instantiate()
		view.add_child(actor)
		dress(actor,id,"Sling")
		actor.stow_weapon(true)
		actor.pose(0.0)
	actor.rotation.y=PI-.28 if id=="Captain Beak" else PI+.205
	actor.reset_physics_interpolation()

static func scarf(m,color):
	m.oval(Vector3(0,1.036,-.04),Vector3(.403,.124,.345),color,14)
	m.oval(Vector3(.218,.987,-.296),Vector3(.102,.09,.074),color)
	m.beam(Vector3(.22,.976,-.292),Vector3(.305,.763,-.28),.071,.04,color,6)
	m.beam(Vector3(.224,.962,-.296),Vector3(.183,.802,-.327),.06,.019,color,6)

static func apron(m,color):
	m.block(Vector3(0,.705,-.345),Vector3(.373,.425,.038),color)
	m.block(Vector3(0,.667,-.372),Vector3(.29,.14,.024),Color(color).lightened(.13))
	for s in [-1,1]:
		m.beam(Vector3(s*.142,.88,-.343),Vector3(s*.205,1.073,-.159),.048,.043,color,6)
		m.oval(Vector3(s*.143,.866,-.37),Vector3(.029,.029,.017),BRASS,7,4)

static func moustache(m,color):
	for s in [-1,1]:
		for j in 3:
			var curl=Vector3(.146*s,-.289+.044*j,-.548)
			var tip=Vector3((.456-.045*j)*s,-.092+.028*j,-.39)
			Hero.lock(m,Vector3(.025*s,-.115,-.482),curl,tip,.061,.052,Color(color,.22).darkened(j*.04))

static func spectacles(m):
	m.beam(Vector3(-.058,.025,-.476),Vector3(.058,.025,-.476),.015,.015,BRASS,6)
	for s in [-1,1]:
		var pos=Vector3(s*.193,-.001,-.47)
		m.beam(pos+Vector3(.14*s,0,0),Vector3(.46*s,.038,.01),.012,.018,LEATHER,5)
		for i in 16:
			var edge=Vector3.RIGHT.rotated(Vector3.BACK,i*PI/8)*.145
			m.beam(pos+edge,pos+edge.rotated(Vector3.BACK,PI/8),.014,.014,BRASS,5)

static func goggles(m,border,lens):
	m.beam(Vector3.UP*.211,Vector3.UP*.31,.425,.395,INK,16)
	for s in [-1,1]:
		var p=Vector3(s*.163,.318,-.299)
		m.oval(p,Vector3(.164,.142,.089),LEATHER,12)
		m.oval(p+Vector3.FORWARD*.049,Vector3(.157,.132,.082),border,12)
		m.oval(p+Vector3.FORWARD*.079,Vector3(.124,.105,.073),lens,12)
		m.oval(p+Vector3(-.026,.035,-.144),Vector3(.06,.015,.01),"b1faff",7,4,.5)

static func cap(m,color):
	m.oval(Vector3(0,.227,-.28),Vector3(.38,.045,.259),INK,14)
	m.beam(Vector3.UP*.216,Vector3.UP*.334,.426,.413,color,16)
	m.beam(Vector3.UP*.248,Vector3.UP*.275,.43,.428,BRASS,16)
	m.oval(Vector3(0,.39,-.057),Vector3(.494,.184,.448),color,16)
	m.beam(Vector3(0,.39,-.49),Vector3(0,.39,-.531),.103,.087,BRASS,10)
	Hero.acorn(m,Vector3(0,.39,-.532),.69,-1)

static func sprig(m,p,s):
	for i in 3:
		var base=p+Vector3(.067*i*s,.018*i,.055*i)
		m.oval(base,Vector3(.084,.181,.04),["80b632","488f3f","bad740"][i],7,4,s*(.24+i*.51))
		m.beam(base+Vector3.FORWARD*.04,base+Vector3(.083*s,.147-i*.058,-.026),.012,.002,"d6e974",5)

static func pauldrons(m,color,trim):
	for s in [-1,1]:
		m.oval(Vector3(.327*s,.936,-.074),Vector3(.218,.142,.232),trim,10,5,.26*s)
		m.oval(Vector3(.324*s,.985,-.067),Vector3(.219,.139,.238),color,10,5,.25*s)
		m.oval(Vector3(.381*s,.989,-.283),Vector3(.036,.036,.019),trim,7,4)

static func cut(m,c,id):
	match id:
		"Nutorious":
			m.oval(Vector3(0,.358,0),Vector3(.451,.269,.412),"522b8a",16)
			m.beam(Vector3.UP*.207,Vector3.UP*.337,.451,.45,"8648b6",18)
			m.oval(Vector3(.196,.273,-.413),Vector3(.056,.067,.033),BRASS)
			m.oval(Vector3(.196,.304,-.419),Vector3(.067,.033,.034),"fff68d")
			for i in 11:
				var u=(i-5)*.2
				c.oval(Vector3(.25*u,.808+.19*u*u,-.365+.097*u*u),Vector3(.04,.034,.035),BRASS,7,4)
			c.block(Vector3(0,.74,-.378),Vector3(.126,.126,.04),BRASS,Vector3(0,0,PI/4))
		"Cheeky Chops":
			m.beam(Vector3.UP*.206,Vector3.UP*.31,.42,.373,"ffbf1e",16)
			m.oval(Vector3(-.365,.272,-.221),Vector3(.096,.085,.087),"ffb41a")
			m.beam(Vector3(-.363,.277,-.201),Vector3(-.608,.41,-.132),.073,.015,"ffd331")
			scarf(c,"ffc328")
			apron(c,"cb3220")
		"Captain Cashew","General Nibbles":
			var captain=id=="Captain Cashew"
			var color="1a355f" if captain else "446135"
			cap(m,color)
			if not captain: moustache(m,IVORY)
			pauldrons(c,color,BRASS)
			c.block(Vector3(0,.815,-.291),Vector3(.37,.392,.098),color)
			for s in [-1,1]:
				c.beam(Vector3(.164*s,.588,-.343),Vector3(.194*s,1.053,-.269),.022,.022,BRASS)
				for j in 6:
					var p=Vector3(s*(.297+.038*j),1.005-.016*j,-.29+.01*j)
					c.beam(p,p+Vector3(.047*s,-.109,.019),.021,.017,BRASS,6)
				for j in 3:
					c.oval(Vector3(.092*s,.694+.105*j,-.341),Vector3.ONE*.031,BRASS,7,4)
		"Bramble":
			m.oval(Vector3(0,.085,.123),Vector3(.526,.526,.49),"477035",14)
			for s in [-1,1]:
				m.oval(Vector3(.436*s,.019,-.079),Vector3(.096,.325,.212),"4c8138")
				sprig(m,Vector3(.184*s,.392,-.257),s)
			scarf(c,"709631")
		"Pecan Pete":
			m.oval(Vector3(0,.253,0),Vector3(.648,.058,.537),"ca7838",18)
			m.beam(Vector3.UP*.25,Vector3.UP*.553,.377,.303,"a55328",16)
			m.beam(Vector3.UP*.28,Vector3.UP*.356,.382,.359,LEATHER,16)
			m.block(Vector3(0,.318,-.382),Vector3(.103,.103,.031),BRASS,Vector3(0,0,PI/4))
			moustache(m,"ffcb81")
			scarf(c,"d82d19")
		"Hazel","Doctor Hazel":
			spectacles(m)
			if id=="Doctor Hazel":
				for s in [-1,1]:
					c.oval(Vector3(.213*s,.755,-.22),Vector3(.149,.288,.147),IVORY,12)
					c.beam(Vector3(.171*s,1.024,-.351),Vector3(.103*s,.779,-.391),.025,.02,"183a42")
					c.beam(Vector3(.103*s,.779,-.391),Vector3(0,.735,-.397),.02,.02,"183a42")
				c.beam(Vector3(0,.747,-.392),Vector3(0,.747,-.443),.071,.066,"89babc",12)
				c.oval(Vector3(0,.747,-.446),Vector3(.043,.043,.021),INK)
				c.block(Vector3(-.487,.568,-.197),Vector3(.24,.333,.042),LEATHER,Vector3(0,.17,-.13))
				c.block(Vector3(-.487,.568,-.228),Vector3(.209,.303,.012),IVORY,Vector3(0,.17,-.13))
				c.block(Vector3(-.465,.713,-.251),Vector3(.099,.047,.018),BRASS,Vector3(0,.17,-.13))
			else:
				sprig(m,Vector3(.303,.286,-.216),1)
				scarf(c,"16a18b")
		"Bush Bandit":
			m.beam(Vector3.UP*.204,Vector3.UP*.315,.433,.383,"3b7b37",16)
			sprig(m,Vector3(-.292,.325,-.256),-1)
			scarf(c,"234a32")
		"Duchess":
			m.beam(Vector3.UP*.301,Vector3.UP*.421,.272,.28,BRASS,16)
			for i in 7:
				var p=Vector3.FORWARD.rotated(Vector3.UP,i*TAU/7)
				m.beam(p*.235+Vector3.UP*.4,p*.287+Vector3.UP*.575,.09,.006,BRASS,6)
				m.oval(p*.287+Vector3.UP*.575,Vector3.ONE*.025,IVORY,7,4)
			m.oval(Vector3(0,.421,-.307),Vector3(.057,.078,.026),"db0f38")
			pauldrons(c,"8d143e",BRASS)
			scarf(c,"8d143e")
			c.oval(Vector3(0,.972,-.383),Vector3(.081,.087,.035),BRASS)
		"Pipkin":
			m.oval(Vector3(0,.305,0),Vector3(.472,.296,.453),"c27634",16)
			m.beam(Vector3.UP*.211,Vector3.UP*.314,.48,.474,"844021",18)
			m.beam(Vector3.UP*.552,Vector3(.077,.727,0),.062,.044,"673820")
			for i in 12:
				var p=Vector3.FORWARD.rotated(Vector3.UP,i*TAU/12)
				m.beam(p*.448+Vector3.UP*.325,p*.29+Vector3.UP*.53,.029,.011,"ed9840",5)
			scarf(c,"ffbf29")
		"Scurry":
			goggles(m,"26eaff","0066e0")
			scarf(c,"17abeb")
		"Biscuit":
			m.beam(Vector3.UP*.22,Vector3.UP*.395,.407,.355,IVORY,18)
			for i in 6:
				var p=Vector3.FORWARD.rotated(Vector3.UP,i*TAU/6)*.225
				m.oval(p+Vector3.UP*.5,Vector3(.217,.207,.233),"fff8df")
			m.oval(Vector3.UP*.585,Vector3(.295,.183,.291),IVORY)
			apron(c,"ed7429")
		"Walnut":
			m.beam(Vector3.UP*.205,Vector3.UP*.307,.418,.366,LEATHER,16)
			for i in 3:
				m.block(Vector3((i-1)*.088,.252,-.413),Vector3(.027,.103,.029),BRASS,Vector3(0,0,.375))
			pauldrons(c,"af612e","713726")
			scarf(c,"ff8016")
		"Rusty Red":
			goggles(m,"e3a14a","155366")
			apron(c,"263366")
			var steel=Color("c4cbd1a0")
			c.beam(Vector3(.478,.388,-.137),Vector3(.531,.744,-.211),.031,.041,steel)
			c.beam(Vector3(.531,.744,-.182),Vector3(.531,.744,-.24),.076,.076,steel,10)
			for s in [-1,1]:
				c.beam(Vector3(.531+.042*s,.766,-.216),Vector3(.533+.065*s,.856,-.216),.033,.019,steel)
		"Big Barry":
			for s in [-1,1]:
				m.beam(Vector3(.344+.037*s,-.081,-.371),Vector3(.344-.037*s,-.183,-.407),.009,.014,"a7532f",6)
			pauldrons(c,"532b83","ac80d8")
			scarf(c,"482538")
			c.beam(Vector3(.484,.607,-.108),Vector3(.519,.204,-.156),.033,.033,LEATHER)
			c.block(Vector3(.519,.263,-.156),Vector3(.253,.144,.156),Color("899bb8a0"))
			c.block(Vector3(.519,.263,-.156),Vector3(.079,.164,.179),BRASS)
		"Old Nut":
			spectacles(m)
			for i in 7:
				var t=(i-3)/3.0
				m.beam(Vector3(.255*t,-.208,-.377),Vector3(.244*t,-.569+.218*absf(t),-.407),.092,.014,IVORY,8)
			moustache(m,"fff7e6")
			c.beam(Vector3(0,.573,0),Vector3(0,1.066,0),.473,.348,"627f33",14)
			c.beam(Vector3(0,.593,0),Vector3(0,.652,0),.475,.466,"d0bf5d",14)
			scarf(c,"7a963c")
			for i in 5:
				var p=Vector3.FORWARD.rotated(Vector3.UP,(i-2)*.39)*.455
				Hero.acorn(c,p+Vector3.UP*.545,.52,-1)
			c.beam(Vector3(.503,.035,-.148),Vector3(.535,1.051,-.151),.034,.042,LEATHER)
			c.oval(Vector3(.535,1.073,-.146),Vector3(.122,.149,.068),LEATHER)
			Hero.acorn(c,Vector3(.535,1.07,-.203),.9,-1)

# Captain Beak is the only shopkeeper with wings and talons. This folded-wing
# pose is for his counter, independent of the full-size rideable eagle.
static func eagle(m):
	var hood="88412b"
	var flight="572820"
	var blue="1a5db3"
	m.oval(Vector3(0,.737,0),Vector3(.419,.509,.367),hood,16,8)
	m.beam(Vector3(0,.542,0),Vector3(0,.636,0),.411,.441,INK,16)
	m.block(Vector3(0,.589,-.423),Vector3(.148,.115,.038),BRASS)
	m.block(Vector3(0,.589,-.446),Vector3(.084,.062,.018),LEATHER)
	m.beam(Vector3(0,.632,-.379),Vector3(0,1.026,-.324),.018,.016,BRASS)
	for s in [-1,1]:
		m.oval(Vector3(.403*s,.787,-.018),Vector3(.193,.342,.24),flight,12,6,.307*s)
		for j in 4:
			m.oval(Vector3(s*(.524-.032*j),.57+.039*j,-.07-.034*j),Vector3(.092,.224,.104),[flight,"733222"][j%2],8,5,-.27*s)
		m.oval(Vector3(.315*s,1.05,-.061),Vector3(.207,.116,.255),"eac084",10,5,.34*s)
		m.beam(Vector3(.183*s,.433,0),Vector3(.235*s,.116,0),.096,.066,BRASS)
		m.oval(Vector3(.175*s,.359,0),Vector3(.15,.179,.174),flight)
		for i in 3:
			var foot=Vector3(.224*s+(i-1)*.085,.092,-.082)
			m.oval(foot,Vector3(.062,.071,.16),BRASS)
			m.beam(foot+Vector3.FORWARD*.126,foot+Vector3(0,-.073,-.212),.044,.002,INK)
		m.oval(Vector3(.155*s,.373,.421),Vector3(.114,.119,.492),IVORY)
	m.oval(Vector3(0,1.126,0),Vector3(.476,.144,.411),blue,16)
	m.beam(Vector3(-.364,1.134,.12),Vector3(-.787,1.253,.194),.109,.055,blue)
	m.beam(Vector3(-.364,1.121,.12),Vector3(-.712,1.002,.254),.095,.031,"20428c")
	var head=Carve.new()
	head.oval(Vector3.ZERO,Vector3(.443,.444,.385),IVORY,18,10)
	head.oval(Vector3(0,.215,.026),Vector3(.479,.303,.439),hood,16,8)
	for s in [-1,1]:
		for i in 5:
			var p=Vector3(s*i*.084,-.16,-.261+.008*i*i)
			head.beam(p,p+Vector3(.13*s,-.249+i*.012,-.074),.10,.008,"fff7e5",7)
		head.oval(Vector3(.435*s,.008,0),Vector3(.083,.299,.207),hood,10,6,.277*s)
		head.beam(Vector3(.432*s,.03,0),Vector3(.53*s,.03,0),.144,.12,LEATHER,12)
		head.beam(Vector3(.53*s,.03,0),Vector3(.549*s,.03,0),.084,.078,BRASS,12)
		head.oval(Vector3(.192*s,.043,-.307),Vector3(.141,.124,.085),INK,14)
		head.oval(Vector3(.192*s,.041,-.313),Vector3(.131,.114,.084),"fffefa",14)
		head.oval(Vector3(.164*s,.048,-.379),Vector3(.081,.093,.044),"bf6418",12)
		head.oval(Vector3(.154*s,.046,-.398),Vector3(.057,.071,.036),INK,12)
		head.oval(Vector3(.132*s,.077,-.431),Vector3.ONE*.024,IVORY,8,4)
		head.beam(Vector3(.055*s,.113,-.421),Vector3(.351*s,.192,-.279),.042,.022,LEATHER)
	head.oval(Vector3(0,-.134,-.397),Vector3(.171,.074,.193),"ec7a13")
	head.oval(Vector3(0,-.099,-.424),Vector3(.166,.064,.185),"5b1526")
	head.oval(Vector3(0,-.017,-.435),Vector3(.194,.095,.226),"ffb817",14)
	head.beam(Vector3(0,-.018,-.575),Vector3(0,-.147,-.689),.095,.006,"ffb817",12)
	goggles(head,BRASS,"156bac")
	m.normals.append_array(head.normals)
	m.colors.append_array(head.colors)
	for p in head.v: m.v.append(p+Vector3(0,1.577,-.046))
