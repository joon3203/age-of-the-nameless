"""Town layout v2: dense rows of two-storey buildings along streets, sized for the v2 building art.
Rows face south onto their street: A (doors y=77), B (y=98), C (y=111). Plaza in the middle."""
import json, os
P = os.path.join(os.path.dirname(__file__), '..', '..', 'data', 'world.json')
w = json.load(open(P, encoding='utf-8'))
names = {b['id']: b for b in w['buildings']}
def B(id_, sprite, x, y, interior='', name=None, **kw):
    d = {'id': id_, 'sprite': sprite, 'x': x, 'y': y, 'interior': interior, 'name': name or names.get(id_, {}).get('name', '')}
    d.update(kw); return d
w['buildings'] = [
 # row A (y=76): civic north side of the plaza
 B('mage', 'mage_school', 60, 76, 'mage'),
 B('house6', 'house6', 70, 76, name='레기나의 저택'),
 B('jail', 'jail', 78, 76, 'jail'),
 B('townhall', 'townhall', 92, 76, 'townhall'),
 B('university', 'university', 109, 76, 'university'),
 B('library', 'library', 124, 76, 'library'),
 B('house7', 'house7', 133, 76, name='강변 집'),
 # row B (y=97): commerce
 B('house8', 'house8', 47, 94, name='목수의 집'),
 B('inn', 'inn', 59, 94, 'inn'),
 B('house1', 'house1', 70, 94),
 B('house2', 'house2', 77, 94),
 B('shop', 'shop', 108, 94, 'shop'),
 B('smithy', 'smithy', 118, 94, 'smithy'),
 B('house3', 'house3', 127, 94),
 B('house9', 'house4', 134, 94, name='어부의 집'),
 # row C (y=110): guild, temple, homes
 B('house4', 'house4', 63, 109),
 B('guild', 'guild', 73, 109, 'guild'),
 B('house5', 'house5', 84, 109),
 B('temple', 'temple', 100, 109, 'temple'),
 B('house10', 'house2', 110, 109, name='과부의 집'),
 B('house11', 'house8', 118, 109, name='상인 조합'),
 B('house_player', 'house_player', 127, 109, 'house_player', buyable=True),
 B('farmhouse', 'farmhouse', 46, 123),
]
w['town'] = {'center': [92, 94], 'radii': [56, 40]}
w['plaza'] = [81, 77, 24, 18]
w['cobble_bounds'] = [38, 60, 106, 58]
w['paved'] = [[41, 76, 100, 37], [44, 62, 96, 14]]
w['roads'] = [
 {'pts': [[0, 86], [30, 84], [42, 79.5], [138, 79.5], [142, 84], [146, 85], [170, 78], [199, 74]], 'w': 1.7},   # main street (row A)
 {'pts': [[40, 95.5], [140, 95.5]], 'w': 1.3},                                          # row B street
 {'pts': [[56, 110.5], [136, 110.5]], 'w': 1.3},                                        # row C street
 {'pts': [[84, 78], [84, 30], [86, 14], [80, 0]], 'w': 1.5},                            # north gate road
 {'pts': [[92, 80], [92, 148]], 'w': 1.6},                                              # south road
 {'pts': [[138, 79], [138, 111]], 'w': 1.1},                                            # river lane
 {'pts': [[42, 80], [42, 96], [56, 110.5]], 'w': 1.1},                                  # west lane
 {'pts': [[60, 111], [52, 118], [48, 122]], 'w': 1.2},                                  # farm track
]
w['zones'] = [z if z['id'] != 'town' else dict(z, rect=[38, 60, 106, 62]) for z in w['zones']]
w['starts']['town'] = [92, 90]
w['anchors'] = {'well': [88, 85], 'market': [93, 90], 'plaza': [92, 86], 'north_gate': [84, 52], 'east_road': [134, 86],
                'south_road': [92, 124], 'west_road': [42, 86], 'alley': [137, 102], 'riverside': [143, 92],
                'farm_field': [48, 130], 'farm_house_front': [46, 124], 'guild_front': [73, 112], 'river_source': [143, 52], 'pond_bank': [36, 111]}
keep = [p for p in w['props'] if p[0] in ('hay', 'scarecrow', 'fence', 'ruin', 'nest', 'bush_berry', 'log', 'stump', 'rock2', 'rock_moss', 'rock1') or (p[0] == 'runestone' and p[1] < 40)]
town = []
town += [['well', 88, 83], ['statue', 97, 83], ['stall_red', 84, 88], ['stall_blue', 89, 91], ['stall_red', 96, 91], ['stall_blue', 101, 88],
         ['bench', 86, 86], ['bench', 99, 86], ['oak1', 82, 92], ['oak1', 103, 92], ['plant_pot', 90, 86], ['plant_pot', 95, 86],
         ['barrel', 102, 93], ['crate', 103, 93], ['crate', 82, 93], ['barrel', 83, 94], ['signpost', 85, 74], ['runestone', 106, 104]]
for x in range(46, 138, 9): town.append(['lamp', x, 81])
for x in range(48, 138, 11): town.append(['lamp', x, 97])
for x in range(60, 136, 12): town.append(['lamp', x, 112])
town += [['barrel', 66, 94], ['barrel', 67, 94], ['crate', 53, 94], ['plant_pot', 73, 95], ['plant_pot', 80, 95],
         ['crate', 113, 95], ['crate', 114, 95], ['barrel', 123, 95], ['barrel', 122, 95], ['plant_pot', 130, 95],
         ['plant_pot', 66, 110], ['plant_pot', 87, 110], ['plant_pot', 113, 110], ['barrel', 122, 110], ['plant_pot', 130, 110],
         ['plant_pot', 64, 77], ['plant_pot', 136, 77], ['bush_berry', 140, 80],
         ['board', 79, 111], ['dummy', 66, 114], ['dummy', 69, 115], ['target', 52, 82], ['target', 55, 82],
         ['signpost', 137, 85], ['signpost', 43, 88], ['signpost', 93, 46],
         ['oak1', 86, 63], ['oak1', 40, 92], ['oak1', 141, 106], ['oak1', 88, 117], ['bush1', 96, 115], ['bush_berry', 104, 115]]
w['props'] = town + keep
json.dump(w, open(P, 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
print('ok', len(w['props']))
