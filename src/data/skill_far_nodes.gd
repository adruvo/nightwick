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
		"cost": 34000,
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
		"x": -5.75,
		"y": -0.55,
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
		"x": 0.8,
		"y": 3.7,
		"cost": 22000,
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
		"x": 3.7,
		"y": 3.75,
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
		"cost": 26000,
		"req": ["lens"],
		"fx": {"lens_line": 1.0},
		"icon": "lens",
		"full": true,
		"dawns": 2
	},
	{
		"id": "cinder",
		"x": 6.7,
		"y": 0.1,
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
]
