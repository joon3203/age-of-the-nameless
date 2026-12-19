"""One-time data patch: children (conception/adoption, growth, upbringing, adult outcomes)."""
import json, os
D = os.path.join(os.path.dirname(__file__), '..', '..', 'data')
def save(n, o): json.dump(o, open(os.path.join(D, n), 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
save('children.json', {
 "max": 3, "expect_days": 4, "conceive_aff": 80, "adopt_fee": 50, "adopt_temple": 10, "adopt_age": 5,
 "upkeep_per_day": 3, "neglect_days": 3, "neglect_bond": -4, "infamy_limit": 40,
 "stages": [{"name": "아기", "from": 0, "scale": 0.55}, {"name": "어린이", "from": 3, "scale": 0.7},
            {"name": "청소년", "from": 12, "scale": 0.86}, {"name": "성인", "from": 18, "scale": 1.0}],
 "names": ["아스크", "프레야", "에길", "시프", "라그나", "우나", "토르길", "브린야", "비달", "헬기"],
 "subjects": {
  "sword":   {"name": "검술", "stat": "str", "prof": "hunter", "min_age": 6},
  "letters": {"name": "글과 셈", "stat": "int", "prof": "scholar", "min_age": 3},
  "magic":   {"name": "룬 놀이", "stat": "int", "prof": "mage", "min_age": 6},
  "faith":   {"name": "세계수 이야기", "stat": "wil", "prof": "priest", "min_age": 3},
  "trade":   {"name": "장사 셈법", "stat": "cha", "prof": "", "min_age": 8},
  "soil":    {"name": "밭일", "stat": "con", "prof": "farmer", "min_age": 5}},
 "careers": {
  "sword":   {"job": "젊은 헌터", "faction": "guild", "anchor": "guild_floor", "outfit": "hunter", "gift": 15, "fame": "hero"},
  "letters": {"job": "대학생", "faction": "university", "anchor": "uni_seat", "outfit": "robe_student", "gift": 8, "fame": "scholar"},
  "magic":   {"job": "마법 견습생", "faction": "mages", "anchor": "mage_circle", "outfit": "robe_mage", "gift": 8, "fame": "mage"},
  "faith":   {"job": "신전 수련자", "faction": "temple", "anchor": "temple_rest", "outfit": "robe_priest", "gift": 5, "fame": "priest"},
  "trade":   {"job": "시장 상인", "faction": "citizens", "anchor": "market", "outfit": "apron", "gift": 25, "fame": ""},
  "soil":    {"job": "농부", "faction": "citizens", "anchor": "farm_field", "outfit": "tunic_green", "gift": 12, "fame": ""},
  "none":    {"job": "떠돌이", "faction": "citizens", "anchor": "plaza", "outfit": "tunic_gray", "gift": 0, "fame": ""},
  "rogue":   {"job": "뒷골목 패거리", "faction": "underworld", "anchor": "alley", "outfit": "outlaw", "gift": 0, "fame": ""}},
 "career_min": 12, "bond_good": 60, "bond_leave": 15})
print('ok')
