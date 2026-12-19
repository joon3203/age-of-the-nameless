"""One-time data patch: 8 core NPCs (inn, farm, university, guild, guards, underworld, temple, council) + case data."""
import json, os
D = os.path.join(os.path.dirname(__file__), '..', '..', 'data')
def load(n): return json.load(open(os.path.join(D, n), encoding='utf-8'))
def save(n, o): json.dump(o, open(os.path.join(D, n), 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
n = load('npcs.json')
core = {
 'harald':   dict(desire="여관을 룬하임 최고의 쉼터로 만드는 것", problem="화덕이 다시 갈라졌다. 브룬이 엉터리로 고친 탓이라고 믿는다.", values="손님 대접, 평화",
                  likes_act="요리, 노래 듣기", hates_act="싸움, 음식 낭비", friends=["sten", "torbjorn", "farmer"], rivals=["brun"], invite="meal"),
 'farmer':   dict(desire="딸에게 빚 없는 밭을 물려주는 것", problem="솔베이그에게 씨앗 값 120G를 빚졌다. 기한 안에 못 갚으면 밭을 넘겨야 한다.", values="성실, 체면",
                  likes_act="밭일, 여관에서 한 잔", hates_act="거짓말, 게으름", friends=["harald", "sten"], rivals=["solveig"], invite="farm"),
 'einar':    dict(desire="변이 현상의 법칙을 밝히는 것", problem="연구비가 끊길까 봐 늘 초조하다.", values="증거, 호기심",
                  likes_act="토론, 표본 관찰", hates_act="미신, 연구 방해", friends=["astrid", "kael"], rivals=["helga", "roan"], invite="meal"),
 'torbjorn': dict(desire="검은 숲을 다시 사람의 땅으로", problem="쓸 만한 헌터가 모자라다.", values="용기, 책임",
                  likes_act="사냥 이야기, 술", hates_act="비겁함, 의뢰 포기", friends=["harald", "sigrid"], rivals=["helga"], invite="meal"),
 'bern':     dict(desire="밤에도 문을 잠그지 않는 도시", problem="시장에서 밤마다 물건이 사라진다.", values="질서, 공정",
                  likes_act="순찰, 맥주", hates_act="거짓말, 뇌물", friends=["odil", "guard1"], rivals=["mira"], invite="meal"),
 'mira':     dict(desire="누구에게도 빚지지 않는 것", problem="빚진 놈들이 자꾸 도망친다.", values="계약, 침묵",
                  likes_act="카드놀이, 정보", hates_act="밀고, 공짜", friends=["liv"], rivals=["bern"], invite="meal"),
 'helga':    dict(desire="신들의 질서를 지키는 것", problem="신전의 세계수 펜던트가 사라졌다.", values="믿음, 자비",
                  likes_act="기도, 순례자 돌보기", hates_act="신성 모독, 도둑질", friends=["tove", "ragnhild"], rivals=["einar", "torbjorn"], invite="meal"),
 'odil':     dict(desire="룬하임의 수장이 되는 것", problem="의회에서 표가 모자라다.", values="질서, 야망",
                  likes_act="연설, 좋은 포도주", hates_act="무능, 추문", friends=["bern", "noble"], rivals=["harald"], invite="meal"),
}
for k, v in core.items():
    n[k].update({kk: vv for kk, vv in v.items() if kk not in ('friends', 'rivals')})
    n[k]['friends'] = v['friends']; n[k]['rivals'] = v['rivals']; n[k]['core'] = True
n['sten']['core'] = True; n['sten']['invite'] = 'fish'; n['sten']['problem'] = "아버지의 낡은 배가 강가에서 썩어 간다."
n['sten']['likes_act'] = "새벽 낚시"
n['orm'].update({"role": "carpenter", "desire": "자기 공방을 갖는 것", "problem": "미라에게 노름빚 40G가 있다.", "friends": ["hakon"], "rivals": []})
n['brun']['friends'] = ["gunnar", "sten"]; n['brun']['rivals'] = ["harald"]
n['solveig']['friends'] = ["liv", "odil"]; n['solveig']['rivals'] = ["farmer"]
n['kid']['friends'] = ["ylva"]
save('npcs.json', n)

cases = {
 "debt":    {"amount": 120, "days": 7, "work_shifts": 3, "negotiate_trust": 20, "negotiate_cha": 7, "start_day": 2},
 "dispute": {"start_day": 3, "days": 5, "split_cost": 15},
 "pendant": {"start_day": 2, "mira_pays": 60},
 "boat":    {"planks": 4, "plank_price": 5, "nails_price": 10, "work": 2, "orm_price": 80, "trust": 25},
 "thief":   {"start_day": 4, "watch_from": 22, "watch_to": 2, "reward": 30, "orm_debt": 40, "jail_days": 5}
}
save('cases.json', cases)
it = load('items.json')
it['plank'] = {"name": "널빤지", "type": "material", "price": 5, "weight": 2, "desc": "목수 오름이 판다. 배나 가구 수리에."}
it['nails'] = {"name": "쇠못 꾸러미", "type": "material", "price": 10, "weight": 0.5, "desc": "브룬의 대장간에서."}
it['pendant'] = {"name": "세계수 펜던트", "type": "valuable", "price": 60, "weight": 0.1, "no_sell": True, "desc": "신전의 성물. 까마귀가 물어 갔던 것."}
save('items.json', it)
w = load('world.json')
w['anchors'].update({"old_oak": [86, 64], "old_boat": [141, 99], "inn_hearth": [0, 0]})
save('world.json', w)
print('ok')
