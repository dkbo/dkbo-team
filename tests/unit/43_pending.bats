load ../helpers
setup() {
  setup_project; d=$(fixture_task login 使用者登入); t=$(basename "$d")
  log="$DK_ROOT/.sessions/pending.log"
}
teardown() { teardown_project; }

@test "AC1: add 印編號，list 逐項列題目與選項，第一個選項標建議" {
  run dk-pending add "用哪一種 token" "JWT" "session cookie"
  [ "$status" -eq 0 ]; [ "$output" = 1 ]
  run dk-pending add --auth "放行關卡①"
  [ "$status" -eq 0 ]; [ "$output" = 2 ]
  run dk-pending; [ "$status" -eq 0 ]
  [ "$output" = "1. [login] 用哪一種 token
   A（建議）JWT
   B session cookie
2. [login] 放行關卡①
   需要授權：請用一句話講明同意什麼" ]
  [ "$(dk-pending list)" = "$output" ]
}

@test "AC1: 驗證不過一律 exit 2 且不寫入" {
  run dk-pending add "只有一個" "A"; [ "$status" -eq 2 ]
  run dk-pending add "六個" a b c d e f; [ "$status" -eq 2 ]
  run dk-pending add "沒有選項"; [ "$status" -eq 2 ]
  run dk-pending add --auth "授權不帶選項" a b; [ "$status" -eq 2 ]
  run dk-pending add "" a b; [ "$status" -eq 2 ]
  run dk-pending add "   " a b; [ "$status" -eq 2 ]
  run dk-pending add "題" a ""; [ "$status" -eq 2 ]
  run dk-pending add $'兩\n行' a b; [ "$status" -eq 2 ]
  run dk-pending add "題" a $'b\r'; [ "$status" -eq 2 ]
  run dk-pending add --task no-such-task "題" a b; [ "$status" -eq 2 ]
  run dk-pending add --task ../x "題" a b; [ "$status" -eq 2 ]
  run dk-pending add --task; [ "$status" -eq 2 ]
  run dk-pending add --bogus "題" a b; [ "$status" -eq 2 ]
  run dk-pending add; [ "$status" -eq 2 ]
  run dk-pending bogus; [ "$status" -eq 2 ]
  [ ! -s "$log" ]
  run dk-pending; [ "$status" -eq 0 ]; [ "$output" = "沒有待決事項" ]
}

@test "AC1: --task 指定資料夾或 -；沒有綁定就記 -" {
  [ "$(dk-pending add --task "$t" "綁定" a b)" = 1 ]
  [ "$(dk-pending add --task - "沒任務" a b)" = 2 ]
  rm "$DK_ROOT/.sessions/$HERDR_PANE_ID"
  [ "$(dk-pending add "未綁定" a b)" = 3 ]
  [ "$(dk-pending add --task "$t" -- "--像旗標的題目" -a -b)" = 4 ]
  run dk-pending
  [[ "$output" == *"1. [login] 綁定"* ]]; [[ "$output" == *"2. [-] 沒任務"* ]]; [[ "$output" == *"3. [-] 未綁定"* ]]
  [[ "$output" == *"4. [login] --像旗標的題目
   A（建議）-a
   B -b"* ]]
}

@test "AC1: 題目與選項含 | tab 引號 反斜線 \$(…) 原樣存取、不執行" {
  local q=$'a|b\tc "d" \'e\' \\n $(touch PWNED) `touch PWNED2`'
  [ "$(dk-pending add "$q" "$q" 'x\y')" = 1 ]
  run dk-pending
  [ "$output" = "1. [login] $q
   A（建議）$q
   B x\\y" ]
  [ ! -e PWNED ]; [ ! -e PWNED2 ]
}

@test "AC1: 並行新增不撞號" {
  local i pids=""
  for i in 1 2 3 4 5 6 7 8; do dk-pending add "題$i" a b > "out$i" 3>&- & pids="$pids $!"; done
  for i in $pids; do wait "$i"; done
  [ "$(cat out1 out2 out3 out4 out5 out6 out7 out8 | sort -n | tr '\n' ' ')" = "1 2 3 4 5 6 7 8 " ]
  [ "$(dk-pending | grep -c '^[0-9][0-9]*\. \[')" -eq 8 ]
}

@test "AC1: 新增發桌面通知；通知失敗不影響結果" {
  dk-pending add "通知我" a b
  grep -q '^notification show dkbo: 待決 1 ' "$HERDR_STUB_LOG"
  HERDR_STUB_FAIL="notification show" run dk-pending add "壞掉也行" a b
  [ "$status" -eq 0 ]; [ "$output" = 2 ]
}

# ---- AC2 --------------------------------------------------------------------------------------
# 領導通知是背景送的：等某個檔案出現某個字串，最多約 10 秒
wait_grep() { # PATTERN FILE
  local i=0
  while [ $i -lt 100 ]; do grep -q -- "$1" "$2" 2>/dev/null && return 0; sleep 0.1; i=$((i+1)); done
  echo "wait_grep: $2 一直沒有 $1" >&2; return 1
}
# 三題：1、2 是選擇題，3 是授權
three() { dk-pending add "甲" "紅" "綠"; dk-pending add "乙" "大" "中" "小"; dk-pending add --auth "放行"; }
proc_lines() { sed -n 's/^[0-9T:-]* \(pending-\)/\1/p' "$d/process.md"; }

@test "AC2: answer 整批寫入（空白或逗號、不分大小寫）、process.md 記行、背景通知領導且不帶題目" {
  three
  run dk-pending answer "1b, 2C"; [ "$status" -eq 0 ]
  [ "$(proc_lines)" = "pending-answer 1B: 甲 → 綠
pending-answer 2C: 乙 → 小" ]
  grep -Eq '^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2} pending-answer 1B: ' "$d/process.md"
  wait_grep 'leader-login -> leader-login \[DECISION\]' "$d/messages.log"
  grep -q '^agent prompt leader-login \[DECISION\] from leader-login: 待決 1B、2C 已回答，見 process.md$' "$HERDR_STUB_LOG"
  [ "$(grep -c '^agent prompt ' "$HERDR_STUB_LOG")" -eq 1 ]
  run dk-pending
  [ "$output" = "3. [login] 放行
   需要授權：請用一句話講明同意什麼" ]
  run dk-pending list --all
  [[ "$output" == *"   → 已答 B：綠"* ]]; [[ "$output" == *"   → 已答 C：小"* ]]; [[ "$output" == *"3. [login] 放行"* ]]
}

@test "AC2: answer 有一個不成立就整批不寫、exit 2 並逐條說明" {
  three; dk-pending answer 1A
  wait_grep 'leader-login \[DECISION\]' "$d/messages.log"
  before=$(cksum "$log" "$d/process.md")
  run dk-pending answer "9A 1B 2D 3A xx"; [ "$status" -eq 2 ]
  [[ "$output" == *"沒有編號 9"* ]]; [[ "$output" == *"1 已經決定過"* ]]; [[ "$output" == *"2 沒有選項 D"* ]]
  [[ "$output" == *"3 是授權項"* ]]; [[ "$output" == *"看不懂「xx」"* ]]
  run dk-pending answer "2A 3A"; [ "$status" -eq 2 ]
  run dk-pending answer "2A 2B"; [ "$status" -eq 2 ]; [[ "$output" == *"2 在同一批出現兩次"* ]]
  run dk-pending answer "2A 99999999999999999999A"; [ "$status" -eq 2 ]
  run dk-pending answer " , "; [ "$status" -eq 2 ]
  run dk-pending answer; [ "$status" -eq 2 ]
  [ "$(cksum "$log" "$d/process.md")" = "$before" ]
}

@test "AC2: grant 只收授權項上的一句原話" {
  three
  local bad
  for bad in "" "   " "好" "  同意啦  " "1A" "3b" "1A 3B" "1A,3B" $'同意放行\n關卡一'; do
    run dk-pending grant 3 "$bad"; [ "$status" -eq 2 ] || { echo "收了: $bad"; false; }
  done
  run dk-pending grant 1 "同意放行這一題"; [ "$status" -eq 2 ]; [[ "$output" == *"不是授權項"* ]]
  run dk-pending grant 9 "同意放行這一題"; [ "$status" -eq 2 ]
  run dk-pending grant x "同意放行這一題"; [ "$status" -eq 2 ]
  run dk-pending grant 3; [ "$status" -eq 2 ]
  run dk-pending grant 3 "同意放行" 多的; [ "$status" -eq 2 ]
  [ -z "$(proc_lines)" ]
  run dk-pending grant 3 '  同意放行 $(touch PWNED) "這一次"  '; [ "$status" -eq 0 ]
  [ "$(proc_lines)" = 'pending-grant 3: 放行 → 同意放行 $(touch PWNED) "這一次"' ]; [ ! -e PWNED ]
  run dk-pending grant 3 "再同意一次"; [ "$status" -eq 2 ]; [[ "$output" == *"已經決定過"* ]]
  wait_grep 'leader-login \[DECISION\] 待決 3 已授權，見 process.md' "$d/messages.log"
}

@test "grant 不收開工時就說過的話：需求原文、佇列的開始原話；看過之後新說的才收" {
  three; local q="$DK_ROOT/.sessions/queue/login"; mkdir -p "$q"
  echo "開始，照 /dkbo-auto 一路做到合併，中間不用問我。" > "$q/words"
  printf '人的原話：照需求做到底，不用等我。\n\n一、登入\n' > "$d/request.md"
  local bad; for bad in "一路做到合併，中間不用問我" "開始， 照 /dkbo-auto 一路做到合併，中間不用問我。" "照需求做到底，不用等我"; do
    run dk-pending grant 3 "$bad"; [ "$status" -eq 2 ] || { echo "收了: $bad"; false; }
    [[ "$output" == *"開工時就說過"* ]]
  done
  [ -z "$(proc_lines)" ]
  run dk-pending grant 3 "同意用兩波開工"; [ "$status" -eq 0 ]
}

@test "AC2: drop 兩類都能用，原因不得為空" {
  three
  run dk-pending drop 1 ""; [ "$status" -eq 2 ]
  run dk-pending drop 1 $'a\nb'; [ "$status" -eq 2 ]
  run dk-pending drop 1; [ "$status" -eq 2 ]
  run dk-pending drop 1 "不做了"; [ "$status" -eq 0 ]
  run dk-pending drop 3 "不同意"; [ "$status" -eq 0 ]
  [ "$(proc_lines)" = "pending-drop 1: 甲 — 不做了
pending-drop 3: 放行 — 不同意" ]
  run dk-pending drop 1 "再撤一次"; [ "$status" -eq 2 ]
  run dk-pending list --all; [[ "$output" == *"   → 已撤回：不做了"* ]]
  wait_grep '待決 1 已撤回' "$d/messages.log"; wait_grep '待決 3 已撤回' "$d/messages.log"
}

@test "AC2: 員工 pane 不能 answer／grant／drop" {
  three; before=$(cksum "$log")
  local args
  for args in "answer 1A" "grant 3 同意放行這次" "drop 1 不要"; do
    # shellcheck disable=SC2086
    DK_AGENT=login-backend run dk-pending $args
    [ "$status" -eq 2 ]; [[ "$output" == *"員工"* ]]
  done
  [ "$(cksum "$log")" = "$before" ]; [ -z "$(proc_lines)" ]
}

# 已結案＝任務資料夾沒有 .panes（brief 的名詞定義；dk-task-close 每條結案路徑都刪它）
folder_sum() { find "$d" -type f | sort | xargs cksum; }

@test "AC2: 任務已結案或沒有綁定任務就不寫任務資料夾、不通知" {
  dk-pending add --auth "放行"; dk-pending add --auth "放行二"; dk-pending add --auth "放行三"
  dk-pending add --task - "沒任務" a b
  rm "$d/.panes"
  local end n=1 before
  for end in "merged abc1234" "in-tree abc1234" "abandoned: 不做"; do
    echo "2026-09-10T10:00 task-close $end" > "$d/process.md"
    before=$(folder_sum)
    run dk-pending grant "$n" "同意放行這次"; [ "$status" -eq 0 ]
    [[ "$output" == *"任務已結案：要改就排進佇列（dk-queue add）"* ]]
    [ "$(folder_sum)" = "$before" ]
    n=$((n+1))
  done
  run dk-pending answer 4A; [ "$status" -eq 0 ]
  [[ "$output" == *"沒有綁定任務：由轉達的人接著處理"* ]]
  refute_grep '^agent ' "$HERDR_STUB_LOG"
}

@test "AC2: 沒有 .panes 就算已結案，process.md 有沒有結案行都一樣" {
  dk-pending add --auth "放行"; rm "$d/.panes"
  local before; before=$(folder_sum)
  run dk-pending grant 1 "同意放行這次"; [ "$status" -eq 0 ]
  [[ "$output" == *"任務已結案：要改就排進佇列（dk-queue add）"* ]]
  [ "$(folder_sum)" = "$before" ]
  refute_grep '^agent ' "$HERDR_STUB_LOG"
}

@test "AC2: 合併失敗不算結案（.panes 還在），照樣記行" {
  dk-pending add --auth "放行"
  printf '2026-09-10T10:00 task-close merge-failed merged: failed: main\n2026-09-10T10:01 task-close local-changes: main\n' > "$d/process.md"
  run dk-pending grant 1 "同意放行這次"; [ "$status" -eq 0 ]
  [ "$(proc_lines)" = "pending-grant 1: 放行 → 同意放行這次" ]
  wait_grep 'leader-login \[DECISION\]' "$d/messages.log"
}

@test "AC2: 領導送不到就記 undelivered，前景不等" {
  dk-pending add --auth "放行"
  HERDR_STUB_MISSING="leader-login wB:p1" DK_MSG_TRIES=2 DK_MSG_RETRY_SEC=1 run dk-pending grant 1 "同意放行這次"
  [ "$status" -eq 0 ]
  refute_grep 'undelivered' "$d/process.md"
  wait_grep '^[0-9T:-]* undelivered leader-login \[DECISION\]$' "$d/process.md"
}

@test "AC2: 不在 herdr 裡也能決定，直接記 undelivered" {
  dk-pending add --auth "放行"
  HERDR_ENV=0 run dk-pending grant 1 "同意放行這次"; [ "$status" -eq 0 ]
  grep -q ' undelivered leader-login \[DECISION\]$' "$d/process.md"
}
