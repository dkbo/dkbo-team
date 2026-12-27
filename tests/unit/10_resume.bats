load ../helpers
setup() {
  setup_project; d=$(fixture_task login 使用者登入)
  for i in $(seq 1 30); do echo "2026-09-10T10:$i ev$i" >> "$d/process.md"; done
  cat > "$d/messages.log" <<'L'
2026-09-10T10:00 login-qa -> leader-login [DONE] old
2026-09-10T10:01 leader-login [ACK]
2026-09-10T10:02 login-qa -> login-frontend [BUG] x
2026-09-10T10:03 login-qa -> leader-login [ESCALATE] 修一次未好
L
  printf 'status: working\nwave: 1\ncurrent: 修 bug\ntouched:\n  - a\ntodo:\n  - b\nnotes: n\n' > "$d/state/frontend.md"
  cat >> "$d/process.md" <<'P'
2026-09-10T11:00 ruling: old — before the wave — n/a
2026-09-10T11:01 wave-open 1 base abc1234 members frontend(M) qa(S)
2026-09-10T11:02 ruling: 用 JWT — brief 指定 — 低
2026-09-10T11:03 ruling: 錯誤碼 422 — 契約 — 中
P
  sed -i 's/^DK_WAVE=.*/DK_WAVE="1"/; s/^DK_KIND_DOWN=.*/DK_KIND_DOWN="codex"/' "$d/.task.env"
  now=$(date +%s)
  printf 'login-frontend wC:p2 %s dev 1 1\nlogin-qa wC:p3 %s review 1 2\nlogin-reviewer-a wB:p10 %s review 2 1\n' \
    "$((now - 90))" "$((now - 150))" "$((now - 1800))" > "$d/.panes"
  printf 'status: working\n' > "$d/state/reviewer-a.md"
}
teardown() { teardown_project; }

@test "resume prints the recovery pack under 150 lines" {
  run dk-resume; [ "$status" -eq 0 ]
  [ "${#lines[@]}" -le 150 ]
  [[ "$output" == *"## 你是 leader-login"* ]]; [[ "$output" == *".dkbo/skills/run/SKILL.md"* ]]
  [[ "$output" == *"# 使用者登入"* ]]
  [[ "$output" == *" ev30"* ]]; [[ "$output" != *" ev5"* ]]
  [[ "$output" == *"[ESCALATE] 修一次未好"* ]]; [[ "$output" != *"[DONE] old"* ]]; [[ "$output" != *"[BUG] x"* ]]
  [[ "$output" == *"frontend: status: working"* ]]
  [[ "$output" == *"wave: 1  base: abc1234  kinds down: codex"* ]]
  [[ "$output" == *"login-reviewer-a working 30 min TIMEOUT?"* ]]
  rul=$(printf '%s\n' "$output" | awk '/^## 裁定/{s=1; next} /^## process/{exit} s')
  [[ "$rul" == *"ruling: 用 JWT"* ]]; [[ "$rul" == *"ruling: 錯誤碼 422"* ]]; [[ "$rul" != *"ruling: old"* ]]
  printf '%s\n' "$output" | grep -qx '## process（最後 20 行）'
  [[ "$output" == *"tab 1: login-frontend(working 等了 1 min) login-qa(blocked 等了 2 min)"* ]]; [[ "$output" == *"tab 2: login-reviewer-a(? 等了 30 min)"* ]]
}

@test "AC6/Minor: 本波段多印專案層未恢復的 kind 與恢復時間" {
  ( . "$DK_ROOT/lib/common.sh"; . "$DK_ROOT/lib/kinds.sh"
    dk_kinds_down_set agy "$(( $(date +%s) + 3600 ))" exact other-task some-agent "撞額度樣本" )
  run dk-resume; [ "$status" -eq 0 ]
  [[ "$output" == *"專案層熔斷: agy 到"* ]]; [[ "$output" == *"（來源任務 other-task）"* ]]
}
@test "AC18/Minor: 兩波之間（DK_WAVE 空）也印專案層熔斷，guess 標記統一成 (guess)" {
  sed -i 's/^DK_WAVE=.*/DK_WAVE=""/' "$d/.task.env"
  ( . "$DK_ROOT/lib/common.sh"; . "$DK_ROOT/lib/kinds.sh"
    dk_kinds_down_set agy "$(( $(date +%s) + 3600 ))" guess other-task some-agent "撞額度樣本" )
  run dk-resume; [ "$status" -eq 0 ]
  [[ "$output" == *"沒有開著的波"* ]]
  [[ "$output" == *"專案層熔斷: agy 到"*" (guess)"*"（來源任務 other-task）"* ]]
  [[ "$output" != *"（猜）"* ]]
}
@test "resume <task> rebinds the pane" {
  rm "$DK_ROOT/.sessions/wB:p1"
  run dk-resume; [ "$status" -eq 1 ]
  run dk-resume login; [ "$status" -eq 0 ]
  [ "$(cat "$DK_ROOT/.sessions/wB:p1")" = "$(basename "$d")" ]
}
@test "employee ACK does not cut the leader's unprocessed messages" {
  printf '2026-09-10T10:04 login-frontend [ACK]\n' >> "$d/messages.log"
  run dk-resume; [ "$status" -eq 0 ]
  [[ "$output" == *"[ESCALATE] 修一次未好"* ]]
}
@test "resume trims state and process to stay under 150 lines" {
  for a in a b c d e f g h i j k l m n o p q r s t; do
    for i in $(seq 1 8); do echo "line $i" >> "$d/state/dev-$a.md"; done
  done
  run dk-resume; [ "$status" -eq 0 ]
  [ "${#lines[@]}" -le 150 ]
  [[ "$output" == *"dev-a: line 3"* ]]; [[ "$output" != *"dev-a: line 4"* ]]
}
@test "BACKLOG 段只印表頭與最後 8 條，超出的留一行指路（0.11.1：整份 cat 會撐爆 150 行）" {
  { printf '| 日期 | 來源 | 一句描述 | 建議處理 |\n|---|---|---|---|\n'; for i in $(seq 1 30); do printf '| 2026-09-%02d | src | item %d | fix |\n' $(( (i%28)+1 )) "$i"; done; } > "$DK_ROOT/tasks/BACKLOG.md"
  run dk-resume; [ "$status" -eq 0 ]
  [[ "$output" == *"## BACKLOG（最後 8 條"* ]]; [[ "$output" == *"| 日期 | 來源 |"* ]]
  [[ "$output" == *"| item 30 |"* ]]; [[ "$output" == *"| item 23 |"* ]]; [[ "$output" != *"| item 22 |"* ]]
  [[ "$output" == *"（另有 22 條較早的"* ]]
}
@test "BACKLOG 不超過 8 條就全印、不印指路行" {
  { printf '| 日期 | 來源 | 一句描述 | 建議處理 |\n|---|---|---|---|\n'; for i in 1 2 3; do printf '| 2026-09-0%d | src | item %d | fix |\n' "$i" "$i"; done; } > "$DK_ROOT/tasks/BACKLOG.md"
  run dk-resume; [ "$status" -eq 0 ]
  [[ "$output" == *"| item 1 |"* ]]; [[ "$output" == *"| item 3 |"* ]]; [[ "$output" != *"另有"* ]]
}
@test "no open wave and empty .panes fall back to plain text and the agent list" {
  sed -i 's/^DK_WAVE=.*/DK_WAVE=""/' "$d/.task.env"; : > "$d/.panes"
  run dk-resume; [ "$status" -eq 0 ]; [[ "$output" == *"沒有開著的波"* ]]; [[ "$output" == *"login-frontend working"* ]]
}
@test "rulings are trimmed to the last 5 only as the final degradation step" {
  for i in $(seq 1 60); do echo "2026-09-10T12:00 ruling: r$i — x — y" >> "$d/process.md"; done
  for a in a b c d e f g h i j k l m n o p q r s t; do for i in $(seq 1 8); do echo "line $i" >> "$d/state/dev-$a.md"; done; done
  run dk-resume; [ "$status" -eq 0 ]; [ "${#lines[@]}" -le 150 ]
  [[ "$output" == *"ruling: r60 —"* ]]; [[ "$output" != *"ruling: r30 —"* ]]   # 裁定段只剩最後 5 行；process 尾 10 行也不含 r30
}
@test "本波段印任務與本波已進行的時間，在線員工每位附等了 N min" {
  # 時間戳用「今天 00:00」與「今天 HH:00」湊：epoch→字串的轉換要 date -d／-r，兩者各自限定
  # GNU／BSD，測試也要能在別人的機器上跑。這樣算出來的分鐘數只靠 date +%H／%M，純算術。
  H=$(date +%H); M=$(date +%M)
  sed -i "1i $(date +%Y-%m-%d)T00:00 task-new login" "$d/process.md"
  echo "$(date +%Y-%m-%d)T$H:00 wave-open 1 base abc1234 members frontend(M)" >> "$d/process.md"
  printf 'login-frontend wC:p2 %s dev 1 1\n' "$(( $(date +%s) - 600 ))" > "$d/.panes"
  run dk-resume; [ "$status" -eq 0 ]
  [[ "$output" =~ 任務已進行\ ([0-9]+)h\ ([0-9]+)m（自\ task-new） ]] || { echo "no 任務已進行 line"; false; }
  tot=$(( 10#${BASH_REMATCH[1]} * 60 + 10#${BASH_REMATCH[2]} )); exp=$(( 10#$H * 60 + 10#$M ))
  [ "$tot" -ge "$exp" ] && [ "$tot" -le "$((exp+1))" ]   # 跨分鐘時容一分
  [[ "$output" =~ 本波已進行\ ([0-9]+)m（自\ wave-open） ]] || { echo "no 本波已進行 line"; false; }
  w=$(( 10#${BASH_REMATCH[1]} )); [ "$w" -ge "$((10#$M))" ] && [ "$w" -le "$((10#$M+1))" ]
  [[ "$output" == *"login-frontend(working 等了 10 min)"* ]]
}
@test "沒有開波時只印任務那行" {
  sed -i "1i $(date +%Y-%m-%d)T00:00 task-new login" "$d/process.md"
  sed -i 's/^DK_WAVE=.*/DK_WAVE=""/' "$d/.task.env"
  run dk-resume; [ "$status" -eq 0 ]
  [[ "$output" == *"任務已進行 "* ]]; [[ "$output" != *"本波已進行"* ]]
}

# --- 0.10.0：本波段之前印一張 .repos 表 ---------------------------------------

@test "resume 在本波段之前印倉庫段；單 repo 一列且不印前綴欄" {
  run dk-resume; [ "$status" -eq 0 ]
  printf '%s\n' "$output" | grep -qx '## 倉庫'
  printf '%s\n' "$output" | grep -qx "$WORKTREE_PATH"
  refute_grep -qx "main → $WORKTREE_PATH" <(printf '%s\n' "$output")
  a=$(printf '%s\n' "$output" | grep -n '^## 倉庫$' | cut -d: -f1)
  b=$(printf '%s\n' "$output" | grep -n '^## 本波$' | cut -d: -f1)
  [ "$a" -lt "$b" ]
}

@test "resume 多 repo 逐列印 <名> → <worktree>" {
  printf 'DK_REPOS="main=. api=%s"\n' "$PROJECT-api" >> "$DK_ROOT/settings.env"
  cat > "$d/.repos" <<R
main $PROJECT $PROJECT/.worktrees/login/main aaaaaaa
api $PROJECT-api $PROJECT/.worktrees/login/api bbbbbbb
R
  run dk-resume; [ "$status" -eq 0 ]
  printf '%s\n' "$output" | grep -qx "main → $PROJECT/.worktrees/login/main"
  printf '%s\n' "$output" | grep -qx "api → $PROJECT/.worktrees/login/api"
}

@test "resume 在還沒交棒（沒有 .repos）時印尚未交棒（開 tab 的字樣）並指向 --run" {
  rm -f "$d/.repos"
  run dk-resume; [ "$status" -eq 0 ]
  [[ "$output" == *"尚未交棒"* ]]; [[ "$output" == *"開 tab"* ]]; [[ "$output" == *"dk-leader login --run"* ]]
  refute_grep -F '開 workspace' <(printf '%s\n' "$output")
  [ "${#lines[@]}" -le 150 ]
}

@test "AC6: 已實體化時多印一行 tab: <DK_TASK_TAB>" {
  sed -i 's/^DK_ROOT_PANE=.*/DK_ROOT_PANE="wB:p1"\nDK_TASK_TAB="wB:t2"/' "$d/.task.env"
  run dk-resume; [ "$status" -eq 0 ]
  printf '%s\n' "$output" | grep -qx 'tab: wB:t2'
}

# ---- minorfix3 AC5：herdr 還原的 pane 沒有 DK_* -----------------------------------------------
proc_with() { # [KEY=VALUE…] → 起一個只帶這些環境變數的真背景行程，pid 放進 $pid
  env -i "$@" "$(command -v sleep)" 60 > /dev/null 2>&1 3>&- &
  pid=$!; echo "$pid" >> "$PROJECT/procs"
  local i=0
  while [[ "$(tr '\0' ' ' 2>/dev/null < "/proc/$pid/cmdline")" != *"sleep 60 " ]] && [ $i -lt 200 ]; do sleep 0.05; i=$((i+1)); done
}
pane_proc() { # PANE PID
  printf '{"result":{"process_info":{"pane_id":"%s","shell_pid":%s}}}\n' "$1" "$2" > "$HERDR_STUB_RESPONSES/pane_process-info.$1.json"
}
stop_procs() { local p; [ ! -f "$PROJECT/procs" ] || while read -r p; do kill "$p" 2>/dev/null || true; done < "$PROJECT/procs"; }

@test "minorfix3 AC5: pane 有 DK_AGENT 不提示；查不到（herdr 失敗、沒有 pid、行程不在）也不提示、不報錯" {
  [ -d /proc/self ] || skip "沒有 /proc"
  proc_with DK_AGENT=login-frontend; pane_proc wC:p2 "$pid"
  pane_proc wB:p10 999999999                     # 行程不在；wC:p3 走 stub 預設回應（沒有 shell_pid）
  run dk-resume; stop_procs; [ "$status" -eq 0 ]
  [[ "$output" != *"DK_AGENT 環境變數"* ]]
  [ "$(grep -c '^pane process-info --pane ' "$HERDR_STUB_LOG")" -eq 3 ]
  HERDR_STUB_FAIL="pane process-info" run dk-resume; [ "$status" -eq 0 ]
  [[ "$output" != *"DK_AGENT 環境變數"* ]]; [[ "$output" != *"stubbed_failure"* ]]
}
@test "minorfix3 AC5: 沒有 DK_AGENT 的 pane 印提示與重派法：dev（有、沒有 model 行）、計畫 reviewer、波 reviewer" {
  [ -d /proc/self ] || skip "沒有 /proc"
  printf 'login-reviewer-p2 wB:p11 %s review 2 2\nlogin-frontend-cart wB:p12 %s dev 1 1\n' "$(date +%s)" "$(date +%s)" >> "$d/.panes"
  printf '2026-09-10T11:04 model 1 login-frontend dev claude M sonnet/high\n2026-09-10T11:05 model 1 login-frontend dev codex L gpt-5.5/high resume\n' >> "$d/process.md"
  proc_with PATH=/usr/bin
  local p; for p in wC:p2 wB:p10 wB:p11 wB:p12; do pane_proc "$p" "$pid"; done
  run dk-resume; stop_procs; [ "$status" -eq 0 ]
  local head_="：pane 沒有 DK_AGENT 環境變數（多半是 herdr 重啟後還原的），dk-msg 與 guard 都不會動 —— "
  grep -qxF "⚠ login-frontend${head_}dk-spawn frontend --resume --kind codex --tier L --model gpt-5.5 --effort high" <<< "$output"
  grep -qxF "⚠ login-frontend-cart${head_}dk-spawn frontend cart --resume（原本帶過 --kind／--tier 等參數的要一起補）" <<< "$output"
  grep -qxF "⚠ login-reviewer-p2${head_}先 dk-wave-close --agent login-reviewer-p2，再 dk-brief-review 補派（該輪已裁定則 --recheck）" <<< "$output"
  grep -qxF "⚠ login-reviewer-a${head_}先 dk-wave-close --agent login-reviewer-a，再 dk-review 1 補派" <<< "$output"
  [[ "$output" != *"dk-spawn reviewer"* ]]; [[ "$output" != *"⚠ login-qa"* ]]
  [ "${#lines[@]}" -le 150 ]
  [ "$(printf '%s\n' "$output" | grep -n '^## 在線員工' | cut -d: -f1)" -lt "$(printf '%s\n' "$output" | grep -n '^⚠ ' | head -1 | cut -d: -f1)" ]
}
@test "minorfix3 AC5: 沒有開著的波時，波 reviewer 的重派寫 dk-review --task" {
  [ -d /proc/self ] || skip "沒有 /proc"
  sed -i 's/^DK_WAVE=.*/DK_WAVE=""/' "$d/.task.env"
  proc_with PATH=/usr/bin; pane_proc wB:p10 "$pid"
  run dk-resume; stop_procs; [ "$status" -eq 0 ]
  [[ "$output" == *"再 dk-review --task 補派"* ]]
}

# ---- autoq AC3：待決清單 ------------------------------------------------------------------------
@test "autoq AC3: 有未決項時開頭摘要印一行待決數，已決的不算；仍唯讀、≤150 行" {
  dk-pending add "甲" a b; dk-pending add --task - "乙" a b; dk-pending add --auth "放行"
  dk-pending drop 2 "不要了" >/dev/null
  before=$(cksum "$DK_ROOT/.sessions/pending.log" "$d/process.md")
  run dk-resume; [ "$status" -eq 0 ]; [ "${#lines[@]}" -le 150 ]
  [ "$(printf '%s\n' "$output" | grep -c '^待決：')" -eq 1 ]
  n=$(printf '%s\n' "$output" | grep -nx '待決：2 項（dk-pending 看清單）' | cut -d: -f1)
  [ "$n" -lt "$(printf '%s\n' "$output" | grep -n '^## brief$' | cut -d: -f1)" ]
  [ "$(cksum "$DK_ROOT/.sessions/pending.log" "$d/process.md")" = "$before" ]
}
@test "autoq AC3: 沒有未決項（沒有清單檔、或全部決定了）就不印，也不建清單檔" {
  run dk-resume; [ "$status" -eq 0 ]; [[ "$output" != *"待決："* ]]
  [ ! -e "$DK_ROOT/.sessions/pending.log" ]
  dk-pending add --task - "甲" a b; dk-pending answer 1A >/dev/null
  run dk-resume; [ "$status" -eq 0 ]; [[ "$output" != *"待決："* ]]
}

# --- clearchore AC1：已結案（沒有 .panes）的任務唯讀 -----------------------------

@test "clearchore AC1: 已結案任務照印看板，不寫任何檔、不改綁定、不叫回守望" {
  rm -f "$d/.panes"; echo other-task > "$DK_ROOT/.sessions/wB:p1"
  git -C "$PROJECT" add -A -f .dkbo; git -C "$PROJECT" commit -q -m snap
  unset DK_NO_WATCH   # 沒有唯讀的話，這裡會真的叫回守望、寫 .task.env 與 process.md
  run dk-resume login
  export DK_NO_WATCH=1
  [ "$status" -eq 0 ]
  [[ "$output" == *"# 使用者登入"* ]]; [[ "$output" == *"[ESCALATE] 修一次未好"* ]]
  grep -qx 'watch: 已結案' <<< "$output"
  [[ "$output" != *"No such file"* && "$output" != *"cannot open"* ]]
  [ "$(cat "$DK_ROOT/.sessions/wB:p1")" = other-task ]
  [ -z "$(git -C "$PROJECT" status --porcelain -- .dkbo)" ]
  [ -z "$(git -C "$PROJECT" status --porcelain --ignored -- .dkbo)" ]
}
@test "clearchore AC1: 進行中的任務照舊改綁定、叫回守望（DK_NO_WATCH 只印 disabled）" {
  echo other-task > "$DK_ROOT/.sessions/wB:p1"
  run dk-resume login; [ "$status" -eq 0 ]
  [ "$(cat "$DK_ROOT/.sessions/wB:p1")" = "$(basename "$d")" ]
  grep -qx 'watch: disabled (DK_NO_WATCH)' <<< "$output"
}

# --- subworker AC8 ---------------------------------------------------------------------
sub() { # 把 setup 的任務換成子代理模式、沒有 herdr
  sed -i 's/^DK_TASK_WORKERS=.*/DK_TASK_WORKERS="subagents"/' "$d/.task.env"; rm -f "$DK_ROOT/.sessions/wB:p1"
  no_herdr; claude_host sess-b
}
@test "subworker: dk-resume <短名> 沒有 herdr 也能用，重綁到目前 session" {
  sub; run dk-resume; [ "$status" -ne 0 ]
  run dk-resume login; [ "$status" -eq 0 ] || { echo "$output"; false; }
  [ "$(cat "$DK_ROOT/.sessions/cc-sess-b")" = "$(basename "$d")" ]
  run dk-resume; [ "$status" -eq 0 ]; [[ "$output" == *"## 你是 leader-login"* ]]; [ "${#lines[@]}" -le 150 ]
  [ -z "$(stub_calls)" ]
}
@test "subworker: 在線員工印 state 與最後一條 agent-id，提醒換過 session 要用 --resume 重派" {
  sub; now=$(date +%s)
  printf 'login-frontend subagent %s dev 0 0\nlogin-qa subagent %s review 0 0\n' "$((now - 90))" "$now" > "$d/.panes"
  printf '2026-09-10T12:00 agent-id login-frontend aaa1\n2026-09-10T12:01 agent-id login-frontend bbb2\n' >> "$d/process.md"
  run dk-resume login; [ "$status" -eq 0 ]
  on=$(sed -n '/^## 在線員工/,/^## BACKLOG/p' <<< "$output")
  grep -qx 'login-frontend state=working agent-id=bbb2 等了 1 min' <<< "$on" || { echo "$on"; false; }
  grep -qx 'login-qa state=（沒有 state） agent-id=（沒有記錄） 等了 0 min' <<< "$on" || { echo "$on"; false; }
  grep -q -- '--resume' <<< "$on"; refute_grep '^tab ' <<< "$on"; [[ "$output" != *"tab:"* ]]
}
@test "subworker: 還沒交棒的子代理任務，倉庫段不說開 tab" {
  sub; rm "$d/.repos"
  run dk-resume login; [ "$status" -eq 0 ]; [[ "$output" == *"尚未交棒"* ]]; [[ "$output" != *"開 tab"* ]]
}
@test "subworker: A 開題到 gate1、交棒，B 跑 dk-resume <短名> 後 dk-wave-open 1 成功" {
  no_herdr; claude_host sess-a
  p=$(dk-task-new pay "付款" --workers subagents); dk-process "brief-review skipped: 測試"; dk-task-new pay --gate1 >/dev/null
  fixture_brief "$p"; dk-leader pay --run >/dev/null
  export CLAUDE_CODE_SESSION_ID=sess-b
  run dk-wave-open 1; [ "$status" -ne 0 ]
  dk-resume pay >/dev/null
  run dk-wave-open 1; [ "$status" -eq 0 ] || { echo "$output"; false; }
}

# --- subworker 整枝評議：子代理與領導共用 session，帶名字的 dk-resume 不能改綁 ------------
snap() { find "$DK_ROOT" -type f -exec cksum {} + | sort; }
as_worker() { # [CMD…] — 帶派工檔那段環境變數
  env DK_TASK_DIR="$d" DK_ROLE=backend DK_AGENT=login-backend DK_LEADER=leader-login DK_ISOLATED=0 "$@"
}
@test "subworker review: 子代理 dk-resume <別的任務> 只看不綁，沒有 HERDR_PANE_ID" {
  sub; o=$(FIXTURE_WORKERS=subagents fixture_task other 別題)
  dk-resume login >/dev/null; before=$(snap)
  as_worker dk-resume other > "$BATS_TEST_TMPDIR/out" 2> "$BATS_TEST_TMPDIR/err"
  grep -q '任務 .*-other' "$BATS_TEST_TMPDIR/out"
  [ "$(wc -l < "$BATS_TEST_TMPDIR/err")" -eq 1 ]; grep -q '只看不改綁定' "$BATS_TEST_TMPDIR/err"
  [ "$(cat "$DK_ROOT/.sessions/cc-sess-b")" = "$(basename "$d")" ]
  [ "$(snap)" = "$before" ]
}
@test "subworker review: 子代理 dk-resume <別的任務> 只看不綁，有 HERDR_PANE_ID；別的任務是多窗格也不起守望" {
  o=$(fixture_task other 別題)   # panes 任務、.panes 在：照舊路徑會改綁並起守望
  sed -i 's/^DK_TASK_WORKERS=.*/DK_TASK_WORKERS="subagents"/' "$d/.task.env"
  claude_host sess-b; dk-resume login >/dev/null; before=$(snap)
  run as_worker dk-resume other; [ "$status" -eq 0 ] || { echo "$output"; false; }
  [[ "$output" == *只看不改綁定* ]]; grep -qx 'watch: 子代理只看不起守望' <<< "$output"
  [ "$(cat "$DK_ROOT/.sessions/wB:p1")" = "$(basename "$d")" ]
  [ "$(snap)" = "$before" ]
}
@test "subworker review: 對照 — 子代理模式的領導（DK_AGENT 空）與多窗格員工照舊改綁" {
  o=$(fixture_task other 別題)
  # 多窗格員工：自己的任務是 panes，綁自己 pane 的鍵
  run as_worker env HERDR_PANE_ID=wC:p9 dk-resume other; [ "$status" -eq 0 ] || { echo "$output"; false; }
  [[ "$output" != *只看不改綁定* ]]; [ "$(cat "$DK_ROOT/.sessions/wC:p9")" = "$(basename "$o")" ]
  sub; sed -i 's/^DK_TASK_WORKERS=.*/DK_TASK_WORKERS="subagents"/' "$o/.task.env"
  run env DK_TASK_DIR="$d" dk-resume other; [ "$status" -eq 0 ] || { echo "$output"; false; }
  [[ "$output" != *只看不改綁定* ]]; [ "$(cat "$DK_ROOT/.sessions/cc-sess-b")" = "$(basename "$o")" ]
}
