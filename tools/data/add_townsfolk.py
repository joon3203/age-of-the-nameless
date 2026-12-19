"""One-time data patch: 12 townsfolk who walk routes by day so the dense town feels inhabited."""
import json, os, random
P = os.path.join(os.path.dirname(__file__), '..', '..', 'data', 'npcs.json')
n = json.load(open(P, encoding='utf-8'))
rnd = random.Random(7)
folk = [('hakon', '짐꾼 하콘', 'human', 'tunic_gray', 'short', 'brown', 'weary', 'house8'),
        ('ylva', '빨래꾼 윌바', 'human2', 'dress_blue', 'bun', 'black', 'jovial', 'house10'),
        ('ragnhild', '노파 라그닐', 'human', 'dress_green', 'bun', 'gray', 'curious', 'house10'),
        ('sten', '어부 스텐', 'human', 'tunic_green', 'beard', 'blond', 'gruff', 'house9'),
        ('liv', '행상 리브', 'human', 'tunic_red', 'long', 'red', 'shrewd', 'house11'),
        ('orm', '수습 목수 오름', 'human2', 'apron', 'spiky', 'black', 'competitive', 'house8'),
        ('frida', '하녀 프리다', 'human', 'dress_red', 'bob', 'brown', 'quiet', 'house6'),
        ('eyvind', '음유시인 에이빈', 'elf', 'noble', 'long', 'blond', 'jovial', 'inn'),
        ('gunnar', '물지게꾼 군나르', 'dwarf', 'smith', 'beard', 'red', 'gruff', 'house9'),
        ('tove', '순례자 토베', 'human', 'robe_student', 'hood', 'brown', 'devout', 'temple'),
        ('bjarke', '경비 견습 비야르케', 'human2', 'leather', 'short', 'black', 'dutiful', 'jail'),
        ('signe', '꽃 파는 시그네', 'human', 'dress_green', 'long', 'blond', 'kind', 'house7')]
routes = [['plaza', 'market', 'door_shop', 'well', 'door_inn'], ['well', 'riverside', 'door_house10', 'market'],
          ['plaza', 'door_temple', 'well'], ['riverside', 'east_road', 'market', 'riverside'],
          ['market', 'door_shop', 'door_smithy', 'plaza', 'door_inn'], ['door_house8', 'door_smithy', 'door_guild', 'plaza'],
          ['door_house6', 'market', 'door_townhall', 'well'], ['door_inn', 'plaza', 'market', 'door_temple'],
          ['well', 'door_inn', 'door_smithy', 'riverside', 'well'], ['door_temple', 'plaza', 'door_library', 'door_temple'],
          ['door_jail', 'plaza', 'west_road', 'door_jail', 'east_road'], ['plaza', 'market', 'door_university', 'plaza']]
for (id_, name, race, outfit, hair, hc, pers, home), route in zip(folk, routes):
    n[id_] = {"name": name, "race": race if race != 'human2' else 'human', "job": name.split(' ')[0], "role": "citizen", "faction": "citizens",
              "look": {"body": race, "outfit": outfit, "hair": hair, "hair_color": hc}, "home": home, "personality": pers,
              "likes": rnd.sample(["apple", "bread", "flower", "ale", "stew", "herb"], 2), "dislikes": [], "wealth": rnd.randint(8, 60),
              "patrol": route, "schedule": [{"from": 7, "to": 20, "at": "patrol"}, {"from": 20, "to": 7, "at": "home"}], "extra": True}
json.dump(n, open(P, 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
print('ok', len(n))
