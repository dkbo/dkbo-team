load ../helpers
setup() { setup_project; d=$(fixture_task login 使用者登入); printf 'login-frontend wC:p2\nlogin-qa wC:p3\n' > "$d/.panes"; export DK_TASK_DIR="$d"; }
teardown() { teardown_project; }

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
wpid() { sed -n 's/^DK_WATCH_PID="\([0-9]*\)"$/\1/p' "$d/.task.env"; }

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

# --- AC1/AC2/AC3: agent_status 前提 —— working 時不做畫面判定，狀態未知時照舊判定 ---
# 下游專案 A 的 highfix 任務誤判的根因：正在工作時畫面上的字（自己寫的測試字串、殘留輸出）被
# 當成撞額度或卡審批。agent_status 是比畫面更可信的第一訊號，working 就不必看畫面。

screen() { printf '{"id":"cli:agent:read","result":{"read":{"text":"%s"}}}\n' "$1" > "$HERDR_STUB_RESPONSES/agent_read.json"; }
set_status() { # AGENT STATUS — 改 agent_list.json 裡單一 agent 的 agent_status
  sed -i "s/\"name\":\"$1\",\"agent_status\":\"[a-z]*\"/\"name\":\"$1\",\"agent_status\":\"$2\"/" "$HERDR_STUB_RESPONSES/agent_list.json"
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

chore_rec() { # $1=agent [$2=leader] — 一個執行記錄檔，不跑 dk-chore
  mkdir -p "$DK_ROOT/.sessions/chores" "$DK_ROOT/tasks/_chores"
  { echo "file=$DK_ROOT/tasks/_chores/2026-09-10-$1.md"
    echo "instr=翻譯 README"; echo "branch=-"; echo "workspace=-"; echo "pane=wC:p3"
    echo "leader=${2:-}"
  } > "$DK_ROOT/.sessions/chores/$1"
}
blocked_chore() { sed -i 's/login-qa/chore-frontend-1/' "$HERDR_STUB_RESPONSES/agent_list.json"; }
cmark="$DK_ROOT/.sessions/chores.blocked"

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

old=$(( $(date +%s) - 1500 ))   # 25 minutes ago
quota_screen() { echo '{"result":{"read":{"text":"You have hit your usage limit. Rate limit reached."}}}' > "$HERDR_STUB_RESPONSES/agent_read.json"; }
reviewer_row() { printf 'login-reviewer-b wC:p4 %s review 1 3\n' "$1" >> "$d/.panes"; echo "2026-09-10T10:00 spawn login-reviewer-b (codex M) override-kind isolated" >> "$d/process.md"; }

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

# --- dev 波聚合：全員完成才推一則，取代員工逐筆的 [DONE] ---

dev_wave() {   # 兩個 dev、一個 qa，波 1 開著；全員 idle、畫面乾淨
  local now; now=$(date +%s)
  printf 'login-backend wC:p2 %s dev 1 1\nlogin-frontend wC:p5 %s dev 1 2\nlogin-qa wC:p3 %s review 1 3\n' \
    "$now" "$now" "$now" > "$d/.panes"
  sed -i 's/"blocked"/"idle"/' "$HERDR_STUB_RESPONSES/agent_list.json"
  sed -i 's/^DK_WAVE=.*/DK_WAVE="1"/' "$d/.task.env"
}
all_dev_done() { printf 'status: done\n' > "$d/state/backend.md"; printf 'status: done\n' > "$d/state/frontend.md"; }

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

# --- 複看：第一輪留下的 status: done 不該讓第二輪永久靜默（BACKLOG 2026-09-14） ---
# 實跑形狀：reviewer 交完首輪 → 領導派複看 → 它卡住沒動 → 逾時分支看到上一輪的 done 就 continue，
# 三個出口（熔斷、桌面通知、送領導的 [TIMEOUT]）全程空轉。

neutral_screen() { echo '{"result":{"read":{"text":"thinking..."}}}' > "$HERDR_STUB_RESPONSES/agent_read.json"; }
redispatched() { # 領導派了複看，然後過了 25 分鐘
  DK_MSG_BG=1 dk-msg login-reviewer-b "[TASK] 複看第二輪" >/dev/null
  sed -i "s/^login-reviewer-b wC:p4 [0-9]*/login-reviewer-b wC:p4 $old/" "$d/.panes"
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

# --- 開波空窗的假聚合（BACKLOG 2026-09-19，flowgap 波 3／4 實測兩次）---
# state 檔跨波共用而 `.devdone` 標記逐波：波 N 的 `status: done` 還躺在檔裡，領導 dk-wave-open N+1
# 並 dk-spawn 之後、員工尚未動筆之前，守望就把「dev 全員完成」推了出去。誤發之後標記寫成
# delivered，真正完成時永遠不再通知 —— 既靜默放行空波，也讓真交付靜默。
# 判準不能是 state 的 `wave:` 欄（員工漏填就永遠不通知，比誤報更糟），所以沿用 0.8.0 reviewer
# 那套：dk-spawn 當下存 state 內容的 cksum，內容變過才是這一輪的交付。

wave2_spawned() { # 上一波留下 status: done，波 2 開著，員工剛被 spawn、還沒動筆
  printf 'status: done\nwave: 1\n' > "$d/state/backend.md"
  sed -i 's/^DK_WAVE=.*/DK_WAVE="2"/' "$d/.task.env"
  : > "$d/.panes"
  dk-spawn backend >/dev/null
  sed -i 's/"blocked"/"idle"/' "$HERDR_STUB_RESPONSES/agent_list.json"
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

# --- 0.16.0 AC1（#16）：工作中的 reviewer 逾時不熔斷 ------------------------------
# 逾時的原意是「掛了」；agent_status 明說 working 的 reviewer 是在寫長報告，熔斷它等於
# 把唯一還能用的 kind 也關掉。只提醒一次，等它不再 working 且仍未交才走既有熔斷。

list_agent() { # AGENT STATUS — 把 agent 加進（或改寫）假 herdr 的 agent list
  local f="$HERDR_STUB_RESPONSES/agent_list.json"
  jq --arg n "$1" --arg s "$2" '.result.agents = ([.result.agents[] | select(.name != $n)] + [{"agent":"claude","name":$n,"agent_status":$s,"pane_id":"wC:p9"}])' \
    "$f" > "$f.tmp" && mv "$f.tmp" "$f"
}
working_msg='\[TIMEOUT\] from dk-watch: login-reviewer-b 逾時但仍在工作（未熔斷）'

@test "AC1: working 的 reviewer 逾時只提醒一次，不熔斷任何一層" {
  neutral_screen; reviewer_row "$old"; list_agent login-reviewer-b working
  dk-watch --once; dk-watch --once
  [ "$(grep -c "^agent prompt leader-login $working_msg\$" "$HERDR_STUB_LOG")" -eq 1 ]
  [ "$(grep -c ' timeout login-reviewer-b working (no kind down)$' "$d/process.md")" -eq 1 ]
  grep -q '^DK_KIND_DOWN=""$' "$d/.task.env"
  [ ! -f "$DK_ROOT/.sessions/kinds-down" ]
  refute_grep 'timeout login-reviewer-b.*kind.*down$' "$d/process.md"
  refute_grep 'notification show dkbo: login-reviewer-b timeout' "$HERDR_STUB_LOG"
}
@test "AC1: 之後轉 idle 且仍未交，照常走逾時熔斷" {
  neutral_screen; reviewer_row "$old"; list_agent login-reviewer-b working
  dk-watch --once
  list_agent login-reviewer-b idle
  dk-watch --once
  grep -q '^agent prompt leader-login \[TIMEOUT\] from dk-watch: login-reviewer-b 逾時$' "$HERDR_STUB_LOG"
  grep -q ' timeout login-reviewer-b → kind codex down$' "$d/process.md"
  grep -q '^DK_KIND_DOWN="codex"$' "$d/.task.env"
}
@test "AC1: agent_status 拿不到（不在名單）照既有逾時熔斷" {
  neutral_screen; reviewer_row "$old"
  dk-watch --once
  refute_grep "$working_msg" "$HERDR_STUB_LOG"
  grep -q ' timeout login-reviewer-b → kind codex down$' "$d/process.md"
  grep -q '^DK_KIND_DOWN="codex"$' "$d/.task.env"
}

# --- 0.16.0 AC2（#10）：dev／qa 閒置逾時 -------------------------------------------
# idle／done 卻沒交的 dev 與 qa 原本沒有任何出口：它們不在 reviewer 逾時的名單裡，
# 整波逾時又要等到 DK_WAVE_TIMEOUT_MIN。只提醒、永不熔斷 kind。

idle_wave() { # backend(dev)、qa(review) 都 idle，pane 時間戳都是 25 分鐘前
  printf 'login-backend wC:p2 %s dev 1 1\nlogin-qa wC:p3 %s review 1 2\n' "$old" "$old" > "$d/.panes"
  sed -i 's/^DK_WAVE=.*/DK_WAVE="1"/' "$d/.task.env"
  neutral_screen; list_agent login-backend idle; list_agent login-qa idle
}
idle_msg() { echo "^agent prompt leader-login \\[TIMEOUT\\] from dk-watch: $1 閒置 $2 分鐘未交（state 不是這一輪的 done）\$"; }

@test "AC2: dev 閒置超過門檻未交 → 推一次、記 process、不熔斷" {
  idle_wave
  dk-watch --once; dk-watch --once
  [ "$(grep -c "$(idle_msg login-backend 25)" "$HERDR_STUB_LOG")" -eq 1 ]
  [ "$(grep -c ' idle login-backend 25min$' "$d/process.md")" -eq 1 ]
  grep -q "^$old\$" "$d/.blocked/login-backend.idle"
  grep -q '^DK_KIND_DOWN=""$' "$d/.task.env"; [ ! -f "$DK_ROOT/.sessions/kinds-down" ]
}
@test "型態「待命」的 dev 閒著等 qa 不推閒置提醒（對照上一條：同樣條件的實作 dev 會推）" {
  fixture_brief "$d"; sed -i 's/^| 1 | 實作 | backend | POST \/login |/| 1 | 待命 | backend | POST \/login |/' "$d/brief.md"
  grep -q '^| 1 | 待命 | backend |' "$d/brief.md"
  idle_wave
  dk-watch --once
  refute_grep 'login-backend 閒置' "$HERDR_STUB_LOG"; refute_grep -q ' idle login-backend' "$d/process.md"
}
@test "AC2: dev 還沒全員完成時 qa 閒置超過門檻不推" {
  idle_wave
  dk-watch --once
  refute_grep 'login-qa 閒置' "$HERDR_STUB_LOG"
  [ ! -f "$d/.blocked/login-qa.idle" ]
}
@test "AC2: 聚合建立時記 at=，qa 的計時從聚合起算" {
  idle_wave; printf 'status: done\n' > "$d/state/backend.md"
  dk-watch --once
  grep -q '全員完成' "$HERDR_STUB_LOG"
  grep -q "^at=[0-9][0-9]*\$" "$d/.blocked/wave-1.devdone"
  refute_grep 'login-qa 閒置' "$HERDR_STUB_LOG"            # 剛聚合，qa 還沒閒置夠久
  sed -i "s/^at=.*/at=$(( old + 60 ))/" "$d/.blocked/wave-1.devdone"   # 聚合是 24 分鐘前
  dk-watch --once
  grep -q "$(idle_msg login-qa 24)" "$HERDR_STUB_LOG"
  grep -q ' idle login-qa 24min$' "$d/process.md"
}
@test "AC2: 同一 epoch 只推一次；重新指派（epoch 變了）自動重新武裝" {
  idle_wave
  dk-watch --once; dk-watch --once
  [ "$(grep -c 'login-backend 閒置' "$HERDR_STUB_LOG")" -eq 1 ]
  old2=$(( old + 120 ))
  sed -i "s/^login-backend wC:p2 [0-9]*/login-backend wC:p2 $old2/" "$d/.panes"
  dk-watch --once
  [ "$(grep -c 'login-backend 閒置' "$HERDR_STUB_LOG")" -eq 2 ]
  grep -q "$(idle_msg login-backend 23)" "$HERDR_STUB_LOG"
  grep -q "^$old2\$" "$d/.blocked/login-backend.idle"
}
@test "AC2: working、blocked、已交的 dev 與 reviewer 都不走閒置逾時" {
  idle_wave; list_agent login-backend working; list_agent login-qa blocked
  dk-watch --once
  refute_grep '閒置' "$HERDR_STUB_LOG"
  list_agent login-backend idle; printf 'status: done\n' > "$d/state/backend.md"
  dk-watch --once
  refute_grep 'login-backend 閒置' "$HERDR_STUB_LOG"
  : > "$d/.panes"; reviewer_row "$old"; list_agent login-reviewer-b idle
  dk-watch --once
  refute_grep '閒置' "$HERDR_STUB_LOG"
}
@test "AC2: 失敗送不到時下一 tick 重試，process 只記一次" {
  idle_wave
  HERDR_STUB_FAIL="agent wait" dk-watch --once
  refute_grep 'login-backend 閒置' "$HERDR_STUB_LOG"
  refute_grep '^delivered$' "$d/.blocked/login-backend.idle"
  dk-watch --once
  grep -q "$(idle_msg login-backend 25)" "$HERDR_STUB_LOG"
  [ "$(grep -c ' idle login-backend 25min$' "$d/process.md")" -eq 1 ]
}

# --- AC5（rest）：守望程序靜默死亡 —— setsid、watch.log、遺言與 --ensure 串行化 ---
wlog() { echo "$DK_ROOT/.sessions/$(basename "$d").watch.log"; }
ensured_pid() { printf '%s\n' "$1" | sed -n 's/^watch: restarted (pid \([0-9]*\))$/\1/p'; }
# fork 之後、exec 之前 args 仍是父行程；輪詢 2 秒等它變成 dk-watch 本身，不寫成「啟動後立刻 alive」
args_end_within() { # PID SUFFIX
  local i; for i in $(seq 1 20); do ps -p "$1" -o args= 2>/dev/null | grep -q -- "$2\$" && return 0; sleep 0.1; done
  echo "args_end_within: pid $1 的 args 不是以 '$2' 結尾: $(ps -p "$1" -o args= 2>/dev/null)" >&2; return 1
}
wait_line() { # FILE ERE [TENTHS] — 等某一行出現（預設 3 秒）
  local i; for i in $(seq 1 "${3:-30}"); do grep -Eq -- "$2" "$1" 2>/dev/null && return 0; sleep 0.1; done
  echo "wait_line: $1 裡等不到 /$2/: $(cat "$1" 2>/dev/null)" >&2; return 1
}
kill_watchers() { pkill -f "$PROJECT/.dkbo/bin/dk-watch" 2>/dev/null || true; }

@test "AC5: --ensure 印出的 pid 在 2 秒內成為 dk-watch 本身，再 ensure 印 running 同一個 pid" {
  unset DK_NO_WATCH
  run dk-watch --ensure; [ "$status" -eq 0 ]
  pid=$(ensured_pid "$output"); [[ "$pid" =~ ^[0-9]+$ ]]; [ "$pid" = "$(wpid)" ]
  args_end_within "$pid" 'dk-watch'
  run dk-watch --ensure; [ "$status" -eq 0 ]; [[ "$output" == *"watch: running (pid $pid)"* ]]
  kill_watchers
}
@test "AC5: 背景守望啟動時在 .sessions/<任務>.watch.log 寫 start 行" {
  unset DK_NO_WATCH
  run dk-watch --ensure; [ "$status" -eq 0 ]; pid=$(ensured_pid "$output")
  wait_line "$(wlog)" "^[0-9T:-]+ start poll pid $pid\$"
  kill_watchers
}
@test "AC5: TERM 寫 signal 與 exit 兩行後結束" {
  dk-watch --interval 1 </dev/null >/dev/null 2>&1 3>&- & p=$!
  wait_line "$(wlog)" "^[0-9T:-]+ start poll pid $p\$"
  kill -TERM "$p"
  wait_line "$(wlog)" "^[0-9T:-]+ exit poll pid $p rc=[0-9]+\$" 40
  grep -Eq "^[0-9T:-]+ signal TERM poll pid $p\$" "$(wlog)"
  for _ in $(seq 1 20); do kill -0 "$p" 2>/dev/null || break; sleep 0.1; done
  refute kill -0 "$p" 2>/dev/null
}
@test "AC5: HUP 只寫 signal 行，行程照跑（nohup 語意）" {
  dk-watch --interval 1 </dev/null >/dev/null 2>&1 3>&- & p=$!
  wait_line "$(wlog)" "^[0-9T:-]+ start poll pid $p\$"
  kill -HUP "$p"
  wait_line "$(wlog)" "^[0-9T:-]+ signal HUP poll pid $p\$" 40
  sleep 1.5
  kill -0 "$p"
  refute_grep -E "exit poll pid $p " "$(wlog)"
  kill -TERM "$p" 2>/dev/null || true
}
@test "AC5: --ensure 遇到死 pid 先記 watch died 帶該 pid 最後一行，不吃到前綴相同的 pid" {
  unset DK_NO_WATCH
  sh -c 'exit 0' & dead=$!; wait "$dead" 2>/dev/null || true
  sed -i "s/^DK_WATCH_PID=.*/DK_WATCH_PID=\"$dead\"/" "$d/.task.env"
  mkdir -p "$DK_ROOT/.sessions"
  { echo "2026-09-24T09:00 start poll pid $dead"
    echo "2026-09-24T09:05 exit poll pid $dead rc=1"
    echo "2026-09-24T09:06 start poll pid ${dead}7"
    echo "2026-09-24T09:07 signal TERM poll pid ${dead}7"; } > "$(wlog)"
  run dk-watch --ensure; [ "$status" -eq 0 ]
  grep -q "watch died: poll pid $dead last: 2026-09-24T09:05 exit poll pid $dead rc=1\$" "$d/process.md"
  [ "$(grep -n 'watch died' "$d/process.md" | cut -d: -f1)" -lt "$(grep -n 'watch restarted' "$d/process.md" | cut -d: -f1)" ]
  kill_watchers
}
@test "AC5: watch died 在 log 裡找不到該 pid 就寫 no log；pid 空白不記" {
  unset DK_NO_WATCH
  run dk-watch --ensure; [ "$status" -eq 0 ]
  refute_grep 'watch died' "$d/process.md"
  kill_watchers
  sh -c 'exit 0' & dead=$!; wait "$dead" 2>/dev/null || true
  sed -i "s/^DK_WATCH_PID=.*/DK_WATCH_PID=\"$dead\"/" "$d/.task.env"
  run dk-watch --ensure; [ "$status" -eq 0 ]
  grep -q "watch died: poll pid $dead last: no log\$" "$d/process.md"
  kill_watchers
}
@test "AC5: 守望已死時並行兩個 --ensure，只起一隻、process 只一行 watch restarted" {
  unset DK_NO_WATCH
  sh -c 'exit 0' & dead=$!; wait "$dead" 2>/dev/null || true
  sed -i "s/^DK_WATCH_PID=.*/DK_WATCH_PID=\"$dead\"/" "$d/.task.env"
  dk-watch --ensure >/dev/null 2>&1 3>&- & a=$!
  dk-watch --ensure >/dev/null 2>&1 3>&- & b=$!
  wait "$a"; wait "$b"
  sleep 0.5
  n=$(ps -eo args= | grep -c -- "$PROJECT/.dkbo/bin/dk-watch\$" || true)
  [ "$n" -eq 1 ] || { ps -eo pid=,args= | grep -- "$PROJECT/.dkbo/bin/dk-watch" >&2; false; }
  [ "$(grep -c 'watch restarted' "$d/process.md")" -eq 1 ]
  kill_watchers
}
@test "AC5: --chores --ensure 起的守望寫 start chores 行進 chores.watch.log" {
  unset DK_NO_WATCH; chore_rec chore-frontend-1 leader-login
  run dk-watch --chores --ensure; [ "$status" -eq 0 ]
  pid=$(cat "$DK_ROOT/.sessions/chores.watch.pid")
  wait_line "$DK_ROOT/.sessions/chores.watch.log" "^[0-9T:-]+ start chores pid $pid\$"
  kill_watchers
}
@test "AC5: --ensure 起的守望收到 INT 寫 signal 與 exit 行後結束（需要 env --default-signal）" {
  env --default-signal=INT true 2>/dev/null || skip "env 不支援 --default-signal（非 GNU coreutils ≥8.31）"
  unset DK_NO_WATCH
  run dk-watch --ensure; [ "$status" -eq 0 ]; pid=$(ensured_pid "$output")
  wait_line "$(wlog)" "^[0-9T:-]+ start poll pid $pid\$"
  kill -INT "$pid"
  wait_line "$(wlog)" "^[0-9T:-]+ exit poll pid $pid rc=[0-9]+\$" 40
  grep -Eq "^[0-9T:-]+ signal INT poll pid $pid\$" "$(wlog)"
  kill_watchers
}
@test "AC5: 呼叫者是 nohup 起的（dk-msg 背景那一份），叫回的守望收到 HUP 仍記 signal 行、照跑" {
  command -v setsid >/dev/null 2>&1 || skip "沒有 setsid"
  env --default-signal=INT true 2>/dev/null || skip "env 不支援 --default-signal"
  unset DK_NO_WATCH
  nohup dk-watch --ensure </dev/null >"$PROJECT/ensure.out" 2>&1 3>&-; pid=$(ensured_pid "$(cat "$PROJECT/ensure.out")")
  wait_line "$(wlog)" "^[0-9T:-]+ start poll pid $pid\$"
  kill -HUP "$pid"
  wait_line "$(wlog)" "^[0-9T:-]+ signal HUP poll pid $pid\$" 40
  kill -0 "$pid"
  kill_watchers
}

# --- AC6：claude 員工的審批寬限（KIND_BLOCK_GRACE_SEC）---
# 寬限變數寫在夾具自己的 kinds/claude.sh，不依賴 backend-wire 先交件；時間靠改標記裡的時間戳，不 sleep。
as_claude() { # AGENT — 把 AGENT 在 process.md 登記成 claude，並讓夾具的 claude kind 有 150 秒寬限
  echo "2026-09-10T10:00 spawn $1 (claude M)" >> "$d/process.md"
  printf '\nKIND_BLOCK_GRACE_SEC=150\n' >> "$DK_ROOT/kinds/claude.sh"
}
aged() { echo $(( $(date +%s) - $1 )); } # 距今 N 秒前的 epoch

@test "AC6: claude 員工寬限內不通知（herdr blocked 那條路，已過 DK_BLOCK_SEC 仍不通知）" {
  as_claude login-qa; screen 'thinking...'
  mkdir -p "$d/.blocked"; aged 100 > "$d/.blocked/login-qa"
  dk-watch --once; dk-watch --once
  [ -f "$d/.blocked/login-qa" ]
  refute_grep '^notification show' "$HERDR_STUB_LOG"
  refute_grep '\[BLOCKED\]' "$HERDR_STUB_LOG"
  refute_grep 'blocked login-qa' "$d/process.md"
}
@test "AC6: claude 員工寬限內不通知（畫面審批那條路）；第一次看到只記標記" {
  as_claude login-qa; screen 'Do you want to proceed?\n❯ 1. Yes'
  dk-watch --once
  [ -f "$d/.blocked/login-qa" ]
  refute_grep '^notification show' "$HERDR_STUB_LOG"
  refute_grep '\[BLOCKED\]' "$HERDR_STUB_LOG"
  refute_grep 'blocked login-qa' "$d/process.md"
  aged 100 > "$d/.blocked/login-qa"; dk-watch --once
  refute_grep '\[BLOCKED\]' "$HERDR_STUB_LOG"
}
@test "AC6: 寬限內畫面恢復：刪標記、process 記 block self-cleared、不通知" {
  as_claude login-qa; screen 'thinking...'
  mkdir -p "$d/.blocked"; aged 20 > "$d/.blocked/login-qa"
  set_status login-qa idle
  dk-watch --once
  [ ! -f "$d/.blocked/login-qa" ]
  grep -Eq ' block self-cleared login-qa (19|2[0-9])s$' "$d/process.md"
  refute_grep '\[BLOCKED\]' "$HERDR_STUB_LOG"
}
@test "AC6: 超過寬限通知恰好一次，訊息開頭不變並補已等秒數（herdr blocked 那條路）" {
  as_claude login-qa; screen 'thinking...'
  mkdir -p "$d/.blocked"; aged 200 > "$d/.blocked/login-qa"
  dk-watch --once; dk-watch --once
  [ "$(grep -c '^notification show dkbo: login-qa blocked' "$HERDR_STUB_LOG")" -eq 1 ]
  [ "$(grep -c '^agent prompt leader-login \[BLOCKED\] from dk-watch: login-qa 卡在審批' "$HERDR_STUB_LOG")" -eq 1 ]
  grep -Eq '卡在審批（已等 [0-9]+ 秒未自解）' "$HERDR_STUB_LOG"
  [ "$(grep -c ' blocked login-qa$' "$d/process.md")" -eq 1 ]
  refute_grep 'block self-cleared' "$d/process.md"
}
@test "AC6: 超過寬限通知恰好一次（畫面審批那條路）" {
  as_claude login-qa; screen 'Do you want to proceed?\n❯ 1. Yes'
  mkdir -p "$d/.blocked"; aged 200 > "$d/.blocked/login-qa"
  dk-watch --once; dk-watch --once
  [ "$(grep -c '^notification show dkbo: login-qa blocked' "$HERDR_STUB_LOG")" -eq 1 ]
  [ "$(grep -c '^agent prompt leader-login \[BLOCKED\] from dk-watch: login-qa' "$HERDR_STUB_LOG")" -eq 1 ]
}
@test "AC6: 通知之後才恢復不算自解（領導已經收到 [BLOCKED]）" {
  as_claude login-qa; screen 'thinking...'
  mkdir -p "$d/.blocked"; aged 200 > "$d/.blocked/login-qa"
  dk-watch --once
  set_status login-qa idle; dk-watch --once
  [ ! -f "$d/.blocked/login-qa" ]
  refute_grep 'block self-cleared' "$d/process.md"
}
@test "AC6: codex 員工照舊當場通知，沒有寬限" {
  echo "2026-09-10T10:00 spawn login-qa (codex M)" >> "$d/process.md"
  printf '\nKIND_BLOCK_GRACE_SEC=150\n' >> "$DK_ROOT/kinds/claude.sh"   # 只有 claude 有；codex 沒設
  screen 'Allow command?'
  dk-watch --once
  grep -q '^notification show dkbo: login-qa blocked' "$HERDR_STUB_LOG"
  grep -q '^agent prompt leader-login \[BLOCKED\] from dk-watch: login-qa 卡在審批$' "$HERDR_STUB_LOG"
  refute_grep 'block self-cleared' "$d/process.md"
}
@test "AC6: 沒有 spawn 紀錄（kind 不明）視為寬限 0，行為與既有一致" {
  printf '\nKIND_BLOCK_GRACE_SEC=150\n' >> "$DK_ROOT/kinds/claude.sh"
  screen 'thinking...'
  mkdir -p "$d/.blocked"; echo 0 > "$d/.blocked/login-qa"
  dk-watch --once
  grep -q '^agent prompt leader-login \[BLOCKED\] from dk-watch: login-qa 卡在審批$' "$HERDR_STUB_LOG"
}

cm() { echo "$DK_ROOT/.sessions/chores.blocked"; }   # 檔頭的 cmark 在載入時展開，DK_ROOT 還沒設
# 雜務：kind 取自 .sessions/chores/<agent> 的 kind= 行，自解那行寫進 tasks/_chores/messages.log
@test "AC6 --chores: claude 雜務員工寬限內不通知、不寫 messages.log" {
  blocked_chore; chore_rec chore-frontend-1 leader-login; echo kind=claude >> "$DK_ROOT/.sessions/chores/chore-frontend-1"
  printf '\nKIND_BLOCK_GRACE_SEC=150\n' >> "$DK_ROOT/kinds/claude.sh"
  mkdir -p "$(cm)"; aged 100 > "$(cm)/chore-frontend-1"
  dk-watch --chores --once; dk-watch --chores --once
  [ -f "$(cm)/chore-frontend-1" ]
  refute_grep '^notification show' "$HERDR_STUB_LOG"
  refute_grep '\[BLOCKED\]' "$HERDR_STUB_LOG"
  refute_grep 'chore-frontend-1' "$DK_ROOT/tasks/_chores/messages.log" 2>/dev/null
}
@test "AC6 --chores: claude 雜務員工超過寬限通知恰好一次" {
  blocked_chore; chore_rec chore-frontend-1 leader-login; echo kind=claude >> "$DK_ROOT/.sessions/chores/chore-frontend-1"
  printf '\nKIND_BLOCK_GRACE_SEC=150\n' >> "$DK_ROOT/kinds/claude.sh"
  mkdir -p "$(cm)"; aged 200 > "$(cm)/chore-frontend-1"
  dk-watch --chores --once; dk-watch --chores --once
  [ "$(grep -c '^notification show dkbo: chore-frontend-1 blocked' "$HERDR_STUB_LOG")" -eq 1 ]
  [ "$(grep -c '^agent prompt leader-login \[BLOCKED\] from dk-watch: chore-frontend-1 卡在審批' "$HERDR_STUB_LOG")" -eq 1 ]
}
@test "AC6 --chores: 寬限內恢復寫 messages.log 一行 block self-cleared" {
  blocked_chore; chore_rec chore-frontend-1 leader-login; echo kind=claude >> "$DK_ROOT/.sessions/chores/chore-frontend-1"
  printf '\nKIND_BLOCK_GRACE_SEC=150\n' >> "$DK_ROOT/kinds/claude.sh"
  mkdir -p "$(cm)"; aged 20 > "$(cm)/chore-frontend-1"
  sed -i 's/"name":"chore-frontend-1","agent_status":"blocked"/"name":"chore-frontend-1","agent_status":"idle"/' "$HERDR_STUB_RESPONSES/agent_list.json"
  dk-watch --chores --once
  [ ! -f "$(cm)/chore-frontend-1" ]
  grep -Eq '^[0-9T:-]+ dk-watch block self-cleared chore-frontend-1 (19|2[0-9])s$' "$DK_ROOT/tasks/_chores/messages.log"
  refute_grep '\[BLOCKED\]' "$HERDR_STUB_LOG"
}
@test "AC6 --chores: 記錄檔沒有 kind= 行的舊雜務視為寬限 0，照舊在門檻後通知" {
  blocked_chore; chore_rec chore-frontend-1 leader-login
  printf '\nKIND_BLOCK_GRACE_SEC=150\n' >> "$DK_ROOT/kinds/claude.sh"
  mkdir -p "$(cm)"; aged 100 > "$(cm)/chore-frontend-1"
  dk-watch --chores --once
  grep -q '^agent prompt leader-login \[BLOCKED\] from dk-watch: chore-frontend-1 卡在審批$' "$HERDR_STUB_LOG"
}

# --- donelatch：員工真的交件後，領導一定收得到通知；返工後再交一次就再通知一次 -------------
# 三個實際事故：shipci 波 1（推過之後自己改回 working 再交，不再推）、clearchore 波 1（排隊的退回訊息
# 晚到，剛寫好的 done 被當成上一輪的）、wsrepo 波 1（同因，reviewer 被誤報逾時並熔斷 kind）。

pushes() { grep -c '^agent prompt leader-login \[DONE\] from dk-watch: wave 1 dev 全員完成' "$HERDR_STUB_LOG" || true; }
dev_state() { # SNAME STATUS [NOTE] — 一份 dk-msg 收得下的 dev state
  echo x > "$d/state/$1.report.md"
  printf 'status: %s\ntouched: []\nreport: state/%s.report.md\nnotes: %s\n' "$2" "$1" "${3:-}" > "$d/state/$1.md"
}
both_done() { dev_state backend "done" 首交; dev_state frontend "done" 首交; }
from() { local a="$1"; shift; DK_AGENT="$a" dk-msg "$@"; }
hold() { # AGENT — 對 AGENT 的 agent wait 要等 open 檔出現才放行（最多 10 秒）；其他對象不受影響
  mkdir -p "$BATS_TEST_TMPDIR/gate"
  cat > "$BATS_TEST_TMPDIR/gate/herdr" <<SH
#!/usr/bin/env bash
if [ "\$1 \$2 \$3" = "agent wait $1" ]; then
  : > "$BATS_TEST_TMPDIR/waiting"
  for _ in \$(seq 1 100); do [ -f "$BATS_TEST_TMPDIR/open" ] && break; sleep 0.1; done
fi
exec "$REPO_ROOT/tests/stub/herdr" "\$@"
SH
  chmod +x "$BATS_TEST_TMPDIR/gate/herdr"; export PATH="$BATS_TEST_TMPDIR/gate:$PATH"
}
until_ok() { local _; for _ in $(seq 1 50); do "$@" 2>/dev/null && return 0; sleep 0.1; done; return 1; }
release() { : > "$BATS_TEST_TMPDIR/open"; }
landed() { until_ok grep -q "leader-login -> $1 \\[$2\\]" "$d/messages.log"; }   # AGENT TYPE
age_row() { sed -i "s/^\\($1 [^ ]*\\) [0-9]*/\\1 $old/" "$d/.panes"; }            # 指派是 25 分鐘前的事
no_kind_down() { grep -q '^DK_KIND_DOWN=""$' "$d/.task.env" && [ ! -f "$DK_ROOT/.sessions/kinds-down" ]; }

@test "donelatch AC1: 推過之後 dev 改回 working（守望跑過一輪）再 done → 再推恰好一則" {
  dev_wave; both_done
  dk-watch --once; [ "$(pushes)" -eq 1 ]
  dev_state backend working; dk-watch --once; dk-watch --once
  [ "$(pushes)" -eq 1 ]
  [ -f "$d/.blocked/wave-1.frontend.done" ]   # 夥伴的完成認定不動
  dev_state backend "done" 首交               # 一字不差地改回來也算
  dk-watch --once; dk-watch --once
  [ "$(pushes)" -eq 2 ]
}
@test "donelatch AC1: 聚合還沒送達時改回 working，那一則作廢不補送；再交才推一則" {
  dev_wave; both_done
  HERDR_STUB_FAIL="agent wait" dk-watch --once
  [ "$(pushes)" -eq 0 ]; [ -f "$d/.blocked/wave-1.devdone" ]
  dev_state frontend working; dk-watch --once
  [ "$(pushes)" -eq 0 ]; [ ! -f "$d/.blocked/wave-1.devdone" ]
  dev_state frontend "done" 重交; dk-watch --once; dk-watch --once
  [ "$(pushes)" -eq 1 ]
}
@test "donelatch AC1 端到端（shipci 波 1）：領導的訊息排隊中 dev 自己返工，送達後再交 → 再推一則" {
  dev_wave; both_done; dk-watch --once; [ "$(pushes)" -eq 1 ]
  hold login-backend
  dk-msg login-backend "[DECISION] 錯誤碼照 brief" >/dev/null
  until_ok test -f "$BATS_TEST_TMPDIR/waiting"
  dev_state backend working; dk-watch --once
  release; landed login-backend DECISION
  dev_state backend "done" 首交; from login-backend leader "[DONE] 補好了"
  dk-watch --once; dk-watch --once
  [ "$(pushes)" -eq 2 ]
}

@test "donelatch AC2: 兩輪守望之間改掉又改回 done 並重送 [DONE] → 再推恰好一則" {
  dev_wave; both_done; dk-watch --once; [ "$(pushes)" -eq 1 ]
  dev_state backend working; dev_state backend "done" 第二次
  from login-backend leader "[DONE] 補好了"
  dk-watch --once; dk-watch --once
  [ "$(pushes)" -eq 2 ]
}
@test "donelatch AC2 反向: 內容與推送當時相同的 [DONE] 晚到不重推；只改 state 沒送 [DONE] 也不重推" {
  dev_wave; both_done; dk-watch --once; [ "$(pushes)" -eq 1 ]
  from login-backend leader "[DONE] 第一則晚到"
  dk-watch --once; [ "$(pushes)" -eq 1 ]
  dev_state backend "done" 只補了一句筆記
  dk-watch --once; dk-watch --once; [ "$(pushes)" -eq 1 ]
}
@test "donelatch AC2 反向: 送了 [DONE] 之後、聚合之前又改 state，不會每輪重推" {
  dev_wave; both_done; from login-backend leader "[DONE] 好了"
  dev_state backend "done" 送出後又補一句
  dk-watch --once; dk-watch --once; dk-watch --once
  [ "$(pushes)" -eq 1 ]
}
@test "donelatch AC2 反向: 舊版留下的 devdone（沒有 state= 行）照舊不重推、不報錯" {
  dev_wave; both_done; mkdir -p "$d/.blocked"
  printf 'notified\nat=1\ndelivered\n' > "$d/.blocked/wave-1.devdone"
  from login-backend leader "[DONE] 好了"
  run dk-watch --once; [ "$status" -eq 0 ]; [ -z "$output" ]
  [ "$(pushes)" -eq 0 ]
}

late_to_dev() { # TYPE — clearchore 波 1 的順序：退回排隊 → dev 寫好 done → 才送達；之後過了 25 分鐘
  dev_wave; dev_state backend working; dev_state frontend "done"
  hold login-backend
  dk-msg login-backend "[$1] 錯誤碼沒對齊" >/dev/null
  until_ok test -f "$BATS_TEST_TMPDIR/waiting"
  dev_state backend "done" 做完了
  release; landed login-backend "$1"
  age_row login-backend; list_agent login-backend idle; neutral_screen
}
@test "donelatch AC3 端到端（clearchore 波 1）：排隊的 [BUG] 晚到，送達後回 [DONE]、state 一字未改 → 推恰好一則、不報閒置" {
  late_to_dev BUG
  from login-backend leader "[DONE] 已對齊"
  dk-watch --once; dk-watch --once
  [ "$(pushes)" -eq 1 ]; refute_grep '閒置' "$HERDR_STUB_LOG"
}
@test "donelatch AC3: 回的是 [FIXED] 也算，而且領導還在忙、還沒收到就算" {
  late_to_dev TASK
  rm -f "$BATS_TEST_TMPDIR/open" "$BATS_TEST_TMPDIR/waiting"; hold leader-login
  from login-backend leader "[FIXED] 已對齊，根因是舊錯誤碼表" 3>&- &
  until_ok test -f "$BATS_TEST_TMPDIR/waiting"
  HERDR_STUB_FAIL="agent wait" PATH="${PATH#*:}" dk-watch --once   # 領導忙：這一輪送不到
  [ -f "$d/.blocked/wave-1.devdone" ]; refute_grep ' idle login-backend' "$d/process.md"
  release; wait
  dk-watch --once; dk-watch --once
  [ "$(pushes)" -eq 1 ]; refute_grep '閒置' "$HERDR_STUB_LOG"
}
@test "donelatch AC3 反向: 送達後還沒回覆 → 不推，逾時照既有閒置提醒、不熔斷" {
  late_to_dev TASK
  dk-watch --once; dk-watch --once
  [ "$(pushes)" -eq 0 ]
  [ "$(grep -c "$(idle_msg login-backend 25)" "$HERDR_STUB_LOG")" -eq 1 ]
  no_kind_down
}
@test "donelatch AC3 反向: 送達之前回的 [DONE] 不算這一輪的回覆" {
  dev_wave; both_done; hold login-backend
  dk-msg login-backend "[TASK] 再補一塊" >/dev/null
  until_ok test -f "$BATS_TEST_TMPDIR/waiting"
  from login-backend leader "[DONE] 上一件好了"
  release; landed login-backend TASK
  dk-watch --once
  [ "$(pushes)" -eq 0 ]
}
@test "donelatch AC3 反向: state 不是 done 時送 [FIXED] 不算交件" {
  dev_wave; both_done; dev_state backend working
  DK_MSG_BG=1 dk-msg login-backend "[BUG] 錯誤碼沒對齊" >/dev/null
  from login-backend leader "[FIXED] 好了"
  dk-watch --once; [ "$(pushes)" -eq 0 ]
}

late_to_reviewer() { # wsrepo 波 1 的順序：[TASK] 排隊 → reviewer 寫好 done → 才送達；之後過了 25 分鐘
  : > "$d/.panes"   # 只留 reviewer：額度畫面不該去判別人
  neutral_screen; reviewer_row "$old"; printf 'status: working\n' > "$d/state/reviewer-b.md"
  list_agent login-reviewer-b idle
  hold login-reviewer-b
  dk-msg login-reviewer-b "[TASK] 複看第二輪" >/dev/null
  until_ok test -f "$BATS_TEST_TMPDIR/waiting"
  printf 'status: done\n' > "$d/state/reviewer-b.md"
  release; landed login-reviewer-b TASK
  age_row login-reviewer-b
}
@test "donelatch AC4 端到端（wsrepo 波 1）：排隊的 [TASK] 晚到，reviewer 回了 [DONE] → 不報逾時、兩層都不熔斷" {
  late_to_reviewer
  from login-reviewer-b leader "[DONE] review 波 1: Important 0 條"
  dk-watch --once; quota_screen; dk-watch --once   # 畫面殘留的額度字樣也不再判他
  refute_grep 'TIMEOUT\|LIMIT' "$HERDR_STUB_LOG"
  refute_grep ' timeout \| limit ' "$d/process.md"; no_kind_down
}
@test "donelatch AC4: 領導一直忙、[DONE] 還在等送達時就算已回覆，不報逾時、不熔斷" {
  late_to_reviewer
  rm -f "$BATS_TEST_TMPDIR/open" "$BATS_TEST_TMPDIR/waiting"; hold leader-login
  from login-reviewer-b leader "[DONE] review 波 1: Important 0 條" 3>&- &
  until_ok test -f "$BATS_TEST_TMPDIR/waiting"
  refute_grep 'reviewer-b -> leader-login' "$d/messages.log"   # 真的還沒送達
  HERDR_STUB_FAIL="agent wait" PATH="${PATH#*:}" dk-watch --once
  refute_grep ' timeout ' "$d/process.md"; [ ! -f "$d/.blocked/login-reviewer-b.timeout" ]; no_kind_down
  release; wait
  dk-watch --once; refute_grep 'TIMEOUT' "$HERDR_STUB_LOG"; no_kind_down
}

late_msg='^agent prompt leader-login \[TIMEOUT\] from dk-watch: login-reviewer-b 逾時.*未熔斷，請核對最後一則指派有沒有處理'
@test "donelatch AC5: done 寫在排隊之後、送達之前而一直沒回覆 → 推一則「未熔斷」的 [TIMEOUT]，送不到下一輪重試" {
  late_to_reviewer
  HERDR_STUB_FAIL="agent wait" dk-watch --once
  refute_grep 'TIMEOUT' "$HERDR_STUB_LOG"
  dk-watch --once; dk-watch --once
  [ "$(grep -c "$late_msg" "$HERDR_STUB_LOG")" -eq 1 ]
  [ "$(grep -c ' timeout login-reviewer-b' "$d/process.md")" -eq 1 ]
  refute_grep 'kind codex down' "$d/process.md"; no_kind_down
}
@test "donelatch AC5: 那一則還沒送到、他先回覆了 → 不再補送" {
  late_to_reviewer
  HERDR_STUB_FAIL="agent wait" dk-watch --once
  from login-reviewer-b leader "[DONE] review 波 1: Important 0 條"
  dk-watch --once
  refute_grep 'TIMEOUT' "$HERDR_STUB_LOG"
}
@test "donelatch AC5 反向: 同樣情況但畫面真的有額度字樣，[LIMIT] 照樣熔斷" {
  late_to_reviewer; quota_screen
  dk-watch --once
  grep -q '^agent prompt leader-login \[LIMIT\] from dk-watch: login-reviewer-b' "$HERDR_STUB_LOG"
  grep -q '^DK_KIND_DOWN="codex"$' "$d/.task.env"; [ -f "$DK_ROOT/.sessions/kinds-down" ]
}
@test "donelatch AC5 反向: 排隊當下就已經是同一份 done，送達後沒動靜 → 照舊逾時並熔斷" {
  neutral_screen; reviewer_row "$old"; printf 'status: done\n' > "$d/state/reviewer-b.md"
  list_agent login-reviewer-b idle
  dk-msg login-reviewer-b "[TASK] 複看第二輪" >/dev/null; landed login-reviewer-b TASK
  age_row login-reviewer-b
  dk-watch --once
  grep -q '^agent prompt leader-login \[TIMEOUT\] from dk-watch: login-reviewer-b 逾時$' "$HERDR_STUB_LOG"
  grep -q '^DK_KIND_DOWN="codex"$' "$d/.task.env"
}

@test "subworker AC7: 子代理任務的 dk-watch 一律印一句就走：不起行程、不叫 herdr、不寫紀錄" {
  no_herdr; claude_host sess-a; d="$DK_ROOT/tasks/$(date +%F)-login"; echo "$(basename "$d")" > "$DK_ROOT/.sessions/cc-sess-a"
  sed -i 's/^DK_TASK_WORKERS=.*/DK_TASK_WORKERS="subagents"/' "$d/.task.env"; echo 'login-qa subagent 1 review 0 0' > "$d/.panes"
  unset DK_NO_WATCH; before=$(cat "$d/process.md" "$d/.task.env"); local f
  for f in "" --once --ensure --events "--events --ensure"; do
    # shellcheck disable=SC2086
    run timeout 20 dk-watch $f; [ "$status" -eq 0 ]; [[ "$output" == *"子代理模式不用守望"* ]]
  done
  [ "$(cat "$d/process.md" "$d/.task.env")" = "$before" ]; [ -z "$(stub_calls)" ]
}
