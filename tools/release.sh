#!/bin/bash
# Release guard: refuses to build unless every script parses, every data file is valid JSON, the full test suite passes
# with zero script errors, and the tests also pass inside the exported macOS build. Then zips Mac + Windows builds.
# Usage: tools/release.sh            (version is read from project.godot)
set -u
cd "$(dirname "$0")/.."
GD=.tools/Godot.app/Contents/MacOS/Godot
run() { perl -e 'alarm shift; exec @ARGV' "$@"; }
VER=$(grep -o 'config/version="[^"]*"' project.godot | cut -d'"' -f2)
LOG=$(mktemp -t aotn_release)
echo "== 무명인의 시대 $VER 배포 점검"

echo "-- 1/5 스크립트 문법 검사"
bad=0
for f in $(git ls-files '*.gd'); do
  if run 60 $GD --headless --path . --check-only --script "$f" 2>&1 | grep -q "Parse Error"; then
    echo "   깨진 스크립트: $f"; run 60 $GD --headless --path . --check-only --script "$f" 2>&1 | grep -A1 "Parse Error" | head -6; bad=1
  fi
done
[ $bad -eq 0 ] || { echo "중단: 문법 오류가 있는 스크립트가 있다 (에디터에서 저장하지 않은 수정이 디스크에 들어갔는지 확인)"; exit 1; }

echo "-- 2/5 데이터 파일 검사"
python3 - <<'PY' || { echo "중단: 깨진 데이터 파일"; exit 1; }
import json, glob, sys
bad = []
for f in glob.glob('data/*.json') + glob.glob('assets/gen/*.json'):
    try: json.load(open(f))
    except Exception as e: bad.append('%s: %s' % (f, e))
print('\n'.join('   ' + b for b in bad)); sys.exit(1 if bad else 0)
PY

echo "-- 3/5 전체 테스트"
run 1200 $GD --headless --path . -- --autotest > "$LOG" 2>&1
grep -E "tests," "$LOG"
if grep -q "^FAIL" "$LOG"; then grep "^FAIL" "$LOG"; echo "중단: 실패한 테스트"; exit 1; fi
if ! grep -q "tests, 0 failed" "$LOG"; then echo "중단: 테스트가 끝까지 돌지 않았다"; tail -20 "$LOG"; exit 1; fi
if grep -q "SCRIPT ERROR" "$LOG"; then grep -A3 "SCRIPT ERROR" "$LOG" | head -20; echo "중단: 실행 중 스크립트 오류"; exit 1; fi

echo "-- 4/5 내보내기"
# export presets carry the version too: keep them in step with project.godot
sed -i '' -E "s/^(application\/(short_version|version|file_version|product_version))=\"[^\"]*\"/\1=\"$VER\"/" export_presets.cfg
rm -rf export/mac export/win; mkdir -p export/mac export/win
run 600 $GD --headless --path . --export-release "macOS" export/mac/AgeOfTheNameless.app > /dev/null 2>&1
run 600 $GD --headless --path . --export-release "Windows Desktop" export/win/AgeOfTheNameless.exe > /dev/null 2>&1
[ -f export/win/AgeOfTheNameless.exe ] && [ -d export/mac/AgeOfTheNameless.app ] || { echo "중단: 내보내기 실패"; exit 1; }

echo "-- 5/5 빌드 안에서 테스트"
BIN="export/mac/AgeOfTheNameless.app/Contents/MacOS/$(ls export/mac/AgeOfTheNameless.app/Contents/MacOS/)"
run 1200 "$BIN" --headless -- --autotest > "$LOG" 2>&1
grep -E "tests," "$LOG"
grep -q "tests, 0 failed" "$LOG" || { grep "^FAIL" "$LOG"; echo "중단: 빌드 안 테스트 실패"; exit 1; }

rm -f export/*.zip
(cd export && ditto -c -k --keepParent mac/AgeOfTheNameless.app "AgeOfTheNameless_${VER}_mac.zip" && cd win && zip -q -r "../AgeOfTheNameless_${VER}_windows.zip" AgeOfTheNameless.exe $( [ -f AgeOfTheNameless.pck ] && echo AgeOfTheNameless.pck ))
ls -lh export/*.zip
echo "== 완료: export/ 의 zip을 보내면 된다"
