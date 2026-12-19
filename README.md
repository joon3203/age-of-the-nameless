# 무명인의 시대 (Age of the Nameless)

이름 없는 개인으로 시작해 스스로 삶을 만드는 2D 픽셀 오픈월드 생활 RPG. 정해진 승리 조건 없이, 플레이어의 행동이 사실(fact)로 쌓이고 그 사실이 뉴스·의뢰·가격·평판·법률을 바꾸고 다시 NPC의 행동을 바꾼다.

- **엔진**: Godot 4.7.2 (GDScript, GL Compatibility)
- **버전**: 0.26 (개발 중)
- **아트·사운드**: 전부 `tools/art/*.py`로 직접 만든 절차 생성물. 외부 에셋은 Galmuri 폰트(OFL)뿐.

## 들어 있는 것

- 직업 8개(헌터·마법사·학자·농부·종교인·군인·도적·정치인)와 2슬롯 숙련 제한
- 범죄 → 목격 → 신고 → 현상금 → 재판, 경비대 순찰과 도둑 길드
- 선거·의회 법안(세율 등 실제 규칙 변경)·로비·스캔들, 쿠데타와 봉기
- 연애·결혼·자녀·계승, 생존(배고픔·갈증·수면)과 세금, 계절과 농사, 낚시와 요리
- 자동 테스트 수백 개 (`tools/run_tests.sh`)

## 실행

Godot 4.7 프로젝트 관리자에서 `project.godot`을 가져와 F5.

## 문서

| 문서 | 내용 |
|---|---|
| [ORIGINAL_CONCEPT.md](ORIGINAL_CONCEPT.md) | 원래 게임 컨셉 |
| [DESIGN.md](DESIGN.md) | 설계와 기술 구조 |
| [PROJECT_STATE.md](PROJECT_STATE.md) | 지금 실제로 작동하는 것 |
| [CHANGELOG.md](CHANGELOG.md) | 변경 이력 |
| [QA_REPORT.md](QA_REPORT.md) · [BUGS.md](BUGS.md) | 검증 결과와 알려진 버그 |

빌드 결과물(`export/`)과 Godot 실행 파일은 저장소에 포함하지 않는다.
