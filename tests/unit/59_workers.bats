load ../helpers
bats_require_minimum_version 1.5.0
# 員工怎麼跑：panes（多窗格，預設）與 subagents（領導用 Claude Code 的 Agent 工具派）。
# 這一檔的 setup 是「不在 herdr 裡」：沒有 HERDR_*，PATH 最前面的 herdr 一被叫就留紀錄並失敗。
setup() {
  setup_project
  HB="$PROJECT/nohbin"; mkdir -p "$HB"; CALLED="$PROJECT/herdr-called.log"
  printf '#!/usr/bin/env bash\necho "$*" >> "%s"\nexit 97\n' "$CALLED" > "$HB/herdr"; chmod +x "$HB/herdr"
  unset HERDR_ENV HERDR_PANE_ID HERDR_WORKSPACE_ID HERDR_TAB_ID CLAUDE_CODE_EFFORT_LEVEL CLAUDE_CODE_SUBAGENT_MODEL_FORCE
  export CLAUDE_CODE_SESSION_ID=sess-1
}
teardown() { teardown_project; }

no_herdr() { [ ! -e "$CALLED" ] || { echo "herdr 被叫了：$(cat "$CALLED")"; false; }; }
herdr_env() { export HERDR_ENV=1 HERDR_PANE_ID=wB:p1 HERDR_WORKSPACE_ID=wB HERDR_TAB_ID=wB:t1; }   # 換回 stub herdr
sub_path() { export PATH="$HB:$PATH"; }
set_env() { printf '%s\n' "$1" >> "$DK_ROOT/settings.env"; }
one_wave() { # DIR — 一波、一位 dev、一位 qa
  fixture_brief "$1"
  sed -i '/^| 2 |/d; /^| frontend-cart/d; s/| frontend-cart, qa |/| qa |/; s/^- \[ \] .*/&（檢查：跑測試）/' "$1/brief.md"
}
sub_task() { # → 已實體化、波 1 開著的子代理任務（不經 dk-task-new）
  sub_path
  local d; d=$(HERDR_PANE_ID=sid-sess-1 fixture_task login "登入") || return 1
  echo 'DK_TASK_WORKERS="subagents"' >> "$d/.task.env"
  sed -i 's/^DK_WORKSPACE=.*/DK_WORKSPACE=""/; s/^DK_ROOT_PANE=.*/DK_ROOT_PANE=""/' "$d/.task.env"
  one_wave "$d"; echo "2026-01-01T00:00 task-new x" > "$d/process.md"
  dk-wave-open 1 >/dev/null || return 1
  echo "$d"
}
who() { echo "$1/.blocked/sub/$2.sh"; }   # 這位員工的身分指令
report_ok() { printf '## 做了什麼\nx\n## 測試\n### 紅\n$ t\nfail\n### 綠\n$ t\nok\n' > "$1"; }
finish_dev() { # DIR NAME [touched]
  report_ok "$1/state/$2.report.md"
  { echo 'status: done'; echo 'touched:'; [ -z "${3:-}" ] || echo "  - $3"; echo "report: state/$2.report.md"; } > "$1/state/$2.md"
}

# ── 選哪一種 ─────────────────────────────────────────────────────────────────
@test "沒有 DK_WORKERS 鍵就是 panes：不在 herdr 裡照舊拒絕，在 herdr 裡建出來的 .task.env 沒有新鍵" {
  sed -i '/^DK_WORKERS=/d' "$DK_ROOT/settings.env"
  run dk-task-new login "登入"; [ "$status" -ne 0 ]; grep -q 'not running inside herdr' <<< "$output"
  herdr_env
  run dk-task-new login "登入"; [ "$status" -eq 0 ]
  refute_grep 'DK_TASK_WORKERS' "$output/.task.env"
  refute_grep 'workers' "$output/process.md"
}
@test "出廠預設是 panes：seed 有這個鍵，本倉 settings.env 沒設（只留註解）" {
  grep -q '^# DK_WORKERS="panes"' "$REPO_ROOT/.dkbo/settings.env"; refute_grep '^DK_WORKERS=' "$REPO_ROOT/.dkbo/settings.env"
  grep -q '^DK_WORKERS="panes"' "$DK_ROOT/templates/seed/settings.seed.env"
}
@test "DK_WORKERS 打錯字就報錯，不猜；--workers 打錯也是" {
  herdr_env; set_env 'DK_WORKERS="subagent"'
  run dk-task-new login "登入"; [ "$status" -ne 0 ]
  grep -q "DK_WORKERS" <<< "$output"; grep -q 'panes' <<< "$output"
  [ -z "$(ls -d "$DK_ROOT"/tasks/*-login 2>/dev/null)" ]
  run dk-task-new login "登入" --workers foo; [ "$status" -ne 0 ]; grep -q -- '--workers' <<< "$output"
}
@test "設定檔選 subagents：不用 herdr 就能開任務，寫進 .task.env 與 process，並接好兩份 agent 定義" {
  sub_path; set_env 'DK_WORKERS="subagents"'
  run --separate-stderr dk-task-new login "登入"
  [ "$status" -eq 0 ]; d="$output"; [ -d "$d" ]
  grep -qx 'DK_TASK_WORKERS="subagents"' "$d/.task.env"
  grep -q ' workers subagents$' "$d/process.md"
  [ "$(cat "$DK_ROOT/.sessions/sid-sess-1")" = "$(basename "$d")" ]
  for a in dkbo-worker dkbo-reviewer; do [ -L "$PROJECT/.claude/agents/$a.md" ]; grep -q "^name: $a" "$PROJECT/.claude/agents/$a.md"; done
  no_herdr
}
@test "開任務時臨時換：--workers 蓋過設定檔，兩個方向都行" {
  herdr_env; set_env 'DK_WORKERS="subagents"'
  run --separate-stderr dk-task-new aa "甲" --workers panes; [ "$status" -eq 0 ]; refute_grep DK_TASK_WORKERS "$output/.task.env"
  sed -i '$d' "$DK_ROOT/settings.env"
  run --separate-stderr dk-task-new bb "乙" --workers subagents; [ "$status" -eq 0 ]; grep -q '^DK_TASK_WORKERS="subagents"' "$output/.task.env"
}
@test "建立後不能換：--gate1 帶 --workers 拒絕；改設定檔、設環境變數都不影響" {
  d=$(sub_task); set_env 'DK_WORKERS="panes"'
  run dk-task-new login --gate1 --workers panes; [ "$status" -ne 0 ]; grep -q '不能換' <<< "$output"
  DK_TASK_WORKERS=panes DK_WORKERS=panes run dk-spawn backend; [ "$status" -eq 0 ]; grep -q 'dkbo-worker' <<< "$output"
  no_herdr
}
@test "舊任務沒有鍵：環境裡殘留 DK_TASK_WORKERS=subagents 也當 panes" {
  herdr_env; d=$(fixture_task login "登入"); set_env 'DK_WORKERS="subagents"'
  DK_TASK_WORKERS=subagents run dk-spawn backend; [ "$status" -eq 0 ]
  refute grep -q 'dkbo-worker' <<< "$output"; stub_calls | grep -q 'agent start login-backend'
}
@test ".task.env 的值看不懂就停，不當成任何一種" {
  d=$(sub_task); sed -i 's/^DK_TASK_WORKERS=.*/DK_TASK_WORKERS="sub"/' "$d/.task.env"
  run dk-spawn backend; [ "$status" -ne 0 ]; grep -q 'DK_TASK_WORKERS' <<< "$output"
}
@test "佇列裡的任務（含 BOSS 派的）遇到子代理模式：什麼都不建，說明要帶 --workers panes" {
  herdr_env; mkdir -p "$DK_ROOT/.sessions/queue/login"; set_env 'DK_WORKERS="subagents"'
  run dk-task-new login "登入"; [ "$status" -ne 0 ]; grep -q -- '--workers panes' <<< "$output"
  [ -z "$(ls -d "$DK_ROOT"/tasks/*-login 2>/dev/null)" ]
  run dk-task-new login "登入" --workers panes; [ "$status" -eq 0 ]
}
@test ".claude/agents 已有同名的自訂檔：不覆蓋，停下說明" {
  sub_path; mkdir -p "$PROJECT/.claude/agents"; echo mine > "$PROJECT/.claude/agents/dkbo-worker.md"
  run dk-task-new login "登入" --workers subagents; [ "$status" -ne 0 ]; grep -q 'dkbo-worker.md' <<< "$output"
  [ "$(cat "$PROJECT/.claude/agents/dkbo-worker.md")" = mine ]
  [ -z "$(ls -d "$DK_ROOT"/tasks/*-login 2>/dev/null)" ]
}

# ── 只支援 claude ───────────────────────────────────────────────────────────
@test "開任務：DK_REVIEW_KINDS 或 DK_LEADER_KIND 含 claude 以外的就停，說怎麼改" {
  sub_path; set_env 'DK_REVIEW_KINDS="claude codex"'
  run dk-task-new login "登入" --workers subagents; [ "$status" -ne 0 ]
  grep -q 'DK_REVIEW_KINDS' <<< "$output"; grep -q 'codex' <<< "$output"
  set_env 'DK_REVIEW_KINDS="claude"'; set_env 'DK_LEADER_KIND="agy"'
  run dk-task-new login "登入" --workers subagents; [ "$status" -ne 0 ]; grep -q 'DK_LEADER_KIND' <<< "$output"
}
@test "派工：角色設成 codex 或 --kind codex 都擋，什麼都不記；--kind claude 可以派" {
  d=$(sub_task); sed -i 's/^kind:.*/kind: codex/' "$DK_ROOT/roles/backend.md"; before=$(cat "$d/process.md")
  run dk-spawn backend; [ "$status" -ne 0 ]; grep -q '只支援 claude' <<< "$output"; grep -q 'roles/backend.md' <<< "$output"
  [ ! -s "$d/.panes" ]; [ "$(cat "$d/process.md")" = "$before" ]
  run dk-spawn backend --kind claude; [ "$status" -eq 0 ]
  run dk-spawn qa --kind agy; [ "$status" -ne 0 ]; grep -q '只支援 claude' <<< "$output"
}
@test "brief-check：子代理任務的成員角色或審查欄用到 codex 就 FAIL；panes 任務不受影響" {
  d=$(sub_task); sed -i 's/^kind:.*/kind: codex/' "$DK_ROOT/roles/backend.md"
  sed -i 's/| 測試過 | 預設 |/| 測試過 | kinds: claude agy |/' "$d/brief.md"
  run dk-brief-check; [ "$status" -ne 0 ]
  grep -q 'FAIL.*backend.*codex' <<< "$output"; grep -q 'FAIL.*agy' <<< "$output"
  sed -i '/^DK_TASK_WORKERS/d' "$d/.task.env"
  run dk-brief-check "$d/brief.md"; refute grep -q '只支援 claude' <<< "$output"
}
@test "審查：--kinds、brief 審查欄、DK_REVIEW_KINDS 含其他 kind 都整個停，不濾掉改派別人" {
  d=$(sub_task); mkdir -p "$d/waves"; echo diff > "$d/waves/1.diff"
  run dk-review --kinds "claude codex" 1; [ "$status" -ne 0 ]; grep -q '只支援 claude' <<< "$output"
  set_env 'DK_REVIEW_KINDS="claude agy"'
  run dk-review 1; [ "$status" -ne 0 ]; grep -q 'agy' <<< "$output"
  refute_grep 'spawned' "$d/process.md"; [ ! -s "$d/.panes" ]
}

# ── 派工 ─────────────────────────────────────────────────────────────────────
@test "dk-spawn：第一行仍是 agent 名，接著是 Agent 工具要的參數；登記、process 照舊，不碰 herdr" {
  d=$(sub_task)
  run --separate-stderr dk-spawn backend --tier S --model sonnet --effort high; [ "$status" -eq 0 ]
  [ "${lines[0]}" = "login-backend sub:login-backend" ]
  for w in 'subagent_type: dkbo-worker' 'name: login-backend' 'model: sonnet' 'effort: high' 'run_in_background: true'; do grep -qF "$w" <<< "$output"; done
  p="$d/.blocked/sub/login-backend.prompt.md"; grep -qF "prompt: 先完整讀 $p" <<< "$output"; [ -s "$p" ]
  awk '$1=="login-backend" && $2=="sub:login-backend" && NF==6 && $4=="dev" && $5>=1 {f=1} END{exit !f}' "$d/.panes"
  grep -q ' spawn login-backend (claude S)' "$d/process.md"
  grep -q ' model 1 login-backend dev claude S sonnet/high$' "$d/process.md"
  [ -f "$d/.blocked/login-backend.spawn" ]
  no_herdr
}
@test "首段提示：身分指令、絕對路徑、cwd 不是 worktree、不准再開子代理、最後回覆；沒有未展開的 DK_ROOT 與 pane 字樣" {
  d=$(sub_task); dk-spawn backend >/dev/null; p="$d/.blocked/sub/login-backend.prompt.md"
  for w in "$(who "$d" login-backend)" "$WORKTREE_PATH" 'cd ' '禁止使用 subagent' "$d/briefs/backend.md" "$DK_ROOT/PROTOCOL.md" '最後回覆' '不是領導'; do
    grep -qF -- "$w" "$p" || { echo "缺 $w"; false; }; done
  refute_grep -F '$DK_ROOT/' "$p"; refute_grep '你的 pane 在' "$p"; refute_grep -F "用 $DK_ROOT/bin/dk-msg" "$p"
}
@test "首段提示：接手與續作的字樣照舊帶到，換人照記 ruling" {
  d=$(sub_task); dk-spawn backend >/dev/null; p="$d/.blocked/sub/login-backend.prompt.md"
  run dk-spawn backend --handoff "修不好" --tier L; [ "$status" -eq 0 ]; grep -q '接手的員工（換人原因：修不好）' "$p"
  grep -q 'ruling: 換 claude/L 接手 login-backend' "$d/process.md"
  [ "$(grep -c '^login-backend ' "$d/.panes")" = 1 ]
  dk-spawn backend --resume >/dev/null; grep -q '重新啟動的員工' "$p"; no_herdr
}
@test "身分指令：DK_ROLE/DK_AGENT 正確，只准 dk-msg 與 dk-whoami；路徑含空白與引號也不壞" {
  d=$(sub_task); dk-spawn backend >/dev/null; w=$(who "$d" login-backend)
  run "$w" dk-whoami; [ "$output" = "employee backend login-backend $d" ]
  run "$w" dk-task-close; [ "$status" -eq 2 ]
  run "$w" bash -c 'echo hi'; [ "$status" -eq 2 ]
  . "$DK_ROOT/lib/common.sh"; . "$DK_ROOT/lib/workers.sh"
  weird="$PROJECT/a b\$(touch $PROJECT/pwned)'q"; mkdir -p "$weird/.blocked"
  dk_sub_identity "$weird" login-x backend 1 >/dev/null
  run "$weird/.blocked/sub/login-x.sh" dk-whoami
  [ "$output" = "employee backend login-x $weird" ]; [ ! -e "$PROJECT/pwned" ]
}
@test "reviewer 用 dkbo-reviewer；審查名單照記，Agent 參數印得出來，切片照產" {
  d=$(sub_task); mkdir -p "$d/waves"; echo diff > "$d/waves/1.diff"
  run dk-review --tier L 1; [ "$status" -eq 0 ]
  grep -q 'subagent_type: dkbo-reviewer' <<< "$output"; grep -q 'name: login-reviewer-a' <<< "$output"
  grep -q ' review 1 spawned login-reviewer-a(claude)$' "$d/process.md"
  [ -f "$d/briefs/reviewer-a.md" ]; w=$(who "$d" login-reviewer-a)
  run "$w" dk-msg backend "[BUG] x"; [ "$status" -eq 2 ]; grep -q isolated <<< "$output"
  no_herdr
}
@test "會蓋掉 model／effort 的環境變數：警告並記 process" {
  d=$(sub_task)
  CLAUDE_CODE_EFFORT_LEVEL=low CLAUDE_CODE_SUBAGENT_MODEL_FORCE=1 run dk-spawn backend; [ "$status" -eq 0 ]
  grep -q 'CLAUDE_CODE_EFFORT_LEVEL' <<< "$output"; grep -q 'CLAUDE_CODE_SUBAGENT_MODEL_FORCE' <<< "$output"
  grep -q 'workers-override login-backend' "$d/process.md"
}
@test "切片波次檢查與熔斷在子代理模式照樣擋" {
  d=$(sub_task); sed -i 's/（波 1）/（波 9）/' "$d/briefs/backend.md"
  run dk-spawn backend; [ "$status" -ne 0 ]; grep -q '切片是第 9 波' <<< "$output"
  sed -i 's/（波 9）/（波 1）/' "$d/briefs/backend.md"; dk-kind down claude >/dev/null
  run dk-spawn backend --kind claude; [ "$status" -ne 0 ]; grep -q 'dk-kind up claude' <<< "$output"
}

# ── 訊息 ─────────────────────────────────────────────────────────────────────
@test "dev 送 [DONE]：state 沒寫好照退；全員交齊的那一則推聚合到 messages.log，只推一次" {
  d=$(sub_task); dk-spawn backend >/dev/null; w=$(who "$d" login-backend)
  run "$w" dk-msg leader "[DONE] 好了"; [ "$status" -eq 2 ]
  finish_dev "$d" backend
  run "$w" dk-msg leader "[DONE] 好了"; [ "$status" -eq 0 ]
  grep -q 'login-backend -> leader-login \[DONE\] 好了' "$d/messages.log"
  grep -q ' dev-done wave 1 (1: backend)' "$d/process.md"
  [ "$(grep -c 'dk-watch -> leader-login \[DONE\] wave 1 dev 全員完成' "$d/messages.log")" = 1 ]
  dk-watch --ensure >/dev/null; [ "$(grep -c 'dk-watch -> leader-login \[DONE\]' "$d/messages.log")" = 1 ]
  refute_grep 'watch \(died\|restarted\)' "$d/process.md"; refute_grep 'DK_WATCH_PID="[0-9]' "$d/.task.env"
  no_herdr
}
@test "領導送 [BUG]：落檔、算重新指派、印出 SendMessage 的對象與內文；返工再交會再推一次聚合" {
  d=$(sub_task); dk-spawn backend >/dev/null; w=$(who "$d" login-backend); finish_dev "$d" backend
  "$w" dk-msg leader "[DONE] 好了" >/dev/null
  run dk-msg login-backend "[BUG] review: 見 report"; [ "$status" -eq 0 ]
  grep -q 'SendMessage' <<< "$output"; grep -q 'to: login-backend' <<< "$output"
  grep -qF '[BUG] from leader-login: review: 見 report' <<< "$output"
  grep -q 'leader-login -> login-backend \[BUG\]' "$d/messages.log"
  [ -f "$d/.blocked/login-backend.redispatch" ]; [ ! -f "$d/.blocked/wave-1.devdone" ]
  echo 'notes: fixed' >> "$d/state/backend.md"
  "$w" dk-msg leader "[FIXED] 根因 x" >/dev/null
  [ "$(grep -c 'dev-done wave 1' "$d/process.md")" = 2 ]; no_herdr
}
@test "員工之間的訊息：落檔、印「要領導轉」；qa 的 [BUG] 照記返工；dk-resume 列出來直到 ack" {
  d=$(sub_task); dk-spawn backend >/dev/null; dk-spawn qa >/dev/null
  run "$(who "$d" login-qa)" dk-msg backend "[BUG] 空密碼回 500"; [ "$status" -eq 0 ]
  grep -q '轉' <<< "$output"; grep -q ' rework 1 backend qa$' "$d/process.md"
  grep -q 'login-qa -> login-backend \[BUG\] 空密碼回 500' "$d/messages.log"
  run dk-resume; grep -q 'login-qa -> login-backend \[BUG\]' <<< "$output"
  dk-msg --ack; run dk-resume
  refute grep -q '^[^ ]* login-qa -> login-backend \[BUG\]' <<< "$output"
  no_herdr
}
@test "沒帶身分的子代理會被認成領導：對 leader 送非 [DECISION] 的訊息一律拒絕並說明" {
  d=$(sub_task); dk-spawn backend >/dev/null
  run dk-msg leader "[DONE] 好了"; [ "$status" -eq 2 ]; grep -q '身分' <<< "$output"
  refute_grep 'leader-login -> leader-login' "$d/messages.log"
  run dk-msg leader "[DECISION] 待決 1A"; [ "$status" -eq 0 ]
  run dk-msg nobody "[TASK] x"; [ "$status" -ne 0 ]; grep -q UNDELIVERED "$d/messages.log"
}
@test "dk-pending 的答覆送得進子代理任務，不需要 herdr" {
  d=$(sub_task); n=$(dk-pending add --task "$(basename "$d")" "選哪個" 甲 乙)
  dk-pending answer "${n}a" >/dev/null
  for _ in 1 2 3 4 5 6 7 8 9 10; do grep -q 'DECISION' "$d/messages.log" && break; sleep 0.3; done
  grep -q -- '-> leader-login \[DECISION\]' "$d/messages.log"; refute_grep undelivered "$d/process.md"
}
@test "whoami：子代理任務裡沒帶身分時，stderr 提醒子代理要用提示裡的身分指令" {
  d=$(sub_task)
  run --separate-stderr dk-whoami; [ "$output" = leader ]; grep -q '身分指令' <<< "$stderr"
}

# ── 守望、恢復、結波 ─────────────────────────────────────────────────────────
@test "逾時：沒有背景守望，跑任何 dk 指令時才查；reviewer 與整波逾時各提醒一次，不熔斷 kind" {
  d=$(sub_task); mkdir -p "$d/waves"; echo diff > "$d/waves/1.diff"; dk-review --tier L 1 >/dev/null 2>&1
  old=$(($(date +%s) - 5000)); awk -v o="$old" '{$3=o} 1' "$d/.panes" > "$d/p" && mv "$d/p" "$d/.panes"
  sed -i "s/^DK_WAVE_STARTED=.*/DK_WAVE_STARTED=\"$old\"/" "$d/.task.env"
  run dk-watch --ensure; [ "$status" -eq 0 ]; grep -q '子代理' <<< "$output"; dk-watch --ensure >/dev/null
  [ "$(grep -c 'TIMEOUT\] login-reviewer-a' "$d/messages.log")" = 1 ]
  [ "$(grep -c 'TIMEOUT\] wave 1' "$d/messages.log")" = 1 ]
  grep -q '^DK_KIND_DOWN=""' "$d/.task.env"; no_herdr
}
@test "dk-resume <任務>：重新綁定這個 session，列出還沒交差的與怎麼接回；已交差的不列" {
  d=$(sub_task); dk-spawn backend --tier S >/dev/null; dk-spawn qa >/dev/null; finish_dev "$d" backend
  export CLAUDE_CODE_SESSION_ID=sess-2
  run dk-resume; [ "$status" -ne 0 ]
  run dk-resume login; [ "$status" -eq 0 ]; [ "$(cat "$DK_ROOT/.sessions/sid-sess-2")" = "$(basename "$d")" ]
  grep -q '還沒交差' <<< "$output"
  grep -q 'login-qa.*dk-spawn qa --resume' <<< "$output"; refute grep -q 'dk-spawn backend' <<< "$output"
  grep -q 'SendMessage' <<< "$output"; [ "${#lines[@]}" -le 150 ]; no_herdr
}
@test "dk-wave-close：四道閘照跑，所有權外的改動照擋；關完清空名單，不碰 herdr" {
  d=$(sub_task); dk-spawn backend >/dev/null; finish_dev "$d" backend src/api/a.ts
  mkdir -p "$WORKTREE_PATH/src/api"; echo x > "$WORKTREE_PATH/src/api/a.ts"; echo x > "$WORKTREE_PATH/evil.txt"
  echo "2026-01-01T00:00 review 1 skipped: x" >> "$d/process.md"
  run dk-wave-close; [ "$status" -ne 0 ]; grep -q 'unowned change: evil.txt' <<< "$output"
  rm "$WORKTREE_PATH/evil.txt"
  run dk-wave-close; [ "$status" -eq 0 ]; [ ! -s "$d/.panes" ]
  grep -q 'wave-close 1 tests .* 1 agents closed' "$d/process.md"; no_herdr
}
@test "dk-wave-close --agent：移出名單、提醒用 TaskStop，不碰 herdr" {
  d=$(sub_task); dk-spawn backend >/dev/null
  run dk-wave-close --agent login-backend; [ "$status" -eq 0 ]; grep -q TaskStop <<< "$output"
  [ ! -s "$d/.panes" ]; no_herdr
}

# ── guard ────────────────────────────────────────────────────────────────────
hook() { # JSON
  printf '%s' "$1" | env -u DK_ROOT -u DK_TASK_DIR -u DK_AGENT CLAUDE_PROJECT_DIR="$PROJECT" "$DK_ROOT/hooks/dk-guard-sub"
}
@test "兩份 agent 定義：不給 Agent 與 SendMessage、掛 dk-guard-sub；reviewer 另掛 Write／Edit" {
  for a in dkbo-worker dkbo-reviewer; do f="$DK_ROOT/agents/$a.md"
    grep -q '^disallowedTools:.*Agent.*SendMessage' "$f"; grep -q 'dk-guard-sub' "$f"; refute_grep '^permissionMode' "$f"; done
  grep -q 'Write|Edit' "$DK_ROOT/agents/dkbo-reviewer.md"
}
@test "dk-guard-sub：擋的跟員工 guard 一樣，用 session 找到任務記 guard.log；讀專案自訂樣式" {
  d=$(sub_task); set_env 'DK_GUARD_DENY_RE="^terraform "'
  run hook '{"session_id":"sess-1","agent_type":"dkbo-worker","tool_name":"Bash","tool_input":{"command":"cd x && git push origin main"}}'
  [ "$status" -eq 2 ]; grep -q 'dkbo guard' <<< "$output"; grep -q ' dkbo-worker ' "$d/guard.log"
  run hook '{"session_id":"sess-1","agent_type":"dkbo-worker","tool_name":"Bash","tool_input":{"command":"terraform apply"}}'; [ "$status" -eq 2 ]
  run hook '{"session_id":"sess-1","agent_type":"dkbo-worker","tool_name":"Bash","tool_input":{"command":"git status"}}'; [ "$status" -eq 0 ]; [ -z "$output" ]
}
@test "dk-guard-sub：reviewer 寫專案與 worktree 的檔都擋，只准寫 tasks/<任務>/state/；.. 繞路也擋" {
  d=$(sub_task)
  j() { jq -nc --arg f "$1" --arg t "${2:-dkbo-reviewer}" '{session_id:"sess-1",agent_type:$t,tool_name:"Write",tool_input:{file_path:$f}}'; }
  for f in "$WORKTREE_PATH/src/a.ts" "$PROJECT/x" "$d/brief.md" "$d/state/../brief.md" "relative.txt"; do
    run hook "$(j "$f")"; [ "$status" -eq 2 ] || { echo "沒擋 $f"; false; }; done
  run hook "$(j "$d/state/reviewer-a.report.md")"; [ "$status" -eq 0 ]
  run hook "$(j /tmp/scratch-x)"; [ "$status" -eq 0 ]
  run hook "$(j "$PROJECT/x" dkbo-worker)"; [ "$status" -eq 0 ]
}

# ── 安裝、雜務 ───────────────────────────────────────────────────────────────
@test "install.sh：panes 照舊要 herdr、不接 agent 定義；--workers subagents 不需要 herdr" {
  t=$(mktemp -d); cp -r "$DK_ROOT" "$t/.dkbo"; rm "$t/.dkbo/settings.env"; git -C "$t" init -q; sub_path
  run "$t/.dkbo/install.sh" --target "$t"; [ "$status" -ne 0 ]
  run "$t/.dkbo/install.sh" --target "$t" --workers subagents; [ "$status" -eq 0 ] || { echo "$output"; false; }
  grep -q '^DK_WORKERS="subagents"' "$t/.dkbo/settings.env"; [ -e "$t/.claude/agents/dkbo-worker.md" ]
  run "$t/.dkbo/install.sh" --target "$t"; [ "$status" -eq 0 ]
  sed -i 's/^DK_WORKERS=.*/DK_WORKERS="panes"/' "$t/.dkbo/settings.env"
  run "$t/.dkbo/install.sh" --target "$t" --workers subagents; [ "$status" -eq 0 ]
  grep -q '^DK_WORKERS="panes"' "$t/.dkbo/settings.env"; grep -q '沒有改' <<< "$output"
  no_herdr_after=$(wc -l < "$CALLED"); [ "$no_herdr_after" = 1 ]; rm -rf "$t"
}
@test "dk-chore 不受模式影響：專案選 subagents 又不在 herdr 裡時說清楚" {
  sub_path; set_env 'DK_WORKERS="subagents"'
  run dk-chore backend "改字" ; [ "$status" -ne 0 ]; grep -q '雜務' <<< "$output"; grep -q 'herdr' <<< "$output"
}

# ── 全程 ─────────────────────────────────────────────────────────────────────
@test "全程沒有 herdr：開任務 → 計畫審查 → 關卡① → 切 worktree → 派工 → 波審查 → 結波 → 整枝評議 → 結案" {
  sub_path; set_env 'DK_WORKERS="subagents"'
  mkdir -p "$PROJECT/src/api"; echo a > "$PROJECT/src/api/a.ts"; echo '.worktrees/' > "$PROJECT/.gitignore"
  git -C "$PROJECT" add src .gitignore .dkbo; git -C "$PROJECT" commit -q -m base
  d=$(dk-task-new login "使用者登入" 2>/dev/null)
  one_wave "$d"; echo '把登入做好' > "$d/request.md"
  sed -i 's#^分支：.*#&\n級別：中#' "$d/brief.md"
  run dk-brief-review; [ "$status" -eq 0 ] || { echo "$output"; false; }
  grep -q 'subagent_type: dkbo-reviewer' <<< "$output"; grep -q 'name: login-reviewer-p1' <<< "$output"
  # 第 1 輪有必改 → 複看走 SendMessage → 第 2 輪可以開工
  w=$(who "$d" login-reviewer-p1)
  printf '## 結論\n要改 1 處\n' > "$d/state/reviewer-p1.report.md"; echo 'status: done' > "$d/state/reviewer-p1.md"
  "$w" dk-msg leader "[DONE] 要改 1 處" >/dev/null; dk-process "brief-review verdict p1: 要改 1 處"
  run dk-brief-review --recheck; [ "$status" -eq 0 ] || { echo "$output"; false; }
  grep -q 'to: login-reviewer-p1' <<< "$output"
  printf '## 結論\n可以開工\n' > "$d/state/reviewer-p1.r2.report.md"; echo 'notes: r2' >> "$d/state/reviewer-p1.md"
  dk-process "brief-review verdict p1: 可以開工"; dk-wave-close --agent login-reviewer-p1 >/dev/null
  run dk-task-new login --gate1; [ "$status" -eq 0 ] || { echo "$output"; false; }
  run dk-leader login --run; [ "$status" -eq 0 ] || { echo "$output"; false; }
  [ -d "$PROJECT/.worktrees/login" ]; [ -f "$d/.repos" ]; grep -q ' handoff run-leader ' "$d/process.md"
  run dk-leader login --run; [ "$status" -eq 0 ]; [ "$(grep -c 'materialize' "$d/process.md")" = 1 ]
  dk-wave-open 1 >/dev/null; dk-spawn backend >/dev/null; dk-spawn qa --tier S >/dev/null
  echo b >> "$PROJECT/.worktrees/login/src/api/a.ts"; finish_dev "$d" backend src/api/a.ts
  "$(who "$d" login-backend)" dk-msg leader "[DONE] ok" >/dev/null
  dk-review-pack 1 >/dev/null; dk-review 1 >/dev/null 2>&1
  for r in $(grep -oE '^login-reviewer-[a-z]' "$d/.panes"); do s=${r#login-}; echo 'status: done' > "$d/state/$s.md"; echo x > "$d/state/$s.report.md"
    "$(who "$d" "$r")" dk-msg leader "[DONE] ok" >/dev/null; v="${v:+$v / }${s#reviewer-}: ok"; done
  dk-process "review 1 verdict $v"
  finish_dev "$d" qa; "$(who "$d" login-qa)" dk-msg leader "[DONE] ok" >/dev/null
  run dk-wave-close; [ "$status" -eq 0 ] || { echo "$output"; false; }
  dk-review-pack --task >/dev/null; run dk-review --task --tier L --effort high; [ "$status" -eq 0 ] || { echo "$output"; false; }
  grep -q 'effort: high' <<< "$output"
  a=$(grep -oE '^login-reviewer-[a-z]' "$d/.panes" | head -1); dk-wave-close --agent "$a" >/dev/null
  dk-process "review task verdict ${a#login-reviewer-}: ok"
  printf '# 登入 結案\n結果：完成\n## 完成\nx\n' > "$d/report.md"
  run dk-metrics login; [ "$status" -eq 0 ]; grep -q 'backend' <<< "$output"
  run dk-task-close; [ "$status" -eq 0 ] || { echo "$output"; false; }
  grep -q '^b$' "$PROJECT/src/api/a.ts"; [ ! -d "$PROJECT/.worktrees/login" ]; [ ! -e "$d/.panes" ]
  [ ! -e "$DK_ROOT/.sessions/sid-sess-1" ]
  no_herdr
}
@test "dk-leader --run：切 worktree 失敗時還原 .repos 與 .task.env；--model 之類的旗標不接受" {
  sub_path; d=$(dk-task-new login "登入" --workers subagents 2>/dev/null)
  echo "2026-01-01T00:00 gate1 approved" >> "$d/process.md"
  run dk-leader login --run --model opus; [ "$status" -ne 0 ]
  git -C "$PROJECT" branch dk/login
  run dk-leader login --run; [ "$status" -ne 0 ]; [ ! -f "$d/.repos" ]; grep -q '^DK_WORKTREE=""' "$d/.task.env"
  git -C "$PROJECT" branch -D dk/login -q
  run dk-leader login --run; [ "$status" -eq 0 ]; no_herdr
}
@test "文件：三份 README、SUBAGENTS.md、plan 與 run 都講到怎麼選；SUBAGENTS.md 有來源與實測版本" {
  for f in "$REPO_ROOT/README.md" "$REPO_ROOT/README.en.md" "$DK_ROOT/README.md" "$DK_ROOT/SUBAGENTS.md" "$DK_ROOT/skills/plan/SKILL.md"; do
    grep -q 'subagents' "$f" || { echo "$f"; false; }; done
  for f in "$DK_ROOT/README.md" "$DK_ROOT/LEADER.md" "$DK_ROOT/skills/run/SKILL.md" "$DK_ROOT/skills/plan/SKILL.md" "$REPO_ROOT/README.md"; do grep -q 'SUBAGENTS.md' "$f" || { echo "$f"; false; }; done
  for w in 'https://code.claude.com/docs/en/sub-agents' '2.1.358' '沒驗到' 'SendMessage' '--workers'; do grep -qF -- "$w" "$DK_ROOT/SUBAGENTS.md" || { echo "$w"; false; }; done
}
@test "dk-guard-sub：shellcheck 零警告、有可執行位元" {
  [ -x "$DK_ROOT/hooks/dk-guard-sub" ]
  command -v shellcheck >/dev/null || skip "沒有 shellcheck"
  run shellcheck "$DK_ROOT/hooks/dk-guard-sub"; [ "$status" -eq 0 ] || { echo "$output"; false; }
}

# ── 審查退回後補的 ───────────────────────────────────────────────────────────
@test "重複派同一位：沒帶 --resume／--handoff 就停，派工檔、快照、名單、process 都不動" {
  d=$(sub_task); dk-spawn backend >/dev/null
  snap() { cat "$d/.panes" "$d/process.md" "$d/.blocked/login-backend.spawn" "$d/.blocked/sub/"*; }
  echo 'status: doing' > "$d/state/backend.md"; before=$(snap)
  run dk-spawn backend --tier L; [ "$status" -ne 0 ]
  for w in login-backend --resume --handoff 'dk-wave-close --agent login-backend' dk-msg; do grep -qF -- "$w" <<< "$output" || { echo "缺 $w"; false; }; done
  [ "$(snap)" = "$before" ]
  run dk-spawn backend two; [ "$status" -eq 0 ]   # 同角色不同別名不受影響
}
@test "--resume／--handoff 接手：印先 TaskStop 舊的；沒有舊的（結波後、--agent 收掉後）重派照常、不印" {
  d=$(sub_task); dk-spawn backend >/dev/null
  run dk-spawn backend --resume; [ "$status" -eq 0 ]; [ "${lines[0]}" = "login-backend sub:login-backend" ]; grep -q '先.*TaskStop' <<< "$output"
  run dk-spawn backend --handoff "修不好"; [ "$status" -eq 0 ]; grep -q '先.*TaskStop' <<< "$output"
  dk-wave-close --agent login-backend >/dev/null
  run dk-spawn backend; [ "$status" -eq 0 ]; refute grep -q TaskStop <<< "$output"
  finish_dev "$d" backend; echo "2026-01-01T00:00 review 1 skipped: x" >> "$d/process.md"
  dk-wave-close >/dev/null
  grep '^| 1 |.*backend' "$d/brief.md" | sed 's/^| 1 /| 2 /' > "$d/w2"; cat "$d/w2" >> "$d/brief.md"; rm "$d/w2"
  dk-wave-open 2 >/dev/null
  run dk-spawn backend; [ "$status" -eq 0 ]; no_herdr
}
wjson() { jq -nc --arg f "$1" --arg s "${2:-sess-1}" '{session_id:$s,agent_type:"dkbo-reviewer",tool_name:"Write",tool_input:{file_path:$f}}'; }
second_task() { # → 另一個還在跑的子代理任務，這個 session 改綁到它
  local e="$DK_ROOT/tasks/2026-01-02-other"; mkdir -p "$e/state"; : > "$e/.panes"
  printf 'DK_SHORT="other"\nDK_TASK_WORKERS="subagents"\n' > "$e/.task.env"
  echo 2026-01-02-other > "$DK_ROOT/.sessions/sid-sess-1"; echo "$e"
}
@test "dk-guard-sub：session 改綁別的任務後，前一任務的審查員仍寫得了自己的 state；guard.log 記到目標那個任務" {
  d=$(sub_task); e=$(second_task)
  run hook "$(wjson "$d/state/reviewer-a.md")"; [ "$status" -eq 0 ] || { echo "$output"; false; }
  run hook "$(wjson "$d/state/reviewer-a.md" 沒綁過)"; [ "$status" -eq 0 ]
  run hook "$(wjson "$d/brief.md")"; [ "$status" -eq 2 ]
  run hook "$(wjson "$WORKTREE_PATH/x.ts")"; [ "$status" -eq 2 ]
  [ "$(grep -c ' dkbo-reviewer 寫檔$' "$d/guard.log")" = 2 ]; [ ! -e "$e/guard.log" ]
  b() { jq -nc --arg c "$1" '{session_id:"sess-1",agent_type:"dkbo-worker",tool_name:"Bash",tool_input:{command:$c}}'; }
  run hook "$(b "cd $WORKTREE_PATH && git push origin main")"; [ "$status" -eq 2 ]
  grep -q ' dkbo-worker git push$' "$d/guard.log"; [ ! -e "$e/guard.log" ]
  run hook "$(b "git push origin main")"; [ "$status" -eq 2 ]   # 兩個都在跑又看不出是誰：照擋，不亂記
  [ "$(grep -c 'git push' "$d/guard.log")" = 1 ]; [ ! -e "$e/guard.log" ]
}
@test "dk-guard-sub：目標任務不是子代理任務、已結案、不存在，或 .task.env 看不懂 → state 也不放行" {
  d=$(sub_task)
  mv "$d/.panes" "$d/p"; run hook "$(wjson "$d/state/a.md")"; [ "$status" -eq 2 ]; mv "$d/p" "$d/.panes"
  sed -i 's/^DK_TASK_WORKERS=.*/DK_TASK_WORKERS="sub"/' "$d/.task.env"; run hook "$(wjson "$d/state/a.md")"; [ "$status" -eq 2 ]
  sed -i '/^DK_TASK_WORKERS=/d' "$d/.task.env"; run hook "$(wjson "$d/state/a.md")"; [ "$status" -eq 2 ]
  run hook "$(wjson "$DK_ROOT/tasks/2026-01-09-none/state/a.md")"; [ "$status" -eq 2 ]
}
@test "dk-guard-sub：symlink 逃逸擋下（檔、資料夾、state 本身）；經 symlink 走到同一個 state 放行" {
  d=$(sub_task); out="$PROJECT.out"; mkdir -p "$out"
  ln -s "$d/brief.md" "$d/state/l1.md"; ln -s "$WORKTREE_PATH" "$d/state/l2"; ln -s "$out" "$d/state/l3"; ln -s "$PROJECT/none" "$d/state/l4"
  for f in "$d/state/l1.md" "$d/state/l2/a.ts" "$d/state/l3/a" "$d/state/l4" "$d/state/l4/a" "$d/state/l3/../x" "/$d/state/a.md"; do
    run hook "$(wjson "$f")"; [ "$status" -eq 2 ] || { echo "沒擋 $f"; false; }; done
  ln -s "$PROJECT" "$out/proj"
  run hook "$(wjson "$out/proj/src/x")"; [ "$status" -eq 2 ]
  run hook "$(wjson "$out/proj/${d#"$PROJECT"/}/state/reviewer-a.md")"; [ "$status" -eq 0 ]
  run hook "$(wjson "$out/new/deep/x")"; [ "$status" -eq 0 ]
  mv "$d/state" "$d/state.real"; ln -s "$out" "$d/state"; run hook "$(wjson "$d/state/a.md")"; [ "$status" -eq 2 ]
  rm -rf "$out"
}
@test "多窗格：缺 settings.env 的警告只印一次；settings.env 語法壞掉照樣停" {
  herdr_env; rm "$DK_ROOT/settings.env"
  run dk-task-new login "登入"; [ "$status" -eq 0 ]; [ "$(grep -c 'missing; using defaults' <<< "$output")" = 1 ]
  echo 'DK_X="' > "$DK_ROOT/settings.env"
  run dk-task-new two "乙"; [ "$status" -ne 0 ]; grep -q 'settings.env' <<< "$output"
}
@test "子代理任務沒有 CLAUDE_CODE_SESSION_ID：不綁到 none，dk-task-new、dk-resume、dk-leader --run 都停下說明" {
  sub_path
  for v in "" "a/../b"; do
    CLAUDE_CODE_SESSION_ID="$v" run dk-task-new login "登入" --workers subagents
    [ "$status" -ne 0 ]; grep -q '在 Claude Code 裡' <<< "$output"
  done
  [ -z "$(ls -d "$DK_ROOT"/tasks/*-login 2>/dev/null)" ]
  d=$(dk-task-new login "登入" --workers subagents 2>/dev/null); echo "2026-01-01T00:00 gate1 approved" >> "$d/process.md"
  unset CLAUDE_CODE_SESSION_ID
  run dk-resume login; [ "$status" -ne 0 ]; grep -q '在 Claude Code 裡' <<< "$output"
  run dk-leader login --run; [ "$status" -ne 0 ]; [ ! -f "$d/.repos" ]
  [ ! -e "$DK_ROOT/.sessions/none" ]; no_herdr
}
@test "角色 kind 不是 claude：dk-brief-check 與 dk-spawn 給同一個走得通的改法，照做就都過" {
  d=$(sub_task); cp "$DK_ROOT/roles/backend.md" "$PROJECT/ok.md"; sed -i 's/^kind:.*/kind: codex/' "$DK_ROOT/roles/backend.md"
  fix='把 roles/backend.md 的 kind 與 tiers 改成 claude 的'
  run dk-brief-check "$d/brief.md"; grep -qF "$fix" <<< "$output"
  run dk-spawn backend; [ "$status" -ne 0 ]; grep -qF "$fix" <<< "$output"; refute grep -q -- '--kind claude' <<< "$output"
  cp "$PROJECT/ok.md" "$DK_ROOT/roles/backend.md"
  run dk-brief-check "$d/brief.md"; refute grep -q '只支援 claude' <<< "$output"
  run dk-spawn backend; [ "$status" -eq 0 ]
}
@test "agent teams 開著：警告會變成 teammate 並記 process；0 與沒設不警告" {
  d=$(sub_task)
  CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS=1 run dk-spawn backend; [ "$status" -eq 0 ]
  grep -q 'CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS' <<< "$output"; grep -q 'workers-override login-backend: CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS' "$d/process.md"
  CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS=0 run dk-spawn qa; refute grep -q AGENT_TEAMS <<< "$output"
}
@test "SUBAGENTS.md 寫明：重派先 TaskStop、.claude/agents 要自己 commit、agent teams 變數" {
  for w in '先用 TaskStop' '.claude/agents/' 'git add .claude/agents' 'dk-ws' 'CLAUDE_CODE_EXPERIMENTAL_AGENT_TEAMS' 'https://code.claude.com/docs/en/agent-teams'; do
    grep -qF -- "$w" "$DK_ROOT/SUBAGENTS.md" || { echo "$w"; false; }; done
}
@test "settings.env 有 stdout 輸出：不污染選擇，多窗格照開多窗格、子代理照開子代理" {
  herdr_env; printf 'echo hi\necho subagents\n' >> "$DK_ROOT/settings.env"
  run --separate-stderr dk-task-new login "登入"; [ "$status" -eq 0 ]
  d=$(ls -d "$DK_ROOT"/tasks/*-login); refute_grep DK_TASK_WORKERS "$d/.task.env"; refute_grep 'workers subagents' "$d/process.md"
  set_env 'DK_WORKERS="subagents"'
  run --separate-stderr dk-task-new two "乙"; [ "$status" -eq 0 ]; grep -q '^DK_TASK_WORKERS="subagents"' "$DK_ROOT"/tasks/*-two/.task.env
  set_env 'exit 0'   # 讀到一半就結束，拿不到值
  run dk-task-new three "丙"; [ "$status" -ne 0 ]; [ -n "$output" ]; [ -z "$(ls -d "$DK_ROOT"/tasks/*-three 2>/dev/null)" ]
}
@test "settings.env 執行期出錯：錯誤原樣印出一次才停；dk-chore 也不當成任一種" {
  herdr_env; set_env 'DK_TEST_CMD="$NOPE_X/run"'
  run dk-task-new login "登入"; [ "$status" -ne 0 ]; [ "$(grep -c 'NOPE_X: unbound variable' <<< "$output")" = 1 ]
  [ -z "$(ls -d "$DK_ROOT"/tasks/*-login 2>/dev/null)" ]
  unset HERDR_ENV; run dk-chore backend x; [ "$status" -ne 0 ]; grep -q NOPE_X <<< "$output"; refute grep -q 'not running inside herdr' <<< "$output"
}
@test ".task.env 的值看不懂（含空字串）：每一支判斷模式的指令都停，不落到任一邊" {
  d=$(sub_task); n=$(basename "$d")
  for v in '"sub"' '""'; do
    sed -i "s/^DK_TASK_WORKERS=.*/DK_TASK_WORKERS=$v/" "$d/.task.env"
    for c in "dk-spawn backend" "dk-resume login" "dk-brief-check $d/brief.md" "dk-whoami" "dk-pending add --task $n 選 甲 乙" "dk-watch --ensure" "dk-task-close"; do
      run $c; [ "$status" -ne 0 ] || { echo "沒停（$v）：$c"; false; }
      grep -q 'DK_TASK_WORKERS' <<< "$output" || { echo "沒說原因：$c：$output"; false; }; done
  done
  [ ! -s "$DK_ROOT/.sessions/pending.jsonl" ]; no_herdr
}
@test "dk-pending 答覆時 .task.env 看不懂：答案照記，通知記 undelivered，不送也不碰 herdr" {
  d=$(sub_task); i=$(dk-pending add --task "$(basename "$d")" "選哪個" 甲 乙)
  sed -i 's/^DK_TASK_WORKERS=.*/DK_TASK_WORKERS="sub"/' "$d/.task.env"
  run dk-pending answer "${i}a"; [ "$status" -eq 0 ]; grep -q DK_TASK_WORKERS <<< "$output"
  grep -q 'pending-answer' "$d/process.md"; grep -q 'undelivered leader-login \[DECISION\]' "$d/process.md"; no_herdr
}
@test "install.sh：既有 settings.env 的 DK_WORKERS 打錯字就停，不當成多窗格" {
  t=$(mktemp -d); cp -r "$DK_ROOT" "$t/.dkbo"; git -C "$t" init -q; echo 'DK_WORKERS="subagent"' >> "$t/.dkbo/settings.env"
  run "$t/.dkbo/install.sh" --target "$t"; rm -rf "$t"; [ "$status" -ne 0 ]; grep -q DK_WORKERS <<< "$output"
}
