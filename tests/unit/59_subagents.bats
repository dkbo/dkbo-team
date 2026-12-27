load ../helpers
# 子代理模式（DK_WORKERS／DK_TASK_WORKERS＝subagents）。夾具把所有 HERDR_* 拿掉，PATH 最前面放一支
# 「一被叫就記錄並失敗」的 herdr；teardown 驗它從沒被叫過，所以每一條都順帶驗了「不呼叫 herdr」。
setup() {
  setup_project
  TRAP_LOG="$PROJECT/.herdr-trap.log"; TRAP_BIN="$PROJECT/.trapbin"
  mkdir -p "$TRAP_BIN"
  printf '#!/bin/sh\necho "$*" >> "%s"\nexit 1\n' "$TRAP_LOG" > "$TRAP_BIN/herdr"; chmod +x "$TRAP_BIN/herdr"
  REAL_PATH="$PATH"; export PATH="$TRAP_BIN:$PATH"
  unset HERDR_ENV HERDR_PANE_ID HERDR_WORKSPACE_ID HERDR_TAB_ID DK_NO_WATCH
  export CLAUDE_CODE_SESSION_ID=sess-aaa
}
teardown() {
  local bad=""
  if [ -s "$TRAP_LOG" ]; then bad=$(cat "$TRAP_LOG"); fi
  export PATH="$REAL_PATH"; teardown_project
  [ -z "$bad" ] || { echo "herdr 被叫了：$bad"; return 1; }
}
as_panes() { # 回到有 herdr 的窗格環境（用假 herdr）
  export PATH="$REAL_PATH" HERDR_ENV=1 HERDR_PANE_ID=wB:p1 HERDR_WORKSPACE_ID=wB HERDR_TAB_ID=wB:t1 DK_NO_WATCH=1
}
set_key() { sed -i "s|^$1=\"[^\"]*\"|$1=\"$2\"|" "$DK_ROOT/settings.env"; grep -q "^$1=\"$2\"" "$DK_ROOT/settings.env"; }
sub_task() { # SHORT DISPLAY → 任務目錄；波 1 已開（DK_WAVE=1），已綁到 sess-aaa
  local d
  d=$(HERDR_PANE_ID=tmp fixture_task "$1" "$2") || return 1
  sed -i 's/^DK_TASK_WORKERS=.*/DK_TASK_WORKERS="subagents"/; s/^DK_WAVE=.*/DK_WAVE="1"/' "$d/.task.env"
  rm -f "$DK_ROOT/.sessions/tmp"; basename "$d" > "$DK_ROOT/.sessions/cc-sess-aaa"
  fixture_brief "$d"; echo "$d"
}
deliver_state() { # DIR NAME [備註] — 員工寫好 state 與 report
  printf 'status: done\nwave: 1\ntouched:\n  - src/api/a.ts\nreport: state/%s.report.md\nnotes: %s\n' "$2" "${3:-}" > "$1/state/$2.md"
  printf '# r\n## 做了什麼\nx\n## 測試\n### 紅\n    t\n    fail\n### 綠\n    t\n    ok\n' > "$1/state/$2.report.md"
}
new_sub() { dk-task-new "$1" "$2" --workers subagents 2>/dev/null; }

# ── AC1–AC3 ──────────────────────────────────────────────────────────────────
@test "AC1: 兩份設定都出貨 panes；沒有這個鍵當 panes；不合法就拒絕、列出合法值、不建資料夾" {
  grep -q '^DK_WORKERS="panes"' "$REPO_ROOT/.dkbo/settings.env"
  grep -q '^DK_WORKERS="panes"' "$REPO_ROOT/.dkbo/templates/seed/settings.seed.env"
  set_key DK_WORKERS threads
  run dk-task-new bad "壞值"; [ "$status" -ne 0 ]; [[ "$output" == *threads*panes*subagents* ]]
  run dk-task-new bad "壞值" --workers foo; [ "$status" -ne 0 ]; [[ "$output" == *foo*panes*subagents* ]]
  run dk-task-new bad "壞值" --workers; [ "$status" -ne 0 ]
  refute compgen -G "$DK_ROOT/tasks/*-bad"
  sed -i '/^DK_WORKERS=/d' "$DK_ROOT/settings.env"
  run env DK_WORKERS=subagents dk-task-new keyless "沒有鍵"; [ "$status" -ne 0 ]; [[ "$output" == *HERDR_ENV* ]]   # 環境繼承值不算
  as_panes; d=$(dk-task-new keyless "沒有鍵" 2>/dev/null); grep -q '^DK_TASK_WORKERS="panes"$' "$d/.task.env"
}
@test "AC1: 舊任務沒有 DK_TASK_WORKERS 當 panes，繼承來的環境變數也蓋不掉" {
  as_panes; d=$(fixture_task login "使用者登入"); fixture_brief "$d"; sed -i '/^DK_TASK_WORKERS=/d' "$d/.task.env"
  run env DK_TASK_WORKERS=subagents dk-spawn backend; [ "$status" -eq 0 ]
  grep -q '^agent start login-backend ' "$HERDR_STUB_LOG"; [ ! -e "$d/prompts" ]
}
@test "AC2: --workers 蓋過專案預設、凍結進 .task.env 並記 process；之後改設定不影響已開的任務" {
  d=$(new_sub pay "付款"); [ -d "$d" ]
  grep -q '^DK_TASK_WORKERS="subagents"$' "$d/.task.env"; grep -Eq '^[^ ]+ workers subagents$' "$d/process.md"
  set_key DK_WORKERS panes
  run dk-spawn reviewer p1 --isolated; [ "$status" -eq 0 ]; [[ "$output" == *subagent_type* ]]; [ -f "$d/prompts/pay-reviewer-p1.md" ]
  run dk-task-new pay --gate1 --workers panes; [ "$status" -ne 0 ]; [[ "$output" == *--gate1* ]]
  grep -q '^DK_TASK_WORKERS="subagents"$' "$d/.task.env"
}
@test "AC2: 專案預設 subagents 時 --workers panes 蓋過去；不帶旗標就用預設" {
  set_key DK_WORKERS subagents
  d=$(dk-task-new pay "付款" 2>/dev/null); grep -q '^DK_TASK_WORKERS="subagents"$' "$d/.task.env"
  run dk-task-new shop "商店" --workers panes; [ "$status" -ne 0 ]; [[ "$output" == *HERDR_ENV* ]]   # 窗格模式照舊要 herdr
  as_panes; d=$(dk-task-new shop "商店" --workers panes 2>/dev/null)
  grep -Eq '^[^ ]+ workers panes$' "$d/process.md"
  grep -q '^agent rename wB:p1 leader-shop' "$HERDR_STUB_LOG"
}
@test "AC3: 佇列任務一律 panes：預設 subagents 時說明並記 process，明寫 subagents 就拒絕" {
  as_panes; set_key DK_WORKERS subagents; mkdir -p "$DK_ROOT/.sessions/queue/pay"
  run dk-task-new pay "付款" --workers subagents; [ "$status" -ne 0 ]; [[ "$output" == *佇列* ]]
  refute compgen -G "$DK_ROOT/tasks/*-pay"
  run dk-task-new pay "付款"; [ "$status" -eq 0 ]; [[ "$output" == *佇列*窗格模式* ]]
  d=$(compgen -G "$DK_ROOT/tasks/*-pay"); grep -q '^DK_TASK_WORKERS="panes"$' "$d/.task.env"
  grep -Eq '^[^ ]+ workers panes$' "$d/process.md"; grep -q '佇列任務' "$d/process.md"
}

# ── AC4、AC5 ─────────────────────────────────────────────────────────────────
param() { sed -n "s/^  $1: //p" <<< "$output"; }
@test "AC4: 三個檔位都把 Agent 工具的參數逐欄印到 stderr，stdout 第一行以 agent 名開頭" {
  d=$(sub_task login "使用者登入")
  local t m e
  while read -r t m e; do
    : > "$d/.panes"
    out=$(dk-spawn backend --tier "$t" 2>"$BATS_TEST_TMPDIR/err"); [ "${out%% *}" = login-backend ]
    refute grep -q subagent_type <<< "$out"
    output=$(cat "$BATS_TEST_TMPDIR/err")
    [ "$(param subagent_type)" = general-purpose ]; [ "$(param description)" = login-backend ]
    [ "$(param model)" = "$m" ]; [ "$(param effort)" = "$e" ]
    [[ "$(param prompt)" == *"$d/prompts/login-backend.md"* ]]
    grep -Eq "^[^ ]+ spawn login-backend \(claude $t\)$" "$d/process.md"
    grep -Eq "^[^ ]+ model 1 login-backend dev claude $t $m/$e$" "$d/process.md"
  done <<< 'S haiku medium
M sonnet high
L opus medium'
  [ "$(awk 'END{print NF, $1, $2, $4, ($5 >= 1)}' "$d/.panes")" = "6 login-backend sub:pending dev 1" ]
  [ -f "$d/.blocked/login-backend.spawn" ]
}
@test "AC4: --model、--effort 反映在參數；pm 照樣放 tab 0；dk-metrics 讀得到席次" {
  d=$(sub_task login "使用者登入"); dk-process "wave-open 1 base abc members backend(M)" >/dev/null
  run dk-spawn backend --tier S --model opus --effort high; [ "$status" -eq 0 ]
  [ "$(param model)" = opus ]; [ "$(param effort)" = high ]
  dk-spawn pm >/dev/null 2>&1; [ "$(awk '$1=="login-pm"{print $5}' "$d/.panes")" = 0 ]
  run dk-metrics login; [ "$status" -eq 0 ]; [[ "$output" == *"| 1 | backend | claude | S | opus | high |"* ]]
}
@test "AC4: 兩個會蓋掉 model／effort 的環境變數各有警告；沒設就不印" {
  sub_task login "使用者登入" >/dev/null
  run dk-spawn backend; refute grep -q CLAUDE_CODE_ <<< "$output"
  CLAUDE_CODE_SUBAGENT_MODEL_FORCE=1 CLAUDE_CODE_SUBAGENT_MODEL=haiku run dk-spawn backend --resume
  [[ "$output" == *CLAUDE_CODE_SUBAGENT_MODEL_FORCE*haiku* ]]; refute grep -q EFFORT_LEVEL <<< "$output"
  CLAUDE_CODE_EFFORT_LEVEL=low run dk-spawn backend --resume; [[ "$output" == *CLAUDE_CODE_EFFORT_LEVEL*low* ]]
}
@test "AC4: 同一位還在 .panes 就不重複派；切片波號不對照舊擋下" {
  d=$(sub_task login "使用者登入"); dk-spawn backend >/dev/null 2>&1
  run dk-spawn backend; [ "$status" -ne 0 ]; [[ "$output" == *--resume* ]]; [ "$(grep -c '^login-backend ' "$d/.panes")" -eq 1 ]
  mkdir -p "$d/briefs"; echo '# x — 給 qa 的切片（波 3）' > "$d/briefs/qa.md"
  run dk-spawn qa; [ "$status" -ne 0 ]; [[ "$output" == *"第 3 波"* ]]; refute_grep '^login-qa ' "$d/.panes"
}
@test "AC5: 首段提示交代路徑、cd、--as、不得再開子代理、whoami、一句話回覆；沒有未展開的 \$DK_ROOT" {
  d=$(sub_task login "使用者登入"); dk-spawn backend >/dev/null 2>&1
  f="$d/prompts/login-backend.md"
  grep -qF "$WORKTREE_PATH" "$f"; grep -qF "DK_ROOT" "$f"; grep -qF "$DK_ROOT/bin/dk-msg --as login-backend" "$f"
  grep -q 'cd ' "$f"; grep -q '不得再開子代理' "$f"; grep -q 'dk-whoami' "$f"; grep -q '一句' "$f"; grep -q '不帶 `--as`' "$f"
  refute_grep -F '$DK_ROOT' "$f"; refute_grep 'pane' "$f"
  dk-spawn backend --resume >/dev/null 2>&1; grep -q '重新啟動的員工' "$f"
  dk-spawn backend --handoff "修不好" >/dev/null 2>&1; grep -q '換人原因：修不好' "$f"
  refute_grep -F '$DK_ROOT' "$f"; grep -qF "$DK_ROOT/methods/debugging.md" "$f"
  grep -q ' ruling: 換 claude/M 接手 login-backend' "$d/process.md"
}
@test "AC5: 多 repo 的提示帶 repo 名與那個 worktree，不提 pane" {
  setup_multirepo; d=$(sub_task login "使用者登入")
  sed -i 's#^| backend | src/api/\*\* | src/web/\*\* |#| backend | api:src/** | main:src/web/** |#' "$d/brief.md"
  dk-spawn backend >/dev/null 2>&1; f="$d/prompts/login-backend.md"
  grep -qF "$PROJECT/.worktrees/login/api" "$f"; grep -qF '「api」' "$f"; refute_grep 'pane' "$f"
}

# ── AC6、AC6b ────────────────────────────────────────────────────────────────
@test "AC6: --started 登記 id；領導的 dk-msg 記 log、重設指派、印 SendMessage 的 to 與 message" {
  d=$(sub_task login "使用者登入"); dk-spawn backend >/dev/null 2>&1
  run dk-msg backend "[TASK] 補測試"; [ "$status" -ne 0 ]; [[ "$output" == *"dk-spawn backend --resume"* ]]   # 沒登記
  refute_grep '補測試' "$d/messages.log"
  run dk-spawn --started login-backend agent-x1; [ "$status" -eq 0 ]; grep -q '^login-backend sub:agent-x1 ' "$d/.panes"
  deliver_state "$d" backend; sed -i 's/^\(login-backend [^ ]*\) [0-9]*/\1 100/' "$d/.panes"
  : > "$d/.blocked/wave-1.devdone"
  run dk-msg backend "[TASK] 補測試"; [ "$status" -eq 0 ]
  [ "$(param to)" = agent-x1 ]; [[ "$(param message)" == "[TASK] from leader-login: 補測試"*"[FIXED]"* ]]
  grep -q ' leader-login -> login-backend \[TASK\] 補測試$' "$d/messages.log"
  [ "$(awk '{print $3}' "$d/.panes")" -gt 100 ]; [ -f "$d/.blocked/login-backend.redispatch" ]; [ ! -e "$d/.blocked/wave-1.devdone" ]
  grep -q 'sess-aaa' -r "$DK_ROOT/.sessions/sub"; refute_grep -r 'sess-aaa' "$d"
}
@test "AC6: 別的 session 登記的 id 叫不到：非零並指路，reviewer 指路先 dk-wave-close --agent" {
  d=$(sub_task login "使用者登入"); dk-spawn backend --tier L >/dev/null 2>&1; dk-spawn reviewer a --isolated >/dev/null 2>&1
  dk-spawn --started backend id1 >/dev/null; dk-spawn --started login-reviewer-a id2 >/dev/null
  export CLAUDE_CODE_SESSION_ID=sess-bbb; dk-resume login >/dev/null
  run dk-msg login-backend "[BUG] 壞了"; [ "$status" -ne 0 ]
  [[ "$output" == *"dk-spawn backend --resume --kind claude --tier L --model opus --effort medium"* ]]
  run dk-msg reviewer-a "[TASK] 複看"; [ "$status" -ne 0 ]; [[ "$output" == *"dk-wave-close --agent login-reviewer-a"* ]]
  [ ! -s "$d/messages.log" ]
}
@test "AC6: --started 驗 agent、id 與 session；窗格模式的任務不收" {
  sub_task login "使用者登入" >/dev/null
  run dk-spawn --started login-ghost id1; [ "$status" -ne 0 ]; [[ "$output" == *login-ghost* ]]
  dk-spawn backend >/dev/null 2>&1
  run dk-spawn --started login-backend "a b"; [ "$status" -ne 0 ]
  run dk-spawn --started login-backend; [ "$status" -ne 0 ]
  as_panes; WORKTREE_PATH="$PROJECT/.worktrees/shop" fixture_task shop "商店" >/dev/null
  run dk-spawn --started shop-backend id1; [ "$status" -ne 0 ]; [[ "$output" == *子代理模式* ]]
}
@test "AC6b: 換人與收尾前提醒 TaskStop；別的 session 登記的改印停不掉；做完的不提" {
  d=$(sub_task login "使用者登入"); dk-spawn backend >/dev/null 2>&1; dk-spawn --started login-backend id1 >/dev/null
  run dk-spawn backend --resume; [ "$status" -eq 0 ]; [[ "$output" == *"先用 TaskStop 停掉 id1"* ]]
  run dk-spawn backend --resume; refute grep -q TaskStop <<< "$output"   # 新的那位還沒登記
  dk-spawn --started login-backend id2 >/dev/null
  CLAUDE_CODE_SESSION_ID=sess-bbb HERDR_PANE_ID= DK_TASK_DIR="$d" run dk-spawn backend --handoff "x"
  [[ "$output" == *"這個 session 停不掉它，先確認它已停"* ]]; refute grep -q '先用 TaskStop' <<< "$output"
  dk-spawn --started login-backend id3 >/dev/null
  run dk-wave-close --agent login-backend; [ "$status" -eq 0 ]; [[ "$output" == *"先用 TaskStop 停掉 id3"* ]]; [ ! -s "$d/.panes" ]
  dk-spawn backend >/dev/null 2>&1; dk-spawn --started login-backend id4 >/dev/null
  run dk-wave-close --force; [ "$status" -eq 0 ]; [[ "$output" == *"先用 TaskStop 停掉 id4"* ]]
  sed -i 's/^DK_WAVE=.*/DK_WAVE="1"/' "$d/.task.env"
  dk-spawn backend >/dev/null 2>&1; dk-spawn --started login-backend id5 >/dev/null; deliver_state "$d" backend
  run dk-spawn backend --resume; refute grep -q TaskStop <<< "$output"
}
old_done() { # DIR — 上一波交過（state 是 done），這一波再派、登記，還沒動筆
  deliver_state "$1" backend; dk-spawn backend >/dev/null 2>&1; dk-spawn --started login-backend "$2" >/dev/null
}
@test "AC6b: state 還是上一波的 done 時照樣提醒 TaskStop（--resume、--agent、結波、--abandon）；這一輪交了就不提" {
  d=$(sub_task login "使用者登入"); old_done "$d" id1
  run dk-spawn backend --resume; [ "$status" -eq 0 ]; [[ "$output" == *"先用 TaskStop 停掉 id1"* ]]
  dk-spawn --started login-backend id2 >/dev/null
  run dk-wave-close --agent login-backend; [ "$status" -eq 0 ]; [[ "$output" == *"先用 TaskStop 停掉 id2"* ]]
  old_done "$d" id3
  run dk-wave-close --force; [ "$status" -eq 0 ]; [[ "$output" == *"先用 TaskStop 停掉 id3"* ]]
  sed -i 's/^DK_WAVE=.*/DK_WAVE="1"/' "$d/.task.env"; old_done "$d" id4
  dk-msg --as login-backend leader "[DONE] 不用改" >/dev/null   # 內容一字不改、但說了做完：算交件
  run dk-spawn backend --resume; [ "$status" -eq 0 ]; refute grep -q TaskStop <<< "$output"
  dk-spawn --started login-backend id5 >/dev/null
  run dk-task-close --abandon "不做了"; [ "$status" -eq 0 ]; [[ "$output" == *"先用 TaskStop 停掉 id5"* ]]
}
@test "AC6b: 派了卻沒登記就換人或收掉，提醒先確認沒有還在跑的；已交件的不印" {
  d=$(sub_task login "使用者登入"); dk-spawn backend >/dev/null 2>&1
  run dk-spawn backend --resume; [ "$status" -eq 0 ]; [[ "$output" == *"沒登記 agent id，先確認沒有派出去的還在跑"* ]]
  run dk-wave-close --agent login-backend; [ "$status" -eq 0 ]; [[ "$output" == *"沒登記 agent id"* ]]
  run dk-spawn backend; [ "$status" -eq 0 ]; refute grep -q '沒登記' <<< "$output"   # 第一次派，沒有舊的
  deliver_state "$d" backend 新的
  run dk-spawn backend --resume; [ "$status" -eq 0 ]; refute grep -q '沒登記' <<< "$output"
}
@test "AC5: 專案路徑含 & 時，提示裡的路徑照原樣" {
  p="$PROJECT/a&b/.dkbo"; mkdir -p "$p"; cp -r "$DK_ROOT/." "$p/"
  out=$(DK_ROOT="$p"; . "$p/lib/common.sh"; . "$p/lib/prompt.sh"; . "$p/lib/subagent.sh"
    DK_ROOT="$p"; dk_sub_first_prompt "/w/a&b" login-backend backend "$p/tasks/t" "$p/s.md" 1 "$p/b.md" "$p/r.md" "" "壞在 \$DK_ROOT/x" dev "" "")
  grep -qF "$p/bin/dk-msg --as login-backend。" <<< "$out"; grep -qF "壞在 $p/x" <<< "$out"
  refute grep -qF '$DK_ROOT' <<< "$out"; refute grep -qF '所有訊息用 '"$p/bin/dk-msg。" <<< "$out"
}
@test "AC6b: dk-task-close --abandon 提醒之後照樣收掉（只提醒、不擋）" {
  d=$(sub_task login "使用者登入"); dk-spawn backend >/dev/null 2>&1; dk-spawn --started login-backend id1 >/dev/null
  run dk-task-close --abandon "不做了"; [ "$status" -eq 0 ]; [[ "$output" == *"先用 TaskStop 停掉 id1"* ]]
  [ ! -e "$d/.panes" ]; [ ! -e "$DK_ROOT/.sessions/cc-sess-aaa" ]; [ ! -e "$DK_ROOT/.sessions/sub/$(basename "$d")" ]
}

# ── AC7 ──────────────────────────────────────────────────────────────────────
@test "AC7: 員工用 --as 留話只記 log 並說明由領導轉達；沒帶 --as 送 leader、名字不在 .panes 都拒絕" {
  d=$(sub_task login "使用者登入"); dk-spawn backend >/dev/null 2>&1; dk-spawn qa >/dev/null 2>&1
  run dk-msg --as login-backend leader "[QUESTION] 空密碼回什麼"; [ "$status" -eq 0 ]; [[ "$output" == *領導*轉達* ]]
  grep -q ' login-backend -> leader-login \[QUESTION\] 空密碼回什麼$' "$d/messages.log"
  run dk-msg --as login-qa backend "[BUG] 空密碼回 500"; [ "$status" -eq 0 ]
  grep -q ' login-qa -> login-backend \[BUG\] ' "$d/messages.log"; grep -Eq '^[^ ]+ rework 1 backend qa$' "$d/process.md"
  run dk-msg leader "[DONE] x"; [ "$status" -ne 0 ]; [[ "$output" == *--as* ]]
  run dk-msg --as login-ghost leader "[DONE] x"; [ "$status" -ne 0 ]; [[ "$output" == *login-ghost*.panes* ]]
  run dk-msg --as login-backend ghost "[ANSWER] x"; [ "$status" -ne 0 ]
  [ "$(wc -l < "$d/messages.log")" -eq 2 ]
}
@test "AC7: dev 的 [DONE] 仍驗 state；全員交件記 dev-done，返工後再交再記一次" {
  d=$(sub_task login "使用者登入"); dk-spawn backend >/dev/null 2>&1; dk-spawn frontend cart >/dev/null 2>&1; dk-spawn qa >/dev/null 2>&1
  run dk-msg --as login-backend leader "[DONE] 好了"; [ "$status" -eq 2 ]; [[ "$output" == *"status: done"* ]]
  deliver_state "$d" backend; dk-msg --as login-backend leader "[DONE] 好了" >/dev/null
  refute_grep ' dev-done ' "$d/process.md"
  deliver_state "$d" frontend-cart; dk-msg --as login-frontend-cart leader "[DONE] 好了" >/dev/null
  [ "$(grep -Ec '^[^ ]+ dev-done wave 1 \(2: backend, frontend-cart\)$' "$d/process.md")" -eq 1 ]
  dk-msg --as login-backend leader "[DONE] 再說一次" >/dev/null   # 內容沒變：不重記
  [ "$(grep -c ' dev-done ' "$d/process.md")" -eq 1 ]
  dk-spawn --started login-backend id1 >/dev/null; dk-msg backend "[BUG] 壞了" 2>/dev/null   # 領導退回
  dk-msg --as login-frontend-cart leader "[ANSWER] x" >/dev/null; [ "$(grep -c ' dev-done ' "$d/process.md")" -eq 1 ]
  deliver_state "$d" backend "修好"; dk-msg --as login-backend leader "[FIXED] 根因是空值" >/dev/null
  [ "$(grep -c ' dev-done ' "$d/process.md")" -eq 2 ]
  deliver_state "$d" frontend-cart "自己又改"; dk-msg --as login-frontend-cart leader "[DONE] 自己返工" >/dev/null
  [ "$(grep -c ' dev-done ' "$d/process.md")" -eq 3 ]
}
@test "AC7: 待命的 dev 不等，記在行尾；上一波留下的 done 不算交件" {
  d=$(sub_task login "使用者登入"); sed -i 's/^| 1 | 實作 | qa .*/| 1 | 待命 | frontend-cart | 等 | S | 可用 | |/' "$d/brief.md"
  deliver_state "$d" backend; dk-spawn backend >/dev/null 2>&1; dk-spawn it >/dev/null 2>&1; dk-spawn frontend cart >/dev/null 2>&1
  deliver_state "$d" it; dk-msg --as login-it leader "[DONE] 好了" >/dev/null; refute_grep ' dev-done ' "$d/process.md"
  dk-msg --as login-backend leader "[DONE] 不用改" >/dev/null
  grep -Eq '^[^ ]+ dev-done wave 1 \(2: backend, it\) standby: frontend-cart$' "$d/process.md"
}
@test "AC7: reviewer 只能對 leader 說；窗格模式帶 --as 被拒" {
  d=$(sub_task login "使用者登入"); dk-spawn backend >/dev/null 2>&1; dk-spawn reviewer a --isolated >/dev/null 2>&1
  run dk-msg --as login-reviewer-a backend "[BUG] x"; [ "$status" -ne 0 ]; [[ "$output" == *leader* ]]
  run dk-msg --as login-reviewer-a leader "[DONE] review 波 1: Important 0 條"; [ "$status" -eq 0 ]
  as_panes; WORKTREE_PATH="$PROJECT/.worktrees/shop" fixture_task shop "商店" >/dev/null
  run dk-msg --as shop-backend leader "[ANSWER] x"; [ "$status" -ne 0 ]; [[ "$output" == *窗格模式* ]]
}
@test "AC7: 領導的 session 之後綁到別的任務，員工的 --as 仍記進自己那個任務" {
  a=$(sub_task login "使用者登入"); dk-spawn backend >/dev/null 2>&1; b=$(new_sub pay "付款")
  dk-msg --as login-backend leader "[ANSWER] 還在做" >/dev/null
  grep -q '還在做' "$a/messages.log"; refute_grep '還在做' "$b/messages.log"
}

@test "AC7: --as 帶短名：只有一個任務有這個人就認得，好幾個任務都有就要求全名、什麼都不記" {
  a=$(sub_task login "使用者登入"); dk-spawn backend >/dev/null 2>&1
  b=$(WORKTREE_PATH="$PROJECT/.worktrees/pay" sub_task pay "付款"); dk-spawn qa >/dev/null 2>&1
  run dk-msg --as backend leader "[ANSWER] 甲"; [ "$status" -eq 0 ]; grep -q 'login-backend -> leader-login \[ANSWER\] 甲' "$a/messages.log"
  dk-spawn backend >/dev/null 2>&1
  run dk-msg --as backend leader "[ANSWER] 乙"; [ "$status" -ne 0 ]
  [[ "$output" == *全名* ]]; [[ "$output" == *login-backend* ]]; [[ "$output" == *pay-backend* ]]
  refute grep -q 乙 "$a/messages.log" "$b/messages.log"
  run dk-msg --as login-backend leader "[ANSWER] 丙"; [ "$status" -eq 0 ]; grep -q 丙 "$a/messages.log"
}
@test "AC7: 腳本在背景送領導的 [DECISION] 先記 log 再拒絕，dk-resume 的未讀看得到；其他類型不記" {
  d=$(sub_task login "使用者登入"); as_panes; export DK_TASK_DIR="$d"
  dk-pending add "用哪一種" "甲" "乙" >/dev/null; dk-pending answer 1A >/dev/null
  for _ in $(seq 50); do if grep -q DECISION "$d/messages.log"; then break; fi; sleep 0.1; done
  grep -Eq '^[^ ]+ leader-login -> leader-login \[DECISION\] 待決 1A 已回答，見 process.md$' "$d/messages.log"
  run dk-resume; [ "$status" -eq 0 ]; [[ "$output" == *"[DECISION] 待決 1A 已回答"* ]]
  run dk-msg leader "[DECISION] PR #7 的 CI 紅了"; [ "$status" -ne 0 ]; [[ "$output" == *--as* ]]; [ "$(grep -c DECISION "$d/messages.log")" -eq 2 ]
  run dk-msg leader "[QUESTION] x"; [ "$status" -ne 0 ]; refute_grep QUESTION "$d/messages.log"
}

# ── AC8 ──────────────────────────────────────────────────────────────────────
blocked() { # 上一個 run 被擋：非零、指名來源、兩條出路、什麼都沒寫
  [ "$status" -ne 0 ]; [[ "$output" == *"$1"* ]]; [[ "$output" == *"claude"* ]]; [[ "$output" == *"--workers panes"* ]]
  [ ! -s "$d/.panes" ]; refute_grep -E ' (spawn|model) | spawned ' "$d/process.md"
}
@test "AC8: dk-spawn 的角色檔 kind 與 --kind 是 codex／agy 就擋" {
  d=$(sub_task login "使用者登入"); sed -i 's/^kind: .*/kind: codex/' "$DK_ROOT/roles/backend.md"
  run dk-spawn backend; blocked roles/backend.md; [[ "$output" == *"--kind claude"* ]]
  run dk-spawn qa --kind agy; blocked "--kind"
  run dk-spawn backend --kind claude; [ "$status" -eq 0 ]
}
@test "AC8: dk-review 的 DK_REVIEW_KINDS、審查欄、--kinds 混到就整個擋下" {
  d=$(sub_task login "使用者登入"); mkdir -p "$d/waves"; echo x > "$d/waves/1.diff"; echo x > "$d/waves/2.diff"
  set_key DK_REVIEW_KINDS "claude codex"; run dk-review 1; blocked DK_REVIEW_KINDS; [[ "$output" == *"--kinds claude"* ]]
  set_key DK_REVIEW_KINDS claude; run dk-review 2; blocked "審查欄"
  run dk-review --kinds "claude agy" 1; blocked "--kinds"
  refute grep -q 'all kinds down' <<< "$output"
  run dk-review 1; [ "$status" -eq 0 ]; [[ "$output" == *subagent_type* ]]
}
@test "AC8: dk-brief-review 的 DK_REVIEW_KINDS 與 --kinds 同樣擋" {
  d=$(sub_task login "使用者登入"); echo 人的原話 > "$d/request.md"
  set_key DK_REVIEW_KINDS "claude codex"; run dk-brief-review; blocked DK_REVIEW_KINDS
  run dk-brief-review --kinds "codex"; blocked "--kinds"
}
@test "AC8: dk-task-new 開子代理任務時列出非 claude 的角色與 DK_REVIEW_KINDS，只提醒" {
  sed -i 's/^kind: .*/kind: agy/' "$DK_ROOT/roles/qa.md"; set_key DK_REVIEW_KINDS "claude codex"
  run dk-task-new pay "付款" --workers subagents; [ "$status" -eq 0 ]
  [[ "$output" == *"qa（agy）"* ]]; [[ "$output" == *"DK_REVIEW_KINDS"*"claude codex"* ]]
}

# ── AC10–AC12 ────────────────────────────────────────────────────────────────
@test "AC10: 綁定用 session id；換 session 後 dk-resume 綁得回來；兩個鍵都沒有就拒絕" {
  d=$(new_sub pay "付款"); [ "$(cat "$DK_ROOT/.sessions/cc-sess-aaa")" = "$(basename "$d")" ]
  export CLAUDE_CODE_SESSION_ID=sess-bbb
  run dk-process "x"; [ "$status" -ne 0 ]
  run dk-spawn reviewer p1 --isolated; [ "$status" -ne 0 ]; [[ "$output" == *dk-resume* ]]
  run dk-resume pay; [ "$status" -eq 0 ]; run dk-process "綁回來了"; [ "$status" -eq 0 ]
  unset CLAUDE_CODE_SESSION_ID
  run dk-resume pay; [ "$status" -ne 0 ]; [[ "$output" == *"Claude Code"* ]]
  run dk-task-new shop "商店" --workers subagents; [ "$status" -ne 0 ]; [[ "$output" == *"Claude Code"* ]]; refute compgen -G "$DK_ROOT/tasks/*-shop"
}
@test "AC10: 有 HERDR_PANE_ID 時照舊用它綁" {
  d=$(HERDR_PANE_ID=wB:p7 dk-task-new pay "付款" --workers subagents 2>/dev/null)
  [ -f "$DK_ROOT/.sessions/wB:p7" ]; [ ! -e "$DK_ROOT/.sessions/cc-sess-aaa" ]
}
gate_ok() { printf '2026-01-01T00:00 gate1 approved\n' >> "$1/process.md"; }
@test "AC11: --run 只切 worktree、寫 .repos 與 handoff 行、說你就是執行領導；重跑冪等" {
  d=$(new_sub pay "付款"); gate_ok "$d"
  run dk-leader pay --run --model opus; [ "$status" -ne 0 ]; [[ "$output" == *子代理模式* ]]; [ ! -e "$d/.repos" ]
  run dk-leader pay --run; [ "$status" -eq 0 ]; [[ "$output" == *"你就是執行領導，照 run 篇往下"* ]]
  [ -d "$PROJECT/.worktrees/pay" ]; [ -f "$d/.repos" ]; grep -Eq '^[^ ]+ handoff run-leader ' "$d/process.md"
  grep -q "^DK_WORKTREE=\"$PROJECT/.worktrees/pay\"$" "$d/.task.env"; grep -q '^DK_TASK_TAB=""$' "$d/.task.env"
  grep -Eq '^DK_BASE="[0-9a-f]{40}"$' "$d/.task.env"
  run dk-leader pay --run; [ "$status" -eq 0 ]; [[ "$output" == *你就是執行領導* ]]
  [ "$(grep -c ' handoff run-leader' "$d/process.md")" -eq 1 ]; [ "$(git worktree list | wc -l)" -eq 2 ]
  refute_grep 'sess-aaa' "$d/process.md"
}
@test "AC11: 依賴鉤子照跑；切 worktree 失敗就 rollback" {
  d=$(new_sub pay "付款"); gate_ok "$d"; git branch dk/pay
  run dk-leader pay --run; [ "$status" -ne 0 ]; [ ! -e "$d/.repos" ]; grep -q '^DK_WORKTREE=""$' "$d/.task.env"
  refute_grep 'handoff run-leader' "$d/process.md"
  git branch -D dk/pay >/dev/null; echo 'DK_SETUP_CMD="touch setup-ran"' >> "$DK_ROOT/settings.env"
  run dk-leader pay --run; [ "$status" -eq 0 ]; [ -f "$PROJECT/.worktrees/pay/setup-ran" ]
}
@test "AC11: 已結案的任務不能再 --run；還沒切 worktree 時 dk-wave-open 的指路不提 tab" {
  d=$(new_sub pay "付款"); gate_ok "$d"
  run dk-wave-open 1; [ "$status" -ne 0 ]; [[ "$output" == *"dk-leader pay --run"* ]]; refute grep -q tab <<< "$output"
  dk-task-close --abandon "不做了" >/dev/null 2>&1
  run dk-leader pay --run; [ "$status" -ne 0 ]; [[ "$output" == *已結案* ]]; [ ! -e "$DK_ROOT/.sessions/cc-sess-aaa" ]
}
@test "AC12: dk-resume 印員工模式、每位的 id 與能不能續傳訊；沒有守望的假警報" {
  d=$(sub_task login "使用者登入"); dk-spawn backend >/dev/null 2>&1; dk-spawn qa >/dev/null 2>&1; dk-spawn --started login-backend id1 >/dev/null
  run dk-resume; [ "$status" -eq 0 ]; [[ "$output" == *員工模式*子代理模式* ]]
  grep -Eq '^login-backend .*id1.*可續傳訊' <<< "$output"; grep -Eq '^login-qa .*沒有登記' <<< "$output"
  [[ "$output" == *子代理模式不需要守望* ]]; refute grep -Eq 'watch died|DK_AGENT|watch: unknown' <<< "$output"
  export CLAUDE_CODE_SESSION_ID=sess-bbb
  run dk-resume login; grep -Eq '^login-backend .*id1.*要重派.*dk-spawn backend --resume' <<< "$output"
  refute_grep 'watch died' "$d/process.md"
}
@test "AC12: dk-watch 在子代理模式只說不需要守望，不起行程" {
  d=$(sub_task login "使用者登入")
  for a in --ensure "--events --ensure" --once; do run dk-watch $a; [ "$status" -eq 0 ]; [[ "$output" == *子代理模式不需要守望* ]]; done
  grep -q '^DK_WATCH_PID=""$' "$d/.task.env"
}

# ── AC13 ─────────────────────────────────────────────────────────────────────
no_herdr_path() { # 只有必要工具、沒有 herdr 的 PATH
  local b="$PROJECT/.nobin" f; mkdir -p "$b"
  for f in /usr/bin/* /bin/*; do case "${f##*/}" in herdr|claude|codex|agy) ;; *) [ -e "$b/${f##*/}" ] || ln -s "$f" "$b/${f##*/}";; esac; done
  export PATH="$DK_ROOT/bin:$b"
  refute command -v herdr
}
@test "AC13: install.sh --workers subagents 不需要 herdr；新 seed 設成 subagents，已有的不改" {
  no_herdr_path
  run bash .dkbo/install.sh; [ "$status" -ne 0 ]; [[ "$output" == *"herdr --version"* ]]; [[ "$output" == *"--workers subagents"* ]]
  [ ! -e .claude/skills/dkbo-init ]
  run bash .dkbo/install.sh --workers foo; [ "$status" -ne 0 ]; [[ "$output" == *panes*subagents* ]]
  run bash .dkbo/install.sh --workers subagents; [ "$status" -eq 0 ]; [ -L .claude/skills/dkbo-init ]
  grep -q '^DK_WORKERS="panes"' .dkbo/settings.env   # 已有的不改
  rm .dkbo/settings.env
  run bash .dkbo/install.sh --workers subagents; [ "$status" -eq 0 ]; grep -q '^DK_WORKERS="subagents" ' .dkbo/settings.env
  diff <(sed 's/^DK_WORKERS="[a-z]*"//' .dkbo/settings.env) <(sed 's/^DK_WORKERS="[a-z]*"//' .dkbo/templates/seed/settings.seed.env)
  run bash .dkbo/install.sh; [ "$status" -eq 0 ]   # 值已是 subagents：不帶旗標也不檢查
}
@test "AC13: install.sh --target 與 --workers 可以一起用，看的是目標的設定" {
  no_herdr_path; t=$(mktemp -d); mkdir "$t/.dkbo"; cp -r .dkbo/. "$t/.dkbo/"; rm "$t/.dkbo/settings.env"
  run bash .dkbo/install.sh --workers subagents --target "$t"; [ "$status" -eq 0 ]
  grep -q '^DK_WORKERS="subagents"' "$t/.dkbo/settings.env"; run bash .dkbo/install.sh --target "$t"; [ "$status" -eq 0 ]
  rm -rf "$t"
}
@test "AC13: dk_kinds_available 沒有 herdr 時列 PATH 找得到的 CLI" {
  no_herdr_path; mkdir .cli; printf '#!/bin/sh\n' > .cli/claude; cp .cli/claude .cli/agy; chmod +x .cli/*
  export PATH="$PROJECT/.cli:$PATH"
  [ "$(. "$DK_ROOT/lib/common.sh"; . "$DK_ROOT/lib/kinds.sh"; dk_kinds_available | sort | tr '\n' ' ')" = "agy claude " ]
}

# ── AC9 端到端 ───────────────────────────────────────────────────────────────
e2e_brief() { # DIR
  sed -i '/^| frontend-cart /d; /^| 1 | 實作 | qa /d; /^| 2 | /d; /^| qa /d; s/frontend-cart, qa/backend/' "$1/brief.md"
}
review_report() { # DIR NAME 結論
  printf 'status: done\nwave: 1\ntouched: []\nreport: state/%s.report.md\n' "$2" > "$1/state/$2.md"
  printf '## 規格合規\nok\n## 結論\n%s\n' "$3" > "$1/state/$2${4:-}.report.md"
}
run_wave() { # DIR SHORT — 從 dk-leader --run 走到波 1 結束
  local d="$1" s="$2"
  dk-leader "$s" --run; dk-wave-open 1
  dk-spawn backend 2>/dev/null; dk-spawn --started "$s-backend" "id-$s-1"
  mkdir -p "$PROJECT/.worktrees/$s/src/api"; echo "$s" > "$PROJECT/.worktrees/$s/src/api/a.ts"
  deliver_state "$d" backend; dk-msg --as "$s-backend" leader "[DONE] 好了"
  grep -q ' dev-done wave 1 (1: backend)' "$d/process.md"
  dk-review-pack 1; dk-review 1 2>/dev/null
  dk-spawn --started "$s-reviewer-a" "id-$s-2"
  dk-msg backend "[BUG] 補空值" 2>/dev/null; deliver_state "$d" backend "補了"; dk-msg --as "$s-backend" leader "[FIXED] 根因是空值"
  dk-wave-close --agent "$s-reviewer-a"; dk-review-pack 1; dk-review --kinds claude 1 2>/dev/null
  review_report "$d" reviewer-b 'x'; dk-msg --as "$s-reviewer-b" leader "[DONE] review 波 1: Important 0 條"
  dk-process "review 1 verdict a: ok / b: ok"; dk-resume "$s" >/dev/null
  dk-wave-close
}
@test "AC9: PATH 裡沒有 herdr、沒有任何 HERDR_*，整個流程從開任務走到結案" {
  no_herdr_path; set -e
  printf 'DK_TEST_CMD="true"\n' >> "$DK_ROOT/settings.env"; git add -A .dkbo; git commit -qm dkbo
  for s in pay shop; do
    echo "人的原話 $s" > "$BATS_TEST_TMPDIR/req"
    d=$(dk-task-new "$s" "任務 $s" --from "$BATS_TEST_TMPDIR/req" --workers subagents 2>/dev/null)
    fixture_brief "$d"; e2e_brief "$d"
    [ "$s" = pay ] || sed -i 's/^分支：.*/&\n結案方式：自動合併/' "$d/brief.md"
    dk-brief-check
    dk-brief-review 2>/dev/null; dk-spawn --started "$s-reviewer-p1" "id-$s-p1"
    review_report "$d" reviewer-p1 '要改 1 處'; dk-msg --as "$s-reviewer-p1" leader "[DONE] brief-review: 要改 1 處，見 report"
    dk-process "brief-review verdict p1: 要改 1 處"
    run dk-brief-review --recheck; [ "$status" -eq 0 ]; [[ "$output" == *"to: id-$s-p1"* ]]
    review_report "$d" reviewer-p1 '可以開工' .r2; dk-process "brief-review verdict p1: 可以開工"
    dk-wave-close --agent "$s-reviewer-p1"
    dk-task-new "$s" --gate1
    run_wave "$d" "$s"
    dk-review-pack --task; dk-review --task 2>/dev/null; dk-spawn --started "$s-reviewer-a" "id-$s-3"
    dk-process "review task verdict a: ok"; dk-wave-close --agent "$s-reviewer-a"
    printf '# r\n結果：待定\n## 時間\n## 未完成 / 遺留\n' > "$d/report.md"
    if [ "$s" = pay ]; then dk-task-close; else dk-task-close --auto; fi
    [ -f "$PROJECT/src/api/a.ts" ]; [ ! -e "$PROJECT/.worktrees/$s" ]; grep -q ' task-close merged ' "$d/process.md"
  done
  d=$(dk-task-new drop "放掉" --workers subagents 2>/dev/null); dk-task-close --abandon "不做了"
  grep -q ' task-close abandoned' "$d/process.md"
  [ -z "$(git status --porcelain -- .dkbo/tasks)" ]
  refute git grep -q 'sess-aaa' $(git rev-list --all)      # session id 沒有進任何一個 commit
  refute compgen -G "$DK_ROOT/.sessions/cc-*"
}
