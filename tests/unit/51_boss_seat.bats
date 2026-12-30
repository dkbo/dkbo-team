load ../helpers
# lib/boss-seat.sh：BOSS 的座位（建家、開 tab、起 claude、查在不在、叫醒）。只用假 herdr 與暫存的 DK_WS。
setup() {
  setup_project
  export DK_WS="$PROJECT/ws"; mkdir -p "$DK_WS"; DK_WS=$(cd "$DK_WS" && pwd -P)
  H="$DK_WS/.boss"; ROOT=$(cd "$DK_ROOT" && pwd -P)
  export BOSS_WAKE_MS=100
}
teardown() { [ -z "${SHELL_PID:-}" ] || kill "$SHELL_PID" 2>/dev/null || true; teardown_project; }
seat() { # 函式 參數… — 照 dk-boss 的用法：set -euo pipefail 之下 source 再呼叫
  bash -c 'set -euo pipefail; . "$1/lib/boss-seat.sh"; shift; rc=0; "$@" || rc=$?; exit "$rc"' _ "$ROOT" "$@"
}
start() { seat boss_seat_start "${1:-$DK_ROOT}"; }
calls() { grep -c -- "^$1" "$HERDR_STUB_LOG" || true; }
kill_boss() { rm -f "$HERDR_STUB_RESPONSES"/agent_get.*.json; : > "$HERDR_STUB_LOG"; }   # agent 不在了，tab 與 pane 還在
agent_json() { # PANE NAME(JSON) CWD — 改寫某個 pane 上的 agent
  printf '{"result":{"agent":{"agent":"claude","name":%s,"agent_status":"idle","pane_id":"%s","cwd":"%s"}}}\n' "$2" "$1" "$3" > "$HERDR_STUB_RESPONSES/agent_get.${4:-$1}.json"
}

@test "boss_home：建家與預設檔，再跑一次不覆蓋" {
  run seat boss_home; [ "$status" -eq 0 ]; [ "$output" = "$H" ]
  [ -d "$H/drafts" ]; [ -d "$H/state" ]; [ -f "$H/notes.md" ]
  grep -q '^BOSS_MAX="1"' "$H/boss.env"; grep -q '^BOSS_RC="1"' "$H/boss.env"
  [ "$(grep -c '^[A-Z]' "$H/boss.env")" -eq 2 ]
  echo '我的筆記' > "$H/notes.md"; echo 'BOSS_MAX="2"' > "$H/boss.env"
  run seat boss_home; [ "$status" -eq 0 ]
  [ "$(cat "$H/notes.md")" = '我的筆記' ]; [ "$(cat "$H/boss.env")" = 'BOSS_MAX="2"' ]
}
@test "boss_home：ws 不存在 → 2、指向 dk-ws init、不建東西；路徑含空白 → 2" {
  DK_WS="$PROJECT/none" run seat boss_home
  [ "$status" -eq 2 ]; [[ "$output" == *"dk-ws init"* ]]; [ ! -e "$PROJECT/none" ]
  mkdir -p "$PROJECT/a b"; DK_WS="$PROJECT/a b" run seat boss_home; [ "$status" -eq 2 ]; [ ! -e "$PROJECT/a b/.boss" ]
}
@test "AC1: 開 tab（label BOSS、cwd 在 .boss/、帶 DK_BOSS 與 DK_WS）、起 claude、送首段提示，stdout 只有 pane id" {
  start > "$PROJECT/o" 2> "$PROJECT/e"
  [ "$(cat "$PROJECT/o")" = wB:p10 ]
  grep -qx "tab create --workspace wB --cwd $H --label BOSS --no-focus --env DK_ROOT=$ROOT --env DK_BOSS=1 --env DK_WS=$DK_WS --env HERDR_ENV=1" "$HERDR_STUB_LOG"
  want=$(printf '%s\n' agent start boss --kind claude --pane wB:p10 -- --model opus --effort medium --permission-mode auto --add-dir "$ROOT" \
    --settings "$ROOT/hooks/claude-leader.settings.json" --name BOSS --remote-control BOSS)
  [ "$(cat "$HERDR_STUB_RESPONSES/.argv.agent_start")" = "$want" ] || { cat "$HERDR_STUB_RESPONSES/.argv.agent_start"; false; }
  p=$(grep '^agent prompt wB:p10 ' "$HERDR_STUB_LOG"); [[ "$p" == *"$ROOT/skills/boss/SKILL.md"*"$ROOT/bin/dk-boss status"* ]]
  grep -q "^讀 $ROOT/skills/boss/SKILL.md" "$H/CLAUDE.md"
  run seat boss_seat_alive; [ "$status" -eq 0 ]; [ -z "$output" ]
}
@test "AC1: BOSS_RC 不是 1 就不帶 RC；沒有這個鍵照預設開" {
  mkdir -p "$H"; echo 'BOSS_RC="0"   # 不開' > "$H/boss.env"; start >/dev/null
  refute_grep -x -- '--remote-control' "$HERDR_STUB_RESPONSES/.argv.agent_start"
  kill_boss; echo 'BOSS_MAX="1"' > "$H/boss.env"; start >/dev/null
  grep -qx -- '--remote-control' "$HERDR_STUB_RESPONSES/.argv.agent_start"
}
@test "AC1: 已經在跑 → 印 pane、不重開、不重送" {
  start >/dev/null; : > "$HERDR_STUB_LOG"
  run start; [ "$status" -eq 0 ]; [ "$output" = wB:p10 ]
  [ "$(calls 'tab create')" -eq 0 ]; [ "$(calls 'agent start')" -eq 0 ]; [ "$(calls 'agent prompt')" -eq 0 ]
}
@test "AC1: tab 在、agent 死了 → 同一個 pane 重起；tab 不在 → 開新的" {
  start >/dev/null; kill_boss
  run seat boss_seat_alive; [ "$status" -eq 1 ]
  run start; [ "$status" -eq 0 ]; [ "$output" = wB:p10 ]
  [ "$(calls 'tab create')" -eq 0 ]; [ "$(calls 'agent start boss --kind claude --pane wB:p10')" -eq 1 ]
  kill_boss; HERDR_STUB_FAIL="tab get" run start; [ "$status" -eq 0 ]; [ "$(calls 'tab create')" -eq 1 ]
}
@test "AC1: 換了一份 dkbo → 舊 pane 的 DK_ROOT 是舊的，開新 tab；CLAUDE.md 只換那一行" {
  start >/dev/null; echo '人自己加的一行' >> "$H/CLAUDE.md"; kill_boss
  mkdir -p "$PROJECT/other"; cp -r "$DK_ROOT" "$PROJECT/other/.dkbo"; O=$(cd "$PROJECT/other/.dkbo" && pwd -P)
  run start "$O"; [ "$status" -eq 0 ]
  grep -q -- "^tab create .*--env DK_ROOT=$O " "$HERDR_STUB_LOG"
  grep -qx -- "$O/hooks/claude-leader.settings.json" "$HERDR_STUB_RESPONSES/.argv.agent_start"
  grep -q "^讀 $O/skills/boss/SKILL.md" "$H/CLAUDE.md"; [ "$(grep -c 'skills/boss/SKILL.md' "$H/CLAUDE.md")" -eq 1 ]
  grep -qx '人自己加的一行' "$H/CLAUDE.md"
}
@test "AC1: 不在 herdr、沒有 claude、路徑不是 dkbo → 2，不開 tab" {
  HERDR_ENV=0 run start; [ "$status" -eq 2 ]
  run start "$PROJECT/nowhere"; [ "$status" -eq 2 ]
  mkdir -p "$PROJECT/bin"; for c in bash dirname jq; do ln -s "$(command -v $c)" "$PROJECT/bin/$c"; done
  PATH="$PROJECT/bin" run start; [ "$status" -eq 2 ]; [[ "$output" == *claude* ]]
  [ "$(calls 'tab create')" -eq 0 ]
}
@test "AC1: agent start 失敗（第一次要按信任）→ 1、說明怎麼做；按過再跑一次就接回來並補送首段提示" {
  HERDR_STUB_FAIL="agent start" run start
  [ "$status" -eq 1 ]; [[ "$output" == *wB:p10* ]]; [[ "$output" == *信任* ]]; [ "$(calls 'agent prompt')" -eq 0 ]
  agent_json wB:p10 null "$H"; : > "$HERDR_STUB_LOG"
  run start; [ "$status" -eq 0 ]; [ "$output" = wB:p10 ]
  grep -qx 'agent rename wB:p10 boss' "$HERDR_STUB_LOG"; [ "$(calls 'agent start')" -eq 0 ]; [ "$(calls 'agent prompt wB:p10')" -eq 1 ]
  : > "$HERDR_STUB_LOG"; agent_json wB:p10 '"boss"' "$H"; run start; [ "$(calls 'agent prompt')" -eq 0 ]
}
@test "AC1: 還停在確認畫面就再跑 → 不往畫面打字、回 1" {
  HERDR_STUB_FAIL="agent start" run start; agent_json wB:p10 null "$H"; : > "$HERDR_STUB_LOG"
  HERDR_STUB_FAIL="agent wait" run start
  [ "$status" -eq 1 ]; [ "$(calls 'agent prompt')" -eq 0 ]
}
@test "AC1: 首段提示送不到 → 1，pane 照印；下一次 start 補送" {
  HERDR_STUB_FAIL="agent prompt" start > "$PROJECT/o" 2>/dev/null && false
  [ "$(cat "$PROJECT/o")" = wB:p10 ]; : > "$HERDR_STUB_LOG"
  run start; [ "$status" -eq 0 ]; [ "$(calls 'agent prompt wB:p10')" -eq 1 ]
}
@test "AC1: 叫 boss 的是別的 ws 的 session → 不當成自己的、不往它送" {
  agent_json wB:p77 '"boss"' /elsewhere/.boss boss
  run start; [ "$status" -eq 1 ]; [[ "$output" == *wB:p77* ]]; [ "$(calls 'tab create')" -eq 0 ]
  run seat boss_seat_alive; [ "$status" -eq 1 ]
  run seat boss_wake x; [ "$status" -eq 1 ]; [ "$(calls 'agent prompt')" -eq 0 ]
}
@test "boss_wake：等它閒下來再送、一行；忙著、送失敗、不在都回 1" {
  run seat boss_wake 'x'; [ "$status" -eq 1 ]
  start >/dev/null; : > "$HERDR_STUB_LOG"
  run seat boss_wake $'shop-1 等你決定\n第二行'; [ "$status" -eq 0 ]; [ -z "$output" ]
  grep -qx 'agent prompt wB:p10 shop-1 等你決定 第二行' "$HERDR_STUB_LOG"
  w=$(grep -n '^agent wait wB:p10 --until idle --until done' "$HERDR_STUB_LOG" | cut -d: -f1); p=$(grep -n '^agent prompt' "$HERDR_STUB_LOG" | cut -d: -f1); [ "$w" -lt "$p" ]
  : > "$HERDR_STUB_LOG"
  HERDR_STUB_FAIL="agent wait" run seat boss_wake x; [ "$status" -eq 1 ]; [ "$(calls 'agent prompt')" -eq 0 ]
  HERDR_STUB_FAIL="agent prompt" run seat boss_wake x; [ "$status" -eq 1 ]
  run seat boss_wake ''; [ "$status" -eq 1 ]
}
@test "boss_seat_alive 與 boss_wake 不建家" {
  run seat boss_seat_alive; [ "$status" -eq 1 ]; run seat boss_wake x; [ "$status" -eq 1 ]; [ ! -e "$H" ]
}

# herdr 重啟後還原的 pane：id 不變，但 shell 沒有當初 tab create 帶的環境變數
pane_shell() { # VAR=值 — 讓 wB:p10 的 shell_pid 指向一個只有這個環境變數的行程
  [ -r /proc/self/environ ] || skip "沒有 /proc"
  env -i "$1" "$(command -v sleep)" 60 </dev/null >/dev/null 2>&1 3>&- &
  SHELL_PID=$!
  local i=0; until [ "$(tr '\0' '\n' < "/proc/$SHELL_PID/environ")" = "$1" ] || [ "$i" -ge 50 ]; do sleep 0.1; i=$((i+1)); done
  echo "{\"result\":{\"process_info\":{\"shell_pid\":$SHELL_PID}}}" > "$HERDR_STUB_RESPONSES/pane_process-info.wB:p10.json"
}
@test "Important 3: 舊 pane 的 shell 沒有 DK_BOSS=1 → 不重用，開新 tab" {
  start >/dev/null; kill_boss; pane_shell DK_BOSS=0
  run start; [ "$status" -eq 0 ]; [ "$(calls 'tab create')" -eq 1 ]
}
@test "Important 3: 舊 pane 的 shell 有 DK_BOSS=1 → 重用" {
  start >/dev/null; kill_boss; pane_shell DK_BOSS=1
  run start; [ "$status" -eq 0 ]; [ "$(calls 'pane process-info --pane wB:p10')" -eq 1 ]; [ "$(calls 'tab create')" -eq 0 ]
}
@test "Important 3: 查不到環境變數（herdr 失敗、行程不在）→ 照舊重用" {
  start >/dev/null; kill_boss
  HERDR_STUB_FAIL="pane process-info" run start; [ "$status" -eq 0 ]; [ "$(calls 'tab create')" -eq 0 ]
  kill_boss; echo '{"result":{"process_info":{"shell_pid":999999999}}}' > "$HERDR_STUB_RESPONSES/pane_process-info.wB:p10.json"
  run start; [ "$status" -eq 0 ]; [ "$(calls 'pane process-info')" -eq 1 ]; [ "$(calls 'tab create')" -eq 0 ]
}
@test "Important 3: claude 活著但 pane 沒有 DK_BOSS → 照舊 0、印 pane，stderr 提醒關 tab 重開；有的話不提醒" {
  start >/dev/null; pane_shell FOO=1; : > "$HERDR_STUB_LOG"
  start > "$PROJECT/o" 2> "$PROJECT/e"; [ "$(cat "$PROJECT/o")" = wB:p10 ]
  grep -q '關掉那個 tab 再跑 dk-boss start' "$PROJECT/e"; [ "$(calls 'tab create')" -eq 0 ]
  kill "$SHELL_PID"; pane_shell DK_BOSS=1; start > "$PROJECT/o" 2> "$PROJECT/e"; [ ! -s "$PROJECT/e" ]
}
