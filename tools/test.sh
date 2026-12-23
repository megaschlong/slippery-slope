#!/usr/bin/env bash
# Play the whole game automatically: seven independent parts side by side, about a minute.
cd "$(dirname "$0")/.."; mkdir -p tools/out; tools/headless.sh true
for p in main1 main2 main3 side0 side1 side2 misc; do tools/run.sh "${LIMIT:-70}" -- --window test=$p > tools/out/test_$p.log 2>&1 & done; wait
for p in main1 main2 main3 side0 side1 side2 misc; do
  grep -q "test $p: complete" tools/out/test_$p.log || echo "BAD $p did not finish"
  grep -E 'BAD|SCRIPT ERROR|dialogue expr|  at: .*(src|tools)/|^test |save/load|no dialogue' tools/out/test_$p.log | awk '!s[$0]++' | cut -c1-230 | sed "s/^/[$p] /" | head -${LINES_MAX:-14}
done
