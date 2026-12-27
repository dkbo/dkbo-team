load ../helpers
load 50_boss
# 50_boss.bats 的後半（拆成兩檔讓 CI 能分開同時跑）。
@test "AC7: 新的未決項只記一次、同一輪併成一則桌面通知；人自己起的任務也算；答掉的還沒送就拿掉" {
  product shop blog; mkdir -p "$B"; in_p shop dk-pending add 選 甲 乙; in_p blog dk-pending add --auth 推嗎; : > "$HERDR_STUB_LOG"
  tick; [ "$(outbox)" = '["pend:blog-1","pend:shop-1"]' ]; [ "$(grep -c '^notification show' "$HERDR_STUB_LOG")" -eq 1 ]
  tick; [ "$(outbox)" = '["pend:blog-1","pend:shop-1"]' ]; [ "$(grep -c '^notification show' "$HERDR_STUB_LOG")" -eq 1 ]
  boss answer shop-1A; tick; [ "$(outbox)" = '["pend:blog-1"]' ]
}
@test "AC7: 停住的題連同它的待決項與「全部有結果」是同一輪；單題完成不叫醒" {
  enrolled shop; n=$(order_of shop:one shop:two); boss go "$n"; tick; up shop one; ev shop one "task-close merged abc1234"; : > "$HERDR_STUB_LOG"; tick
  state_is "$n.1" merged; [ "$(outbox)" = '[]' ]; refute_grep '^notification show dkbo BOSS' "$HERDR_STUB_LOG"; grep -q "merged $n.1" "$B/state/sched.log"
  state_is "$n.2" running; up shop two; ev shop two "auto-declined: x"; tick
  [ "$(jq -c '[.outbox[].k] | sort' "$B/state/boss.json")" = '["done","pend","stop"]' ]; [ "$(grep -c '^notification show dkbo BOSS' "$HERDR_STUB_LOG")" -eq 1 ]
  tick; tick; [ "$(jq '.outbox | length' "$B/state/boss.json")" -eq 3 ]
}
@test "AC7: 上一個排程器死在派工途中 → 接著做完，不重派已在跑的" {
  enrolled shop blog; n=$(order_of shop:one blog:two); boss go "$n"
  mark() { jq -c --arg i "$1" '(.items[] | select(.id == $i)) |= (. + {state: "running", accepted: true, phase: "sending"})' "$B/state/boss.json" > "$T/j"; cp "$T/j" "$B/state/boss.json"; }
  mark "$n.1"; tick; state_is "$n.1" running; [ -n "$(cat "$(D shop)/.sessions/queue/one/words")" ]       # 還沒 add 就死
  until_ok grep -q '^agent prompt leader-one ' "$HERDR_STUB_LOG"
  mark "$n.1"; tick; tick; state_is "$n.1" running; [ "$(grep -c '^agent prompt leader-one ' "$HERDR_STUB_LOG")" -eq 1 ]
}
@test "AC7: 產品的佇列執行器死了 → 請它接著跑；題被人在產品移除 → dropped" {
  enrolled shop; n=$(order_of shop:one); boss go "$n"; tick; q="$(D shop)/.sessions/queue.pid"; until_ok test -s "$q"; p=$(cat "$q")
  kill -9 "$p"; until_ok sh -c "! kill -0 $p"; tick; [ "$(cat "$q")" != "$p" ]; state_is "$n.1" running
  up shop one; hold shop one; tick; state_is "$n.1" held; in_p shop dk-queue remove one; tick; state_is "$n.1" dropped
}
@test "AC1: start 開座位也起排程器（脫離 session、記下來源）；再跑一次不重開；stop 只停排程器；resume 接著跑" {
  product shop; ok start $FAST; has wB:p101; has 排程器; p=$(spid); [ "$(ps -o sid= -p "$p" | tr -d ' ')" = "$p" ]
  [ "$(cat "$B/state/source")" = "$(cd "$DK_ROOT" && pwd -P)" ]; [ -d "$B/drafts" ]; grep -q -- '^tab create .*--label BOSS' "$HERDR_STUB_LOG"
  ok start $FAST; has wB:p101; [ "$(spid)" = "$p" ]; [ "$(grep -c '^agent start boss ' "$HERDR_STUB_LOG")" -eq 1 ]
  ok stop; sched_gone; until_ok refute kill -0 "$p"; refute_grep '^tab close' "$HERDR_STUB_LOG"; ok stop; has 沒在跑
  ok resume; [ "$(spid)" != "$p" ]; grep -q '^0.2 ' "$B/state/sched.opts"; ok status; has "排程器：在跑"; hasnt "沒在跑"; ok stop
}
@test "AC1: 不在 herdr、沒有 ws、沒有 claude → exit 2；resume 沒開過 → exit 2" {
  HERDR_ENV=0 code 2 start; DK_WS="$T/none" code 2 start; has "dk-ws init"; [ ! -e "$T/none" ]; code 2 resume; has "dk-boss start"
  mkdir "$T/bin"; for c in bash dirname jq awk sed cat grep tr mkdir date mv rm tail ps basename; do ln -s "$(command -v "$c")" "$T/bin/$c"; done; ln -s "$(command -v herdr)" "$T/bin/herdr"
  PATH="$T/bin" code 2 start; has claude; [ ! -f "$B/state/sched.pid" ]
}
@test "AC1: 從別份 dkbo 跑 start：BOSS 在跑就不換；沒在跑才換、印一行、排程器也換過去" {
  product shop; ok start $FAST; p=$(spid); A=$(cat "$B/state/source"); O="$DK_WS/shop/.dkbo"
  run "$O/bin/dk-boss" start $FAST; [ "$status" -eq 0 ]; [ "$(cat "$B/state/source")" = "$A" ]; [ "$(spid)" = "$p" ]
  rm "$HERDR_STUB_RESPONSES/agent_get.wB:p101.json"
  run "$O/bin/dk-boss" start $FAST; [ "$status" -eq 0 ]; has "換成 $O"; [ "$(cat "$B/state/source")" = "$O" ]; [ "$(spid)" != "$p" ]
  [[ "$(ps -ww -o args= -p "$(spid)")" == *"$O/bin/dk-boss --scheduler $DK_WS" ]]; ok stop
}
@test "AC7: 一件事只叫醒一次；BOSS 不在就留著，回來再送；一則只帶編號" {
  product shop blog; ok start $FAST; in_p shop dk-pending add "很長的題目內容" 甲 乙; until_ok wake_n 1
  [[ "$(last_wake)" == *"新待決 shop-1"* ]]; [[ "$(last_wake)" != *很長的題目* ]]; settle; wake_n 1
  mv "$HERDR_STUB_RESPONSES/agent_get.wB:p101.json" "$T/seat"; in_p blog dk-pending add 選 甲 乙; settle; settle; wake_n 1; [ "$(jq '.outbox | length' "$B/state/boss.json")" -eq 1 ]
  mv "$T/seat" "$HERDR_STUB_RESPONSES/agent_get.wB:p101.json"; until_ok wake_n 2; [[ "$(last_wake)" == *"新待決 blog-1"* ]]; [[ "$(last_wake)" != *shop-1* ]]; ok stop
}
@test "AC7: 排程器被殺 → start 接著跑、不重派；狀態檔壞掉 → 叫醒一次、桌面通知，不死" {
  enrolled shop; n=$(order_of shop:one); boss go "$n"; ok start $FAST; until_ok grep -q '^agent prompt leader-one ' "$HERDR_STUB_LOG"; p=$(spid)
  kill -9 "$p"; ok status; has "沒在跑"; ok start $FAST; [ "$(spid)" != "$p" ]; settle; state_is "$n.1" running; [ "$(grep -c '^agent prompt leader-one ' "$HERDR_STUB_LOG")" -eq 1 ]
  cp "$B/state/boss.json" "$T/good"; ( flock 8; echo '{壞' > "$B/state/boss.json" ) 8>"$B/state/boss.lock"
  until_ok grep -q '^agent prompt .*\[BOSS\] 排程器出錯' "$HERDR_STUB_LOG"; sleep 1; [ "$(grep -c '^agent prompt .*\[BOSS\] 排程器出錯' "$HERDR_STUB_LOG")" -eq 1 ]; kill -0 "$(spid)"
  grep -q '^notification show dkbo BOSS --body 排程器出錯' "$HERDR_STUB_LOG"; cp "$T/good" "$B/state/boss.json"; ok stop
}
@test "AC8: 一張單三題跨兩個產品：依序、held 不擋、放行等空位、放行後占名額、全部有結果叫醒一次；go 之後加的不派" {
  enrolled shop blog; n=$(order_of shop:one shop:two blog:three); ok start $FAST; ok go "$n"
  boss add "$n" shop four 第四 --from "$REQ"; code 2 go "$n"
  up shop one; ev shop one "handoff run-leader pane x"; settle; state_is "$n.1" running; state_is "$n.2" queued; state_is "$n.3" queued
  ev shop one "task-close merged abc1234"; up shop two; state_is "$n.1" merged; state_is "$n.3" queued; wake_n 0
  hold shop two; up blog three; state_is "$n.2" held; until_ok wake_n 1; [[ "$(last_wake)" == *shop-1* ]]
  ev blog three "handoff run-leader pane x"; ok grant shop-1 "同意，照這樣做"; state_is "$n.2" granted; settle; state_is "$n.2" granted
  refute_grep pending-grant "$(tdir shop two)/process.md"; ok status; has "在跑的任務 1/1：blog/three"
  ev blog three "task-close merged abc1234"; until_ok grep -q 'pending-grant 1: .*同意，照這樣做' "$(tdir shop two)/process.md"; state_is "$n.2" running
  m=$(order_of blog:five); boss go "$m"; settle; state_is "$m.1" queued; [ -z "$(qst blog five)" ]          # 放行了、產品還沒過關：名額占著
  ev shop two "gate1 approved"; ev shop two "handoff run-leader pane y"; settle; state_is "$m.1" queued; wake_n 1
  ev shop two "task-close merged abc1234"; up blog five; state_is "$n.2" merged; wake_n 1; ev blog five "task-close merged abc1234"
  until_ok wake_n 2; [[ "$(last_wake)" == *"全部有結果：合併 4、停住 0、撤掉 0"* ]]; settle; wake_n 2
  state_is "$n.4" draft; [ -z "$(qst shop four)" ]; ok stop
}
@test "AC8: 人手動在 blog 起了任務 → 不派新的；波中有未決項也不派；做完才派" {
  enrolled shop; product blog; task blog man; ev blog man "handoff run-leader pane x"; n=$(order_of shop:one); ok start $FAST; boss go "$n"; settle; state_is "$n.1" queued
  ev blog man "wave-open 1 base abc members x"; in_p blog dk-pending add --auth --task "$(basename "$(tdir blog man)")" 可以刪嗎; until_ok wake_n 1; settle; state_is "$n.1" queued; [ -z "$(qst shop one)" ]
  ev blog man "task-close merged abc1234"; until_ok is "$n.1" running; ok stop
}
@test "AC7: 派出去之後產品的 dk-queue 壞了 → 只說一次，題的狀態不動；修好後再壞才再說" {
  enrolled shop; n=$(order_of shop:one); boss go "$n"; tick; q="$(D shop)/bin/dk-queue"; cp "$q" "$T/q"; printf '#!/bin/sh\nexit 1\n' > "$T/broken"
  sent() { jq -c '.outbox = []' "$B/state/boss.json" > "$T/j"; cp "$T/j" "$B/state/boss.json"; }   # 當作已經送到
  cat "$T/broken" > "$q"; tick; [ "$(jq '[.outbox[] | select(.k == "err")] | length' "$B/state/boss.json")" -eq 1 ]; state_is "$n.1" running
  sent; tick; tick; [ "$(outbox)" = '[]' ]
  cat "$T/q" > "$q"; tick; cat "$T/broken" > "$q"; tick; [ "$(jq '.outbox | length' "$B/state/boss.json")" -eq 1 ]; cat "$T/q" > "$q"
}
@test "審查 I1: 已交棒的題因領導不見而停住 → 不占名額，別的產品照派；remove 之後也一樣" {
  halted "領導 pane 連續 3 次查不到"; HERDR_STUB_MISSING="$GONE" tick; state_is "$n.1" stopped; state_is "$n.2" running
  export HERDR_STUB_MISSING="$GONE"; ok status; hasnt "$HOLDING"; has "在跑的任務 1/1：blog/two"; ok remove "$n.1"; hasnt "$HOLDING"; ok status; has "在跑的任務 1/1：blog/two"
}
@test "審查 I1: 逾時但領導還活著 → 照占名額，停住原因、status、remove 都講明；領導退出下一輪就派" {
  halted "超過 6 小時還沒做完"; tick; tick; state_is "$n.1" stopped; state_is "$n.2" queued
  ok status; grep -q "$n.1 shop/one.* stopped — 超過 6 小時還沒做完.*$HOLDING" <<< "$output"; has "在跑的任務 1/1：shop/one"
  ok status --json; [[ "$(jq -r '.items[0].reason' <<< "$output")" == *"$HOLDING"* ]]; grep -q "stopped $n.1：.*$HOLDING" "$B/state/sched.log"
  ok remove "$n.1"; has "$HOLDING"; tick; state_is "$n.2" queued; ok status; has "$HOLDING"
  HERDR_STUB_MISSING="leader-one" tick; state_is "$n.2" queued          # 名字查不到但 pane 還在
  HERDR_STUB_MISSING="$GONE" tick; state_is "$n.2" running
}
@test "審查 I1: herdr 查詢失敗當作領導還在；人自己起的任務領導不見也照占" {
  halted "領導 pane 連續 3 次查不到"; HERDR_STUB_FAIL="agent get" tick; state_is "$n.1" stopped; state_is "$n.2" queued
  ok remove "$n.1"; HERDR_STUB_FAIL="agent get" tick; state_is "$n.2" queued
  ev shop one "task-close abandoned: 不做"; task shop man; ev shop man "handoff run-leader pane wB:p1"; HERDR_STUB_MISSING="leader-man wB:p1" tick; state_is "$n.2" queued
}
@test "審查 I2: 狀態檔與產品的任務清單超過 128KB，status 照樣印" {
  enrolled shop; n=$(order_of shop:one)
  jq -c '.items[0] as $i | .orders[0] as $o | .orders = [range(1; 1001) | . as $n | $o + {n: $n}] | .items = [range(1; 1001) | . as $n | $i + {id: "\($n).1", order: $n, reason: "一二三四五六七八九十"}]' "$B/state/boss.json" > "$T/j"; cp "$T/j" "$B/state/boss.json"
  [ "$(wc -c < "$B/state/boss.json")" -gt 131072 ]
  jq -nc '{tasks: [range(1500) | {short: "t\(.)", display: "任務 \(.)", status: "done", closed_at: "2026-01-01T00:00", close_result: "merged abc1234 一二三四五六七八九十"}]}' > "$T/big"; [ "$(wc -c < "$T/big")" -gt 131072 ]
  printf '#!/bin/sh\ncat "%s"\n' "$T/big" > "$(D shop)/bin/dk-status"
  ok status; has "1000.1"; has 結案; hasnt 讀不到; ok status --json; [ "$(jq '.items | length' <<< "$output")" -eq 1000 ]
}
@test "審查 M1: 換來源時舊排程器還沒退出 → 重跑 start 也不把它當成已在跑；它退出後才起新的" {
  product shop; ok start $FAST; ok stop; mkdir -p "$T/old/bin" "$T/new"; cp -r "$DK_ROOT" "$T/new/.dkbo"; O="$T/new/.dkbo"
  printf '#!/usr/bin/env bash\nwhile :; do sleep 0.2; done\n' > "$T/old/bin/dk-boss"; chmod +x "$T/old/bin/dk-boss"   # 替身：手上那一輪做不完，不理停止旗標
  "$T/old/bin/dk-boss" --scheduler "$DK_WS" >/dev/null 2>&1 3>&- & p=$!; echo "$p" > "$B/state/sched.pid"; echo "$O" > "$B/state/source"
  export BOSS_STOP_TRIES=5
  for i in 1 2; do run "$O/bin/dk-boss" start $FAST; [ "$status" -eq 1 ]; has "還在收尾"; [ "$(spid)" = "$p" ]; [ -f "$B/state/sched.stop" ]; done
  run "$O/bin/dk-boss" resume $FAST; [ "$status" -eq 1 ]
  kill "$p"; until_ok sh -c "! kill -0 $p"; run "$O/bin/dk-boss" start $FAST; [ "$status" -eq 0 ]; [ "$(spid)" != "$p" ]; [[ "$(ps -ww -o args= -p "$(spid)")" == *"$O/bin/dk-boss --scheduler $DK_WS" ]]; ok stop
}
@test "審查 M2: unenroll 列出已放行、之後仍會轉出的題，提示用 drop 收回" {
  held_and_busy; ok unenroll shop; hasnt "已放行"; ok enroll shop "這個產品可以派工"; ok grant shop-1 "同意照這樣做"
  ok unenroll shop; has "已放行"; has "$n.1"; has "dk-boss drop shop-1"
}
