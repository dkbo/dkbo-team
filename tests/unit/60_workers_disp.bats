load ../helpers
bats_require_minimum_version 1.5.0
# 子代理模式的派工、訊息、結波（AC8–AC13）。整檔沒有 HERDR_*；teardown 前一律斷言假 herdr 沒被叫過。
setup() {
  setup_project; d=$(fixture_task login 使用者登入); fixture_brief "$d"
  sed -i '/^DK_TASK_WORKERS=/d' "$d/.task.env"; echo 'DK_TASK_WORKERS="subagents"' >> "$d/.task.env"
  unset HERDR_ENV HERDR_PANE_ID HERDR_WORKSPACE_ID HERDR_TAB_ID CLAUDE_CODE_EFFORT_LEVEL
  export CLAUDE_CODE_SESSION_ID=sess-1; basename "$d" > "$DK_ROOT/.sessions/cc-sess-1"
  mkdir -p "$PROJECT/.claude/agents"
  printf -- '---\nname: dkbo-worker\ndisallowedTools: Agent\nhooks: .dkbo/hooks/dk-guard\n---\n' > "$PROJECT/.claude/agents/dkbo-worker.md"
  W="$d/.workers"
}
teardown() { local n; n=$(wc -l < "$HERDR_STUB_LOG"); cd "$REPO_ROOT"; teardown_project; [ "$n" -eq 0 ]; }
panes_mode() { sed -i '/^DK_TASK_WORKERS=/d' "$d/.task.env"; export HERDR_ENV=1 HERDR_PANE_ID=wB:p1; }
state_done() { # SNAME [額外內容]
  printf 'status: done\nwave: 1\ntouched: []\nreport: state/%s.report.md\nnotes: %s\n' "$1" "${2:-}" > "$d/state/$1.md"
  printf '## 測試\n### 紅\n不適用: 文件\n### 綠\n不適用: 文件\n' > "$d/state/$1.report.md"
}
msg_as() { local who="$1"; shift; "$W/$who.sh" dk-msg "$@"; }
wave1() { dk-wave-open 1 >/dev/null; dk-spawn backend >/dev/null 2>&1; dk-spawn qa --tier S >/dev/null 2>&1; }

@test "AC8 dk-spawn：Agent 呼叫、提示檔、包裝腳本、.panes 與 process" {
  dk-wave-open 1 >/dev/null
  run --separate-stderr dk-spawn backend --tier L
  [ "$status" -eq 0 ]; [ "$output" = "login-backend subagent" ]
  [[ "$stderr" == *"Agent(subagent_type=\"dkbo-worker\", model=\"opus\", effort=\"medium\", description=\"login-backend\", run_in_background=true, prompt=\"讀 $W/login-backend.prompt.md，照它做。\")"* ]]
  [[ "$stderr" == *"dk-spawn --bind login-backend <agent id>"* ]]
  grep -Eq '^login-backend subagent [0-9]{10} dev 1 0$' "$d/.panes"
  grep -q ' spawn login-backend (claude L)$' "$d/process.md"
  grep -q ' model 1 login-backend dev claude L opus/medium$' "$d/process.md"
  p=$(cat "$W/login-backend.prompt.md")
  for s in "cd $WORKTREE_PATH" "$DK_ROOT/roles/backend.md" "$d/briefs/backend.md" "$W/login-backend.sh dk-msg" "不得再開子代理" "一兩句" "結束這一輪"; do
    [[ "$p" == *"$s"* ]] || { echo "提示缺：$s"; false; }
  done
  [[ "$p" != *'$DK_ROOT/bin/dk-msg'* ]]; [[ "$p" != *"所有訊息用 $DK_ROOT/bin/dk-msg"* ]]
  [ "$(cat "$W/.gitignore")" = '*' ]; [ -z "$(git -C "$PROJECT" status --porcelain --untracked-files=all -- "$W")" ]
}
@test "AC8 包裝腳本在 env -i 下帶好身分" {
  wave1; dk-spawn reviewer a --isolated >/dev/null 2>&1
  run env -i PATH="$PATH" HOME="$HOME" "$W/login-qa.sh" dk-msg leader "[QUESTION] 哪個埠"
  [ "$status" -eq 0 ]; grep -q ' login-qa -> leader-login \[QUESTION\] 哪個埠$' "$d/messages.log"
  run msg_as login-reviewer-a qa "[QUESTION] x"; [ "$status" -eq 2 ]; [[ "$output" == *isolated* ]]
  run "$W/login-qa.sh" dk-wave-close; [ "$status" -ne 0 ]
}
@test "AC8 覆寫旗標、--isolated、--report 照記" {
  run --separate-stderr dk-spawn reviewer a --isolated --model sonnet --effort low --report "$d/state/reviewer-a.r2.report.md"
  [ "$status" -eq 0 ]; [[ "$stderr" == *'model="sonnet", effort="low"'* ]]
  grep -q ' spawn login-reviewer-a (claude M) isolated override-model sonnet override-effort low$' "$d/process.md"
  grep -q "$d/state/reviewer-a.r2.report.md" "$W/login-reviewer-a.prompt.md"; grep -q 'DK_ISOLATED=1' "$W/login-reviewer-a.sh"
  run dk-spawn reviewer b --report /tmp/x.md; [ "$status" -eq 1 ]
  run dk-spawn reviewer b --tier S; [ "$status" -eq 1 ]
  run dk-spawn qa --effort turbo; [ "$status" -eq 1 ]
  refute_grep 'login-reviewer-b\|login-qa' "$d/process.md"
}
@test "AC8 model 不是 Agent 的別名：擋下、列出別名、不記；fable 可用" {
  run dk-spawn qa --model claude-opus-5; [ "$status" -ne 0 ]
  for m in opus sonnet haiku fable; do [[ "$output" == *"$m"* ]]; done
  refute_grep 'spawn\|model' "$d/process.md"; [ ! -s "$d/.panes" ]
  run dk-spawn qa --model fable --effort high; [ "$status" -eq 0 ]; [[ "$output" == *'model="fable", effort="high"'* ]]
}
@test "AC8 --bind 記 id；--resume／--handoff 先印 TaskStop；沒帶就不能重複派" {
  dk-spawn qa >/dev/null 2>&1
  run dk-spawn --bind login-qa; [ "$status" -ne 0 ]
  run dk-spawn --bind login-nobody a1; [ "$status" -ne 0 ]
  run dk-spawn --bind login-qa 'a b"'; [ "$status" -ne 0 ]
  run dk-spawn --bind qa a111; [ "$status" -eq 0 ]; [ "$(cat "$W/login-qa.id")" = a111 ]
  run dk-spawn qa; [ "$status" -ne 0 ]; [[ "$output" == *--resume* ]]
  run --separate-stderr dk-spawn qa --resume; [ "$status" -eq 0 ]
  [[ "$stderr" == *'TaskStop(task_id="a111")'*'Agent('* ]]; [ ! -e "$W/login-qa.id" ]; [ "$(grep -c '^login-qa ' "$d/.panes")" -eq 1 ]
  grep -q '從 state 檔續作' "$W/login-qa.prompt.md"; grep -q 'spawn login-qa (claude M) resume$' "$d/process.md"
  dk-spawn --bind login-qa a222 >/dev/null
  run --separate-stderr dk-spawn qa --handoff "修不好"; [ "$status" -eq 0 ]; [[ "$stderr" == *'TaskStop(task_id="a222")'* ]]
  grep -q 'ruling: 換 claude/M 接手 login-qa 的修復 — 修不好' "$d/process.md"; grep -q "$DK_ROOT/methods/debugging.md" "$W/login-qa.prompt.md"
  refute_grep -F '$DK_ROOT' "$W/login-qa.prompt.md"
}
@test "AC8 CLAUDE_CODE_EFFORT_LEVEL 會蓋過 effort：警告" {
  CLAUDE_CODE_EFFORT_LEVEL=max run dk-spawn qa; [ "$status" -eq 0 ]; [[ "$output" == *CLAUDE_CODE_EFFORT_LEVEL*max* ]]
}
@test "AC8 多窗格任務不收 --bind" {
  panes_mode; run dk-spawn --bind login-qa a1; : > "$HERDR_STUB_LOG"; [ "$status" -ne 0 ]; [[ "$output" == *子代理* ]]
}
@test "AC12 沒有 dkbo-worker 定義：改印 general-purpose 並點名少了哪兩層" {
  rm "$PROJECT/.claude/agents/dkbo-worker.md"
  run dk-spawn qa; [ "$status" -eq 0 ]; [[ "$output" == *'subagent_type="general-purpose"'* ]]
  [[ "$output" == *"disallowedTools"*"dk-guard"* ]]
  echo '我自己的 agent' > "$PROJECT/.claude/agents/dkbo-worker.md"
  run dk-spawn qa --resume; [[ "$output" == *'subagent_type="general-purpose"'* ]]
}
@test "AC9 dk-spawn 擋非 claude：角色檔、--kind 各點名來源" {
  run dk-spawn qa --kind codex; [ "$status" -ne 0 ]; [[ "$output" == *"--kind"*codex* ]]
  sed -i 's/^kind: .*/kind: agy/' "$DK_ROOT/roles/qa.md"
  run dk-spawn qa; [ "$status" -ne 0 ]; [[ "$output" == *"roles/qa.md"*agy* ]]
  [ ! -s "$d/process.md" ]; [ ! -s "$d/.panes" ]
}
review_ready() { dk-wave-open 1 >/dev/null; mkdir -p "$d/waves"; echo diff > "$d/waves/1.diff"; }
@test "AC9 dk-review 擋非 claude：--kinds、DK_REVIEW_KINDS、審查欄；熔斷中的也擋" {
  review_ready
  run dk-review --kinds "claude codex"; [ "$status" -ne 0 ]; [[ "$output" == *"--kinds"*codex* ]]
  cp "$DK_ROOT/settings.env" "$PROJECT/s.bak"; echo 'DK_REVIEW_KINDS="claude agy"' >> "$DK_ROOT/settings.env"
  run dk-review; [ "$status" -ne 0 ]; [[ "$output" == *DK_REVIEW_KINDS*agy* ]]
  sed -i 's/^DK_KIND_DOWN=.*/DK_KIND_DOWN="agy"/' "$d/.task.env"
  run dk-review; [ "$status" -ne 0 ]; [[ "$output" == *DK_REVIEW_KINDS*agy* ]]
  cp "$PROJECT/s.bak" "$DK_ROOT/settings.env"; sed -i 's#| 測試過 | 預設 |#| 測試過 | kinds: codex |#' "$d/brief.md"
  run dk-review; [ "$status" -ne 0 ]; [[ "$output" == *審查欄*codex* ]]
  refute_grep 'spawned' "$d/process.md"
}
@test "AC9 dk-review 正常派：名單、prompt 檔、Agent 呼叫" {
  review_ready; run dk-review --kinds claude; [ "$status" -eq 0 ]
  [ "${lines[${#lines[@]}-1]}" = "review 1: login-reviewer-a(claude)" ] || [[ "$output" == *"review 1: login-reviewer-a(claude)"* ]]
  [[ "$output" == *'description="login-reviewer-a"'* ]]; grep -q "$d/briefs/reviewer-a.md" "$W/login-reviewer-a.prompt.md"
}
@test "AC9 dk-brief-review 擋非 claude；正常派；--recheck 沒綁 id 先擋、綁了印 SendMessage" {
  sed -i 's/| kinds: claude codex |/| 預設 |/' "$d/brief.md"; echo 需求 > "$d/request.md"
  run dk-brief-review --kinds codex; [ "$status" -ne 0 ]; [[ "$output" == *"--kinds"*codex* ]]
  cp "$DK_ROOT/settings.env" "$PROJECT/s.bak"; echo 'DK_REVIEW_KINDS="agy"' >> "$DK_ROOT/settings.env"
  run dk-brief-review; [ "$status" -ne 0 ]; [[ "$output" == *DK_REVIEW_KINDS*agy* ]]
  refute_grep 'spawned' "$d/process.md"; cp "$PROJECT/s.bak" "$DK_ROOT/settings.env"
  run dk-brief-review; [ "$status" -eq 0 ]; [[ "$output" == *'description="login-reviewer-p1"'* ]]
  grep -Eq '^login-reviewer-p1 subagent [0-9]+ review 1 0$' "$d/.panes"
  dk-process "brief-review verdict p1: 要改 1 處（x）"
  run dk-brief-review --recheck; [ "$status" -ne 0 ]; [[ "$output" == *"dk-spawn --bind login-reviewer-p1"* ]]; refute_grep 'round 2' "$d/process.md"
  dk-spawn --bind login-reviewer-p1 r1 >/dev/null
  run dk-brief-review --recheck; [ "$status" -eq 0 ]; [[ "$output" == *'SendMessage(to="r1", message="[TASK] from leader-login: 第 2 輪複看'* ]]
  grep -q 'brief-review round 2 p1$' "$d/process.md"
  run dk-brief-review --recheck --kinds codex; [ "$status" -ne 0 ]
}
@test "AC10 員工→領導只落盤；dev [DONE] 的 state 檢查照舊；dev-done 一次交付只記一次、返工再記" {
  wave1
  run msg_as login-backend leader "[DONE] 好了"; [ "$status" -eq 2 ]
  state_done backend a; run msg_as login-backend leader "[DONE] 好了"; [ "$status" -eq 0 ]
  grep -q ' login-backend -> leader-login \[DONE\] 好了$' "$d/messages.log"
  [ "$(grep -c ' dev-done wave 1 (1: backend)$' "$d/process.md")" -eq 1 ]
  msg_as login-backend leader "[DONE] 再說一次"; [ "$(grep -c 'dev-done wave 1' "$d/process.md")" -eq 1 ]
  msg_as login-qa backend "[BUG] 空密碼回 500，見 state"
  grep -q ' rework 1 backend qa$' "$d/process.md"
  msg_as login-backend leader "[ESCALATE] 等等"; [ "$(grep -c 'dev-done wave 1' "$d/process.md")" -eq 1 ]
  state_done backend b; msg_as login-backend leader "[FIXED] 根因是 x"
  [ "$(grep -c 'dev-done wave 1' "$d/process.md")" -eq 2 ]
  sed -i 's/done/working/' "$d/state/backend.md"; msg_as login-backend leader "[QUESTION] q"
  state_done backend c; msg_as login-backend leader "[DONE] 又好了"; [ "$(grep -c 'dev-done wave 1' "$d/process.md")" -eq 3 ]
}
@test "AC10 兩位 dev：少一位不記；上一波留下的 done 不算" {
  sed -i 's/^| 1 | 實作 | qa .*/| 1 | 實作 | frontend-cart | x | S | y | |/' "$d/brief.md"
  dk-wave-open 1 >/dev/null; state_done frontend-cart 舊; dk-spawn backend >/dev/null 2>&1; dk-spawn frontend cart >/dev/null 2>&1
  state_done backend; msg_as login-backend leader "[DONE] a"; refute_grep dev-done "$d/process.md"
  state_done frontend-cart 新; msg_as login-frontend-cart leader "[DONE] b"
  grep -q ' dev-done wave 1 (2: backend, frontend-cart)$' "$d/process.md"
}
@test "AC10 領導→員工：印 SendMessage 並落盤；沒綁 id、不在名單 exit 非 0" {
  wave1
  run dk-msg backend "[TASK] 補測試"; [ "$status" -ne 0 ]; [[ "$output" == *"dk-spawn --bind login-backend"* ]]; refute_grep '補測試' "$d/messages.log"
  dk-spawn --bind login-backend b1 >/dev/null
  run dk-msg backend '[TASK] 補 "空密碼" 測試'; [ "$status" -eq 0 ]
  [[ "$output" == *'SendMessage(to="b1", message="[TASK] from leader-login: 補 \"空密碼\" 測試")'* ]]
  grep -q ' leader-login -> login-backend \[TASK\] 補 "空密碼" 測試$' "$d/messages.log"
  state_done backend; run dk-msg backend '[BUG] 壞了'; [[ "$output" == *"你已交付過"* ]]; [[ "$output" == *"dk-process \"rework"* ]]
  run dk-msg nobody '[TASK] x'; [ "$status" -ne 0 ]; [[ "$output" == *nobody* ]]
}
@test "AC10 員工→員工排進 relay；--relay 印出並移出；沒綁的留著" {
  wave1; dk-spawn --bind login-backend b1 >/dev/null
  run msg_as login-qa backend "[QUESTION] 埠幾號"; [ "$status" -eq 0 ]; [[ "$output" == *待轉* ]]
  msg_as login-backend qa "[ANSWER] 3000"
  [ "$(cat "$W/relay")" = "$(printf 'login-backend\t[QUESTION] from login-qa: 埠幾號\nlogin-qa\t[ANSWER] from login-backend: 3000')" ]
  [ "$(grep -c -- '-> login-' "$d/messages.log")" -eq 2 ]
  run msg_as login-qa --relay; [ "$status" -ne 0 ]
  run dk-msg --relay; [ "$status" -eq 0 ]; [[ "$output" == *'SendMessage(to="b1", message="[QUESTION] from login-qa: 埠幾號")'* ]]
  [[ "$output" == *"login-qa"*"--bind"* ]]; [ "$(cut -f1 "$W/relay")" = login-qa ]
  dk-spawn --bind login-qa q1 >/dev/null; run dk-msg --relay; [[ "$output" == *'to="q1"'* ]]; [ ! -s "$W/relay" ]
  run dk-msg --relay; [ "$status" -eq 0 ]; [[ "$output" == *沒有待轉* ]]
  run msg_as login-qa nobody "[QUESTION] x"; [ "$status" -ne 0 ]
}
ready_close() { state_done backend; state_done qa; dk-process "review 1 skipped: 測試"; }
@test "AC11 wave-close：不碰 herdr、關掉全員、清待轉清單" {
  wave1; run dk-wave-close; [ "$status" -ne 0 ]; [[ "$output" == *"not done: login-backend"* ]]
  ready_close; msg_as login-backend qa "[DONE] x"
  run dk-wave-close; [ "$status" -eq 0 ]; [[ "$output" == *"closed 2"* ]]; [[ "$output" == *"1 則"*messages.log* ]]; [ ! -s "$d/.panes" ]; [ ! -s "$W/relay" ]
  grep -q 'wave-close 1 tests .* 2 agents closed' "$d/process.md"
}
@test "AC11 --agent：綁過 id 一律印 TaskStop；--force 結波印沒做完的並寫明先停人" {
  wave1; dk-spawn --bind login-backend b1 >/dev/null; dk-spawn --bind login-qa q1 >/dev/null; state_done qa
  run dk-wave-close --agent login-qa; [ "$status" -eq 0 ]; [[ "$output" == *'TaskStop(task_id="q1")'* ]]; [[ "$output" == *"closed login-qa"* ]]
  run dk-wave-close --agent login-backend; [ "$status" -eq 0 ]; [[ "$output" == *'TaskStop(task_id="b1")'* ]]
  grep -q 'pane-close login-backend' "$d/process.md"; [ ! -s "$d/.panes" ]
  run --separate-stderr dk-spawn backend --resume; [[ "$stderr" == *'TaskStop(task_id="b1")'* ]]
  dk-spawn --bind login-backend b2 >/dev/null; run dk-wave-close --force; [[ "$output" == *'TaskStop(task_id="b2")'*先停*commit* ]]
}
@test "AC12 dk-guard 沒有 DK_* 時從自己的路徑找 settings.env" {
  echo 'DK_GUARD_DENY_RE="^npm publish"' >> "$DK_ROOT/settings.env"
  g() { printf '{"tool_input":{"command":"%s"}}' "$1" | env -i PATH="$PATH" "$DK_ROOT/hooks/dk-guard"; }
  run g 'npm publish'; [ "$status" -eq 2 ]; [[ "$output" == *專案自訂* ]]
  run g 'git push'; [ "$status" -eq 2 ]; run g 'ls'; [ "$status" -eq 0 ]
}
@test "AC13 主樹變了：印檔名、記 main-tree-changed，不擋" {
  printf '.dkbo/\n.herdr*\n.claude\n.account-state\n.xdg-state\n' > "$PROJECT/.gitignore"; echo a > "$PROJECT/keep.txt"; echo a > "$PROJECT/old.txt"
  git -C "$PROJECT" add .gitignore keep.txt; git -C "$PROJECT" commit -qm base
  wave1; ready_close
  echo b >> "$PROJECT/old.txt"; echo x > "$PROJECT/新 檔.txt"; echo y > "$PROJECT/committed.txt"
  git -C "$PROJECT" add committed.txt; git -C "$PROJECT" commit -qm oops -- committed.txt
  run dk-wave-close; [ "$status" -eq 0 ]
  for f in old.txt "新 檔.txt" committed.txt; do [[ "$output" == *"$f"* ]]; done; [[ "$output" != *keep.txt* ]]
  grep -q ' main-tree-changed 1: ' "$d/process.md"
}
@test "AC13 主樹沒變、只動 .dkbo/tasks 與 decisions.md 不記；多窗格任務不量" {
  wave1; ready_close; echo x >> "$DK_ROOT/decisions.md"; echo x > "$DK_ROOT/tasks/x.md"
  run dk-wave-close; [ "$status" -eq 0 ]; refute_grep main-tree-changed "$d/process.md"
  sed -i '/ wave-open 1 /d' "$d/process.md"; panes_mode; dk-wave-open 1 >/dev/null; [ ! -e "$W/main.sums" ] || [ "$W/main.sums" -ot "$d/.task.env" ]
}
@test "worktree:false 的角色不擋開波、在主樹工作" {
  dk-spawn pm >/dev/null 2>&1; grep -q "cd $PROJECT " "$W/login-pm.prompt.md"
  run dk-wave-open 1; [ "$status" -eq 0 ]
}

@test "審查 b.2：待轉清單有沒送的 BUG／FIXED／QUESTION／ANSWER 就拒絕結波，轉完或 --force 才過" {
  wave1; ready_close; c=$(git -C "$WORKTREE_PATH" rev-parse HEAD); echo x > "$WORKTREE_PATH/f"; mkdir -p "$WORKTREE_PATH/tests"; mv "$WORKTREE_PATH/f" "$WORKTREE_PATH/tests/f"
  for t in BUG FIXED QUESTION ANSWER; do
    msg_as login-qa backend "[$t] 空密碼"
    run dk-wave-close; [ "$status" -eq 1 ]; [[ "$output" == *"[$t]"*login-backend*"dk-msg --relay"* ]]
    [ -s "$W/relay" ]; [ "$(wc -l < "$d/.panes")" -eq 2 ]; [ "$(git -C "$WORKTREE_PATH" rev-parse HEAD)" = "$c" ]
    : > "$W/relay"
  done
  msg_as login-qa backend "[BUG] y"; run dk-wave-close --force; [ "$status" -eq 0 ]; [ ! -s "$W/relay" ]
}
@test "審查 b.3：沒帶員工身分寄給 leader 一律拒絕並指向包裝腳本，[DECISION] 除外" {
  wave1; state_done backend
  for t in DONE FIXED BUG QUESTION ESCALATE STOP; do
    run dk-msg leader "[$t] 好了"; [ "$status" -eq 2 ]; [[ "$output" == *".workers/<agent>.sh dk-msg"* ]]
  done
  [ ! -s "$d/messages.log" ]; run dk-msg leader "[DECISION] 用甲"; [ "$status" -eq 0 ]; grep -q '用甲' "$d/messages.log"
}
@test "審查 b.3：--relay --again 重印上一批，不動清單" {
  wave1; run dk-msg --relay --again; [ "$status" -eq 0 ]; [[ "$output" == *沒有* ]]
  dk-spawn --bind backend b1 >/dev/null; msg_as login-qa backend "[QUESTION] 埠"; dk-msg --relay >/dev/null
  dk-msg --relay >/dev/null; msg_as login-qa backend "[QUESTION] 新的"
  run dk-msg --relay --again; [ "$status" -eq 0 ]; [[ "$output" == *'SendMessage(to="b1", message="[QUESTION] from login-qa: 埠")'* ]]; [[ "$output" != *新的* ]]; [ "$(wc -l < "$W/relay")" -eq 1 ]
}
@test "審查 b.4：多行訊息換行換成空白，一則還是一行" {
  wave1; dk-spawn --bind backend b1 >/dev/null
  msg_as login-qa backend $'[BUG] 第一行\n第二行\tz'; [ "$(wc -l < "$W/relay")" -eq 1 ]; [ "$(wc -l < "$d/messages.log")" -eq 1 ]
  run dk-msg --relay; [[ "$output" == *'第一行 第二行'* ]]; [ ! -s "$W/relay" ]
}
@test "審查 a.M1：state 留著 done 的 --resume 也印 TaskStop；沒綁 id 印提醒" {
  wave1; state_done backend
  run dk-wave-close --agent login-qa; [[ "$output" == *login-qa*"沒綁 agent id"* ]]
  run --separate-stderr dk-spawn backend --resume; [ "$status" -eq 0 ]; [[ "$stderr" == *login-backend*"沒綁 agent id"* ]]
  run dk-spawn reviewer a --resume; [[ "$output" != *"沒綁 agent id"* ]]
}
@test "審查 b.Minor：git status 失敗走「讀不到」，不當成檔案變了" {
  echo a > "$PROJECT/old.txt"; wave1; ready_close
  real=$(command -v git); mkdir "$PROJECT/fake"
  printf '#!/bin/bash\n[[ " $* " == *" --untracked-files=all "* ]] && exit 128\nexec %s "$@"\n' "$real" > "$PROJECT/fake/git"; chmod +x "$PROJECT/fake/git"
  PATH="$PROJECT/fake:$PATH" run dk-wave-close; [ "$status" -eq 0 ]; [[ "$output" == *讀不到主樹* ]]; refute_grep main-tree-changed "$d/process.md"
}
@test "審查 b.Minor：沒實體化就開波，訊息不說開 tab" {
  sed -i 's/^DK_WORKTREE=.*/DK_WORKTREE=""/' "$d/.task.env"
  run dk-wave-open 1; [ "$status" -ne 0 ]; [[ "$output" == *"--run"* ]]; [[ "$output" != *tab* ]]
}
@test "審查 a.M7：--agent 關人時逐則印出並清掉給他的待轉訊息，別人的不動" {
  wave1; msg_as login-qa backend "[BUG] 空密碼回 500"; msg_as login-backend qa "[ANSWER] 3000"; msg_as login-qa backend "[QUESTION] 埠幾號"
  run dk-wave-close --agent login-backend; [ "$status" -eq 0 ]
  [[ "$output" == *"2 則"*"[BUG] from login-qa: 空密碼回 500"*"[QUESTION] from login-qa: 埠幾號"* ]]; [[ "$output" != *3000* ]]
  [ "$(cat "$W/relay")" = "$(printf 'login-qa\t[ANSWER] from login-backend: 3000')" ]
  state_done qa; dk-process "review 1 skipped: 測試"
  run dk-wave-close --agent login-qa; [[ "$output" == *3000* ]]; [ ! -s "$W/relay" ]
}
@test "整枝 I1：沒有 herdr 時 dk_kinds_available 從 kinds/*.sh 取候選，照樣只列裝了的" {
  local log="$HERDR_STUB_LOG"; no_herdr; export HERDR_STUB_LOG="$log"   # teardown 要讀它
  refute command -v herdr
  local b="$BATS_TEST_TMPDIR/bin" c; mkdir -p "$b"
  printf '#!/bin/sh\n' > "$b/claude"; chmod +x "$b/claude"
  for c in bash dirname sed tr git jq; do ln -s "$(command -v "$c")" "$b/$c"; done
  # init 篇叫人照跑的那條指令；PATH 只有 claude，codex 與 agy 有 kinds 檔但沒裝
  PATH="$b" run bash -c '. .dkbo/lib/common.sh; . .dkbo/lib/kinds.sh; dk_kinds_available'
  [ "$status" -eq 0 ]; [ "$output" = claude ]
}
