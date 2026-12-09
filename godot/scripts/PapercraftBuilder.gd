class_name PapercraftBuilder
extends RefCounted

const HERO_2D_LAYOUTS: Dictionary = {
	"warrior": [{"id": "leg_l", "col": 7, "cx": 108.1, "cy": 203.0, "w": 33, "h": 60, "flip": true, "rot": 0.0}, {"id": "leg_r", "col": 7, "cx": 148.9, "cy": 203.0, "w": 33, "h": 60, "flip": false, "rot": 0.0}, {"id": "torso", "col": 3, "cx": 128.0, "cy": 148.0, "w": 65, "h": 78, "flip": false, "rot": 0.0}, {"id": "arm_l", "col": 6, "cx": 83.0, "cy": 141.0, "w": 49, "h": 62, "flip": true, "rot": 0.0}, {"id": "arm_r", "col": 6, "cx": 174.0, "cy": 141.0, "w": 49, "h": 62, "flip": false, "rot": 0.0}, {"id": "head", "col": 0, "cx": 128.0, "cy": 76.0, "w": 68, "h": 80, "flip": false, "rot": 0.0}, {"id": "weapon", "col": 8, "cx": 47.0, "cy": 146.0, "w": 27, "h": 76, "flip": false, "rot": 39.0}, {"id": "shield", "col": 9, "cx": 196.0, "cy": 162.0, "w": 48, "h": 66, "flip": false, "rot": -11.0}],
	"paladin": [{"id": "leg_l", "col": 7, "cx": 110.1, "cy": 203.0, "w": 32, "h": 60, "flip": true, "rot": 0.0}, {"id": "leg_r", "col": 7, "cx": 146.9, "cy": 203.0, "w": 32, "h": 60, "flip": false, "rot": 0.0}, {"id": "torso", "col": 3, "cx": 128.0, "cy": 148.0, "w": 80, "h": 78, "flip": false, "rot": 0.0}, {"id": "arm_l", "col": 6, "cx": 95.0, "cy": 145.0, "w": 41, "h": 62, "flip": true, "rot": -30.0}, {"id": "arm_r", "col": 6, "cx": 161.0, "cy": 145.0, "w": 41, "h": 62, "flip": false, "rot": 30.0}, {"id": "head", "col": 0, "cx": 128.0, "cy": 80.0, "w": 89, "h": 80, "flip": false, "rot": 0.0}, {"id": "weapon", "col": 8, "cx": 110.0, "cy": 146.0, "w": 26, "h": 76, "flip": false, "rot": -36.0}, {"id": "shield", "col": 9, "cx": 163.0, "cy": 172.0, "w": 48, "h": 66, "flip": false, "rot": 4.0}],
	"seraph_guard": [{"id": "leg_l", "col": 7, "cx": 114.0, "cy": 199.0, "w": 23, "h": 60, "flip": true, "rot": 0.0}, {"id": "leg_r", "col": 7, "cx": 143.0, "cy": 199.0, "w": 23, "h": 60, "flip": false, "rot": 0.0}, {"id": "torso", "col": 3, "cx": 128.0, "cy": 148.0, "w": 73, "h": 78, "flip": false, "rot": 0.0}, {"id": "arm_l", "col": 6, "cx": 90.0, "cy": 148.0, "w": 30, "h": 62, "flip": true, "rot": -15.0}, {"id": "arm_r", "col": 6, "cx": 166.0, "cy": 148.0, "w": 30, "h": 62, "flip": false, "rot": 15.0}, {"id": "head", "col": 0, "cx": 128.0, "cy": 76.0, "w": 89, "h": 80, "flip": false, "rot": 0.0}, {"id": "weapon", "col": 8, "cx": 91.0, "cy": 166.0, "w": 81, "h": 76, "flip": false, "rot": 9.0}],
	"veil_judge": [{"id": "leg_l", "col": 7, "cx": 110.7, "cy": 203.0, "w": 24, "h": 60, "flip": true, "rot": 0.0}, {"id": "leg_r", "col": 7, "cx": 146.3, "cy": 203.0, "w": 24, "h": 60, "flip": false, "rot": 0.0}, {"id": "torso", "col": 3, "cx": 128.0, "cy": 148.0, "w": 69, "h": 78, "flip": false, "rot": 0.0}, {"id": "arm_l", "col": 6, "cx": 89.0, "cy": 145.0, "w": 30, "h": 62, "flip": true, "rot": -15.0}, {"id": "arm_r", "col": 6, "cx": 168.0, "cy": 145.0, "w": 30, "h": 62, "flip": false, "rot": 15.0}, {"id": "head", "col": 0, "cx": 128.0, "cy": 77.0, "w": 86, "h": 80, "flip": false, "rot": 0.0}, {"id": "weapon", "col": 8, "cx": 117.0, "cy": 144.0, "w": 71, "h": 92, "flip": false, "rot": -40.0}],
	"berserker": [{"id": "leg_l", "col": 7, "cx": 111.8, "cy": 203.0, "w": 33, "h": 60, "flip": true, "rot": 0.0}, {"id": "leg_r", "col": 7, "cx": 145.2, "cy": 203.0, "w": 33, "h": 60, "flip": false, "rot": 0.0}, {"id": "torso", "col": 3, "cx": 128.0, "cy": 148.0, "w": 68, "h": 78, "flip": false, "rot": 0.0}, {"id": "arm_l", "col": 6, "cx": 97.0, "cy": 147.0, "w": 40, "h": 62, "flip": true, "rot": -30.0}, {"id": "arm_r", "col": 6, "cx": 159.0, "cy": 147.0, "w": 40, "h": 62, "flip": false, "rot": 30.0}, {"id": "head", "col": 0, "cx": 128.0, "cy": 80.0, "w": 76, "h": 80, "flip": false, "rot": 0.0}, {"id": "weapon", "col": 8, "cx": 129.0, "cy": 161.0, "w": 62, "h": 92, "flip": false, "rot": -70.0}],
	"blood_warlord": [{"id": "leg_l", "col": 7, "cx": 108.1, "cy": 203.0, "w": 42, "h": 60, "flip": true, "rot": 0.0}, {"id": "leg_r", "col": 7, "cx": 148.9, "cy": 203.0, "w": 42, "h": 60, "flip": false, "rot": 0.0}, {"id": "torso", "col": 3, "cx": 128.0, "cy": 148.0, "w": 91, "h": 78, "flip": false, "rot": 0.0}, {"id": "arm_l", "col": 6, "cx": 84.0, "cy": 150.0, "w": 31, "h": 62, "flip": true, "rot": 0.0}, {"id": "arm_r", "col": 6, "cx": 172.0, "cy": 150.0, "w": 31, "h": 62, "flip": false, "rot": 0.0}, {"id": "head", "col": 0, "cx": 128.0, "cy": 80.0, "w": 84, "h": 80, "flip": false, "rot": 0.0}, {"id": "weapon", "col": 8, "cx": 121.0, "cy": 154.0, "w": 66, "h": 92, "flip": false, "rot": -55.0}],
	"doom_reaver": [{"id": "leg_l", "col": 7, "cx": 108.2, "cy": 203.0, "w": 26, "h": 60, "flip": true, "rot": 0.0}, {"id": "leg_r", "col": 7, "cx": 148.8, "cy": 203.0, "w": 26, "h": 60, "flip": false, "rot": 0.0}, {"id": "torso", "col": 3, "cx": 128.0, "cy": 148.0, "w": 71, "h": 78, "flip": false, "rot": 0.0}, {"id": "arm_l", "col": 6, "cx": 94.0, "cy": 145.0, "w": 33, "h": 62, "flip": true, "rot": 0.0}, {"id": "arm_r", "col": 6, "cx": 162.0, "cy": 145.0, "w": 33, "h": 62, "flip": false, "rot": 0.0}, {"id": "head", "col": 0, "cx": 128.0, "cy": 82.0, "w": 78, "h": 80, "flip": false, "rot": 0.0}, {"id": "weapon", "col": 8, "cx": 120.0, "cy": 150.0, "w": 85, "h": 74, "flip": false, "rot": -40.0}],
	"archer": [{"id": "leg", "col": 7, "cx": 128.0, "cy": 199.0, "w": 63, "h": 52, "flip": false, "rot": 0.0}, {"id": "arm_r", "col": 6, "cx": 187.0, "cy": 165.0, "w": 74, "h": 72, "flip": false, "rot": 0.0}, {"id": "arm_l", "col": 6, "cx": 70.0, "cy": 165.0, "w": 74, "h": 72, "flip": true, "rot": 0.0}, {"id": "torso", "col": 3, "cx": 128.0, "cy": 158.0, "w": 87, "h": 76, "flip": false, "rot": 0.0}, {"id": "head", "col": 0, "cx": 128.0, "cy": 98.0, "w": 78, "h": 72, "flip": false, "rot": 0.0}, {"id": "weapon", "col": 8, "cx": 180.0, "cy": 160.0, "w": 80, "h": 58, "flip": false, "rot": 0.0}],
	"marksman": [{"id": "leg", "col": 7, "cx": 128.0, "cy": 181.0, "w": 76, "h": 52, "flip": false, "rot": 0.0}, {"id": "arm_r", "col": 6, "cx": 191.0, "cy": 148.6, "w": 73, "h": 72, "flip": false, "rot": 0.0}, {"id": "arm_l", "col": 6, "cx": 65.0, "cy": 148.6, "w": 73, "h": 72, "flip": true, "rot": 0.0}, {"id": "torso", "col": 3, "cx": 128.0, "cy": 148.0, "w": 91, "h": 76, "flip": false, "rot": 0.0}, {"id": "head", "col": 0, "cx": 128.0, "cy": 89.0, "w": 72, "h": 72, "flip": false, "rot": 0.0}, {"id": "weapon", "col": 8, "cx": 175.0, "cy": 121.0, "w": 80, "h": 30, "flip": false, "rot": 0.0}],
	"sniper_lord": [{"id": "leg", "col": 7, "cx": 128.0, "cy": 179.0, "w": 83, "h": 52, "flip": false, "rot": 0.0}, {"id": "arm_r", "col": 6, "cx": 180.0, "cy": 149.0, "w": 77, "h": 72, "flip": false, "rot": 0.0}, {"id": "arm_l", "col": 6, "cx": 76.0, "cy": 149.0, "w": 77, "h": 72, "flip": true, "rot": 0.0}, {"id": "torso", "col": 3, "cx": 128.0, "cy": 148.0, "w": 81, "h": 76, "flip": false, "rot": 0.0}, {"id": "head", "col": 0, "cx": 128.0, "cy": 89.0, "w": 68, "h": 72, "flip": false, "rot": 0.0}, {"id": "weapon", "col": 8, "cx": 172.0, "cy": 126.0, "w": 80, "h": 30, "flip": false, "rot": 0.0}],
	"star_archer": [{"id": "leg", "col": 7, "cx": 128.0, "cy": 196.0, "w": 63, "h": 52, "flip": false, "rot": 0.0}, {"id": "arm_r", "col": 6, "cx": 183.0, "cy": 165.0, "w": 73, "h": 72, "flip": false, "rot": 0.0}, {"id": "arm_l", "col": 6, "cx": 73.0, "cy": 165.0, "w": 73, "h": 72, "flip": true, "rot": 0.0}, {"id": "torso", "col": 3, "cx": 128.0, "cy": 152.0, "w": 111, "h": 76, "flip": false, "rot": 0.0}, {"id": "head", "col": 0, "cx": 128.0, "cy": 96.0, "w": 77, "h": 72, "flip": false, "rot": 0.0}, {"id": "weapon", "col": 8, "cx": 168.0, "cy": 139.0, "w": 80, "h": 45, "flip": false, "rot": 0.0}],
	"trapper": [{"id": "leg_l", "col": 7, "cx": 108.7, "cy": 203.0, "w": 30, "h": 60, "flip": true, "rot": 0.0}, {"id": "leg_r", "col": 7, "cx": 148.3, "cy": 203.0, "w": 30, "h": 60, "flip": false, "rot": 0.0}, {"id": "torso", "col": 3, "cx": 128.0, "cy": 148.0, "w": 68, "h": 78, "flip": false, "rot": 0.0}, {"id": "arm_l", "col": 6, "cx": 70.0, "cy": 154.0, "w": 66, "h": 70, "flip": true, "rot": 0.0}, {"id": "arm_r", "col": 6, "cx": 189.0, "cy": 154.0, "w": 66, "h": 70, "flip": false, "rot": 0.0}, {"id": "head", "col": 0, "cx": 128.0, "cy": 80.0, "w": 64, "h": 80, "flip": false, "rot": 0.0}, {"id": "weapon", "col": 8, "cx": 49.0, "cy": 174.0, "w": 27, "h": 82, "flip": false, "rot": 9.0}],
	"frost_ranger": [{"id": "leg_l", "col": 7, "cx": 114.0, "cy": 202.0, "w": 23, "h": 60, "flip": true, "rot": 0.0}, {"id": "leg_r", "col": 7, "cx": 143.0, "cy": 202.0, "w": 23, "h": 60, "flip": false, "rot": 0.0}, {"id": "torso", "col": 3, "cx": 128.0, "cy": 148.0, "w": 81, "h": 78, "flip": false, "rot": 0.0}, {"id": "arm_l", "col": 6, "cx": 93.0, "cy": 157.0, "w": 35, "h": 70, "flip": true, "rot": 0.0}, {"id": "arm_r", "col": 6, "cx": 164.0, "cy": 157.0, "w": 35, "h": 70, "flip": false, "rot": 0.0}, {"id": "head", "col": 0, "cx": 128.0, "cy": 80.0, "w": 84, "h": 80, "flip": false, "rot": 0.0}, {"id": "weapon", "col": 8, "cx": 86.0, "cy": 141.0, "w": 86, "h": 82, "flip": false, "rot": 69.0}],
	"tempest_hunter": [{"id": "leg_l", "col": 7, "cx": 110.8, "cy": 203.0, "w": 32, "h": 60, "flip": true, "rot": 0.0}, {"id": "leg_r", "col": 7, "cx": 146.2, "cy": 203.0, "w": 32, "h": 60, "flip": false, "rot": 0.0}, {"id": "torso", "col": 3, "cx": 128.0, "cy": 148.0, "w": 66, "h": 78, "flip": false, "rot": 0.0}, {"id": "arm_l", "col": 6, "cx": 95.0, "cy": 159.0, "w": 34, "h": 70, "flip": true, "rot": 0.0}, {"id": "arm_r", "col": 6, "cx": 161.0, "cy": 159.0, "w": 34, "h": 70, "flip": false, "rot": 0.0}, {"id": "head", "col": 0, "cx": 128.0, "cy": 89.0, "w": 71, "h": 80, "flip": false, "rot": 0.0}, {"id": "weapon", "col": 8, "cx": 162.0, "cy": 172.0, "w": 25, "h": 82, "flip": false, "rot": 174.0}, {"id": "shield", "col": 9, "cx": 181.0, "cy": 177.0, "w": 10, "h": 68, "flip": false, "rot": -105.0}],
	"spearman": [{"id": "leg_l", "col": 7, "cx": 108.4, "cy": 203.0, "w": 30, "h": 60, "flip": true, "rot": 0.0}, {"id": "leg_r", "col": 7, "cx": 148.6, "cy": 203.0, "w": 30, "h": 60, "flip": false, "rot": 0.0}, {"id": "torso", "col": 3, "cx": 128.0, "cy": 148.0, "w": 66, "h": 78, "flip": false, "rot": 0.0}, {"id": "arm_l", "col": 6, "cx": 80.0, "cy": 147.0, "w": 47, "h": 62, "flip": true, "rot": 0.0}, {"id": "arm_r", "col": 6, "cx": 176.0, "cy": 147.0, "w": 47, "h": 62, "flip": false, "rot": 0.0}, {"id": "head", "col": 0, "cx": 128.0, "cy": 74.0, "w": 76, "h": 80, "flip": false, "rot": 0.0}, {"id": "weapon", "col": 8, "cx": 60.0, "cy": 146.0, "w": 38, "h": 92, "flip": false, "rot": 50.0}],
	"dragoon": [{"id": "leg_l", "col": 7, "cx": 110.3, "cy": 203.0, "w": 30, "h": 60, "flip": true, "rot": 0.0}, {"id": "leg_r", "col": 7, "cx": 146.7, "cy": 203.0, "w": 30, "h": 60, "flip": false, "rot": 0.0}, {"id": "torso", "col": 3, "cx": 128.0, "cy": 148.0, "w": 84, "h": 78, "flip": false, "rot": 0.0}, {"id": "arm_l", "col": 6, "cx": 94.0, "cy": 148.0, "w": 39, "h": 62, "flip": true, "rot": -15.0}, {"id": "arm_r", "col": 6, "cx": 162.0, "cy": 148.0, "w": 39, "h": 62, "flip": false, "rot": 15.0}, {"id": "head", "col": 0, "cx": 128.0, "cy": 80.0, "w": 77, "h": 80, "flip": false, "rot": 0.0}, {"id": "weapon", "col": 8, "cx": 124.0, "cy": 148.0, "w": 23, "h": 92, "flip": false, "rot": -40.0}],
	"sky_dragoon": [{"id": "leg_l", "col": 7, "cx": 109.6, "cy": 203.0, "w": 28, "h": 60, "flip": true, "rot": 0.0}, {"id": "leg_r", "col": 7, "cx": 147.4, "cy": 203.0, "w": 28, "h": 60, "flip": false, "rot": 0.0}, {"id": "torso", "col": 3, "cx": 128.0, "cy": 148.0, "w": 69, "h": 78, "flip": false, "rot": 0.0}, {"id": "arm_l", "col": 6, "cx": 92.0, "cy": 146.0, "w": 31, "h": 62, "flip": true, "rot": 0.0}, {"id": "arm_r", "col": 6, "cx": 164.0, "cy": 146.0, "w": 31, "h": 62, "flip": false, "rot": 0.0}, {"id": "head", "col": 0, "cx": 128.0, "cy": 80.0, "w": 93, "h": 80, "flip": false, "rot": 0.0}, {"id": "weapon", "col": 8, "cx": 127.0, "cy": 156.0, "w": 29, "h": 92, "flip": false, "rot": -55.0}],
	"inferno_lancer": [{"id": "leg_l", "col": 7, "cx": 106.9, "cy": 203.0, "w": 31, "h": 60, "flip": true, "rot": 0.0}, {"id": "leg_r", "col": 7, "cx": 150.1, "cy": 203.0, "w": 31, "h": 60, "flip": false, "rot": 0.0}, {"id": "torso", "col": 3, "cx": 128.0, "cy": 148.0, "w": 72, "h": 78, "flip": false, "rot": 0.0}, {"id": "arm_l", "col": 6, "cx": 97.0, "cy": 143.0, "w": 37, "h": 62, "flip": true, "rot": 0.0}, {"id": "arm_r", "col": 6, "cx": 159.0, "cy": 143.0, "w": 37, "h": 62, "flip": false, "rot": 0.0}, {"id": "head", "col": 0, "cx": 128.0, "cy": 80.0, "w": 60, "h": 80, "flip": false, "rot": 0.0}, {"id": "weapon", "col": 8, "cx": 127.0, "cy": 134.0, "w": 50, "h": 92, "flip": false, "rot": -40.0}],
	"sentinel": [{"id": "leg_l", "col": 7, "cx": 109.6, "cy": 203.0, "w": 32, "h": 60, "flip": true, "rot": 0.0}, {"id": "leg_r", "col": 7, "cx": 147.4, "cy": 203.0, "w": 32, "h": 60, "flip": false, "rot": 0.0}, {"id": "torso", "col": 3, "cx": 128.0, "cy": 148.0, "w": 59, "h": 78, "flip": false, "rot": 0.0}, {"id": "arm_l", "col": 6, "cx": 86.0, "cy": 145.0, "w": 36, "h": 62, "flip": true, "rot": -45.0}, {"id": "arm_r", "col": 6, "cx": 170.0, "cy": 145.0, "w": 36, "h": 62, "flip": false, "rot": 45.0}, {"id": "head", "col": 0, "cx": 128.0, "cy": 94.0, "w": 61, "h": 80, "flip": false, "rot": 0.0}, {"id": "weapon", "col": 8, "cx": 117.0, "cy": 166.0, "w": 29, "h": 92, "flip": false, "rot": -85.0}],
	"glacier_warden": [{"id": "leg_l", "col": 7, "cx": 108.7, "cy": 203.0, "w": 26, "h": 60, "flip": true, "rot": 0.0}, {"id": "leg_r", "col": 7, "cx": 148.3, "cy": 203.0, "w": 26, "h": 60, "flip": false, "rot": 0.0}, {"id": "torso", "col": 3, "cx": 128.0, "cy": 148.0, "w": 75, "h": 78, "flip": false, "rot": 0.0}, {"id": "arm_l", "col": 6, "cx": 92.0, "cy": 150.0, "w": 30, "h": 62, "flip": true, "rot": 0.0}, {"id": "arm_r", "col": 6, "cx": 164.0, "cy": 150.0, "w": 30, "h": 62, "flip": false, "rot": 0.0}, {"id": "head", "col": 0, "cx": 128.0, "cy": 82.0, "w": 90, "h": 80, "flip": false, "rot": 0.0}, {"id": "weapon", "col": 8, "cx": 129.0, "cy": 148.0, "w": 66, "h": 92, "flip": false, "rot": -40.0}],
	"iron_bastion": [{"id": "leg_l", "col": 7, "cx": 109.5, "cy": 203.0, "w": 26, "h": 60, "flip": true, "rot": 0.0}, {"id": "leg_r", "col": 7, "cx": 147.5, "cy": 203.0, "w": 26, "h": 60, "flip": false, "rot": 0.0}, {"id": "torso", "col": 3, "cx": 128.0, "cy": 148.0, "w": 74, "h": 78, "flip": false, "rot": 0.0}, {"id": "arm_l", "col": 6, "cx": 88.0, "cy": 148.0, "w": 30, "h": 62, "flip": true, "rot": -15.0}, {"id": "arm_r", "col": 6, "cx": 168.0, "cy": 148.0, "w": 30, "h": 62, "flip": false, "rot": 15.0}, {"id": "head", "col": 0, "cx": 128.0, "cy": 82.0, "w": 78, "h": 80, "flip": false, "rot": 0.0}, {"id": "weapon", "col": 8, "cx": 151.0, "cy": 151.0, "w": 15, "h": 76, "flip": false, "rot": 39.0}, {"id": "shield", "col": 9, "cx": 91.0, "cy": 175.0, "w": 58, "h": 66, "flip": false, "rot": 4.0}],
	"mage": [{"id": "leg_l", "col": 7, "cx": 105.9, "cy": 208.0, "w": 37, "h": 34, "flip": true, "rot": 0.0}, {"id": "leg_r", "col": 7, "cx": 151.1, "cy": 208.0, "w": 37, "h": 34, "flip": false, "rot": 0.0}, {"id": "torso", "col": 3, "cx": 128.0, "cy": 160.0, "w": 91, "h": 86, "flip": false, "rot": 0.0}, {"id": "arm_l", "col": 6, "cx": 87.0, "cy": 160.0, "w": 56, "h": 62, "flip": true, "rot": 0.0}, {"id": "arm_r", "col": 6, "cx": 168.0, "cy": 160.0, "w": 56, "h": 62, "flip": false, "rot": 0.0}, {"id": "head", "col": 0, "cx": 128.0, "cy": 88.0, "w": 81, "h": 80, "flip": false, "rot": 0.0}, {"id": "weapon", "col": 8, "cx": 212.0, "cy": 155.0, "w": 36, "h": 92, "flip": false, "rot": -40.0}],
	"pyromancer": [{"id": "leg_l", "col": 7, "cx": 107.0, "cy": 210.0, "w": 43, "h": 34, "flip": true, "rot": 0.0}, {"id": "leg_r", "col": 7, "cx": 150.0, "cy": 210.0, "w": 43, "h": 34, "flip": false, "rot": 0.0}, {"id": "torso", "col": 3, "cx": 128.0, "cy": 160.0, "w": 72, "h": 86, "flip": false, "rot": 0.0}, {"id": "arm_l", "col": 6, "cx": 83.0, "cy": 158.0, "w": 54, "h": 62, "flip": true, "rot": 0.0}, {"id": "arm_r", "col": 6, "cx": 175.0, "cy": 158.0, "w": 54, "h": 62, "flip": false, "rot": 0.0}, {"id": "head", "col": 0, "cx": 128.0, "cy": 84.0, "w": 90, "h": 80, "flip": false, "rot": 0.0}, {"id": "weapon", "col": 8, "cx": 43.0, "cy": 153.0, "w": 31, "h": 92, "flip": false, "rot": 35.0}],
	"solar_archmage": [{"id": "leg_l", "col": 7, "cx": 113.0, "cy": 207.0, "w": 24, "h": 34, "flip": true, "rot": 0.0}, {"id": "leg_r", "col": 7, "cx": 144.0, "cy": 207.0, "w": 24, "h": 34, "flip": false, "rot": 0.0}, {"id": "torso", "col": 3, "cx": 128.0, "cy": 160.0, "w": 85, "h": 86, "flip": false, "rot": 0.0}, {"id": "arm_l", "col": 6, "cx": 90.0, "cy": 160.0, "w": 30, "h": 62, "flip": true, "rot": 0.0}, {"id": "arm_r", "col": 6, "cx": 167.0, "cy": 160.0, "w": 30, "h": 62, "flip": false, "rot": 0.0}, {"id": "head", "col": 0, "cx": 128.0, "cy": 81.0, "w": 100, "h": 80, "flip": false, "rot": 0.0}, {"id": "weapon", "col": 8, "cx": 122.0, "cy": 156.0, "w": 39, "h": 92, "flip": false, "rot": -40.0}],
	"meteor_sage": [{"id": "leg_l", "col": 7, "cx": 112.0, "cy": 205.0, "w": 25, "h": 34, "flip": true, "rot": 0.0}, {"id": "leg_r", "col": 7, "cx": 145.0, "cy": 205.0, "w": 25, "h": 34, "flip": false, "rot": 0.0}, {"id": "torso", "col": 3, "cx": 128.0, "cy": 160.0, "w": 81, "h": 86, "flip": false, "rot": 0.0}, {"id": "arm_l", "col": 6, "cx": 90.0, "cy": 153.0, "w": 29, "h": 62, "flip": true, "rot": 0.0}, {"id": "arm_r", "col": 6, "cx": 166.0, "cy": 153.0, "w": 29, "h": 62, "flip": false, "rot": 0.0}, {"id": "head", "col": 0, "cx": 128.0, "cy": 85.0, "w": 96, "h": 80, "flip": false, "rot": 0.0}, {"id": "weapon", "col": 8, "cx": 121.0, "cy": 149.0, "w": 40, "h": 92, "flip": false, "rot": -40.0}],
	"necromancer": [{"id": "leg_l", "col": 7, "cx": 106.2, "cy": 208.0, "w": 41, "h": 34, "flip": true, "rot": 0.0}, {"id": "leg_r", "col": 7, "cx": 150.8, "cy": 208.0, "w": 41, "h": 34, "flip": false, "rot": 0.0}, {"id": "torso", "col": 3, "cx": 128.0, "cy": 160.0, "w": 69, "h": 86, "flip": false, "rot": 0.0}, {"id": "arm_l", "col": 6, "cx": 98.0, "cy": 163.0, "w": 45, "h": 62, "flip": true, "rot": -30.0}, {"id": "arm_r", "col": 6, "cx": 157.0, "cy": 163.0, "w": 45, "h": 62, "flip": false, "rot": 30.0}, {"id": "head", "col": 0, "cx": 128.0, "cy": 91.0, "w": 79, "h": 80, "flip": false, "rot": 0.0}, {"id": "weapon", "col": 8, "cx": 123.0, "cy": 160.0, "w": 17, "h": 92, "flip": false, "rot": -40.0}],
	"necro_lord": [{"id": "leg_l", "col": 7, "cx": 115.0, "cy": 208.0, "w": 26, "h": 34, "flip": true, "rot": 0.0}, {"id": "leg_r", "col": 7, "cx": 142.0, "cy": 208.0, "w": 26, "h": 34, "flip": false, "rot": 0.0}, {"id": "torso", "col": 3, "cx": 128.0, "cy": 160.0, "w": 93, "h": 86, "flip": false, "rot": 0.0}, {"id": "arm_l", "col": 6, "cx": 88.0, "cy": 167.0, "w": 31, "h": 62, "flip": true, "rot": -15.0}, {"id": "arm_r", "col": 6, "cx": 168.0, "cy": 167.0, "w": 31, "h": 62, "flip": false, "rot": 15.0}, {"id": "head", "col": 0, "cx": 128.0, "cy": 90.0, "w": 74, "h": 80, "flip": false, "rot": 0.0}, {"id": "weapon", "col": 8, "cx": 136.0, "cy": 180.0, "w": 78, "h": 74, "flip": false, "rot": 110.0}],
	"lich_king": [{"id": "leg_l", "col": 7, "cx": 113.0, "cy": 208.0, "w": 26, "h": 34, "flip": true, "rot": 0.0}, {"id": "leg_r", "col": 7, "cx": 145.0, "cy": 208.0, "w": 26, "h": 34, "flip": false, "rot": 0.0}, {"id": "torso", "col": 3, "cx": 128.0, "cy": 160.0, "w": 87, "h": 86, "flip": false, "rot": 0.0}, {"id": "arm_l", "col": 6, "cx": 90.0, "cy": 156.0, "w": 31, "h": 62, "flip": true, "rot": 0.0}, {"id": "arm_r", "col": 6, "cx": 166.0, "cy": 156.0, "w": 31, "h": 62, "flip": false, "rot": 0.0}, {"id": "head", "col": 0, "cx": 128.0, "cy": 88.0, "w": 82, "h": 80, "flip": false, "rot": 0.0}, {"id": "weapon", "col": 8, "cx": 118.0, "cy": 158.0, "w": 28, "h": 92, "flip": false, "rot": -40.0}],
	"cavalry": [{"id": "leg_far", "col": 7, "cx": 74.3, "cy": 192.0, "w": 25, "h": 70, "flip": false, "rot": 0.0}, {"id": "arm_far", "col": 6, "cx": 134.7, "cy": 198.0, "w": 26, "h": 70, "flip": false, "rot": 0.0}, {"id": "torso", "col": 4, "cx": 114.0, "cy": 148.0, "w": 116, "h": 68, "flip": false, "rot": 0.0}, {"id": "leg_near", "col": 7, "cx": 86.3, "cy": 198.0, "w": 25, "h": 70, "flip": false, "rot": 0.0}, {"id": "arm_near", "col": 6, "cx": 146.7, "cy": 204.0, "w": 26, "h": 70, "flip": false, "rot": 0.0}, {"id": "head", "col": 1, "cx": 177.0, "cy": 119.0, "w": 82, "h": 78, "flip": false, "rot": 0.0}, {"id": "weapon", "col": 8, "cx": 196.0, "cy": 165.0, "w": 28, "h": 88, "flip": false, "rot": -73.0}],
	"lancer_knight": [{"id": "leg_far", "col": 7, "cx": 74.8, "cy": 204.5, "w": 26, "h": 70, "flip": false, "rot": 0.0}, {"id": "arm_far", "col": 6, "cx": 134.2, "cy": 204.5, "w": 22, "h": 70, "flip": false, "rot": 0.0}, {"id": "torso", "col": 4, "cx": 117.0, "cy": 172.0, "w": 116, "h": 81, "flip": false, "rot": 0.0}, {"id": "leg_near", "col": 7, "cx": 86.8, "cy": 210.5, "w": 26, "h": 70, "flip": false, "rot": 0.0}, {"id": "arm_near", "col": 6, "cx": 146.2, "cy": 210.5, "w": 22, "h": 70, "flip": false, "rot": 0.0}, {"id": "head", "col": 1, "cx": 170.0, "cy": 128.0, "w": 77, "h": 78, "flip": false, "rot": 0.0}, {"id": "weapon", "col": 8, "cx": 191.0, "cy": 178.0, "w": 25, "h": 88, "flip": false, "rot": -73.0}],
	"sun_cavalier": [{"id": "leg_far", "col": 7, "cx": 73.3, "cy": 186.5, "w": 34, "h": 70, "flip": false, "rot": 0.0}, {"id": "arm_far", "col": 6, "cx": 130.7, "cy": 190.5, "w": 39, "h": 70, "flip": false, "rot": 0.0}, {"id": "torso", "col": 4, "cx": 114.0, "cy": 148.0, "w": 116, "h": 53, "flip": false, "rot": 0.0}, {"id": "leg_near", "col": 7, "cx": 85.3, "cy": 192.5, "w": 34, "h": 70, "flip": false, "rot": 0.0}, {"id": "arm_near", "col": 6, "cx": 142.7, "cy": 196.5, "w": 39, "h": 70, "flip": false, "rot": 0.0}, {"id": "head", "col": 1, "cx": 174.0, "cy": 108.0, "w": 85, "h": 78, "flip": false, "rot": 0.0}, {"id": "weapon", "col": 8, "cx": 190.0, "cy": 155.0, "w": 87, "h": 88, "flip": false, "rot": -36.0}],
	"dawn_breaker": [{"id": "leg_far", "col": 7, "cx": 74.8, "cy": 198.0, "w": 26, "h": 70, "flip": false, "rot": 0.0}, {"id": "arm_far", "col": 6, "cx": 134.7, "cy": 199.0, "w": 20, "h": 70, "flip": false, "rot": 0.0}, {"id": "torso", "col": 4, "cx": 114.0, "cy": 148.0, "w": 116, "h": 70, "flip": false, "rot": 0.0}, {"id": "leg_near", "col": 7, "cx": 86.8, "cy": 204.0, "w": 26, "h": 70, "flip": false, "rot": 0.0}, {"id": "arm_near", "col": 6, "cx": 146.7, "cy": 205.0, "w": 20, "h": 70, "flip": false, "rot": 0.0}, {"id": "head", "col": 1, "cx": 168.0, "cy": 105.0, "w": 91, "h": 78, "flip": false, "rot": 0.0}, {"id": "weapon", "col": 8, "cx": 195.0, "cy": 161.0, "w": 31, "h": 88, "flip": false, "rot": -73.0}],
	"clockwork": [{"id": "weapon", "col": 8, "cx": 64.0, "cy": 156.0, "w": 43, "h": 48, "flip": false, "rot": 14.0}, {"id": "leg", "col": 7, "cx": 122.0, "cy": 198.0, "w": 146, "h": 50, "flip": false, "rot": 0.0}, {"id": "torso", "col": 4, "cx": 121.0, "cy": 175.0, "w": 142, "h": 74, "flip": false, "rot": 0.0}, {"id": "head", "col": 1, "cx": 138.0, "cy": 124.0, "w": 116, "h": 43, "flip": false, "rot": 0.0}],
	"iron_chariot": [{"id": "weapon", "col": 8, "cx": 56.0, "cy": 129.0, "w": 76, "h": 48, "flip": false, "rot": 14.0}, {"id": "leg", "col": 7, "cx": 122.0, "cy": 198.0, "w": 146, "h": 63, "flip": false, "rot": 0.0}, {"id": "torso", "col": 4, "cx": 120.0, "cy": 151.5, "w": 142, "h": 60, "flip": false, "rot": 0.0}, {"id": "arm", "col": 6, "cx": 194.0, "cy": 108.0, "w": 84, "h": 34, "flip": false, "rot": 0.0}, {"id": "head", "col": 1, "cx": 118.0, "cy": 110.5, "w": 94, "h": 44, "flip": false, "rot": 0.0}],
	"chrono_knight": [{"id": "weapon", "col": 8, "cx": 56.0, "cy": 135.0, "w": 48, "h": 48, "flip": false, "rot": 14.0}, {"id": "leg", "col": 7, "cx": 122.0, "cy": 198.0, "w": 146, "h": 51, "flip": false, "rot": 0.0}, {"id": "torso", "col": 4, "cx": 120.0, "cy": 157.5, "w": 142, "h": 60, "flip": false, "rot": 0.0}, {"id": "arm", "col": 6, "cx": 194.0, "cy": 111.0, "w": 84, "h": 22, "flip": false, "rot": 0.0}, {"id": "head", "col": 1, "cx": 118.0, "cy": 113.5, "w": 94, "h": 50, "flip": false, "rot": 0.0}],
	"duelist": [{"id": "leg_l", "col": 7, "cx": 111.1, "cy": 203.0, "w": 31, "h": 60, "flip": true, "rot": 0.0}, {"id": "leg_r", "col": 7, "cx": 145.9, "cy": 203.0, "w": 31, "h": 60, "flip": false, "rot": 0.0}, {"id": "torso", "col": 3, "cx": 128.0, "cy": 148.0, "w": 57, "h": 78, "flip": false, "rot": 0.0}, {"id": "arm_l", "col": 6, "cx": 90.0, "cy": 150.0, "w": 41, "h": 62, "flip": true, "rot": 0.0}, {"id": "arm_r", "col": 6, "cx": 166.0, "cy": 150.0, "w": 41, "h": 62, "flip": false, "rot": 0.0}, {"id": "head", "col": 0, "cx": 128.0, "cy": 77.0, "w": 88, "h": 80, "flip": false, "rot": 0.0}, {"id": "weapon", "col": 8, "cx": 56.0, "cy": 154.0, "w": 52, "h": 92, "flip": false, "rot": -130.0}],
	"assassin": [{"id": "leg_l", "col": 7, "cx": 108.9, "cy": 203.0, "w": 30, "h": 60, "flip": true, "rot": 0.0}, {"id": "leg_r", "col": 7, "cx": 148.1, "cy": 203.0, "w": 30, "h": 60, "flip": false, "rot": 0.0}, {"id": "torso", "col": 3, "cx": 128.0, "cy": 148.0, "w": 75, "h": 78, "flip": false, "rot": 0.0}, {"id": "arm_l", "col": 6, "cx": 91.0, "cy": 150.0, "w": 39, "h": 62, "flip": true, "rot": -30.0}, {"id": "arm_r", "col": 6, "cx": 165.0, "cy": 150.0, "w": 39, "h": 62, "flip": false, "rot": 30.0}, {"id": "head", "col": 0, "cx": 128.0, "cy": 88.0, "w": 72, "h": 80, "flip": false, "rot": 0.0}, {"id": "weapon", "col": 8, "cx": 102.0, "cy": 146.0, "w": 68, "h": 74, "flip": false, "rot": -10.0}],
	"phantom_blade": [{"id": "leg_l", "col": 7, "cx": 107.8, "cy": 203.0, "w": 41, "h": 60, "flip": true, "rot": 0.0}, {"id": "leg_r", "col": 7, "cx": 149.2, "cy": 203.0, "w": 41, "h": 60, "flip": false, "rot": 0.0}, {"id": "torso", "col": 3, "cx": 128.0, "cy": 148.0, "w": 60, "h": 78, "flip": false, "rot": 0.0}, {"id": "arm_l", "col": 6, "cx": 90.0, "cy": 149.0, "w": 30, "h": 62, "flip": true, "rot": -15.0}, {"id": "arm_r", "col": 6, "cx": 166.0, "cy": 149.0, "w": 30, "h": 62, "flip": false, "rot": 15.0}, {"id": "head", "col": 0, "cx": 128.0, "cy": 80.0, "w": 82, "h": 80, "flip": false, "rot": 0.0}, {"id": "weapon", "col": 8, "cx": 97.0, "cy": 151.0, "w": 90, "h": 74, "flip": false, "rot": -10.0}],
	"night_reaper": [{"id": "leg_l", "col": 7, "cx": 109.4, "cy": 203.0, "w": 35, "h": 60, "flip": true, "rot": 0.0}, {"id": "leg_r", "col": 7, "cx": 147.6, "cy": 203.0, "w": 35, "h": 60, "flip": false, "rot": 0.0}, {"id": "torso", "col": 3, "cx": 128.0, "cy": 144.0, "w": 70, "h": 78, "flip": false, "rot": 0.0}, {"id": "arm_l", "col": 6, "cx": 90.0, "cy": 147.0, "w": 31, "h": 62, "flip": true, "rot": -15.0}, {"id": "arm_r", "col": 6, "cx": 166.0, "cy": 147.0, "w": 31, "h": 62, "flip": false, "rot": 15.0}, {"id": "head", "col": 0, "cx": 128.0, "cy": 85.0, "w": 81, "h": 80, "flip": false, "rot": 0.0}, {"id": "weapon", "col": 8, "cx": 99.0, "cy": 160.0, "w": 95, "h": 74, "flip": false, "rot": 35.0}],
	"blademaster": [{"id": "leg_l", "col": 7, "cx": 113.5, "cy": 203.0, "w": 29, "h": 60, "flip": true, "rot": 0.0}, {"id": "leg_r", "col": 7, "cx": 143.5, "cy": 203.0, "w": 29, "h": 60, "flip": false, "rot": 0.0}, {"id": "torso", "col": 3, "cx": 128.0, "cy": 148.0, "w": 52, "h": 78, "flip": false, "rot": 0.0}, {"id": "arm_l", "col": 6, "cx": 100.0, "cy": 164.0, "w": 40, "h": 62, "flip": true, "rot": -30.0}, {"id": "arm_r", "col": 6, "cx": 156.0, "cy": 164.0, "w": 40, "h": 62, "flip": false, "rot": 30.0}, {"id": "head", "col": 0, "cx": 128.0, "cy": 103.0, "w": 84, "h": 80, "flip": false, "rot": 0.0}, {"id": "weapon", "col": 8, "cx": 120.0, "cy": 165.0, "w": 37, "h": 92, "flip": false, "rot": -40.0}],
	"shadowless_sage": [{"id": "leg_l", "col": 7, "cx": 108.1, "cy": 203.0, "w": 41, "h": 60, "flip": true, "rot": 0.0}, {"id": "leg_r", "col": 7, "cx": 148.9, "cy": 203.0, "w": 41, "h": 60, "flip": false, "rot": 0.0}, {"id": "torso", "col": 3, "cx": 128.0, "cy": 148.0, "w": 75, "h": 78, "flip": false, "rot": 0.0}, {"id": "arm_l", "col": 6, "cx": 93.0, "cy": 144.0, "w": 29, "h": 62, "flip": true, "rot": -15.0}, {"id": "arm_r", "col": 6, "cx": 163.0, "cy": 144.0, "w": 29, "h": 62, "flip": false, "rot": 15.0}, {"id": "head", "col": 0, "cx": 128.0, "cy": 84.0, "w": 83, "h": 80, "flip": false, "rot": 0.0}, {"id": "weapon", "col": 8, "cx": 120.0, "cy": 142.0, "w": 30, "h": 92, "flip": false, "rot": -40.0}],
	"celestial_blade": [{"id": "weapon", "col": 8, "cx": 128.0, "cy": 124.0, "w": 185, "h": 118, "flip": false, "rot": 0.0}, {"id": "leg_l", "col": 7, "cx": 113.0, "cy": 197.0, "w": 31, "h": 60, "flip": true, "rot": 0.0}, {"id": "leg_r", "col": 7, "cx": 144.0, "cy": 197.0, "w": 31, "h": 60, "flip": false, "rot": 0.0}, {"id": "torso", "col": 3, "cx": 128.0, "cy": 148.0, "w": 103, "h": 78, "flip": false, "rot": 0.0}, {"id": "arm_l", "col": 6, "cx": 92.0, "cy": 147.0, "w": 31, "h": 62, "flip": true, "rot": 0.0}, {"id": "arm_r", "col": 6, "cx": 164.0, "cy": 147.0, "w": 31, "h": 62, "flip": false, "rot": 0.0}, {"id": "head", "col": 0, "cx": 128.0, "cy": 84.0, "w": 83, "h": 80, "flip": false, "rot": 0.0}],
}

static var _card_shader: Shader = null
static var _ground_shader: Shader = null
static var _puppet_tex_cache: Dictionary = {}

static func _get_card_shader() -> Shader:
	if _card_shader == null:
		_card_shader = load("res://scripts/paper_card.gdshader") as Shader
	return _card_shader

static func _get_ground_shader() -> Shader:
	if _ground_shader == null:
		_ground_shader = load("res://scripts/paper_ground.gdshader") as Shader
	return _ground_shader

static func _unwrap_atlas_tex(tex: Texture2D) -> Texture2D:
	if tex is AtlasTexture:
		var at := tex as AtlasTexture
		if at.atlas != null:
			var full := at.atlas.get_image()
			if full != null and not full.is_empty():
				var sub := full.get_region(Rect2i(at.region.position, at.region.size))
				return ImageTexture.create_from_image(sub)
	return tex

static func _load_puppet_tex(path: String) -> Texture2D:
	if _puppet_tex_cache.has(path):
		return _puppet_tex_cache[path] as Texture2D
	if ResourceLoader.exists(path):
		var t := load(path) as Texture2D
		if t != null:
			_puppet_tex_cache[path] = t
			return t
	return null

static func make_card_shader_mat(tex: Texture2D, leak: Color, tint: Color = Color.WHITE) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = _get_card_shader()
	sm.set_shader_parameter("albedo_tex", _unwrap_atlas_tex(tex))
	sm.set_shader_parameter("leak_color", Vector3(leak.r, leak.g, leak.b))
	sm.set_shader_parameter("tint_color", tint)
	return sm

static func make_ground_shader_mat(tex: Texture2D, uv_scale: Vector2, leak: Color, tint: Color = Color.WHITE) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = _get_ground_shader()
	sm.set_shader_parameter("albedo_tex", tex)
	sm.set_shader_parameter("uv_scale", uv_scale)
	sm.set_shader_parameter("leak_color", Vector3(leak.r, leak.g, leak.b))
	sm.set_shader_parameter("tint_color", tint)
	return sm

static func collect_paper_mats(root: Node, out_mats: Array[ShaderMaterial]) -> void:
	if root is MeshInstance3D:
		var mi := root as MeshInstance3D
		if mi.material_override is ShaderMaterial:
			var sm := mi.material_override as ShaderMaterial
			if sm.shader == _get_card_shader() or sm.shader == _get_ground_shader():
				out_mats.append(sm)
	for c in root.get_children():
		collect_paper_mats(c, out_mats)

static func build_thick_cutout(tex: Texture2D, height_m: float, leak: Color, thickness: float = 0.026) -> Node3D:
	var pivot := Node3D.new()
	if tex == null:
		return pivot
	var clean_tex := _unwrap_atlas_tex(tex)
	var aspect := float(maxi(1, clean_tex.get_width())) / float(maxi(1, clean_tex.get_height()))
	var w_m := height_m * aspect
	var qm := QuadMesh.new()
	qm.size = Vector2(w_m, height_m)

	var sync_mats: Array[ShaderMaterial] = []
	var offsets := [0.0, -thickness * 0.5, -thickness]
	var tints := [Color.WHITE, Color("#d4c3ab"), Color("#c3b096")]
	var shadows := [
		GeometryInstance3D.SHADOW_CASTING_SETTING_ON,
		GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
		GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,
	]
	var front_mesh: MeshInstance3D = null
	var front_mat: ShaderMaterial = null
	for i in range(3):
		var mi := MeshInstance3D.new()
		mi.mesh = qm
		var mat := make_card_shader_mat(clean_tex, leak, tints[i])
		mi.material_override = mat
		mi.position = Vector3(0.0, height_m * 0.5, offsets[i])
		mi.cast_shadow = shadows[i]
		pivot.add_child(mi)
		sync_mats.append(mat)
		if i == 0:
			front_mesh = mi
			front_mat = mat

	pivot.set_meta("front_mesh", front_mesh)
	pivot.set_meta("front_mat", front_mat)
	pivot.set_meta("sync_mats", sync_mats)
	pivot.set_meta("height_m", height_m)
	return pivot

# ============================================================================
# XIKHAR/PAPERCRAFT SECTION-12 ARTICULATED 3D PRINTED-CARDSTOCK PUPPETS
# Every part is a thick matte die-cut cardstock sheet with T-card profile depth,
# hip/shoulder pivots, zero clipping, and zero bare untextured 3D primitives.
# ============================================================================
static func _add_printed_card(parent: Node3D, tex_front: Texture2D, tex_back: Texture2D, height_m: float, leak: Color, out_mats: Array[ShaderMaterial], pivot_y_ratio: float = 0.5, thickness: float = 0.022, flip_x: bool = false, cast_sh: bool = true, width_scale: float = 1.0) -> Node3D:
	var holder := Node3D.new()
	if tex_front == null:
		parent.add_child(holder)
		return holder
	var aspect := float(maxi(1, tex_front.get_width())) / float(maxi(1, tex_front.get_height()))
	var w_m := height_m * aspect * width_scale
	var qm := QuadMesh.new()
	qm.size = Vector2(w_m, height_m)
	var cy := height_m * (pivot_y_ratio - 0.5)

	# Front printed face
	var mf := MeshInstance3D.new()
	mf.mesh = qm
	var mat_f := make_card_shader_mat(tex_front, leak, Color.WHITE)
	mf.material_override = mat_f
	mf.position = Vector3(0.0, cy, thickness * 0.5)
	if flip_x:
		mf.scale.x = -1.0
	mf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_sh else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(mf)
	out_mats.append(mat_f)

	# Back printed face (dedicated back art if provided, else slightly shaded front)
	var mb := MeshInstance3D.new()
	mb.mesh = qm
	var b_tex := tex_back if tex_back != null else tex_front
	var mat_b := make_card_shader_mat(b_tex, leak, Color("#efe6d8") if tex_back != null else Color("#d8cab4"))
	mb.material_override = mat_b
	mb.position = Vector3(0.0, cy, -thickness * 0.5)
	mb.rotation.y = PI
	if flip_x:
		mb.scale.x = -1.0
	mb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(mb)
	out_mats.append(mat_b)

	parent.add_child(holder)
	return holder

static func _add_t_part(parent: Node3D, tex_front: Texture2D, tex_side: Texture2D, tex_back: Texture2D, height_m: float, leak: Color, out_mats: Array[ShaderMaterial], thickness: float = 0.024, pivot_y_ratio: float = 1.0, width_scale: float = 1.0) -> void:
	# Frontal card (front + back printed)
	_add_printed_card(parent, tex_front, tex_back, height_m, leak, out_mats, pivot_y_ratio, thickness, false, true, width_scale)
	# Profile card standing cleanly behind the frontal card (Section 12 T-construction: never slices face!)
	if tex_side != null:
		var side_h := height_m * 0.94
		var side_node := _add_printed_card(parent, tex_side, tex_side, side_h, leak, out_mats, pivot_y_ratio, thickness * 0.85, false, false)
		side_node.rotation.y = PI * 0.5
		side_node.position = Vector3(0.0, 0.01 if pivot_y_ratio > 0.7 else 0.0, -thickness * 0.9 - side_h * 0.16)

static func _resolve_hero_puppet_dir(family: String, unit_id: String, star_tier: int, tier3_id: String) -> Dictionary:
	# Priority: 3★ 3D Laser-Cut Wooden Puzzle -> 2★ Detailed Layered Papercraft -> 1★ Simple Beginner Papercraft
	if star_tier >= 3 and tier3_id != "":
		var d3 := "res://assets/puppets/evo3_%s/" % tier3_id
		if ResourceLoader.exists(d3 + "head_front.png"):
			return {"dir": d3, "key": tier3_id, "tier": 3}
	if star_tier >= 2 and unit_id != "":
		var d2 := "res://assets/puppets/evo2_%s/" % unit_id
		if ResourceLoader.exists(d2 + "head_front.png"):
			return {"dir": d2, "key": unit_id, "tier": 2}
	var fam := family if family in ["warrior", "archer", "spearman", "mage", "cavalry", "duelist"] else "warrior"
	return {"dir": "res://assets/puppets/hero_%s/" % fam, "key": fam, "tier": 1}

static func build_hero_card_puppet(family: String, leak: Color, unit_id: String = "", star_tier: int = 1, tier3_id: String = "") -> Node3D:
	var fam := family if family in ["warrior", "archer", "spearman", "mage", "cavalry", "duelist"] else "warrior"
	var resolved := _resolve_hero_puppet_dir(fam, unit_id, star_tier, tier3_id)
	var dir: String = str(resolved.get("dir", "res://assets/puppets/hero_%s/" % fam))
	var key: String = str(resolved.get("key", fam))
	var visual_tier: int = int(resolved.get("tier", 1))

	var hf := _load_puppet_tex(dir + "head_front.png")
	var hs := _load_puppet_tex(dir + "head_side.png")
	var hb := _load_puppet_tex(dir + "head_back.png")
	var tf := _load_puppet_tex(dir + "torso_front.png")
	var ts := _load_puppet_tex(dir + "torso_side.png")
	var tb := _load_puppet_tex(dir + "torso_back.png")
	var arm_t := _load_puppet_tex(dir + "arm.png")
	var leg_t := _load_puppet_tex(dir + "leg.png")
	var wep_t := _load_puppet_tex(dir + "weapon.png")
	var shd_t := _load_puppet_tex(dir + "shield.png")

	var root := Node3D.new()
	root.name = "OrigamiPuppet"
	root.set_meta("family", fam)
	root.set_meta("puppet_key", key)
	root.set_meta("visual_tier", visual_tier)
	var mats: Array[ShaderMaterial] = []

	var body := Node3D.new()
	body.name = "Body"
	var head := Node3D.new()
	head.name = "Head"
	var arm_l := Node3D.new()
	arm_l.name = "ArmL"
	var arm_r := Node3D.new()
	arm_r.name = "ArmR"
	var leg_l := Node3D.new()
	leg_l.name = "LegL"
	var leg_r := Node3D.new()
	leg_r.name = "LegR"
	var back_m := Node3D.new()
	back_m.name = "BackMount"

	root.add_child(leg_l)
	root.add_child(leg_r)
	root.add_child(body)
	body.add_child(head)
	body.add_child(arm_l)
	body.add_child(arm_r)
	body.add_child(back_m)

	var is_tank_rig := key in ["clockwork", "iron_chariot", "chrono_knight"]
	var is_horse_rig := key in ["cavalry", "lancer_knight", "sun_cavalier", "dawn_breaker"]
	var is_jet_rig := key in ["archer", "marksman", "sniper_lord", "star_archer"]

	if HERO_2D_LAYOUTS.has(key):
		# 100% Exact 1-to-1 2D-to-3D Puppet Assembly from user-verified dev_assembled coordinates!
		var layout: Array = HERO_2D_LAYOUTS[key]
		var px_to_m := 0.0056
		var ground_y := 224.0
		var col_tex: Dictionary = {
			0: hf, 1: hs, 2: hb,
			3: tf, 4: ts, 5: tb,
			6: arm_t, 7: leg_t, 8: wep_t, 9: shd_t
		}
		var torso_pos := Vector3(0.0, (ground_y - 148.0) * px_to_m, 0.0)
		for entry in layout:
			if str(entry["id"]) == "torso":
				torso_pos = Vector3((float(entry["cx"]) - 128.0) * px_to_m, (ground_y - float(entry["cy"])) * px_to_m, 0.0)
				break
		body.position = torso_pos

		# First pass: place structural body, head, legs, arms, and back_mount
		var arm_l_world := torso_pos
		var arm_r_world := torso_pos
		var arm_l_rot := 0.0
		var arm_r_rot := 0.0
		var has_arm_l := false
		var has_arm_r := false
		var z_cursor := 0.0
		for entry in layout:
			var lid := str(entry["id"])
			var col_idx := int(entry["col"])
			var tex: Texture2D = col_tex.get(col_idx, null)
			if tex == null:
				continue
			var wx := (float(entry["cx"]) - 128.0) * px_to_m
			var wy := (ground_y - float(entry["cy"])) * px_to_m
			var w_m := float(entry["w"]) * px_to_m
			var h_m := float(entry["h"]) * px_to_m
			var flip_x := bool(entry["flip"])
			var rot_rad := deg_to_rad(float(entry["rot"]))
			var tex_aspect := float(maxi(1, tex.get_width())) / float(maxi(1, tex.get_height()))
			var w_scale := (w_m / maxf(0.001, h_m * tex_aspect))

			if lid == "torso":
				if is_tank_rig or is_horse_rig:
					_add_printed_card(body, tex, tex, h_m, leak, mats, 0.5, 0.030, flip_x, true, w_scale)
					if tf != null:
						var bf := _add_printed_card(body, tf, tb, h_m * 0.95, leak, mats, 0.5, 0.020, false, false)
						bf.rotation.y = PI * 0.5
						bf.position = Vector3(w_m * 0.25, 0.0, 0.0)
				else:
					_add_t_part(body, tf, ts, tb, h_m, leak, mats, 0.024, 0.5, w_scale)
			elif lid == "head":
				head.position = Vector3(wx - torso_pos.x, wy - torso_pos.y, 0.032)
				head.rotation.z = rot_rad
				if is_tank_rig or is_horse_rig:
					_add_printed_card(head, tex, tex, h_m, leak, mats, 0.5, 0.024, flip_x, true, w_scale)
					if hf != null:
						var hfc := _add_printed_card(head, hf, hb, h_m * 0.92, leak, mats, 0.5, 0.018, false, false)
						hfc.rotation.y = PI * 0.5
						hfc.position = Vector3(w_m * 0.18, 0.0, 0.0)
				else:
					_add_t_part(head, hf, hs, hb, h_m, leak, mats, 0.022, 0.5, w_scale)
			elif lid == "leg_l" or lid == "leg_far":
				leg_l.position = Vector3(wx, wy, -0.032)
				leg_l.rotation.z = rot_rad
				_add_printed_card(leg_l, tex, tex, h_m, leak, mats, 0.5, 0.018, flip_x, true, w_scale)
			elif lid == "leg_r" or lid == "leg_near":
				leg_r.position = Vector3(wx, wy, -0.024)
				leg_r.rotation.z = rot_rad
				_add_printed_card(leg_r, tex, tex, h_m, leak, mats, 0.5, 0.018, flip_x, true, w_scale)
			elif lid == "leg":
				var z_leg := -0.040 if is_jet_rig else -0.028
				back_m.position = Vector3(wx - torso_pos.x, wy - torso_pos.y, z_leg)
				back_m.rotation.z = rot_rad
				_add_printed_card(back_m, tex, tex, h_m, leak, mats, 0.5, 0.022, flip_x, true, w_scale)
			elif lid == "arm_l" or lid == "arm_far":
				arm_l_world = Vector3(wx, wy, 0.034)
				arm_l_rot = rot_rad
				has_arm_l = true
				arm_l.position = Vector3(wx - torso_pos.x, wy - torso_pos.y, 0.034 if not is_horse_rig else -0.038)
				arm_l.rotation.z = rot_rad
				_add_printed_card(arm_l, tex, tex, h_m, leak, mats, 0.5, 0.018, flip_x, true, w_scale)
			elif lid == "arm_r" or lid == "arm_near" or lid == "arm":
				arm_r_world = Vector3(wx, wy, 0.034)
				arm_r_rot = rot_rad
				has_arm_r = true
				arm_r.position = Vector3(wx - torso_pos.x, wy - torso_pos.y, 0.034 if not is_horse_rig else 0.038)
				arm_r.rotation.z = rot_rad
				_add_printed_card(arm_r, tex, tex, h_m, leak, mats, 0.5, 0.018, flip_x, true, w_scale)
			elif lid == "weapon" or lid == "shield":
				z_cursor += 0.008
				if key == "celestial_blade" and lid == "weapon":
					back_m.position = Vector3(wx - torso_pos.x, wy - torso_pos.y, -0.065)
					back_m.rotation.z = rot_rad
					_add_printed_card(back_m, tex, tex, h_m, leak, mats, 0.5, 0.020, flip_x, true, w_scale)
				elif is_jet_rig or is_horse_rig or is_tank_rig:
					var w_node := _add_printed_card(body, tex, tex, h_m, leak, mats, 0.5, 0.018, flip_x, true, w_scale)
					w_node.position = Vector3(wx - torso_pos.x, wy - torso_pos.y, -0.045 if (is_tank_rig and lid == "weapon") else (0.048 + z_cursor))
					w_node.rotation.z = rot_rad
				else:
					# Attach weapon/shield to nearest hand (arm_l if x<128 else arm_r) with exact counter-rotation so world pose == 2D board!
					var use_left := (float(entry["cx"]) < 128.0) and has_arm_l
					var parent_arm: Node3D = arm_l if use_left else (arm_r if has_arm_r else body)
					var p_world := arm_l_world if use_left else (arm_r_world if has_arm_r else torso_pos)
					var p_rot := arm_l_rot if use_left else (arm_r_rot if has_arm_r else 0.0)
					var dx_w := wx - p_world.x
					var dy_w := wy - p_world.y
					var c_r := cos(-p_rot)
					var s_r := sin(-p_rot)
					var lx := dx_w * c_r - dy_w * s_r
					var ly := dx_w * s_r + dy_w * c_r
					var item_node := _add_printed_card(parent_arm, tex, tex, h_m, leak, mats, 0.5, 0.020, flip_x, true, w_scale)
					item_node.position = Vector3(lx, ly, 0.022 + z_cursor)
					item_node.rotation.z = rot_rad - p_rot
	else:
		body.position = Vector3(0.0, 0.34, 0.0)
		_add_t_part(body, tf, ts, tb, 0.46, leak, mats, 0.024)
		head.position = Vector3(0.0, 0.40, 0.032)
		_add_t_part(head, hf, hs, hb, 0.44, leak, mats, 0.022)

	var tier_sc := 1.12 if visual_tier == 1 else (1.18 if visual_tier == 2 else 1.24)
	root.scale = Vector3.ONE * tier_sc
	root.set_meta("puppet_mats", mats)
	return root

static func build_enemy_card_puppet(enemy_type: String, is_boss: bool, leak: Color) -> Node3D:
	var root := Node3D.new()
	root.name = "OrigamiPuppet"
	var et := enemy_type
	if et == "" or et == "boss":
		et = "red_stamp" if is_boss else "dust"
	root.set_meta("family", et)
	var mats: Array[ShaderMaterial] = []

	var body := Node3D.new()
	body.name = "Body"
	var head := Node3D.new()
	head.name = "Head"
	var arm_l := Node3D.new()
	arm_l.name = "ArmL"
	var arm_r := Node3D.new()
	arm_r.name = "ArmR"
	var leg_l := Node3D.new()
	leg_l.name = "LegL"
	var leg_r := Node3D.new()
	leg_r.name = "LegR"
	var back_m := Node3D.new()
	back_m.name = "BackMount"

	root.add_child(leg_l)
	root.add_child(leg_r)
	root.add_child(body)
	body.add_child(head)
	body.add_child(arm_l)
	body.add_child(arm_r)
	body.add_child(back_m)

	if et == "shred_roller":
		# Full 9-part Giant Paper-Shredder Boss Mech!
		var dir := "res://assets/puppets/boss_shred_roller/"
		var hf := _load_puppet_tex(dir + "head_front.png")
		var hs := _load_puppet_tex(dir + "head_side.png")
		var hb := _load_puppet_tex(dir + "head_back.png")
		var tf := _load_puppet_tex(dir + "torso_front.png")
		var ts := _load_puppet_tex(dir + "torso_side.png")
		var tb := _load_puppet_tex(dir + "torso_back.png")
		var arm_t := _load_puppet_tex(dir + "arm.png")
		var leg_t := _load_puppet_tex(dir + "leg.png")
		var shd_t := _load_puppet_tex(dir + "weapon.png")

		leg_l.position = Vector3(-0.18, 0.40, -0.036)
		_add_printed_card(leg_l, leg_t, leg_t, 0.42, leak, mats, 0.10, 0.024, true, true)
		leg_r.position = Vector3(0.18, 0.40, -0.036)
		_add_printed_card(leg_r, leg_t, leg_t, 0.42, leak, mats, 0.10, 0.024, false, true)
		body.position = Vector3(0.0, 0.36, 0.0)
		_add_t_part(body, tf, ts, tb, 0.56, leak, mats, 0.030)
		head.position = Vector3(0.0, 0.52, 0.042)
		_add_t_part(head, hf, hs, hb, 0.48, leak, mats, 0.026)
		arm_l.position = Vector3(-0.34, 0.44, 0.040)
		_add_printed_card(arm_l, arm_t, arm_t, 0.48, leak, mats, 0.14, 0.022, true, true)
		if shd_t != null:
			var shd := _add_printed_card(arm_l, shd_t, shd_t, 0.52, leak, mats, 0.5, 0.024, false, true)
			shd.position = Vector3(-0.12, -0.20, 0.036)
		arm_r.position = Vector3(0.34, 0.44, 0.044)
		_add_printed_card(arm_r, arm_t, arm_t, 0.50, leak, mats, 0.14, 0.022, false, true)
	else:
		# 3-part Articulated Stationery Enemies: dust, mold, screw, vac, collector, red_stamp
		var safe_et := et if et in ["dust", "mold", "screw", "vac", "collector", "red_stamp"] else "dust"
		var dir := "res://assets/puppets/enemy_%s/" % safe_et
		var f_tex := _load_puppet_tex(dir + "front.png")
		var s_tex := _load_puppet_tex(dir + "side.png")
		var l_tex := _load_puppet_tex(dir + "limb.png")

		var body_h := 0.92 if safe_et == "red_stamp" else (0.78 if safe_et in ["vac", "collector"] else 0.72)
		body.position = Vector3(0.0, 0.02, 0.0)
		_add_t_part(body, f_tex, s_tex, f_tex, body_h, leak, mats, 0.026)

		var sx := 0.34 if safe_et in ["vac", "red_stamp"] else 0.27
		var sy := body_h * 0.56
		if safe_et == "collector":
			# Bulldog clip has wire-handle wings on BackMount!
			back_m.position = Vector3(0.0, body_h * 0.78, -0.09)
			_add_printed_card(back_m, l_tex, l_tex, 0.54, leak, mats, 0.5, 0.018, false, true)
		else:
			var limb_h := 0.48 if safe_et in ["vac", "red_stamp"] else 0.40
			arm_l.position = Vector3(-sx, sy, 0.034)
			_add_printed_card(arm_l, l_tex, l_tex, limb_h, leak, mats, 0.18, 0.018, true, true)
			arm_r.position = Vector3(sx, sy, 0.038)
			_add_printed_card(arm_r, l_tex, l_tex, limb_h, leak, mats, 0.18, 0.018, false, true)

	root.scale = Vector3.ONE * 1.14
	root.set_meta("puppet_mats", mats)
	return root

static func build_paper_flame(scale_val: float = 1.0) -> Node3D:
	var root := Node3D.new()
	var specs := [
		[Color("#e8532a"), Vector3(0.28, 0.46, 0.02), 0.0],
		[Color("#ff9f2e"), Vector3(0.20, 0.36, 0.02), 0.7],
		[Color("#fff1b8"), Vector3(0.12, 0.24, 0.02), 1.4],
	]
	for i in range(specs.size()):
		var sp: Array = specs[i]
		var pm := PrismMesh.new()
		pm.size = sp[1]
		var mi := MeshInstance3D.new()
		mi.mesh = pm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = sp[0]
		mat.emission_enabled = true
		mat.emission = sp[0]
		mat.emission_energy_multiplier = 1.0 + float(i) * 0.2
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mi.material_override = mat
		mi.position = Vector3(0.0, (sp[1] as Vector3).y * 0.45, float(i) * 0.014)
		mi.rotation.y = float(sp[2])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
	root.scale = Vector3.ONE * scale_val
	return root

static func build_origami_bird(color_hex: String, leak: Color) -> Node3D:
	var root := Node3D.new()
	var tex := PixelHeroArt.get_washi_paper_texture(Color(color_hex))
	var mat := make_ground_shader_mat(tex, Vector2(1.0, 1.0), leak)

	var body := MeshInstance3D.new()
	var bm := PrismMesh.new()
	bm.size = Vector3(0.14, 0.08, 0.34)
	body.mesh = bm
	body.material_override = mat
	body.rotation.x = PI * 0.5
	root.add_child(body)

	for side in [-1.0, 1.0]:
		var wing_pivot := Node3D.new()
		wing_pivot.name = "WingL" if side < 0.0 else "WingR"
		wing_pivot.position = Vector3(side * 0.04, 0.01, 0.0)
		var wing := MeshInstance3D.new()
		var wm := BoxMesh.new()
		wm.size = Vector3(0.24, 0.012, 0.16)
		wing.mesh = wm
		wing.material_override = mat
		wing.position = Vector3(side * 0.12, 0.0, 0.02)
		wing_pivot.add_child(wing)
		root.add_child(wing_pivot)

	return root
