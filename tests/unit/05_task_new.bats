load ../helpers
setup() { setup_project; }
teardown() { teardown_project; }

@test "task-new 只建任務資料夾：不切 worktree、不開 workspace，env、binding、index、rename 照舊" {
  # 0.10.0：worktree、分支、workspace 全延到 dk-leader --run（計畫完可能不做，不先付成本）。
  # 原本在這裡的 worktree／base 斷言原樣搬到 13_leader 的 --run 測試。
  run dk-task-new login "使用者登入" --from docs/plan.md
  [ "$status" -eq 0 ]
  d="$DK_ROOT/tasks/$(date +%Y-%m-%d)-login"; [ "$output" = "$d" ]
  [ -f "$d/brief.md" ]; [ -f "$d/process.md" ]; [ -f "$d/messages.log" ]; [ -d "$d/state" ]; [ -f "$d/.panes" ]
  grep -q '^# 使用者登入$' "$d/brief.md"; grep -q 'docs/plan.md' "$d/brief.md"; grep -q 'dk/login' "$d/brief.md"
  grep -q '交棒時建立' "$d/brief.md"
  grep -q '^DK_SHORT="login"$' "$d/.task.env"; grep -q '^DK_WORKTREE=""$' "$d/.task.env"
  grep -q '^DK_WORKSPACE="wB"$' "$d/.task.env"; grep -q '^DK_TASK_TAB=""$' "$d/.task.env"
  grep -q '^DK_ROOT_PANE="wB:p1"$' "$d/.task.env"
  grep -q '^DK_LEADER_PANE="wB:p1"$' "$d/.task.env"
  grep -q '^DK_BASE=""$' "$d/.task.env"; grep -q '^DK_WAVE=""$' "$d/.task.env"; grep -q '^DK_TABS=""$' "$d/.task.env"
  [ "$(cat "$DK_ROOT/.sessions/wB:p1")" = "$(basename "$d")" ]
  grep -q '| 使用者登入 | task | planning |' "$DK_ROOT/tasks/INDEX.md"
  refute_grep '^worktree create' "$HERDR_STUB_LOG"
  refute_grep '^workspace create' "$HERDR_STUB_LOG"
  [ ! -e "$WORKTREE_PATH" ]
  refute_grep -qx 'dk/login' <(git -C "$PROJECT" branch --format='%(refname:short)')
  grep -q '^agent rename wB:p1 leader-login$' "$HERDR_STUB_LOG"
  grep -q 'task-new login' "$d/process.md"
}
@test "task-new rejects bad short names and duplicates" {
  run dk-task-new Login x; [ "$status" -eq 1 ]
  run dk-task-new averyveryverylongname x; [ "$status" -eq 1 ]
  run dk-task-new login 'bad "quote'; [ "$status" -eq 1 ]
  run dk-task-new login 'abc\'; [ "$status" -eq 1 ]
  run dk-task-new login "with space & hash #1"; [ "$status" -eq 0 ]; grep -q '^DK_DISPLAY="with space & hash #1"$' "$output/.task.env"
  run dk-task-new login x; [ "$status" -eq 1 ]
}
@test "task-new tolerates agent rename failure" {
  HERDR_STUB_FAIL="agent rename" run dk-task-new login x
  [ "$status" -eq 0 ]
  grep -q '| x | task | planning |' "$DK_ROOT/tasks/INDEX.md"
  grep -q 'rename failed' "$DK_ROOT/tasks/$(date +%F)-login/process.md"
}
@test "task-new renames a pane whose agent carries some other name" {
  # e2e 實測：領導 pane 只要曾被命名過，rename 就被跳過，而 dk_leader_name 固定回
  # leader-<short> —— 員工的 dk-msg leader 與 dk-watch 推送全部靜默送不到（RESULTS-2026-09-11 ④）
  echo '{"result":{"agent":{"name":"dke2e"}}}' > "$HERDR_STUB_RESPONSES/agent_get.json"
  run dk-task-new login x; [ "$status" -eq 0 ]
  grep -q '^agent rename wB:p1 leader-login$' "$HERDR_STUB_LOG"
}
@test "task-new skips rename when already named leader-<short>" {
  echo '{"result":{"agent":{"name":"leader-login","agent_status":"idle","pane_id":"wB:p1"}}}' > "$HERDR_STUB_RESPONSES/agent_get.json"
  dk-task-new login x >/dev/null
  refute_grep '^agent rename' "$HERDR_STUB_LOG"
}
@test "dk-process appends to the bound task" {
  dk-task-new login x >/dev/null; dk-process "decision: 用現有 users 表"
  grep -Eq '^[0-9T:-]+ decision: 用現有 users 表$' "$DK_ROOT/tasks/$(date +%Y-%m-%d)-login/process.md"
}
@test "task-new --gate1 flips index to running" {
  dk-task-new login "使用者登入" >/dev/null
  dk-process "brief-review skipped: 單元測試"
  dk-task-new login --gate1
  grep -q '| 使用者登入 | task | running |' "$DK_ROOT/tasks/INDEX.md"
  grep -q 'gate1 approved' "$DK_ROOT/tasks/$(date +%Y-%m-%d)-login/process.md"
}
@test "task-new --gate1 on unknown short dies cleanly" {
  run dk-task-new nosuch --gate1; [ "$status" -eq 1 ]; [[ "$output" == *"no task nosuch"* ]]
}
@test "hyphenated short names do not collide" {
  dk-task-new brand-new x >/dev/null
  run dk-task-new new y; [ "$status" -eq 0 ]
  dk-process "brief-review skipped: 單元測試"
  run dk-task-new new --gate1; [ "$status" -eq 0 ]
  grep -q 'gate1 approved' "$DK_ROOT/tasks/$(date +%F)-new/process.md"
  refute_grep 'gate1 approved' "$DK_ROOT/tasks/$(date +%F)-brand-new/process.md"
}
@test "task-new 不理會 DK_WORKTREE_DIR，分支已存在也照建（切 worktree 是 dk-leader --run 的事）" {
  # DK_WORKTREE_DIR 與「分支已存在就拒絕」的斷言搬到 13_leader 的 --run 測試。
  DK_WORKTREE_DIR="$PROJECT/wt" run dk-task-new login x; [ "$status" -eq 0 ]; grep -q '^DK_WORKTREE=""$' "$output/.task.env"
  [ ! -e "$PROJECT/wt" ]
  git -C "$PROJECT" branch dk/pay
  run dk-task-new pay y; [ "$status" -eq 0 ]; [ -d "$DK_ROOT/tasks/$(date +%F)-pay" ]
  grep -q '^DK_WORKTREE=""$' "$output/.task.env"
}
@test "task-new --no-worktree 只記旗標，不碰 worktree 也不記 base" {
  run dk-task-new login x --no-worktree; [ "$status" -eq 0 ]
  grep -q '^DK_NO_WORKTREE="1"$' "$output/.task.env"
  grep -q '^DK_WORKTREE=""$' "$output/.task.env"; grep -q '^DK_BASE=""$' "$output/.task.env"
  [ ! -e "$WORKTREE_PATH" ]
}
@test "task-new 預設不寫 DK_NO_WORKTREE" {
  run dk-task-new login x; [ "$status" -eq 0 ]; grep -q '^DK_NO_WORKTREE=""$' "$output/.task.env"
}
@test "task-new 在後續步驟失敗時收乾淨資料夾與 .sessions（沒有 worktree 可收）" {
  rm "$DK_ROOT/templates/process.md"
  run dk-task-new login x; [ "$status" -ne 0 ]
  [ ! -e "$WORKTREE_PATH" ]
  refute_grep -qx "worktree $WORKTREE_PATH" <(git -C "$PROJECT" worktree list --porcelain)
  refute_grep -qx 'dk/login' <(git -C "$PROJECT" branch --format='%(refname:short)')
  [ ! -d "$DK_ROOT/tasks/$(date +%F)-login" ]; [ ! -f "$DK_ROOT/.sessions/wB:p1" ]
  cp "$REPO_ROOT/.dkbo/templates/process.md" "$DK_ROOT/templates/process.md"
  run dk-task-new login x; [ "$status" -eq 0 ]   # same short name works again afterwards
}

@test "task-new records a rename that reported success but never took effect" {
  # 下游專案 A 的 sw 任務：領導 pane 是人手開的 claude，21:29 的 rename 回了 rc=0 卻沒生效，
  # process.md 因此一片乾淨 —— 而整場 12 筆訊息全部投不到 leader-sw。
  # 只看 exit code 的守衛看不見這種靜默失敗，要把名字讀回來比對。
  HERDR_STUB_RENAME_NOOP=1 run dk-task-new login x
  [ "$status" -eq 0 ]
  grep -q 'rename 沒生效' "$DK_ROOT/tasks/$(date +%F)-login/process.md"
}
@test "task-new stays quiet when the rename did take" {
  run dk-task-new login x
  [ "$status" -eq 0 ]
  refute_grep 'rename' "$DK_ROOT/tasks/$(date +%F)-login/process.md"
}

@test "task-new 產出 request.md 空殼" {
  d=$(dk-task-new login "使用者登入")
  [ -s "$d/request.md" ]
  grep -q '使用者登入' "$d/request.md"
  grep -q '逐字' "$d/request.md"
}
@test "--from 指向檔案時把需求原文逐字複製進 request.md" {
  # 這行含 {{DISPLAY}} token：純 cp 會原樣留著它；若被人誤改成 dk_render "$from" 會被替換掉，測試才抓得到
  printf '第一行需求\n第二行需求，含 {{DISPLAY}} token\n' > "$PROJECT/req.txt"
  d=$(dk-task-new login "使用者登入" --from "$PROJECT/req.txt")
  [ "$(cat "$d/request.md")" = "$(cat "$PROJECT/req.txt")" ]
  grep -qF '{{DISPLAY}}' "$d/request.md"
  grep -q '來源：.*req.txt' "$d/brief.md"
}
@test "--from 指向不存在的檔時退回空殼，來源欄照舊" {
  d=$(dk-task-new login "使用者登入" --from "人在會議上口述")
  [ -s "$d/request.md" ]
  grep -q '來源：人在會議上口述' "$d/brief.md"
}
@test "brief 標頭指得到 request.md" {
  d=$(dk-task-new login "使用者登入")
  grep -q 'request.md' "$d/brief.md"
}

@test "gate1 拒絕沒有計畫審查裁定的任務" {
  dk-task-new login "使用者登入" >/dev/null
  run dk-task-new login --gate1
  [ "$status" -eq 1 ]; [[ "$output" == *"brief-review"* ]]
  refute_grep 'gate1 approved' "$DK_ROOT/tasks/$(date +%F)-login/process.md"
  refute_grep '| 使用者登入 | task | running |' "$DK_ROOT/tasks/INDEX.md"
}
@test "gate1 接受 brief-review skipped" {
  dk-task-new login "使用者登入" >/dev/null
  dk-process "brief-review skipped: 純文件任務"
  run dk-task-new login --gate1; [ "$status" -eq 0 ]
  grep -q 'gate1 approved' "$DK_ROOT/tasks/$(date +%F)-login/process.md"
}
@test "gate1 要求裁定交代每一位真的派出去的 reviewer" {
  d=$(dk-task-new login "使用者登入")
  dk-process "brief-review spawned login-reviewer-p1(claude) login-reviewer-p2(codex)"
  dk-process "brief-review verdict p1: ok"
  run dk-task-new login --gate1
  [ "$status" -eq 1 ]; [[ "$output" == *"p2"* ]]
  dk-process "brief-review verdict p1: ok / p2: skipped (逾時)"
  run dk-task-new login --gate1; [ "$status" -eq 0 ]
}
@test "gate1 看最後一行決定：verdict 之後補的 skipped 蓋過陳舊 verdict" {
  dk-task-new login "使用者登入" >/dev/null
  dk-process "brief-review spawned login-reviewer-p1(claude) login-reviewer-p2(codex)"
  dk-process "brief-review verdict p1: ok"
  run dk-task-new login --gate1; [ "$status" -eq 1 ]
  dk-process "brief-review skipped: 兩個 kind 都熔斷"
  run dk-task-new login --gate1; [ "$status" -eq 0 ]
  grep -q 'gate1 approved' "$DK_ROOT/tasks/$(date +%F)-login/process.md"
}
@test "gate1 不被 skipped 理由裡剛好提到 verdict 這幾個字誤判成裁定" {
  dk-task-new login "使用者登入" >/dev/null
  dk-process "brief-review spawned login-reviewer-p1(claude) login-reviewer-p2(codex)"
  dk-process "brief-review verdict p1: ok"
  dk-process "brief-review skipped: 忘記寫 brief-review verdict，直接跳過"
  run dk-task-new login --gate1; [ "$status" -eq 0 ]
  grep -q 'gate1 approved' "$DK_ROOT/tasks/$(date +%F)-login/process.md"
}
@test "gate1 看最後一行決定：skipped 之後補的 verdict 讓逐別名檢查重新生效" {
  dk-task-new login "使用者登入" >/dev/null
  dk-process "brief-review spawned login-reviewer-p1(claude) login-reviewer-p2(codex)"
  dk-process "brief-review skipped: 先跳過"
  dk-process "brief-review verdict p1: ok"
  run dk-task-new login --gate1
  [ "$status" -eq 1 ]; [[ "$output" == *"p2"* ]]
}
@test "gate1 拒絕還開著的計畫審查 pane" {
  d=$(dk-task-new login "使用者登入")
  dk-process "brief-review skipped: 測試"
  echo "login-reviewer-p1 wC:p9 $(date +%s) review 1 2" >> "$d/.panes"
  run dk-task-new login --gate1
  [ "$status" -eq 1 ]; [[ "$output" == *"login-reviewer-p1"* ]]; [[ "$output" == *"dk-wave-close --agent"* ]]
  : > "$d/.panes"
  run dk-task-new login --gate1; [ "$status" -eq 0 ]
}

# --- 開場的 dk_repos_check 便宜三項（AC2／AC4 的早失敗那一半，0.10.0）-----------
# 名字、第一個是主 repo、路徑是 git 根：三項都不必碰工作樹狀態，所以在建資料夾之前就驗。
# 「工作樹乾淨」留到 dk-leader --run 真的要從 HEAD 切 worktree 的那一刻（--no-clean）。

@test "task-new 在 DK_REPOS 名字不合法時拒絕，什麼都不建" {
  printf 'DK_REPOS="main=. Bad=%s"\n' "$PROJECT-api" >> "$DK_ROOT/settings.env"
  run dk-task-new login x; [ "$status" -eq 1 ]; [[ "$output" == *"Bad"* ]]
  [ ! -d "$DK_ROOT/tasks/$(date +%F)-login" ]
  [ ! -f "$DK_ROOT/.sessions/wB:p1" ]
}
@test "task-new 在第一個 repo 不是主 repo 時拒絕" {
  setup_multirepo
  sed -i "s#^DK_REPOS=.*#DK_REPOS=\"api=$REPO_API main=.\"#" "$DK_ROOT/settings.env"
  run dk-task-new login x; [ "$status" -eq 1 ]; [[ "$output" == *"主 repo"* ]]
  [ ! -d "$DK_ROOT/tasks/$(date +%F)-login" ]
}
@test "task-new 在 repo 路徑不是 git 根時拒絕並點名" {
  mkdir -p "$PROJECT-plain"
  printf 'DK_REPOS="main=. api=%s"\n' "$PROJECT-plain" >> "$DK_ROOT/settings.env"
  run dk-task-new login x; [ "$status" -eq 1 ]; [[ "$output" == *"api"* ]]
  rm -r "$PROJECT-plain"
}
@test "task-new 不驗工作樹乾不乾淨（--no-clean；那一項是 dk-leader --run 的事）" {
  setup_multirepo
  repo_dirty_tracked "$REPO_API"
  run dk-task-new login x; [ "$status" -eq 0 ]
  [ -d "$DK_ROOT/tasks/$(date +%F)-login" ]
}

# --- AC5 ⑦（rest 波 1 審查 Important 1）：第一對守望也走 --ensure（setsid、watch.log、鎖） ---
@test "AC5 ⑦: task-new 起的第一對守望走 --ensure：setsid 的 session 首領、寫 start 行、process 記啟動" {
  command -v setsid >/dev/null 2>&1 || skip "沒有 setsid"
  DK_NO_WATCH= run dk-task-new login 使用者登入; [ "$status" -eq 0 ]
  d="$output"; [ -d "$d" ]
  wpid=$(sed -n 's/^DK_WATCH_PID="\([0-9]*\)"$/\1/p' "$d/.task.env"); [[ "$wpid" =~ ^[0-9]+$ ]]
  epid=$(sed -n 's/^DK_EVENTS_PID="\([0-9]*\)"$/\1/p' "$d/.task.env"); [[ "$epid" =~ ^[0-9]+$ ]]
  [ "$(ps -o sid= -p "$wpid" | tr -d ' ')" = "$wpid" ]
  [ "$(ps -o sid= -p "$epid" | tr -d ' ')" = "$epid" ]
  grep -q "watch restarted (pid $wpid)" "$d/process.md"
  grep -q "events started (pid $epid)" "$d/process.md"
  wl="$DK_ROOT/.sessions/$(basename "$d").watch.log"
  ok=0; for _ in $(seq 1 30); do grep -Eq "^[0-9T:-]+ start poll pid $wpid\$" "$wl" 2>/dev/null && { ok=1; break; }; sleep 0.1; done
  [ "$ok" = 1 ] || { cat "$wl" >&2; false; }
  pkill -f "$PROJECT/.dkbo/bin/dk-watch" 2>/dev/null || true
}

# --- 結案方式：關卡①凍結成 DK_FINISH ----------------------------------------
gate1_with() { # 結案方式那一行的內容（空字串＝刪掉那一行）；建任務、改 brief、跑 --gate1，留下 $d 與 $status
  dk-task-new login "使用者登入" >/dev/null; d="$DK_ROOT/tasks/$(date +%F)-login"
  dk-process "brief-review skipped: 單元測試"
  if [ -n "$1" ]; then sed -i "s/^結案方式：.*/結案方式：$1/" "$d/brief.md"; else sed -i '/^結案方式：/d' "$d/brief.md"; fi
  run dk-task-new login --gate1
}
@test "gate1 結案方式：三個合法值各自凍結成 DK_FINISH 並記 finish 行，gate1 approved 行仍整行相等" {
  for pair in "等人:wait" "自動合併:merge" "自動合併並關 tab:merge-close"; do
    teardown_project; setup_project
    gate1_with "${pair%%:*}"; [ "$status" -eq 0 ]
    grep -q "^DK_FINISH=\"${pair##*:}\"\$" "$d/.task.env"
    grep -Eq "^[^ ]+ finish ${pair##*:}\$" "$d/process.md"
    grep -Eq '^[^ ]+ gate1 approved$' "$d/process.md"
    [ "$(grep -c 'gate1 approved' "$d/process.md")" -eq 1 ]
    # 緊接著：finish 行就在 gate1 approved 的下一行
    [ "$(grep -A1 'gate1 approved' "$d/process.md" | tail -1 | cut -d' ' -f2-)" = "finish ${pair##*:}" ]
  done
}
@test "gate1 結案方式：值不合法就擋下，沒有 gate1 approved、沒有 DK_FINISH" {
  gate1_with "全自動"; [ "$status" -eq 1 ]
  [[ "$output" == *"結案方式"* ]]; [[ "$output" == *"等人"* && "$output" == *"自動合併並關 tab"* ]]
  refute_grep 'gate1 approved' "$d/process.md"; refute_grep 'finish ' "$d/process.md"; refute_grep '^DK_FINISH=' "$d/.task.env"
  grep -q '| 使用者登入 | task | planning |' "$DK_ROOT/tasks/INDEX.md"
}
@test "gate1 結案方式：brief 沒有這一行（舊 brief）得 wait" {
  gate1_with ""; [ "$status" -eq 0 ]
  grep -q '^DK_FINISH="wait"$' "$d/.task.env"; grep -Eq '^[^ ]+ finish wait$' "$d/process.md"
}
@test "gate1 結案方式：凍結後改 brief 不影響 DK_FINISH，也不會被改寫" {
  # 執行領導會改 brief，不能讓它自己把等人改成自動合併
  gate1_with "等人"; [ "$status" -eq 0 ]
  sed -i "s/^結案方式：.*/結案方式：自動合併並關 tab/" "$d/brief.md"
  grep -q '^DK_FINISH="wait"$' "$d/.task.env"
}

# --- brloop：關卡①擋未收斂（AC2）與到上限照現狀開工（AC3）------------------------
bl() { dk-process "brief-review $*"; }
rep() { # ALIAS ROUND 結論行
  local f="$d/state/reviewer-$1.report.md"; [ "$2" = 1 ] || f="$d/state/reviewer-$1.r$2.report.md"
  mkdir -p "$d/state"; printf '## 結論\n%s\n' "$3" > "$f"
}
newtask() { dk-task-new login "使用者登入" >/dev/null; d="$DK_ROOT/tasks/$(date +%F)-login"; }
rounds_of() { # 「n1 n2 …」：p1 逐輪的必改數（每輪報告＋verdict），全都記在同一位 p1 身上
  local i=0 n
  for n in "$@"; do i=$((i+1)); bl "round $i p1"; rep p1 "$i" "要改 $n 處"; bl "verdict p1: 要改 $n 處"; done
}

@test "brloop AC2: 第 1 輪報告可以開工 → 過" {
  newtask; bl "round 1 p1"; rep p1 1 '可以開工'; bl "verdict p1: 可以開工"
  run dk-task-new login --gate1; [ "$status" -eq 0 ]; grep -q 'gate1 approved' "$d/process.md"
}
@test "brloop AC2: 第 1 輪要改 3 處 → 擋，輸出含走勢、報告路徑與 --recheck，不記 gate1 approved" {
  newtask; rounds_of 3
  run dk-task-new login --gate1; [ "$status" -eq 1 ]
  [[ "$output" == *"必改數走勢：第1輪 3"* ]]; [[ "$output" == *"--recheck"* ]]; [[ "$output" == *"第 2 輪"* ]]
  [[ "$output" == *"$d/state/reviewer-p1.report.md"* ]]; [[ "$output" == *"dk-brief-check"* ]]
  refute_grep 'gate1 approved' "$d/process.md"
}
@test "brloop AC2: 同一位 p1 兩輪 4 → 0 → 過" {
  newtask; rounds_of 4; bl "round 2 p1"; rep p1 2 '可以開工'; bl "verdict p1: 可以開工"
  run dk-task-new login --gate1; [ "$status" -eq 0 ]
}
@test "brloop AC2: 第 2 輪 p1 沒有 r2 報告、verdict 寫可以開工 → 擋（0 只能來自報告）" {
  newtask; rounds_of 4; bl "round 2 p1"; bl "verdict p1: 可以開工"
  run dk-task-new login --gate1; [ "$status" -eq 1 ]; [[ "$output" == *"第1輪 4"* ]]
}
@test "brloop AC2: verdict 寫 ok 但報告要改 1 處 → 擋" {
  newtask; bl "round 1 p1"; rep p1 1 '要改 1 處'; bl "verdict p1: ok"
  run dk-task-new login --gate1; [ "$status" -eq 1 ]; [[ "$output" == *"第1輪 1"* ]]
}
@test "brloop AC2: 要改 2 處的 verdict 之後補 skipped → 仍擋（skipped 蓋不過有必改的一輪）" {
  newtask; rounds_of 2; bl "skipped: 不想審了"
  run dk-task-new login --gate1; [ "$status" -eq 1 ]; [[ "$output" == *"第1輪 2"* ]]
  refute_grep 'gate1 approved' "$d/process.md"
}
@test "brloop AC2: verdict 只寫 p1、再補一條同樣只寫 p1 的 → 仍擋且點名 p2" {
  newtask; bl "round 1 p1 p2"; rep p1 1 '可以開工'
  bl "verdict p1: 可以開工"; bl "verdict p1: 可以開工（再說一次）"
  run dk-task-new login --gate1; [ "$status" -eq 1 ]; [[ "$output" == *"p2"* ]]
}
@test "brloop AC2: 自由文字「同 p2: 的意見」不算交代 p2" {
  newtask; bl "round 1 p1 p2"; rep p1 1 '可以開工'
  bl "verdict p1: 可以開工，同 p2: 的意見"
  run dk-task-new login --gate1; [ "$status" -eq 1 ]; [[ "$output" == *"沒有交代 reviewer p2"* ]]
}
@test "brloop AC2: 斜線前沒有空白的寫法照樣算交代 p2" {
  newtask; bl "round 1 p1 p2"; rep p1 1 '要改 4 處'; bl "verdict p1: 要改 4 處（全部採納）/ p2: 可以開工"
  bl "round 2 p1 p2"; rep p1 2 '可以開工'; rep p2 2 '可以開工'; bl "verdict p1: 可以開工（全部採納）/ p2: 可以開工"
  run dk-task-new login --gate1; [ "$status" -eq 0 ]
}
@test "brloop AC2: 舊制第 1 輪要改 2、--recheck 寫出 round 2 後記 skipped verdict → 仍擋，走勢含第1輪 2" {
  newtask; bl "spawned login-reviewer-p1(claude)"; bl "verdict p1: 要改 2"
  bl "round 2 p1"; bl "verdict p1: skipped (逾時)"
  run dk-task-new login --gate1; [ "$status" -eq 1 ]; [[ "$output" == *"必改數走勢：第1輪 2"* ]]
}
@test "brloop AC2: 開了第 2 輪卻沒有 verdict 也沒有 skipped → 擋（第 2 輪還沒裁定）" {
  newtask; rounds_of 2; bl "round 2 p1"
  run dk-task-new login --gate1; [ "$status" -eq 1 ]; [[ "$output" == *"第 2 輪還沒裁定"* ]]; [[ "$output" == *"p1"* ]]
}
@test "brloop AC2: 未結束一輪有 skipped，但有人已交出結論 → 仍擋" {
  newtask; rounds_of 2; bl "round 2 p1 p2"; rep p2 2 '要改 1 處'; bl "skipped: 熔斷"
  run dk-task-new login --gate1; [ "$status" -eq 1 ]; [[ "$output" == *"第 2 輪還沒裁定"* ]]; [[ "$output" == *"p2"* ]]
}
@test "brloop AC2: 未結束一輪全無報告加 skipped、前一輪收斂 → 過" {
  newtask; bl "round 1 p1"; rep p1 1 '可以開工'; bl "verdict p1: 可以開工"
  bl "round 2 p1"; bl "skipped: 再開一輪後 kind 全熔斷"
  run dk-task-new login --gate1; [ "$status" -eq 0 ]
}
@test "brloop AC2: 第一道閘範例改成單輪寫法；pane 閘提醒未收斂先 --recheck" {
  newtask
  run dk-task-new login --gate1; [ "$status" -eq 1 ]; [[ "$output" == *"brief-review verdict p1: 要改 N 處（…）"* ]]
  bl "skipped: 測試"; echo "login-reviewer-p1 wC:p9 $(date +%s) review 1 2" >> "$d/.panes"
  run dk-task-new login --gate1; [ "$status" -eq 1 ]; [[ "$output" == *"dk-brief-review --recheck"* ]]
}
@test "brloop AC2: 4 個有效輪仍未收斂 → 上限訊息與三個選項" {
  newtask; rounds_of 4 4 3 2
  run dk-task-new login --gate1; [ "$status" -eq 1 ]
  [[ "$output" == *"必改數走勢：第1輪 4 → 第2輪 4 → 第3輪 3 → 第4輪 2"* ]]
  [[ "$output" == *"已到上限 4 輪，停下來把走勢給人看，由人決定"* ]]
  [[ "$output" == *"--gate1 --over-cap"* ]]; [[ "$output" == *"dk-brief-review --recheck --over-cap"* ]]; [[ "$output" == *"dk-task-close --abandon"* ]]
  refute_grep 'gate1 approved' "$d/process.md"
}
@test "brloop AC3: 3 輪未收斂帶 --over-cap → 擋，訊息叫人再開一輪，沒有 over-cap 行" {
  newtask; rounds_of 4 3 2
  run dk-task-new login --gate1 --over-cap "照現狀做"; [ "$status" -eq 1 ]
  [[ "$output" == *"未到上限不能提前喊停"* ]]; [[ "$output" == *"dk-brief-review --recheck"* ]]
  refute_grep 'over-cap' "$d/process.md"; refute_grep 'gate1 approved' "$d/process.md"
}
@test "brloop AC3: 4 輪未收斂帶 --over-cap → 過，over-cap 行就在 gate1 approved 前一行" {
  newtask; rounds_of 4 4 3 2
  run dk-task-new login --gate1 --over-cap "照現狀做，剩下的執行時再修"; [ "$status" -eq 0 ]
  [ "$(grep -B1 'gate1 approved' "$d/process.md" | head -1 | cut -d' ' -f2-)" = "brief-review over-cap: 照現狀做，剩下的執行時再修" ]
  grep -Eq '^[^ ]+ gate1 approved$' "$d/process.md"
  [ "$(grep -A1 'gate1 approved' "$d/process.md" | tail -1 | cut -d' ' -f2-)" = "finish wait" ]
}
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

# --- lanes：收尾（AC6）、級別凍結（AC7）、端到端（AC9）------------------------------------
lvtask() { # 級別值（空字串＝沒有這一行）— 一份 dk-brief-check 會過的 brief
  newtask; fixture_brief "$d"
  sed -i "s/^- \[ \] .*/&（檢查：跑測試）/; /^| 2 | 實作/d" "$d/brief.md"
  [ -z "$1" ] || sed -i "s/^分支：.*/&\n級別：$1   （說明）/" "$d/brief.md"
  mkdir -p "$d/briefs"; cp "$d/brief.md" "$d/briefs/brief.r1.md"   # 第 1 輪的快照（真的跑時由 dk-brief-review 存）
}
g1() { run dk-task-new login --gate1 "$@"; }
blocked() { # 訊息片段… — exit 1、沒放行、沒記 level
  [ "$status" -eq 1 ] || { echo "status=$status $output"; return 1; }
  local s; for s in "$@"; do [[ "$output" == *"$s"* ]] || { echo "缺「$s」：$output"; return 1; }; done
  refute_grep -E '^[^ ]+ (gate1 approved|level .*)$' "$d/process.md"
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

# --- subworker：--workers 與凍結 ---------------------------------------------------------
td() { echo "$DK_ROOT/tasks/$(date +%F)-${1:-login}"; }
set_workers() { sed -i '/^DK_WORKERS=/d' "$DK_ROOT/settings.env"; echo "DK_WORKERS=\"$1\"" >> "$DK_ROOT/settings.env"; }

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
