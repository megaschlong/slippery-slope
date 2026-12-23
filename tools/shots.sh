#!/usr/bin/env bash
# Take screenshots of named situations, four at a time: tools/shots.sh title land-slope-10-clear ...
cd "$(dirname "$0")/.."; mkdir -p tools/out; tools/headless.sh true
printf '%s\n' "$@" | xargs -P 4 -I{} sh -c 'tools/run.sh 40 -- --window testshot={} > tools/out/{}.log 2>&1; grep -hE "SCRIPT ERROR|shot |  at: .*(src|tools)/" tools/out/{}.log | sort -u | head -6'
