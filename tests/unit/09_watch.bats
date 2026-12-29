load ../helpers
load 09_watch

@test "first sighting records marker, no notify" {
  run dk-watch --once; [ "$status" -eq 0 ]
  [ -f "$d/.blocked/login-qa" ]; [ ! -f "$d/.blocked/login-frontend" ]
  refute_grep -q '^notification show' "$HERDR_STUB_LOG"
}
@test "blocked past threshold notifies once" {
  mkdir -p "$d/.blocked"; echo 0 > "$d/.blocked/login-qa"
  dk-watch --once; dk-watch --once
  [ "$(grep -c '^notification show dkbo: login-qa blocked' "$HERDR_STUB_LOG")" -eq 1 ]
  grep -q '^agent prompt leader-login \[BLOCKED\] from dk-watch: login-qa' "$HERDR_STUB_LOG"
  grep -q 'blocked login-qa' "$d/process.md"
}
@test "[BLOCKED] 的 pane 退路優先讀 DK_LEADER_PANE" {
  echo 'DK_LEADER_PANE="wC:p1"' >> "$d/.task.env"
  mkdir -p "$d/.blocked"; echo 0 > "$d/.blocked/login-qa"
  HERDR_STUB_MISSING="leader-login" dk-watch --once
  grep -q '^agent prompt wC:p1 \[BLOCKED\] from dk-watch: login-qa' "$HERDR_STUB_LOG"
  refute_grep '^agent prompt wB:p1 ' "$HERDR_STUB_LOG"
}
@test "沒有 DK_LEADER_PANE 的舊任務，[BLOCKED] 退回 DK_ROOT_PANE" {
  mkdir -p "$d/.blocked"; echo 0 > "$d/.blocked/login-qa"
  HERDR_STUB_MISSING="leader-login" dk-watch --once
  grep -q '^agent prompt wB:p1 \[BLOCKED\] from dk-watch: login-qa' "$HERDR_STUB_LOG"
}
@test "marker clears when unblocked" {
  mkdir -p "$d/.blocked"; echo 0 > "$d/.blocked/login-qa"
  sed -i 's/"blocked"/"idle"/' "$HERDR_STUB_RESPONSES/agent_list.json"
  dk-watch --once; [ ! -f "$d/.blocked/login-qa" ]
}
@test "dk-task-new launches dk-watch and records its pid" {
  rm -rf "$DK_ROOT/tasks/"*-login "$DK_ROOT/.sessions/wB:p1"; unset DK_TASK_DIR
  git -C "$PROJECT" worktree remove --force "$WORKTREE_PATH"; git -C "$PROJECT" branch -D dk/login >/dev/null
  DK_NO_WATCH= run dk-task-new login 使用者登入; [ "$status" -eq 0 ]
  pid=$(sed -n 's/^DK_WATCH_PID="\([0-9]*\)"$/\1/p' "$output/.task.env"); [[ "$pid" =~ ^[0-9]+$ ]]
  kill "$pid" 2>/dev/null || true
}

@test "--ensure starts the watcher and records its pid" {
  unset DK_NO_WATCH
  run dk-watch --ensure; [ "$status" -eq 0 ]; [[ "$output" == *restarted* ]]
  pid=$(wpid); [[ "$pid" =~ ^[0-9]+$ ]]
  ps -p "$pid" -o args= | grep -q dk-watch
  grep -q 'watch restarted' "$d/process.md"
  kill "$pid" 2>/dev/null || true
}
@test "--ensure is a no-op while the watcher is alive" {
  unset DK_NO_WATCH
  dk-watch --ensure >/dev/null; pid1=$(wpid)
  run dk-watch --ensure; [ "$status" -eq 0 ]; [[ "$output" == *"running (pid $pid1)"* ]]
  [ "$(wpid)" = "$pid1" ]
  kill "$pid1" 2>/dev/null || true
}
@test "--ensure restarts a watcher whose pid is gone" {
  unset DK_NO_WATCH
  sh -c 'exit 0' & dead=$!; wait "$dead" 2>/dev/null || true
  sed -i "s/^DK_WATCH_PID=.*/DK_WATCH_PID=\"$dead\"/" "$d/.task.env"
  run dk-watch --ensure; [ "$status" -eq 0 ]; [[ "$output" == *restarted* ]]
  pid=$(wpid); [ "$pid" != "$dead" ]
  kill "$pid" 2>/dev/null || true
}
@test "--ensure does not trust a recycled pid that is not a watcher" {
  unset DK_NO_WATCH
  sleep 30 & other=$!
  sed -i "s/^DK_WATCH_PID=.*/DK_WATCH_PID=\"$other\"/" "$d/.task.env"
  run dk-watch --ensure; [ "$status" -eq 0 ]; [[ "$output" == *restarted* ]]
  pid=$(wpid); [ "$pid" != "$other" ]
  kill "$other" "$pid" 2>/dev/null || true
}
@test "--ensure honours DK_NO_WATCH" {
  run dk-watch --ensure; [ "$status" -eq 0 ]; [[ "$output" == *disabled* ]]
  grep -q '^DK_WATCH_PID=""$' "$d/.task.env"
}

@test "dk-spawn ensures the watcher is alive" {
  unset DK_NO_WATCH
  run dk-spawn frontend cart; [ "$status" -eq 0 ]
  pid=$(wpid); [[ "$pid" =~ ^[0-9]+$ ]]; ps -p "$pid" -o args= | grep -q dk-watch
  kill "$pid" 2>/dev/null || true
}
@test "dk-wave-open ensures the watcher is alive" {
  unset DK_NO_WATCH; fixture_brief "$d"; : > "$d/.panes"
  run dk-wave-open 1; [ "$status" -eq 0 ]
  pid=$(wpid); [[ "$pid" =~ ^[0-9]+$ ]]; ps -p "$pid" -o args= | grep -q dk-watch
  kill "$pid" 2>/dev/null || true
}
@test "dk-resume prints the watcher's status once" {
  run dk-resume; [ "$status" -eq 0 ]
  [ "$(printf '%s\n' "$output" | grep -c '^watch: ')" -eq 1 ]
  [[ "$output" == *"watch: disabled"* ]]
}

@test "tick survives an agent list without agents array" {
  echo '{"id":"cli:agent:list","result":{}}' > "$HERDR_STUB_RESPONSES/agent_list.json"
  run dk-watch --once; [ "$status" -eq 0 ]
  [ ! -f "$d/.blocked/login-qa" ]
}

@test "AC1: agent_status working 時額度畫面不觸發 LIMIT" {
  screen "You've hit your usage limit"        # login-frontend 預設就是 working
  dk-watch --once
  refute_grep '\[LIMIT\] from dk-watch: login-frontend' "$HERDR_STUB_LOG"
  [ ! -f "$d/.blocked/login-frontend.limit" ]
}
@test "AC1: 同一畫面把狀態改成 idle，LIMIT 照常" {
  screen "You've hit your usage limit"
  set_status login-frontend idle
  dk-watch --once
  grep -q '\[LIMIT\] from dk-watch: login-frontend' "$HERDR_STUB_LOG"
  [ -f "$d/.blocked/login-frontend.limit" ]
}
@test "AC2: agent_status working 時審批畫面不觸發 BLOCKED（immediate 路徑）" {
  screen 'Requesting permission for:\nRun this command?'
  dk-watch --once
  [ ! -f "$d/.blocked/login-frontend" ]
  refute_grep '\[BLOCKED\] from dk-watch: login-frontend' "$HERDR_STUB_LOG"
}
@test "AC2: 同一畫面把狀態改成 idle，BLOCKED 照常（immediate 路徑）" {
  screen 'Requesting permission for:\nRun this command?'
  set_status login-frontend idle
  dk-watch --once
  [ -f "$d/.blocked/login-frontend" ]
  grep -q '\[BLOCKED\] from dk-watch: login-frontend' "$HERDR_STUB_LOG"
}
@test "AC2: herdr 直接回 blocked 的既有路徑不受前提影響" {
  screen 'thinking...'   # 畫面乾淨，靠 agent_status=blocked 本身判定
  mkdir -p "$d/.blocked"; echo 0 > "$d/.blocked/login-qa"
  dk-watch --once; dk-watch --once
  grep -q '\[BLOCKED\] from dk-watch: login-qa' "$HERDR_STUB_LOG"
}
@test "AC3 unknown-status: agent 不在 agent list 時照舊做畫面判定" {
  screen "You've hit your usage limit"
  printf 'login-mystery wC:p9\n' >> "$d/.panes"
  dk-watch --once
  grep -q '\[LIMIT\] from dk-watch: login-mystery' "$HERDR_STUB_LOG"
  [ -f "$d/.blocked/login-mystery.limit" ]
}

@test "--chores: first sighting records a marker, no notify" {
  blocked_chore; chore_rec chore-frontend-1 leader-login
  run dk-watch --chores --once; [ "$status" -eq 0 ]
  [ -f "$DK_ROOT/.sessions/chores.blocked/chore-frontend-1" ]
  refute_grep -q '^notification show' "$HERDR_STUB_LOG"
}
@test "--chores: blocked past the threshold notifies the chore's own leader once" {
  blocked_chore; chore_rec chore-frontend-1 leader-login
  mkdir -p "$DK_ROOT/.sessions/chores.blocked"; echo 0 > "$DK_ROOT/.sessions/chores.blocked/chore-frontend-1"
  dk-watch --chores --once; dk-watch --chores --once
  [ "$(grep -c '^notification show dkbo: chore-frontend-1 blocked' "$HERDR_STUB_LOG")" -eq 1 ]
  [ "$(grep -c '^agent prompt leader-login \[BLOCKED\] from dk-watch: chore-frontend-1' "$HERDR_STUB_LOG")" -eq 1 ]
  grep -q 'chore-frontend-1' "$DK_ROOT/tasks/_chores/messages.log"
}
@test "--chores: 記錄檔的 leader 是空的時仍發桌面通知，且不誤標 delivered" {
  blocked_chore; chore_rec chore-frontend-1
  mkdir -p "$DK_ROOT/.sessions/chores.blocked"; echo 0 > "$DK_ROOT/.sessions/chores.blocked/chore-frontend-1"
  run dk-watch --chores --once; [ "$status" -eq 0 ]
  grep -q '^notification show dkbo: chore-frontend-1 blocked' "$HERDR_STUB_LOG"
  refute_grep -q '^delivered$' "$DK_ROOT/.sessions/chores.blocked/chore-frontend-1"
}
@test "--chores: 沒有記錄檔時守望直接退出" {
  blocked_chore
  run dk-watch --chores --once; [ "$status" -eq 0 ]
  [ ! -f "$DK_ROOT/.sessions/chores.blocked/chore-frontend-1" ]
}
@test "--chores: 員工重寫 chore 檔不影響守望名單" {
  blocked_chore; chore_rec chore-frontend-1 leader-login
  echo '# 我的報告' > "$DK_ROOT/tasks/_chores/2026-09-10-chore-frontend-1.md"   # 員工整份重寫
  run dk-watch --chores --once; [ "$status" -eq 0 ]
  [ -f "$DK_ROOT/.sessions/chores.blocked/chore-frontend-1" ]                    # 仍在守望名單裡
}
@test "--chores --ensure starts one chore watcher and is idempotent" {
  unset DK_NO_WATCH; chore_rec chore-frontend-1 leader-login
  run dk-watch --chores --ensure; [ "$status" -eq 0 ]; [[ "$output" == *"chores started"* ]]
  pid=$(cat "$DK_ROOT/.sessions/chores.watch.pid"); ps -p "$pid" -o args= | grep -q -- '--chores'
  run dk-watch --chores --ensure; [ "$status" -eq 0 ]; [[ "$output" == *"chores running (pid $pid)"* ]]
  [ "$(cat "$DK_ROOT/.sessions/chores.watch.pid")" = "$pid" ]
  kill "$pid" 2>/dev/null || true
}
@test "dk-chore records its leader and ensures the chore watcher" {
  unset DK_NO_WATCH
  run dk-chore frontend "翻譯 README"; [ "$status" -eq 0 ]
  grep -q '^leader=wB:p1$' "$DK_ROOT/.sessions/chores/chore-frontend-1"
  pid=$(cat "$DK_ROOT/.sessions/chores.watch.pid"); ps -p "$pid" -o args= | grep -q -- '--chores'
  kill "$pid" 2>/dev/null || true
}

@test "reviewer past DK_REVIEW_TIMEOUT_MIN is reported once with (quota?) and its kind goes down" {
  quota_screen; reviewer_row "$old"
  dk-watch --once; dk-watch --once
  [ "$(grep -c '^agent prompt leader-login \[TIMEOUT\] from dk-watch: login-reviewer-b 逾時 (quota?)$' "$HERDR_STUB_LOG")" -eq 1 ]
  [ "$(grep -c '^notification show dkbo: login-reviewer-b timeout' "$HERDR_STUB_LOG")" -eq 1 ]
  grep -q '^agent read login-reviewer-b --lines 30$' "$HERDR_STUB_LOG"
  grep -q ' timeout login-reviewer-b (quota?) → kind codex down$' "$d/process.md"; grep -q '^DK_KIND_DOWN="codex"$' "$d/.task.env"
  [ -f "$d/.blocked/login-reviewer-b.timeout" ]
}
@test "no quota words → no (quota?) tag; kinds accumulate without duplicates" {
  echo '{"result":{"read":{"text":"thinking..."}}}' > "$HERDR_STUB_RESPONSES/agent_read.json"
  sed -i 's/^DK_KIND_DOWN=.*/DK_KIND_DOWN="agy"/' "$d/.task.env"; reviewer_row "$old"
  dk-watch --once
  grep -q '^agent prompt leader-login \[TIMEOUT\] from dk-watch: login-reviewer-b 逾時$' "$HERDR_STUB_LOG"; grep -q '^DK_KIND_DOWN="agy codex"$' "$d/.task.env"
}
@test "fresh reviewers, done reviewers, qa and legacy rows never time out" {
  reviewer_row "$(date +%s)"; dk-watch --once; refute_grep -q 'TIMEOUT' "$HERDR_STUB_LOG"
  sed -i "s/^login-reviewer-b wC:p4 [0-9]*/login-reviewer-b wC:p4 $old/" "$d/.panes"; printf 'status: done\n' > "$d/state/reviewer-b.md"
  dk-watch --once; refute_grep -q 'TIMEOUT' "$HERDR_STUB_LOG"
  printf 'login-qa wC:p3 %s review 1 2\nlogin-frontend wC:p2\n' "$old" > "$d/.panes"; dk-watch --once; refute_grep -q 'TIMEOUT' "$HERDR_STUB_LOG"
}
@test "a shorter DK_REVIEW_TIMEOUT_MIN is honoured" {
  echo 'DK_REVIEW_TIMEOUT_MIN="1"' >> "$DK_ROOT/settings.env"; reviewer_row "$(( $(date +%s) - 120 ))"
  dk-watch --once; grep -q 'TIMEOUT' "$HERDR_STUB_LOG"
}
@test "a reviewer spawned without an alias times out too" {
  printf 'login-reviewer wC:p4 %s review 1 3\n' "$old" >> "$d/.panes"; echo "2026-09-10T10:00 spawn login-reviewer (claude M) isolated" >> "$d/process.md"
  dk-watch --once; grep -q '^agent prompt leader-login \[TIMEOUT\] from dk-watch: login-reviewer 逾時' "$HERDR_STUB_LOG"
}

# --- 送給領導的通知：等 idle，沒送到就重試（BACKLOG 2026-09-11） ---

@test "blocked: waits for the leader to be idle before prompting" {
  mkdir -p "$d/.blocked"; echo 0 > "$d/.blocked/login-qa"
  dk-watch --once
  grep -q '^agent wait leader-login --until idle --until done --timeout 5000$' "$HERDR_STUB_LOG"
}

@test "blocked: an undelivered prompt retries next tick without repeating the desktop notification" {
  mkdir -p "$d/.blocked"; echo 0 > "$d/.blocked/login-qa"
  HERDR_STUB_FAIL="agent wait" dk-watch --once
  HERDR_STUB_FAIL="agent wait" dk-watch --once
  [ "$(grep -c '^notification show dkbo: login-qa blocked' "$HERDR_STUB_LOG")" -eq 1 ]
  [ "$(grep -c ' blocked login-qa$' "$d/process.md")" -eq 1 ]
  refute_grep -q '^delivered$' "$d/.blocked/login-qa"
  dk-watch --once                      # 領導終於閒下來
  grep -q '^agent prompt leader-login \[BLOCKED\] from dk-watch: login-qa' "$HERDR_STUB_LOG"
  grep -q '^delivered$' "$d/.blocked/login-qa"
}

@test "timeout: the kind goes down and is logged once even when the prompt never lands" {
  quota_screen; reviewer_row "$old"
  HERDR_STUB_FAIL="agent wait" dk-watch --once
  grep -q '^DK_KIND_DOWN="codex"$' "$d/.task.env"
  [ "$(grep -c ' timeout login-reviewer-b (quota?) → kind codex down$' "$d/process.md")" -eq 1 ]
  refute_grep -q '^delivered$' "$d/.blocked/login-reviewer-b.timeout"
  HERDR_STUB_FAIL="agent wait" dk-watch --once
  [ "$(grep -c '^notification show dkbo: login-reviewer-b timeout' "$HERDR_STUB_LOG")" -eq 1 ]
  [ "$(grep -c ' timeout login-reviewer-b (quota?) → kind codex down$' "$d/process.md")" -eq 1 ]
  dk-watch --once
  [ "$(grep -c '^agent prompt leader-login \[TIMEOUT\] from dk-watch: login-reviewer-b 逾時 (quota?)$' "$HERDR_STUB_LOG")" -eq 1 ]
  grep -q '^delivered$' "$d/.blocked/login-reviewer-b.timeout"
}

@test "--chores: an undelivered prompt retries and only logs the message once it lands" {
  blocked_chore; chore_rec chore-frontend-1 leader-login
  mkdir -p "$DK_ROOT/.sessions/chores.blocked"; echo 0 > "$DK_ROOT/.sessions/chores.blocked/chore-frontend-1"
  HERDR_STUB_FAIL="agent wait" dk-watch --chores --once
  refute_grep -q '^delivered$' "$DK_ROOT/.sessions/chores.blocked/chore-frontend-1"
  refute_grep -q 'chore-frontend-1' "$DK_ROOT/tasks/_chores/messages.log" 2>/dev/null
  dk-watch --chores --once
  [ "$(grep -c '^agent prompt leader-login \[BLOCKED\] from dk-watch: chore-frontend-1' "$HERDR_STUB_LOG")" -eq 1 ]
  [ "$(grep -c '^notification show dkbo: chore-frontend-1 blocked' "$HERDR_STUB_LOG")" -eq 1 ]
  [ "$(grep -c 'chore-frontend-1' "$DK_ROOT/tasks/_chores/messages.log")" -eq 1 ]
  grep -q '^delivered$' "$DK_ROOT/.sessions/chores.blocked/chore-frontend-1"
}

@test "整波逾時：超過 DK_WAVE_TIMEOUT_MIN 推一次 [TIMEOUT] wave 給領導" {
  echo 'DK_WAVE_TIMEOUT_MIN="30"' >> "$DK_ROOT/settings.env"
  sed -i 's/^DK_WAVE=.*/DK_WAVE="1"/' "$d/.task.env"
  sed -i "s/^DK_WAVE_STARTED=.*/DK_WAVE_STARTED=\"$(( $(date +%s) - 60 ))\"/" "$d/.task.env" 2>/dev/null || \
    echo "DK_WAVE_STARTED=\"$(( $(date +%s) - 60 ))\"" >> "$d/.task.env"
  dk-watch --once; refute_grep -q 'TIMEOUT. from dk-watch: wave' "$HERDR_STUB_LOG"   # 才過 1 分鐘
  sed -i "s/^DK_WAVE_STARTED=.*/DK_WAVE_STARTED=\"$(( $(date +%s) - 2000 ))\"/" "$d/.task.env"
  dk-watch --once; dk-watch --once
  [ "$(grep -c '^agent prompt leader-login \[TIMEOUT\] from dk-watch: wave 1 ' "$HERDR_STUB_LOG")" -eq 1 ]
  grep -q 'timeout wave 1' "$d/process.md"
}

@test "herdr agent list 失敗時留下痕跡，而不是讓守望靜靜變成 no-op" {
  # 0.1.5 的 CHANGELOG 自己點名過：herdr 呼叫的失敗是刻意吞掉的，換版時的表現不是報錯，
  # 而是 dk-watch 永遠偵測不到 blocked —— 整套安全網變成 no-op 而看起來一切正常
  HERDR_STUB_FAIL="agent list" run dk-watch --once
  [ "$status" -eq 0 ]                       # 仍然不崩、不擋住別的事
  grep -q 'herdr-degraded: agent list' "$d/process.md"
  [[ "$output" == *"降級"* ]]
}
@test "降級只記一次，不會每個 tick 洗版" {
  HERDR_STUB_FAIL="agent list" dk-watch --once 2>/dev/null || true
  HERDR_STUB_FAIL="agent list" dk-watch --once 2>/dev/null || true
  [ "$(grep -c 'herdr-degraded' "$d/process.md")" -le 2 ]   # 每個行程樹一次
}

# 下游專案 A 的 sw 任務：領導 pane 沒被註冊成 leader-<short>，守望的三個出口全部靜默失效 ——
# reviewer-b 逾時的 .timeout 標記躺在磁碟上沒有 delivered，領導是自己發現它沒動的。
@test "blocked notification falls back to the leader pane id when leader-<short> is gone" {
  mkdir -p "$d/.blocked"; echo 0 > "$d/.blocked/login-qa"
  HERDR_STUB_MISSING="leader-login" dk-watch --once
  grep -q '^agent prompt wB:p1 \[BLOCKED\] from dk-watch: login-qa 卡在審批$' "$HERDR_STUB_LOG"
  grep -q '^delivered$' "$d/.blocked/login-qa"
}
@test "reviewer timeout falls back to the leader pane id too" {
  quota_screen; reviewer_row "$old"
  HERDR_STUB_MISSING="leader-login" dk-watch --once
  grep -q '^agent prompt wB:p1 \[TIMEOUT\] from dk-watch: login-reviewer-b 逾時 (quota?)$' "$HERDR_STUB_LOG"
  grep -q '^delivered$' "$d/.blocked/login-reviewer-b.timeout"
}
@test "still leaves no delivered mark when the pane id is unreachable too" {
  mkdir -p "$d/.blocked"; echo 0 > "$d/.blocked/login-qa"
  HERDR_STUB_MISSING="leader-login wB:p1" dk-watch --once
  refute_grep -q '^delivered$' "$d/.blocked/login-qa"
}

@test "dev 波還沒全員完成就不推聚合" {
  dev_wave; printf 'status: done\n' > "$d/state/backend.md"
  run dk-watch --once; [ "$status" -eq 0 ]
  refute_grep '全員完成' "$HERDR_STUB_LOG"
  [ ! -f "$d/.blocked/wave-1.devdone" ]
}

@test "dev 全員完成推一則聚合 [DONE]，不等 qa" {
  dev_wave; all_dev_done; printf 'status: working\n' > "$d/state/qa.md"
  run dk-watch --once; [ "$status" -eq 0 ]
  grep -q '^agent prompt leader-login \[DONE\] from dk-watch: wave 1 dev 全員完成（2 位：backend, frontend）→ dk-review-pack 1$' "$HERDR_STUB_LOG"
  grep -q '^delivered$' "$d/.blocked/wave-1.devdone"
}

@test "型態「待命」的 dev 不算進聚合：其他 dev 交齊就推，訊息與 process 標出待命的人" {
  fixture_brief "$d"; dev_wave; printf 'status: done\n' > "$d/state/backend.md"; printf 'status: working\n' > "$d/state/frontend.md"
  sed -i 's/^| 1 | 實作 | qa | 驗 API | S | 全過 | |$/| 1 | 實作 | qa | 驗 API | S | 全過 | |\n| 1 | 待命 | frontend | 只修 qa 的 BUG | M | qa 的 BUG 全 FIXED | |/' "$d/brief.md"
  grep -q '^| 1 | 待命 | frontend |' "$d/brief.md"
  run dk-watch --once; [ "$status" -eq 0 ]
  grep -q '^agent prompt leader-login \[DONE\] from dk-watch: wave 1 dev 全員完成（1 位：backend；待命 frontend 不等）→ dk-review-pack 1$' "$HERDR_STUB_LOG"
  grep -q ' dev-done wave 1 (1: backend) standby: frontend$' "$d/process.md"
}
@test "聚合只推一次" {
  dev_wave; all_dev_done
  dk-watch --once; dk-watch --once
  [ "$(grep -c '全員完成' "$HERDR_STUB_LOG")" -eq 1 ]
}

@test "AC17 I1: 已交付的 dev --handoff 之後 dk-watch --once 不再推聚合" {
  dev_wave; all_dev_done
  dk-watch --once; grep -q '全員完成' "$HERDR_STUB_LOG"
  : > "$HERDR_STUB_LOG"
  dk-spawn backend --handoff "claude 修一次沒好，換 codex" --kind codex >/dev/null
  sed -i 's/"blocked"/"idle"/' "$HERDR_STUB_RESPONSES/agent_list.json"
  dk-watch --once
  refute_grep '全員完成' "$HERDR_STUB_LOG"
}

@test "聚合送不到時下一 tick 重試" {
  dev_wave; all_dev_done
  HERDR_STUB_FAIL="agent wait" dk-watch --once
  refute_grep '全員完成' "$HERDR_STUB_LOG"
  [ -f "$d/.blocked/wave-1.devdone" ]; refute_grep '^delivered$' "$d/.blocked/wave-1.devdone"
  dk-watch --once
  grep -q '全員完成' "$HERDR_STUB_LOG"; grep -q '^delivered$' "$d/.blocked/wave-1.devdone"
}

@test "沒有 dev 成員的波不推聚合" {
  dev_wave
  printf 'login-qa wC:p3 %s review 1 3\n' "$(date +%s)" > "$d/.panes"
  run dk-watch --once; [ "$status" -eq 0 ]
  refute_grep '全員完成' "$HERDR_STUB_LOG"
}

@test "沒有開著的波就不推聚合" {
  dev_wave; all_dev_done; sed -i 's/^DK_WAVE=.*/DK_WAVE=""/' "$d/.task.env"
  run dk-watch --once; [ "$status" -eq 0 ]
  refute_grep '全員完成' "$HERDR_STUB_LOG"
}

@test "被重新指派後，上一輪留下的 status: done 不再擋住逾時" {
  neutral_screen; reviewer_row "$(( old - 1500 ))"; printf 'status: done\n' > "$d/state/reviewer-b.md"
  dk-watch --once; refute_grep -q 'TIMEOUT' "$HERDR_STUB_LOG"     # 首輪交了，這時吵它才是錯的
  redispatched
  dk-watch --once
  grep -q '^agent prompt leader-login \[TIMEOUT\] from dk-watch: login-reviewer-b 逾時$' "$HERDR_STUB_LOG"
  grep -q ' timeout login-reviewer-b → kind codex down$' "$d/process.md"
}

@test "複看真的交了（state 被重寫）就不報逾時" {
  neutral_screen; reviewer_row "$(( old - 1500 ))"; printf 'status: done\n' > "$d/state/reviewer-b.md"
  redispatched
  printf 'status: done\nnotes: 第二輪也看完了\n' > "$d/state/reviewer-b.md"
  dk-watch --once
  refute_grep -q 'TIMEOUT' "$HERDR_STUB_LOG"
}

@test "沒被重新指派過的 reviewer：首輪的 done 照樣擋住逾時" {
  neutral_screen; reviewer_row "$old"; printf 'status: done\n' > "$d/state/reviewer-b.md"
  dk-watch --once
  refute_grep -q 'TIMEOUT' "$HERDR_STUB_LOG"
}

@test "上一輪的 .timeout 已 delivered，複看再卡住仍會重新報一次" {
  neutral_screen; reviewer_row "$(( old - 1500 ))"; printf 'status: done\n' > "$d/state/reviewer-b.md"
  mkdir -p "$d/.blocked"; printf 'notified\ntag=\ndelivered\n' > "$d/.blocked/login-reviewer-b.timeout"
  redispatched
  dk-watch --once
  grep -q '^agent prompt leader-login \[TIMEOUT\] from dk-watch: login-reviewer-b 逾時$' "$HERDR_STUB_LOG"
}

@test "開波空窗：上一波留下的 status: done 不算這一波的交付" {
  wave2_spawned
  run dk-watch --once; [ "$status" -eq 0 ]
  refute_grep '全員完成' "$HERDR_STUB_LOG"
  refute_grep ' dev-done wave 2' "$d/process.md"
  [ ! -f "$d/.blocked/wave-2.devdone" ]
}

@test "員工在這一波重寫 state 之後，聚合照常推一次且只推一次" {
  wave2_spawned
  dk-watch --once
  printf 'status: done\nwave: 2\nnotes: 波 2 做完了\n' > "$d/state/backend.md"
  dk-watch --once
  grep -q ' dev-done wave 2 (1: backend)$' "$d/process.md"
  grep -q '^delivered$' "$d/.blocked/wave-2.devdone"
  dk-watch --once
  [ "$(grep -c '全員完成' "$HERDR_STUB_LOG")" -eq 1 ]
}

@test "state 漏填 wave: 欄也認得出這一輪的交付" {
  wave2_spawned
  printf 'status: done\nnotes: 交了，但忘了填 wave 欄\n' > "$d/state/backend.md"
  dk-watch --once
  grep -q '全員完成' "$HERDR_STUB_LOG"
}

@test "resume_unchanged_stays_done: 重派不把已認定的完成打回未完成" {
  printf 'status: done\nwave: 1\n' > "$d/state/backend.md"
  printf 'status: done\nwave: 1\n' > "$d/state/frontend.md"
  sed -i 's/^DK_WAVE=.*/DK_WAVE="2"/' "$d/.task.env"
  : > "$d/.panes"
  dk-spawn backend >/dev/null; dk-spawn frontend >/dev/null
  sed -i 's/"blocked"/"idle"/' "$HERDR_STUB_RESPONSES/agent_list.json"
  printf 'status: done\nwave: 2\n' > "$d/state/backend.md"   # backend 交了波 2
  dk-watch --once; refute_grep '全員完成' "$HERDR_STUB_LOG"   # frontend 還沒，不該推
  dk-spawn backend --resume >/dev/null                        # 重派；它的 state 從此不再變動
  printf 'status: done\nwave: 2\n' > "$d/state/frontend.md"
  dk-watch --once
  grep -q '全員完成' "$HERDR_STUB_LOG"
}

# --- latch 只豁免「內容與快照相同」，不豁免 status: done 本身 -----------------
# reviewer-a Important 1：dev_delivered() 原本是 `[ -f "$latch" ] && return 0`，一旦某位 dev
# 交過一次，latch 落下之後不論它的 state 變成什麼都算「已交付」。A 交件 → qa 退件 A 改回
# working → B 才交齊，這樣也會被判成全員完成 —— 跟 BACKLOG 那條開波空窗的洞同一個症狀，
# 只是觸發條件換成「qa 退件」。

@test "latch 落下後被退回 working，不再算已交付；同波夥伴交齊也不推聚合" {
  printf 'status: done\nwave: 1\n' > "$d/state/backend.md"
  printf 'status: done\nwave: 1\n' > "$d/state/frontend.md"
  sed -i 's/^DK_WAVE=.*/DK_WAVE="2"/' "$d/.task.env"
  : > "$d/.panes"
  dk-spawn backend >/dev/null; dk-spawn frontend >/dev/null
  sed -i 's/"blocked"/"idle"/' "$HERDR_STUB_RESPONSES/agent_list.json"
  printf 'status: done\nwave: 2\n' > "$d/state/backend.md"   # A 交件，latch 落下
  dk-watch --once; refute_grep '全員完成' "$HERDR_STUB_LOG"
  printf 'status: working\nwave: 2\n' > "$d/state/backend.md"   # qa 退件，A 改回 working
  printf 'status: done\nwave: 2\n' > "$d/state/frontend.md"     # B 交齊
  dk-watch --once
  refute_grep '全員完成' "$HERDR_STUB_LOG"
  refute_grep ' dev-done wave 2' "$d/process.md"
  [ ! -f "$d/.blocked/wave-2.devdone" ]
  printf 'status: done\nwave: 2\n' > "$d/state/backend.md"     # A 再改回 done 才推
  dk-watch --once
  grep -q '全員完成' "$HERDR_STUB_LOG"
}

# --- 逾時訊息的 (quota?) 標記走該 kind 的額度式子，不再自己寫一條寬鬆的 ---------
# dk-watch 原本另寫 'rate limit|quota|429|usage limit'：裸 quota 讓 agy 的啟動橫幅
# `bal@host (Antigravity Starter Quota)` 被標成疑似撞額度，領導會去換 kind 而不是去看它為什麼卡住。

@test "逾時標記：agy 的啟動橫幅不算額度" {
  echo '{"result":{"read":{"text":"bal@host (Antigravity Starter Quota)\nthinking..."}}}' > "$HERDR_STUB_RESPONSES/agent_read.json"
  printf 'login-reviewer-b wC:p4 %s review 1 3\n' "$old" >> "$d/.panes"
  echo "2026-09-10T10:00 spawn login-reviewer-b (agy M) override-kind isolated" >> "$d/process.md"
  dk-watch --once
  grep -q '^agent prompt leader-login \[TIMEOUT\] from dk-watch: login-reviewer-b 逾時$' "$HERDR_STUB_LOG"
  refute_grep 'quota?' "$HERDR_STUB_LOG"
  refute_grep 'LIMIT' "$HERDR_STUB_LOG"
}

@test "逾時標記：agy 真的耗盡時仍標 (quota?)" {
  echo '{"result":{"read":{"text":"Individual quota reached, Resets in 102h11m1s"}}}' > "$HERDR_STUB_RESPONSES/agent_read.json"
  printf 'login-reviewer-b wC:p4 %s review 1 3\n' "$old" >> "$d/.panes"
  echo "2026-09-10T10:00 spawn login-reviewer-b (agy M) override-kind isolated" >> "$d/process.md"
  dk-watch --once
  grep -q '\[LIMIT\] from dk-watch: login-reviewer-b 撞額度' "$HERDR_STUB_LOG"
  # reviewer-a Minor 1：AC8 改動的 dk-watch:212 只有反向（不該標）被守著，正向拿掉整行也不會紅。
  grep -q '\[TIMEOUT\] from dk-watch: login-reviewer-b 逾時 (quota?)' "$HERDR_STUB_LOG"
}

# --- AC5: [LIMIT] 留證據，輪詢路徑 ---
@test "AC5: 輪詢路徑撞額度時 .limit 檔留下 hit: 行，訊息尾端附第一條" {
  screen "Individual quota reached, Resets in 102h11m1s"
  set_status login-frontend idle
  dk-watch --once
  grep -q '^hit: Individual quota reached, Resets in 102h11m1s$' "$d/.blocked/login-frontend.limit"
  grep -q '\[LIMIT\] from dk-watch: login-frontend 撞額度 — Individual quota reached, Resets in 102h11m1s' "$HERDR_STUB_LOG"
}

@test "AC18: 中文命中行（>160 bytes）截斷不切半個字元，hit: 與訊息皆合法 UTF-8" {
  # 前綴刻意用兩個空白，讓位元組 160 那一刀落在某個中文字的中間（byte 對齊測過會切壞）
  zh=$(printf '額度已用盡，撞到使用上限了，這一行含中文字元一定超過一百六十個位元組%.0s' 1 2 3)
  screen "usage limit:  $zh"
  set_status login-frontend idle
  dk-watch --once
  hl=$(grep '^hit: ' "$d/.blocked/login-frontend.limit" | head -1)
  [ -n "$hl" ]   # 用 read 逐行取出 hits 時，含半個 UTF-8 字元的行會被 bash 的 read 整行吞掉
  grep -q '^agent prompt leader-login \[LIMIT\] from dk-watch: login-frontend .* — ' "$HERDR_STUB_LOG"
  refute_grep 'not valid UTF-8' "$HERDR_STUB_LOG"
  msg=$(grep -o '\[LIMIT\] from dk-watch: login-frontend.*' "$HERDR_STUB_LOG" | head -1)
  [ "${#msg}" -le 200 ]
  [ "${#hl}" -le 165 ]
}
@test "AC18: dk-watch 在 LC_ALL=C 下啟動時，中文命中行照樣不切半個字元" {
  zh=$(printf '額度已用盡，撞到使用上限了，這一行含中文字元一定超過一百六十個位元組%.0s' 1 2 3)
  screen "usage limit:  $zh"
  set_status login-frontend idle
  LC_ALL=C dk-watch --once
  refute_grep 'not valid UTF-8' "$HERDR_STUB_LOG"
  hl=$(grep '^hit: ' "$d/.blocked/login-frontend.limit" | head -1)
  [ -n "$hl" ]
  grep -q '^agent prompt leader-login \[LIMIT\] from dk-watch: login-frontend .* — ' "$HERDR_STUB_LOG"
}
@test "AC5: 三個上限——hit: 最多 5 行、每行截 160 字、[LIMIT] 訊息 ≤200 字" {
  long=$(printf 'usage limit padding %.0s' $(seq 1 20))   # 遠超過 160 字
  txt=""
  for i in 1 2 3 4 5 6 7; do txt="$txt$long line$i\n"; done
  screen "$txt"
  set_status login-frontend idle
  dk-watch --once
  [ "$(grep -c '^hit: ' "$d/.blocked/login-frontend.limit")" -eq 5 ]
  while IFS= read -r hl; do [ "${#hl}" -le 165 ]; done < <(grep '^hit: ' "$d/.blocked/login-frontend.limit")
  msg=$(grep -o '\[LIMIT\] from dk-watch: login-frontend.*' "$HERDR_STUB_LOG" | head -1)
  [ "${#msg}" -le 200 ]
}
