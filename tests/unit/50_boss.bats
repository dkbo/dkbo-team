load ../helpers
load 50_boss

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
