class_name SkillFarNodes
extends RefCounted
## The second half of the ember tree, same fields as SkillTree.NODES: the far branches that
## open in the later places and the nodes of the deep night. Read them through SkillTree.

const NODES: Array[Dictionary] = [
	# The far branches: two more posts and nodes that change what the hands do.
	{
		"id": "glass_3",
		"x": -3.95,
		"y": -3.2,
		"cost": 9000,
		"req": ["rekindle"],
		"fx": {"flame_add": 14.0},
		"icon": "glass"
	},
	{
		"id": "second_wind",
		"x": -5.2,
		"y": -3.3,
		"cost": 29000,
		"req": ["glass_3"],
		"fx": {"second_wind": 0.5},
		"icon": "dawn",
		"full": true,
		"dawns": 2
	},
	{
		"id": "flame_4",
		"x": -1.75,
		"y": -3.75,
		"cost": 48000,
		"req": ["flame_3"],
		"fx": {"radius_add": 30.0},
		"icon": "flame",
		"full": true,
		"dawns": 2
	},
	{
		"id": "pulse_light",
		"x": -4.55,
		"y": -0.95,
		"cost": 8000,
		"req": ["pulse_3"],
		"fx": {"pulse_glow": 3.0},
		"icon": "pulse"
	},
	{
		"id": "flare_slow",
		"x": -5.75,
		"y": 1.9,
		"cost": 10000,
		"req": ["flare_1"],
		"fx": {"flare_hold": 1.0},
		"icon": "oil"
	},
	{
		"id": "ember_oil",
		"x": -2.6,
		"y": 3.7,
		"cost": 6000,
		"req": ["auto"],
		"fx": {"ember_oil": 0.35},
		"icon": "oil"
	},
	{
		"id": "ember_4",
		"x": 0.65,
		"y": 3.8,
		"cost": 20000,
		"req": ["ember_3"],
		"fx": {"ember_mult": 1.3},
		"icon": "ember"
	},
	{
		"id": "horn",
		"x": 3.65,
		"y": 2.7,
		"cost": 3000,
		"req": ["drill"],
		"fx": {"unlock_tower": 5.0},
		"icon": "horn"
	},
	{
		"id": "horn_slow",
		"x": 4.8,
		"y": 2.6,
		"cost": 14000,
		"req": ["horn"],
		"fx": {"horn_slow": 3.0},
		"icon": "horn"
	},
	{
		"id": "wake",
		"x": 3.85,
		"y": 3.7,
		"cost": 12000,
		"req": ["horn"],
		"fx": {"wake": 4.0},
		"icon": "wake"
	},
	{
		"id": "strike",
		"x": 4.85,
		"y": 3.7,
		"cost": 40000,
		"req": ["wake"],
		"fx": {"strike": 0.6},
		"icon": "damage",
		"full": true,
		"dawns": 2
	},
	{
		"id": "lens",
		"x": 4.9,
		"y": -2.15,
		"cost": 4500,
		"req": ["range_1"],
		"fx": {"unlock_tower": 4.0},
		"icon": "lens"
	},
	{
		"id": "lens_line",
		"x": 6.0,
		"y": -2.15,
		"cost": 22000,
		"req": ["lens"],
		"fx": {"lens_line": 1.0},
		"icon": "lens",
		"full": true,
		"dawns": 2
	},
	{
		"id": "cinder",
		"x": 6.6,
		"y": -0.2,
		"cost": 16000,
		"req": ["mortar"],
		"fx": {"cinder": 5.0},
		"icon": "mortar"
	},
	{
		"id": "dmg_3",
		"x": 3.9,
		"y": -3.1,
		"cost": 60000,
		"req": ["rate_2"],
		"fx": {"damage_mult": 1.35},
		"icon": "damage",
		"full": true,
		"dawns": 2
	},
	# Deep night: after the first dawn, full game only.
	{
		"id": "deep_flame",
		"x": -0.6,
		"y": -3.55,
		"cost": 5000,
		"req": ["watch"],
		"fx": {"radius_add": 50.0, "flame_add": 10.0},
		"icon": "flame",
		"full": true,
		"dawns": 1
	},
	{
		"id": "deep_posts",
		"x": 1.6,
		"y": -3.55,
		"cost": 6000,
		"req": ["watch"],
		"fx": {"slots_add": 1.0, "damage_mult": 1.3},
		"icon": "slot",
		"full": true,
		"dawns": 1
	},
	{
		"id": "deep_horde",
		"x": 2.75,
		"y": -3.75,
		"cost": 8000,
		"req": ["deep_posts"],
		"fx": {"horde_mult": 1.4, "ember_mult": 1.2},
		"icon": "horde",
		"full": true,
		"dawns": 1
	},
	# The last branches, for the road behind the ice. Most of them ask for other places and other
	# moments, not for more of the same.
	{
		"id": "warm_wide",
		"x": 2.9,
		"y": 3.7,
		"cost": 15000,
		"req": ["drill"],
		"fx": {"warm_wide": 1.4},
		"icon": "slot",
		"full": true,
		"dawns": 4
	},
	{
		"id": "oil_3",
		"x": -6.69,
		"y": 1.76,
		"cost": 16000,
		"req": ["flare_slow"],
		"fx": {"oil_add": 80.0},
		"icon": "oil",
		"full": true,
		"dawns": 4
	},
	{
		"id": "torch",
		"x": 7.0,
		"y": 0.95,
		"cost": 18000,
		"req": ["cinder"],
		"fx": {"unlock_tower": 6.0},
		"icon": "torch",
		"full": true,
		"dawns": 3
	},
	{
		"id": "pulse_heal",
		"x": -5.6,
		"y": -1.25,
		"cost": 20000,
		"req": ["pulse_light"],
		"fx": {"pulse_heal": 1.5},
		"icon": "pulse",
		"full": true,
		"dawns": 3
	},
	{
		"id": "wire",
		"x": 7.5,
		"y": 1.85,
		"cost": 20000,
		"req": ["torch"],
		"fx": {"unlock_tower": 7.0},
		"icon": "wire",
		"full": true,
		"dawns": 4
	},
	{
		"id": "torch_wide",
		"x": 6.1,
		"y": 1.6,
		"cost": 20000,
		"req": ["torch"],
		"fx": {"torch_wide": 1.35},
		"icon": "torch",
		"full": true,
		"dawns": 4
	},
	{
		"id": "oil_flow",
		"x": -6.31,
		"y": 0.83,
		"cost": 22000,
		"req": ["oil_3"],
		"fx": {"oil_regen_mult": 1.5},
		"icon": "oil",
		"full": true,
		"dawns": 4
	},
	{
		"id": "last_stand",
		"x": 0.88,
		"y": -4.23,
		"cost": 22000,
		"req": ["deep_posts"],
		"fx": {"last_stand": 0.8},
		"icon": "dawn",
		"full": true,
		"dawns": 4
	},
	{
		"id": "beam_wide",
		"x": 7.0,
		"y": -1.1,
		"cost": 23000,
		"req": ["cinder"],
		"fx": {"beam_wide": 1.8},
		"icon": "beam",
		"full": true,
		"dawns": 4
	},
	{
		"id": "spark_fork",
		"x": 4.9,
		"y": -3.18,
		"cost": 25000,
		"req": ["lens"],
		"fx": {"spark_jumps": 1},
		"icon": "spark",
		"full": true,
		"dawns": 4
	},
	{
		"id": "pulse_sweep",
		"x": -5.75,
		"y": -2.25,
		"cost": 25000,
		"req": ["pulse_heal"],
		"fx": {"pulse_sweep": 1.0},
		"icon": "ember",
		"full": true,
		"dawns": 4
	},
	{
		"id": "bell_crack",
		"x": 5.77,
		"y": 2.56,
		"cost": 27000,
		"req": ["horn_slow"],
		"fx": {"brittle": 0.4},
		"icon": "bell",
		"full": true,
		"dawns": 4
	},
	{
		"id": "flare_2",
		"x": -6.42,
		"y": 2.7,
		"cost": 29000,
		"req": ["flare_slow"],
		"fx": {"flare_power_add": 0.25},
		"icon": "oil",
		"full": true,
		"dawns": 5
	},
	{
		"id": "wire_hold",
		"x": 7.57,
		"y": 2.86,
		"cost": 31000,
		"req": ["wire"],
		"fx": {"wire_hold": 1.0},
		"icon": "wire",
		"full": true,
		"dawns": 5
	},
	{
		"id": "glass_4",
		"x": -6.15,
		"y": -3.18,
		"cost": 40000,
		"req": ["second_wind"],
		"fx": {"flame_add": 22.0},
		"icon": "glass",
		"full": true,
		"dawns": 5
	},
	{
		"id": "range_2",
		"x": 5.85,
		"y": -3.23,
		"cost": 42000,
		"req": ["lens"],
		"fx": {"range_mult": 1.18},
		"icon": "range",
		"full": true,
		"dawns": 5
	},
	{
		"id": "torch_burn",
		"x": 6.66,
		"y": 2.35,
		"cost": 45000,
		"req": ["torch_wide"],
		"fx": {"torch_burn": 5.0},
		"icon": "torch",
		"full": true,
		"dawns": 5
	},
	{
		"id": "stomp",
		"x": 5.75,
		"y": 4.06,
		"cost": 45000,
		"req": ["strike"],
		"fx": {"stomp": 1.0},
		"icon": "march",
		"full": true,
		"dawns": 5
	},
	{
		"id": "ember_5",
		"x": 1.55,
		"y": 4.06,
		"cost": 48000,
		"req": ["ember_4"],
		"fx": {"ember_mult": 1.35},
		"icon": "ember",
		"full": true,
		"dawns": 5
	},
	{
		"id": "mortar_twin",
		"x": 7.55,
		"y": 0.1,
		"cost": 50000,
		"req": ["cinder"],
		"fx": {"mortar_twin": 1.0},
		"icon": "mortar",
		"full": true,
		"dawns": 5
	},
	{
		"id": "flame_5",
		"x": -2.57,
		"y": -4.24,
		"cost": 55000,
		"req": ["flame_4"],
		"fx": {"radius_add": 32.0},
		"icon": "flame",
		"full": true,
		"dawns": 6
	},
	{
		"id": "wire_two",
		"x": 7.15,
		"y": 3.72,
		"cost": 60000,
		"req": ["wire_hold"],
		"fx": {"wire_ends": 1},
		"icon": "wire",
		"full": true,
		"dawns": 5
	},
	{
		"id": "rate_3",
		"x": 3.84,
		"y": -4.06,
		"cost": 70000,
		"req": ["dmg_3"],
		"fx": {"rate_mult": 1.3},
		"icon": "rate",
		"full": true,
		"dawns": 6
	},
	{
		"id": "slot_6",
		"x": 2.1,
		"y": -4.5,
		"cost": 90000,
		"req": ["deep_horde"],
		"fx": {"slots_add": 1.0},
		"icon": "slot",
		"full": true,
		"dawns": 6
	},
	{
		"id": "dmg_4",
		"x": 4.7,
		"y": -4.48,
		"cost": 110000,
		"req": ["rate_3"],
		"fx": {"damage_mult": 1.4},
		"icon": "damage",
		"full": true,
		"dawns": 7
	},
]
