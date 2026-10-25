class_name Kanchha extends Person
## The house robot. Old, dented, very proud, and does not miss the cat at all. He says it all with lids and a tilted head.

const HIS := {
	"stand": {"hands": Vector3(0.275, 0.41, -0.05), "turns": Vector3(12, 0, -8), "eyes": Vector3(46, 40, 0)},
	"proud": {"hips": Vector3(5, 0, 0), "chest": Vector3(4, 0, 0), "head": Vector3(9, 0, 0), "hands": Vector3(0.235, 0.5, -0.1), "turns": Vector3(20, 60, 30), "elbows": Vector3(1.6, 0, 0), "eyes": Vector3(30, 26, 0)},
	"sad": {"hips": Vector3(-4, 0, 0), "chest": Vector3(-5, 0, 0), "head": Vector3(-24, 0, 8), "hands": Vector3(0.22, 0.4, -0.09), "eyes": Vector3(22, 44, -17)},
	"happy": {"head": Vector3(6, 0, -7), "hands": Vector3(0.31, 0.6, -0.14), "turns": Vector3(60, 0, 20), "eyes": Vector3(50, 6, 0)},
	"doubt": {"chest": Vector3(-3, 0, 0), "head": Vector3(-7, 14, 12), "hands": Vector3(0.235, 0.5, -0.1), "turns": Vector3(20, 60, 30), "elbows": Vector3(1.6, 0, 0), "eyes": Vector3(16, 20, 9)},
	"dust": {"hips": Vector3(-6, 0, 0), "chest": Vector3(-7, 0, 0), "head": Vector3(-24, 0, 7), "hand_l": Vector3(-0.235, 0.49, -0.09), "turn_l": Vector3(20, -60, -30), "hand_r": Vector3(0.15, 0.55, -0.27), "turn_r": Vector3(34, 0, -10), "eyes": Vector3(36, 30, 4)},
	"wave": {"hand_l": Vector3(-0.275, 0.41, -0.05), "hand_r": Vector3(0.34, 0.92, -0.08), "turn_r": Vector3(176, 0, 0), "head": Vector3(4, 0, -9), "eyes": Vector3(50, 12, 0)},
	"namaste": {"hips": Vector3(-7, 0, 0), "chest": Vector3(-7, 0, 0), "head": Vector3(-16, 0, 0), "hands": Vector3(0.035, 0.63, -0.265), "turns": Vector3(150, 0, 0), "elbows": Vector3(1.2, 0, -0.8), "eyes": Vector3(8, 8, 0)},
	"give": {"hips": Vector3(-3, 0, 0), "chest": Vector3(-6, 0, 0), "head": Vector3(-6, 0, 6), "hands": Vector3(0.1, 0.57, -0.28), "turns": Vector3(95, 0, 0), "eyes": Vector3(50, 24, -5)},
}

func _poses() -> Dictionary: return HIS
func _unit() -> float: return 1.0

func _motion(delta: float) -> void:
	super(delta)
	if pose == "dust" and walking < 0.3:
		var t := sin(clock * 7.0)
		add[HAND_R] += Vector3(t * 0.075, absf(cos(clock * 7.0)) * 0.02, 0)
		add[TURN_R].y += t * 22.0
		add[CHEST].y += t * 3.0
	add[HEAD].z += 9.0 * (smoothstep(0.55, 0.62, fposmod(clock * 0.13, 1.0)) - smoothstep(0.85, 0.92, fposmod(clock * 0.13, 1.0)))     # thinks about it
	add[SPINE].z += sin(stride * TAU) * 5.0 * walking                            # he waddles
