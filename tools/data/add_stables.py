"""v0.24 stable keepers in Runheim, Vespera and Verna Ford (the capital's is in add_aurelium.py). Idempotent.

Run:  python3 tools/data/add_stables.py
"""
import json, os
D = os.path.join(os.path.dirname(__file__), '..', '..', 'data')
def load(n): return json.load(open(os.path.join(D, n + '.json')))
def save(n, o): json.dump(o, open(os.path.join(D, n + '.json'), 'w'), ensure_ascii=False, indent=1)
npcs = load('npcs'); faces = load('portraits')
def keeper(id_, name, region, look, home, at, greet, lines, face):
    d = {"name": name, "race": "human", "job": "마굿간지기", "role": "stable", "faction": "citizens" if not region else ("ves_citizens" if region == "vespera" else "au_citizens"),
         "look": look, "home": home, "personality": "kind", "likes": ["carrot", "apple"], "dislikes": [], "wealth": 150,
         "schedule": [{"from": 6, "to": 20, "at": at}, {"from": 20, "to": 6, "at": "home"}], "desire": "좋은 주인을 만난 말을 보는 것", "values": "", "greet": greet, "lines": lines}
    if region: d["region"] = region
    npcs[id_] = d; faces[id_] = face
keeper("rolf", "마굿간지기 롤프", "", {"body": "human", "outfit": "hunter", "hair": "beard", "hair_color": "brown", "hat": "fur_hat"}, "rh_stable", "rh_stable_front",
       ["말 보러 왔소? 북방 말은 추위를 안 타오.", "조심, 그 녀석은 문다오."], ["말은 주인 냄새를 기억하오. 매일 빗질해 주시오.", "숲길에서 늑대를 만나면 말이 먼저 아오."], {"sex": "m", "eyes": "m_soft", "eye_color": "brown"})
keeper("ves_nina", "마굿간지기 니나", "vespera", {"body": "human2", "outfit": "sailor", "hair": "curly", "hair_color": "black"}, "ves_stable", "ves_stable_front",
       ["항구 도시에 말이라니 이상하죠? 그래도 가도는 길어요.", "어서 와요!"], ["조랑말은 언덕길에 강해요.", "바닷바람에 갈기가 뻣뻣해져요. 빗질이 필요하죠."], {"sex": "f", "eyes": "f_soft", "eye_color": "brown"})
keeper("au_brutus", "마부장 브루투스", "aurelia", {"body": "human", "outfit": "ranger_coat", "hair": "short", "hair_color": "gray"}, "au_stable", "au_stable_front",
       ["제국 전령마 혈통이 아직 남아 있소. 여기 말이오.", "역마차가 줄어서 말이 남아도오."], ["경주마는 빠르지만 숨이 짧소. 아껴 타시오.", "짐말 한 마리면 짐이 두 배요."], {"sex": "m", "eyes": "m_sharp", "eye_color": "gray"})
save('npcs', npcs); save('portraits', faces)
print('stable keepers: 3')
