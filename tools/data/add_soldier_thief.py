"""One-time data patch: soldier + thief professions, bandit monster, guard uniform, consequence rules."""
import json, os
D = os.path.join(os.path.dirname(__file__), '..', '..', 'data')
def load(n): return json.load(open(os.path.join(D, n), encoding='utf-8'))
def save(n, o): json.dump(o, open(os.path.join(D, n), 'w', encoding='utf-8'), ensure_ascii=False, indent=1)

pr = load('professions.json')
pr['soldier'] = {
 "name": "군인", "desc": "경비대 입대 → 순찰·야간 경계 → 승진. 법을 지키는 자가 법을 어기면 제명된다.",
 "registrar": "bern", "fee": 0, "reg_req": {"not_wanted": True, "infamy_below": 20, "stat": {"str": 5}},
 "gift": "armor_guard",
 "ranks": [
  {"name": "신병"},
  {"name": "경비병", "req": {"level": 10, "count": {"patrols": 3}, "rep": {"guards": 10}}, "fame": 2},
  {"name": "분대장", "req": {"level": 28, "count": {"patrols": 8, "arrests": 4}, "rep": {"guards": 30}, "trust": {"bern": 20}}, "fame": 5},
  {"name": "부대장", "req": {"level": 50, "count": {"arrests": 12}, "rep": {"guards": 55, "council": 15}}, "fame": 9},
  {"name": "경비대장", "req": {"level": 80, "rep": {"guards": 80}, "vacancy": "captain"}, "fame": 16}]}
pr['thief'] = {
 "name": "도적", "desc": "미라의 도둑 길드. 의뢰받은 물건을 털고, 소매치기하고, 들키지 않는 법을 익힌다.",
 "registrar": "mira", "fee": 20, "reg_req": {"rep": {"underworld": 5}, "not_soldier_known": True},
 "ranks": [
  {"name": "끄나풀"},
  {"name": "좀도둑", "req": {"level": 10, "count": {"heists": 2}}, "fame": 0},
  {"name": "도둑", "req": {"level": 28, "count": {"heists": 6, "pickpockets": 5}, "rep": {"underworld": 30}}, "fame": 0},
  {"name": "그림자", "req": {"level": 50, "count": {"heists": 14}, "rep": {"underworld": 55}, "trust": {"mira": 30}}, "fame": 0},
  {"name": "길드 두목", "req": {"level": 80, "rep": {"underworld": 85}, "vacancy": "guildmaster"}, "fame": 0}]}
save('professions.json', pr)

it = load('items.json')
it['armor_guard'] = {"name": "경비대 제복", "type": "armor", "price": 0, "weight": 8, "armor": {"def": 3, "outfit": "guard"},
  "desc": "룬하임 경비대의 제복. 시민들이 믿고, 범죄자들은 피한다.", "no_sell": True, "uniform": True}
it['heist_goods'] = {"name": "의뢰품 꾸러미", "type": "misc", "price": 0, "weight": 1, "desc": "미라에게 가져가야 할 물건. 경비대에 걸리면 끝이다."}
save('items.json', it)

mo = load('monsters.json')
mo['bandit'] = {"name": "밤도적", "sheet": "humanoid", "look": {"body": "human", "outfit": "outlaw", "hair": "hood"},
  "weapon": "w_dagger", "size": 32, "hp": 38, "dmg": 9, "speed": 62, "ai": "fighter", "aggro": 150, "reach": 20,
  "windup": 0.45, "cool": 1.0, "xp": 0, "loot": [["coin_pouch", 1, 0.6], ["dagger", 1, 0.15]], "danger_drop": 0.0, "flee_hp": 0.2, "human": True}
save('monsters.json', mo)

b = load('balance.json')
b['counter_labels'].update({"patrols": "순찰 완수", "arrests": "도적 제압", "heists": "의뢰 털이", "pickpockets": "소매치기"})
b['crimes']['pickpocket'] = {"name": "소매치기", "bounty": 25, "infamy": 2, "rep": 3, "severity": 1}
b['duty'] = {
 "patrol_points": ["north_gate", "market", "east_road", "riverside", "south_road", "west_road", "well", "guild_front"],
 "patrol_len": 3, "patrol_minutes": 300, "patrol_pay": 12, "patrol_pay_per_rank": 5,
 "watch_spots": ["alley", "riverside", "market", "south_road"], "watch_pay": 25, "watch_bandits": 2,
 "heist_targets": [
   {"area": "shop", "owner": "solveig", "name": "솔베이그 잡화점 금고"},
   {"area": "smithy", "owner": "brun", "name": "브룬 대장간 보관함"},
   {"area": "library", "owner": "astrid", "name": "도서관 희귀본 서가"},
   {"area": "townhall", "owner": "odil", "name": "시청 기록 보관함"}],
 "heist_pay": 45, "heist_pay_per_rank": 15, "heist_days": 2,
 "suspicion_per_heist": 30, "suspicion_per_pp": 10, "suspicion_decay": 5,
 "pp_base": 0.35, "pp_per_level": 0.006, "pp_per_dex": 0.03, "pp_day_penalty": 0.15, "pp_guard_penalty": 0.4,
 "stealth_cert_per_level": 0.004, "raid_jail_days": 10}
save('balance.json', b)

ev = load('events.json')
ev += [
 {"id": "e_theft_wave", "when": {"counter_above": {"thefts_total": 4}},
  "do": [{"type": "news", "text": "연쇄 절도 사건! 상인들이 문단속을 강화하고 물건값을 올렸다. 경비대가 야간 경계를 늘린다."},
         {"type": "price", "tag": "theft_wave", "mul": 1.1}, {"type": "fact", "fact": "watch_doubled"},
         {"type": "faction", "faction": "council", "delta": -3}]},
 {"id": "e_streets_safe", "when": {"counter_above": {"bandits_caught": 5}},
  "do": [{"type": "news", "text": "밤거리가 안전해졌다는 말이 돈다. 상인들이 경비대에 감사의 뜻을 전했다."},
         {"type": "faction", "faction": "citizens", "delta": 6}, {"type": "unfact", "fact": "watch_doubled"},
         {"type": "price", "tag": "theft_wave", "mul": 1.0}, {"type": "fame", "delta": 3, "tag": "hero"}]},
 {"id": "e_guild_grows", "when": {"counter_above": {"heists_total": 6}, "not_fact": "guild_raided"},
  "do": [{"type": "news", "text": "뒷골목의 손이 시청 기록보관소까지 닿았다는 소문. 의회가 경비대 예산 증액을 논의한다."},
         {"type": "faction", "faction": "council", "delta": -5}, {"type": "faction", "faction": "underworld", "delta": 5}]},
 {"id": "e_guild_raided", "when": {"fact": "guild_raided"},
  "do": [{"type": "news", "text": "경비대가 뒷골목 도둑 길드를 급습했다! 장물아비 미라가 투옥되었다."},
         {"type": "faction", "faction": "council", "delta": 8}, {"type": "faction", "faction": "citizens", "delta": 5},
         {"type": "price", "tag": "theft_wave", "mul": 1.0}]},
 {"id": "e_guild_revenge", "when": {"all_facts": ["guild_raided", "informant_known"], "day_above": 0},
  "do": [{"type": "news", "text": "뒷골목에 '밀고자에게 칼을'이라는 낙서가 나붙었다."}, {"type": "fact", "fact": "revenge_pending"}]}]
save('events.json', ev)
print('ok')
