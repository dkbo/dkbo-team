load ../helpers
# 員工用子代理（DK_WORKERS=subagent）。每條測試都放一支一被叫就留記號、而且失敗的假 herdr。
setup() {
  setup_project
  HERDR_MARK="$PROJECT/.fake/herdr-called"
  mkdir -p "$PROJECT/.fake/bin"
  unset CLAUDE_CODE_SUBAGENT_MODEL CLAUDE_CODE_SUBAGENT_MODEL_FORCE CLAUDE_CODE_EFFORT_LEVEL CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS
  export CLAUDE_CODE_SESSION_ID=sess-1
  claude_version 2.1.292
}
teardown() { teardown_project; }

claude_version() { # VERSION
  printf '#!/bin/sh\n[ "$1" = --version ] && echo "%s (Claude Code)"\nexit 0\n' "$1" > "$PROJECT/.fake/bin/claude"
  chmod +x "$PROJECT/.fake/bin/claude"; export PATH="$PROJECT/.fake/bin:$PATH"
}
no_herdr() { # 不在 herdr 裡，而且誰叫 herdr 就留記號
  printf '#!/bin/sh\necho "$*" >> "%s"\nexit 1\n' "$HERDR_MARK" > "$PROJECT/.fake/bin/herdr"
  chmod +x "$PROJECT/.fake/bin/herdr"; export PATH="$PROJECT/.fake/bin:$PATH"
  unset HERDR_ENV HERDR_PANE_ID HERDR_WORKSPACE_ID HERDR_TAB_ID
}
herdr_untouched() { [ ! -e "$HERDR_MARK" ] || { echo "herdr 被叫了："; cat "$HERDR_MARK"; false; }; }
sub_task() { # 已實體化、綁在這個 session 的子代理任務，波 1 開著
  no_herdr
  export HERDR_PANE_ID=x; d=$(fixture_task login 使用者登入); unset HERDR_PANE_ID
  rm -f "$DK_ROOT/.sessions/x"; echo "$(basename "$d")" > "$DK_ROOT/.sessions/claude-sess-1"
  echo 'DK_TASK_WORKERS="subagent"' >> "$d/.task.env"
  fixture_brief "$d"; sed -i 's/kinds: claude codex/kinds: claude/' "$d/brief.md"
  [ "${1:-}" = nowave ] || dk-wave-open 1 >/dev/null
}
emp() { # AGENT_SNAME ROLE CMD… — 照提示檔的前綴，以員工身分跑
  local s="$1" r="$2"; shift 2
  env DK_ROOT="$DK_ROOT" DK_TASK_DIR="$d" DK_AGENT="login-$s" DK_ROLE="$r" DK_LEADER=leader-login DK_ISOLATED="${ISO:-0}" "$@"
}
deliver() { # SNAME ROLE [TOUCHED] — 模擬員工交件
  { echo "status: done"; if [ -n "${3:-}" ]; then printf 'touched:\n  - %s\n' "$3"; else echo "touched: []"; fi
    echo "report: state/$1.report.md"; } > "$d/state/$1.md"
  printf '# 報告\n## 測試\n### 紅\n不適用: 示範\n### 綠\n不適用: 示範\n## 結論\n可以開工\n' > "$d/state/$1.report.md"
  emp "$1" "$2" dk-msg leader "[DONE] 好了"
}
sheet() { grep '^{' <<< "$output" | sed -n "${1:-1}p"; }   # 第 N 張派工單的 JSON

# ── 選擇與凍結 ─────────────────────────────────────────────────────────────────
@test "預設是 panes：.task.env 凍結 panes，process 不多記一行" {
  run dk-task-new login "使用者登入"; [ "$status" -eq 0 ]
  d=$(ls -d "$DK_ROOT"/tasks/*-login)
  grep -qx 'DK_TASK_WORKERS="panes"' "$d/.task.env"
  refute_grep ' workers ' "$d/process.md"
}

@test "settings.env 沒有 DK_WORKERS 也是 panes" {
  sed -i '/^DK_WORKERS=/d' "$DK_ROOT/settings.env"
  DK_WORKERS=subagent run dk-task-new login "使用者登入"; [ "$status" -eq 0 ]   # 環境變數不算數
  grep -qx 'DK_TASK_WORKERS="panes"' "$DK_ROOT"/tasks/*-login/.task.env
}

@test "專案預設 subagent：凍結、記一行 process、綁 session、不碰 herdr" {
  no_herdr; sed -i 's/^DK_WORKERS=.*/DK_WORKERS="subagent"/' "$DK_ROOT/settings.env"
  run dk-task-new login "使用者登入"; [ "$status" -eq 0 ]
  d=$(ls -d "$DK_ROOT"/tasks/*-login)
  grep -qx 'DK_TASK_WORKERS="subagent"' "$d/.task.env"
  grep -q ' workers subagent（settings.env）$' "$d/process.md"
  [ "$(cat "$DK_ROOT/.sessions/claude-sess-1")" = "$(basename "$d")" ]
  herdr_untouched
}

@test "--workers 蓋過專案預設，兩個方向都行" {
  dk-task-new aa "甲" --workers subagent
  grep -qx 'DK_TASK_WORKERS="subagent"' "$DK_ROOT"/tasks/*-aa/.task.env
  sed -i 's/^DK_WORKERS=.*/DK_WORKERS="subagent"/' "$DK_ROOT/settings.env"
  dk-task-new bb "乙" --workers panes
  grep -qx 'DK_TASK_WORKERS="panes"' "$DK_ROOT"/tasks/*-bb/.task.env
  grep -q ' workers panes（--workers）$' "$DK_ROOT"/tasks/*-bb/process.md
}

@test "值不對就報錯，不留任務資料夾" {
  run dk-task-new login "使用者登入" --workers tmux; [ "$status" -ne 0 ]
  [[ "$output" == *"--workers 只能是 panes 或 subagent，得到 'tmux'"* ]]
  local v
  for v in both ""; do
    sed -i "s/^DK_WORKERS=.*/DK_WORKERS=\"$v\"/" "$DK_ROOT/settings.env"
    run dk-task-new login "使用者登入"; [ "$status" -ne 0 ]
    [[ "$output" == *"DK_WORKERS 只能是 panes 或 subagent，得到 '$v'"* ]]
  done
  [ -z "$(compgen -G "$DK_ROOT/tasks/*-login")" ]
}

@test "settings.local.env 不能改 DK_WORKERS" {
  echo 'DK_WORKERS="subagent"' > "$DK_ROOT/settings.local.env"
  run dk-task-new login "使用者登入"; [ "$status" -eq 0 ]
  [[ "$output" == *DK_WORKERS* ]]
  grep -qx 'DK_TASK_WORKERS="panes"' "$DK_ROOT"/tasks/*-login/.task.env
}

@test "改 settings 或殘留的環境變數都不影響已經開的任務" {
  sub_task; export DK_TASK_WORKERS=panes
  run dk-spawn backend; [ "$status" -eq 0 ]
  grep -q '^login-backend subagent:login-backend ' "$d/.panes"
  herdr_untouched
}

@test "沒有 DK_TASK_WORKERS 的舊任務照 panes 走，環境殘留 subagent 也一樣" {
  d=$(fixture_task login 使用者登入); fixture_brief "$d"
  sed -i 's/^DK_WORKERS=.*/DK_WORKERS="subagent"/' "$DK_ROOT/settings.env"
  refute_grep DK_TASK_WORKERS "$d/.task.env"
  export DK_TASK_WORKERS=subagent
  dk-wave-open 1; run dk-spawn backend; [ "$status" -eq 0 ]
  [[ "$output" != *派工單* ]]
  grep -q '^pane split\|^agent start' "$HERDR_STUB_LOG"
}

@test "任務中途不能換：--gate1 不收 --workers，dk-spawn 沒有切換旗標，檔裡的怪值報錯" {
  sub_task
  run dk-task-new login --gate1 --workers panes; [ "$status" -ne 0 ]; [[ "$output" == *"不能換員工的開法"* ]]
  run dk-spawn backend --workers panes; [ "$status" -ne 0 ]
  sed -i 's/^DK_TASK_WORKERS=.*/DK_TASK_WORKERS="both"/' "$d/.task.env"
  run dk-spawn backend; [ "$status" -ne 0 ]; [[ "$output" == *"DK_TASK_WORKERS 只能是 panes 或 subagent"* ]]
}

@test "沒有 CLAUDE_CODE_SESSION_ID 就不能開子代理任務；panes 任務沒有 herdr 照舊拒絕" {
  no_herdr
  CLAUDE_CODE_SESSION_ID="" run dk-task-new login "使用者登入" --workers subagent
  [ "$status" -ne 0 ]; [[ "$output" == *"領導要是 Claude Code"* ]]
  run dk-task-new login "使用者登入"; [ "$status" -ne 0 ]; [[ "$output" == *"not running inside herdr"* ]]
  [ -z "$(compgen -G "$DK_ROOT/tasks/*-login")" ]
}

@test "領導在 herdr 裡也能開子代理任務：綁 pane，不改名、不記 pane" {
  run dk-task-new login "使用者登入" --workers subagent; [ "$status" -eq 0 ]
  d=$(ls -d "$DK_ROOT"/tasks/*-login)
  [ "$(cat "$DK_ROOT/.sessions/wB:p1")" = "$(basename "$d")" ]
  grep -qx 'DK_ROOT_PANE=""' "$d/.task.env"
  refute_grep 'rename\|split\|tab create' "$HERDR_STUB_LOG"
}

# ── 佇列 ───────────────────────────────────────────────────────────────────────
@test "佇列任務固定多窗格：預設 subagent 時改用 panes 並寫明，明說 subagent 就擋" {
  sed -i 's/^DK_WORKERS=.*/DK_WORKERS="subagent"/' "$DK_ROOT/settings.env"
  echo 要登入 > "$PROJECT/r.md"
  dk-queue add login "使用者登入" --from "$PROJECT/r.md" >/dev/null
  run dk-task-new login "使用者登入" --workers subagent; [ "$status" -ne 0 ]; [[ "$output" == *"佇列任務固定多窗格"* ]]
  run dk-task-new login "使用者登入"; [ "$status" -eq 0 ]; [[ "$output" == *"佇列任務固定多窗格"* ]]
  grep -qx 'DK_TASK_WORKERS="panes"' "$DK_ROOT"/tasks/*-login/.task.env
  grep -q ' workers panes（佇列任務固定多窗格' "$DK_ROOT"/tasks/*-login/process.md
}

@test "已經是子代理的任務不能另開領導、不能排佇列" {
  sub_task nowave; echo 要登入 > "$PROJECT/r.md"
  export HERDR_ENV=1 HERDR_PANE_ID=wB:p1
  run dk-leader login "使用者登入" --queue "$PROJECT/r.md"
  [ "$status" -ne 0 ]; [[ "$output" == *"是子代理模式，不能另開領導、也不能排佇列"* ]]
}

# ── 只收 claude ────────────────────────────────────────────────────────────────
@test "角色檔、--kind、--kinds、DK_REVIEW_KINDS、brief 審查欄設到別家都擋下並說怎麼改" {
  sub_task
  run dk-spawn backend --kind codex; [ "$status" -ne 0 ]; [[ "$output" == *"只能是 claude，得到 kind codex"*"--workers panes"* ]]
  sed -i 's/^kind: .*/kind: agy/' "$DK_ROOT/roles/backend.md"
  run dk-spawn backend; [ "$status" -ne 0 ]; [[ "$output" == *"把 roles/backend.md 的 kind"* ]]
  run dk-spawn backend --kind claude; [ "$status" -eq 0 ]
  dk-review-pack 1 >/dev/null
  run dk-review 1 --kinds "claude codex"; [ "$status" -ne 0 ]; [[ "$output" == *"得到 kind codex"*"DK_REVIEW_KINDS"* ]]
  sed -i 's/^DK_REVIEW_KINDS=.*/DK_REVIEW_KINDS="agy"/' "$DK_ROOT/settings.env"
  run dk-review 1; [ "$status" -ne 0 ]; [[ "$output" == *"得到 kind agy"* ]]
  sed -i 's/kinds: claude/kinds: claude codex/' "$d/brief.md"
  run dk-brief-check; [ "$status" -ne 0 ]; [[ "$output" == *"審查欄只能寫 claude，得到 codex"* ]]
  refute_grep reviewer "$d/.panes"
  herdr_untouched
}

@test "dk-brief-review 的 --kinds 也擋" {
  sub_task nowave; echo 要登入 >> "$d/request.md"; sed -i 's/^\(- \[ \] .*\)$/\1（檢查：手動）/' "$d/brief.md"
  run dk-brief-review --kinds "claude codex"; [ "$status" -ne 0 ]; [[ "$output" == *"得到 kind codex"* ]]
  [ ! -s "$d/.panes" ]
}

@test "多窗格任務照收別家的 kind" {
  d=$(fixture_task login 使用者登入); fixture_brief "$d"; dk-wave-open 1 >/dev/null
  run dk-spawn backend --kind codex; [ "$status" -eq 0 ]
  run dk-brief-check; [ "$status" -eq 0 ]
}

# ── dk-spawn ───────────────────────────────────────────────────────────────────
@test "dk-spawn 印派工單、寫提示檔、簿記照舊、不碰 herdr" {
  sub_task
  run dk-spawn backend --tier L; [ "$status" -eq 0 ]; herdr_untouched
  [[ "$output" == *"派工單（人還沒開工）"*"model 與 effort 都要帶"* ]]
  [ "$(sheet | jq -r '[.name,.subagent_type] | join(" ")')" = "login-backend general-purpose" ]
  local spec pf; spec=$(sed -n 's/.* model 1 login-backend dev claude L //p' "$d/process.md")
  [ "$(sheet | jq -r '.model + "/" + .effort')" = "$spec" ]
  pf="$d/.blocked/login-backend.prompt.md"
  [ "$(sheet | jq -r .prompt)" = "讀 $pf 並照做。" ]
  grep -Eq '^login-backend subagent:login-backend [0-9]+ dev 1 1$' "$d/.panes"
  [ -f "$d/.blocked/login-backend.spawn" ]
  grep -q ' spawn login-backend (claude L)$' "$d/process.md"
  grep -qF "$d/state/backend.report.md" "$pf"; grep -qF "$d/briefs/backend.md" "$pf"
}

@test "提示檔寫明身分前綴、工作目錄與禁令" {
  sub_task; dk-spawn backend >/dev/null
  local pf="$d/.blocked/login-backend.prompt.md" t
  for t in "DK_ROOT=$DK_ROOT DK_TASK_DIR=$d DK_AGENT=login-backend DK_ROLE=backend DK_LEADER=leader-login DK_ISOLATED=0" \
           "你是 dkbo 的員工，不是領導" "不必跑" "工作目錄是 $WORKTREE_PATH" "不得再開子代理" "不得 push" "最後的回覆只給一行摘要"; do
    grep -qF -- "$t" "$pf" || { echo "缺：$t"; false; }
  done
}

@test "同一位不重複派；--resume 換一位從 state 續作，--handoff 記裁定" {
  sub_task; dk-spawn backend >/dev/null
  run dk-spawn backend; [ "$status" -ne 0 ]; [[ "$output" == *"已經派過"* ]]
  run dk-spawn backend --resume; [ "$status" -eq 0 ]; [[ "$output" == *TaskStop* ]]
  [ "$(grep -c '^login-backend ' "$d/.panes")" -eq 1 ]
  grep -q '從 state 檔續作' "$d/.blocked/login-backend.prompt.md"
  grep -q ' model 1 login-backend .* resume$' "$d/process.md"
  run dk-spawn backend --handoff "修兩次沒好"; [ "$status" -eq 0 ]
  grep -q 'ruling: 換 claude/M 接手 login-backend' "$d/process.md"
  herdr_untouched
}

@test "既有驗證照舊：沒有這個檔位、切片不是這一波、熔斷中的 kind、--split" {
  sub_task
  run dk-spawn backend --tier X; [ "$status" -ne 0 ]
  run dk-spawn backend --split right; [ "$status" -ne 0 ]; [[ "$output" == *"子代理沒有窗格"* ]]
  dk-kind down claude >/dev/null
  run dk-spawn backend --kind claude; [ "$status" -ne 0 ]; [[ "$output" == *"dk-kind up claude"* ]]
  dk-kind up claude >/dev/null
  sed -i '1s/（波 1）/（波 9）/' "$d/briefs/backend.md"
  run dk-spawn backend; [ "$status" -ne 0 ]; [[ "$output" == *"第 9 波"* ]]
  [ ! -s "$d/.panes" ]
}

@test "Claude Code 太舊就擋，查不到版本只警告" {
  sub_task
  claude_version 2.1.291; run dk-spawn backend; [ "$status" -ne 0 ]
  [[ "$output" == *"2.1.291 太舊"*"2.1.292"* ]]; [ ! -s "$d/.panes" ]
  printf '#!/bin/sh\nexit 1\n' > "$PROJECT/.fake/bin/claude"
  run dk-spawn backend; [ "$status" -eq 0 ]; [[ "$output" == *"查不到 claude --version"* ]]
}

@test "模型只收別名" {
  sub_task
  run dk-spawn backend --model fancy-model-9; [ "$status" -ne 0 ]; [ ! -s "$d/.panes" ]
}

@test "會蓋過 model／effort 的環境變數：警告並記 process" {
  sub_task
  export CLAUDE_CODE_SUBAGENT_MODEL_FORCE=1 CLAUDE_CODE_SUBAGENT_MODEL=haiku CLAUDE_CODE_EFFORT_LEVEL=low
  run dk-spawn backend --model sonnet --effort high; [ "$status" -eq 0 ]
  [[ "$output" == *"環境變數會蓋過它"* ]]
  grep -q ' model-override login-backend 要求 sonnet/high：.*haiku.*low' "$d/process.md"
  grep -q ' model 1 login-backend dev claude M sonnet/high$' "$d/process.md"
  unset CLAUDE_CODE_SUBAGENT_MODEL_FORCE CLAUDE_CODE_SUBAGENT_MODEL CLAUDE_CODE_EFFORT_LEVEL
  dk-spawn qa >/dev/null
  refute_grep 'model-override login-qa' "$d/process.md"
}

@test "多 repo：提示檔給成員自己那個 repo 的 worktree 與前綴" {
  setup_multirepo; sub_task nowave
  sed -i 's#^| backend | src/api/\*\* |#| backend | api:src/** |#; s#^| frontend-cart | src/web/\*\* | src/api/types.ts#| frontend-cart | main:src/web/** | api:src/types.ts#; s#^| qa | tests/\*\*#| qa | main:tests/**#' "$d/brief.md"
  dk-wave-open 1 >/dev/null; dk-spawn backend >/dev/null
  grep -qF "工作目錄是 $PROJECT/.worktrees/login/api" "$d/.blocked/login-backend.prompt.md"
  grep -qF '「api:」' "$d/.blocked/login-backend.prompt.md"
  herdr_untouched
}

# ── dk-msg ─────────────────────────────────────────────────────────────────────
@test "領導送員工：記 log、印 SendMessage 內容、算成重新指派" {
  sub_task; dk-spawn backend >/dev/null; deliver backend backend >/dev/null
  run dk-msg backend "[TASK] 補一條測試"; [ "$status" -eq 0 ]; herdr_untouched
  [[ "$output" == *"用 SendMessage 送給 login-backend"* ]]
  [ "$(sheet | jq -r .to)" = login-backend ]
  [[ "$(sheet | jq -r .message)" == "[TASK] from leader-login: 補一條測試"* ]]
  grep -q 'leader-login -> login-backend \[TASK\] 補一條測試$' "$d/messages.log"
  run dk-resume; [[ "$output" == *"login-backend：重派後還沒交"* ]]; [[ "$output" == *"dev 還沒交齊：等 backend"* ]]
  deliver backend backend >/dev/null
  run dk-resume; [[ "$output" == *"dev 全員完成（1 位：backend）→ dk-review-pack 1"* ]]
}

@test "送給沒派過的人、格式不對、忘了帶身分前綴都擋" {
  sub_task
  run dk-msg frontend-cart "[TASK] x"; [ "$status" -ne 0 ]; refute_grep frontend "$d/messages.log"
  run dk-msg leader "做完了"; [ "$status" -eq 2 ]
  run dk-msg leader "[DONE] 好了"; [ "$status" -eq 2 ]; [[ "$output" == *"沒有 DK_AGENT"* ]]
}

@test "dev 的 [DONE] 照舊驗 state；全員交齊記一次 dev-done" {
  sub_task; dk-spawn backend >/dev/null
  run emp backend backend dk-msg leader "[DONE] 好了"; [ "$status" -eq 2 ]; [[ "$output" == *"status: done"* ]]
  run deliver backend backend; [ "$status" -eq 0 ]; [[ "$output" == *"本波 dev 全員完成（1 位：backend）"* ]]
  deliver backend backend >/dev/null
  [ "$(grep -c ' dev-done wave 1 (1: backend)$' "$d/process.md")" -eq 1 ]
  herdr_untouched
}

@test "上一波留下的 status: done 不算這一波交了" {
  sub_task nowave
  printf 'status: done\ntouched: []\nreport: state/backend.report.md\n' > "$d/state/backend.md"
  dk-wave-open 1 >/dev/null; dk-spawn backend >/dev/null
  run dk-resume; [[ "$output" == *"dev 還沒交齊：等 backend"* ]]
}

@test "員工之間：落盤等領導轉，qa 的 [BUG] 記返工；隔離的 reviewer 只能找領導" {
  sub_task; dk-spawn backend >/dev/null; dk-spawn qa >/dev/null
  run emp qa qa dk-msg backend "[BUG] 空密碼回 500"; [ "$status" -eq 0 ]
  grep -q 'login-qa -> login-backend \[RELAY\] \[BUG\] 空密碼回 500$' "$d/messages.log"
  grep -q ' rework 1 backend qa$' "$d/process.md"
  run dk-resume; [[ "$output" == *"## 等你轉的訊息"*"[RELAY] [BUG] 空密碼回 500"* ]]
  dk-msg --ack; run dk-resume; [[ "$output" != *"等你轉的訊息"* ]]
  ISO=1 run emp reviewer-a reviewer dk-msg backend "[QUESTION] 在嗎"; [ "$status" -eq 2 ]
  herdr_untouched
}

# ── 守望、看板、綁定 ────────────────────────────────────────────────────────────
@test "dk-watch 在子代理任務不起守望，派工與送訊息也不會叫它起來" {
  sub_task; unset DK_NO_WATCH
  run dk-watch --ensure; [ "$status" -eq 0 ]; [[ "$output" == *"子代理任務不起守望"* ]]
  dk-spawn backend >/dev/null; deliver backend backend >/dev/null; dk-msg backend "[TASK] 再來" >/dev/null 2>&1
  run dk-resume; [[ "$output" == *"子代理任務不起守望"* ]]
  refute_grep '^DK_WATCH_PID="[0-9]' "$d/.task.env"; refute_grep 'watch' "$d/process.md"
  herdr_untouched
}

@test "/clear 換 session 後 dk-resume <任務> 重綁，看板給重派指令" {
  sub_task; dk-spawn backend >/dev/null
  export CLAUDE_CODE_SESSION_ID=sess-2
  run dk-resume; [ "$status" -ne 0 ]
  run dk-resume login; [ "$status" -eq 0 ]
  [[ "$output" == *"見 .dkbo/SUBAGENT.md"*"login-backend：還沒寫 state"*"dk-spawn backend --resume"* ]]
  [ "$(cat "$DK_ROOT/.sessions/claude-sess-2")" = "$(basename "$d")" ]
  run dk-spawn backend --resume; [ "$status" -eq 0 ]
  herdr_untouched
}

@test "沒有任何 session 身分就不能綁，session id 有怪字元也不拿來當檔名" {
  sub_task
  CLAUDE_CODE_SESSION_ID="" run dk-resume login; [ "$status" -ne 0 ]; [[ "$output" == *"dk-status"* ]]
  CLAUDE_CODE_SESSION_ID="../../x" run dk-resume login; [ "$status" -ne 0 ]
}

# ── 執行與結波 ─────────────────────────────────────────────────────────────────
planned() { # 過了關卡①、還沒實體化的子代理任務
  no_herdr; printf '.dkbo/\n.worktrees/\n.fake/\n' > "$PROJECT/.gitignore"
  git -C "$PROJECT" add -f .gitignore; git -C "$PROJECT" commit -qm ignore
  dk-task-new login "使用者登入" --workers subagent >/dev/null
  d=$(ls -d "$DK_ROOT"/tasks/*-login); fixture_brief "$d"; sed -i 's/kinds: claude codex/kinds: claude/' "$d/brief.md"
  echo "$(date +%Y-%m-%dT%H:%M) gate1 approved" >> "$d/process.md"
}

@test "dk-leader --run：切 worktree、跑依賴鉤子、不開 tab、同一個 session 續當，重跑冪等" {
  planned; echo 'DK_SETUP_CMD="echo ok > .setup"' >> "$DK_ROOT/settings.env"
  run dk-leader login --run; [ "$status" -eq 0 ]; [[ "$output" == *"你就是執行領導"* ]]
  [ -f "$PROJECT/.worktrees/login/.setup" ]
  grep -q '^DK_TASK_TAB=""$' "$d/.task.env"; grep -q "^DK_WORKTREE=\"$PROJECT/.worktrees/login\"$" "$d/.task.env"
  export CLAUDE_CODE_SESSION_ID=sess-9
  run dk-leader login --run; [ "$status" -eq 0 ]
  [ "$(grep -c ' handoff run-leader ' "$d/process.md")" -eq 1 ]; [ "$(grep -c ' materialize ' "$d/process.md")" -eq 1 ]
  [ -f "$DK_ROOT/.sessions/claude-sess-9" ]
  herdr_untouched
}

@test "dk-leader --run：依賴鉤子失敗只警告；開新領導的旗標、沒過關卡①都擋" {
  planned; echo 'DK_SETUP_CMD="false"' >> "$DK_ROOT/settings.env"
  run dk-leader login --run --kind claude; [ "$status" -ne 0 ]; [[ "$output" == *"不開新領導"* ]]
  sed -i '/gate1 approved/d' "$d/process.md"
  run dk-leader login --run; [ "$status" -ne 0 ]; [[ "$output" == *"關卡①"* ]]; [ ! -d "$PROJECT/.worktrees/login" ]
  echo "$(date +%Y-%m-%dT%H:%M) gate1 approved" >> "$d/process.md"
  run dk-leader login --run; [ "$status" -eq 0 ]; grep -q 'setup' "$d/process.md"
  herdr_untouched
}

@test "dk-leader --run：切到一半失敗就整批還原，排除後重跑會過" {
  setup_multirepo; planned; git -C "$REPO_API" branch dk/login
  run dk-leader login --run; [ "$status" -ne 0 ]
  [ ! -d "$PROJECT/.worktrees/login/main" ]; [ ! -f "$d/.repos" ]; refute git -C "$PROJECT" rev-parse -q --verify dk/login
  refute_grep 'handoff\|materialize' "$d/process.md"; grep -qx 'DK_WORKTREE=""' "$d/.task.env"
  git -C "$REPO_API" branch -D dk/login >/dev/null
  run dk-leader login --run; [ "$status" -eq 0 ]
  herdr_untouched
}

@test "dk-leader --run：多 repo 逐個切 worktree" {
  setup_multirepo; planned
  run dk-leader login --run; [ "$status" -eq 0 ]
  [ -d "$PROJECT/.worktrees/login/main" ]; [ -d "$PROJECT/.worktrees/login/api" ]; [ -d "$PROJECT/.worktrees/login/shared" ]
  grep -q ' materialize repos main api shared$' "$d/process.md"
  herdr_untouched
}

@test "結波閘門照擋：沒有裁定、缺報告、測試紅、改到沒人擁有的檔；過了就 commit 並清空名單" {
  sub_task; dk-spawn backend >/dev/null
  run dk-wave-close; [ "$status" -ne 0 ]; [[ "$output" == *verdict* ]]; [[ "$output" == *backend* ]]
  mkdir -p "$WORKTREE_PATH/src/api"; echo x > "$WORKTREE_PATH/src/api/a.sh"
  deliver backend backend src/api/a.sh >/dev/null
  dk-process "review 1 verdict a: ok"; dk-process "review-covered 1"
  echo y > "$WORKTREE_PATH/stray.txt"
  run dk-wave-close; [ "$status" -ne 0 ]; [[ "$output" == *stray.txt* ]]
  rm "$WORKTREE_PATH/stray.txt"
  echo 'DK_TEST_CMD="false"' >> "$DK_ROOT/settings.env"
  run dk-wave-close; [ "$status" -ne 0 ]
  echo 'DK_TEST_CMD="true"' >> "$DK_ROOT/settings.env"
  run dk-wave-close; [ "$status" -eq 0 ]
  [ ! -s "$d/.panes" ]; [ "$(git -C "$WORKTREE_PATH" log -1 --format=%s)" = "wave 1: backend qa" ]
  herdr_untouched
}

@test "dk-wave-close --agent 收掉一位，之後可以重派" {
  sub_task; dk-spawn backend >/dev/null
  run dk-wave-close --agent login-backend; [ "$status" -eq 0 ]; [[ "$output" == *TaskStop* ]]
  [ ! -s "$d/.panes" ]
  run dk-spawn backend; [ "$status" -eq 0 ]
  herdr_untouched
}

@test "dk-review 兩位 claude：每位一張派工單，都是隔離的" {
  sub_task; dk-spawn backend >/dev/null; dk-review-pack 1 >/dev/null
  run dk-review 1 --kinds "claude claude" --tier L; [ "$status" -eq 0 ]
  [ "$(grep -c '^{' <<< "$output")" -eq 2 ]
  [ "$(sheet 1 | jq -r .name)" != "$(sheet 2 | jq -r .name)" ]
  grep -q 'DK_ISOLATED=1' "$d/.blocked/$(sheet 2 | jq -r .name).prompt.md"
  grep -q ' review 1 spawned login-reviewer-' "$d/process.md"
  herdr_untouched
}

@test "計畫審查 --recheck：同一位還在就印 SendMessage 內容" {
  sub_task nowave; echo 要登入 >> "$d/request.md"; sed -i 's/^\(- \[ \] .*\)$/\1（檢查：手動）/' "$d/brief.md"
  sed -i 's/^DK_WAVE=.*/DK_WAVE=""/' "$d/.task.env"
  run dk-brief-review; [ "$status" -eq 0 ]; [ "$(sheet | jq -r .name)" = login-reviewer-p1 ]
  deliver reviewer-p1 reviewer >/dev/null; sed -i 's/可以開工/要改 1 處/' "$d/state/reviewer-p1.report.md"
  dk-process "brief-review verdict p1: 要改 1 處"; dk-msg --ack
  echo "補一行約束" >> "$d/brief.md"
  run dk-brief-review --recheck; [ "$status" -eq 0 ] || { echo "$output"; false; }
  [ "$(sheet | jq -r .to)" = login-reviewer-p1 ]
  grep -q ' brief-review round 2 p1' "$d/process.md"
  herdr_untouched
}

# ── 結案與其他命令 ──────────────────────────────────────────────────────────────
@test "dk-task-close --abandon 清掉每一份綁定，不碰 herdr" {
  sub_task nowave; echo "$(basename "$d")" > "$DK_ROOT/.sessions/claude-old"; echo other > "$DK_ROOT/.sessions/claude-other"
  run dk-task-close --abandon "不做了"; [ "$status" -eq 0 ] || { echo "$output"; false; }
  [ ! -e "$DK_ROOT/.sessions/claude-old" ]; [ ! -e "$DK_ROOT/.sessions/claude-sess-1" ]; [ -e "$DK_ROOT/.sessions/claude-other" ]
  herdr_untouched
}

@test "唯讀與記錄類命令在子代理任務都不需要 herdr" {
  sub_task; dk-spawn backend >/dev/null
  dk-title login; dk-status --json login | jq -e . >/dev/null; dk-pending list; dk-process "ruling: 甲 — 乙"
  dk-timeline; dk-metrics >/dev/null; dk-tier 1
  run dk-kind; [ "$status" -eq 0 ]
  herdr_untouched
}

@test "待決事項：建立不跳通知，人回答後 [DECISION] 落在訊息紀錄" {
  sub_task; run dk-pending add --task "$(basename "$d")" "要選哪個" "甲" "乙"; [ "$status" -eq 0 ] || { echo "$output"; false; }
  dk-pending answer 1A
  local i; for i in 1 2 3 4 5 6 7 8 9 10; do grep -q 'DECISION' "$d/messages.log" && break; sleep 0.3; done
  grep -q -- '-> leader-login \[DECISION\]' "$d/messages.log"; refute_grep undelivered "$d/process.md"
  herdr_untouched
}

@test "雜務照舊要 herdr，專案預設 subagent 也一樣" {
  sed -i 's/^DK_WORKERS=.*/DK_WORKERS="subagent"/' "$DK_ROOT/settings.env"
  run dk-chore backend "翻譯 README"; [ "$status" -eq 0 ]; grep -q 'agent start' "$HERDR_STUB_LOG"
  no_herdr; run dk-chore backend "翻譯 README"; [ "$status" -ne 0 ]; [[ "$output" == *"not running inside herdr"* ]]
}

@test "端到端：PATH 沒有 herdr、沒有 HERDR_*，從 dk-task-new 到自動合併結案" {
  local v p="" x; for v in ${!HERDR_@}; do unset "$v"; done
  IFS=: read -ra x <<< "$PATH"; for v in "${x[@]}"; do [ -x "$v/herdr" ] || p="$p${p:+:}$v"; done; export PATH="$p"
  refute command -v herdr
  echo 'DK_TEST_CMD="true"' >> "$DK_ROOT/settings.env"
  printf '.dkbo/\n.worktrees/\n.fake/\n' > .gitignore; git add -f .gitignore; git commit -qm ignore
  dk-task-new login "使用者登入" --workers subagent; d=$(ls -d "$DK_ROOT"/tasks/*-login)
  fixture_brief "$d"; echo "要一個登入頁" >> "$d/request.md"
  sed -i 's/kinds: claude codex/kinds: claude/; s/^\(- \[ \] .*\)$/\1（檢查：手動）/; s/^來源：test$/&\n結案方式：自動合併並關 tab/' "$d/brief.md"
  dk-brief-check
  dk-brief-review; deliver reviewer-p1 reviewer; dk-process "brief-review verdict p1: 可以開工"
  dk-wave-close --agent login-reviewer-p1
  dk-task-new login --gate1; grep -qx 'DK_FINISH="merge-close"' "$d/.task.env"
  dk-leader login --run
  wave() { # N ROLE ALIAS FILE
    local m="$2${3:+-$3}"
    dk-wave-open "$1"; dk-spawn "$2" ${3:+"$3"}
    mkdir -p "$PROJECT/.worktrees/login/$(dirname "$4")"; echo x > "$PROJECT/.worktrees/login/$4"
    deliver "$m" "$2" "$4"; dk-review-pack "$1"; dk-review "$1"; deliver reviewer-a reviewer
    dk-process "review $1 verdict a: ok"; dk-process "ruling: 照審查結果 — 沒有要改的"
  }
  wave 1 backend "" src/api/a.sh; dk-spawn qa; deliver qa qa; dk-wave-close
  wave 2 frontend cart src/web/a.sh; dk-wave-close
  dk-review-pack --task; dk-review --task --tier L --effort high; deliver reviewer-a reviewer
  dk-process "review task verdict a: ok"; dk-wave-close --agent login-reviewer-a
  printf '# 報告\n完成\n' > "$d/report.md"
  run dk-task-close --auto; [ "$status" -eq 0 ] || { echo "$output"; false; }
  [ -f src/api/a.sh ]; [ -f src/web/a.sh ]; [ ! -d "$PROJECT/.worktrees/login" ]
  grep -q ' task-close merged ' "$d/process.md"
  [ "$(grep -c ' dev-done wave ' "$d/process.md")" -eq 2 ]
  [ -z "$(compgen -G "$DK_ROOT/.sessions/claude-*")" ]; [ ! -e "$d/.blocked" ]
  grep -q '使用者登入.*done' "$DK_ROOT/tasks/INDEX.md"
}

# ── 審查退回後補的 ──────────────────────────────────────────────────────────────
second_wave() { # 波 1 全員交過並結了，波 2 開著，成員跟波 1 一樣；state 檔都還是上一波的 done
  sub_task nowave
  sed -i 's/^| 2 | 實作 | frontend-cart .*/| 2 | 實作 | backend | 續作 | M | 可用 | 預設 |\n| 2 | 實作 | qa | 再驗 | S | 全過 | |/' "$d/brief.md"
  dk-wave-open 1 >/dev/null; dk-spawn backend >/dev/null; dk-spawn qa >/dev/null
  mkdir -p "$WORKTREE_PATH/src/api"; echo x > "$WORKTREE_PATH/src/api/a.sh"
  deliver backend backend src/api/a.sh >/dev/null; deliver qa qa >/dev/null
  dk-review-pack 1 >/dev/null; dk-review 1 >/dev/null 2>&1; deliver reviewer-a reviewer >/dev/null
  dk-process "review 1 verdict a: ok"; dk-wave-close >/dev/null; dk-wave-open 2 >/dev/null
}

@test "跨波：只印派工單、沒開工的 dev／qa／reviewer 不算交件，看板與結波都認得" {
  second_wave; dk-spawn backend >/dev/null; dk-spawn qa >/dev/null
  dk-review-pack 2 >/dev/null; dk-review 2 >/dev/null 2>&1
  run dk-resume; local m
  for m in backend qa reviewer-a; do [[ "$output" == *"login-$m：派了但還沒交"* ]] || { echo "$m"; false; }; done
  dk-process "review 2 skipped: 測試用"
  run dk-wave-close; [ "$status" -ne 0 ]
  for m in backend qa reviewer-a; do [[ "$output" == *"派了但還沒交: login-$m"* ]] || { echo "$output"; false; }; done
  [ -s "$d/.panes" ]
  run dk-wave-close --force; [ "$status" -eq 0 ]; [[ "$output" == *TaskStop*login-qa* ]]
  herdr_untouched
}

@test "跨波：state 內容沒變但回了 [DONE] 或 [FIXED] 就算交了" {
  second_wave; dk-spawn backend >/dev/null; dk-spawn qa >/dev/null
  emp backend backend dk-msg leader "[FIXED] 核對過，不用改" >/dev/null; emp qa qa dk-msg leader "[DONE] 重驗過" >/dev/null
  run dk-resume; [[ "$output" == *"login-backend：done"*"login-qa：done"* ]]
  dk-process "review 2 skipped: 測試用"
  run dk-wave-close; [ "$status" -eq 0 ] || { echo "$output"; false; }
}

@test "請 qa 重驗之後還沒交，結波照擋" {
  sub_task; dk-spawn qa >/dev/null; deliver qa qa >/dev/null; dk-msg qa "[TASK] 再驗一次" >/dev/null 2>&1
  run dk-resume; [[ "$output" == *"login-qa：重派後還沒交"* ]]
  dk-process "review 1 skipped: 測試用"
  run dk-wave-close; [ "$status" -ne 0 ]; [[ "$output" == *"派了但還沒交: login-qa"* ]]
}

@test "已交件的 dev 用 --resume 換人：新的那位交件前不算完成" {
  sub_task; dk-spawn backend >/dev/null; deliver backend backend >/dev/null
  dk-spawn backend --resume >/dev/null 2>&1
  run dk-resume; [[ "$output" == *"dev 還沒交齊：等 backend"* ]]
  deliver backend backend >/dev/null; run dk-resume; [[ "$output" == *"dev 全員完成"* ]]
}

@test "還沒交的 reviewer 不能記 verdict（含整枝評議、計畫審查），記 skipped 可以" {
  second_wave; dk-review-pack 2 >/dev/null; dk-review 2 >/dev/null 2>&1
  run dk-process "review 2 verdict a: ok"; [ "$status" -eq 2 ]; [[ "$output" == *"login-reviewer-a 派了但還沒交"* ]]
  run dk-process "review task verdict a: ok"; [ "$status" -eq 2 ]
  refute_grep ' review 2 verdict\| review task verdict' "$d/process.md"
  dk-process "review 2 verdict a: skipped (叫不起來)"
  deliver reviewer-a reviewer >/dev/null; dk-process "review 2 verdict a: ok"
  dk-spawn reviewer p1 --isolated >/dev/null
  run dk-process "brief-review verdict p1: 可以開工"; [ "$status" -eq 2 ]
  echo '## 結論' > "$d/state/reviewer-p1.report.md"; dk-process "brief-review verdict p1: 可以開工"
}

@test "多窗格任務不看快照：跨波留下的 done 照舊能記 verdict、能結波" {
  d=$(fixture_task login 使用者登入); fixture_brief "$d"; dk-wave-open 1 >/dev/null
  printf 'status: done\ntouched: []\nreport: state/qa.report.md\n' > "$d/state/qa.md"; cp "$d/state/qa.md" "$d/state/reviewer-a.md"
  dk-spawn qa >/dev/null; dk-spawn reviewer a --isolated >/dev/null
  dk-process "review 1 verdict a: ok"
  run dk-wave-close; [ "$status" -eq 0 ] || { echo "$output"; false; }
  [[ "$output" != *派了但還沒交* ]]
}

@test "dev 交接給還沒派的 qa：落盤回 0，qa 的提示檔看得到；不是本波成員照擋" {
  sub_task; dk-spawn backend >/dev/null; deliver backend backend >/dev/null
  run emp backend backend dk-msg qa "[DONE] 登入 API 好了"; [ "$status" -eq 0 ]; [[ "$output" == *"還沒派"* ]]
  grep -q 'login-backend -> login-qa \[DONE\] 登入 API 好了$' "$d/messages.log"
  run emp backend backend dk-msg login-qa "[QUESTION] 測試帳號是哪個"; [ "$status" -eq 0 ]
  grep -q 'login-backend -> login-qa \[RELAY\] \[QUESTION\]' "$d/messages.log"
  dk-spawn qa >/dev/null
  grep -q 'login-backend -> login-qa \[DONE\] 登入 API 好了' "$d/.blocked/login-qa.prompt.md"
  run emp backend backend dk-msg frontend-cart "[DONE] 好了"; [ "$status" -ne 0 ]   # 波 2 的人
  refute_grep frontend-cart "$d/messages.log"
}

@test "提示檔不帶上一波寄給同名員工的訊息" {
  second_wave; sed -i '1i 2020-01-01T00:00 login-backend -> login-qa [DONE] 很久以前' "$d/messages.log"
  dk-spawn qa >/dev/null; refute_grep 很久以前 "$d/.blocked/login-qa.prompt.md"
}

@test "最後一位 dev 以 [FIXED] 交件也記 dev-done，重送不重記" {
  sub_task; dk-spawn backend >/dev/null; deliver backend backend >/dev/null
  dk-msg backend "[BUG] 空密碼回 500" >/dev/null 2>&1
  printf 'status: done\nstep: 修好\ntouched: []\nreport: state/backend.report.md\n' > "$d/state/backend.md"
  run emp backend backend dk-msg leader "[FIXED] 修好了"; [ "$status" -eq 0 ]; [[ "$output" == *"dev 全員完成"* ]]
  emp backend backend dk-msg leader "[FIXED] 修好了" >/dev/null
  [ "$(grep -c ' dev-done wave 1 ' "$d/process.md")" -eq 2 ]   # 第一次交件一行、返工後一行
}

@test "state 還沒寫 done 的 [FIXED] 不算交件" {
  sub_task; dk-spawn backend >/dev/null; printf 'status: working\n' > "$d/state/backend.md"
  emp backend backend dk-msg leader "[FIXED] 好了" >/dev/null
  refute_grep dev-done "$d/process.md"; run dk-resume; [[ "$output" == *"dev 還沒交齊：等 backend"* ]]
}

@test "dk-brief-check 沒綁任務只印一次錯誤" {
  no_herdr; run dk-brief-check; [ "$status" -ne 0 ]
  [ "$(grep -c 'no task bound' <<< "$output")" -eq 1 ]
}

@test ".task.env 有 DK_TASK_WORKERS 但讀不出值就報錯，不當 panes" {
  sub_task; local v
  for v in 'DK_TASK_WORKERS=subagent' "DK_TASK_WORKERS='subagent'" 'DK_TASK_WORKERS=""' 'export DK_TASK_WORKERS="subagent"'; do
    sed -i '/DK_TASK_WORKERS/d' "$d/.task.env"; echo "$v" >> "$d/.task.env"
    run dk-spawn backend; [ "$status" -ne 0 ]; [[ "$output" == *"DK_TASK_WORKERS 只能是 panes 或 subagent"* ]] || { echo "$v：$output"; false; }
  done
}

@test "dk-task-close --abandon 提醒停掉還在名單上的子代理" {
  sub_task; dk-spawn backend >/dev/null
  run dk-task-close --abandon "不做了"; [ "$status" -ne 0 ]   # 跟多窗格一樣，名單沒清空不結案
  dk-wave-close --force >/dev/null
  run dk-task-close --abandon "不做了"; [ "$status" -eq 0 ] || { echo "$output"; false; }
  [[ "$output" == *TaskStop*login-backend* ]]
}

@test "整枝評議的 reviewer 還在名單上：結案擋下並列出名字與收掉的指令，照做就過這一關" {
  sub_task; dk-wave-close --force >/dev/null 2>&1 || true
  dk-spawn reviewer a --isolated >/dev/null; sed -i 's/^DK_WAVE=.*/DK_WAVE=""/' "$d/.task.env"; echo '# 報告' > "$d/report.md"
  run dk-task-close; [ "$status" -eq 1 ]
  [[ "$output" == *"dk-wave-close --agent login-reviewer-a"* ]]; [[ "$output" != *"live panes remain"* ]]
  dk-wave-close --agent login-reviewer-a >/dev/null
  run dk-task-close; [[ "$output" != *"還在名單上"* ]]
  herdr_untouched
}

@test "多窗格任務的同一句訊息不變" {
  d=$(fixture_task login 使用者登入); echo '# 報告' > "$d/report.md"; echo 'login-reviewer-a wB:p9 1 review 1 1' > "$d/.panes"
  run dk-task-close; [ "$status" -eq 1 ]; grep -qxF 'dk-task-close: live panes remain; run dk-wave-close first' <<< "$output"
}

@test "dk-msg 印的送訊指示寫明名字被拿走時改用 agent ID" {
  sub_task; dk-spawn backend >/dev/null
  run dk-msg backend "[DECISION] 用 A"; [[ "$output" == *"agent ID"*"不要重派"* ]]
}

# ── 文件 ───────────────────────────────────────────────────────────────────────
@test "docs: SUBAGENT.md 寫明怎麼選、派工規則與每一條限制" {
  local f="$REPO_ROOT/.dkbo/SUBAGENT.md" t
  for t in 'DK_WORKERS' '--workers subagent' '`model` 與 `effort` 一定要帶' 'SendMessage' 'dk-spawn … --resume' '沒有守望' '[LIMIT]' \
           '員工 guard 沒有接上' 'CLAUDE_CODE_MAX_SUBAGENT_SPAWN_DEPTH' 'CLAUDE_CODE_MAX_CONCURRENT_SUBAGENTS' \
           'CLAUDE_CODE_SUBAGENT_MODEL_FORCE' 'CLAUDE_CODE_EFFORT_LEVEL' '2.1.292' '權限模式不能分開設' 'dk-chore' \
           '用 agent ID 重送，不要重派' '背景子代理會繼續跑' '`claude --continue` 或不帶 ID' '等監看結束的指令' '漏帶身分前綴' '這三個' \
           '整枝評議裁定後' '每一波都照新的派工單' '還沒派的待命成員'; do
    grep -qF -- "$t" "$f" || { echo "缺：$t"; false; }
  done
}

@test "docs: 每一篇入口都指到 SUBAGENT.md，README 兩種語言都寫怎麼選" {
  local f
  for f in .dkbo/LEADER.md .dkbo/README.md .dkbo/skills/brain/SKILL.md .dkbo/skills/plan/SKILL.md \
           .dkbo/skills/run/SKILL.md .dkbo/skills/init/SKILL.md README.md README.en.md .dkbo/settings.env; do
    grep -q 'SUBAGENT\.md' "$REPO_ROOT/$f" || { echo "$f 沒提"; false; }
  done
  for f in README.md README.en.md .dkbo/README.md; do
    grep -q 'DK_WORKERS' "$REPO_ROOT/$f"; grep -qF -- '--workers' "$REPO_ROOT/$f"
  done
  for f in plan run; do grep -q 'effort 一定要帶' "$REPO_ROOT/.dkbo/skills/$f/SKILL.md"; done
  grep -q '沒有 qa 的波，審查裁定後即可結波' "$REPO_ROOT/.dkbo/skills/run/SKILL.md"; grep -q '等監看結束的指令' "$REPO_ROOT/.dkbo/skills/run/SKILL.md"
  grep -q '子代理' "$REPO_ROOT/.dkbo/PROTOCOL.md"; grep -q '子代理' "$REPO_ROOT/.dkbo/ENTRY.md"
  grep -qx 'DK_WORKERS="panes" .*' "$REPO_ROOT/.dkbo/templates/seed/settings.seed.env"
  changes_text 2026-12-27-subagent-workers 'feat(workers): 員工可以改用' | grep -c 'DK_WORKERS' >/dev/null
}
