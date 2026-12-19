import json,os
D=os.path.join(os.path.dirname(__file__),'..','..','data')
def w(name,obj): json.dump(obj,open(os.path.join(D,name+'.json'),'w'),ensure_ascii=False,indent=1)
world={
 "size":[200,150],"seed":4242,
 "town":{"center":[92,88],"radii":[46,34]},
 "plaza":[80,77,25,20],
 "roads":[
  {"pts":[[0,86],[60,86],[128,86],[146,85],[170,78],[199,74]],"w":1.6},
  {"pts":[[92,30],[92,86],[92,148]],"w":1.6},
  {"pts":[[92,30],[86,14],[80,0]],"w":1.3},
  {"pts":[[62,86],[56,80],[50,76]],"w":1.3},
  {"pts":[[60,104],[128,104]],"w":1.4},
  {"pts":[[70,104],[60,118],[48,125]],"w":1.3},
  {"pts":[[60,86],[40,70],[24,52],[18,40]],"w":1.2},
  {"pts":[[170,78],[178,60],[184,42]],"w":1.1},
  {"pts":[[113,86],[113,75]],"w":1.0},{"pts":[[126,86],[126,75]],"w":1.0},{"pts":[[78,86],[78,75]],"w":1.0},
  {"pts":[[108,104],[108,105]],"w":1.0},{"pts":[[84,104],[84,118]],"w":1.2}
 ],
 "cobble_bounds":[56,70,76,40],
 "river":{"pts":[[150,-3],[146,20],[152,45],[145,68],[146,85],[150,102],[141,125],[146,153]],"w":3.3,"bank":5.2},
 "ponds":[[30,116,5.5]],
 "bridges":[{"x":140,"y":84,"w":13,"h":3}],
 "farm":[[38,126,20,12]],
 "forest":{"clear_road":3,"town_margin":6,"dark_from_x":154},
 "buildings":[
  {"id":"townhall","sprite":"townhall","x":92,"y":74,"interior":"townhall","name":"시청"},
  {"id":"jail","sprite":"jail","x":79,"y":73,"interior":"jail","name":"경비대 초소"},
  {"id":"university","sprite":"university","x":113,"y":74,"interior":"university","name":"룬하임 대학"},
  {"id":"library","sprite":"library","x":126,"y":74,"interior":"library","name":"공공 도서관"},
  {"id":"inn","sprite":"inn","x":72,"y":85,"interior":"inn","name":"붉은 사슴 여관"},
  {"id":"shop","sprite":"shop","x":110,"y":85,"interior":"shop","name":"잡화점"},
  {"id":"smithy","sprite":"smithy","x":121,"y":85,"interior":"smithy","name":"대장간"},
  {"id":"guild","sprite":"guild","x":76,"y":103,"interior":"guild","name":"헌터 길드"},
  {"id":"temple","sprite":"temple","x":108,"y":103,"interior":"temple","name":"신전"},
  {"id":"mage","sprite":"mage_school","x":50,"y":75,"interior":"mage","name":"마법학교"},
  {"id":"house1","sprite":"house1","x":62,"y":85,"interior":"","name":"하랄드의 집"},
  {"id":"house2","sprite":"house5","x":99,"y":103,"interior":"","name":"솔베이그의 집"},
  {"id":"house3","sprite":"house2","x":119,"y":103,"interior":"","name":"학자의 집"},
  {"id":"house4","sprite":"house4","x":65,"y":103,"interior":"","name":"브룬의 집"},
  {"id":"house5","sprite":"house3","x":126,"y":103,"interior":"","name":"헌터 숙소"},
  {"id":"house_player","sprite":"house_player","x":78,"y":118,"interior":"house_player","name":"매물: 변두리 초가집","buyable":True},
  {"id":"farmhouse","sprite":"farmhouse","x":46,"y":123,"interior":"","name":"게이르의 농가"}
 ],
 "props":[
  ["well",86,82],["statue",98,82],["stall_red",84,93],["stall_blue",97,93],["board",71,107],["dummy",82,108],["dummy",84,109],["target",48,79],["target",53,80],
  ["lamp",81,78],["lamp",103,78],["lamp",81,95],["lamp",103,95],["lamp",66,87],["lamp",118,87],["lamp",92,100],["lamp",92,112],["lamp",58,80],["lamp",130,88],["lamp",72,105],["lamp",110,105],
  ["bench",88,79],["bench",95,79],["barrel",77,86],["barrel",78,86],["crate",116,86],["barrel",125,86],["crate",129,91],["crate",130,91],["barrel",131,92],["barrel",128,93],
  ["plant_pot",69,86],["plant_pot",75,86],["hay",44,131],["hay",56,135],["scarecrow",50,132],["fence",36,138],["fence",37,138],["fence",38,138],["fence",39,138],["fence",40,138],["fence",41,138],
  ["signpost",93,46],["signpost",137,85],["signpost",60,88],["runestone",104,114],["runestone",22,50],["ruin",180,40],["nest",168,22],["ruin",176,112],
  ["bush_berry",70,60],["bush_berry",40,100],["log",30,60],["stump",36,62],["rock2",110,40],["rock_moss",60,30],["rock1",120,52]
 ],
 "anchors":{"well":[87,84],"market":[91,95],"plaza":[92,89],"north_gate":[92,52],"east_road":[134,87],"south_road":[92,122],"west_road":[42,87],
   "alley":[129,94],"riverside":[139,98],"farm_field":[48,130],"farm_house_front":[46,124],"guild_front":[76,105]},
 "starts":{"town":[92,90],"elf_camp":[20,44],"gate":[3,86]},
 "elf_camp":{"center":[20,44],"r":5},
 "zones":[
  {"id":"town","rect":[48,62,90,64],"safe":True},
  {"id":"elf_camp","rect":[12,36,16,16],"safe":True},
  {"id":"farmland","rect":[24,108,48,42]},
  {"id":"north_woods","rect":[30,0,118,58]},
  {"id":"west_woods","rect":[0,58,48,50]},
  {"id":"dark_forest","rect":[153,0,47,150]},
  {"id":"south_woods","rect":[72,126,80,24]}
 ],
 "spawners":[
  {"zone":"farmland","pos":[60,140],"mon":"slime","n":3,"r":4,"night_only":False},
  {"zone":"farmland","pos":[30,132],"mon":"slime","n":2,"r":4},
  {"zone":"north_woods","pos":[80,36],"mon":"slime","n":3,"r":5},
  {"zone":"north_woods","pos":[110,28],"mon":"wolf","n":3,"r":4},
  {"zone":"north_woods","pos":[60,22],"mon":"wolf","n":2,"r":4},
  {"zone":"north_woods","pos":[128,48],"mon":"slime","n":3,"r":5},
  {"zone":"north_woods","pos":[96,12],"mon":"boar","n":1,"r":5},
  {"zone":"west_woods","pos":[22,80],"mon":"boar","n":2,"r":6},
  {"zone":"west_woods","pos":[30,98],"mon":"boar","n":1,"r":4},
  {"zone":"west_woods","pos":[12,64],"mon":"slime","n":3,"r":5},
  {"zone":"south_woods","pos":[118,138],"mon":"boar","n":2,"r":5},
  {"zone":"south_woods","pos":[100,140],"mon":"slime","n":3,"r":5},
  {"zone":"dark_forest","pos":[168,90],"mon":"goblin","n":3,"r":4},
  {"zone":"dark_forest","pos":[176,114],"mon":"goblin","n":3,"r":4},
  {"zone":"dark_forest","pos":[185,62],"mon":"wisp","n":2,"r":6},
  {"zone":"dark_forest","pos":[164,30],"mon":"wolf","n":3,"r":4},
  {"zone":"dark_forest","pos":[180,40],"mon":"slime_mut","n":2,"r":3},
  {"zone":"dark_forest","pos":[188,20],"mon":"wolf_mut","n":1,"r":2},
  {"zone":"dark_forest","pos":[172,136],"mon":"wisp","n":2,"r":5}
 ],
 "gather":[
  {"item":"herb","n":14,"zone":"north_woods","tag":"flora"},{"item":"herb","n":8,"zone":"west_woods","tag":"flora"},{"item":"glowcap","n":12,"zone":"dark_forest","tag":"flora"},{"item":"apple","n":6,"zone":"farmland","tag":"flora"}
 ]
}
w('world',world)
def P(n,x,y): return [n,x,y]
interiors={
 "inn":{"w":16,"h":11,"floor":[0,0],"floor_alt":[1,0],"wall":0,"light":[1.0,0.86,0.7],"props":[P("counter",2,4),P("fireplace",7,0),P("table",6,6),P("chair",5,6),P("chair",8,6),P("table",11,6),P("chair",10,6),P("chair",13,6),P("table",6,8),P("chair",5,8),P("barrel",0,2),P("barrel",0,3),P("bed",13,2),P("bed_blue",11,2),P("torch",4,0),P("torch",12,0),P("rug_red",8,8),P("plant_pot",15,9)],
   "anchors":{"inn_counter":[3,3],"inn_floor":[9,7],"inn_room":[12,5]},"use":[{"kind":"bed","x":13,"y":3,"fee":8,"owner":"harald"},{"kind":"bed","x":11,"y":3,"fee":8,"owner":"harald"},{"kind":"cook","x":8,"y":2}]},
 "shop":{"w":10,"h":8,"floor":[2,0],"floor_alt":[3,0],"wall":0,"light":[1.0,0.9,0.75],"props":[P("counter",3,3),P("bookshelf",0,0),P("bookshelf",7,0),P("chest",8,3),P("barrel",0,5),P("barrel",9,5),P("crate",1,5),P("plant_pot",1,2),P("torch",4,0)],
   "anchors":{"shop_counter":[4,2]},"use":[{"kind":"steal","x":8,"y":3,"owner":"solveig","loot":[["coin_pouch",1],["gem",1]]}]},
 "smithy":{"w":10,"h":8,"floor":[4,0],"floor_alt":[4,0],"wall":1,"light":[1.0,0.8,0.6],"props":[P("fireplace",1,0),P("anvil",4,3),P("barrel",8,2),P("crate",8,4),P("chest",6,2),P("torch",6,0)],
   "anchors":{"smithy_anvil":[5,5]},"use":[{"kind":"steal","x":6,"y":2,"owner":"brun","loot":[["sword_iron",1],["coin_pouch",1]]},{"kind":"cook","x":2,"y":2}]},
 "guild":{"w":12,"h":9,"floor":[2,0],"floor_alt":[3,0],"wall":2,"light":[1.0,0.86,0.7],"props":[P("counter",1,3),P("board",5,0),P("table",7,5),P("chair",6,5),P("chair",9,5),P("wall_banner",0,0),P("wall_banner",11,0),P("barrel",11,3),P("torch",9,0),P("rug_red",6,7)],
   "anchors":{"guild_desk":[2,2],"guild_floor":[8,7]},"use":[{"kind":"board","x":5,"y":2}]},
 "university":{"w":16,"h":10,"floor":[5,0],"floor_alt":[4,0],"wall":1,"light":[0.95,0.92,0.88],"props":[P("blackboard",6,0),P("desk",7,2),P("bookshelf",0,0),P("bookshelf",2,0),P("bookshelf",12,0),P("bookshelf",14,0),P("desk",13,4),
     P("chair",3,6),P("chair",5,6),P("chair",7,6),P("chair",9,6),P("chair",11,6),P("chair",3,8),P("chair",5,8),P("chair",9,8),P("chair",11,8),P("wall_banner",4,0),P("wall_banner",11,0)],
   "anchors":{"uni_podium":[8,4],"uni_desk":[14,6],"uni_seat":[9,7]},"use":[{"kind":"lecture","x":5,"y":7},{"kind":"podium","x":8,"y":3},{"kind":"research","x":14,"y":5}]},
 "library":{"w":14,"h":10,"floor":[0,0],"floor_alt":[1,0],"wall":1,"light":[1.0,0.9,0.75],"props":[P("bookshelf",0,0),P("bookshelf",2,0),P("bookshelf",10,0),P("bookshelf",12,0),P("bookshelf",0,4),P("bookshelf",12,4),P("counter",5,3),
     P("table",3,7),P("chair",2,7),P("chair",5,7),P("table",8,7),P("chair",7,7),P("chair",10,7),P("desk",11,7),P("rug_blue",5,5),P("torch",5,0),P("torch",8,0),P("plant_pot",13,9)],
   "anchors":{"library_counter":[6,2],"library_seat":[4,9],"library_desk":[12,9]},"use":[{"kind":"study","x":3,"y":8},{"kind":"study","x":9,"y":8},{"kind":"research","x":12,"y":8},{"kind":"steal","x":1,"y":5,"owner":"astrid","loot":[["book_fire",1]]}]},
 "mage":{"w":14,"h":11,"floor":[5,0],"floor_alt":[5,0],"wall":3,"light":[0.85,0.8,1.0],"props":[P("blackboard",1,0),P("runecircle",4,4),P("desk",11,2),P("bookshelf",8,0),P("cauldron",10,7),P("target",12,8),P("target",1,8),P("torch",6,0),P("torch",11,0),P("rug_purple",4,8),P("bed_blue",7,8)],
   "anchors":{"mage_lectern":[2,3],"mage_office":[12,4],"mage_circle":[7,6],"mage_quarters":[8,9]},"use":[{"kind":"runes","x":6,"y":5},{"kind":"exam_hall","x":12,"y":9}]},
 "temple":{"w":12,"h":11,"floor":[2,0],"floor_alt":[2,0],"wall":2,"light":[1.0,0.82,0.62],"props":[P("altar",4,1),P("bench",1,6),P("bench",7,6),P("bench",1,8),P("bench",7,8),P("torch",2,0),P("torch",9,0),P("bed_plain",10,3),P("rug_red",4,5)],
   "anchors":{"temple_altar":[5,4],"temple_rest":[10,5]},"use":[{"kind":"pray","x":5,"y":3}]},
 "townhall":{"w":14,"h":9,"floor":[4,0],"floor_alt":[5,0],"wall":4,"light":[0.95,0.9,0.85],"props":[P("counter",5,3),P("wall_banner",2,0),P("wall_banner",11,0),P("table",1,6),P("chair",0,6),P("chair",3,6),P("chest",12,3),P("bookshelf",8,0),P("rug_red",5,6),P("torch",5,0)],
   "anchors":{"hall_desk":[6,2]},"use":[{"kind":"steal","x":12,"y":3,"owner":"odil","loot":[["trophy",1],["coin_pouch",2]]}]},
 "jail":{"w":8,"h":7,"floor":[4,0],"floor_alt":[4,0],"wall":1,"light":[0.8,0.8,0.9],"props":[P("desk",0,2),P("bed_plain",6,2),P("torch",3,0)],"anchors":{"jail_desk":[1,4],"jail_cell":[6,5]},"use":[]},
 "house_player":{"w":9,"h":7,"floor":[0,0],"floor_alt":[1,0],"wall":0,"light":[1.0,0.9,0.75],"props":[P("torch",4,0)],"anchors":{},"use":[],"player_home":True}
}
w('interiors',interiors)
print('ok')
