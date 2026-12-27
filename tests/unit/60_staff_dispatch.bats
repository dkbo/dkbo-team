load ../helpers
bats_require_minimum_version 1.5.0
# 子代理模式的派工、訊息、審查、結波。herdr 一被呼叫就記檔並 exit 97，每條測試結束時檢查沒有人叫過它。
setup() {
  setup_project
  FIXTURE_STAFF=subagent; d=$(fixture_task login 使用者登入); fixture_brief "$d"
  unset HERDR_ENV HERDR_PANE_ID HERDR_WORKSPACE_ID HERDR_TAB_ID
  export CLAUDECODE=1 CLAUDE_CODE_SESSION_ID=s1 HOME="$PROJECT/home"
  basename "$d" > "$DK_ROOT/.sessions/cc-s1"
  mkdir -p "$PROJECT/fake" "$HOME"; HERDR_CALLED="$PROJECT/herdr-called"; export HERDR_CALLED
  printf '#!/bin/sh\necho "$*" >> "$HERDR_CALLED"\nexit 97\n' > "$PROJECT/fake/herdr"; chmod +x "$PROJECT/fake/herdr"
  PATH="$PROJECT/fake:$PATH"
}
teardown() { local rc=0; [ ! -s "$HERDR_CALLED" ] || { cat "$HERDR_CALLED"; rc=1; }; cd /; teardown_project; return "$rc"; }

row() { echo "login-$1 sub:${4:-a1} 100 $2 1 ${3:-1}" >> "$d/.panes"; }
wave() { sed -i "s/^DK_WAVE=.*/DK_WAVE=\"$1\"/" "$d/.task.env"; }
finish() { # MEMBER — state done、report 寫好
  printf 'status: done\ntouched: []\nreport: state/%s.report.md\nnotes: %s\n' "$1" "${2:-x}" > "$d/state/$1.md"
  printf '## 測試\n### 紅\na\nb\n### 綠\na\nb\n' > "$d/state/$1.report.md"
}
transcript() { # ID MODEL EFFORT
  local t="$HOME/.claude/projects/p/s0/subagents"; mkdir -p "$t"
  printf '%s\n' '{"type":"user","message":{"content":"x"}}' \
    "{\"type\":\"assistant\",\"effort\":\"$3\",\"message\":{\"model\":\"$2\"}}" '{"type":"assis' > "$t/agent-$1.jsonl"
}
herdr_task() { sed -i 's/^DK_TASK_STAFF=.*/DK_TASK_STAFF="herdr"/' "$d/.task.env"; export HERDR_ENV=1; PATH="${PATH#"$PROJECT/fake:"}"; }

@test "dk-spawn：寫 .panes、快照、process 兩行與派工單，不開 pane" {
  dk-wave-open 1 >/dev/null
  run --separate-stderr dk-spawn backend
  [ "$status" -eq 0 ]; [ "$output" = "login-backend sub:-" ]
  grep -Eq '^login-backend sub:- [0-9]{10} dev 1 1$' "$d/.panes"
  [ -f "$d/.blocked/login-backend.spawn" ]
  grep -q ' spawn login-backend (claude M)$' "$d/process.md"
  grep -q ' model 1 login-backend dev claude M sonnet/high$' "$d/process.md"
  f="$d/dispatch/backend.md"
  [[ "$stderr" == *"subagent_type: general-purpose"* ]]; [[ "$stderr" == *"model: sonnet"* ]]; [[ "$stderr" == *"effort: high"* ]]
  [[ "$stderr" == *"prompt: "*"$f"* ]]; [[ "$stderr" == *"dk-spawn --started login-backend <agentId>"* ]]
  run --separate-stderr dk-spawn qa --tier S; [ "$status" -eq 0 ]
  grep -Eq '^login-qa sub:- [0-9]{10} review 1 2$' "$d/.panes"
  grep -q '本波的 dev 成員是：backend' "$d/dispatch/qa.md"
}
@test "派工單自足：實際路徑、可直接貼的訊息指令、不靠環境變數" {
  dk-wave-open 1 >/dev/null; dk-spawn backend >/dev/null 2>&1; f="$d/dispatch/backend.md"
  for s in "cd $WORKTREE_PATH" "$DK_ROOT/roles/backend.md" "$DK_ROOT/PROTOCOL.md" "$DK_ROOT/PROJECT.md" "$d/briefs/backend.md" \
    "$d/state/backend.md" "$d/state/backend.report.md" \
    "DK_TASK_DIR=$d $DK_ROOT/bin/dk-msg --as login-backend leader \"[DONE] " \
    "取代" "只准跑下面的 dk-msg" dk-pending dk-ship dk-queue dk-wave-close dk-task-close "不跑 dk-whoami" "不開子代理" "三行以內" "### 紅"; do
    grep -qF -- "$s" "$f" || { echo "缺：$s"; false; }
  done
  # 照派工單貼的指令在什麼 DK_* 都沒有的 shell 裡跑得動
  finish backend
  cmd=$(grep -F ' leader "[DONE] ' "$f" | head -1)
  run env -u DK_ROOT -u DK_PROJECT_ROOT CLAUDE_CODE_SESSION_ID=other bash -c "cd / && $cmd"; echo "$output"; [ "$status" -eq 0 ]
  grep -q ' login-backend -> leader-login \[DONE\]' "$d/messages.log"
}
@test "三檔與 --model／--effort 覆寫都進 Agent 參數" {
  while read -r args model effort; do
    # shellcheck disable=SC2086
    run --separate-stderr dk-spawn backend ${args//,/ } --resume; [ "$status" -eq 0 ]
    [[ "$stderr" == *"model: $model"* ]]; [[ "$stderr" == *"effort: $effort"* ]]
    grep -q " model - login-backend dev claude [SML] $model/$effort resume$" "$d/process.md"
  done <<'T'
--tier,S haiku medium
--tier,M sonnet high
--tier,L opus medium
--tier,S,--model,sonnet sonnet medium
--tier,L,--effort,high opus high
T
  [ "$(grep -c '^login-backend ' "$d/.panes")" -eq 1 ]
}
@test "已在 .panes 又沒帶 --resume 就擋；--resume 與 --handoff 換成新的一列與派工單" {
  row backend dev; echo 'status: working' > "$d/state/backend.md"
  run dk-spawn backend; [ "$status" -ne 0 ]; [[ "$output" == *"--resume"* ]]; [ "$(grep -c . "$d/.panes")" -eq 1 ]
  run dk-spawn backend --resume; [ "$status" -eq 0 ]
  grep -q '^login-backend sub:- ' "$d/.panes"; [ "$(grep -c . "$d/.panes")" -eq 1 ]
  grep -q '從 state 檔續作' "$d/dispatch/backend.md"; [ "$(cat "$d/.blocked/login-backend.spawn")" = "$(cksum < "$d/state/backend.md")" ]
  run dk-spawn backend --handoff "修兩次沒好" --tier L; [ "$status" -eq 0 ]
  grep -q '接手的員工（換人原因：修兩次沒好）' "$d/dispatch/backend.md"; grep -qF "$DK_ROOT/methods/debugging.md" "$d/dispatch/backend.md"
  refute_grep -F '讀 $DK_ROOT' "$d/dispatch/backend.md"
  grep -q 'ruling: 換 claude/L 接手 login-backend 的修復 — 修兩次沒好' "$d/process.md"
  grep -q ' model - login-backend dev claude L opus/medium handoff$' "$d/process.md"
}
@test "worktree:false 的角色記 0 0，不擋開波；隔離的 reviewer 只能傳 leader" {
  run dk-spawn pm; [ "$status" -eq 0 ]; grep -Eq '^login-pm sub:- [0-9]+ dev 0 0$' "$d/.panes"
  grep -qF "cd $PROJECT" "$d/dispatch/pm.md"
  run dk-wave-open 1; [ "$status" -eq 0 ]
  dk-spawn reviewer a --isolated >/dev/null 2>&1; grep -q '只能傳給 leader' "$d/dispatch/reviewer-a.md"
}
@test "切片波號、熔斷、不在 Claude Code 裡照樣擋，什麼都不寫" {
  dk-wave-open 1 >/dev/null; cp "$d/process.md" "$d/p0"
  sed -i '1s/波 1/波 9/' "$d/briefs/backend.md"
  run dk-spawn backend; [ "$status" -ne 0 ]; [[ "$output" == *"第 9 波"* ]]
  run dk-spawn qa --tier X; [ "$status" -ne 0 ]
  printf 'claude %s exact x t a h\n' "$(($(date +%s) + 9999))" > "$DK_ROOT/.sessions/kinds-down"
  run dk-spawn qa --kind claude; [ "$status" -ne 0 ]; [[ "$output" == *"dk-kind up claude"* ]]
  rm -f "$DK_ROOT/.sessions/kinds-down"
  run env -u CLAUDECODE dk-spawn qa; [ "$status" -ne 0 ]; [[ "$output" == *"Claude Code"* ]]
  cmp "$d/process.md" "$d/p0"; [ ! -s "$d/.panes" ]; [ ! -d "$d/dispatch" ]
}
@test "AC6：角色 kind 不是 claude 就擋，明寫 --kind claude 才派" {
  sed -i 's/^kind: .*/kind: codex/' "$DK_ROOT/roles/backend.md"; cp "$d/process.md" "$d/p0"
  run dk-spawn backend; [ "$status" -ne 0 ]
  [[ "$output" == *"backend"* ]]; [[ "$output" == *"codex"* ]]; [[ "$output" == *"--kind claude"* ]]; [[ "$output" == *"herdr"* ]]
  cmp "$d/process.md" "$d/p0"; [ ! -s "$d/.panes" ]; [ ! -d "$d/dispatch" ]
  run dk-spawn backend --kind claude; [ "$status" -eq 0 ]
}
@test "AC6：dk-review 名單含非 claude 整批不派；全 claude 派得出去" {
  dk-wave-open 1 >/dev/null; mkdir -p "$d/waves"; echo diff > "$d/waves/1.diff"; cp "$d/process.md" "$d/p0"
  run dk-review --kinds "claude codex"; [ "$status" -ne 0 ]; [[ "$output" == *"codex"* ]]; [[ "$output" == *"--kinds claude"* ]]
  cmp "$d/process.md" "$d/p0"; [ ! -s "$d/.panes" ]
  run dk-review --kinds claude; [ "$status" -eq 0 ]
  grep -q ' review 1 spawned login-reviewer-a(claude)$' "$d/process.md"; grep -q '^login-reviewer-a sub:- ' "$d/.panes"
  [ -f "$d/dispatch/reviewer-a.md" ]; [[ "$output" == *"--started login-reviewer-a"* ]]
}
@test "AC6：dk-brief-review 預設名單含 codex 整批不派，--kinds claude 派得出去；--recheck 印續傳" {
  printf 'DK_REVIEW_KINDS="claude codex"\n' >> "$DK_ROOT/settings.env"; echo 要登入 > "$d/request.md"
  sed -i 's/kinds: claude codex/kinds: claude/' "$d/brief.md"
  run dk-brief-review; [ "$status" -ne 0 ]; [[ "$output" == *"codex"* ]]; [ ! -s "$d/.panes" ]; refute_grep 'brief-review' "$d/process.md"
  run dk-brief-review --kinds claude; [ "$status" -eq 0 ]; grep -q ' brief-review round 1 p1$' "$d/process.md"
  dk-spawn --started login-reviewer-p1 abc123 >/dev/null
  printf '## 結論\n要改 1 處\n' > "$d/state/reviewer-p1.report.md"; dk-process "brief-review verdict p1: 要改 1 處"
  run dk-brief-review --recheck --kinds codex; [ "$status" -ne 0 ]; refute_grep 'round 2' "$d/process.md"
  run dk-brief-review --recheck; [ "$status" -eq 0 ]
  [[ "$output" == *"to: abc123"* ]]; [[ "$output" == *"[TASK] from leader-login: 第 2 輪複看，見 briefs/reviewer-p1.r2.md"* ]]
  grep -q ' brief-review round 2 p1$' "$d/process.md"
}
@test "--started 記下 id；找不到人、id 不像樣、herdr 任務都擋" {
  row backend dev 1 -
  run dk-spawn --started backend abc123; [ "$status" -eq 0 ]; grep -q '^login-backend sub:abc123 100 dev 1 1$' "$d/.panes"
  run dk-spawn --started nobody abc; [ "$status" -ne 0 ]
  run dk-spawn --started backend 'a b'; [ "$status" -ne 0 ]
  run dk-spawn --started backend -; [ "$status" -ne 0 ]
  run dk-spawn --started backend; [ "$status" -ne 0 ]
  grep -q '^login-backend sub:abc123 ' "$d/.panes"
  refute_grep 'model-actual' "$d/process.md"    # 讀不到先不記
  herdr_task; run dk-spawn --started backend x1; [ "$status" -ne 0 ]
}
@test "AC9：環境變數會蓋掉 model／effort 就警告並記 process；一樣或沒設就不吭聲" {
  run dk-spawn backend; [[ "$output" != *"CLAUDE_CODE_EFFORT_LEVEL"* ]]
  CLAUDE_CODE_EFFORT_LEVEL=high run dk-spawn backend --resume; [[ "$output" != *"CLAUDE_CODE_EFFORT_LEVEL"* ]]
  refute_grep 'env-override' "$d/process.md"
  CLAUDE_CODE_EFFORT_LEVEL=low CLAUDE_CODE_SUBAGENT_MODEL_FORCE=1 CLAUDE_CODE_SUBAGENT_MODEL=haiku run dk-spawn backend --resume
  [ "$status" -eq 0 ]; [[ "$output" == *"CLAUDE_CODE_EFFORT_LEVEL"* ]]; [[ "$output" == *"CLAUDE_CODE_SUBAGENT_MODEL_FORCE"* ]]
  grep -q ' env-override login-backend effort high -> low$' "$d/process.md"
  grep -q ' env-override login-backend model sonnet -> haiku$' "$d/process.md"
}
@test "AC9：讀得到紀錄就在 --started 記實際值，結波不重記；讀不到的在結波補讀，再沒有記 unknown" {
  dk-wave-open 1 >/dev/null; dk-spawn backend >/dev/null 2>&1; dk-spawn qa >/dev/null 2>&1; dk-spawn reviewer a --isolated >/dev/null 2>&1
  transcript aa claude-opus-5-6 low
  dk-spawn --started backend aa >/dev/null; dk-spawn --started qa bb >/dev/null
  grep -q ' model-actual login-backend claude-opus-5-6/low$' "$d/process.md"; refute_grep 'model-actual login-qa' "$d/process.md"
  transcript bb claude-sonnet-5-5 high
  run dk-wave-close --agent login-reviewer-a; [ "$status" -eq 0 ]
  grep -q ' model-actual login-reviewer-a unknown$' "$d/process.md"; refute_grep '^login-reviewer-a ' "$d/.panes"
  finish backend; finish qa; dk-process "review 1 skipped: 測試"
  run dk-wave-close; [ "$status" -eq 0 ]; [[ "$output" == *"closed 2"* ]]; [ ! -s "$d/.panes" ]
  grep -q ' model-actual login-qa claude-sonnet-5-5/high$' "$d/process.md"
  [ "$(grep -c 'model-actual login-backend' "$d/process.md")" -eq 1 ]
  grep -q ' wave-close 1 tests .* 2 agents closed$' "$d/process.md"
}
@test "AC7：沒帶 --as 送 leader 擋下並提示；--as 不在 .panes 擋；herdr 任務不收 --as" {
  row backend dev
  run dk-msg leader "[DONE] 好了"; [ "$status" -ne 0 ]; [[ "$output" == *"--as"* ]]
  run dk-msg --as login-nobody leader "[DONE] 好了"; [ "$status" -ne 0 ]; [[ "$output" == *".panes"* ]]
  run dk-msg --as; [ "$status" -ne 0 ]
  [ ! -s "$d/messages.log" ]
  herdr_task; run dk-msg --as login-backend leader "[DONE] 好了"; [ "$status" -ne 0 ]; [[ "$output" == *"子代理"* ]]
  [ ! -s "$d/messages.log" ]
}
@test "AC7：reviewer 只能對 leader；送 leader 只落盤" {
  row reviewer-a review; row backend dev 2; row qa review 3
  run dk-msg --as login-reviewer-a backend "[BUG] x"; [ "$status" -eq 2 ]
  dk-process "spawn login-qa (claude M) isolated"
  run dk-msg --as login-qa backend "[BUG] x"; [ "$status" -eq 2 ]; [ ! -s "$d/messages.log" ]
  run dk-msg --as reviewer-a leader "[DONE] review 波 1: Important 0 條"; [ "$status" -eq 0 ]
  grep -q ' login-reviewer-a -> leader-login \[DONE\] review 波 1' "$d/messages.log"
}
@test "AC7：領導送員工落盤、重設指派、印 agentId 與全文" {
  wave 1; row backend dev 1 abc; finish backend; : > "$d/.blocked.x"; mkdir -p "$d/.blocked"; touch "$d/.blocked/wave-1.devdone"
  run dk-msg backend "[BUG] 空密碼回 500"; [ "$status" -eq 0 ]
  [[ "$output" == *"SendMessage"* ]]; [[ "$output" == *"to: abc"* ]]
  [[ "$output" == *"[BUG] from leader-login: 空密碼回 500（你已交付過"* ]]; [[ "$output" == *"轉送"*"不用再記"* ]]
  grep -q ' leader-login -> login-backend \[BUG\] 空密碼回 500$' "$d/messages.log"
  [ "$(awk '{print $3}' "$d/.panes")" -gt 100 ]; [ ! -f "$d/.blocked/wave-1.devdone" ]
  [ "$(cat "$d/.blocked/login-backend.spawn")" = "$(cksum < "$d/state/backend.md")" ]
  row qa review 2 -; run dk-msg qa "[TASK] 開測"; [ "$status" -eq 0 ]; [[ "$output" == *"--started login-qa"* ]]
  run dk-msg ghost "[TASK] x"; [ "$status" -ne 0 ]; refute_grep ghost "$d/messages.log"
}
@test "AC7：員工互送只落盤並提示由領導轉；qa 的 [BUG] 只在 qa 那一步記 rework" {
  wave 1; row backend dev 1 abc; row qa review 2 def
  run dk-msg --as login-qa backend "[BUG] 空密碼回 500"; [ "$status" -eq 0 ]; [[ "$output" == *"領導"* ]]; [[ "$output" != *"to: abc"* ]]
  grep -q ' login-qa -> login-backend \[BUG\] ' "$d/messages.log"; [ "$(awk 'NR==1{print $3}' "$d/.panes")" = 100 ]
  dk-msg backend "[BUG] 空密碼回 500" >/dev/null 2>&1
  [ "$(grep -c ' rework 1 backend qa$' "$d/process.md")" -eq 1 ]; [ "$(grep -c ' rework ' "$d/process.md")" -eq 1 ]
}
@test "AC7：dev 的 [DONE] 照舊檢查 state；本波 dev 交齊才記一次 dev-done，返工交回再記；timeline 有 dev 時長" {
  sed -i 's/^| 1 | 實作 | qa .*/&\n| 1 | 實作 | frontend-cart | 表單 | S | 可用 | |/' "$d/brief.md"
  finish backend 上一波; dk-wave-open 1 >/dev/null
  dk-spawn backend >/dev/null 2>&1; dk-spawn frontend cart >/dev/null 2>&1
  run dk-msg --as login-frontend-cart leader "[DONE] 好"; [ "$status" -eq 2 ]; [[ "$output" == *"status: done"* ]]
  finish frontend-cart; run dk-msg --as login-frontend-cart leader "[DONE] 好"; [ "$status" -eq 0 ]
  refute_grep 'dev-done' "$d/process.md"      # backend 還是上一波的 done
  finish backend 這一波; dk-msg --as login-backend leader "[DONE] 好"
  [ "$(grep -c ' dev-done wave 1$' "$d/process.md")" -eq 1 ]
  dk-msg --as login-backend leader "[DONE] 補一句"; [ "$(grep -c ' dev-done wave 1$' "$d/process.md")" -eq 1 ]
  dk-msg backend "[BUG] 錯" >/dev/null 2>&1; finish backend 修好; dk-msg --as login-backend leader "[FIXED] 根因是空值"
  [ "$(grep -c ' dev-done wave 1$' "$d/process.md")" -eq 2 ]
  run dk-timeline; [[ "$output" == *"| 波 1 |"*"0m | —"* ]]
}
@test "子代理模式不起守望；待派的提示不叫人開 tab" {
  unset DK_NO_WATCH; printf '#!/bin/sh\necho "$*" >> "%s"\n' "$PROJECT/watched" > "$DK_ROOT/bin/dk-watch"
  dk-wave-open 1 >/dev/null; dk-spawn backend >/dev/null 2>&1; dk-msg --ack; dk-msg backend "[TASK] x" >/dev/null 2>&1
  finish backend; dk-msg --as login-backend leader "[DONE] x"; [ ! -e "$PROJECT/watched" ]
  wave ""; sed -i 's/^DK_WORKTREE=.*/DK_WORKTREE=""/' "$d/.task.env"
  run dk-wave-open 2; [ "$status" -ne 0 ]; [[ "$output" == *"dk-leader login --run"* ]]; [[ "$output" != *"tab"* ]]
}
@test "重派帶上領導還沒被回的訊息；什麼都不做不算交件" {
  dk-wave-open 1 >/dev/null; dk-spawn backend >/dev/null 2>&1; dk-spawn --started backend old1 >/dev/null
  dk-msg backend "[TASK] 早就回過的" >/dev/null 2>&1; finish backend; dk-msg --as login-backend leader "[DONE] 好"
  run dk-msg backend "[BUG] 空密碼回 500"; [[ "$output" == *"先跑 dk-resume"* ]]; [[ "$output" != *"--resume"* ]]
  dk-msg backend "[DECISION] 用 400" >/dev/null 2>&1
  run dk-spawn backend --resume; [ "$status" -eq 0 ]; f="$d/dispatch/backend.md"
  grep -qF '[BUG] 空密碼回 500' "$f"; grep -qF '[DECISION] 用 400' "$f"; refute_grep '早就回過的' "$f"
  refute_grep '不要重做已完成的項目' "$f"; grep -q '先把 state 改成 `status: working`' "$f"
  dk-process "review 1 skipped: 測試"
  run dk-wave-close; [ "$status" -ne 0 ]; [[ "$output" == *"not done: login-backend"* ]]
  finish backend 修好; dk-msg --as login-backend leader "[FIXED] 根因是空值"
  run dk-spawn backend --handoff "再看一次"; refute_grep '空密碼回 500' "$f"      # 回過就不再帶
  run dk-wave-close; [ "$status" -ne 0 ]
  dk-msg --as login-backend leader "[DONE] 核對過，沒有要改的"
  run dk-wave-close; [ "$status" -eq 0 ]
}
@test "--resume 先補記舊那位的實際模型，讀不到記 unknown" {
  dk-spawn backend >/dev/null 2>&1; dk-spawn --started backend aa >/dev/null; transcript aa claude-opus-5-6 low
  dk-spawn backend --resume >/dev/null 2>&1
  grep -q ' model-actual login-backend claude-opus-5-6/low$' "$d/process.md"
  dk-spawn backend --resume >/dev/null 2>&1; grep -q ' model-actual login-backend unknown$' "$d/process.md"
}
@test "路徑含 & 時接手的派工單照樣是對的" {
  run bash -c 'DK_ROOT="/a&b"; . "$1"; dk_staff_ticket x backend /d /d/s 0 /d/b /d/r "" 換人 dev "" /w 0' _ "$DK_ROOT/lib/prompt.sh"
  [ "$status" -eq 0 ]; [[ "$output" == *"再讀 /a&b/methods/debugging.md"* ]]
}
@test "多 repo：工作目錄是他那個 repo 的 worktree，單子講明 <名>: 前綴" {
  setup_multirepo; d=$(HERDR_PANE_ID=x fixture_task multi 多repo); basename "$d" > "$DK_ROOT/.sessions/cc-s1"; fixture_brief "$d"
  sed -i 's#^| backend | src/api/\*\* |#| backend | api:src/** |#' "$d/brief.md"
  run dk-spawn backend; [ "$status" -eq 0 ]; f="$d/dispatch/backend.md"
  grep -qF "工作目錄：$PROJECT/.worktrees/multi/api" "$f"; grep -qF '「api:」這樣的' "$f"
}
@test "qa 送 dev 的 [BUG] 領導漏轉：dk-resume 看得到，dk-wave-close 擋；dev 回過就放行" {
  dk-wave-open 1 >/dev/null; dk-spawn backend >/dev/null 2>&1; dk-spawn qa >/dev/null 2>&1; dk-process "review 1 skipped: 測試"
  finish backend; dk-msg --as login-backend leader "[DONE] 好"
  dk-msg --as login-qa backend "[BUG] 空密碼回 500" >/dev/null; finish qa; dk-msg --as login-qa leader "[DONE] 驗完"
  run dk-resume login; [ "$status" -eq 0 ]; [[ "$output" != *"login-backend：已交件"* ]]; [[ "$output" == *"login-qa：已交件"* ]]
  sec=$(sed -n '/^## 未處理訊息/,/^## [^未]/p' <<< "$output"); [[ "$sec" == *"請轉給 login-backend：[BUG] 空密碼回 500"* ]]
  run dk-wave-close; [ "$status" -ne 0 ]; [[ "$output" == *"login-backend"*"[BUG]"*"dk-msg backend"*"[FIXED]"* ]]
  grep -q '^login-backend ' "$d/.panes"
  dk-spawn backend --resume >/dev/null 2>&1; grep -qF -- '- [BUG] 空密碼回 500' "$d/dispatch/backend.md"
  dk-msg backend "[BUG] 空密碼回 500" >/dev/null 2>&1     # 照原文轉送，不會列成兩則
  dk-spawn backend --resume >/dev/null 2>&1; [ "$(grep -c '空密碼回 500' "$d/dispatch/backend.md")" -eq 1 ]
  dk-msg --as login-backend qa "[FIXED] 根因是空值" >/dev/null     # 只回 qa、state 一字不動也算
  run dk-resume login; [[ "$output" == *"login-backend：已交件"* ]]
  run dk-wave-close; [ "$status" -eq 0 ]
}
@test "重派只帶本波開波之後的訊息" {
  dk-wave-open 1 >/dev/null
  echo "2020-01-01T00:00 leader-login -> login-backend [DECISION] 上一波的" > "$d/messages.log"
  dk-spawn backend >/dev/null 2>&1; dk-msg backend "[ANSWER] 這一波的" >/dev/null 2>&1
  dk-spawn backend --resume >/dev/null 2>&1
  grep -q '這一波的' "$d/dispatch/backend.md"; refute_grep '上一波的' "$d/dispatch/backend.md"
}
@test "沒收的人擋開波：沒有開著的波就叫人逐位 --agent，不跟 dk-wave-close 互指" {
  row reviewer-a review; row qa review 2
  run dk-wave-open 1; [ "$status" -ne 0 ]
  [[ "$output" == *"dk-wave-close --agent login-reviewer-a"* ]]; [[ "$output" == *"dk-wave-close --agent login-qa"* ]]
  wave 1; run dk-wave-open 2; [ "$status" -ne 0 ]; [[ "$output" == *"先 dk-wave-close"* ]]; [[ "$output" != *"--agent"* ]]
}
