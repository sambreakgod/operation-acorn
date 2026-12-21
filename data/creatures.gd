class_name Creatures
extends RefCounted
# Health, pace, attack, detection, size, hover height, carapace, status
const TYPES={
	"Fox":[215,4.6,19,18,2.12,0,"ed5828","Bleed"],
	"Owl":[164,5.6,18,24,1.65,4.7,"733d39","Slow"],
	"Viper":[143,3.57,13,14,1.62,0,"41b477","Venom"],
	"Ant":[46,3.85,8,12,1.0,0,"de5226",""],
	"Ladybird":[95,2.56,13,14,1.25,0,"ff2a3d",""],
	"Stag":[166,2.39,24,16,1.65,0,"414f99","Bleed"],
	"Spider":[70,4.1,10,10,1.2,0,"8e42ae","Web"],
	"Mosquito":[34,4.4,6,16,.93,1.18,"db8426","Venom"],
	"Dragonfly":[60,6.1,11,17,1.14,1.68,"06b89b",""],
	"Wasp":[38,5.8,7,14,1.0,1.35,"ffb41c","Venom"],
	"Hornet":[94,4.8,12,19,1.42,1.8,"ff6125",""],
	"Mantis":[112,3.7,19,15,1.55,0,"68bd24","Bleed"],
	"Centipede":[328,3.46,16,16,1.52,0,"eb5028","Venom"],
	"Queen":[1150,2.5,32,30,3.48,0,"b52a69","Venom"],
	"Rival":[105,4.6,14,24,1,0,"","Bleed"]
}
