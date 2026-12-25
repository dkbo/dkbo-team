load ../helpers
# dk-boss：看板、待決、收單、排程、入列、代跑。ws、產品、herdr 全是假的（在 $BATS_TEST_TMPDIR），
# dk-queue 與 dk-pending 用產品裡真的那一份。排程器是真的背景行程，間隔 0.2 秒；多數測試直接叫一輪（--tick）。
setup_file() { # 產品的樣板只做一次：發佈內容、沒有舊任務
  setup_project
  local t="$BATS_FILE_TMPDIR/tpl"
  mkdir "$t"; cp -r "$DK_ROOT" "$t/.dkbo"
  rm -rf "$t"/.dkbo/tasks/[0-9]*
  printf '| 日期 | 任務 | 類型 | 狀態 | 備註 |\n|---|---|---|---|---|\n' > "$t/.dkbo/tasks/INDEX.md"
  cp "$t/.dkbo/templates/seed/settings.seed.env" "$t/.dkbo/settings.env"
  git -C "$t" init -q; git -C "$t" symbolic-ref HEAD refs/heads/main
  git -C "$t" add -A; git -C "$t" -c user.name=t -c user.email=t@t commit -q -m base
  cd /; teardown_project
}
setup() {
  setup_project
  T=$(cd "$BATS_TEST_TMPDIR" && pwd -P)
  export DK_WS="$T/ws" GIT_CONFIG_GLOBAL="$T/gitconfig" GIT_CONFIG_NOSYSTEM=1 HERDR_STUB_TAB_SEQ=1 BOSS_WAKE_MS=100
  git config --global user.name t; git config --global user.email t@t
  mkdir -p "$DK_WS"; B="$DK_WS/.boss"; REQ="$T/req.md"; printf '人要修 #1\n' > "$REQ"
  W="把這幾題做完"
}
teardown() {
  local f p i v
  for f in "$DK_WS"/.boss/state/sched.pid "$DK_WS"/*/.dkbo/.sessions/queue.pid; do
    p=$(cat "$f" 2>/dev/null || true); [ -n "$p" ] || continue
    kill "$p" 2>/dev/null || true; i=0
    while [ "$i" -lt 50 ] && kill -0 "$p" 2>/dev/null; do sleep 0.1; i=$((i+1)); done
  done
  for f in "$DK_WS"/*/.dkbo/tasks/*/.task.env; do
    [ -f "$f" ] || continue
    for v in DK_WATCH_PID DK_EVENTS_PID; do p=$(sed -n "s/^$v=\"\([0-9]*\)\"$/\1/p" "$f"); [ -z "$p" ] || kill "$p" 2>/dev/null || true; done
  done
  teardown_project
}
boss() { "$DK_ROOT/bin/dk-boss" "$@"; }
ok() { run boss "$@"; [ "$status" -eq 0 ] || { echo "dk-boss $* → $status"; echo "$output"; return 1; }; }
code() { local want="$1"; shift; run boss "$@"; [ "$status" -eq "$want" ] || { echo "dk-boss $* → $status（要 $want）"; echo "$output"; return 1; }; }
has() { [[ "$output" == *"$1"* ]] || { echo "輸出沒有「$1」："; echo "$output"; return 1; }; }
hasnt() { [[ "$output" != *"$1"* ]] || { echo "輸出不該有「$1」："; echo "$output"; return 1; }; }
until_ok() { local i=0; while [ "$i" -lt 200 ]; do if "$@" >/dev/null 2>&1; then return 0; fi; sleep 0.1; i=$((i+1)); done
  echo "until_ok 逾時：$*" >&2; cat "$B/state/boss.json" "$B/state/sched.log" >&2 || true; return 1; }
product() { local p; for p in "$@"; do cp -r "$BATS_FILE_TMPDIR/tpl" "$DK_WS/$p"; done; }
enrolled() { product "$@"; local p; for p in "$@"; do boss enroll "$p" "這個產品可以派工" >/dev/null; done; }
in_p() { # 產品 指令 參數… — 像人在那個產品裡打指令
  local p="$DK_WS/$1" c="$2" v; shift 2
  ( for v in ${!DK_@}; do unset "$v"; done; export DK_NO_WATCH=1; cd "$p" && ".dkbo/bin/$c" "$@" )
}
D() { echo "$DK_WS/$1/.dkbo"; }
tdir() { echo "$(D "$1")/tasks/$(date +%F)-$2"; }
ev() { echo "$(date +%Y-%m-%dT%H:%M) ${*:3}" >> "$(tdir "$1" "$2")/process.md"; }
task() { # 產品 短名 [顯示名] — 建一個規劃中的任務（替身：不經 dk-task-new）
  local d; d=$(tdir "$1" "$2"); mkdir -p "$d/state"; : > "$d/.panes"; : > "$d/messages.log"; : > "$d/brief.md"
  printf 'DK_SHORT="%s"\nDK_DISPLAY="%s"\nDK_TASK_TAB=""\nDK_LEADER_PANE="wB:p1"\nDK_WAVE=""\n' "$2" "${3:-任務$2}" > "$d/.task.env"
  ev "$1" "$2" "task-new $2"
  echo "| $(date +%F) | ${3:-任務$2} | task | running | - |" >> "$(D "$1")/tasks/INDEX.md"
}
hold() { # 產品 短名 — 照 dk-task-new --gate1 --auto 停下的順序：待決項、hpend、process
  local n; n=$(in_p "$1" dk-pending add --auth --task "$(basename "$(tdir "$1" "$2")")" "關卡①停下：任務 $2。同意開工的話請講明")
  [ ! -d "$(D "$1")/.sessions/queue/$2" ] || echo "$n" > "$(D "$1")/.sessions/queue/$2/hpend"
  ev "$1" "$2" "gate1-held: 有兩波"
}
qst() { cat "$(D "$1")/.sessions/queue/$2/state" 2>/dev/null || true; }
qis() { [ "$(qst "$1" "$2")" = "$3" ]; }
up() { until_ok qis "$1" "$2" running; task "$1" "$2"; }   # 產品 短名 — 等它的執行器真的取了這一項，再替規劃領導建任務
it() { jq -r --arg i "$1" --arg k "${2:-state}" '.items[] | select(.id == $i) | .[$k] // ""' "$B/state/boss.json"; }
is() { [ "$(it "$1")" = "$2" ]; }
state_is() { is "$@" || { echo "$1 是 $(it "$1")（$(it "$1" reason)），要 $2"; return 1; }; }
tick() { boss --tick --queue-interval 0.2 "$@" || { echo "tick → $?"; return 1; }; }
wakes() { grep -c '^agent prompt .*\[BOSS\]' "$HERDR_STUB_LOG" || true; }
snap() { ( cd "$DK_WS" && find . -path ./.boss -prune -o -type f -print | LC_ALL=C sort | tr '\n' '\0' | xargs -0 cksum ); }
order_of() { # 一張單，題照「產品:短名」排，印單號
  local n x; n=$(boss order "$W"); for x in "$@"; do boss add "$n" "${x%%:*}" "${x#*:}" "任務${x#*:}" --from "$REQ" >/dev/null; done; echo "$n"
}

# --- AC3：看全部 ----------------------------------------------------------------
@test "AC3: status 每個產品一段：任務與狀態字、排隊、最近結案、待決數、check 問題數；最後是單與排程器" {
  enrolled shop; product blog
  sed -i 's/^DK_PRODUCT=.*/DK_PRODUCT="我的商店"/' "$(D shop)/settings.env"
  task shop pay 金流; ev shop pay "handoff run-leader pane x"
  for i in 1 2 3 4; do task shop "old$i" "舊$i"; ev shop "old$i" "task-close merged abc123$i"; sed -i "s/| 舊$i | task | running/| 舊$i | task | done/" "$(D shop)/tasks/INDEX.md"; done
  in_p shop dk-queue add cart 購物車 --from "$REQ"; in_p shop dk-pending add "要哪一種" 甲 乙
  n=$(order_of shop:one); boss go "$n"
  ok status; has "我的商店"; has "金流"; has "準備中"; has "購物車"; has "待決 1"; has "blog"; has "$n.1"; has queued; has "$W"; has "排程器：沒在跑"; has "check"
  [ "$(grep -c '舊[1-4]' <<< "$output")" -le 3 ]
  ok status --json; [ "$(wc -l <<< "$output")" -eq 1 ]
  [ "$(jq -r '.products[] | select(.product == "shop") | "\(.display) \(.pending) \(.recent | length) \(.tasks[0].status) \(.queued[0].short) \(.enrolled)"' <<< "$output")" = "我的商店 1 3 準備中 cart true" ]
  [ "$(jq -r '.products[] | select(.product == "blog") | .problems > 0' <<< "$output")" = true ]
  [ "$(jq -r '.items[0].id' <<< "$output")" = "$n.1" ]; [ "$(jq -r .scheduler.running <<< "$output")" = false ]
}
@test "AC3: 沒有產品、沒開過 BOSS 也能看；讀不到的產品寫原因，不影響別的" {
  ok status; ok pending; [ ! -e "$B" ]
  product shop blog old; rm "$(D old)/bin/dk-pending" "$(D old)/bin/dk-queue"
  printf '#!/bin/sh\necho "{\\"tasks\\":[{\\"dir\\":\\"x\\"}]}"\n' > "$(D blog)/bin/dk-status"
  in_p shop dk-pending add 選一個 甲 乙
  ok status; [ "$(grep -c '讀不到' <<< "$output")" -ge 2 ]; has "待決 1"; has dk-status; has dk-queue
  ok pending; has "shop-1. "; has "old"; has "讀不到"
}
@test "AC3: status 與 pending 不改產品的任何檔（連佇列都不對帳）" {
  enrolled shop; task shop pay; in_p shop dk-queue add cart x --from "$REQ"
  echo running > "$(D shop)/.sessions/queue/cart/state"; task shop cart; ev shop cart "auto-declined: 衝突"; in_p shop dk-pending add 選 甲 乙
  before=$(snap); ok status; ok status --json; ok pending; [ "$(snap)" = "$before" ]; [ "$(qst shop cart)" = running ]
}
@test "AC3: 員工 pane 只能 status、pending；其他 exit 2" {
  product shop; export DK_AGENT=x-backend
  ok status; ok pending
  for c in start stop resume "answer shop-1A" "grant shop-1 同意這樣做" "drop shop-1 不要" "order 把它做完" "add 1 shop a b --from $REQ" "go 1" "next 1.1 先做這一題" "remove 1.1" "enroll shop 可以派工了" "unenroll shop" "run shop dk-status --json" "upgrade 全部更新吧" --tick; do
    code 2 $c; has 員工
  done
}
@test "用法錯、DK_WS 含空白 → exit 2" {
  code 2 nope; code 2 status --what; code 2 go; code 2 order; code 2 enroll shop; code 2 start --interval 0
  mkdir "$T/a b"; DK_WS="$T/a b" code 2 status
}

# --- AC4：一次回完 --------------------------------------------------------------
@test "AC4: pending 編號是 <產品>-<N>、內容照產品的；answer 一次回多個產品，用最後一個 - 切開" {
  product shop shop-2 blog
  in_p shop dk-pending add "選 \$(touch hacked) 哪個" 甲 乙; in_p shop-2 dk-pending add 第二間 丙 丁; in_p blog dk-pending add 顏色 紅 綠 藍
  ok pending; has "shop-1. [-] 選 \$(touch hacked) 哪個"; has "   A（建議）甲"; has "shop-2-1. [-] 第二間"; has "blog-1. "
  ok answer "shop-1A shop-2-1b，blog-1C"
  in_p shop dk-pending list --all > "$T/o"; grep -q '已答 A：甲' "$T/o"
  in_p shop-2 dk-pending list --all > "$T/o"; grep -q '已答 B：丁' "$T/o"; in_p blog dk-pending list --all > "$T/o"; grep -q '已答 C：藍' "$T/o"
  ok pending; has "沒有待決"; [ ! -e hacked ]
}
@test "AC4: answer 有一個不成立就整批不送" {
  product shop blog; in_p shop dk-pending add 選 甲 乙; in_p blog dk-pending add --auth 要推送嗎
  before=$(snap)
  for a in "shop-1A nope-1A" "shop-1A shop-9A" "shop-1C" "shop-1A blog-1A" "shop-1A shop-1B" "shop-1A 1A" "shop-1" "shop-1A ../shop-1A"; do code 2 answer "$a"; done
  [ "$(snap)" = "$before" ]
}
@test "AC4: answer 轉送途中某產品失敗 → 印哪些已送、哪些沒送，exit 1" {
  product shop blog; in_p shop dk-pending add 選 甲 乙; in_p blog dk-pending add 選 甲 乙
  sed -i '2i case "${1:-}" in answer) echo 壞了 >&2; exit 1;; esac' "$(D blog)/bin/dk-pending"
  code 1 answer "shop-1A blog-1B"; has "已送：shop-1A"; has "沒送：blog-1B"
}
@test "AC4: grant 與 drop 逐字轉給產品；不合格的原話、選擇題、不存在的編號 → exit 2" {
  product shop; in_p shop dk-pending add --auth 要推送嗎; in_p shop dk-pending add 選 甲 乙; in_p shop dk-pending add --auth 刪掉嗎
  for w in "" "好" "1A 2B" $'可以推送\n了'; do code 2 grant shop-1 "$w"; done
  code 2 grant shop-2 "同意這樣做"; code 2 grant shop-9 "同意這樣做"; code 2 grant shop "同意這樣做"; code 2 grant nope-1 "同意這樣做"
  ok grant shop-1 "可以，\$(touch hacked) 推 \"main\""; ok drop shop-3 "先不刪"
  in_p shop dk-pending list --all > "$T/o"; grep -qF '已授權：可以，$(touch hacked) 推 "main"' "$T/o"; grep -q '已撤回：先不刪' "$T/o"; [ ! -e hacked ]
  code 2 grant shop-1 "同意這樣做"
}
held_and_busy() { # shop 的題停在關卡①，blog 有人手動起的任務在跑
  enrolled shop blog; n=$(order_of shop:pay); boss go "$n" >/dev/null; tick; up shop pay; hold shop pay; tick; state_is "$n.1" held
  task blog man; ev blog man "handoff run-leader pane x"
}
@test "AC4: held 的題在滿的時候 grant → granted、產品還沒收到；有空位才逐字轉出、題立刻是 running" {
  held_and_busy; before=$(cat "$(tdir shop pay)/process.md")
  ok grant "shop-1" '同意，照 $x 做'; has "已記下，等目前的做完就開始"; state_is "$n.1" granted
  [ "$(cat "$(tdir shop pay)/process.md")" = "$before" ]; tick; state_is "$n.1" granted
  code 2 grant shop-1 "同意再做一次"; code 2 remove "$n.1"
  ok pending; has "shop-1. "; has "放行已記下"
  ev blog man "task-close merged abc1234"; tick; state_is "$n.1" running
  grep -qF '同意，照 $x 做' "$(tdir shop pay)/process.md"; [ "$(grep -c pending-grant "$(tdir shop pay)/process.md")" -eq 1 ]
  tick; tick; state_is "$n.1" running; [ "$(grep -c pending-grant "$(tdir shop pay)/process.md")" -eq 1 ]
}
@test "AC4: 有空位時 grant 立刻轉、題立刻是 running 占名額" {
  held_and_busy; ev blog man "task-close merged abc1234"
  ok grant shop-1 "同意照這樣做"; state_is "$n.1" running; grep -q pending-grant "$(tdir shop pay)/process.md"
  m=$(order_of blog:next); boss go "$m"; tick; state_is "$m.1" queued
}
@test "AC4: granted 時人直接在產品放行 → 丟掉存的那句、不重送、不是 stopped" {
  held_and_busy; ok grant shop-1 "同意照這樣做"; in_p shop dk-pending grant 1 "我直接在這裡放行"
  tick; state_is "$n.1" running; [ -z "$(it "$n.1" grant)" ]
  ev blog man "task-close merged abc1234"; tick; [ "$(grep -c pending-grant "$(tdir shop pay)/process.md")" -eq 1 ]; refute_grep 同意照這樣做 "$(tdir shop pay)/process.md"
}
@test "AC4: granted 用 drop 收回放行 → held、產品沒收到；再 drop 一次 → dropped、產品收到" {
  held_and_busy; ok grant shop-1 "同意照這樣做"; ok drop shop-1 "等一下"; state_is "$n.1" held
  refute_grep 'pending-' "$(tdir shop pay)/process.md"
  ev blog man "task-close merged abc1234"; tick; state_is "$n.1" held; refute_grep 'pending-' "$(tdir shop pay)/process.md"
  ok drop shop-1 "整題不做"; state_is "$n.1" dropped; grep -q 'pending-drop 1: .*整題不做' "$(tdir shop pay)/process.md"
}
@test "AC4: 放行送出後沒有人接手，超過 --grant-min → stopped、叫醒；有新的 process 行就不算" {
  held_and_busy; ev blog man "task-close merged abc1234"; ok grant shop-1 "同意照這樣做"
  ev shop pay "undelivered leader-pay [DECISION]"; tick --grant-min 5; state_is "$n.1" running
  ev shop pay "note: 改 brief"; sleep 1.1; tick --grant-min 0.01; state_is "$n.1" running
  sed -i '/note: 改 brief/d' "$(tdir shop pay)/process.md"
  tick --grant-min 0.01; state_is "$n.1" stopped; [[ "$(it "$n.1" reason)" == *"放行已送出但沒有人接手"* ]]
  [ "$(jq -c '[.outbox[] | select(.k == "stop") | .v]' "$B/state/boss.json")" = "[\"$n.1\"]" ]
}

# --- AC5：收單與派工 --------------------------------------------------------------
@test "AC5: order 印單號並逐字存；不合格的原話 exit 2、不開單" {
  run boss order '做「$x」 "這個"'; [ "$status" -eq 0 ]; [ "$output" = 1 ]
  for w in "" "做" "1A 2B" $'做這個\n再做那個' "--interval 3 秒"; do code 2 order "$w"; done
  run boss order "第二張單吧"; [ "$output" = 2 ]
  [ "$(jq -r '.orders[0].words' "$B/state/boss.json")" = '做「$x」 "這個"' ]
}
@test "AC5: add 的檢查：產品要入列、短名、顯示名、需求檔、重複；需求檔是複製的" {
  enrolled shop; product blog; n=$(boss order "$W")
  code 2 add "$n" blog pay 金流 --from "$REQ"; has enroll
  code 2 add 9 shop pay 金流 --from "$REQ"; code 2 add "$n" nope pay 金流 --from "$REQ"
  for s in Pay 1x abcdefghijklm ''; do code 2 add "$n" shop "$s" 金流 --from "$REQ"; done
  for d in '' 'a"b' 'a$b' 'a`b' 'a\b' $'a\nb'; do code 2 add "$n" shop pay "$d" --from "$REQ"; done
  code 2 add "$n" shop pay 金流 --from "$T/none"; : > "$T/empty"; code 2 add "$n" shop pay 金流 --from "$T/empty"
  run boss add "$n" shop pay 金流 --from "$REQ"; [ "$status" -eq 0 ]; [ "$(head -1 <<< "$output")" = "$n.1" ]; state_is "$n.1" draft
  code 2 add "$n" shop pay 又一次 --from "$REQ"
  task shop old; code 2 add "$n" shop old x --from "$REQ"
  echo 改過 > "$REQ"; boss go "$n"; tick; grep -q '人要修 #1' "$(D shop)/.sessions/queue/pay/request.md"
  [ "$(cat "$(D shop)/.sessions/queue/pay/words")" = "$W" ]
}
@test "AC5: go 只涵蓋此刻的題；再 go exit 2；之後加的永遠是 draft" {
  enrolled shop; n=$(boss order "$W"); code 2 go "$n"; boss add "$n" shop one 一 --from "$REQ"; ok go "$n"; state_is "$n.1" queued
  boss add "$n" shop two 二 --from "$REQ"; code 2 go "$n"; state_is "$n.2" draft; code 2 go 9; code 2 go x
}
@test "AC5: 沒有 go 不派；滿了不派；一次只派一題" {
  enrolled shop blog; n=$(order_of shop:one blog:two); tick; [ -z "$(qst shop one)" ]
  boss go "$n"; tick; state_is "$n.1" running; state_is "$n.2" queued; tick; state_is "$n.2" queued; [ -z "$(qst blog two)" ]
  sed -i 's/^BOSS_MAX=.*/BOSS_MAX="2"/' "$B/boss.env" 2>/dev/null || echo 'BOSS_MAX="2"' > "$B/boss.env"
  tick; state_is "$n.2" running
}
@test "AC5: 產品佇列有別的沒涵蓋的項目 → 不送、stopped、寫原因" {
  enrolled shop; in_p shop dk-queue add mine 我的 --from "$REQ"; n=$(order_of shop:one); boss go "$n"; tick
  state_is "$n.1" stopped; [[ "$(it "$n.1" reason)" == *mine* ]]; [ -z "$(qst shop one)" ]; [ ! -s "$(D shop)/.sessions/queue/mine/words" ]
}
@test "AC5: 產品的 start 不成（有停住的項目）→ stopped，剛排進去的收回來" {
  enrolled shop; in_p shop dk-queue add mine 我的 --from "$REQ"; echo stopped > "$(D shop)/.sessions/queue/mine/state"; echo 1 > "$(D shop)/.sessions/queue/mine/pend"
  n=$(order_of shop:one); boss go "$n"; tick; state_is "$n.1" stopped; [[ "$(it "$n.1" reason)" == *mine* ]]; [ -z "$(qst shop one)" ]
}
@test "AC5: 題跟著產品走：退回 → stopped；事後合併 → merged" {
  enrolled shop; n=$(order_of shop:one); boss go "$n"; tick; up shop one; ev shop one "handoff run-leader pane x"; tick; state_is "$n.1" running
  ev shop one "auto-declined: 衝突"; tick; state_is "$n.1" stopped; [[ "$(it "$n.1" reason)" == *衝突* ]]
  ev shop one "task-close merged abc1234"; tick; state_is "$n.1" merged
}
@test "AC5: 在跑的任務：退回的不占名額，波中有未決項的照算，還沒交棒的不算" {
  enrolled shop; product blog; n=$(order_of shop:one); boss go "$n"
  task blog man; ev blog man "handoff run-leader pane x"; ev blog man "wave-open 1 base abc members x"; hold blog man; tick; state_is "$n.1" queued
  ok status; has "blog/man"
  ev blog man "ruling: auto-declined: 只是提到"; tick; state_is "$n.1" queued
  ev blog man "task-close merge-failed merged: x"; ev blog man "wave-open 2 base abc"; tick; state_is "$n.1" queued
  ev blog man "auto-declined: 衝突"; task blog plan; tick; state_is "$n.1" running
}

# --- AC6：順序 ------------------------------------------------------------------
@test "AC6: 照單與加入先後；next 排到最前（原話檢查同 order）；只收 queued" {
  enrolled shop blog; n=$(order_of shop:one blog:two shop:three); boss go "$n"
  code 2 next "$n.3" 好; code 2 next 9.9 "先做這一題"; ok next "$n.3" "先做第三題"
  ok status --json; [ "$(jq -c '[.items[].id]' <<< "$output")" = "[\"$n.3\",\"$n.1\",\"$n.2\"]" ]
  tick; state_is "$n.3" running; state_is "$n.1" queued; code 2 next "$n.3" "先做這一題"
}
@test "AC6: remove 收 draft、queued、held、stopped（產品佇列項一併移除、任務不動）；running、merged → exit 2" {
  enrolled shop blog; n=$(order_of blog:d1); ok remove "$n.1"; state_is "$n.1" dropped; code 2 remove "$n.1"
  n=$(order_of shop:one shop:two); boss go "$n"; ok remove "$n.2"; state_is "$n.2" dropped
  tick; code 2 remove "$n.1"; state_is "$n.1" running
  up shop one; hold shop one; tick; state_is "$n.1" held; ok remove "$n.1"; state_is "$n.1" dropped; [ -z "$(qst shop one)" ]; [ -d "$(tdir shop one)" ]
  n=$(order_of blog:x); boss go "$n"; tick; up blog x; ev blog x "auto-declined: y"; tick; state_is "$n.1" stopped; ok remove "$n.1"; [ -z "$(qst blog x)" ]
  n=$(order_of blog:z); boss go "$n"; tick; up blog z; ev blog z "task-close merged abc1234"; tick; state_is "$n.1" merged; code 2 remove "$n.1"; code 2 remove 77.1
}
@test "AC6: 派工失敗的題 remove 時不動產品裡別人的同名項目" {
  enrolled shop; n=$(order_of shop:one); in_p shop dk-queue add one 人自己排的 --from "$REQ"; in_p shop dk-queue start "我自己開始" >/dev/null; boss go "$n"
  up shop one; ev shop one "task-close merged abc1234"; tick
  state_is "$n.1" stopped; ok remove "$n.1"; [ -n "$(qst shop one)" ]
}
@test "AC6: held 不擋別題；stopped 擋同產品後面的、不擋別的產品；remove 後解除" {
  enrolled shop blog; n=$(order_of shop:one shop:two blog:three); boss go "$n"; tick; up shop one; ev shop one "auto-declined: x"; tick
  state_is "$n.1" stopped; state_is "$n.2" queued; state_is "$n.3" running
  up blog three; ev blog three "task-close merged abc1234"; tick; state_is "$n.3" merged; state_is "$n.2" queued
  boss remove "$n.1"; tick; state_is "$n.2" running; up shop two; hold shop two; m=$(order_of shop:four); boss go "$m"; tick; state_is "$n.2" held; state_is "$m.1" running
}

# --- AC9：入列 ------------------------------------------------------------------
@test "AC9: enroll 開 DK_GATE1_AUTO、只 commit 那個檔；unenroll 還原成原樣" {
  product shop; f="$(D shop)/settings.env"; cp "$f" "$T/before"; echo x > "$DK_WS/shop/other.txt"; git -C "$DK_WS/shop" add other.txt
  for w in "" 好 1A; do code 2 enroll shop "$w"; done; cmp "$f" "$T/before"
  ok enroll shop "這個產品可以派工"; grep -q '^DK_GATE1_AUTO="1" ' "$f"
  [ "$(git -C "$DK_WS/shop" show --name-only --format= HEAD)" = .dkbo/settings.env ]
  [ "$(jq -r .products.shop.words "$B/state/boss.json")" = "這個產品可以派工" ]
  h=$(git -C "$DK_WS/shop" rev-parse HEAD); ok enroll shop "再講一次可以"; [ "$(git -C "$DK_WS/shop" rev-parse HEAD)" = "$h" ]
  ok unenroll shop; cmp "$f" "$T/before"; [ "$(git -C "$DK_WS/shop" show --name-only --format= HEAD)" = .dkbo/settings.env ]
  n=$(boss order "$W"); code 2 add "$n" shop a b --from "$REQ"; ok unenroll shop
}
@test "AC9: 沒有這兩個鍵就補、還原時拿掉；已有的 HOLD 不動；原值照還" {
  product shop blog; f="$(D shop)/settings.env"; sed -i '/^DK_GATE1_/d' "$f"; git -C "$DK_WS/shop" commit -qam x; cp "$f" "$T/before"
  ok enroll shop "這個產品可以派工"; grep -q '^DK_GATE1_AUTO="1"' "$f"; grep -q '^DK_GATE1_HOLD=".github/\*\* ' "$f"; ok unenroll shop; cmp "$f" "$T/before"
  f="$(D blog)/settings.env"; sed -i 's/^DK_GATE1_AUTO=.*/DK_GATE1_AUTO="1"/; s/^DK_GATE1_HOLD=.*/DK_GATE1_HOLD="api\/**"/' "$f"; git -C "$DK_WS/blog" commit -qam x; h=$(git -C "$DK_WS/blog" rev-parse HEAD)
  ok enroll blog "這個產品可以派工"; ok unenroll blog; [ "$(git -C "$DK_WS/blog" rev-parse HEAD)" = "$h" ]; grep -q '^DK_GATE1_HOLD="api/\*\*"' "$f"; grep -q '^DK_GATE1_AUTO="1"' "$f"
}
@test "AC9: settings.env 有未 commit 的改動 → enroll、unenroll 都 exit 2 不動；commit 不成 → exit 1 還原" {
  product shop blog; f="$(D shop)/settings.env"; echo '# 改' >> "$f"; before=$(cksum "$f"); code 2 enroll shop "這個產品可以派工"; [ "$(cksum "$f")" = "$before" ]
  git -C "$DK_WS/shop" commit -qam x; ok enroll shop "這個產品可以派工"; echo '# 又改' >> "$f"; before=$(cksum "$f"); code 2 unenroll shop; [ "$(cksum "$f")" = "$before" ]
  [ "$(jq -r .products.shop.on "$B/state/boss.json")" = true ]
  printf '#!/bin/sh\nexit 1\n' > "$DK_WS/blog/.git/hooks/pre-commit"; chmod +x "$DK_WS/blog/.git/hooks/pre-commit"
  code 1 enroll blog "這個產品可以派工"; [ -z "$(git -C "$DK_WS/blog" status --porcelain)" ]; n=$(boss order "$W"); code 2 add "$n" blog a b --from "$REQ"
}
@test "AC9: unenroll 之後已排的題不派" {
  enrolled shop; n=$(order_of shop:one); boss go "$n"; ok unenroll shop; tick; state_is "$n.1" queued; [ -z "$(qst shop one)" ]
}

# --- AC10：代跑 -----------------------------------------------------------------
@test "AC10: run 在產品根、乾淨環境、參數逐字、退出碼照傳；不在清單上的 exit 2" {
  product shop
  printf '#!/usr/bin/env bash\npwd; env | grep "^DK_" ; printf "<%%s>\\n" "$@"; exit 7\n' > "$(D shop)/bin/dk-ship"
  DK_TASK_DIR=/x code 7 run shop dk-ship push '推 "main" $(touch hacked)  好'; has "$DK_WS/shop"; has '<推 "main" $(touch hacked)  好>'; hasnt DK_TASK_DIR; hasnt DK_ROOT; [ ! -e hacked ]
  for c in "dk-queue start 開始做吧" "dk-queue add a b" "dk-queue stop" "dk-pending grant 1 同意這樣做" "dk-pending add x" dk-process "dk-leader a b" ../../x "dk-ship/../dk-leader" "" ; do code 2 run shop $c; done
  code 2 run nope dk-status --json; ok run shop dk-queue; ok run shop dk-queue list; ok run shop dk-pending list --all; ok run shop dk-status --json; jq -e .tasks <<< "$output"
}
@test "AC10: upgrade 用記下來的那份 dkbo 跑 dk-ws upgrade，先印來源與版本，退出碼照傳" {
  product shop; O="$T/src/.dkbo"; mkdir -p "$O/bin" "$B/state"; echo 9.9.9 > "$O/VERSION"; echo "$O" > "$B/state/source"
  printf '#!/usr/bin/env bash\necho "UP $DK_WS $#:$1:$2"; exit 1\n' > "$O/bin/dk-ws"; chmod +x "$O/bin/dk-ws"
  code 2 upgrade; code 2 upgrade 好; code 1 upgrade "全部 更新吧"; has "$O"; has 9.9.9; has "UP $DK_WS 2:upgrade:全部 更新吧"
}

# --- AC7：叫醒與通知（單輪）-------------------------------------------------------
outbox() { jq -c '[.outbox[] | "\(.k):\(.v)"]' "$B/state/boss.json"; }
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

# --- AC1、AC7、AC8：座位、排程器、端到端（真的背景排程器）--------------------------------------
FAST="--interval 0.2 --queue-interval 0.2"
spid() { cat "$B/state/sched.pid"; }
sched_gone() { [ ! -f "$B/state/sched.pid" ]; }
wake_n() { [ "$(wakes)" -eq "$1" ]; }
last_wake() { grep '^agent prompt .*\[BOSS\]' "$HERDR_STUB_LOG" | tail -1; }
settle() { # 等三次心跳：第一次可能是正在做的那一輪，第二次是完整的一輪，第三次讓背景的叫醒也送完
  local i; for i in 1 2 3; do : > "$T/mark"; until_ok test "$B/state/sched.beat" -nt "$T/mark"; done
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

# --- 波 1 審查 --------------------------------------------------------------------
GONE="leader-one wB:p1"   # 領導的註冊名與 pane 都查不到
halted() { # 原因 — shop 的 1.1 已交棒才停住（逾時、領導不見都是這個樣子），blog 有題排著
  enrolled shop blog; n=$(order_of shop:one blog:two); boss go "$n" >/dev/null; tick; up shop one; ev shop one "handoff run-leader pane wB:p1"; tick
  local q; q="$(D shop)/.sessions/queue/one"; echo choice > "$q/pkind"; echo "$1" > "$q/reason"; echo stopped > "$q/state"
}
HOLDING="領導還在跑、占著名額，要到該產品結案、放棄或領導退出才會放掉"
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
