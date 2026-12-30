load ../helpers
setup() { setup_project; d=$(fixture_task login 使用者登入); }
teardown() { teardown_project; }

@test "spawn splits with env, starts agent with tier flags, sends first prompt" {
  run dk-spawn frontend cart --tier L
  [ "$status" -eq 0 ]
  split=$(grep '^pane split' "$HERDR_STUB_LOG")
  [[ "$split" == *"--pane wB:p1 --direction right --ratio 0.500 --cwd $WORKTREE_PATH --no-focus"* ]]
  [[ "$split" == *"--env DK_TASK_DIR=$d"* ]]; [[ "$split" == *"--env DK_ROLE=frontend"* ]]
  [[ "$split" == *"--env DK_AGENT=login-frontend-cart"* ]]; [[ "$split" == *"--env DK_LEADER=leader-login"* ]]
  [[ "$split" == *"--env DK_ISOLATED=0"* ]]
  grep -q '^agent start login-frontend-cart --kind claude --pane wC:p2 -- --model sonnet --effort medium --permission-mode auto --add-dir '"$PROJECT"' --name login-frontend-cart --settings '"$DK_ROOT"'/hooks/claude-employee.settings.json$' "$HERDR_STUB_LOG"
  p=$(grep '^agent prompt login-frontend-cart' "$HERDR_STUB_LOG")
  [[ "$p" == *"$DK_ROOT/roles/frontend.md"* ]]; [[ "$p" == *"$d/brief.md"* ]]; [[ "$p" == *"$d/state/frontend-cart.report.md"* ]]
  [[ "$p" == *"$d/state/frontend-cart.md"* ]]; [[ "$p" == *"禁止使用 subagent"* ]]; [[ "$p" == *"--wait --until working --timeout 15000" ]]
  grep -Eq '^login-frontend-cart wC:p2 [0-9]{10} dev 1 1$' "$d/.panes"
  grep -q 'spawn login-frontend-cart (claude L)' "$d/process.md"
}
@test "spawn defaults tier M, honours --kind and --isolated and --resume" {
  run dk-spawn qa --kind codex --isolated --resume
  [ "$status" -eq 0 ]
  grep -q -- '--kind codex --pane wC:p2 -- -m gpt-5.5 -c model_reasoning_effort=medium' "$HERDR_STUB_LOG"
  grep -q -- '--env DK_ISOLATED=1' "$HERDR_STUB_LOG"
  grep -q '從 state 檔續作' "$HERDR_STUB_LOG"
  grep -q 'spawn login-qa (codex M) override-kind isolated resume' "$d/process.md"
}
@test "spawn warns on missing mcp but continues" {
  sed -i 's/^mcp: \[\]/mcp: [playwright]/' "$DK_ROOT/roles/qa.md"
  run dk-spawn qa
  [ "$status" -eq 0 ]; [[ "$output" == *"mcp missing"* ]]; grep -q 'mcp-missing login-qa: playwright' "$d/process.md"
}
@test "spawn fails on unknown role or tier without S" {
  run dk-spawn designer; [ "$status" -eq 1 ]
  run dk-spawn backend --tier X; [ "$status" -eq 1 ]
  sed -i 's/^kind: claude/&\ntiers:\n  M: sonnet\/low\n  L: opus\/high/' "$DK_ROOT/roles/reviewer.md"   # 角色檔自己寫了 tiers: 就照它
  run dk-spawn reviewer --tier S; [ "$status" -eq 1 ]; [[ "$output" == *"no tier S"* ]]
}
@test "worktree:false role splits beside the leader in the main tree" {
  run dk-spawn pm; [ "$status" -eq 0 ]
  grep -q -- "^pane split --pane wB:p1 --direction right --cwd $PROJECT --no-focus" "$HERDR_STUB_LOG"
  grep -Eq '^login-pm wC:p2 [0-9]+ dev 0 0$' "$d/.panes"
}
@test "spawn records prompt failure but keeps the pane entry" {
  HERDR_STUB_FAIL="agent prompt" run dk-spawn qa
  [ "$status" -eq 1 ]; [[ "$output" == *"first prompt"* ]]
  grep -q '^login-qa wC:p2 ' "$d/.panes"; grep -q 'spawn login-qa (claude M) prompt-failed' "$d/process.md"
}
@test "首段提示沒被確認而員工閒著 → 自動補送一次同一段，照正常派工記" {
  HERDR_STUB_FAIL_FIRST="agent prompt" run dk-spawn qa; [ "$status" -eq 0 ]
  [ "$(grep -c '^agent prompt login-qa ' "$HERDR_STUB_LOG")" = 2 ]
  [ "$(grep '^agent prompt login-qa ' "$HERDR_STUB_LOG" | sort -u | wc -l)" -eq 1 ]
  grep -q ' spawn login-qa (claude M)$' "$d/process.md"; refute_grep 'prompt-failed' "$d/process.md"
}
@test "首段提示逾時但員工其實已在工作 → 不重送，算派出" {
  printf '{"result":{"agent":{"name":"login-qa","agent_status":"working"}}}\n' > "$HERDR_STUB_RESPONSES/agent_get.login-qa.json"
  HERDR_STUB_FAIL_FIRST="agent prompt" run dk-spawn qa; [ "$status" -eq 0 ]
  [ "$(grep -c '^agent prompt login-qa ' "$HERDR_STUB_LOG")" = 1 ]
  refute_grep 'prompt-failed' "$d/process.md"
}
@test "首段提示失敗而畫面卡在確認、或狀態不明 → 不重送，照舊 prompt-failed" {
  for st in blocked unknown done; do
    rm -f "$HERDR_STUB_RESPONSES/.failed_first"; : > "$HERDR_STUB_LOG"
    printf '{"result":{"agent":{"name":"login-qa","agent_status":"%s"}}}\n' "$st" > "$HERDR_STUB_RESPONSES/agent_get.login-qa.json"
    HERDR_STUB_FAIL_FIRST="agent prompt" run dk-spawn qa; [ "$status" -eq 1 ]
    [ "$(grep -c '^agent prompt login-qa ' "$HERDR_STUB_LOG")" = 1 ]
    grep -q ' spawn login-qa (claude M) prompt-failed$' "$d/process.md"
    sed -i '/^login-qa /d' "$d/.panes"
  done
}
@test "spawn validates agent name before touching herdr" {
  run dk-spawn frontend 'Big Cart!'
  [ "$status" -eq 1 ]
  refute_grep -q '^pane split' "$HERDR_STUB_LOG"
}
@test "spawn keeps the pane when agent start fails, so the startup prompt survives" {
  # e2e 實測：codex 卡在「Update available!」升級提示而 agent start 失敗，
  # 舊行為把 pane 關掉連證據一起銷毀，現場查不出原因（RESULTS-2026-09-11 ⑧）
  HERDR_STUB_FAIL="agent start" run dk-spawn qa
  [ "$status" -eq 1 ]
  refute_grep -q '^pane close wC:p2$' "$HERDR_STUB_LOG"
  [[ "$output" == *"wC:p2"* ]] && [[ "$output" == *"pane read"* ]]
  grep -q 'spawn login-qa failed: pane wC:p2 kept' "$d/process.md"
  refute_grep -q '^login-qa ' "$d/.panes"
}
@test "spawn --resume closes and dedupes the old pane entry" {
  echo "login-qa wC:p9" >> "$d/.panes"
  run dk-spawn qa --resume
  [ "$status" -eq 0 ]
  grep -q '^pane close wC:p9$' "$HERDR_STUB_LOG"
  [ "$(grep -c '^login-qa ' "$d/.panes")" -eq 1 ]
  grep -q '^login-qa wC:p2 ' "$d/.panes"
}
@test "first prompt points at the member slice when it exists" {
  mkdir -p "$d/briefs"; echo '# slice' > "$d/briefs/qa.md"
  dk-spawn qa >/dev/null
  p=$(grep '^agent prompt login-qa' "$HERDR_STUB_LOG"); [[ "$p" == *"$d/briefs/qa.md"* ]]; [[ "$p" != *"$d/brief.md"* ]]; [[ "$p" == *"report-employee.md"* ]]
}
@test "second employee hangs below the first; review group recorded" {
  echo "login-backend wC:p2 0 dev 1 1" > "$d/.panes"
  echo '{"result":{"pane":{"pane_id":"wC:p3"}}}' > "$HERDR_STUB_RESPONSES/pane_split.json"
  dk-spawn qa >/dev/null
  grep -q -- '--pane wC:p2 --direction down --ratio 0.500' "$HERDR_STUB_LOG"
  grep -Eq '^login-qa wC:p3 [0-9]+ review 1 2$' "$d/.panes"
}
@test "--split overrides only the direction" {
  echo "login-backend wC:p2 0 dev 1 1" > "$d/.panes"
  dk-spawn qa --split right >/dev/null
  grep -q -- '--pane wC:p2 --direction right --ratio 0.500' "$HERDR_STUB_LOG"; grep -Eq '^login-qa wC:p2 [0-9]+ review 1 2$' "$d/.panes"
}
@test "fifth employee opens tab 2 as its root pane and records DK_TABS" {
  printf 'a wC:p2 0 dev 1 1\nb wC:p3 0 dev 1 2\nc wC:p4 0 dev 1 3\nd wC:p5 0 dev 1 4\n' > "$d/.panes"
  run dk-spawn qa; [ "$status" -eq 0 ]; [ "$output" = "login-qa wB:p10" ]
  tc=$(grep '^tab create' "$HERDR_STUB_LOG")
  [[ "$tc" == "tab create --workspace wB --cwd $WORKTREE_PATH --label login-2 --no-focus --env DK_ROOT=$DK_ROOT --env DK_TASK_DIR=$d --env DK_ROLE=qa --env DK_AGENT=login-qa"* ]]
  refute_grep -q '^pane split' "$HERDR_STUB_LOG"
  grep -q '^agent start login-qa --kind claude --pane wB:p10 ' "$HERDR_STUB_LOG"
  grep -Eq '^login-qa wB:p10 [0-9]+ review 2 1$' "$d/.panes"
  grep -q '^DK_TABS="2=wB:t2"$' "$d/.task.env"; grep -q 'tab 2 wB:t2 opened' "$d/process.md"
}
@test "tab create failure dies before starting an agent" {
  printf 'a wC:p2 0 dev 1 1\nb wC:p3 0 dev 1 2\nc wC:p4 0 dev 1 3\nd wC:p5 0 dev 1 4\n' > "$d/.panes"
  HERDR_STUB_FAIL="tab create" run dk-spawn qa; [ "$status" -eq 1 ]; refute_grep -q '^agent start' "$HERDR_STUB_LOG"; [ "$(wc -l < "$d/.panes")" -eq 4 ]
}
@test "agent start failure on a new tab keeps the tab so the startup prompt survives" {
  printf 'a wC:p2 0 dev 1 1\nb wC:p3 0 dev 1 2\nc wC:p4 0 dev 1 3\nd wC:p5 0 dev 1 4\n' > "$d/.panes"
  HERDR_STUB_FAIL="agent start" run dk-spawn qa; [ "$status" -eq 1 ]
  refute_grep -q '^tab close wB:t2$' "$HERDR_STUB_LOG"; refute_grep -q '^pane close' "$HERDR_STUB_LOG"
  grep -q '^DK_TABS="2=wB:t2"$' "$d/.task.env"; [ "$(wc -l < "$d/.panes")" -eq 4 ]
  grep -q 'spawn login-qa failed: pane .* kept for diagnosis' "$d/process.md"
}
@test "--resume of an overflow tab's only occupant closes the stale tab and keeps one DK_TABS entry" {
  printf 'a wC:p2 0 dev 1 1\nb wC:p3 0 dev 1 2\nc wC:p4 0 dev 1 3\nd wC:p5 0 dev 1 4\nlogin-qa wB:p10 0 review 2 1\n' > "$d/.panes"
  sed -i 's/^DK_TABS=.*/DK_TABS="2=wB:t9"/' "$d/.task.env"
  run dk-spawn qa --resume; [ "$status" -eq 0 ]
  grep -q '^pane close wB:p10$' "$HERDR_STUB_LOG"; grep -q '^tab close wB:t9$' "$HERDR_STUB_LOG"; grep -q '^tab create ' "$HERDR_STUB_LOG"
  grep -q '^DK_TABS="2=wB:t2"$' "$d/.task.env"; [ "$(grep -c '^2=' <<< "$(sed -n 's/^DK_TABS="\(.*\)"$/\1/p' "$d/.task.env" | tr ' ' '\n')")" -eq 1 ]
  grep -q 'tab 2 wB:t9 closed (recreated)' "$d/process.md"; grep -Eq '^login-qa wB:p10 [0-9]+ review 2 1$' "$d/.panes"
}
@test "首輪提示帶 TDD 順序與除錯方法檔" {
  fixture_brief "$d"; dk-wave-open 1 >/dev/null
  run dk-spawn backend; [ "$status" -eq 0 ]
  grep -q '先寫一條會失敗的測試' "$HERDR_STUB_LOG"
  grep -q 'methods/debugging.md' "$HERDR_STUB_LOG"
}
@test "--handoff 落 ruling、隱含 resume、用接手版提示" {
  fixture_brief "$d"; dk-wave-open 1 >/dev/null
  dk-spawn backend >/dev/null
  run dk-spawn backend --handoff "claude 修一次沒好，換 codex" --kind codex
  [ "$status" -eq 0 ]
  grep -qE '^[^ ]+ ruling: 換 codex/M 接手 login-backend 的修復 — claude 修一次沒好，換 codex — ' "$d/process.md"
  grep -q '上一位修過一次沒成功' "$HERDR_STUB_LOG"
  grep -q 'methods/debugging.md' "$HERDR_STUB_LOG"
}
@test "--handoff 不帶原因就死" {
  fixture_brief "$d"; dk-wave-open 1 >/dev/null
  run dk-spawn backend --handoff; [ "$status" -ne 0 ]; [[ "$output" == *"--handoff"* ]]
}
@test "TDD 那一句只發給 group: dev，reviewer 與 qa 不收到" {
  # Minor 6：reviewer 依角色定義不寫任何碼，報告格式另由切片規定成規格合規／Important／
  # Minor，收到「兩次的指令與輸出貼進報告的紅綠」跟自己的切片矛盾。
  fixture_brief "$d"; dk-wave-open 1 >/dev/null
  run dk-spawn backend; [ "$status" -eq 0 ]
  grep -q '先寫一條會失敗的測試' "$HERDR_STUB_LOG"
  : > "$HERDR_STUB_LOG"
  run dk-spawn qa; [ "$status" -eq 0 ]
  refute_grep '先寫一條會失敗的測試' "$HERDR_STUB_LOG"
}
@test "--handoff 的 ruling 只在 pane 與 agent 真的起來後才落盤" {
  # Minor 7：ruling 原本在 pane split／agent start 之前就落盤，agent start 失敗時
  # process.md 會留下一行「換人」的假裁定，而那次換手其實沒發生。
  fixture_brief "$d"; dk-wave-open 1 >/dev/null
  dk-spawn backend >/dev/null
  HERDR_STUB_FAIL="agent start" run dk-spawn backend --handoff "claude 修一次沒好，換 codex" --kind codex
  [ "$status" -eq 1 ]
  refute_grep 'ruling: 換 codex' "$d/process.md"
}

# ── 多 repo（AC8）────────────────────────────────────────────────────────────
multirepo_task() {   # setup 建的是單 repo fixture；多 repo 要從頭再來一次
  teardown_project; setup_project; setup_multirepo
  d=$(fixture_task login 使用者登入); fixture_brief "$d"
  sed -i 's#^| backend | src/api/\*\* | src/web/\*\* |$#| backend | api:src/**, shared:src/** | main:src/web/** |#' "$d/brief.md"
  sed -i 's#^| qa | tests/\*\* | — |$#| qa | main:tests/** | — |#' "$d/brief.md"
  . "$DK_ROOT/lib/common.sh"; . "$DK_ROOT/lib/repos.sh"
}

@test "AC8: cwd 是成員第一個可改 glob 的 repo worktree，--add-dir 主樹加每個 worktree" {
  multirepo_task
  run dk-spawn backend; [ "$status" -eq 0 ]
  api_wt=$(dk_repo_field "$d" api wt)
  grep -q -- "--cwd $api_wt --no-focus" "$HERDR_STUB_LOG"
  start=$(grep '^agent start login-backend' "$HERDR_STUB_LOG")
  [[ "$start" == *"--add-dir $PROJECT "* ]] || [[ "$start" == *"--add-dir $PROJECT" ]]
  for r in main api shared; do
    [[ "$start" == *"--add-dir $(dk_repo_field "$d" "$r" wt)"* ]]
  done
  # qa 的第一個 glob 在 main
  : > "$HERDR_STUB_LOG"
  run dk-spawn qa; [ "$status" -eq 0 ]
  grep -q -- "--cwd $(dk_repo_field "$d" main wt) --no-focus" "$HERDR_STUB_LOG"
}

@test "rest AC6: 第一個 glob 含 \| 時 first_glob 取到完整的第一個 glob（repo 判對）" {
  # 守護而非取紅：first_glob 只拿來取 repo 前綴，而前綴一定在 \| 之前，舊碼截斷成 shared:src/a\
  # 也判得出 shared —— 這條守的是改走跳脫感知切欄後前綴與 cwd 不變。
  multirepo_task
  sed -i 's#^| backend | api:src/\*\*, shared:src/\*\* |#| backend | shared:src/a\\|b/**, api:src/** |#' "$d/brief.md"
  grep -qF '| backend | shared:src/a\|b/**, api:src/** |' "$d/brief.md"
  run dk-spawn backend; [ "$status" -eq 0 ]
  grep -q -- "--cwd $(dk_repo_field "$d" shared wt) --no-focus" "$HERDR_STUB_LOG"
  p=$(grep '^agent prompt login-backend' "$HERDR_STUB_LOG")
  [[ "$p" == *"你的 pane 在「shared」的 worktree"* ]]
}

@test "AC8: 首輪提示點名自己的 repo；單 repo 模式不印這一句" {
  multirepo_task
  run dk-spawn backend; [ "$status" -eq 0 ]
  p=$(grep '^agent prompt login-backend' "$HERDR_STUB_LOG")
  [[ "$p" == *"你的 pane 在「api」的 worktree"* ]]
  [[ "$p" == *"$(dk_repo_field "$d" api wt)"* ]]
  [[ "$p" == *"「## 倉庫」"* ]]
  [[ "$p" == *"以「api:」"* ]]
  teardown_project; setup_project; d=$(fixture_task login 使用者登入); fixture_brief "$d"
  run dk-spawn backend; [ "$status" -eq 0 ]
  refute_grep '你的 pane 在' "$HERDR_STUB_LOG"
}

@test "AC8: 單 repo 模式的 --add-dir 只有主樹（0.9.2 不變）" {
  run dk-spawn backend; [ "$status" -eq 0 ]
  start=$(grep '^agent start login-backend' "$HERDR_STUB_LOG")
  [[ "$start" == *"--add-dir $PROJECT --name login-backend --settings $DK_ROOT/hooks/claude-employee.settings.json" ]]   # 就這一個，後面只剩 session 名與 guard 旗標
  [ "$(grep -o -- '--add-dir' <<< "$start" | wc -l)" -eq 1 ]
}

@test "AC8: DK_WORKTREE 為空（計畫階段的 reviewer）時 cwd 退回主樹" {
  # 計畫階段的任務只有資料夾：沒有 worktree，也還沒有 .repos
  sed -i 's/^DK_WORKTREE=.*/DK_WORKTREE=""/' "$d/.task.env"; rm -f "$d/.repos"
  run dk-spawn reviewer p1 --isolated; [ "$status" -eq 0 ]
  grep -q -- "--cwd $PROJECT --no-focus" "$HERDR_STUB_LOG"
  grep -q -- '--add-dir '"$PROJECT"' --name login-reviewer-p1 --settings '"$DK_ROOT"'/hooks/claude-employee.settings.json$' "$HERDR_STUB_LOG"
}

@test "AC8: 所有權表沒有這位成員時 cwd 退回 DK_WORKTREE（主 repo）" {
  multirepo_task
  run dk-spawn reviewer a --isolated; [ "$status" -eq 0 ]
  grep -q -- "--cwd $(dk_repo_field "$d" main wt) --no-focus" "$HERDR_STUB_LOG"
}

# --- AC3: 派人前查專案層熔斷 -------------------------------------------------
down_claude() { # 讓 claude 在專案層熔斷到未來（epoch 現在+3600）
  mkdir -p "$DK_ROOT/.sessions"
  printf 'claude %s exact 2026-09-10T10:00 other-task some-agent 撞額度樣本\n' "$(( $(date +%s) + 3600 ))" \
    > "$DK_ROOT/.sessions/kinds-down"
}

@test "AC3: --kind 明寫且該 kind 專案層未恢復 → 拒絕" {
  down_claude
  run dk-spawn frontend cart --kind claude; [ "$status" -eq 1 ]
  [[ "$output" == *"kind claude 在專案層熔斷到"* ]]; [[ "$output" == *"dk-kind up claude"* ]]
  refute_grep '^pane split' "$HERDR_STUB_LOG"
}
@test "AC3: 沒給 --kind、角色預設命中專案層熔斷 → 只警告，照派" {
  down_claude
  run dk-spawn frontend cart; [ "$status" -eq 0 ]
  [[ "$output" == *"kind claude 在專案層熔斷到"* ]]; [[ "$output" == *"dk-kind up claude"* ]]
  grep -q '^pane split' "$HERDR_STUB_LOG"
  grep -q '^agent start login-frontend-cart --kind claude ' "$HERDR_STUB_LOG"
}

# --- AC16（整枝評議 I2 spawn 半邊）：dev 進 .panes 的同一步刪 wave-N.devdone -------
@test "AC16 I2: 波開著時 spawn 一位 group=dev 成員 → wave-N.devdone 被刪" {
  fixture_brief "$d"; dk-wave-open 1 >/dev/null
  mkdir -p "$d/.blocked"; printf 'notified\ndelivered\n' > "$d/.blocked/wave-1.devdone"
  run dk-spawn backend; [ "$status" -eq 0 ]
  [ ! -f "$d/.blocked/wave-1.devdone" ]
}
@test "AC16 I2: 波開著時 spawn qa 或 reviewer（group=review）→ wave-N.devdone 不刪" {
  fixture_brief "$d"; dk-wave-open 1 >/dev/null
  mkdir -p "$d/.blocked"; printf 'notified\ndelivered\n' > "$d/.blocked/wave-1.devdone"
  run dk-spawn qa; [ "$status" -eq 0 ]
  [ -f "$d/.blocked/wave-1.devdone" ]
  run dk-spawn reviewer a --isolated; [ "$status" -eq 0 ]
  [ -f "$d/.blocked/wave-1.devdone" ]
}
@test "AC17 I1: 已交付的 dev --handoff 重派不刪 wave-N.devdone（有 latch）" {
  fixture_brief "$d"; dk-wave-open 1 >/dev/null
  dk-spawn backend >/dev/null
  mkdir -p "$d/.blocked"
  : > "$d/.blocked/wave-1.backend.done"   # 已交付的 latch
  printf 'notified\ndelivered\n' > "$d/.blocked/wave-1.devdone"
  run dk-spawn backend --handoff "claude 修一次沒好，換 codex" --kind codex
  [ "$status" -eq 0 ]
  [ -f "$d/.blocked/wave-1.devdone" ]
}
@test "AC17 I1: 沒有 latch 的 dev 重派仍照刪 wave-N.devdone（新成員／已被 --agent 關過）" {
  fixture_brief "$d"; dk-wave-open 1 >/dev/null
  mkdir -p "$d/.blocked"
  printf 'notified\ndelivered\n' > "$d/.blocked/wave-1.devdone"
  run dk-spawn backend --handoff "claude 修一次沒好，換 codex" --kind codex
  [ "$status" -eq 0 ]
  [ ! -f "$d/.blocked/wave-1.devdone" ]
}

@test "員工的 CLI session 名＝agent 名，pane 上看得出是哪位角色；codex 沒有對應旗標就不帶" {
  run dk-spawn qa; [ "$status" -eq 0 ]
  grep -q '^agent start login-qa --kind claude .* --name login-qa --settings '"$DK_ROOT"'/hooks/claude-employee.settings.json$' "$HERDR_STUB_LOG"
  run dk-spawn backend --kind codex; [ "$status" -eq 0 ]
  start=$(grep '^agent start login-backend' "$HERDR_STUB_LOG")
  [[ "$start" != *"--name"* ]]
}

# 另一個行程拿著 .blocked/panes.lock（預設兩秒）；dk-spawn 若也拿同一把鎖就得等它放掉
hold_panes_lock() {
  mkdir -p "$1/.blocked"
  ( flock 9; : > "$1/.blocked/held"; sleep "${2:-2}" ) 9>"$1/.blocked/panes.lock" >/dev/null 2>&1 3>&- &
  for _ in $(seq 1 50); do [ -e "$1/.blocked/held" ] && break; sleep 0.1; done
}
@test "整枝評議 Minor②：spawn 的 append 與 --resume 刪舊列都拿 .blocked/panes.lock" {
  hold_panes_lock "$d"
  t0=$(date +%s); run dk-spawn backend; t1=$(date +%s)
  [ "$status" -eq 0 ]; [ "$((t1 - t0))" -ge 1 ]
  grep -q '^login-backend ' "$d/.panes"; [ ! -e "$d/.panes.lock" ]
  # --resume 光量耗時分不出來：最後的 append 本身就會等鎖。改看持鎖期間舊列還在不在 ——
  # 刪舊列若沒拿鎖，pane close 之後就立刻被 grep -v 掉了（reviewer 波 2 Minor 1）
  sed -i 's/^login-backend [^ ]* /login-backend wC:p9 /' "$d/.panes"; old=wC:p9   # stub 會再發 wC:p2，舊列要分得出來
  rm "$d/.blocked/held"; hold_panes_lock "$d" 3
  dk-spawn backend --resume >/dev/null 2>&1 3>&- & pid=$!
  sleep 1
  grep -q "^login-backend $old " "$d/.panes"
  wait "$pid"
  [ "$(grep -c '^login-backend ' "$d/.panes")" -eq 1 ]
  refute_grep -q "^login-backend $old " "$d/.panes"; grep -q "^pane close $old$" "$HERDR_STUB_LOG"
}

@test "--model 只換模型、effort 照檔位，並記進 process.md" {
  run dk-spawn frontend cart --tier M --model opus; [ "$status" -eq 0 ]
  grep -q '^agent start login-frontend-cart --kind claude --pane wC:p2 -- --model opus --effort medium ' "$HERDR_STUB_LOG"
  grep -q 'spawn login-frontend-cart (claude M) override-model opus' "$d/process.md"
}

@test "--model 遇到該 kind 沒有的模型就死，不碰 herdr；不帶值也死" {
  run dk-spawn frontend cart --model gpt-5.5; [ "$status" -eq 1 ]
  [[ "$output" == *"unknown model 'gpt-5.5'"* ]]
  run grep -q '^agent start' "$HERDR_STUB_LOG"; [ "$status" -ne 0 ]
  run dk-spawn frontend cart --model; [ "$status" -eq 1 ]
}

@test "--effort 只換 effort；與 --model 併用時檔位照實記" {
  run dk-spawn frontend cart --tier S --model opus --effort low; [ "$status" -eq 0 ]
  grep -q -- '--model opus --effort low ' "$HERDR_STUB_LOG"
  grep -q 'spawn login-frontend-cart (claude S) override-model opus override-effort low' "$d/process.md"
}

@test "--effort 遇到該模型不收的 effort 就死；不帶值也死" {
  run dk-spawn frontend cart --effort ultra; [ "$status" -eq 1 ]
  [[ "$output" == *"unknown effort 'ultra'"* ]]
  run grep -q '^agent start' "$HERDR_STUB_LOG"; [ "$status" -ne 0 ]
  run dk-spawn frontend cart --effort; [ "$status" -eq 1 ]
}

# --- 派工前的兩道檢查：別名重複角色前綴、切片不是開著的這一波 ---

@test "別名寫成「角色-別名」時去掉重複的角色前綴並提醒（state 名不會變成 frontend-frontend-cart）" {
  run dk-spawn frontend frontend-cart; [ "$status" -eq 0 ]
  [[ "$output" == *"別名是角色的後綴，'frontend-cart' 改成 'cart'"* ]]
  grep -q '^login-frontend-cart ' "$d/.panes"; refute_grep -q 'frontend-frontend' "$d/.panes"
}
@test "沒有開著的波時，拿著上一波切片的波次成員派不出去；開著第 2 波時拿第 1 波切片的也一樣" {
  fixture_brief "$d"
  dk-wave-open 1 >/dev/null; [ -f "$d/briefs/backend.md" ]
  sed -i 's/^DK_WAVE=.*/DK_WAVE=""/' "$d/.task.env"     # 第 1 波關了、第 2 波 dk-wave-open 失敗
  run dk-spawn backend; [ "$status" -eq 1 ]; [[ "$output" == *"沒有開著的波"*"第 1 波留下的"* ]]
  refute_grep -q '^pane split' "$HERDR_STUB_LOG"
  sed -i 's/^DK_WAVE=.*/DK_WAVE="2"/' "$d/.task.env"
  run dk-spawn backend; [ "$status" -eq 1 ]; [[ "$output" == *"backend 的切片是第 1 波的，現在開的是第 2 波"* ]]
  sed -i 's/^DK_WAVE=.*/DK_WAVE="1"/' "$d/.task.env"
  run dk-spawn backend; [ "$status" -eq 0 ]
}
@test "不在波次表裡的（reviewer）不受切片波號檢查" {
  fixture_brief "$d"; mkdir -p "$d/briefs"; echo '# x — 給 reviewer-a 的切片（波 1）' > "$d/briefs/reviewer-a.md"
  run dk-spawn reviewer a --isolated; [ "$status" -eq 0 ]
}
@test "DK_LAYOUT=tabs: the first employee opens tab 2 labelled with its agent name, nothing is split" {
  echo 'DK_LAYOUT="tabs"' >> "$DK_ROOT/settings.env"
  run dk-spawn frontend cart; [ "$status" -eq 0 ]; [ "$output" = "login-frontend-cart wB:p10" ]
  refute_grep -q '^pane split' "$HERDR_STUB_LOG"
  grep -q "^tab create --workspace wB --cwd $WORKTREE_PATH --label login-frontend-cart --no-focus " "$HERDR_STUB_LOG"
  grep -Eq '^login-frontend-cart wB:p10 [0-9]+ dev 2 1$' "$d/.panes"; grep -q '^DK_TABS="2=wB:t2"$' "$d/.task.env"
}
@test "DK_LAYOUT=tabs: pm gets its own tab in the main tree, kept out of DK_TABS" {
  echo 'DK_LAYOUT="tabs"' >> "$DK_ROOT/settings.env"
  run dk-spawn pm; [ "$status" -eq 0 ]
  refute_grep -q '^pane split' "$HERDR_STUB_LOG"
  grep -q "^tab create --workspace wB --cwd $PROJECT --label login-pm --no-focus " "$HERDR_STUB_LOG"
  grep -Eq '^login-pm wB:p10 [0-9]+ dev 0 0$' "$d/.panes"; refute_grep -q '^DK_TABS="2=' "$d/.task.env"
}

@test "noprompt AC4: claude 員工的 agent start 接 --settings <DK_ROOT>/hooks/claude-employee.settings.json，codex 員工不帶" {
  d=$(fixture_task login 使用者登入)
  run dk-spawn qa; [ "$status" -eq 0 ]
  start=$(grep '^agent start login-qa ' "$HERDR_STUB_LOG")
  [[ "$start" == *" --name login-qa --settings $DK_ROOT/hooks/claude-employee.settings.json" ]]   # 接在既有參數（含 session 名）後面
  [ "$(grep -o -- '--settings' <<< "$start" | wc -l)" -eq 1 ]
  run dk-spawn backend --kind codex; [ "$status" -eq 0 ]
  start=$(grep '^agent start login-backend ' "$HERDR_STUB_LOG")
  [[ "$start" != *"--settings"* ]]
}

# ── tierstats AC1：spawn 之後緊接記一行實際模型 ─────────────────────────────
# 去掉時間欄的整行，逐字比對
model_lines() { sed -n 's/^[^ ]* \(model .*\)$/\1/p' "$d/process.md"; }

@test "tierstats AC1: 預設檔位記 model 行，緊接在 spawn 行之後；stdout 不變、沒開波寫 -" {
  run dk-spawn backend; [ "$status" -eq 0 ]
  [ "$output" = "login-backend wC:p2" ]
  [ "$(model_lines)" = "model - login-backend dev claude M sonnet/medium" ]
  [ "$(grep -A1 ' spawn login-backend (claude M)$' "$d/process.md" | sed -n '2s/^[^ ]* //p')" = "model - login-backend dev claude M sonnet/medium" ]
}

@test "tierstats AC1: 開著波時記波號" {
  fixture_brief "$d"; dk-wave-open 1 >/dev/null
  dk-spawn backend >/dev/null
  [ "$(model_lines)" = "model 1 login-backend dev claude M sonnet/medium" ]
}

@test "tierstats AC1: reviewer 與 qa 也記，group 取角色檔" {
  dk-spawn reviewer p1 --tier L >/dev/null
  [ "$(model_lines)" = "model - login-reviewer-p1 review claude L opus/medium" ]
}

@test "DK_PROFILE: 效率版做事 sonnet、審查 opus/medium；經濟版全 sonnet；角色檔的 tiers: 與旗標蓋過；亂填就停" {
  for t in S M L; do dk-spawn backend "b$(tr SML sml <<< "$t")" --tier $t >/dev/null; done
  [ "$(model_lines | grep -c ' sonnet/medium$')" -eq 3 ]; dk-spawn qa >/dev/null; model_lines | tail -1 | grep -q ' sonnet/medium$'
  echo 'DK_PROFILE="economy"' >> "$DK_ROOT/settings.env"
  dk-spawn reviewer p1 --tier L >/dev/null; model_lines | tail -1 | grep -q 'reviewer-p1 .* sonnet/medium$'
  dk-spawn reviewer p2 --tier L --model opus --effort high >/dev/null; model_lines | tail -1 | grep -q ' opus/high$'
  sed -i 's/^kind: claude/&\ntiers:\n  S: haiku\/low\n  M: opus\/low\n  L: opus\/max/' "$DK_ROOT/roles/frontend.md"
  dk-spawn frontend x >/dev/null; model_lines | tail -1 | grep -q ' opus/low$'
  dk-spawn frontend y --kind codex >/dev/null; model_lines | tail -1 | grep -q ' gpt-5.5/medium$'
  echo 'DK_PROFILE="cheap"' >> "$DK_ROOT/settings.env"; n=$(model_lines | wc -l)
  run dk-spawn backend z; [ "$status" -eq 1 ]; [[ "$output" == *"DK_PROFILE"*economy* ]]; [ "$(model_lines | wc -l)" -eq "$n" ]
}

@test "tierstats AC1: --kind 換 kind 記該 kind 的預設檔位" {
  dk-spawn qa --kind codex >/dev/null
  [ "$(model_lines)" = "model - login-qa review codex M gpt-5.5/medium" ]
}

@test "tierstats AC1: --model 單獨覆寫記實際值" {
  dk-spawn backend --model opus >/dev/null
  [ "$(model_lines)" = "model - login-backend dev claude M opus/medium" ]
}

@test "tierstats AC1: --effort 單獨覆寫記實際值" {
  dk-spawn backend --effort high >/dev/null
  [ "$(model_lines)" = "model - login-backend dev claude M sonnet/high" ]
}

@test "tierstats AC1: --model 與 --effort 同時覆寫" {
  dk-spawn backend --tier S --model opus --effort xhigh >/dev/null
  [ "$(model_lines)" = "model - login-backend dev claude S opus/xhigh" ]
}

@test "tierstats AC1: --resume 行尾加 resume" {
  dk-spawn backend --resume >/dev/null
  [ "$(model_lines)" = "model - login-backend dev claude M sonnet/medium resume" ]
}

@test "tierstats AC1: --handoff 行尾只加 handoff，不再加 resume" {
  fixture_brief "$d"; dk-wave-open 1 >/dev/null
  dk-spawn backend --resume --handoff "修一次沒好" --kind codex >/dev/null
  [ "$(model_lines)" = "model 1 login-backend dev codex M gpt-5.5/medium handoff" ]
}

@test "tierstats AC1: agent start 失敗不記 model 行" {
  HERDR_STUB_FAIL="agent start" run dk-spawn qa
  [ "$status" -eq 1 ]
  refute_grep ' model ' "$d/process.md"
}

@test "tierstats AC1: prompt-failed 照記，順序是 spawn 在前" {
  HERDR_STUB_FAIL="agent prompt" run dk-spawn qa
  [ "$status" -eq 1 ]
  [ "$(grep -A1 ' spawn login-qa (claude M) prompt-failed$' "$d/process.md" | sed -n '2s/^[^ ]* //p')" = "model - login-qa review claude M sonnet/medium" ]
}

# ── tierstats AC7：兩種新行不影響其他讀 process.md 的比對 ────────────────────
@test "tierstats AC7: model／rework 行不改變 agent_kind 與 dk_ts_pick 的結果" {
  fixture_brief "$d"; dk-wave-open 1 >/dev/null
  dk-spawn backend >/dev/null
  dk-process "review 1 verdict a: ok"
  dk-process "wave-close 1 tests ok 1 agents closed"
  dk-spawn qa --kind codex >/dev/null
  dk-process "rework 1 backend qa"
  grep -q '^[^ ]* model 1 login-backend ' "$d/process.md"
  grep -q '^[^ ]* rework 1 backend qa$' "$d/process.md"
  grep -Ev '^[^ ]+ (model|rework) ' "$d/process.md" > "$BATS_TEST_TMPDIR/old.md"
  . "$DK_ROOT/lib/common.sh"
  eval "$(sed -n '/^agent_kind()/,/^}/p' "$DK_ROOT/bin/dk-watch")"
  snap() { # DIR
    local dir="$1"
    agent_kind login-backend; agent_kind login-qa
    dk_ts_pick "$dir/process.md" wave-open 1
    dk_ts_pick "$dir/process.md" review 1 verdict
    dk_ts_pick "$dir/process.md" wave-close 1 tests
  }
  mkdir -p "$BATS_TEST_TMPDIR/without"; cp "$BATS_TEST_TMPDIR/old.md" "$BATS_TEST_TMPDIR/without/process.md"
  with=$(snap "$d")
  [ "$with" = "$(snap "$BATS_TEST_TMPDIR/without")" ]
  [ "$(printf '%s\n' "$with" | head -2 | tr '\n' ' ')" = "claude codex " ]
  [ "$(printf '%s\n' "$with" | grep -c .)" -eq 5 ]
}

@test "minorfix3 AC4: --report 換掉首段提示的報告路徑，既有 spawn／model 行不變" {
  run dk-spawn qa --report "$d/state/qa.r2.report.md"; [ "$status" -eq 0 ]
  p=$(grep '^agent prompt login-qa' "$HERDR_STUB_LOG")
  [[ "$p" == *"報告檔是 $d/state/qa.r2.report.md（"* ]]
  grep -Eq '^[^ ]+ spawn login-qa \(claude M\)$' "$d/process.md"
  refute_grep -F -- '--report' "$d/process.md"; refute_grep -F 'r2.report' "$d/process.md"
}
@test "minorfix3 AC4: --report 不在任務資料夾的 state/ 底下就擋，一個 pane 都不開" {
  local bad
  for bad in "$PROJECT/x.report.md" "$d/x.report.md" "$d/state/" "$d/state/../x.report.md" state/x.report.md ""; do
    run dk-spawn qa --report "$bad"; [ "$status" -eq 1 ]; [[ "$output" == *"--report"* ]]
  done
  refute_grep '^pane split' "$HERDR_STUB_LOG"; refute_grep '^agent start' "$HERDR_STUB_LOG"
}
@test "帶值的旗標放最後忘了帶值：印哪個旗標缺什麼、exit 1，沒派出人也沒留痕跡" {
  local f before; before=$(find "$d" "$DK_ROOT/.sessions" -type f -exec cksum {} + | sort)
  for f in --report --tier --kind --split --model --effort --handoff; do
    run dk-spawn qa "$f"; [ "$status" -eq 1 ] || { echo "$f exit $status：$output"; false; }
    [[ "$output" == *"$f 要帶"* ]] || { echo "$f 沒講清楚：$output"; false; }
    [[ "$output" != *"unbound variable"* ]]
  done
  refute_grep -E '^(pane split|agent start|tab create)' "$HERDR_STUB_LOG"
  [ "$(find "$d" "$DK_ROOT/.sessions" -type f -exec cksum {} + | sort)" = "$before" ]
}

# ── 子代理模式（.task.env 的 DK_TASK_WORKERS=subagents）─────────────────────────
sub_mode() { # 把 setup 建好的任務改成子代理模式：沒裝 herdr、HERDR_* 全 unset、在 Claude Code 裡
  no_herdr; claude_host sess-a; echo "$(basename "$d")" > "$DK_ROOT/.sessions/cc-sess-a"
  sed -i 's/^DK_TASK_WORKERS=.*/DK_TASK_WORKERS="subagents"/' "$d/.task.env"
}
sub_wave() { sub_mode; fixture_brief "$d"; sed -i 's/^DK_WAVE=.*/DK_WAVE="1"/' "$d/.task.env"; }   # 波 1：backend、qa

@test "subworker AC4: 沒有 herdr 也派得出去——派工檔、名單、紀錄、快照、Agent 工具參數" {
  sub_wave; printf 'status: done\n' > "$d/state/backend.md"; mkdir -p "$d/.blocked"; : > "$d/.blocked/wave-1.devdone"
  out=$(dk-spawn backend --tier L 2>"$BATS_TEST_TMPDIR/err"); stderr=$(cat "$BATS_TEST_TMPDIR/err")
  [ "$out" = "login-backend subagent" ]
  grep -Eq '^login-backend subagent [0-9]{10} dev 0 0$' "$d/.panes"
  grep -Eq '^[^ ]+ spawn login-backend \(claude L\)$' "$d/process.md"
  grep -Eq '^[^ ]+ model 1 login-backend dev claude L sonnet/medium$' "$d/process.md"
  [ "$(cat "$d/.blocked/login-backend.spawn")" = "$(cksum < "$d/state/backend.md")" ]; [ ! -e "$d/.blocked/wave-1.devdone" ]
  f="$d/briefs/backend.dispatch.md"; [ -s "$f" ]
  for s in 'subagent_type: dkbo-worker' 'description: login-backend' 'model: sonnet' 'effort: medium' 'run_in_background: true' \
           "prompt: 讀 $f 並照做" 'dk-process "agent-id login-backend <'; do
    grep -qF -- "$s" <<< "$stderr" || { echo "缺：$s"; echo "$stderr"; false; }
  done
  [ -z "$(stub_calls)" ]; refute_grep 'watch restarted\|herdr-degraded' "$d/process.md"
}
@test "subworker AC4: --kind/--tier/--model/--effort/--isolated/--report/--handoff/--resume 照樣有效" {
  sub_wave
  run dk-spawn qa --kind claude --tier S --model opus --effort high --isolated --report "$d/state/qa.r2.report.md"; [ "$status" -eq 0 ]
  [[ "$output" == *"model: opus"* ]]; [[ "$output" == *"effort: high"* ]]
  grep -q ' spawn login-qa (claude S) override-kind override-model opus override-effort high isolated$' "$d/process.md"
  grep -q "DK_ISOLATED='1'" "$d/briefs/qa.dispatch.md"; grep -q "$d/state/qa.r2.report.md" "$d/briefs/qa.dispatch.md"
  run dk-spawn qa; [ "$status" -eq 1 ]; [[ "$output" == *"--resume"* ]]   # 已在名單上：不會多出第二列
  run dk-spawn qa --resume; [ "$status" -eq 0 ]; [ "$(grep -c '^login-qa ' "$d/.panes")" -eq 1 ]
  grep -q '從 state 檔續作' "$d/briefs/qa.dispatch.md"; grep -q ' model 1 login-qa review claude M sonnet/medium resume$' "$d/process.md"
  run dk-spawn qa --handoff "修兩次沒好"; [ "$status" -eq 0 ]; [ "$(grep -c '^login-qa ' "$d/.panes")" -eq 1 ]
  grep -q '換人原因：修兩次沒好' "$d/briefs/qa.dispatch.md"; grep -q ' ruling: 換 claude/M 接手 login-qa 的修復 — 修兩次沒好' "$d/process.md"
}
@test "subworker AC4: 會蓋掉指定模型的環境變數有設 → 警告並記 model-override" {
  sub_wave
  run dk-spawn backend; refute_grep ' model-override ' "$d/process.md"
  CLAUDE_CODE_SUBAGENT_MODEL_FORCE=1 CLAUDE_CODE_EFFORT_LEVEL=low run dk-spawn qa; [ "$status" -eq 0 ]
  [[ "$output" == *CLAUDE_CODE_SUBAGENT_MODEL_FORCE* ]]
  grep -q ' model-override CLAUDE_CODE_SUBAGENT_MODEL_FORCE$' "$d/process.md"; grep -q ' model-override CLAUDE_CODE_EFFORT_LEVEL$' "$d/process.md"
}
@test "subworker AC3(b): 角色 kind 不是 claude 沒帶 --kind，或明寫 --kind codex → exit 1、什麼都沒寫" {
  sub_wave; sed -i 's/^kind: claude/kind: codex/' "$DK_ROOT/roles/backend.md"
  run dk-spawn backend; [ "$status" -eq 1 ]
  for s in backend codex '--kind claude' '--workers panes'; do [[ "$output" == *"$s"* ]] || { echo "缺 $s：$output"; false; }; done
  run dk-spawn qa --kind codex; [ "$status" -eq 1 ]; [[ "$output" == *codex* ]]
  [ ! -s "$d/.panes" ]; refute_grep ' spawn ' "$d/process.md"; [ ! -e "$d/briefs/backend.dispatch.md" ]
  run dk-spawn backend --kind claude --tier L; [ "$status" -eq 0 ]; [[ "$output" == *"model: sonnet"* ]]
}
@test "subworker AC5: qa 的派工檔叫它寫完 state 就結束等續傳訊，不提「送來 [DONE]」；dev 的有 TDD" {
  sub_wave; dk-spawn backend 2>/dev/null; dk-spawn qa 2>/dev/null
  f="$d/briefs/qa.dispatch.md"
  grep -q '前置做完、上游還沒交就寫 state 後結束，等領導續傳訊' "$f"; refute_grep -F '送來 [DONE]' "$f"; refute_grep '先寫一條會失敗的測試' "$f"
  g="$d/briefs/backend.dispatch.md"; grep -q '先寫一條會失敗的測試' "$g"; refute_grep '等領導續傳訊' "$g"; grep -q '續傳訊叫' "$g"
  for s in "$WORKTREE_PATH" "$DK_ROOT/roles/backend.md" "$DK_ROOT/PROTOCOL.md" "$d/state/backend.md" '不得再開子代理' '一律傳給 leader' dk-whoami '每次 Bash'; do
    grep -qF -- "$s" "$g" || { echo "缺：$s"; cat "$g"; false; }
  done
  refute_grep 'pane' "$g"
}
@test "subworker AC5: 照派工檔的環境變數真的跑得動 dk-whoami 與 dk-msg" {
  sub_wave; dk-spawn qa 2>/dev/null
  envs=$(grep '^export DK_ROOT=' "$d/briefs/qa.dispatch.md"); [ -n "$envs" ]
  for v in DK_ROOT DK_TASK_DIR DK_ROLE DK_AGENT DK_LEADER DK_ISOLATED; do [[ "$envs" == *"$v="* ]]; done
  run env -u DK_ROOT -u CLAUDE_CODE_SESSION_ID bash -c "$envs"$'\n''"$DK_ROOT/bin/dk-whoami"; "$DK_ROOT/bin/dk-msg" leader "[QUESTION] 測試帳號在哪"'
  [ "$status" -eq 0 ]; [ "${lines[0]}" = "employee qa login-qa $d" ]
  grep -q ' login-qa -> leader-login \[QUESTION\] 測試帳號在哪$' "$d/messages.log"
}
@test "subworker AC5: 計畫階段（還沒有 worktree）與顧問 pm 的工作目錄是主樹；多 repo 說明在哪個 worktree" {
  sub_mode; dk-spawn pm 2>/dev/null; grep -q "cd '*$PROJECT'*\$" "$d/briefs/pm.dispatch.md"
  teardown_project; setup_project; setup_multirepo; d=$(fixture_task login 使用者登入); fixture_brief "$d"; sub_mode
  sed -i 's#^| backend | src/api/\*\* | src/web/\*\* |#| backend | api:src/** | - |#' "$d/brief.md"; sed -i 's/^DK_WAVE=.*/DK_WAVE="1"/' "$d/.task.env"
  dk-spawn backend 2>/dev/null; f="$d/briefs/backend.dispatch.md"
  grep -q '你的工作目錄是「api」的 worktree' "$f"; grep -q "cd '*$PROJECT/.worktrees/login/api'*\$" "$f"
}
@test "subworker fix2: 重派時先叫領導停掉舊的 agent-id，印在參數段之前；process 不說關了 pane" {
  sub_wave; dk-spawn backend 2>/dev/null; run dk-spawn backend --resume; [[ "$output" != *TaskStop\ 停掉舊的* ]]; [[ "$output" == *"沒有記 agent-id"* ]]
  dk-process "agent-id login-backend a1"
  for f in --resume "--handoff 修不好"; do
    # shellcheck disable=SC2086
    run dk-spawn backend $f; [ "$status" -eq 0 ]; [[ "$output" == *"先用 TaskStop 停掉舊的 a1，確認停了再派"*"subagent_type:"* ]]
  done
  refute_grep 'closed old pane' "$d/process.md"; grep -q ' resume login-backend: replaced subagent a1$' "$d/process.md"
}
@test "subworker fix2: 假 herdr 還在 PATH、HERDR_* 都在時，開波＋派工＋傳訊＋結波一次都沒叫 herdr" {
  claude_host sess-a; sed -i 's/^DK_TASK_WORKERS=.*/DK_TASK_WORKERS="subagents"/' "$d/.task.env"; fixture_brief "$d"
  unset DK_NO_WATCH; command -v herdr; : > "$HERDR_STUB_LOG"
  dk-wave-open 1; dk-spawn backend; dk-spawn qa; dk-spawn qa --resume; dk-process "agent-id login-backend a1"
  DK_AGENT=login-qa dk-msg leader "[QUESTION] x"; dk-msg backend "[TASK] y"; dk-watch --ensure
  dk-wave-close --agent login-qa; dk-wave-close --force
  [ -z "$(stub_calls)" ] || { stub_calls; false; }
}
