class_name GameData
extends RefCounted

# 6 Papercraft & Stationery Base Families (Origami Arcade x Shredder Corp)
const UNITS: Array[Dictionary] = [
	{
		"id": "warrior", "name": "박스 기사", "family": "warrior", "rarity": "common",
		"tags": ["철벽", "성광"], "hp": 540, "dps": 12, "range": 1.25, "cd": 5.2, "skill": "taunt", "mass": 0.95,
		"art_base": "box_knight",
		"pal": {"armor": "#c89f72", "trim": "#e85d4a", "skin": "#f6efe2", "hair": "#5c3d2e", "cape": "#d94e4e"},
		"branches_2": ["paladin", "berserker"]
	},
	{
		"id": "archer", "name": "비행기 사수", "family": "archer", "rarity": "common",
		"tags": ["질풍"], "hp": 290, "dps": 18, "range": 6.60, "cd": 2.3, "skill": "triple", "mass": 0.88,
		"art_base": "glider_archer",
		"pal": {"armor": "#3a9d78", "trim": "#f4b942", "skin": "#f6efe2", "hair": "#2b6cb0", "cape": "#2d7d5e"},
		"branches_2": ["marksman", "trapper"]
	},
	{
		"id": "spearman", "name": "연필 창병", "family": "spearman", "rarity": "common",
		"tags": ["철벽", "질풍"], "hp": 450, "dps": 14, "range": 2.20, "cd": 4.2, "skill": "reflect", "mass": 0.98,
		"art_base": "pencil_lancer",
		"pal": {"armor": "#4a78a8", "trim": "#ffd166", "skin": "#f6efe2", "hair": "#2b3a67", "cape": "#2d527c"},
		"branches_2": ["dragoon", "sentinel"]
	},
	{
		"id": "mage", "name": "잉크 마법사", "family": "mage", "rarity": "rare",
		"tags": ["화염", "비전"], "hp": 300, "dps": 21, "range": 5.45, "cd": 2.9, "skill": "aoe", "mass": 1.12,
		"art_base": "ink_mage",
		"pal": {"armor": "#6b4c9a", "trim": "#ff9f43", "skin": "#f6efe2", "hair": "#e85d4a", "cape": "#493170"},
		"branches_2": ["pyromancer", "necromancer"]
	},
	{
		"id": "cavalry", "name": "종이말 기병", "family": "cavalry", "rarity": "rare",
		"tags": ["성광", "기계"], "hp": 490, "dps": 15, "range": 1.50, "cd": 4.5, "skill": "shield", "mass": 1.18,
		"art_base": "origami_rider",
		"pal": {"armor": "#f4b942", "trim": "#fff3b0", "skin": "#f6efe2", "hair": "#b87b35", "cape": "#2b6cb0"},
		"branches_2": ["lancer_knight", "clockwork"]
	},
	{
		"id": "duelist", "name": "가위 결투가", "family": "duelist", "rarity": "epic",
		"tags": ["암흑", "질풍"], "hp": 330, "dps": 22, "range": 1.40, "cd": 3.2, "skill": "knockback", "mass": 1.24,
		"art_base": "scissor_duelist",
		"pal": {"armor": "#2f3548", "trim": "#2ec4b6", "skin": "#f6efe2", "hair": "#1c2030", "cape": "#1f7a7a"},
		"branches_2": ["assassin", "blademaster"]
	},
]

# Branching 2-star Blueprint Evolutions (전개도 선택)
const CLASS_EVOLUTIONS: Dictionary = {
	"paladin": {
		"id": "paladin", "name": "골판지 성기사", "family": "warrior", "tier": 2,
		"tags": ["성광", "철벽"], "skill": "shield", "desc": "금박 스티커 방벽 + 전열 수호",
		"hp_mult": 2.4, "dps_mult": 2.0, "art_base": "box_knight",
		"pal": {"armor": "#f4c95d", "trim": "#fff3b0", "skin": "#f6efe2", "hair": "#c89f72", "cape": "#2b6cb0"},
		"branches_3": ["seraph_guard", "veil_judge"]
	},
	"berserker": {
		"id": "berserker", "name": "찢어진 광전사", "family": "warrior", "tier": 2,
		"tags": ["화염", "암흑"], "skill": "knockback", "desc": "붉은 색종이 광폭 + 톱니 일격",
		"hp_mult": 2.1, "dps_mult": 2.6, "art_base": "box_knight",
		"pal": {"armor": "#7f2336", "trim": "#ff595e", "skin": "#f6efe2", "hair": "#3a151c", "cape": "#b52328"},
		"branches_3": ["blood_warlord", "doom_reaver"]
	},
	"marksman": {
		"id": "marksman", "name": "제트 스나이퍼", "family": "archer", "tier": 2,
		"tags": ["질풍", "기계"], "skill": "pierce", "desc": "초고속 종이비행기 관통 저격",
		"hp_mult": 2.0, "dps_mult": 2.5, "art_base": "glider_archer",
		"pal": {"armor": "#3b4f78", "trim": "#ffd166", "skin": "#f6efe2", "hair": "#2b3a67", "cape": "#d62828"},
		"branches_3": ["sniper_lord", "star_archer"]
	},
	"trapper": {
		"id": "trapper", "name": "종이학 사냥꾼", "family": "archer", "tier": 2,
		"tags": ["질풍", "빙결"], "skill": "triple", "desc": "종이학 3연사 부채꼴 + 빙결 둔화",
		"hp_mult": 2.2, "dps_mult": 2.3, "art_base": "glider_archer",
		"pal": {"armor": "#2c6e73", "trim": "#90e0ef", "skin": "#f6efe2", "hair": "#4895ef", "cape": "#1d4e56"},
		"branches_3": ["frost_ranger", "tempest_hunter"]
	},
	"dragoon": {
		"id": "dragoon", "name": "만년필 용기사", "family": "spearman", "tier": 2,
		"tags": ["화염", "질풍"], "skill": "reflect", "desc": "황금 만년필 촉 + 붉은 잉크 관통",
		"hp_mult": 2.2, "dps_mult": 2.45, "art_base": "pencil_lancer",
		"pal": {"armor": "#9b2226", "trim": "#ffd166", "skin": "#f6efe2", "hair": "#2b2d42", "cape": "#ae2012"},
		"branches_3": ["sky_dragoon", "inferno_lancer"]
	},
	"sentinel": {
		"id": "sentinel", "name": "컴퍼스 파수꾼", "family": "spearman", "tier": 2,
		"tags": ["철벽", "빙결"], "skill": "taunt", "desc": "쇠 컴퍼스 빙결 결계 + 도발",
		"hp_mult": 2.55, "dps_mult": 1.95, "art_base": "pencil_lancer",
		"pal": {"armor": "#4a6fa5", "trim": "#caf0f8", "skin": "#f6efe2", "hair": "#1b263b", "cape": "#274c77"},
		"branches_3": ["glacier_warden", "iron_bastion"]
	},
	"pyromancer": {
		"id": "pyromancer", "name": "크레용 화염술사", "family": "mage", "tier": 2,
		"tags": ["화염", "비전"], "skill": "aoe", "desc": "불타는 크레용 폭발 광역 딜링",
		"hp_mult": 2.0, "dps_mult": 2.55, "art_base": "ink_mage",
		"pal": {"armor": "#8c2323", "trim": "#ff9f1c", "skin": "#f6efe2", "hair": "#ff595e", "cape": "#b52b2b"},
		"branches_3": ["solar_archmage", "meteor_sage"]
	},
	"necromancer": {
		"id": "necromancer", "name": "먹물 강령술사", "family": "mage", "tier": 2,
		"tags": ["암흑", "비전"], "skill": "buff", "desc": "먹물 오라 가속 + 영혼 수확",
		"hp_mult": 2.15, "dps_mult": 2.35, "art_base": "ink_mage",
		"pal": {"armor": "#2e1a47", "trim": "#b388ff", "skin": "#efe7f7", "hair": "#5a189a", "cape": "#1a0d2e"},
		"branches_3": ["necro_lord", "lich_king"]
	},
	"lancer_knight": {
		"id": "lancer_knight", "name": "금박 태양기수", "family": "cavalry", "tier": 2,
		"tags": ["성광", "화염"], "skill": "shield", "desc": "황금 화지 갑주 돌진 방벽",
		"hp_mult": 2.45, "dps_mult": 2.2, "art_base": "origami_rider",
		"pal": {"armor": "#e9c46a", "trim": "#ff6b6b", "skin": "#f6efe2", "hair": "#d4a373", "cape": "#e76f51"},
		"branches_3": ["sun_cavalier", "dawn_breaker"]
	},
	"clockwork": {
		"id": "clockwork", "name": "태엽 종이탱크", "family": "cavalry", "tier": 2,
		"tags": ["기계", "철벽"], "skill": "buff", "desc": "골판지 궤도 + 아군 전체 가속",
		"hp_mult": 2.35, "dps_mult": 2.25, "art_base": "origami_rider",
		"pal": {"armor": "#5c677d", "trim": "#ffd166", "skin": "#f6efe2", "hair": "#33415c", "cape": "#33415c"},
		"branches_3": ["iron_chariot", "chrono_knight"]
	},
	"assassin": {
		"id": "assassin", "name": "커터칼 암살자", "family": "duelist", "tier": 2,
		"tags": ["암흑", "기계"], "skill": "knockback", "desc": "날카로운 커터칼 급소 타격 + 넉백",
		"hp_mult": 2.0, "dps_mult": 2.65, "art_base": "scissor_duelist",
		"pal": {"armor": "#1e1b2e", "trim": "#4ecdc4", "skin": "#f6efe2", "hair": "#0f0d1a", "cape": "#115e59"},
		"branches_3": ["phantom_blade", "night_reaper"]
	},
	"blademaster": {
		"id": "blademaster", "name": "종이바람 검성", "family": "duelist", "tier": 2,
		"tags": ["질풍", "성광"], "skill": "reflect", "desc": "바람개비 칼날 폭풍 초고속 연격",
		"hp_mult": 2.2, "dps_mult": 2.55, "art_base": "scissor_duelist",
		"pal": {"armor": "#dce6f2", "trim": "#38bdf8", "skin": "#f6efe2", "hair": "#1e293b", "cape": "#0284c7"},
		"branches_3": ["shadowless_sage", "celestial_blade"]
	},
}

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
	{"id": "xp_gain", "label": "덧접기 효율 +%d%%", "min": 20, "max": 40, "rarity": "epic"},
]

# Wax Seals / Stamps (왁스 실링 — Inherited on Fold-Merge!)
const IMPRINTS: Array[Dictionary] = [
	{"id": "vampire", "name": "붉은 흡혈 인장", "desc": "피해량의 10% 체력 회복", "color": "#ff595e"},
	{"id": "chain_bolt", "name": "정전기 번개 인장", "desc": "치명타 시 주변 적에게 40% 연쇄 피해", "color": "#4cc9f0"},
	{"id": "executioner", "name": "재단사 가위 인장", "desc": "체력 35% 이하 적에게 피해 +35%", "color": "#f59e0b"},
	{"id": "aegis_start", "name": "골판지 수호 인장", "desc": "전투 시작 시 최대 HP 22% 방어막", "color": "#38bdf8"},
	{"id": "soul_harvest", "name": "먹물 수집 인장", "desc": "적 처치 시 이번 웨이브 공격력 +3", "color": "#a78bfa"},
	{"id": "thorns", "name": "압정 가시 인장", "desc": "피격 시 공격자에게 25% 피해 반사", "color": "#51cf66"},
	{"id": "swift_cast", "name": "종이바람 인장", "desc": "스킬 쿨다운 -18% 단축", "color": "#ffe66d"},
	{"id": "heavy_blow", "name": "문진 파쇄 인장", "desc": "공격 시 20% 확률로 적 0.5m 넉백", "color": "#ff9f43"},
	{"id": "gold_touch", "name": "금박 우표 인장", "desc": "적 처치 시 35% 확률로 코인 +2", "color": "#ffd93d"},
	{"id": "prism_aura", "name": "홀로그램 특급 인장", "desc": "모든 스탯 +15% (전설 실링)", "color": "#e879f9"},
]

const JUNK_TYPES: Dictionary = {
	"rock": {"id": "rock", "name": "지우개 블록", "mass": 2.1, "friction": 0.65, "stat_text": "보강 테이프: HP +55"},
	"can": {"id": "can", "name": "빈 풀통", "mass": 0.75, "friction": 0.30, "stat_text": "보강 테이프: 방어 +4"},
	"rubberduck": {"id": "rubberduck", "name": "종이오리", "mass": 0.85, "friction": 0.85, "stat_text": "보강 테이프: 공속 +6%"},
}

const CLAW_HEADS: Array[Dictionary] = [
	{"id": "standard", "name": "표준 3발", "unlock_wave": 1, "unlock_lv": 1, "desc": "균형 잡힌 토크 · 단일 박스 정밀 인양"},
	{"id": "wide", "name": "와이드", "unlock_wave": 1, "unlock_lv": 1, "desc": "넓은 집게 폭 · 일반 박스 다중 포획 (토크 -12%)"},
	{"id": "magnet", "name": "자석", "unlock_wave": 3, "unlock_lv": 2, "desc": "희귀·에픽·프리즘 자력 부착 (이동 -18% · 검수 태그도 끌림!)"},
	{"id": "vacuum", "name": "진공", "unlock_wave": 5, "unlock_lv": 3, "desc": "가벼운 박스·캡슐 흡입 (토크 -22% · 꽝 소품도 함께 흡입!)"},
]

const CLAW_LEVELS: Array[Dictionary] = [
	{"lv": 1, "torque": 2.65, "kg": 1.25, "cost": 0},
	{"lv": 2, "torque": 3.25, "kg": 1.55, "cost": 35},
	{"lv": 3, "torque": 3.95, "kg": 1.95, "cost": 45},
	{"lv": 4, "torque": 4.75, "kg": 2.40, "cost": 55},
	{"lv": 5, "torque": 5.70, "kg": 2.95, "cost": 65},
]

const CLAW_MODS: Array[Dictionary] = [
	{"id": "vr2_hold", "name": "홀드 전압 유지기 (VR2)", "cost": 45, "desc": "상승 중 유지 토크 0.62 → 0.88", "trade": "대가: 전력 과부하 없음"},
	{"id": "rubber", "name": "고마찰 실리콘 골무", "cost": 40, "desc": "발 끝 마찰력 1.35 → 2.15", "trade": "대가: 문구 잡동사니도 잘 붙음"},
	{"id": "l_hook", "name": "L자 갈고리 팁", "cost": 45, "desc": "종이 상자 모서리·태그 걸기 특화", "trade": "대가: 구형 캡슐 미끄러짐 주의"},
	{"id": "stopper", "name": "천장 완충 스토퍼", "cost": 40, "desc": "상승 완료 '쿵' 충격 80% 감쇄", "trade": "대가: 감속 미세 증가"},
	{"id": "damper", "name": "스윙 댐퍼", "cost": 40, "desc": "와이어 흔들림 댐핑 강화 (정밀 조준)", "trade": "대가: 스윙 폭 감소"},
	{"id": "swivel", "name": "롱 와이어·회전 스위블", "cost": 40, "desc": "스윙 가속 및 회전 자유도 강화", "trade": "대가: 잔여 흔들림 증가"},
	{"id": "drop_brake", "name": "속공 클램프 (브레이크 강화)", "cost": 35, "desc": "중도 브레이크 닫힘 시 악력 +18% · 흔들림 50% 감쇄", "trade": "대가: 바닥 끝 자동 하강 시 미적용"},
	{"id": "fine_gear", "name": "정밀 감속 기어", "cost": 30, "desc": "Shift 입력 시 미세 저속 이동 해금", "trade": "대가: 없음"},
	{"id": "laser", "name": "레드 레이저 조준선", "cost": 45, "desc": "정밀 레드 레이저 + 중심 포획 보정", "trade": "대가: 없음"},
]

const RELICS: Array[Dictionary] = [
	{"id": "rail", "name": "황동 크레딧 주화", "cost": 45, "desc": "매 웨이브 무료 뽑기 크레딧 +1회"},
	{"id": "sawdust", "name": "고급 아교풀", "cost": 40, "desc": "잡동사니 덧접기 시 추가 보너스"},
	{"id": "piggy", "name": "종이 저금통", "cost": 50, "desc": "매 웨이브 시작 시 코인 +15"},
	{"id": "shelf", "name": "커팅매트 확장", "cost": 40, "desc": "최대 배치 슬롯 8 → 10"},
	{"id": "warranty", "name": "공방 보증서", "cost": 55, "desc": "공방 치명타 1회 무효 + 부활"},
]

const WAVES: Array[Dictionary] = [
	{"wave": 1, "stage_tag": "1-1", "name": "공방 정문 정찰", "count": 12, "squads": 3, "squad_gap": 6.4, "hp": 96, "dmg_mult": 0.85, "spd_mult": 1.05, "time": 95.0, "types": ["dust", "mold"], "lanes": [1], "boss": false, "mini_boss": true, "judgement": false, "rule": "[1-1] 3파 정찰 편대 · 중앙 전선 교전", "coins": 30, "dust": 18, "xp": 25, "bond_xp": 20},
	{"wave": 2, "stage_tag": "1-2", "name": "양측면 포위 행군", "count": 15, "squads": 3, "squad_gap": 6.0, "hp": 132, "dmg_mult": 1.12, "spd_mult": 1.08, "time": 100.0, "types": ["dust", "mold", "screw"], "lanes": [0, 2], "boss": false, "mini_boss": true, "judgement": false, "rule": "[1-2] 상·하단 양면 편대 + 후열 스테이플러", "coins": 35, "dust": 24, "xp": 32, "bond_xp": 26},
	{"wave": 3, "stage_tag": "1-3", "name": "심판: 고속 돌격", "count": 18, "squads": 3, "squad_gap": 5.5, "hp": 160, "dmg_mult": 1.25, "spd_mult": 1.24, "time": 105.0, "types": ["dust", "screw", "mold"], "lanes": [0, 1, 2], "boss": false, "mini_boss": true, "judgement": true, "rule": "[1-3 심판] 3파 고속 편대 강행군 (푸셔 강타 추천!)", "coins": 45, "dust": 34, "xp": 42, "bond_xp": 34},
	{"wave": 4, "stage_tag": "1-4", "name": "문진·스테이플 협공", "count": 17, "squads": 3, "squad_gap": 5.8, "hp": 225, "dmg_mult": 1.38, "spd_mult": 1.10, "time": 110.0, "types": ["mold", "vac", "screw"], "lanes": [0, 2], "boss": false, "mini_boss": true, "judgement": false, "rule": "[1-4] 문진 넉백 전열 + 후열 스테이플러 협공", "coins": 48, "dust": 40, "xp": 50, "bond_xp": 40},
	{"wave": 5, "stage_tag": "1-5", "name": "보스: 붉은 검수 도장", "count": 14, "squads": 3, "squad_gap": 6.2, "hp": 255, "dmg_mult": 1.50, "spd_mult": 1.08, "time": 135.0, "types": ["dust", "screw", "collector"], "lanes": [0, 1, 2], "boss": true, "boss_id": "red_stamp", "mini_boss": false, "judgement": false, "rule": "[1-5 챕터 보스] 붉은 검수 도장 + 호위 편대", "coins": 80, "dust": 65, "xp": 80, "bond_xp": 65},
	{"wave": 6, "stage_tag": "2-1", "name": "3레인 전면 압박", "count": 20, "squads": 4, "squad_gap": 5.6, "hp": 310, "dmg_mult": 1.65, "spd_mult": 1.12, "time": 115.0, "types": ["mold", "screw", "vac"], "lanes": [0, 1, 2], "boss": false, "mini_boss": true, "judgement": false, "rule": "[2-1] 4파 3레인 전면 물량 압박", "coins": 58, "dust": 52, "xp": 65, "bond_xp": 52},
	{"wave": 7, "stage_tag": "2-2", "name": "심판: 양면 기습", "count": 22, "squads": 4, "squad_gap": 5.4, "hp": 360, "dmg_mult": 1.80, "spd_mult": 1.20, "time": 120.0, "types": ["dust", "screw", "collector"], "lanes": [0, 2], "boss": false, "mini_boss": true, "judgement": true, "rule": "[2-2 심판] 4파 양면 기습 & 봉인 수거원", "coins": 68, "dust": 64, "xp": 78, "bond_xp": 62},
	{"wave": 8, "stage_tag": "2-3", "name": "정예 파쇄 혼성대", "count": 22, "squads": 4, "squad_gap": 5.5, "hp": 425, "dmg_mult": 1.92, "spd_mult": 1.14, "time": 125.0, "types": ["mold", "vac", "screw", "collector"], "lanes": [0, 1, 2], "boss": false, "mini_boss": true, "judgement": false, "rule": "[2-3] 4파 파쇄단 정예 4종 혼합 편대", "coins": 72, "dust": 72, "xp": 90, "bond_xp": 72},
	{"wave": 9, "stage_tag": "2-4", "name": "최종 심판: 총공세", "count": 26, "squads": 4, "squad_gap": 5.2, "hp": 540, "dmg_mult": 2.15, "spd_mult": 1.18, "time": 130.0, "types": ["dust", "mold", "vac", "screw", "collector"], "lanes": [0, 1, 2], "boss": false, "mini_boss": true, "judgement": true, "rule": "[2-4 최종 심판] 4파 전 레인 파쇄단 총공세", "coins": 85, "dust": 88, "xp": 108, "bond_xp": 86},
	{"wave": 10, "stage_tag": "2-5", "name": "최종 보스: 대형 파쇄 롤러", "count": 20, "squads": 4, "squad_gap": 5.8, "hp": 600, "dmg_mult": 2.35, "spd_mult": 1.12, "time": 150.0, "types": ["mold", "vac", "screw", "collector"], "lanes": [0, 1, 2], "boss": true, "boss_id": "shred_roller", "mini_boss": false, "judgement": false, "rule": "[2-5 최종 보스] 대형 파쇄 롤러 + 4파 호위 편대", "coins": 140, "dust": 130, "xp": 160, "bond_xp": 130},
]

# Shredder Corp (파쇄단) Enemies
const ENEMY_DEFS: Dictionary = {
	"dust": {"name": "지우개 찌꺼기", "hp_mult": 1.0, "spd": 1.18, "dmg": 10, "range": 0.78, "color": "#d8d2e1", "skill": "none"},
	"mold": {"name": "박스테이프 병정", "hp_mult": 2.35, "spd": 0.72, "dmg": 14, "range": 0.82, "color": "#b07d4f", "skill": "tank"},
	"screw": {"name": "스테이플러 궁수", "hp_mult": 1.12, "spd": 0.88, "dmg": 13, "range": 4.20, "color": "#d64550", "skill": "ranged"},
	"vac": {"name": "쇠 문진 기사", "hp_mult": 2.6, "spd": 0.84, "dmg": 19, "range": 0.90, "color": "#4a5568", "skill": "knockback"},
	"collector": {"name": "불독클립 수거원", "hp_mult": 1.65, "spd": 1.06, "dmg": 16, "range": 0.85, "color": "#2d3748", "skill": "grab"},
}

const TIER3_DEFS: Dictionary = {
	"seraph_guard": {"name": "금박 세라핌 수호자", "desc": "절대 금박 방어막 + 체력 극대화", "hp_mult": 2.45, "dps_mult": 2.05},
	"veil_judge": {"name": "금박 심판관", "desc": "성광 심판 폭딜 + 치명타 +12%", "hp_mult": 2.10, "dps_mult": 2.50, "crit_bonus": 0.12},
	"blood_warlord": {"name": "붉은 화지 군주", "desc": "흡혈 +12% + 압도적 생존력", "hp_mult": 2.35, "dps_mult": 2.30, "ls_bonus": 0.12},
	"doom_reaver": {"name": "파쇄의 사신", "desc": "광폭 치명 극대화 + 화력 폭발", "hp_mult": 1.95, "dps_mult": 2.75, "crit_bonus": 0.15},
	"sniper_lord": {"name": "초음속 종이제트", "desc": "초정밀 치명타 +18% + 관통 저격", "hp_mult": 2.00, "dps_mult": 2.65, "crit_bonus": 0.18},
	"star_archer": {"name": "금박 별빛 사수", "desc": "초고속 연사 + 공속 +28%", "hp_mult": 2.15, "dps_mult": 2.45, "aspd_bonus": 0.28},
	"frost_ranger": {"name": "은박 종이학 레인저", "desc": "빙결 다중 사격 + 안정적 지속 딜", "hp_mult": 2.30, "dps_mult": 2.35},
	"tempest_hunter": {"name": "폭풍 종이학 사냥꾼", "desc": "폭풍 연사 + 공속 +30%", "hp_mult": 2.05, "dps_mult": 2.55, "aspd_bonus": 0.30},
	"sky_dragoon": {"name": "천공 황금만년필", "desc": "천공 창격 + 치명타 +14%", "hp_mult": 2.25, "dps_mult": 2.55, "crit_bonus": 0.14},
	"inferno_lancer": {"name": "화염 잉크 창제", "desc": "화염 폭풍 찌르기 + 화력 극대화", "hp_mult": 2.10, "dps_mult": 2.65},
	"glacier_warden": {"name": "빙하 컴퍼스 수호자", "desc": "난공불락 철벽 + HP 극대화", "hp_mult": 2.65, "dps_mult": 2.00},
	"iron_bastion": {"name": "강철 제도 요새", "desc": "방어력 +18 + 전열 부동 탱킹", "hp_mult": 2.55, "dps_mult": 2.10, "armor_bonus": 18},
	"solar_archmage": {"name": "태양 크레용 대마법사", "desc": "태양 폭발 광역 딜링 극대화", "hp_mult": 2.05, "dps_mult": 2.70},
	"meteor_sage": {"name": "유성 파스텔 현자", "desc": "유성 낙하 + 치명타 +15%", "hp_mult": 2.00, "dps_mult": 2.60, "crit_bonus": 0.15},
	"necro_lord": {"name": "먹물 네크로 로드", "desc": "먹물 군단 가속 + 흡혈 +10%", "hp_mult": 2.25, "dps_mult": 2.45, "ls_bonus": 0.10},
	"lich_king": {"name": "만년먹물 리치 킹", "desc": "영혼 지배 + 공속 +25%", "hp_mult": 2.15, "dps_mult": 2.60, "aspd_bonus": 0.25},
	"sun_cavalier": {"name": "금박 태양 기수", "desc": "황금 화지 돌진 방벽 + 균형 극대화", "hp_mult": 2.45, "dps_mult": 2.35},
	"dawn_breaker": {"name": "여명 오리가미 기수", "desc": "여명 화염 일격 + 치명타 +14%", "hp_mult": 2.20, "dps_mult": 2.55, "crit_bonus": 0.14},
	"iron_chariot": {"name": "골판지 강철 전차", "desc": "방어력 +16 + 강철 돌진", "hp_mult": 2.55, "dps_mult": 2.20, "armor_bonus": 16},
	"chrono_knight": {"name": "태엽 시공 기수", "desc": "태엽 시공간 가속 + 공속 +30%", "hp_mult": 2.25, "dps_mult": 2.45, "aspd_bonus": 0.30},
	"phantom_blade": {"name": "은빛 커터칼 검객", "desc": "그림자 급소 + 치명타 +20%", "hp_mult": 2.05, "dps_mult": 2.75, "crit_bonus": 0.20},
	"night_reaper": {"name": "밤의 재단 사신", "desc": "흡혈 +14% + 암흑 처형", "hp_mult": 2.15, "dps_mult": 2.65, "ls_bonus": 0.14},
	"shadowless_sage": {"name": "무영 바람개비 검제", "desc": "무영 초고속 연격 + 공속 +35%", "hp_mult": 2.15, "dps_mult": 2.60, "aspd_bonus": 0.35},
	"celestial_blade": {"name": "천상 금박 검성", "desc": "성광 칼날 폭풍 + 치명타 +16%", "hp_mult": 2.25, "dps_mult": 2.65, "crit_bonus": 0.16},
}

static func get_unit(unit_id: String) -> Dictionary:
	if CLASS_EVOLUTIONS.has(unit_id):
		return CLASS_EVOLUTIONS[unit_id]
	for u: Dictionary in UNITS:
		if u["id"] == unit_id:
			return u
	return UNITS[0]

static func get_tier3_def(t3_id: String) -> Dictionary:
	return TIER3_DEFS.get(t3_id, {"name": t3_id, "desc": "금박 화지 3성 각성", "hp_mult": 2.3, "dps_mult": 2.3})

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
		return "2성 전개도: " + " / ".join(names)
	var b3: Array = d.get("branches_3", [])
	if not b3.is_empty():
		return "3성 금박 화지 각성 가능"
	return "최종 금박 전개도"

# Master Craft Tools / Cores (12 Rule-Bending Slotbound-style Cores, max 5 slots)
const CORES: Array[Dictionary] = [
	{"id": "devour_heart", "name": "포식의 풀통", "icon": "[풀]", "desc": "덧접기 시 주력 영웅 HP +45 · DPS +4 영구 증가"},
	{"id": "lone_crown", "name": "고독한 금관", "icon": "[관]", "desc": "전장 아군 3기 이하 시 피해 +45% · 흡혈 +12% · 개전 보호막 +20%"},
	{"id": "magnet_coil", "name": "자석 자", "icon": "[자석]", "desc": "집게 마찰력 +35% · 레어/에픽 경품 비중 증가"},
	{"id": "golden_gear", "name": "황금 톱니", "icon": "[톱니]", "desc": "웨이브 클리어 시 보유 코인 10당 이자 +2G (최대 +10)"},
	{"id": "prism_resonance", "name": "홀로그램 공명", "icon": "[빛]", "desc": "활성 진영 시너지(2단+) 1개당 공속 +14% · 피해 +12%"},
	{"id": "alchemy_bin", "name": "연금술 공방", "icon": "[연금]", "desc": "잡동사니 덧대기 시 45% 확률로 희귀 실링(각인) 추가"},
	{"id": "double_fold", "name": "이중 접기 도면", "icon": "[도면]", "desc": "모든 덧접기 효율 +40% 증가"},
	{"id": "wax_master", "name": "마스터 왁스 인장", "icon": "[인장]", "desc": "아군 전원 치명타 확률 +15% · 치명타 피해 +35%"},
	{"id": "paper_fortress", "name": "골판지 요새", "icon": "[요새]", "desc": "전투 시작 시 아군 전원 최대 HP의 25% 보호막 획득"},
	{"id": "scissor_frenzy", "name": "광란의 재단가위", "icon": "[가위]", "desc": "적 처치 시 아군 전원 2.5초간 공격속도 가속"},
	{"id": "discount_coupon", "name": "공방 단골 쿠폰", "icon": "[쿠폰]", "desc": "상점 모든 상품 25% 할인 · 통 리롤 20→10G"},
	{"id": "safety_net", "name": "쿠션 매트", "icon": "[매트]", "desc": "뽑기 실패 시 환급 +10G · 프리즘 피티 +2 추가 충전"},
]

# Unit Equipment Items (10 zero-trap items, 3 slots per unit, auto-returned on Fold-Merge!)
const ITEMS: Array[Dictionary] = [
	{"id": "craft_knife", "name": "예리한 공예칼", "cost": 22, "desc": "DPS +14 · 치명 +10%", "dps": 14, "crit": 0.10},
	{"id": "gold_tape", "name": "금박 마스킹테이프", "cost": 22, "desc": "HP +180 · 방어 +8", "hp": 180, "armor": 8},
	{"id": "paper_wings", "name": "종이 날개", "cost": 24, "desc": "공속 +25%", "aspd": 0.25},
	{"id": "red_ink", "name": "붉은 만년필 잉크", "cost": 26, "desc": "흡혈 +12% · DPS +8", "lifesteal": 0.12, "dps": 8},
	{"id": "brass_compass", "name": "황동 컴퍼스", "cost": 24, "desc": "쿨감 +20% · 치명피해 +40%", "cdr": 0.20, "crit_dmg": 0.40},
	{"id": "thick_board", "name": "두꺼운 하드보드지", "cost": 24, "desc": "개전실드 +220 · HP +120", "shield": 220, "hp": 120},
	{"id": "glue_stick", "name": "강력 딱풀", "cost": 20, "desc": "덧접기 효율 +35% · HP +100", "xp_gain": 35, "hp": 100},
	{"id": "origami_star", "name": "별빛 색종이", "cost": 28, "desc": "HP +120 · DPS +12 · 공속 +12%", "hp": 120, "dps": 12, "aspd": 0.12},
	{"id": "staple_clip", "name": "강철 스테이플", "cost": 22, "desc": "방어 +12 · DPS +10", "armor": 12, "dps": 10},
	{"id": "lucky_stamp", "name": "행운의 우표", "cost": 26, "desc": "치명 +15% · DPS +8", "crit": 0.15, "dps": 8},
]

static func get_core(core_id: String) -> Dictionary:
	for c: Dictionary in CORES:
		if str(c["id"]) == core_id:
			return c
	return CORES[0]

static func get_item(item_id: String) -> Dictionary:
	for it: Dictionary in ITEMS:
		if str(it["id"]) == item_id:
			return it
	return ITEMS[0]

static func get_wave(w: int) -> Dictionary:
	return WAVES[clampi(w - 1, 0, WAVES.size() - 1)]
