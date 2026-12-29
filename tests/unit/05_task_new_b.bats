load ../helpers
load 05_task_new
# 05_task_new.bats 的後半（拆成兩檔讓 CI 能分開同時跑）。
@test "brloop AC3: 4 輪未收斂帶 --over-cap 但結案方式不合法 → 擋，兩行都沒有" {
  newtask; rounds_of 4 4 3 2; sed -i "s/^結案方式：.*/結案方式：全自動/" "$d/brief.md"
  run dk-task-new login --gate1 --over-cap "照現狀做"; [ "$status" -eq 1 ]
  refute_grep 'over-cap' "$d/process.md"; refute_grep 'gate1 approved' "$d/process.md"
}
@test "brloop AC3: 已收斂帶 --over-cap → 擋" {
  newtask; bl "round 1 p1"; rep p1 1 '可以開工'; bl "verdict p1: 可以開工"
  run dk-task-new login --gate1 --over-cap "照現狀做"; [ "$status" -eq 1 ]
  refute_grep 'over-cap' "$d/process.md"; refute_grep 'gate1 approved' "$d/process.md"
}
@test "brloop AC3: 原話為空、含換行或特殊字元、不帶 --gate1 → 擋且 process 行數不變" {
  newtask; rounds_of 4 4 3 2; n=$(wc -l < "$d/process.md")
  for t in "" $'照現狀\n做' 'a"b' 'a$b' 'a`b' 'a\b'; do
    run dk-task-new login --gate1 --over-cap "$t"; [ "$status" -eq 1 ]
    [ "$(wc -l < "$d/process.md")" -eq "$n" ]
  done
  run dk-task-new login --over-cap "照現狀做"; [ "$status" -eq 1 ]
  [ "$(wc -l < "$d/process.md")" -eq "$n" ]
}
@test "lanes AC6: 中第 1 輪必改 2、逐條交代（分兩行）→ 過，settled 各條印到 stdout" {
  lvtask 中; rounds_of 2; bl "settled 1: p1#1: 補了 AC3"; bl "settled 1: p1#2: 不採納，見 ruling"
  out=$(dk-task-new login --gate1 2>/dev/null)
  [[ "$out" == *"p1#1: 補了 AC3"* ]]; [[ "$out" == *"p1#2: 不採納，見 ruling"* ]]
  grep -Eq '^[^ ]+ gate1 approved$' "$d/process.md"
}
@test "lanes AC6: 兩位 reviewer 寫在同一行，每位的必改都交代 → 過；中（人指定）同 中" {
  lvtask '中（人指定）'; bl "round 1 p1 p2"; rep p1 1 '要改 1 處'; rep p2 1 '要改 2 處'; bl "verdict p1: 要改 1 處 / p2: 要改 2 處"
  bl "settled 1: p1#1: 改了 / p2#1: /login 改回 400 / p2#2: 補檢查方法"
  g1; [ "$status" -eq 0 ]; [[ "$output" == *"p2#1: /login 改回 400"* ]]
}
@test "lanes AC6: 大第 1 輪逐條交代 → 仍擋，說明大要 2 個有效輪" {
  lvtask 大; rounds_of 1; bl "settled 1: p1#1: 改了"; g1; blocked "至少 2 個有效輪" "--recheck" "必改數走勢：第1輪 1"
}
@test "lanes AC6: 大第 2 輪必改 1、逐條交代 → 過" {
  lvtask 大; rounds_of 3 1; bl "settled 2: p1#1: 改了"; g1; [ "$status" -eq 0 ]
}
@test "lanes AC6: 大第 1 輪 skipped、第 2 輪有必改 → 擋（skipped 不算有效輪）" {
  lvtask 大; bl "round 1 p1"; bl "verdict p1: skipped (逾時)"; bl "round 2 p1"; rep p1 2 '要改 1 處'; bl "verdict p1: 要改 1 處"
  bl "settled 2: p1#1: 改了"; g1; blocked "至少 2 個有效輪"
}
@test "lanes AC6: 少交代一條 → 擋並點名是哪一條；空白的交代不算" {
  lvtask 中; rounds_of 3; bl "settled 1: p1#1: 改了 / p1#2:  / p1#4: 多的"; g1; blocked "p1#2" "p1#3" "brief-review settled 1:"
  refute_grep -F 'p1#1、' <<< "$output"
}
@test "lanes AC6: 自由文字裡提到的 p1#2: 不算交代；輪號寫錯也不算" {
  lvtask 中; rounds_of 2; bl "settled 1: p1#1: 改了，同 p1#2: 的做法"; bl "settled 2: p1#2: 改了"; g1; blocked "p1#2"
}
@test "review b-I2: 審的時候是大、沒有級別行或快照不在，審完改標中 → 要 2 個有效輪" {
  for was in 大 '大（人指定）' '' none; do
    teardown_project; setup_project
    lvtask "${was%none}"; rounds_of 1; bl "settled 1: p1#1: 改了"
    sed -i '/^級別：/d; s/^分支：.*/&\n級別：中/' "$d/brief.md"; [ "$was" != none ] || rm "$d/briefs/brief.r1.md"
    g1; blocked "至少 2 個有效輪" "brief.r1.md"
  done
}
@test "review b-I2: 審的時候是大，人改成中（人指定）→ 1 輪可收尾；標中而已審 2 輪 → 可收尾" {
  lvtask 大; rounds_of 1; bl "settled 1: p1#1: 改了"; sed -i 's/^級別：.*/級別：中（人指定）/' "$d/brief.md"
  g1; [ "$status" -eq 0 ]
  teardown_project; setup_project
  lvtask 大; rounds_of 2 1; bl "settled 2: p1#1: 改了"; sed -i 's/^級別：.*/級別：中/' "$d/brief.md"
  g1; [ "$status" -eq 0 ]
}
@test "review b-Minor: 照抄範例的 <怎麼處理> 不算交代" {
  lvtask 中; rounds_of 2; bl "settled 1: p1#1: <怎麼處理> / …"; bl "settled 1: p1#2: 改了"; g1; blocked "逐條交代：p1#1（"
}
@test "lanes AC6: 沒有級別行 → settled 齊全也擋，訊息與 process 照舊" {
  lvtask ""; rounds_of 1; g1; [ "$status" -eq 1 ]; before="$output"
  bl "settled 1: p1#1: 改了"; g1; blocked; [ "$output" = "$before" ]
}
@test "lanes AC6: verdict 之前寫的 settled 不算 → 擋" {
  lvtask 中; bl "round 1 p1"; rep p1 1 '要改 1 處'; bl "settled 1: p1#1: 改了"; bl "verdict p1: 要改 1 處"; g1; blocked "p1#1"
}
@test "lanes AC6: dk-brief-check 有 FAIL → 擋並印出 FAIL" {
  lvtask 中; rounds_of 1; bl "settled 1: p1#1: 改了"; sed -i '/^- \[ \] /d' "$d/brief.md"; g1; blocked "dk-brief-check" "FAIL 驗收標準"
}
@test "lanes AC6: 多條不成立一次全部列出" {
  lvtask 大; rounds_of 1; sed -i '/^- \[ \] /d' "$d/brief.md"; g1; blocked "至少 2 個有效輪" "p1#1" "FAIL 驗收標準"
}
@test "lanes AC6: 到上限而三條都成立 → 不帶 --over-cap 也能收尾；沒交代就照舊停下來交人" {
  lvtask 大; rounds_of 4 3 2 1; g1; blocked "已到上限 4 輪" "p1#1"
  bl "settled 4: p1#1: 改了"; g1; [ "$status" -eq 0 ]; refute_grep over-cap "$d/process.md"
}
@test "lanes AC6: 帶 --over-cap 照舊判，不看收尾" {
  lvtask 中; rounds_of 1; bl "settled 1: p1#1: 改了"; g1 --over-cap 照現狀; blocked "未到上限"
}
@test "lanes AC6: 帶 --auto 的非佇列任務不收尾" {
  lvtask 中; rounds_of 1; bl "settled 1: p1#1: 改了"; g1 --auto; blocked "沒收斂"
}
@test "lanes AC6: settled 行不算一輪、不改必改數" {
  newtask; rounds_of 2; bl "settled 1: p1#1: 要改 9 處 / p1#2: 可以開工"
  out=$( . "$DK_ROOT/lib/common.sh"; . "$DK_ROOT/lib/review.sh"; dk_brief_rounds "$d"; dk_brief_events "$d" | tail -1 | cut -d' ' -f2 )
  [ "$out" = $'1 2 p1\nsettled' ]
}
@test "lanes AC7: 四個級別值各記一行 level，在 gate1 approved 的前一行；之後改 brief 不影響" {
  for v in 中 大 '中（人指定）' '大（人指定）'; do
    teardown_project; setup_project
    lvtask "$v"; bl "skipped: 測試"; g1; [ "$status" -eq 0 ]
    [ "$(tail -3 "$d/process.md" | cut -d' ' -f2-)" = "level $v"$'\ngate1 approved\nfinish wait' ]
    sed -i 's/^級別：.*/級別：大/' "$d/brief.md"; [ "$(grep -c "^[^ ]* level $v\$" "$d/process.md")" -eq 1 ]
  done
}
@test "lanes AC7: level 行在 over-cap 行之前，over-cap 仍緊接 gate1 approved" {
  lvtask 大; rounds_of 4 4 3 2; g1 --over-cap 照現狀; [ "$status" -eq 0 ]
  [ "$(tail -4 "$d/process.md" | cut -d' ' -f2-)" = $'level 大\nbrief-review over-cap: 照現狀\ngate1 approved\nfinish wait' ]
}
@test "lanes AC7: 級別值不合法（含空值）→ exit 1，process 行數不變" {
  for v in 小 '' '大(人指定)'; do
    teardown_project; setup_project
    lvtask 大; sed -i "s/^級別：.*/級別：$v/" "$d/brief.md"; bl "skipped: 測試"; n=$(wc -l < "$d/process.md")
    g1; blocked "級別" "中（人指定）"; [ "$(wc -l < "$d/process.md")" -eq "$n" ]
  done
}
@test "lanes AC7: 沒有級別行 → 不記 level" {
  lvtask ""; bl "skipped: 測試"; g1; [ "$status" -eq 0 ]; refute_grep ' level ' "$d/process.md"
}
@test "lanes AC9: 級別：中 端到端：第 1 輪必改 2 → verdict → 擋 → 改 brief、記 settled → 過" {
  lvtask 中; printf '人要一個登入功能，空密碼要擋掉。\n' > "$d/request.md"
  dk-brief-review --kinds claude >/dev/null; rep p1 1 '要改 2 處'; bl "verdict p1: 要改 2 處（全部採納）"; : > "$d/.panes"
  g1; blocked "p1#1" "p1#2"
  sed -i 's/空密碼回 400/空密碼與空帳號都回 400/' "$d/brief.md"; dk-brief-check
  bl "settled 1: p1#1: 空帳號也擋 / p1#2: 補了檢查方法"
  g1; [ "$status" -eq 0 ]; [[ "$output" == *"p1#2: 補了檢查方法"* ]]
  grep -Eq '^[^ ]+ level 中$' "$d/process.md"; grep -Eq '^[^ ]+ gate1 approved$' "$d/process.md"
}

@test "subworker AC1: 預設 panes；設定沒有這個鍵也是；凍結進 .task.env 並記 process" {
  sed -i '/^DK_WORKERS=/d' "$DK_ROOT/settings.env"
  DK_WORKERS=subagents run dk-task-new login x; [ "$status" -eq 0 ]; [ "$output" = "$(td)" ]
  grep -qx 'DK_TASK_WORKERS="panes"' "$(td)/.task.env"; grep -Eq '^[^ ]+ workers panes$' "$(td)/process.md"
}
@test "subworker AC1/AC8: 設定是 subagents → 沒有 herdr 也開得了題，綁在 cc-<session>，之後改設定不影響" {
  no_herdr; claude_host sess-a; set_workers subagents
  run dk-task-new login x; [ "$status" -eq 0 ] || { echo "$output"; false; }
  [ "$output" = "$(td)" ]; [ "$(cat "$DK_ROOT/.sessions/cc-sess-a")" = "$(basename "$(td)")" ]
  grep -qx 'DK_TASK_WORKERS="subagents"' "$(td)/.task.env"; grep -Eq '^[^ ]+ workers subagents$' "$(td)/process.md"
  grep -q '| x | task | planning |' "$DK_ROOT/tasks/INDEX.md"
  set_workers panes; . "$DK_ROOT/lib/common.sh"; dk_subagents
  dk-process "brief-review skipped: 測試"
  run dk-task-new login --gate1; [ "$status" -eq 0 ] || { echo "$output"; false; }
  grep -Eq '^[^ ]+ gate1 approved$' "$(td)/process.md"
}
@test "subworker AC1: 旗標蓋過設定；在 herdr 裡開子代理任務不叫 herdr、不起守望" {
  claude_host; unset DK_NO_WATCH
  run dk-task-new login x --workers subagents; [ "$status" -eq 0 ] || { echo "$output"; false; }
  grep -qx 'DK_TASK_WORKERS="subagents"' "$(td)/.task.env"; [ ! -s "$HERDR_STUB_LOG" ] || { stub_calls; false; }
  grep -qx 'DK_WATCH_PID=""' "$(td)/.task.env"; [ "$(cat "$DK_ROOT/.sessions/wB:p1")" = "$(basename "$(td)")" ]
  export DK_NO_WATCH=1; set_workers subagents
  run dk-task-new pay y --workers panes; [ "$status" -eq 0 ]; grep -qx 'DK_TASK_WORKERS="panes"' "$(td pay)/.task.env"
}
@test "subworker AC1: 值不合法（設定或旗標）→ exit 1、不留任務資料夾" {
  claude_host
  local a
  for a in pane "" 'subagents x'; do
    run dk-task-new login x --workers "$a"; [ "$status" -eq 1 ]; [[ "$output" == *"panes"*"subagents"* ]]; [ ! -e "$(td)" ]
  done
  run dk-task-new login x --workers; [ "$status" -eq 1 ]; [ ! -e "$(td)" ]
  set_workers tabs; run dk-task-new login x; [ "$status" -eq 1 ]; [[ "$output" == *DK_WORKERS* ]]; [ ! -e "$(td)" ]
}
@test "subworker: --workers 不能跟 --gate1 一起用（模式開了就凍結）" {
  dk-task-new login x >/dev/null
  run dk-task-new login --gate1 --workers subagents; [ "$status" -eq 1 ]; [[ "$output" == *"--workers"* ]]
}
@test "subworker: 多窗格任務沒有 herdr 照舊擋下" {
  no_herdr; claude_host
  run dk-task-new login x; [ "$status" -eq 1 ]; [[ "$output" == "dk: not running inside herdr"* ]]; [ ! -e "$(td)" ]
}
@test "auto: 在 herdr 裡開多窗格、不在就開子代理；設定與旗標都認；選好就凍結" {
  claude_host; set_workers auto
  run dk-task-new login x; [ "$status" -eq 0 ] || { echo "$output"; false; }
  grep -qx 'DK_TASK_WORKERS="panes"' "$(td)/.task.env"
  no_herdr; run dk-task-new pay y; [ "$status" -eq 0 ] || { echo "$output"; false; }
  grep -qx 'DK_TASK_WORKERS="subagents"' "$(td pay)/.task.env"; grep -Eq '^[^ ]+ workers subagents$' "$(td pay)/process.md"
  set_workers panes; run dk-task-new cart z --workers auto; [ "$status" -eq 0 ]; grep -qx 'DK_TASK_WORKERS="subagents"' "$(td cart)/.task.env"
}
@test "auto: 寫死 panes 又不在 herdr → 照舊擋下，並說出改成 auto" {
  no_herdr; claude_host; set_workers panes
  run dk-task-new login x; [ "$status" -eq 1 ]; [[ "$output" == *'DK_WORKERS="auto"'* ]]; [ ! -e "$(td)" ]
}
@test "auto: 新安裝的設定預設是 auto" { grep -q '^DK_WORKERS="auto"' "$REPO_ROOT/.dkbo/templates/seed/settings.seed.env"; }
@test "subworker AC2: 佇列任務固定多窗格：預設是 subagents 時印一行說明；明寫旗標 exit 1" {
  claude_host; set_workers subagents; mkdir -p "$DK_ROOT/.sessions/queue/login"
  run dk-task-new login x --workers subagents; [ "$status" -eq 1 ]; [[ "$output" == *"佇列"* ]]; [ ! -e "$(td)" ]
  dk-task-new login x >"$PROJECT/out" 2>"$PROJECT/err"
  [ "$(cat "$PROJECT/out")" = "$(td)" ]; [ "$(grep -c '佇列' "$PROJECT/err")" -eq 1 ]
  grep -qx 'DK_TASK_WORKERS="panes"' "$(td)/.task.env"; grep -q '^agent rename wB:p1 leader-login$' "$HERDR_STUB_LOG"
}
@test "subworker AC3a: 不在 Claude Code、版本太舊或讀不到、沒有定義檔 → exit 1、說怎麼補、不留資料夾" {
  no_herdr; claude_host
  no() { [ "$status" -eq 1 ] || { echo "$output"; false; }; [[ "$output" == *"$1"* ]] || { echo "$output"; false; }; [ ! -e "$(td)" ]; [ ! -e "$DK_ROOT/.sessions/cc-sess-a" ]; }
  CLAUDECODE="" run dk-task-new login x --workers subagents; no "Claude Code"
  FAKE_CLAUDE_VERSION="2.1.291 (Claude Code)" run dk-task-new login x --workers subagents; no "2.1.292"
  FAKE_CLAUDE_VERSION="" run dk-task-new login x --workers subagents; no "claude --version"
  FAKE_CLAUDE_VERSION="2.1.292 (Claude Code)" run dk-task-new ok x --workers subagents; [ "$status" -eq 0 ]
  rm "$DK_ROOT/.sessions/cc-sess-a" "$PROJECT/.claude/agents/dkbo-worker.md"
  run dk-task-new login x --workers subagents; no ".dkbo/install.sh"; [[ "$output" == *"新 clone"* ]]
}
