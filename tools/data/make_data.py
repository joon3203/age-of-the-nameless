# One-time authoring helper: writes data/*.json. After this, the JSON files are the source of truth.
import json,os
D=os.path.join(os.path.dirname(__file__),'..','..','data')
def w(name,obj): json.dump(obj,open(os.path.join(D,name+'.json'),'w'),ensure_ascii=False,indent=1)

races={
 "human":{"name":"인간","desc":"어디서나 시작할 수 있고 학문 습득이 빠르다. 균형 잡힌 몸.","stats":{"str":5,"dex":5,"int":6,"wil":5,"cha":6,"con":5},
   "study_mul":1.25,"learn":{"scholar":1.2},"start":"town","rep":{},"npc_attitude":{}},
 "elf":{"name":"엘프","desc":"숲에서 태어났다. 마력과 마법 적성이 뛰어나지만 몸은 가늘다.","stats":{"str":3,"dex":7,"int":6,"wil":7,"cha":5,"con":4},
   "magic_mul":1.25,"learn":{"mage":1.3},"start":"elf_camp","rep":{"mages":5},"npc_attitude":{}},
 "dwarf":{"name":"드워프","desc":"강인한 근력과 체력, 근접전에 능하다. 룬하임 일부 주민은 드워프를 노골적으로 꺼린다.","stats":{"str":8,"dex":4,"int":5,"wil":5,"cha":3,"con":8},
   "melee_mul":1.2,"learn":{"hunter":1.15},"start":"gate","rep":{"citizens":-8,"council":-5},"npc_attitude":{"citizens":-8}}
}
w('races',races)

items={
 "sword_rust":{"name":"녹슨 검","type":"weapon","price":12,"weight":3,"weapon":{"dmg":5,"speed":1.0,"reach":22,"stamina":12,"sprite":"w_sword_rust"},"desc":"날이 무디다. 없는 것보단 낫다."},
 "dagger":{"name":"단검","type":"weapon","price":30,"weight":1,"weapon":{"dmg":5,"speed":1.45,"reach":17,"stamina":8,"sprite":"w_dagger"},"desc":"빠르고 조용하다."},
 "sword_iron":{"name":"철검","type":"weapon","price":70,"weight":3,"weapon":{"dmg":9,"speed":1.0,"reach":23,"stamina":12,"sprite":"w_sword_iron"},"desc":"브룬의 대장간에서 벼린 튼튼한 검."},
 "axe":{"name":"전투 도끼","type":"weapon","price":95,"weight":5,"weapon":{"dmg":14,"speed":0.75,"reach":21,"stamina":18,"sprite":"w_axe"},"desc":"묵직한 한 방. 드워프가 좋아한다."},
 "sword_steel":{"name":"강철 장검","type":"weapon","price":220,"weight":4,"weapon":{"dmg":15,"speed":1.0,"reach":26,"stamina":13,"sprite":"w_sword_steel"},"desc":"헌터 C급 이상에게만 판다."},
 "staff_oak":{"name":"참나무 지팡이","type":"weapon","price":45,"weight":2,"weapon":{"dmg":4,"speed":0.9,"reach":24,"stamina":10,"sprite":"w_staff_oak","spell_mul":1.2},"desc":"마법 위력 +20%."},
 "armor_rags":{"name":"누더기","type":"armor","price":1,"weight":1,"armor":{"def":0,"outfit":"rags"},"desc":"이름 없는 자의 옷."},
 "armor_tunic":{"name":"평민 튜닉","type":"armor","price":15,"weight":1,"armor":{"def":0.5,"outfit":"tunic_gray"},"desc":"단정하다. 사람들이 덜 경계한다."},
 "armor_leather":{"name":"가죽 갑옷","type":"armor","price":60,"weight":5,"armor":{"def":2,"outfit":"leather"},"desc":"헌터의 기본 장비."},
 "armor_hunter":{"name":"사냥꾼 망토","type":"armor","price":110,"weight":4,"armor":{"def":2.5,"outfit":"hunter"},"desc":"숲에서 눈에 덜 띈다."},
 "armor_chain":{"name":"사슬 갑옷","type":"armor","price":180,"weight":12,"armor":{"def":4,"outfit":"chain"},"desc":"무겁지만 든든하다."},
 "armor_robe":{"name":"마법사 로브","type":"armor","price":80,"weight":2,"armor":{"def":0.5,"outfit":"robe_mage","mana":10},"desc":"마법학교 공인 로브."},
 "armor_student":{"name":"대학 학생복","type":"armor","price":25,"weight":1,"armor":{"def":0,"outfit":"robe_student"},"desc":"룬하임 대학의 청색 학생복."},
 "armor_outlaw":{"name":"복면 망토","type":"armor","price":40,"weight":2,"armor":{"def":1,"outfit":"outlaw"},"disguise":True,"desc":"목격자가 얼굴을 알아보기 어렵다."},
 "bread":{"name":"호밀빵","type":"food","price":3,"weight":0.3,"use":{"food_h":10},"desc":"반나절은 버틴다."},
 "apple":{"name":"사과","type":"food","price":1,"weight":0.2,"use":{"food_h":3,"water_h":1},"desc":""},
 "meat":{"name":"날고기","type":"food","price":4,"weight":0.5,"use":{"food_h":5,"hp":-3},"desc":"익혀 먹는 게 좋다 (모닥불·벽난로)."},
 "meat_cooked":{"name":"구운 고기","type":"food","price":8,"weight":0.5,"use":{"food_h":16,"hp":8},"desc":"든든하다."},
 "stew":{"name":"여관 스튜","type":"food","price":6,"weight":0.5,"use":{"food_h":20,"water_h":4,"hp":5},"desc":"하랄드의 자랑."},
 "ale":{"name":"에일 맥주","type":"drink","price":3,"weight":0.5,"use":{"water_h":6,"st":10},"desc":""},
 "waterskin":{"name":"물주머니","type":"drink","price":4,"weight":1,"use":{"water_h":12},"desc":"강이나 우물에서 다시 채울 수 있다 (F)."},
 "potion_hp":{"name":"치유 물약","type":"potion","price":25,"weight":0.3,"use":{"hp":30},"desc":"체력 30 회복."},
 "potion_mp":{"name":"마력 물약","type":"potion","price":30,"weight":0.3,"use":{"mp":20},"desc":""},
 "potion_st":{"name":"활력 물약","type":"potion","price":15,"weight":0.3,"use":{"st":60},"desc":""},
 "bandage":{"name":"붕대와 부목","type":"potion","price":35,"weight":0.3,"use":{"heal_injury":True,"hp":5},"desc":"부상을 치료한다.","icon":"note"},
 "pelt_wolf":{"name":"늑대 가죽","type":"material","price":14,"weight":1.5,"desc":"헌터 길드나 상점에 판다."},
 "fang":{"name":"늑대 송곳니","type":"material","price":6,"weight":0.1,"desc":"늑대 사냥의 증거."},
 "pelt_boar":{"name":"멧돼지 가죽","type":"material","price":12,"weight":2,"desc":""},
 "tusk":{"name":"멧돼지 엄니","type":"material","price":9,"weight":0.3,"desc":""},
 "gel":{"name":"슬라임 젤","type":"material","price":3,"weight":0.2,"desc":"연금술 재료."},
 "gel_mut":{"name":"변이 젤","type":"material","price":30,"weight":0.2,"desc":"보랏빛으로 맥동한다. 학자와 마법사가 탐낸다."},
 "pelt_mut":{"name":"변이 늑대 가죽","type":"material","price":90,"weight":3,"desc":"정상적인 늑대의 것이 아니다. 연구 표본."},
 "goblin_ear":{"name":"고블린 귀","type":"material","price":8,"weight":0.1,"desc":"토벌 증명."},
 "crystal":{"name":"마력 결정","type":"material","price":40,"weight":0.3,"desc":"정령이 남긴 결정. 마법 실험에 쓰인다."},
 "herb":{"name":"달빛풀","type":"material","price":5,"weight":0.1,"desc":"숲에서 자란다. 연구 관찰 대상."},
 "glowcap":{"name":"빛버섯","type":"material","price":7,"weight":0.1,"desc":"검은 숲의 버섯. 먹으면 위험."},
 "gem":{"name":"홍옥","type":"valuable","price":60,"weight":0.1,"desc":""},
 "coin_pouch":{"name":"돈주머니","type":"valuable","price":25,"weight":0.3,"desc":""},
 "trophy":{"name":"은 성배","type":"valuable","price":120,"weight":1,"desc":"누군가의 가보."},
 "book_basic_magic":{"name":"기초 마법 입문","type":"book","price":20,"weight":1,"icon":"book_magic","book":{"hours":2,"rune":"arcane","spell":"arcane_bolt","prof":"mage","xp":3},"desc":"누구나 읽을 수 있는 마력 화살의 원리."},
 "book_fire":{"name":"불꽃 룬 해설","type":"book","price":90,"weight":1,"icon":"book_red","book":{"hours":3,"rune":"fire","prof":"mage","xp":4},"desc":"초급 마법사용."},
 "book_bestiary":{"name":"룬하임 동물지","type":"book","price":30,"weight":1,"icon":"book_old","book":{"hours":2,"prof":"hunter","xp":4,"notes":2},"desc":"몬스터의 습성."},
 "book_method":{"name":"자연철학 방법론","type":"book","price":40,"weight":1,"icon":"book","book":{"hours":3,"prof":"scholar","xp":5,"notes":3},"desc":"가설과 변인 통제."},
 "furn_bed":{"name":"침대 (가구)","type":"furniture","price":60,"weight":8,"icon":"furniture","desc":"집에 배치 가능."},
 "furn_table":{"name":"탁자 (가구)","type":"furniture","price":30,"weight":6,"icon":"furniture","desc":""},
 "furn_chair":{"name":"의자 (가구)","type":"furniture","price":10,"weight":3,"icon":"furniture","desc":""},
 "furn_shelf":{"name":"책장 (가구)","type":"furniture","price":45,"weight":8,"icon":"furniture","desc":"집에서 공부 가능."},
 "furn_rug":{"name":"양탄자 (가구)","type":"furniture","price":25,"weight":2,"icon":"furniture","desc":""},
 "furn_plant":{"name":"화분 (가구)","type":"furniture","price":8,"weight":1,"icon":"flower","desc":""},
 "furn_chest":{"name":"보관함 (가구)","type":"furniture","price":20,"weight":5,"icon":"furniture","desc":""},
 "furn_desk":{"name":"연구 책상 (가구)","type":"furniture","price":70,"weight":8,"icon":"furniture","desc":"집에서 연구 가능."},
 "seed":{"name":"순무 씨앗","type":"material","price":2,"weight":0.1,"desc":"(농사 시스템 예정)"},
}
w('items',items)

monsters={
 "slime":{"name":"슬라임","sheet":"mon_slime","size":32,"hp":14,"dmg":5,"speed":34,"ai":"hop","aggro":90,"reach":14,"windup":0.55,"cool":1.2,"xp":2,"loot":[["gel",1,1.0],["gel",1,0.4]],"danger_drop":0.05,"observe":"slime_behavior","weight":1},
 "slime_mut":{"name":"변이 슬라임","sheet":"mon_slime_mut","size":32,"hp":40,"dmg":10,"speed":42,"ai":"hop","aggro":120,"reach":16,"windup":0.45,"cool":1.0,"xp":8,"loot":[["gel_mut",1,1.0]],"danger_drop":0.2,"observe":"mutation","weight":1},
 "wolf":{"name":"숲늑대","sheet":"mon_wolf","size":32,"hp":26,"dmg":9,"speed":70,"ai":"lunge","aggro":130,"reach":48,"windup":0.5,"cool":1.6,"xp":5,"loot":[["pelt_wolf",1,0.9],["fang",1,1.0],["meat",1,0.6]],"danger_drop":0.12,"observe":"wolf_pack","pack":True},
 "boar":{"name":"멧돼지","sheet":"mon_boar","size":32,"hp":36,"dmg":13,"speed":56,"ai":"charge","aggro":80,"reach":90,"windup":0.8,"cool":2.2,"xp":5,"loot":[["pelt_boar",1,0.9],["tusk",1,0.8],["meat",2,0.9]],"danger_drop":0.1,"observe":"boar_diet","neutral":True},
 "goblin":{"name":"고블린","sheet":"humanoid","look":{"body":"goblin","outfit":"rags","hair":""},"weapon":"w_dagger","size":32,"hp":30,"dmg":8,"speed":60,"ai":"fighter","aggro":140,"reach":20,"windup":0.4,"cool":1.0,"xp":6,"loot":[["goblin_ear",1,1.0],["coin_pouch",1,0.3],["bread",1,0.3]],"danger_drop":0.15,"observe":"goblin_tools","flee_hp":0.25},
 "wisp":{"name":"떠도는 정령","sheet":"mon_wisp","size":32,"hp":18,"dmg":7,"speed":40,"ai":"caster","aggro":150,"reach":110,"windup":0.7,"cool":2.0,"xp":6,"loot":[["crystal",1,0.6]],"danger_drop":0.08,"observe":"wisp_mana","fly":True},
 "wolf_mut":{"name":"변이 늑대","sheet":"mon_wolf_mut","size":48,"hp":120,"dmg":18,"speed":78,"ai":"lunge","aggro":170,"reach":64,"windup":0.6,"cool":1.4,"xp":25,"loot":[["pelt_mut",1,1.0],["fang",2,1.0]],"danger_drop":1.5,"observe":"mutation","boss":True},
 "practice_wisp":{"name":"연습용 정령","sheet":"mon_wisp","size":32,"hp":6,"dmg":0,"speed":50,"ai":"drift","aggro":0,"reach":0,"windup":1,"cool":1,"xp":0,"loot":[],"danger_drop":0,"practice":True,"fly":True},
}
w('monsters',monsters)

def sch(*rows): return [{"from":a,"to":b,"at":c} for a,b,c in rows]
npcs={
 "harald":{"name":"하랄드","race":"human","job":"여관 주인","role":"inn","faction":"citizens","look":{"body":"human","outfit":"tunic_red","hair":"beard","hair_color":"brown"},
   "home":"house1","personality":"jovial","likes":["ale","meat_cooked"],"dislikes":["gel"],"wealth":300,
   "schedule":sch((6,23,"inn_counter"),(23,6,"home")),"family":{"daughter":"inga"},"desire":"여관을 룬하임 최고의 쉼터로 만드는 것"},
 "inga":{"name":"잉가","race":"human","job":"여관 일꾼","role":"citizen","faction":"citizens","look":{"body":"human","outfit":"dress_green","hair":"bun","hair_color":"blond"},
   "home":"house1","personality":"curious","likes":["flower","apple","book_bestiary"],"dislikes":["fang"],"wealth":20,
   "schedule":sch((7,9,"well"),(9,12,"inn_floor"),(12,14,"market"),(14,21,"inn_floor"),(21,7,"home")),"family":{"father":"harald"},"desire":"마을 밖 세상을 보는 것","romance":True},
 "brun":{"name":"브룬","race":"dwarf","job":"대장장이","role":"smith","faction":"citizens","look":{"body":"dwarf","outfit":"smith","hair":"bald_beard","hair_color":"red"},
   "home":"house4","personality":"gruff","likes":["iron_ore","ale","tusk"],"dislikes":["flower"],"wealth":400,
   "schedule":sch((6,19,"smithy_anvil"),(19,22,"inn_floor"),(22,6,"home")),"desire":"드워프도 길드 의원이 될 수 있다는 걸 증명하는 것"},
 "solveig":{"name":"솔베이그","race":"human","job":"잡화상","role":"shop","faction":"citizens","xenophobe":True,"look":{"body":"human","outfit":"apron","hair":"bob","hair_color":"red"},
   "home":"house2","personality":"shrewd","likes":["gem","coin_pouch"],"dislikes":["gel","meat"],"wealth":600,
   "schedule":sch((7,19,"shop_counter"),(19,21,"market"),(21,7,"home")),"desire":"돈, 그리고 안정"},
 "torbjorn":{"name":"토르비에른","race":"human","job":"헌터 길드장","role":"guild","faction":"guild","look":{"body":"human","outfit":"leather","hair":"beard","hair_color":"gray"},
   "home":"house5","personality":"stern","likes":["pelt_mut","ale","fang"],"dislikes":[],"wealth":500,
   "schedule":sch((7,20,"guild_desk"),(20,23,"inn_floor"),(23,7,"home")),"desire":"검은 숲을 다시 사람의 땅으로"},
 "sigrid":{"name":"시그리드","race":"human2","job":"B급 헌터","role":"hunter","faction":"guild","look":{"body":"human2","outfit":"hunter","hair":"long","hair_color":"red"},
   "home":"house5","personality":"proud","likes":["sword_iron","potion_hp","pelt_wolf"],"dislikes":["flower"],"wealth":150,
   "schedule":sch((6,9,"guild_floor"),(9,16,"north_gate"),(16,20,"guild_floor"),(20,23,"inn_floor"),(23,6,"home")),"desire":"S급 헌터","romance":True},
 "einar":{"name":"에이나르 교수","race":"human","job":"생물학 교수","role":"professor","faction":"university","look":{"body":"human","outfit":"robe_master","hair":"bald_beard","hair_color":"white"},
   "home":"house3","personality":"pedantic","likes":["pelt_mut","gel_mut","book_old"],"dislikes":["ale"],"wealth":350,
   "schedule":sch((8,12,"uni_podium"),(12,13,"inn_floor"),(13,18,"uni_desk"),(18,22,"library_desk"),(22,8,"home")),"desire":"변이 현상의 법칙을 밝히는 것"},
 "astrid":{"name":"아스트리드","race":"human","job":"사서","role":"librarian","faction":"university","look":{"body":"human","outfit":"robe_student","hair":"bun","hair_color":"silver"},
   "home":"house3","personality":"quiet","likes":["book_method","flower","herb"],"dislikes":["meat"],"wealth":80,
   "schedule":sch((7,21,"library_counter"),(21,7,"home")),"desire":"아무도 책을 훔치지 않는 것","romance":True},
 "roan":{"name":"로안","race":"human2","job":"대학생","role":"student","faction":"university","look":{"body":"human2","outfit":"robe_student","hair":"spiky","hair_color":"black"},
   "home":"inn","personality":"competitive","likes":["book_method","ale"],"dislikes":[],"wealth":15,
   "schedule":sch((8,12,"uni_seat"),(12,14,"market"),(14,19,"library_seat"),(19,23,"inn_floor"),(23,8,"home")),"desire":"너보다 먼저 학사가 되는 것","romance":True},
 "ilianel":{"name":"일리아넬","race":"elf","job":"마법학교 교장","role":"headmaster","faction":"mages","look":{"body":"elf","outfit":"robe_master","hair":"long","hair_color":"white"},
   "home":"mage","personality":"aloof","likes":["crystal","glowcap","gel_mut"],"dislikes":["axe"],"wealth":700,
   "schedule":sch((6,22,"mage_office"),(22,6,"home")),"desire":"마법이 과학의 하위 학문으로 취급되지 않게 하는 것"},
 "kael":{"name":"카엘","race":"human","job":"마법 교사","role":"teacher","faction":"mages","look":{"body":"human","outfit":"robe_mage","hair":"short","hair_color":"black"},
   "home":"mage","personality":"kind","likes":["crystal","potion_mp","stew"],"dislikes":[],"wealth":120,
   "schedule":sch((8,12,"mage_lectern"),(12,13,"market"),(13,18,"mage_circle"),(18,21,"inn_floor"),(21,8,"home")),"desire":"평민 출신 마법사를 길러내는 것"},
 "helga":{"name":"헬가 고위사제","race":"human","job":"고위사제","role":"priest","faction":"temple","look":{"body":"human","outfit":"robe_priest","hair":"long","hair_color":"gray"},
   "home":"temple","personality":"devout","likes":["herb","flower","bread"],"dislikes":["gel_mut","pelt_mut","crystal"],"wealth":200,
   "schedule":sch((5,21,"temple_altar"),(21,5,"home")),"desire":"신들의 질서를 지키는 것"},
 "odil":{"name":"오딜 의원","race":"human","job":"시의원·세무관","role":"clerk","faction":"council","xenophobe":True,"look":{"body":"human","outfit":"noble","hair":"short","hair_color":"blond"},
   "home":"house2","personality":"ambitious","likes":["gem","trophy","coin_pouch"],"dislikes":["gel","meat"],"wealth":1500,
   "schedule":sch((8,17,"hall_desk"),(17,20,"plaza"),(20,8,"home")),"desire":"룬하임의 수장이 되는 것"},
 "bern":{"name":"베른 경비대장","race":"human","job":"경비대장","role":"captain","faction":"guards","look":{"body":"human","outfit":"guard","hair":"short","hair_color":"brown"},
   "home":"jail","personality":"stern","likes":["ale","sword_iron"],"dislikes":["armor_outlaw"],"wealth":250,
   "schedule":sch((6,14,"plaza"),(14,22,"jail_desk"),(22,6,"home")),"guard":True,"desire":"질서"},
 "mira":{"name":"미라","race":"elf","job":"뒷골목 장물아비","role":"fence","faction":"underworld","look":{"body":"elf","outfit":"outlaw","hair":"bob","hair_color":"purple"},
   "home":"alley","personality":"sly","likes":["gem","trophy","dagger"],"dislikes":[],"wealth":300,
   "schedule":sch((10,4,"alley"),(4,10,"home")),"desire":"누구에게도 빚지지 않는 것"},
 "guard1":{"name":"경비병 울프","race":"human","job":"경비병","role":"guard","faction":"guards","look":{"body":"human","outfit":"guard","hair":"short","hair_color":"black"},
   "home":"jail","personality":"dutiful","likes":["ale"],"dislikes":[],"wealth":40,"guard":True,"patrol":["plaza","north_gate","market","east_road","plaza","south_road"],
   "schedule":sch((6,22,"patrol"),(22,6,"plaza"))},
 "guard2":{"name":"경비병 다그","race":"human2","job":"경비병","role":"guard","faction":"guards","look":{"body":"human2","outfit":"guard","hair":"short","hair_color":"brown"},
   "home":"jail","personality":"dutiful","likes":["ale"],"dislikes":[],"wealth":40,"guard":True,"patrol":["south_road","market","west_road","plaza","east_road"],
   "schedule":sch((14,6,"patrol"),(6,14,"jail_desk"))},
 "farmer":{"name":"농부 게이르","race":"human","job":"농부","role":"farmer","faction":"citizens","look":{"body":"human","outfit":"tunic_green","hair":"short","hair_color":"brown"},
   "home":"farmhouse","personality":"weary","likes":["bread","seed"],"dislikes":[],"wealth":60,
   "schedule":sch((5,12,"farm_field"),(12,13,"farm_house_front"),(13,19,"farm_field"),(19,22,"inn_floor"),(22,5,"home"))},
 "kid":{"name":"꼬마 피아","race":"human2","job":"아이","role":"citizen","faction":"citizens","look":{"body":"human2","outfit":"tunic_blue","hair":"bob","hair_color":"black"},
   "home":"house4","personality":"curious","likes":["apple","flower"],"dislikes":[],"wealth":2,
   "schedule":sch((8,12,"plaza"),(12,13,"market"),(13,18,"riverside"),(18,8,"home"))},
 "noble":{"name":"귀부인 레기나","race":"human","job":"후원가 귀족","role":"patron","faction":"council","look":{"body":"human","outfit":"dress_red","hair":"long","hair_color":"blond"},
   "home":"house2","personality":"vain","likes":["gem","trophy","book_method"],"dislikes":["meat","gel"],"wealth":3000,
   "schedule":sch((10,13,"market"),(13,16,"plaza"),(16,19,"library_seat"),(19,10,"home"))},
}
w('npcs',npcs)

professions={
 "hunter":{"name":"몬스터 헌터","desc":"의뢰 → 추적 → 전투 → 전리품 판매. 등급은 길드 심사로만 오른다.","registrar":"torbjorn","fee":10,
   "ranks":[{"name":"E급"},{"name":"D급","req":{"level":12,"gold":20,"count":{"hunter_contracts":3},"rep":{"guild":5}},"fame":3},
            {"name":"C급","req":{"level":28,"gold":60,"count":{"hunter_contracts":8,"exam_hunter_c":1},"rep":{"guild":20}},"fame":5},
            {"name":"B급","req":{"level":45,"gold":150,"count":{"hunter_contracts":16,"boss_kills":1},"rep":{"guild":40}},"fame":8},
            {"name":"A급","req":{"level":65,"gold":300,"count":{"hunter_contracts":30,"boss_kills":3},"rep":{"guild":60}},"fame":12},
            {"name":"S급","req":{"level":85,"gold":800,"count":{"boss_kills":6},"rep":{"guild":80},"vacancy":"hunter_s"},"fame":20}]},
 "mage":{"name":"마법사","desc":"수업 → 연습 → 룬 조합 → 실전 → 시험.","registrar":"ilianel","fee":40,
   "ranks":[{"name":"견습","tax_exempt":True},{"name":"초급 마법사","req":{"level":14,"gold":30,"count":{"lessons":3,"exam_mage_1":1}},"fame":3},
            {"name":"중급 마법사","req":{"level":32,"gold":80,"count":{"spells_found":3,"exam_mage_2":1},"trust":{"kael":20}},"fame":5},
            {"name":"상급 마법사","req":{"level":55,"gold":200,"count":{"spells_found":6},"rep":{"mages":40}},"fame":8},
            {"name":"아크메이지","req":{"level":75,"gold":500,"rep":{"mages":60},"trust":{"ilianel":40}},"fame":14},
            {"name":"그랜드마스터","req":{"level":95,"rep":{"mages":85},"vacancy":"grandmaster"},"fame":25}]},
 "scholar":{"name":"학자","desc":"자료 조사 → 가설 → 변인 실험 → 논문 → 발표·연구비.","registrar":"einar","fee":30,
   "ranks":[{"name":"학생","tax_exempt":True},{"name":"학사","req":{"level":15,"gold":20,"count":{"papers":2,"presented":1}},"fame":4},
            {"name":"석사","req":{"level":35,"gold":60,"count":{"papers":4,"presented":3},"trust":{"einar":25}},"fame":6},
            {"name":"박사","req":{"level":60,"gold":150,"count":{"papers":7,"presented":6},"rep":{"university":45}},"fame":10},
            {"name":"석학","req":{"level":85,"count":{"papers":12},"rep":{"university":75},"vacancy":"chair"},"fame":20}]},
}
w('professions',professions)

spells={"runes":{"arcane":{"name":"비전","color":"magic"},"fire":{"name":"불꽃","color":"fire"},"frost":{"name":"서리","color":"frost"},"wind":{"name":"바람","color":"wind"},
                 "bolt":{"name":"화살","form":True},"nova":{"name":"파동","form":True},"ward":{"name":"보호막","form":True}},
 "spells":{
  "arcane_bolt":{"name":"마력 화살","element":"arcane","form":"bolt","level":0,"cost":4,"dmg":7,"speed":200,"desc":"기초 마법. 누구나 배울 수 있다."},
  "fire_bolt":{"name":"화염구","element":"fire","form":"bolt","level":8,"cost":7,"dmg":12,"speed":170,"burn":3,"desc":"맞은 적이 불탄다."},
  "frost_bolt":{"name":"서리 화살","element":"frost","form":"bolt","level":10,"cost":6,"dmg":8,"speed":220,"slow":0.5,"desc":"적을 느리게 한다."},
  "wind_bolt":{"name":"돌풍","element":"wind","form":"bolt","level":12,"cost":5,"dmg":5,"speed":260,"knock":180,"desc":"적을 크게 밀어낸다."},
  "arcane_nova":{"name":"마력 파동","element":"arcane","form":"nova","level":14,"cost":12,"dmg":9,"radius":46,"desc":"주변 모든 적에게 피해."},
  "fire_nova":{"name":"화염 고리","element":"fire","form":"nova","level":24,"cost":18,"dmg":14,"radius":52,"burn":3,"desc":""},
  "frost_nova":{"name":"서리 폭발","element":"frost","form":"nova","level":20,"cost":15,"dmg":8,"radius":56,"slow":0.4,"desc":""},
  "wind_nova":{"name":"회오리","element":"wind","form":"nova","level":18,"cost":12,"dmg":4,"radius":60,"knock":260,"desc":""},
  "arcane_ward":{"name":"마력 보호막","element":"arcane","form":"ward","level":6,"cost":10,"absorb":20,"time":12,"desc":"피해 20 흡수."},
  "frost_ward":{"name":"서리 갑옷","element":"frost","form":"ward","level":22,"cost":14,"absorb":30,"time":15,"slow_attackers":True,"desc":""},
  "fire_ward":{"name":"불꽃 장막","element":"fire","form":"ward","level":26,"cost":16,"absorb":18,"time":12,"burn_attackers":True,"desc":""},
  "wind_ward":{"name":"바람걸음","element":"wind","form":"ward","level":16,"cost":10,"absorb":5,"time":10,"haste":1.35,"desc":"이동 속도 증가."}
 },
 "lessons":[{"rune":"frost","after":0},{"rune":"wind","after":1},{"rune":"fire","after":2}]
}
w('spells',spells)

contracts={
 "c_slime":{"name":"슬라임 퇴치","desc":"농장 근처 슬라임이 작물을 망친다.","target":"slime","need":4,"reward":16,"tier":0,"zone":"farmland","proof":"gel"},
 "c_slime2":{"name":"북쪽 숲 슬라임","desc":"북쪽 숲길을 막는 슬라임 무리.","target":"slime","need":6,"reward":22,"tier":0,"zone":"north_woods","proof":""},
 "c_boar":{"name":"멧돼지 사냥","desc":"서쪽 숲 멧돼지가 사람을 들이받았다.","target":"boar","need":2,"reward":30,"tier":0,"zone":"west_woods","proof":"tusk"},
 "c_wolf":{"name":"늑대 토벌","desc":"북쪽 숲 늑대 떼가 양을 물어갔다.","target":"wolf","need":3,"reward":45,"tier":1,"zone":"north_woods","proof":"fang"},
 "c_goblin":{"name":"고블린 정찰대","desc":"검은 숲 고블린이 다리 근처까지 나온다.","target":"goblin","need":3,"reward":60,"tier":1,"zone":"dark_forest","proof":"goblin_ear"},
 "c_wisp":{"name":"정령 채집","desc":"마법학교의 의뢰: 정령 결정이 필요하다.","target":"wisp","need":2,"reward":55,"tier":1,"zone":"dark_forest","proof":"crystal"},
 "c_mutant":{"name":"[특별] 변이 늑대","desc":"에이나르 교수의 발표 이후 길드가 변이 늑대에 현상금을 걸었다. 표본(가죽)을 가져와라.","target":"wolf_mut","need":1,"reward":200,"tier":1,"zone":"dark_forest","proof":"pelt_mut","special":True,"requires_fact":"mutation_known"},
 "c_goblin_raid":{"name":"[긴급] 고블린 습격","desc":"숲의 위험이 커지자 고블린이 농장을 습격했다.","target":"goblin","need":5,"reward":110,"tier":0,"zone":"farmland","proof":"","special":True},
 "c_exam_c":{"name":"[심사] C급 승급 시험","desc":"길드장의 승급 시험: 멧돼지 3마리를 사냥하라.","target":"boar","need":3,"reward":0,"tier":0,"zone":"west_woods","proof":"","special":True,"exam":"exam_hunter_c"},
}
w('contracts',contracts)

research={"field_tags":{"slime_behavior":"슬라임 행동","wolf_pack":"늑대 무리","boar_diet":"멧돼지 식성","goblin_tools":"고블린 도구","wisp_mana":"정령 마력","mutation":"변이 개체","flora":"숲 식생"},
 "topics":{
  "t_slime":{"name":"슬라임의 분열 조건","field":"생물학","paper":"슬라임 분열의 환경 조건에 관한 소고","trial_cost":1,"grant":30,"fame":2,
    "vars":[{"name":"습도","options":["건조","보통","습함","침수"]},{"name":"먹이","options":["썩은 잎","작물","고기","광물"]},{"name":"빛","options":["한낮","황혼","달빛","어둠"]}]},
  "t_math":{"name":"룬하임 셈법의 정리","field":"수학","paper":"세 항 순환 규칙의 증명","trial_cost":1,"grant":25,"fame":2,
    "vars":[{"name":"첫 항","options":["1","2","3","5"]},{"name":"연산","options":["덧셈","곱셈","제곱","역수"]},{"name":"순환","options":["2주기","3주기","4주기","무한"]}]},
  "t_wolf":{"name":"늑대 무리의 사냥 신호","field":"생물학","paper":"숲늑대 무리의 협동 사냥 신호 연구","trial_cost":1.5,"grant":45,"fame":3,"field_needed":{"wolf_pack":2},
    "vars":[{"name":"신호","options":["울음","꼬리","냄새","발구름"]},{"name":"대형","options":["일렬","포위","쐐기","산개"]},{"name":"시각","options":["새벽","낮","황혼","밤"]}]},
  "t_light":{"name":"마력광의 굴절","field":"물리학","paper":"마력광 굴절의 자연철학적 해석","trial_cost":1.5,"grant":50,"fame":3,"rank":0,
    "vars":[{"name":"매질","options":["물","수정","유리","공기"]},{"name":"각도","options":["15도","30도","45도","60도"]},{"name":"룬","options":["비전","불꽃","서리","바람"]}]},
  "t_mutation":{"name":"숲 생물의 변이 원인","field":"생물학","paper":"검은 숲 생물 변이의 원인 규명","trial_cost":2,"grant":120,"fame":8,"field_needed":{"mutation":1},"banned_by":"mutation_research_banned",
    "vars":[{"name":"먹이","options":["빛버섯","썩은 고기","달빛풀","정령 결정"]},{"name":"서식지","options":["강가","고목","폐허","동굴"]},{"name":"계절","options":["봄","여름","가을","겨울"]}]},
 }}
w('research',research)

shops={
 "solveig":{"name":"솔베이그 잡화점","buy_markup":1.0,"sell_markdown":0.45,"stock":["bread","apple","waterskin","potion_hp","potion_st","bandage","armor_tunic","book_bestiary","book_method","furn_chair","furn_table","furn_rug","furn_plant","furn_chest","furn_bed","furn_shelf","furn_desk","seed"],"buys":["material","valuable","food","book","weapon","armor","drink","potion","furniture"]},
 "brun":{"name":"브룬의 대장간","buy_markup":1.0,"sell_markdown":0.5,"stock":["dagger","sword_iron","axe","armor_leather","armor_chain","sword_steel"],"buys":["weapon","armor","material"],"rank_gate":{"sword_steel":["hunter",2]}},
 "harald":{"name":"붉은 사슴 여관","buy_markup":1.0,"sell_markdown":0.4,"stock":["stew","ale","bread","meat_cooked"],"buys":["meat","food"],"room":8},
 "torbjorn":{"name":"헌터 길드 매입소","buy_markup":1.1,"sell_markdown":0.7,"stock":["potion_hp","armor_hunter","book_bestiary"],"buys":["material"]},
 "ilianel":{"name":"마법학교 매점","buy_markup":1.0,"sell_markdown":0.6,"stock":["potion_mp","staff_oak","armor_robe","book_fire","book_basic_magic"],"buys":["crystal","glowcap","gel_mut","gel","herb"],"rank_gate":{"book_fire":["mage",0],"armor_robe":["mage",0]}},
 "astrid":{"name":"대학 서점","buy_markup":1.0,"sell_markdown":0.5,"stock":["book_method","book_bestiary","book_basic_magic","armor_student"],"buys":["book"]},
 "mira":{"name":"장물 거래","buy_markup":1.4,"sell_markdown":0.35,"stock":["armor_outlaw","dagger"],"buys":["valuable","material","weapon","armor","food","book"],"fence":True},
}
w('shops',shops)

balance={
 "real_minutes_per_day":20,"unspec_cap":15,"lock_at":30,"death_no_food_days":20,"death_no_water_days":10,
 "max_food_buffer_h":10,"max_water_buffer_h":10,
 "hunger_stages":[{"days":0.6,"name":"출출함","regen_mul":0.9},{"days":2,"name":"배고픔","regen_mul":0.7,"learn_mul":0.85},{"days":5,"name":"굶주림","regen_mul":0.5,"hp_mul":0.8,"learn_mul":0.6,"move_mul":0.9},{"days":12,"name":"아사 직전","regen_mul":0.3,"hp_mul":0.5,"learn_mul":0.3,"move_mul":0.75}],
 "thirst_stages":[{"days":0.4,"name":"목마름","regen_mul":0.85},{"days":1.5,"name":"갈증","regen_mul":0.6,"st_mul":0.85,"learn_mul":0.8},{"days":4,"name":"탈수","regen_mul":0.4,"hp_mul":0.75,"move_mul":0.85,"learn_mul":0.5},{"days":7,"name":"극심한 탈수","regen_mul":0.2,"hp_mul":0.5,"move_mul":0.7,"learn_mul":0.2}],
 "sleep_stages":[{"hours":18,"name":"피곤함","learn_mul":0.85,"regen_mul":0.9},{"hours":30,"name":"탈진","learn_mul":0.6,"regen_mul":0.6,"move_mul":0.9},{"hours":48,"name":"한계","learn_mul":0.3,"regen_mul":0.4,"hp_mul":0.8,"move_mul":0.8}],
 "injuries":{"deep_wound":{"name":"깊은 상처","hp_mul":0.8,"regen_mul":0.8},"fracture":{"name":"골절","move_mul":0.8,"st_mul":0.8}},
 "injury_threshold":0.4,"death_gold_loss":0.4,
 "factions":{"citizens":"시민","guild":"헌터 길드","university":"대학","mages":"마법학교","temple":"신전","council":"시의회","guards":"경비대","underworld":"뒷골목"},
 "crimes":{"theft":{"name":"절도","bounty":30,"infamy":3,"rep":4,"severity":1},"assault":{"name":"폭행","bounty":60,"infamy":6,"rep":8,"severity":2},"murder":{"name":"살인","bounty":300,"infamy":25,"rep":25,"severity":5},"trespass":{"name":"무단 침입","bounty":10,"infamy":1,"rep":2,"severity":1}},
 "identify_threshold":0.45,"bounty_settle_mul":1.25,"dwarf_court_bias":1.2,"dwarf_price_penalty":0.15,
 "tax_period_days":7,"tax_base":5,"tax_rate":0.1,"property_tax":8,"tax_warn_days":7,"tax_warrant_days":21,
 "board_size":4,"max_active_contracts":3,"danger_daily_growth":0.25,
 "counter_labels":{"hunter_contracts":"완료한 의뢰","exam_hunter_c":"C급 시험 통과","boss_kills":"강적 처치","lessons":"수업 이수","exam_mage_1":"초급 시험 통과","exam_mage_2":"중급 시험 통과","spells_found":"발견한 주문","papers":"논문","presented":"학회 발표"},
 "zones":{"town":{"name":"룬하임"},"north_woods":{"name":"북쪽 숲"},"west_woods":{"name":"서쪽 숲"},"farmland":{"name":"남서 농장"},"dark_forest":{"name":"검은 숲"},"elf_camp":{"name":"엘프 야영지"}},
 "start":{"gold":20,"items":{"bread":2,"waterskin":1,"armor_rags":1,"sword_rust":1},"equip":{"weapon":"sword_rust","armor":"armor_rags"},"quick":["bread","waterskin","",""]},
}
w('balance',balance)

events=[
 {"id":"e_first_hunt","when":{"counter_above":{"contracts_done":1}},"do":[{"type":"news","text":"길드 게시판: 새 얼굴이 의뢰를 해냈다는 소문이 돈다."},{"type":"npc","npc":"sigrid","delta":{"respect":5},"memory":"첫 의뢰를 해낸 신참","tag":"rookie"}]},
 {"id":"e_safe_forest","when":{"danger_below":1.5},"once":False,"do":[{"type":"fact","fact":"forest_safe"},{"type":"price","tag":"food","mul":0.85}]},
 {"id":"e_safe_news","when":{"fact":"forest_safe"},"do":[{"type":"news","text":"숲길이 안전해져 상인 마차가 늘었다. 식료품 값이 내렸다."},{"type":"faction","faction":"citizens","delta":5},{"type":"fame","delta":3,"tag":"hero"}]},
 {"id":"e_danger","when":{"danger_above":7},"do":[{"type":"news","text":"숲의 몬스터가 불어나 고블린이 농장을 습격했다! 길드가 긴급 의뢰를 냈다."},{"type":"contract","id":"c_goblin_raid"},{"type":"price","tag":"food","mul":1.3},{"type":"fact","fact":"raid_happened"}]},
 {"id":"e_mutant_seen","when":{"counter_above":{"kills_slime_mut":1}},"do":[{"type":"fact","fact":"mutation_seen"},{"type":"news","text":"보랏빛 슬라임 목격담이 퍼진다. 에이나르 교수가 관심을 보인다."},{"type":"npc","npc":"einar","delta":{"respect":5},"memory":"변이 개체를 처음 잡아 온 자","tag":"mutant"}]},
 {"id":"e_mutation_paper","when":{"fact":"published_t_mutation"},"do":[{"type":"fact","fact":"mutation_known"},{"type":"news","text":"대학 발표: '검은 숲 변이의 원인' — 길드가 변이 늑대 표본에 현상금을 걸었다."},{"type":"contract","id":"c_mutant"},{"type":"price","tag":"sell_pelt_mut","mul":1.6},{"type":"faction","faction":"university","delta":5}]},
 {"id":"e_temple_backlash","when":{"fact":"mutation_known","counter_above":{"kills_wolf_mut":1}},"do":[{"type":"news","text":"헬가 고위사제가 광장에서 설교했다: \"신들이 만든 짐승을 해부하는 자들에게 저주가 있으리라.\""},{"type":"faction","faction":"temple","delta":-10},{"type":"npc","npc":"helga","delta":{"aff":-12,"trust":-10},"memory":"변이 표본 사냥과 연구에 가담한 자","tag":"heretic"},{"type":"fact","fact":"temple_angry"}]},
 {"id":"e_council_ban","when":{"fact":"temple_angry","faction_below":{"temple":-5}},"do":[{"type":"news","text":"시의회가 신전의 압력에 굴복해 '변이 생물 연구 제한령'을 공포했다."},{"type":"fact","fact":"mutation_research_banned"},{"type":"npc","npc":"einar","delta":{"aff":-3},"memory":"함께 규제를 당한 동료","tag":"ban"}]},
 {"id":"e_ban_lift","when":{"fact":"mutation_research_banned","faction_above":{"council":15}},"do":[{"type":"unfact","fact":"mutation_research_banned"},{"type":"news","text":"오딜 의원의 발의로 변이 연구 제한령이 해제되었다. 신전은 분노했다."},{"type":"faction","faction":"temple","delta":-8},{"type":"faction","faction":"university","delta":10}]},
 {"id":"e_scholar_fame","when":{"tag_above":{"scholar":8}},"do":[{"type":"request","npc":"roan","topic":"debate"},{"type":"news","text":"대학가에 새 학자에 대한 소문이 돈다. 로안이 공개 토론을 벼르고 있다."}]},
 {"id":"e_scholar_patron","when":{"tag_above":{"scholar":14}},"do":[{"type":"request","npc":"noble","topic":"patron"}]},
 {"id":"e_hero_fame","when":{"tag_above":{"hero":10}},"do":[{"type":"request","npc":"farmer","topic":"plea"},{"type":"news","text":"사람들이 숲을 지키는 헌터의 이름을 부르기 시작했다."}]},
 {"id":"e_notorious","when":{"infamy_above":30},"do":[{"type":"news","text":"광장에 수배 전단이 나붙었다. 시민들이 낯선 자를 피한다."},{"type":"fact","fact":"posters"}]},
 {"id":"e_mage_known","when":{"tag_above":{"mage":6}},"do":[{"type":"npc","npc":"einar","delta":{"aff":-5},"memory":"마법 쪽 사람","tag":"rival_field"},{"type":"news","text":"에이나르 교수가 '마법은 미신의 잔재'라는 칼럼을 냈다. 마법학교는 술렁인다."}]},
 {"id":"e_house","when":{"fact":"owns_house"},"do":[{"type":"npc","npc":"inga","delta":{"aff":5},"memory":"이웃이 된 사람","tag":"neighbor"}]},
]
w('events',events)

furniture={"house_price":350,
 "starter":[{"id":"bed_plain","x":1,"y":3}],
 "items":{"bed_plain":{"item":"furn_bed","prop":"bed_plain","comfort":10,"bed":True},"table":{"item":"furn_table","prop":"table","comfort":4},
   "chair":{"item":"furn_chair","prop":"chair","comfort":2},"bookshelf":{"item":"furn_shelf","prop":"bookshelf","comfort":3,"study":True},
   "rug_red":{"item":"furn_rug","prop":"rug_red","comfort":4,"flat":True},"plant_pot":{"item":"furn_plant","prop":"plant_pot","comfort":2},
   "chest":{"item":"furn_chest","prop":"chest","comfort":1,"stash":True},"desk":{"item":"furn_desk","prop":"desk","comfort":2,"research":True}},
 "by_item":{"furn_bed":"bed_plain","furn_table":"table","furn_chair":"chair","furn_shelf":"bookshelf","furn_rug":"rug_red","furn_plant":"plant_pot","furn_chest":"chest","furn_desk":"desk"}}
w('furniture',furniture)
print('ok')
