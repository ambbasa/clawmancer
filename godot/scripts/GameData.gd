class_name GameData
extends RefCounted

const UNITS: Array[Dictionary] = [
	{
		"id": "knight", "name": "기사", "tags": ["강철", "수호"], "rarity": "common",
		"hp": 540, "dps": 11, "range": 1.35, "cd": 6.0, "skill": "taunt", "mass": 0.95,
		"pal": {"armor": "#b8c4d4", "trim": "#e63946", "skin": "#f6d0b1", "hair": "#4a3022", "cape": "#c92a2a"}
	},
	{
		"id": "paladin", "name": "성기사", "tags": ["강철", "성광"], "rarity": "common",
		"hp": 500, "dps": 12, "range": 1.35, "cd": 5.0, "skill": "shield", "mass": 1.00,
		"pal": {"armor": "#f4c95d", "trim": "#fff3b0", "skin": "#f6d0b1", "hair": "#d4a373", "cape": "#2b6cb0"}
	},
	{
		"id": "lancer", "name": "창병", "tags": ["강철", "민첩"], "rarity": "common",
		"hp": 440, "dps": 14, "range": 1.75, "cd": 4.5, "skill": "reflect", "mass": 0.98,
		"pal": {"armor": "#5a8bbd", "trim": "#e0fbfc", "skin": "#f6d0b1", "hair": "#2b2d42", "cape": "#1d4e89"}
	},
	{
		"id": "archer", "name": "궁수", "tags": ["민첩"], "rarity": "common",
		"hp": 290, "dps": 18, "range": 4.6, "cd": 2.2, "skill": "triple", "mass": 0.88,
		"pal": {"armor": "#388e3c", "trim": "#a5d6a7", "skin": "#f6d0b1", "hair": "#e9c46a", "cape": "#2d6a4f"}
	},
	{
		"id": "musketeer", "name": "총사", "tags": ["강철", "민첩"], "rarity": "rare",
		"hp": 330, "dps": 17, "range": 4.2, "cd": 2.4, "skill": "pierce", "mass": 1.15,
		"pal": {"armor": "#3b4f78", "trim": "#ffd166", "skin": "#f6d0b1", "hair": "#3d2618", "cape": "#d62828"}
	},
	{
		"id": "pyro", "name": "화염마법사", "tags": ["마법", "성광"], "rarity": "rare",
		"hp": 300, "dps": 22, "range": 3.8, "cd": 3.0, "skill": "aoe", "mass": 1.18,
		"pal": {"armor": "#6c3baa", "trim": "#ff9f1c", "skin": "#f6d0b1", "hair": "#ff595e", "cape": "#4a1c7a"}
	},
	{
		"id": "bard", "name": "음유시인", "tags": ["성광", "마법"], "rarity": "epic",
		"hp": 270, "dps": 10, "range": 3.5, "cd": 4.0, "skill": "buff", "mass": 1.32,
		"pal": {"armor": "#e86a92", "trim": "#ffe66d", "skin": "#f6d0b1", "hair": "#f4a261", "cape": "#b5179e"}
	},
	{
		"id": "rogue", "name": "암살자", "tags": ["민첩", "마법"], "rarity": "epic",
		"hp": 320, "dps": 21, "range": 1.5, "cd": 3.6, "skill": "knockback", "mass": 1.30,
		"pal": {"armor": "#2f2c3d", "trim": "#4ecdc4", "skin": "#f6d0b1", "hair": "#1d1b26", "cape": "#1c7c7d"}
	},
]

const SYNERGIES: Array[Dictionary] = [
	{"tag": "수호", "desc": "2:HP+14% 3:HP+26% 4:HP+40%"},
	{"tag": "민첩", "desc": "2:공속+12% 3:공속+24% 4:공속+36%"},
	{"tag": "강철", "desc": "2:방어+12% 3:방어+24% 4:방어+36%"},
	{"tag": "마법", "desc": "2:범위+16% 3:범위+32% 4:폭발"},
	{"tag": "성광", "desc": "2:쿨감12% 3:쿨감22% 4:시작가속"},
]

const JUNK_TYPES: Dictionary = {
	"rock": {"id": "rock", "name": "돌 블록", "mass": 2.1, "friction": 0.65, "stat_text": "HP +55"},
	"can": {"id": "can", "name": "빈 캔", "mass": 0.75, "friction": 0.30, "stat_text": "방어 +4"},
	"rubberduck": {"id": "rubberduck", "name": "고무오리", "mass": 0.85, "friction": 0.85, "stat_text": "공속 +6%"},
}

const CLAW_LEVELS: Array[Dictionary] = [
	{"lv": 1, "torque": 3.1, "kg": 1.40, "cost": 0},
	{"lv": 2, "torque": 3.7, "kg": 1.65, "cost": 35},
	{"lv": 3, "torque": 4.7, "kg": 2.00, "cost": 45},
	{"lv": 4, "torque": 5.9, "kg": 2.40, "cost": 55},
	{"lv": 5, "torque": 7.2, "kg": 2.85, "cost": 65},
]

const CLAW_MODS: Array[Dictionary] = [
	{"id": "vr2_hold", "name": "홀드 전압 유지기 (VR2)", "cost": 45, "desc": "상승 중 유지 토크 0.62 → 0.88", "trade": "대가: 전력 과부하 없음 (순수 튜닝)"},
	{"id": "rubber", "name": "고마찰 실리콘 골무", "cost": 40, "desc": "발 끝 마찰력 1.35 → 2.15", "trade": "대가: 꽝 소품도 잘 붙음"},
	{"id": "l_hook", "name": "L자 갈고리 팁", "cost": 45, "desc": "모서리·종이 태그 고리 걸기 특화 갈고리", "trade": "대가: 구형 캡슐 미끄러짐 주의"},
	{"id": "stopper", "name": "천장 완충 스토퍼", "cost": 40, "desc": "상승 완료 '쿵' 충격 80% 감쇄", "trade": "대가: 상승 완료 감속 미세 증가"},
	{"id": "damper", "name": "스윙 댐퍼", "cost": 40, "desc": "와이어 흔들림 댐핑 강화 (정밀 조준)", "trade": "대가: 회오리 스윙 폭 감소"},
	{"id": "swivel", "name": "롱 와이어·회전 스위블", "cost": 40, "desc": "스윙 가속 및 회전 자유도 강화", "trade": "대가: 정지 시 잔여 흔들림 증가"},
	{"id": "drop_brake", "name": "하강 브레이크", "cost": 35, "desc": "하강 중 Space 재입력으로 중도 정지·닫힘", "trade": "대가: 타이밍 숙련 필요"},
	{"id": "fine_gear", "name": "정밀 감속 기어", "cost": 30, "desc": "Shift 입력 시 미세 저속 이동 해금", "trade": "대가: 없음"},
	{"id": "laser", "name": "레이저 조준선", "cost": 45, "desc": "집게 하강 지점 빨간 레이저 점 표시", "trade": "대가: 없음"},
]

const RELICS: Array[Dictionary] = [
	{"id": "rail", "name": "늘어난 레일", "cost": 45, "desc": "뽑기 조준 시간 +3초"},
	{"id": "sawdust", "name": "영양 톱밥", "cost": 40, "desc": "꽝 흡수 시 추가 보너스"},
	{"id": "piggy", "name": "저금통", "cost": 50, "desc": "매 웨이브 시작 시 코인 +15"},
	{"id": "shelf", "name": "진열대 확장", "cost": 40, "desc": "최대 배치 슬롯 8 → 10"},
	{"id": "warranty", "name": "보증서", "cost": 55, "desc": "가게 치명타 1회 무효 + 부활"},
]

const WAVES: Array[Dictionary] = [
	{"wave": 1, "count": 6, "hp": 48, "time": 28.0, "types": ["dust"], "boss": false},
	{"wave": 2, "count": 8, "hp": 66, "time": 31.0, "types": ["dust", "mold"], "boss": false},
	{"wave": 3, "count": 10, "hp": 88, "time": 34.0, "types": ["dust", "mold", "screw"], "boss": false},
	{"wave": 4, "count": 12, "hp": 118, "time": 37.0, "types": ["dust", "mold", "screw", "vac"], "boss": false},
	{"wave": 5, "count": 8, "hp": 145, "time": 55.0, "types": ["dust", "screw", "collector"], "boss": true},
]

const ENEMY_DEFS: Dictionary = {
	"dust": {"name": "먼지졸병", "hp_mult": 1.0, "spd": 0.78, "dmg": 10, "range": 0.65, "color": "#8d82a3", "skill": "none"},
	"mold": {"name": "곰팡이방패", "hp_mult": 2.3, "spd": 0.45, "dmg": 14, "range": 0.65, "color": "#5c8a58", "skill": "tank"},
	"screw": {"name": "태엽궁수", "hp_mult": 1.1, "spd": 0.60, "dmg": 12, "range": 2.6, "color": "#c46d4e", "skill": "ranged"},
	"vac": {"name": "청소기사", "hp_mult": 2.5, "spd": 0.55, "dmg": 18, "range": 0.80, "color": "#e0566b", "skill": "knockback"},
	"collector": {"name": "수거반원", "hp_mult": 1.6, "spd": 0.72, "dmg": 15, "range": 0.75, "color": "#475569", "skill": "grab"},
}

static func get_unit(unit_id: String) -> Dictionary:
	for u in UNITS:
		if u["id"] == unit_id:
			return u
	return UNITS[0]
