#!/bin/bash
# Headless test runner with a hard timeout. Usage: tools/run_tests.sh [seconds]
cd "$(dirname "$0")/.."
GD=.tools/Godot.app/Contents/MacOS/Godot
perl -e 'alarm shift; exec @ARGV' "${1:-240}" $GD --headless --path . -- --autotest 2>&1 | grep -vE "^\s*$|reimport|loading_editor"
