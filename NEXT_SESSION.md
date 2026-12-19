# NEXT_SESSION — 바로 할 일

## 실행 방법
```
cd ~/Documents/AgeOfTheNameless
.tools/Godot.app/Contents/MacOS/Godot --path .           # 게임 실행
tools/run_tests.sh                                         # 헤드리스 테스트
.tools/Godot.app/Contents/MacOS/Godot --path . -- --shots --out=$PWD/shots   # 스크린샷
python3 tools/art/gen_world.py && python3 tools/art/gen_chars.py && python3 tools/art/gen_tiles.py  # 아트 재생성 후 --import
```
(.tools/ 는 git 제외. 없으면 Godot 4.7.2 macOS universal을 공식 GitHub 릴리스에서 받아 .tools/에 풀기)

## 배포 빌드 만들기
```
.tools/Godot.app/Contents/MacOS/Godot --headless --path . --export-release "macOS" export/mac/AgeOfTheNameless.app
.tools/Godot.app/Contents/MacOS/Godot --headless --path . --export-release "Windows Desktop" export/win/AgeOfTheNameless.exe
"export/mac/AgeOfTheNameless.app/Contents/MacOS/무명인의 시대 (Age of the Nameless)" --headless -- --autotest   # 빌드 안에서 테스트
```
(템플릿은 자체 포함 모드: `.tools/Godot.app/Contents/MacOS/._sc_` + `.tools/editor_data/export_templates/4.7.2.stable/`. 없으면 공식 릴리스의 `Godot_v4.7.2-stable_export_templates.tpz`를 받아 SHA512-SUMS.txt와 대조 후 압축 해제.)

## 배포는 반드시 `tools/release.sh`로
- 문법·데이터·전체 테스트·실행 오류 0·빌드 안 테스트를 통과해야 zip을 만든다. 전수 점검은 `Godot --headless --path . -- --autotest --only-soak`(로그에 SCRIPT ERROR가 없어야 한다).
- 중반 저장 만들기(개발용, 게임에 포함 안 됨): `Godot --path . -s tools/dev/make_midgame_save.gd -- --prof=hunter --slot=slot1`, 확인: `-s tools/dev/check_save.gd -- --slot=slot1`. 사용자의 원래 slot1은 `slot1_backup_원래저장.json`에 백업돼 있다.

## 0.26 최적화 — 남은 것
- 윈도우 빌드를 실제 윈도우 PC에서 돌려 보지 못했다. 돌려 볼 수 있으면 `AgeOfTheNameless.exe -- --bench --out=bench.txt`로 측정한다(특히 인텔 내장 그래픽 노트북).
- 서명: 맥은 ad-hoc, 윈도우는 서명하지 않았다. 처음 열 때 맥은 우클릭 → 열기, 윈도우는 SmartScreen에서 '추가 정보 → 실행'을 눌러야 한다. 제대로 서명하려면 유료 인증서(Apple Developer, 코드 서명 인증서)가 필요하다. 사람이 결정할 일이다.
- 성능 측정: 수직 동기화 상태에서는 맥이 화면 주사율에 묶인다. 순수 비용은 창이 가려졌을 때나 `--disable-vsync`로 잰다. Godot의 TIME_PROCESS 모니터는 1초 단위로 갱신되어 프레임별 CPU 시간으로는 믿을 수 없다(벤치의 'CPU' 열은 참고만).
- 룬하임은 노드가 2.6만 개(나무 스프라이트 1.5만)로 가장 무겁다. 더 줄이려면 나무를 MultiMesh로 바꾸거나 숲 지역을 블록 단위로 나눠 불러와야 한다.

## 0.25 말·수도 — 남은 것
- 말: 대각선 이동은 옆모습/앞뒤 중 가까운 쪽으로 보인다(8방향 그림 없음). 말 위에서 싸우기는 아직 없다(공격하면 내린다). 부른 말은 길찾기 대신 막히면 뒤에서 나타난다.
- 수도: 전차 경기장은 장식뿐(경주 없음). 봉인된 동문은 3막(카르둔) 훅. 장식용 공동주택 140여 채는 들어갈 수 없다. 강에 배는 없다.
- 데이터 순서: 수도 배치를 바꾸면 `build_aurelium.py` → `add_homes.py`. `add_aurelium.py`를 다시 돌렸다면 그 뒤의 add_stables → add_goods → add_homes → add_story → add_lore도 다시 돌린다(가게·주민 덮어씀).

## 0.24 2막 — 남은 것
- 데이터 순서: add_vespera → add_aurelia → add_sylvaren → add_aurelium → add_stables → add_goods → add_homes → add_story → add_lore.
- 확인: `-- --autotest --only-act2`, `-- --shots --capital --out=shots/capital`.
- 사용자 요청(2026-11-15): 판타지 설정 확장, 자유도를 해치지 않는 스토리 모드, 자유도 대폭 확대(집 증축·마굿간 등), 레데리2·킹덤 컴 요소, 기본은 위쳐 느낌, 로마 제국 컨셉의 아우렐리아에 대도시.
- 안 된 것: 3막(카르둔·혜성 낙하지), 동쪽 관문, 서련·카디라·카르둔. 경기장 관중 연출(소리·관중석 그림) 없음. 말은 전투 중 타기·말 위 공격 없음, 말 죽음 없음. 위쳐식 의뢰 흥정·괴물 조사(단서 추적) 미구현 — 다음 후보. 킹덤 컴의 저장 술(구원의 술)·읽기 능력은 넣지 않음.

## 0.23 사는 맛 — 남은 것
- 데이터 순서: add_vespera → add_aurelia → add_sylvaren → add_goods → add_homes (집 실내는 레이아웃이 바뀌면 add_homes를 다시).
- 그림: `gen_world.py` main 끝에서 아이콘(icons — 소품을 다 그린 뒤라야 가구 아이콘이 맞다), 가방 UI, 동물·땅 자국을 그린다. 아이콘 아틀라스는 16×20칸(지금 232개).
- 확인: `-- --autotest --only-life`, `-- --shots --life --out=shots/life`.
- 안 된 것: 동물 이름 짓기, 벌레잡이 그물, 박물관 기증(도감은 기록만), 집 안 주인과의 특별 대화, 집마다 다른 가구 배치(지금은 나라별 한 가지 꼴). 나무 흔들기는 같은 날 다시 불러와도 초기화된다(흔든 기록은 저장 안 함).

## 0.22 실바렌 — 남은 것
- 데이터 순서: add_vespera.py → add_aurelia.py → add_sylvaren.py.
- 안 된 것: 「덫에 걸린 흰 사슴」은 추적 갈래만 테스트가 끝까지 밟았다. 룬하임 안의 엘프 야영지(세렌디엘 등)와 실바렌 장로회는 아직 서로 언급하지 않는다. 엘프 플레이어에 대한 반응 차이 없음.
- 남은 나라: 카르둔(북동 산맥), 서련(동쪽), 카디라(남동 사막). 셋 다 산맥 동쪽이라 아우렐리아 동쪽 가도(지금은 대사로만 있는 수도 길)를 열어야 육로로 이어진다.

## 0.21 아우렐리아 — 남은 것
- 데이터 생성 순서: `add_vespera.py`(regions.json을 새로 씀) → `add_aurelia.py`(아우렐리아 지역·가도 4구간을 덧붙임). 순서를 바꾸면 가도가 사라진다.
- 확인: `-- --autotest --only-regions`, `-- --shots --aurelia --out=shots/aurelia`.
- 안 된 것: 「잠긴 곡물 창고」는 칙령 갈래만 테스트가 끝까지 밟았다. 동쪽 수도(제국의 심장)·관문은 대사로만 있다. 룬하임 쪽 표석 이름이 아직 "남행 가도"(실제로는 남동쪽 아우렐리아행).
- 남은 나라: 카르둔(북동 산맥), 실바렌(서쪽 숲), 서련(동쪽), 카디라(남동 사막). 실바렌은 룬하임–아우렐리아 가도 옆이라 육로로 붙이기 쉽다.

## 0.20.1 육로 — 남은 것
- 새 나라를 육로로 붙일 때: 그 나라 world의 `borders`에 표석(id, x, y, route, name), regions.json에 `"kind": "road"` 항로(arrive는 `border_<id>`), gen_continent.py의 road 경유점.
- 안 된 것: 길 위 사건(도적·야영·동행), 중간 경유지(실바렌·아우렐리아는 글로만 지나간다), 도보 여행 식량 소모(지금은 도착 시 허기 수치만 고정).

## 0.20 대륙 지도·다크 테마 — 남은 것
- 대륙 지도는 "그림 + 표식"이다. 새 나라를 붙이면 `gen_continent.py`의 places / lanes / here 에 항목을 더하고 다시 생성한다(gen_world.py main이 함께 돌린다). 지형 모양을 바꾸려면 `field()`(해안), `RANGES`(산맥), `K`(왕국 중심·색)를 고친다.
- 사용자 요청(2026-11-15): "대륙 전체를 맵으로 하는 위쳐3 방식", 떨어진 제도는 나중에. 이번에는 지도 층만 대륙으로 바꿨다. 지역끼리 육로로 잇는 것(국경 관문, 걸어서 넘어가기)은 아직 없다.
- 테마: 대화·메뉴 안의 인라인 색(`#f0c860` 등 BBCode)은 예전 밝은 금색이 남아 있다. 초상화 배경(bg_day 보라)도 그대로. 타일·캐릭터 원화는 손대지 않고 화면 후처리로만 어둡게 했다.

## 0.19.1 베스페라 — 남은 것
- 됐음: 진주궁·성소·초소, 고유 배·등대, 연애 3명, 사건 2개(「묶인 약」「만의 순찰」), 나라별 감옥·신전·재판 평판·데이트 장소.
- 안 됨: 베스페라 주 이야기(여왕·조합 갈등의 다음 장), 직업·의뢰 게시판, 살 수 있는 집, 고유 음악, 고유 몬스터(게만 있음). Power/Economy는 여전히 룬하임 전역 기준.
- 주의: `tools/data/make_dialog.py`를 다시 돌리면 `rumors_vespera`가 지워진다 → 뒤이어 `add_vespera.py` 실행. world를 바꾸면 `--bake-world`.
- 외국 배우자: `Regions.is_local_npc`가 배우자를 룬하임 주민으로 본다. 룬하임에서 서 있을 곳은 npc의 `schedule_away`.

## 0.19 일곱 나라 — 지역 체계 (다음 나라를 붙이는 법)
- 설계 원본: 사용자가 준 `SevenKingdoms_Claude_Package`(Codex 작성)와 세계 지도 그림(북서 룬하임 / 북동 카르둔 / 서 실바렌 / 중앙 아우렐리아 / 동 서련 / 남서 베스페라 / 남동 카디라). 왕국 이름·정체는 아직 제안 단계.
- 새 지역 추가 순서: ① `tools/layout/build_<id>.py`로 `data/world_<id>.json`(World.gd가 읽는 기존 스키마 그대로, 필수 키는 build_vespera.py 참고) ② `tools/data/add_<id>.py`로 regions.json의 지역·항로, 실내·인물(`"region"` 필수, id 접두사), 상점, 초상화, 구역 이름 ③ 필요하면 `tools/art/gen_<id>.py`로 건물·소품(world_meta.json에 등록 → **`-- --bake-world` 다시**) ④ 출발지 지도에 배/관문(`ships`의 `route`) ⑤ `tests/AutoTest.gd`의 `_regions`를 본떠 검증.
- 지도 생성 코드나 world_meta.json이 바뀌면 `Godot --headless --path . -- --bake-world`. 룬하임만 굽고, 다른 지역은 첫 방문 때 user://world_cache_<id>.bin 에 저장된다.
- 아직 전역인 것(나라별로 나눠야 함): 정치(Power: 통치자·정체·불안), 경제(Economy: 세금·가격 사건), 길거리 사건 풀, 평판의 명성/악명. 지금은 외국에서 길거리 사건·광장 전투 소환만 쉬게 했다. 세금은 외국에 있어도 룬하임 것이 계속 쌓인다.
- 베스페라에 없는 것: 언덕 위 왕궁 구역(길만 있음), 감옥(체포되면 광장으로), 신전(쓰러지면 광장에서 깨어남), 연애 후보, 주 이야기, 배·등대의 고유 그림(북방 배와 등대 재사용), 떠나 있는 동안의 지역 요약 진행.
- 사람 플레이로 확인할 것: 10시간 뱃길의 체감(지금은 로딩 화면 한 번), 40G 요금, 사건 「묶인 약」의 네 갈래 대사와 보상 균형, 밤 8시 이후에만 되는 밀수의 안내.

## 0.18 초상화 (얼굴)
- 초상화 아트는 `python3 tools/art/gen_portraits.py`(전체 약 20초), 미리보기 시트는 `gen_portraits.py preview <out.png> <looks.json>`. 새 머리·옷·모자를 추가하면 여기에도 그려야 초상화에 나온다(없으면 짧은 갈색 머리 / 누더기로 대체).
- 인물의 성별·눈은 `data/portraits.json`. 점검: `Godot --path . -- --shots --faces --out=<dir>`.
- 남은 것: 아이 전용 얼굴(지금은 어른 얼굴 공용), 언데드·트롤 초상화(지금은 옛 스프라이트 확대), 여성 체형의 걷는 스프라이트, 대화 중 감정 변화(선물·데이트 반응 때 표정 바꾸기), 실내 벽·가구 질감.

## 0.16 목표·안내
- 주 이야기는 `tools/data/story.py`, 길거리 사건은 `tools/data/encounters.py`(둘 다 add_expansion.py가 실행). 단계마다 `where`/`tip`을 주면 화살표·도움말이 따라온다.
- 안내 화면 점검: `Godot --path . -- --shots --guide --out=<dir>`.
- 사람 플레이로 확인할 것: 주 이야기 1~6장의 길이·보상 균형, 화살표가 헷갈리는 곳(성벽·강 때문에 돌아가야 하는 곳은 직선 방향만 가리킨다).

## 빠른 로딩 캐시 (0.15.1)
- 지형·타일·숲 배치는 `assets/gen/world_cache.bin`에서 읽는다(새 게임 2.1초 → 0.2초). **지도·건물·타일 생성 코드를 바꾸면 `Godot --headless --path . -- --bake-world`로 다시 굽는다** (테스트 "baked world cache matches"가 잊으면 알려 준다). 생성 코드만 바꾸고 데이터는 그대로면 `World.CACHE_VER`도 올린다.
- 로딩 시간 측정: `Godot --headless --path . -- --loadtime [--use-cache]`.

## 0.15 (바다 건너: 군도·엘프·캠퍼스·의사당·옷장) 이후 바로 할 일
- 콘텐츠 생성 스크립트: 지도 확장 `tools/layout/expansion.py`(build_city.py가 호출), 데이터 `python3 tools/data/add_expansion.py`(실내·NPC → `expansion_content.py` 몬스터·아이템·상점·의뢰, `expansion_books.py` 책, `expansion_style.py` 머리 목록). 아트 `tools/art/gen_expansion.py`(건물·소품·아이콘, gen_world가 호출), `gen_style.py`(의상·머리·모자·트롤/드라우그 몸, gen_chars가 호출).
- 시각 점검: `Godot --path . -- --shots --expansion --out=<dir>` (엘프 야영지·캠퍼스·강의실·의사당·도서관·마법학교·항구·링홀름·연회장·스케겐·옷장·이발·지도).
- 사람 플레이로 확인할 것: 배 이동의 느낌(지금은 페이드 3시간), 트롤·군주 난이도(테스트는 함수 단위), 의뢰 보상 균형, 염색 색감(옷 레이어 곱하기 방식이라 어두운 옷은 덜 바뀐다).
- 후속 후보: 항구·섬 건물 나머지 실내(대장간·교역소), 섬 의뢰 2부(서리바다 항해 사건), 학과별 시험·학위, 의회 회기의 법안 토론 장면, 모자 겨울판.

## 0.14 (미술 개편·성곽 도시) 이후 바로 할 일
- **기준 문서는 ORIGINAL_CONCEPT.md** (사용자 원안). 남은 큰 축: 과학자 4분과(의사·물리·생물·수학) 분리, 마법사 소서러/소서리스 특성화·교사/교장 근무, 법정(변호인·증인·소송), 인문학자, 청부 살인, 유명인사 타이틀, 흉년, 상인 간 경쟁.
- 지도는 `python3 tools/layout/build_city.py`로 다시 만든다(world.json 직접 수정 금지). 아트는 `tools/art/gen_people.py`(캐릭터), `gen_buildings.py`(건물·성벽), `gen_world.py`(나무·소품·UI).
- 빠른 시각 점검: `Godot --path . -- --shots --city --out=<dir>` (약 30초).
- 사람 플레이로 확인할 것: 새 걷기 동작의 느낌, 넓어진 지도의 이동 거리, 밤의 어둠 정도, 망자 난이도.

## 다음 작업 순서 (외부 검토 단계 C~E 기준)
0. 사람 플레이 피드백(손맛·낚시 난이도·첫 20분) 최우선 반영.
1. ~~단계 C~~ (0.10.0 완료: 핵심 NPC 8명, 사건 6종, 대화 묶음, 초대). 후속: 사건 대사 데이터화, 사건 재발/변형(같은 원형의 다른 인물), 근처에 대상이 여럿일 때 선택 UI.
3. ~~단계 D~~ (0.11.0 완료: 강돌 놀이, 축제 2개, 물레목 부두). 후속: 옛 채석장/유적 지역(부두가 충분히 검증된 뒤), 축제의 NPC 전용 대사.
4. 실내를 새 스케일로 재제작(현재 카메라 확대로 임시 대응).
5. ~~단계 E~~ (0.12.0 완료). 남은 것: (빌드 검증 완료) Windows 실기 실행 확인, 사람 플레이 피드백, 실내 재제작, 사건 대사 데이터화, 두 번째 신규 지역(옛 채석장).
