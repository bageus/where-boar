extends RefCounted

## Arm rotations of the hunter rig's attack keys (model frame, as HunterRig poses), solved by
## tools/solve_arm_poses.py from tools/arm_poses.json. Generated: do not edit by hand.

const POSES := {
	"club_raised": {"upper_arm.R": Quaternion(-0.103, 0.506, -0.601, 0.611), "forearm.R": Quaternion(-0.339, -0.018, -0.006, 0.940), "hand.R": Quaternion(-0.143, -0.463, -0.309, 0.818)},
	"club_struck": {"upper_arm.R": Quaternion(0.002, 0.107, -0.969, 0.222), "forearm.R": Quaternion(0.010, 0.767, -0.012, 0.642), "hand.R": Quaternion(0.029, -0.621, 0.040, 0.782)},
	"thrust_low": {"upper_arm.R": Quaternion(0.096, -0.227, 0.738, 0.629), "forearm.R": Quaternion(-0.072, 0.851, 0.121, 0.507), "hand.R": Quaternion(-0.050, -0.674, 0.282, 0.681)},
	"thrust_jab": {"upper_arm.R": Quaternion(-0.104, 0.265, 0.772, 0.568), "forearm.R": Quaternion(-0.231, 0.656, 0.222, 0.683), "hand.R": Quaternion(-0.145, -0.433, -0.017, 0.890)},
	"spear_raised": {"upper_arm.R": Quaternion(-0.033, 0.129, -0.682, 0.719), "forearm.R": Quaternion(0.034, 0.441, -0.017, 0.897), "hand.R": Quaternion(0.023, -0.375, -0.207, 0.903)},
	"spear_struck": {"upper_arm.R": Quaternion(0.002, 0.066, -0.947, 0.313), "forearm.R": Quaternion(0.040, 0.747, -0.046, 0.661), "hand.R": Quaternion(0.036, -0.565, -0.000, 0.824)},
	"throw_back": {"upper_arm.R": Quaternion(-0.107, -0.214, -0.609, 0.756), "forearm.R": Quaternion(-0.017, 0.649, 0.015, 0.760), "hand.R": Quaternion(-0.004, -0.400, -0.510, 0.761)},
	"throw_release": {"upper_arm.R": Quaternion(0.000, -0.130, -0.807, 0.576), "forearm.R": Quaternion(0.016, 0.513, -0.010, 0.858), "hand.R": Quaternion(0.021, -0.443, -0.104, 0.890)},
	"throw_follow": {"upper_arm.R": Quaternion(-0.001, 0.088, -0.972, 0.218), "forearm.R": Quaternion(0.024, 0.728, -0.025, 0.685), "hand.R": Quaternion(0.022, -0.603, -0.045, 0.796)},
	"net_back": {"upper_arm.R": Quaternion(-0.021, -0.040, 0.629, 0.776), "forearm.R": Quaternion(-0.054, -0.015, -0.001, 0.998), "hand.R": Quaternion(-0.012, -0.894, -0.172, 0.413)},
	"net_release": {"upper_arm.R": Quaternion(-0.100, 0.787, -0.236, 0.561), "forearm.R": Quaternion(-0.319, -0.005, -0.002, 0.948), "hand.R": Quaternion(-0.134, -0.502, -0.102, 0.848)},
	"bow_aim": {"upper_arm.L": Quaternion(-0.291, -0.393, -0.033, 0.872), "forearm.L": Quaternion(-0.270, -0.497, -0.166, 0.808), "hand.L": Quaternion(-0.137, 0.307, 0.199, 0.921)},
	"bow_nock": {"upper_arm.R": Quaternion(-0.119, 0.830, 0.294, 0.459), "forearm.R": Quaternion(-0.278, 0.240, 0.072, 0.927), "hand.R": Quaternion(-0.132, -0.075, 0.065, 0.986)},
	"bow_drawn": {"upper_arm.R": Quaternion(-0.031, 0.866, -0.288, 0.406), "forearm.R": Quaternion(-0.119, -0.014, -0.002, 0.993), "hand.R": Quaternion(-0.029, -0.721, -0.461, 0.517)},
	"bow_loose": {"upper_arm.R": Quaternion(-0.048, 0.763, -0.403, 0.502), "forearm.R": Quaternion(-0.206, -0.017, -0.004, 0.978), "hand.R": Quaternion(-0.061, -0.703, -0.417, 0.572)},
	"sling_aim": {"upper_arm.L": Quaternion(-0.247, -0.509, -0.286, 0.773), "forearm.L": Quaternion(-0.171, -0.542, -0.114, 0.815), "hand.L": Quaternion(-0.083, 0.267, 0.242, 0.929)},
	"sling_drawn": {"upper_arm.R": Quaternion(-0.063, 0.465, 0.638, 0.611), "forearm.R": Quaternion(-0.036, 0.779, 0.046, 0.624), "hand.R": Quaternion(-0.019, -0.416, -0.077, 0.906)},
	"sling_loose": {"upper_arm.R": Quaternion(-0.008, 0.237, 0.711, 0.662), "forearm.R": Quaternion(0.012, 0.958, -0.039, 0.283), "hand.R": Quaternion(0.029, -0.504, -0.067, 0.861)},
	"rearm_reach": {"upper_arm.R": Quaternion(0.004, 0.201, -0.697, 0.688), "forearm.R": Quaternion(0.039, -0.014, 0.001, 0.999), "hand.R": Quaternion(0.016, -0.843, -0.030, 0.537)},
	"rearm_ready": {"upper_arm.R": Quaternion(0.008, 0.178, 0.641, 0.747), "forearm.R": Quaternion(-0.049, 0.809, 0.068, 0.582), "hand.R": Quaternion(-0.030, -0.770, -0.105, 0.628)},
}
