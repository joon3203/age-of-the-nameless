"""One-time data patch: romance (dates, topics, confession/proposal rules), ring & home meal items."""
import json, os
D = os.path.join(os.path.dirname(__file__), '..', '..', 'data')
def load(n): return json.load(open(os.path.join(D, n), encoding='utf-8'))
def save(n, o): json.dump(o, open(os.path.join(D, n), 'w', encoding='utf-8'), ensure_ascii=False, indent=1)

ro = {
 "date_min_aff": 30,
 "confess": {"aff": 65, "trust": 35, "dates": 3},
 "propose": {"aff": 85, "trust": 55, "dates": 6, "days_as_lover": 3, "item": "ring", "house": True},
 "wedding_fee": 50, "neglect_days": 3, "neglect_aff": -4, "cheat_trust": -15, "cheat_aff": -10,
 "topics": {
  "adventure": "검은 숲 너머에서 겪은 모험",
  "books": "도서관에서 읽은 오래된 책",
  "ambition": "언젠가 이루고 싶은 큰 꿈",
  "home": "따뜻한 집과 소박한 저녁",
  "nature": "강가의 새와 숲의 계절",
  "magic": "룬과 마법의 신비",
  "money": "돈 버는 요령",
  "faith": "세계수와 신들의 뜻"},
 "dates": {
  "walk":   {"name": "강가 산책", "at": "riverside", "cost": 0, "minutes": 90, "aff": 4, "hours": [6, 21]},
  "dinner": {"name": "여관에서 저녁 식사", "at": "inn", "cost": 15, "minutes": 120, "aff": 7, "hours": [17, 23], "food": 20},
  "stars":  {"name": "광장에서 별 보기", "at": "plaza", "cost": 0, "minutes": 90, "aff": 6, "night": True}},
 "npcs": {
  "inga":   {"loves": ["adventure", "nature"], "hates": ["money"], "faction": "citizens",
             "confess_yes": "\"...사실 나도 당신이 오기만 기다렸어. 바보.\"", "proposal_yes": "\"마을 밖 세상... 당신이랑이면 집도 세상이야.\""},
  "sigrid": {"loves": ["adventure", "ambition"], "hates": ["home"], "faction": "guild",
             "confess_yes": "\"좋아. 대신 나보다 먼저 죽지 마.\"", "proposal_yes": "\"S급이 되든 말든, 등은 당신한테 맡길게.\""},
  "astrid": {"loves": ["books", "home"], "hates": ["adventure"], "faction": "university",
             "confess_yes": "\"...책갈피처럼, 당신 옆에 끼워 두고 싶었어요.\"", "proposal_yes": "\"네. 우리 집에 서가를 하나 놓아도 될까요?\""},
  "roan":   {"loves": ["ambition", "books"], "hates": ["faith"], "faction": "university",
             "confess_yes": "\"내가 졌어. 이번만은 기분 좋게.\"", "proposal_yes": "\"평생 라이벌이자... 평생 짝이라니, 최고잖아.\""},
  "kael":   {"loves": ["magic", "home"], "hates": ["money"], "faction": "mages",
             "confess_yes": "\"평민 마법사 둘이라... 좋은 이야기가 되겠네요.\"", "proposal_yes": "\"작은 룬 하나를 반지에 새겨 둘게요.\""}}}
save('romance.json', ro)

n = load('npcs.json'); n['kael']['romance'] = True; save('npcs.json', n)
it = load('items.json')
it['ring'] = {"name": "은반지", "type": "misc", "price": 120, "weight": 0.1, "desc": "청혼에 쓰는 반지. 브룬이 만든다."}
it['home_meal'] = {"name": "배우자의 도시락", "type": "food", "price": 0, "weight": 0.4, "use": {"food_h": 24, "water_h": 6, "hp": 15}, "desc": "아침에 식탁 위에 놓여 있었다. 따뜻하다.", "no_sell": True}
it['love_letter'] = {"name": "연애편지", "type": "misc", "price": 0, "weight": 0, "desc": "누군가 문틈에 끼워 둔 편지.", "no_sell": True}
save('items.json', it)
sh = load('shops.json')
print({k: list(v.keys())[:5] for k, v in sh.items()}.get('brun'))
sh['brun']['stock'].append('ring') if 'ring' not in sh['brun']['stock'] else None
save('shops.json', sh)
