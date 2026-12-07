class_name GameData
extends RefCounted

# 6 Base Families (Slotbound-inspired) with Branching 2-star & 3-star Class Evolution Trees
const UNITS: Array[Dictionary] = [
	{
		"id": "warrior", "name": "전사", "family": "warrior", "rarity": "common",
		"tags": ["철벽", "성광"], "hp": 540, "dps": 12, "range": 1.40, "cd": 5.5, "skill": "taunt", "mass": 0.95,
		"art_base": "knight",
		"pal": {"armor": "#b8c4d4", "trim": "#e63946", "skin": "#f6d0b1", "hair": "#4a3022", "cape": "#c92a2a"},
		"branches_2": ["paladin", "berserker"]
	},
	{
		"id": "archer", "name": "궁수", "family": "archer", "rarity": "common",
		"tags": ["질풍"], "hp": 290, "dps": 18, "range": 4.60, "cd": 2.4, "skill": "triple", "mass": 0.88,
		"art_base": "archer",
		"pal": {"armor": "#388e3c", "trim": "#a5d6a7", "skin": "#f6d0b1", "hair": "#e9c46a", "cape": "#2d6a4f"},
		"branches_2": ["marksman", "trapper"]
	},
	{
		"id": "spearman", "name": "창병", "family": "spearman", "rarity": "common",
		"tags": ["철벽", "질풍"], "hp": 450, "dps": 14, "range": 1.80, "cd": 4.5, "skill": "reflect", "mass": 0.98,
		"art_base": "lancer",
		"pal": {"armor": "#5a8bbd", "trim": "#e0fbfc", "skin": "#f6d0b1", "hair": "#2b2d42", "cape": "#1d4e89"},
		"branches_2": ["dragoon", "sentinel"]
	},
	{
		"id": "mage", "name": "마법사", "family": "mage", "rarity": "rare",
		"tags": ["화염", "비전"], "hp": 300, "dps": 21, "range": 3.85, "cd": 3.0, "skill": "aoe", "mass": 1.12,
		"art_base": "pyro",
		"pal": {"armor": "#6c3baa", "trim": "#ff9f1c", "skin": "#f6d0b1", "hair": "#ff595e", "cape": "#4a1c7a"},
		"branches_2": ["pyromancer", "necromancer"]
	},
	{
		"id": "cavalry", "name": "기병", "family": "cavalry", "rarity": "rare",
		"tags": ["성광", "기계"], "hp": 490, "dps": 15, "range": 1.65, "cd": 4.8, "skill": "shield", "mass": 1.18,
		"art_base": "paladin",
		"pal": {"armor": "#f4c95d", "trim": "#fff3b0", "skin": "#f6d0b1", "hair": "#d4a373", "cape": "#2b6cb0"},
		"branches_2": ["lancer_knight", "clockwork"]
	},
	{
		"id": "duelist", "name": "결투가", "family": "duelist", "rarity": "epic",
		"tags": ["암흑", "질풍"], "hp": 330, "dps": 22, "range": 1.50, "cd": 3.4, "skill": "knockback", "mass": 1.24,
		"art_base": "rogue",
		"pal": {"armor": "#2f2c3d", "trim": "#4ecdc4", "skin": "#f6d0b1", "hair": "#1d1b26", "cape": "#1c7c7d"},
		"branches_2": ["assassin", "blademaster"]
	},
]

# Branching 2-star (Tier 2) & 3-star (Tier 3) Class Evolutions
const CLASS_EVOLUTIONS: Dictionary = {
	# Warrior branches
	"paladin": {
		"id": "paladin", "name": "성기사", "family": "warrior", "tier": 2,
		"tags": ["성광", "철벽"], "skill": "shield", "desc": "강력한 성광 방어막 + 전열 수호",
		"hp_mult": 2.4, "dps_mult": 2.0, "art_base": "paladin",
		"pal": {"armor": "#f4c95d", "trim": "#fff3b0", "skin": "#f6d0b1", "hair": "#d4a373", "cape": "#2b6cb0"},
		"branches_3": ["seraph_guard", "veil_judge"]
	},
	"berserker": {
		"id": "berserker", "name": "광전사", "family": "warrior", "tier": 2,
		"tags": ["화염", "암흑"], "skill": "knockback", "desc": "흡혈 광폭화 + 강력한 일격",
		"hp_mult": 2.1, "dps_mult": 2.6, "art_base": "knight",
		"pal": {"armor": "#6b1d2f", "trim": "#ff595e", "skin": "#f6d0b1", "hair": "#2b1218", "cape": "#a4161a"},
		"branches_3": ["blood_warlord", "doom_reaver"]
	},
	# Archer branches
	"marksman": {
		"id": "marksman", "name": "명사수", "family": "archer", "tier": 2,
		"tags": ["질풍", "기계"], "skill": "pierce", "desc": "장거리 관통 저격 + 치명타 특화",
		"hp_mult": 2.0, "dps_mult": 2.5, "art_base": "musketeer",
		"pal": {"armor": "#3b4f78", "trim": "#ffd166", "skin": "#f6d0b1", "hair": "#3d2618", "cape": "#d62828"},
		"branches_3": ["sniper_lord", "star_archer"]
	},
	"trapper": {
		"id": "trapper", "name": "사냥꾼", "family": "archer", "tier": 2,
		"tags": ["질풍", "빙결"], "skill": "triple", "desc": "부채꼴 3연사 + 빙결 둔화",
		"hp_mult": 2.2, "dps_mult": 2.3, "art_base": "archer",
		"pal": {"armor": "#2c6e73", "trim": "#90e0ef", "skin": "#f6d0b1", "hair": "#e9c46a", "cape": "#1d4e56"},
		"branches_3": ["frost_ranger", "tempest_hunter"]
	},
	# Spearman branches
	"dragoon": {
		"id": "dragoon", "name": "용기사", "family": "spearman", "tier": 2,
		"tags": ["화염", "질풍"], "skill": "reflect", "desc": "화염 관통 찌르기 + 광역 반격",
		"hp_mult": 2.2, "dps_mult": 2.45, "art_base": "lancer",
		"pal": {"armor": "#9b2226", "trim": "#ffd166", "skin": "#f6d0b1", "hair": "#2b2d42", "cape": "#ae2012"},
		"branches_3": ["sky_dragoon", "inferno_lancer"]
	},
	"sentinel": {
		"id": "sentinel", "name": "파수꾼", "family": "spearman", "tier": 2,
		"tags": ["철벽", "빙결"], "skill": "taunt", "desc": "전열 고정 도발 + 빙결 방벽",
		"hp_mult": 2.55, "dps_mult": 1.95, "art_base": "lancer",
		"pal": {"armor": "#4a6fa5", "trim": "#caf0f8", "skin": "#f6d0b1", "hair": "#1b263b", "cape": "#274c77"},
		"branches_3": ["glacier_warden", "iron_bastion"]
	},
	# Mage branches
	"pyromancer": {
		"id": "pyromancer", "name": "화염술사", "family": "mage", "tier": 2,
		"tags": ["화염", "비전"], "skill": "aoe", "desc": "거대 화염구 폭발 광역 딜링",
		"hp_mult": 2.0, "dps_mult": 2.55, "art_base": "pyro",
		"pal": {"armor": "#7f1d1d", "trim": "#ff9f1c", "skin": "#f6d0b1", "hair": "#ff595e", "cape": "#991b1b"},
		"branches_3": ["solar_archmage", "meteor_sage"]
	},
	"necromancer": {
		"id": "necromancer", "name": "강령술사", "family": "mage", "tier": 2,
		"tags": ["암흑", "비전"], "skill": "buff", "desc": "암흑 가속 오라 + 영혼 흡수",
		"hp_mult": 2.15, "dps_mult": 2.35, "art_base": "bard",
		"pal": {"armor": "#2e1a47", "trim": "#9d4edd", "skin": "#e8dff5", "hair": "#5a189a", "cape": "#10002b"},
		"branches_3": ["necro_lord", "lich_king"]
	},
	# Cavalry branches
	"lancer_knight": {
		"id": "lancer_knight", "name": "돌격기사", "family": "cavalry", "tier": 2,
		"tags": ["성광", "화염"], "skill": "shield", "desc": "성광 돌진 방어막 + 반사",
		"hp_mult": 2.45, "dps_mult": 2.2, "art_base": "paladin",
		"pal": {"armor": "#e9c46a", "trim": "#ff6b6b", "skin": "#f6d0b1", "hair": "#d4a373", "cape": "#e76f51"},
		"branches_3": ["sun_cavalier", "dawn_breaker"]
	},
	"clockwork": {
		"id": "clockwork", "name": "기계기수", "family": "cavalry", "tier": 2,
		"tags": ["기계", "철벽"], "skill": "buff", "desc": "태엽 과충전 아군 전체 가속",
		"hp_mult": 2.35, "dps_mult": 2.25, "art_base": "bard",
		"pal": {"armor": "#5c677d", "trim": "#ffd166", "skin": "#f6d0b1", "hair": "#33415c", "cape": "#33415c"},
		"branches_3": ["iron_chariot", "chrono_knight"]
	},
	# Duelist branches
	"assassin": {
		"id": "assassin", "name": "암살자", "family": "duelist", "tier": 2,
		"tags": ["암흑", "기계"], "skill": "knockback", "desc": "치명타 급소 타격 + 강한 넉백",
		"hp_mult": 2.0, "dps_mult": 2.65, "art_base": "rogue",
		"pal": {"armor": "#1e1b2e", "trim": "#4ecdc4", "skin": "#f6d0b1", "hair": "#0f0d1a", "cape": "#115e59"},
		"branches_3": ["phantom_blade", "night_reaper"]
	},
	"blademaster": {
		"id": "blademaster", "name": "검성", "family": "duelist", "tier": 2,
		"tags": ["질풍", "성광"], "skill": "reflect", "desc": "초고속 연격 + 칼날 폭풍",
		"hp_mult": 2.2, "dps_mult": 2.55, "art_base": "knight",
		"pal": {"armor": "#e2e8f0", "trim": "#38bdf8", "skin": "#f6d0b1", "hair": "#0f172a", "cape": "#0284c7"},
		"branches_3": ["shadowless_sage", "celestial_blade"]
	},
}

# 8 Faction Synergies (Slotbound-style: unique class count, no duplicate counting!)
const SYNERGIES: Array[Dictionary] = [
	{"tag": "성광", "desc": "2:쿨감14% 3:쿨감25% 4:개전가속+실드"},
	{"tag": "철벽", "desc": "2:HP+16% 3:HP+30% 4:HP+46%"},
	{"tag": "화염", "desc": "2:피해+14% 3:피해+28% 4:폭발+45%"},
	{"tag": "빙결", "desc": "2:적둔화15% 3:적둔화28% 4:빙결강화"},
	{"tag": "질풍", "desc": "2:공속+14% 3:공속+26% 4:공속+40%"},
	{"tag": "암흑", "desc": "2:치명+10% 3:치명+20% 4:흡혈+12%"},
	{"tag": "비전", "desc": "2:스킬+18% 3:스킬+36% 4:연쇄폭발"},
	{"tag": "기계", "desc": "2:방어+14% 3:방어+26% 4:방어+40%"},
]

# Random Stats rolled on unit unboxing (Slotbound core variety)
const RANDOM_STATS: Array[Dictionary] = [
	{"id": "atk_pct", "label": "공격력 +%d%%", "min": 12, "max": 28, "rarity": "common"},
	{"id": "aspd_pct", "label": "공격속도 +%d%%", "min": 10, "max": 24, "rarity": "common"},
	{"id": "hp_pct", "label": "최대 HP +%d%%", "min": 15, "max": 32, "rarity": "common"},
	{"id": "armor_flat", "label": "방어력 +%d", "min": 4, "max": 12, "rarity": "common"},
	{"id": "crit_pct", "label": "치명타 확률 +%d%%", "min": 8, "max": 20, "rarity": "rare"},
	{"id": "crit_dmg", "label": "치명타 피해 +%d%%", "min": 30, "max": 65, "rarity": "rare"},
	{"id": "lifesteal", "label": "흡혈 +%d%%", "min": 6, "max": 14, "rarity": "rare"},
	{"id": "cdr_pct", "label": "스킬 쿨감 +%d%%", "min": 10, "max": 24, "rarity": "rare"},
	{"id": "start_shield", "label": "개전 실드 +%d", "min": 80, "max": 180, "rarity": "rare"},
	{"id": "xp_gain", "label": "흡수 XP 효율 +%d%%", "min": 20, "max": 40, "rarity": "epic"},
]

# Inheritable Unit Imprints (각인 — transferred/upgraded on Absorption!)
const IMPRINTS: Array[Dictionary] = [
	{"id": "vampire", "name": "흡혈의 송곳니", "desc": "피해량의 10% 체력 회복", "color": "#ff595e"},
	{"id": "chain_bolt", "name": "연쇄 번개", "desc": "치명타 시 주변 적에게 40% 추가 번개 피해", "color": "#4cc9f0"},
	{"id": "executioner", "name": "처형자", "desc": "체력 35% 이하 적에게 피해 +35%", "color": "#f59e0b"},
	{"id": "aegis_start", "name": "수호의 서약", "desc": "전투 시작 시 최대 HP의 22% 방어막 획득", "color": "#38bdf8"},
	{"id": "soul_harvest", "name": "영혼 수확", "desc": "적 처치 시 이번 웨이브 공격력 +3 누적", "color": "#a78bfa"},
	{"id": "thorns", "name": "가시 갑옷", "desc": "피격 시 공격자에게 25% 피해 반사", "color": "#51cf66"},
	{"id": "swift_cast", "name": "속공 각인", "desc": "스킬 쿨다운 -18% 단축", "color": "#ffe66d"},
	{"id": "heavy_blow", "name": "파쇄 타격", "desc": "공격 시 20% 확률로 적 0.5m 넉백", "color": "#ff9f43"},
	{"id": "gold_touch", "name": "황금 손길", "desc": "적 처치 시 35% 확률로 코인 +2 추가", "color": "#ffd93d"},
	{"id": "prism_aura", "name": "프리즘 공명", "desc": "모든 스탯 +15% (전설 각인)", "color": "#e879f9"},
]

const JUNK_TYPES: Dictionary = {
	"rock": {"id": "rock", "name": "돌 블록", "mass": 2.1, "friction": 0.65, "stat_text": "HP +55 · XP +6"},
	"can": {"id": "can", "name": "빈 캔", "mass": 0.75, "friction": 0.30, "stat_text": "방어 +4 · XP +6"},
	"rubberduck": {"id": "rubberduck", "name": "고무오리", "mass": 0.85, "friction": 0.85, "stat_text": "공속 +6% · XP +6"},
}

const CLAW_LEVELS: Array[Dictionary] = [
	{"lv": 1, "torque": 3.1, "kg": 1.40, "cost": 0},
	{"lv": 2, "torque": 3.7, "kg": 1.65, "cost": 35},
	{"lv": 3, "torque": 4.7, "kg": 2.00, "cost": 45},
	{"lv": 4, "torque": 5.9, "kg": 2.40, "cost": 55},
	{"lv": 5, "torque": 7.2, "kg": 2.85, "cost": 65},
]

const CLAW_MODS: Array[Dictionary] = [
	{"id": "vr2_hold", "name": "홀드 전압 유지기 (VR2)", "cost": 45, "desc": "상승 중 유지 토크 0.62 → 0.88", "trade": "대가: 전력 과부하 없음"},
	{"id": "rubber", "name": "고마찰 실리콘 골무", "cost": 40, "desc": "발 끝 마찰력 1.35 → 2.15", "trade": "대가: 꽝 소품도 잘 붙음"},
	{"id": "l_hook", "name": "L자 갈고리 팁", "cost": 45, "desc": "모서리·종이 태그 고리 걸기 특화", "trade": "대가: 구형 캡슐 미끄러짐 주의"},
	{"id": "stopper", "name": "천장 완충 스토퍼", "cost": 40, "desc": "상승 완료 '쿵' 충격 80% 감쇄", "trade": "대가: 감속 미세 증가"},
	{"id": "damper", "name": "스윙 댐퍼", "cost": 40, "desc": "와이어 흔들림 댐핑 강화 (정밀 조준)", "trade": "대가: 스윙 폭 감소"},
	{"id": "swivel", "name": "롱 와이어·회전 스위블", "cost": 40, "desc": "스윙 가속 및 회전 자유도 강화", "trade": "대가: 잔여 흔들림 증가"},
	{"id": "drop_brake", "name": "하강 브레이크", "cost": 35, "desc": "하강 중 클릭/Space 재입력으로 중도 정지", "trade": "대가: 타이밍 숙련 필요"},
	{"id": "fine_gear", "name": "정밀 감속 기어", "cost": 30, "desc": "Shift 입력 시 미세 저속 이동 해금", "trade": "대가: 없음"},
	{"id": "laser", "name": "레드 레이저 조준선", "cost": 45, "desc": "정밀 레드 레이저 + 중심 포획 보정", "trade": "대가: 없음"},
]

const RELICS: Array[Dictionary] = [
	{"id": "rail", "name": "늘어난 레일", "cost": 45, "desc": "뽑기 조준 시간 +4초"},
	{"id": "sawdust", "name": "영양 톱밥", "cost": 40, "desc": "꽝 흡수 시 추가 보너스"},
	{"id": "piggy", "name": "저금통", "cost": 50, "desc": "매 웨이브 시작 시 코인 +15"},
	{"id": "shelf", "name": "진열대 확장", "cost": 40, "desc": "최대 배치 슬롯 8 → 10"},
	{"id": "warranty", "name": "보증서", "cost": 55, "desc": "가게 치명타 1회 무효 + 부활"},
]

const WAVES: Array[Dictionary] = [
	{"wave": 1, "count": 6, "hp": 48, "time": 28.0, "types": ["dust"], "boss": false, "judgement": false},
	{"wave": 2, "count": 8, "hp": 66, "time": 31.0, "types": ["dust", "mold"], "boss": false, "judgement": false},
	{"wave": 3, "count": 10, "hp": 88, "time": 34.0, "types": ["dust", "mold", "screw"], "boss": false, "judgement": false},
	{"wave": 4, "count": 12, "hp": 118, "time": 37.0, "types": ["dust", "mold", "screw", "vac"], "boss": false, "judgement": true},
	{"wave": 5, "count": 8, "hp": 145, "time": 55.0, "types": ["dust", "screw", "collector"], "boss": true, "judgement": false},
]

const ENEMY_DEFS: Dictionary = {
	"dust": {"name": "먼지졸병", "hp_mult": 1.0, "spd": 0.78, "dmg": 10, "range": 0.65, "color": "#8d82a3", "skill": "none"},
	"mold": {"name": "곰팡이방패", "hp_mult": 2.3, "spd": 0.45, "dmg": 14, "range": 0.65, "color": "#5c8a58", "skill": "tank"},
	"screw": {"name": "태엽궁수", "hp_mult": 1.1, "spd": 0.60, "dmg": 12, "range": 2.6, "color": "#c46d4e", "skill": "ranged"},
	"vac": {"name": "청소기사", "hp_mult": 2.5, "spd": 0.55, "dmg": 18, "range": 0.80, "color": "#e0566b", "skill": "knockback"},
	"collector": {"name": "수거반원", "hp_mult": 1.6, "spd": 0.72, "dmg": 15, "range": 0.75, "color": "#475569", "skill": "grab"},
}

static func get_unit(unit_id: String) -> Dictionary:
	if CLASS_EVOLUTIONS.has(unit_id):
		return CLASS_EVOLUTIONS[unit_id]
	for u: Dictionary in UNITS:
		if u["id"] == unit_id:
			return u
	return UNITS[0]

static func get_imprint(imp_id: String) -> Dictionary:
	for imp: Dictionary in IMPRINTS:
		if imp["id"] == imp_id:
			return imp
	return IMPRINTS[0]

static func roll_random_stats(rarity: String) -> Array[Dictionary]:
	var count := 2 if (rarity == "epic" or rarity == "rare") else 1
	var pool := RANDOM_STATS.duplicate()
	pool.shuffle()
	var out: Array[Dictionary] = []
	for i in range(mini(count, pool.size())):
		var s: Dictionary = pool[i]
		var val := randi_range(int(s["min"]), int(s["max"]))
		out.append({
			"id": str(s["id"]),
			"val": val,
			"text": str(s["label"]) % val
		})
	return out

static func roll_imprint(rarity: String) -> Dictionary:
	var pool: Array[Dictionary] = []
	for imp: Dictionary in IMPRINTS:
		if imp["id"] == "prism_aura" and rarity != "epic":
			continue
		pool.append(imp)
	var picked: Dictionary = pool[randi() % pool.size()]
	return {
		"id": str(picked["id"]),
		"name": str(picked["name"]),
		"desc": str(picked["desc"]),
		"color": str(picked["color"]),
		"lv": 1
	}

static func get_branch_preview(unit_id: String) -> String:
	var d := get_unit(unit_id)
	var b2: Array = d.get("branches_2", [])
	if not b2.is_empty():
		var names: Array[String] = []
		for cid: String in b2:
			names.append(str(get_unit(cid).get("name", cid)))
		return "2성 분기: " + " / ".join(names)
	var b3: Array = d.get("branches_3", [])
	if not b3.is_empty():
		return "3성 각성 가능"
	return "최종 클래스"

const TIER3_DEFS: Dictionary = {
	"seraph_guard": {"name": "세라핌 수호자", "desc": "절대 성광 방어막 + 체력 극대화", "hp_mult": 2.45, "dps_mult": 2.05},
	"veil_judge": {"name": "베일 심판관", "desc": "성광 심판 폭딜 + 치명타 +12%", "hp_mult": 2.10, "dps_mult": 2.50, "crit_bonus": 0.12},
	"blood_warlord": {"name": "혈전 군주", "desc": "흡혈 +12% + 압도적 생존력", "hp_mult": 2.35, "dps_mult": 2.30, "ls_bonus": 0.12},
	"doom_reaver": {"name": "파멸의 사신", "desc": "광폭 치명 극대화 + 화력 폭발", "hp_mult": 1.95, "dps_mult": 2.75, "crit_bonus": 0.15},
	"sniper_lord": {"name": "스나이퍼 로드", "desc": "초정밀 치명타 +18% + 관통 저격", "hp_mult": 2.00, "dps_mult": 2.65, "crit_bonus": 0.18},
	"star_archer": {"name": "별빛 사수", "desc": "초고속 연사 + 공속 +28%", "hp_mult": 2.15, "dps_mult": 2.45, "aspd_bonus": 0.28},
	"frost_ranger": {"name": "빙결 레인저", "desc": "빙결 다중 사격 + 안정적 지속 딜", "hp_mult": 2.30, "dps_mult": 2.35},
	"tempest_hunter": {"name": "폭풍 사냥꾼", "desc": "폭풍 연사 + 공속 +30%", "hp_mult": 2.05, "dps_mult": 2.55, "aspd_bonus": 0.30},
	"sky_dragoon": {"name": "천공 창성", "desc": "천공 창격 + 치명타 +14%", "hp_mult": 2.25, "dps_mult": 2.55, "crit_bonus": 0.14},
	"inferno_lancer": {"name": "화염 창제", "desc": "화염 폭풍 찌르기 + 화력 극대화", "hp_mult": 2.10, "dps_mult": 2.65},
	"glacier_warden": {"name": "빙하 수호자", "desc": "난공불락 빙하 철벽 + HP 극대화", "hp_mult": 2.65, "dps_mult": 2.00},
	"iron_bastion": {"name": "강철 요새", "desc": "방어력 +18 + 전열 부동 탱킹", "hp_mult": 2.55, "dps_mult": 2.10, "armor_bonus": 18},
	"solar_archmage": {"name": "태양 대마법사", "desc": "태양 폭발 광역 딜링 극대화", "hp_mult": 2.05, "dps_mult": 2.70},
	"meteor_sage": {"name": "유성 현자", "desc": "유성 낙하 + 치명타 +15%", "hp_mult": 2.00, "dps_mult": 2.60, "crit_bonus": 0.15},
	"necro_lord": {"name": "네크로 로드", "desc": "암흑 군단 가속 + 흡혈 +10%", "hp_mult": 2.25, "dps_mult": 2.45, "ls_bonus": 0.10},
	"lich_king": {"name": "리치 킹", "desc": "영혼 지배 + 공속 +25%", "hp_mult": 2.15, "dps_mult": 2.60, "aspd_bonus": 0.25},
	"sun_cavalier": {"name": "태양 기수", "desc": "성광 돌진 방벽 + 균형 극대화", "hp_mult": 2.45, "dps_mult": 2.35},
	"dawn_breaker": {"name": "여명 파괴자", "desc": "여명 화염 일격 + 치명타 +14%", "hp_mult": 2.20, "dps_mult": 2.55, "crit_bonus": 0.14},
	"iron_chariot": {"name": "강철 전차", "desc": "방어력 +16 + 강철 돌진", "hp_mult": 2.55, "dps_mult": 2.20, "armor_bonus": 16},
	"chrono_knight": {"name": "시공 기수", "desc": "태엽 시공간 가속 + 공속 +30%", "hp_mult": 2.25, "dps_mult": 2.45, "aspd_bonus": 0.30},
	"phantom_blade": {"name": "환영 검객", "desc": "그림자 급소 + 치명타 +20%", "hp_mult": 2.05, "dps_mult": 2.75, "crit_bonus": 0.20},
	"night_reaper": {"name": "밤의 사신", "desc": "흡혈 +14% + 암흑 처형", "hp_mult": 2.15, "dps_mult": 2.65, "ls_bonus": 0.14},
	"shadowless_sage": {"name": "무영검제", "desc": "무영 초고속 연격 + 공속 +35%", "hp_mult": 2.15, "dps_mult": 2.60, "aspd_bonus": 0.35},
	"celestial_blade": {"name": "천상 검성", "desc": "성광 칼날 폭풍 + 치명타 +16%", "hp_mult": 2.25, "dps_mult": 2.65, "crit_bonus": 0.16},
}

static func get_tier3_def(t3_id: String) -> Dictionary:
	return TIER3_DEFS.get(t3_id, {"name": t3_id, "desc": "최종 3성 각성", "hp_mult": 2.3, "dps_mult": 2.3})
