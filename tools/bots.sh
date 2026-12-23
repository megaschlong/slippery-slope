#!/usr/bin/env bash
# Play each skill game with the normal controls, side by side, about a minute.
cd "$(dirname "$0")/.."; mkdir -p tools/out; tools/headless.sh true
set -- ${@:-fight raid boss sea duel siege rhythm race-m04 race-m09 race-s_parker race-s_snow}
for b in "$@"; do tools/run.sh 80 -- --window testbot=$b > tools/out/bot_$b.log 2>&1 & done; wait
for b in "$@"; do grep -q '^bot' tools/out/bot_$b.log || echo "BAD $b did not finish"; grep -hE '^bot|^  (raid|boss) |SCRIPT ERROR|  at: .*(src|tools)' tools/out/bot_$b.log | sort -u | cut -c1-200; done
