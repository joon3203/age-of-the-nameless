"""One-time data patch: politician profession, council, bills, platforms."""
import json, os
D = os.path.join(os.path.dirname(__file__), '..', '..', 'data')
def load(n): return json.load(open(os.path.join(D, n), encoding='utf-8'))
def save(n, o): json.dump(o, open(os.path.join(D, n), 'w', encoding='utf-8'), ensure_ascii=False, indent=1)

pr = load('professions.json')
pr['politician'] = {
 "name": "정치인", "desc": "지지 호소·유세 → 선거 → 의회 법안. 세율과 법이 바뀌고, 모두가 그 결과를 겪는다.",
 "registrar": "odil", "fee": 30, "reg_req": {"not_wanted": True, "infamy_below": 30},
 "ranks": [
  {"name": "청원인"},
  {"name": "시의원", "req": {"count": {"elections_won": 1}}, "fame": 6},
  {"name": "의장", "req": {"level": 40, "count": {"bills_passed": 3}, "rep": {"council": 40, "citizens": 20}}, "fame": 10},
  {"name": "시장", "req": {"level": 70, "count": {"bills_passed": 7}, "rep": {"council": 60, "citizens": 40}, "vacancy": "mayor"}, "fame": 20}]}
save('professions.json', pr)

pol = {
 "election_every": 14, "election_hour": 18, "rival": "harald",
 "rival_base": 14, "pledge_votes": 3, "citizens_div": 2, "fame_div": 4,
 "pledge_threshold": 30, "platform_bonus": 15, "salary": 30, "salary_per_rank": 20,
 "bribe_cost": 50, "bribe_bonus": 40, "favor_bonus": 25, "favor_trust": 15, "yes_threshold": 20,
 "scandal_at": 3,
 "councilors": ["odil", "noble", "solveig", "torbjorn", "helga"],
 "platforms": {
  "tax":      {"name": "감세", "text": "일하는 자의 주머니를 지키겠다!", "likes": ["citizens"], "effects": {"citizens": 4, "council": -2}},
  "order":    {"name": "치안", "text": "밤거리를 안전하게!", "likes": ["guards", "council"], "effects": {"guards": 4, "citizens": 2, "underworld": -4}},
  "learning": {"name": "학문", "text": "지식이 룬하임의 미래다!", "likes": ["university", "mages"], "effects": {"university": 4, "mages": 3, "temple": -2}},
  "faith":    {"name": "신앙", "text": "세계수의 질서를 되찾자!", "likes": ["temple"], "effects": {"temple": 5, "university": -2}},
  "frontier": {"name": "개척", "text": "검은 숲을 되찾자!", "likes": ["guild"], "effects": {"guild": 5, "citizens": 1}}},
 "bills": {
  "tax_cut":   {"name": "세율 인하 (10%→6%)", "desc": "시민 부담을 줄인다. 경비대 예산이 준다.", "stance": {"odil": -1, "noble": 1, "solveig": 1, "torbjorn": 0, "helga": 0},
                "do": [{"type": "tax", "rate": 0.06}, {"type": "faction", "faction": "citizens", "delta": 8}, {"type": "faction", "faction": "guards", "delta": -5}, {"type": "unfact", "fact": "bill_tax_raise"}, {"type": "news", "text": "의회가 세율 인하안을 통과시켰다. 시장 상인들이 환호한다."}]},
  "tax_raise": {"name": "치안세 신설 (10%→15%)", "desc": "세금을 올려 경비대를 늘린다. 순찰 급료·야간 경계 강화.", "stance": {"odil": 1, "noble": -1, "solveig": -1, "torbjorn": 0, "helga": 0},
                "do": [{"type": "tax", "rate": 0.15}, {"type": "faction", "faction": "citizens", "delta": -6}, {"type": "faction", "faction": "guards", "delta": 8}, {"type": "fact", "fact": "watch_doubled"}, {"type": "unfact", "fact": "bill_tax_cut"}, {"type": "news", "text": "치안세가 신설되었다. 경비대가 증원된다."}]},
  "research_free": {"name": "연구 자유법", "desc": "변이 연구 제한령을 폐지하고 대학 연구를 보호한다.", "stance": {"odil": 0, "noble": 0, "solveig": 0, "torbjorn": 1, "helga": -1},
                "do": [{"type": "unfact", "fact": "mutation_research_banned"}, {"type": "faction", "faction": "university", "delta": 10}, {"type": "faction", "faction": "temple", "delta": -8}, {"type": "npc", "npc": "einar", "delta": {"respect": 15, "aff": 8}, "memory": "연구 자유법을 통과시켰다", "tag": "law"}, {"type": "news", "text": "연구 자유법 통과. 대학가에 활기가 돈다. 신전은 불쾌한 기색이다."}]},
  "equal_rights": {"name": "이방인 동등법", "desc": "드워프·엘프에 대한 상거래·재판 차별을 금지한다.", "stance": {"odil": -1, "noble": -1, "solveig": 0, "torbjorn": 1, "helga": 0},
                "do": [{"type": "fact", "fact": "tolerance"}, {"type": "fact", "fact": "equal_rights"}, {"type": "price", "tag": "dwarf_bias", "mul": 0.0}, {"type": "faction", "faction": "citizens", "delta": -3}, {"type": "npc", "npc": "brun", "delta": {"aff": 20, "respect": 15}, "memory": "이방인 동등법을 만들었다", "tag": "law"}, {"type": "news", "text": "이방인 동등법 통과! 대장장이 브룬이 처음으로 웃었다는 소문이다."}]},
  "forest_fund": {"name": "검은 숲 개척 기금", "desc": "의회 예산으로 숲 토벌을 지원한다. 위험도 감소, 길드 지원.", "stance": {"odil": 0, "noble": -1, "solveig": 1, "torbjorn": 1, "helga": 0},
                "do": [{"type": "danger", "delta": -2.5}, {"type": "faction", "faction": "guild", "delta": 10}, {"type": "contract", "id": "c_goblin_raid"}, {"type": "news", "text": "검은 숲 개척 기금이 조성되었다. 길드에 토벌 의뢰가 붙는다."}]},
  "temple_tithe": {"name": "신전 십일조 지원", "desc": "시 예산 일부를 신전 구호 사업에 준다.", "stance": {"odil": 0, "noble": 1, "solveig": -1, "torbjorn": 0, "helga": 1},
                "do": [{"type": "faction", "faction": "temple", "delta": 10}, {"type": "faction", "faction": "citizens", "delta": 3}, {"type": "faction", "faction": "university", "delta": -4}, {"type": "news", "text": "신전 구호 지원안 통과. 빈민들에게 죽이 배급된다."}]},
  "crackdown": {"name": "뒷골목 소탕령", "desc": "경비대에 뒷골목 수색 권한을 준다.", "stance": {"odil": 1, "noble": 1, "solveig": 1, "torbjorn": 0, "helga": 0},
                "do": [{"type": "faction", "faction": "guards", "delta": 10}, {"type": "faction", "faction": "underworld", "delta": -25}, {"type": "fact", "fact": "watch_doubled"}, {"type": "npc", "npc": "mira", "delta": {"aff": -30, "trust": -30}, "memory": "소탕령을 밀어붙였다", "tag": "law"}, {"type": "news", "text": "뒷골목 소탕령 발동. 미라의 가게 앞에 경비병이 서 있다."}]}}}
save('politics.json', pol)

b = load('balance.json')
b['counter_labels'].update({"elections_won": "선거 승리", "bills_passed": "통과시킨 법안"})
b['crimes']['bribery'] = {"name": "뇌물 공여", "bounty": 40, "infamy": 5, "rep": 6, "severity": 2}
save('balance.json', b)

ev = load('events.json')
ev += [
 {"id": "e_mayor_retires", "when": {"day_above": 27, "faction_above": {"council": 50}, "counter_above": {"bills_total": 5}},
  "do": [{"type": "news", "text": "늙은 시장이 은퇴를 선언했다. 의회가 후임을 논의한다. 오딜 의원이 야심을 숨기지 않는다."}, {"type": "fact", "fact": "vacancy_mayor"},
         {"type": "npc", "npc": "odil", "delta": {"aff": -10}, "memory": "시장 자리를 놓고 다툴 경쟁자", "tag": "rival"}]},
 {"id": "e_scandal", "when": {"counter_above": {"corruption": 3}},
  "do": [{"type": "news", "text": "의원 매수 스캔들! 뇌물 장부가 광장에 나붙었다."}, {"type": "faction", "faction": "council", "delta": -15}, {"type": "faction", "faction": "citizens", "delta": -10}, {"type": "fact", "fact": "scandal"}]}]
save('events.json', ev)
print('ok')
