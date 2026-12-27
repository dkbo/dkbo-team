#!/usr/bin/env bats
load ../helpers
setup() { setup_project; }
teardown() { teardown_project; }

# 換成「在 Claude Code 裡、沒有 herdr」的環境：herdr 一被呼叫就記下來並 exit 97
no_herdr() {
  local v
  for v in ${!HERDR_ENV@} HERDR_PANE_ID HERDR_WORKSPACE_ID HERDR_TAB_ID; do unset "$v"; done
  export CLAUDECODE=1 CLAUDE_CODE_SESSION_ID=s1 HERDR_CALLED="$PROJECT/.herdr-called"
  : > "$HERDR_CALLED"
  mkdir -p "$PROJECT/.fakebin"
  # shellcheck disable=SC2016
  printf '#!/bin/sh\necho "$*" >> "$HERDR_CALLED"\nexit 97\n' > "$PROJECT/.fakebin/herdr"
  chmod +x "$PROJECT/.fakebin/herdr"
  export PATH="$PROJECT/.fakebin:$PATH"
}
set_staff() { sed -i "s/^DK_STAFF=.*/DK_STAFF=\"$1\"/" "$DK_ROOT/settings.env"; }
tdir() { echo "$DK_ROOT/tasks/$(date +%Y-%m-%d)-$1"; }
staff_of() { sed -n 's/^DK_TASK_STAFF="\(.*\)"$/\1/p' "$(tdir "$1")/.task.env"; }
queued() { mkdir -p "$DK_ROOT/.sessions/queue/$1"; echo running > "$DK_ROOT/.sessions/queue/$1/state"; }
lib() { bash -c '. "$DK_ROOT/lib/common.sh"; '"$1"; }
# 過了關卡①、可以交棒的子代理任務
approved_task() {
  dk-task-new "$1" "$2" --staff subagent >/dev/null 2>&1
  echo "2026-01-01T00:00 gate1 approved" >> "$(tdir "$1")/process.md"
}

# ── AC1 ──
@test "預設是 herdr；--staff subagent 可以逐次蓋過，值凍結並記 process" {
  dk-task-new one "一"
  [ "$(staff_of one)" = herdr ]
  grep -Eq '^[^ ]+ staff herdr$' "$(tdir one)/process.md"
  no_herdr
  dk-task-new two "二" --staff subagent
  [ "$(staff_of two)" = subagent ]
  grep -Eq '^[^ ]+ staff subagent$' "$(tdir two)/process.md"
  [ ! -s "$HERDR_CALLED" ]
}
@test "設定預設 subagent 生效，--staff herdr 蓋得回去" {
  set_staff subagent
  export CLAUDECODE=1
  dk-task-new one "一"; [ "$(staff_of one)" = subagent ]
  dk-task-new two "二" --staff herdr; [ "$(staff_of two)" = herdr ]
}
@test "開了之後改設定不影響這個任務，繼承的環境變數也蓋不過" {
  dk-task-new one "一"
  set_staff subagent
  export DK_TASK_STAFF=subagent
  run lib 'dk_task_staff; dk_task_env; dk_staff_sub && echo sub || echo not-sub'
  [ "$output" = "herdr
not-sub" ]
  # 舊任務沒有這個鍵＝herdr
  sed -i '/^DK_TASK_STAFF=/d' "$(tdir one)/.task.env"
  run lib 'dk_task_env; dk_staff_sub && echo sub || echo not-sub'
  [ "$output" = not-sub ]
}
@test "非法值擋下，不留資料夾" {
  run dk-task-new one "一" --staff tmux
  [ "$status" -ne 0 ]; [[ "$output" == *"tmux"* ]]; [ ! -e "$(tdir one)" ]
  run dk-task-new one "一" --staff
  [ "$status" -ne 0 ]; [ ! -e "$(tdir one)" ]
  set_staff nope
  run dk-task-new one "一"
  [ "$status" -ne 0 ]; [[ "$output" == *"DK_STAFF"* ]]; [ ! -e "$(tdir one)" ]
}
@test "--gate1 不收 --staff" {
  dk-task-new one "一"
  run dk-task-new one --gate1 --staff subagent
  [ "$status" -ne 0 ]; [[ "$output" == *"--staff"* ]]; [ "$(staff_of one)" = herdr ]
}

# ── AC2 ──
@test "佇列任務：設定預設 subagent 也照開 herdr 並說明；明給 subagent 擋下；沒設定就照舊" {
  set_staff subagent; queued one; queued two; queued three
  run dk-task-new one "一"
  [ "$status" -eq 0 ]; [[ "$output" == *"佇列"* ]]
  [ "$(staff_of one)" = herdr ]
  grep -Eq '^[^ ]+ staff herdr（.*佇列' "$(tdir one)/process.md"
  export CLAUDECODE=1
  run dk-task-new two "二" --staff subagent
  [ "$status" -ne 0 ]; [[ "$output" == *"佇列"* ]]; [ ! -e "$(tdir two)" ]
  set_staff herdr
  run dk-task-new three "三"
  [ "$status" -eq 0 ]; [ "$output" = "$(tdir three)" ]
}

# ── AC4 ──
@test "席位：有 HERDR_PANE_ID 用它，沒有就用 session id，都沒有是 none" {
  export CLAUDE_CODE_SESSION_ID=abc-1
  run lib dk_seat; [ "$output" = wB:p1 ]
  unset HERDR_PANE_ID
  run lib dk_seat; [ "$output" = cc-abc-1 ]
  export CLAUDE_CODE_SESSION_ID=../x
  run lib dk_seat; [ "$output" = cc-x ]
  unset CLAUDE_CODE_SESSION_ID
  run lib dk_seat; [ "$output" = none ]
}
@test "/clear 換了 session：訊息指向 dk-resume，跑過就重新綁定" {
  no_herdr
  dk-task-new one "一" --staff subagent
  [ "$(cat "$DK_ROOT/.sessions/cc-s1")" = "$(basename "$(tdir one)")" ]
  export CLAUDE_CODE_SESSION_ID=s2
  run dk-process hi
  [ "$status" -ne 0 ]; [[ "$output" == *"dk-resume <任務>"* ]]
  run dk-task-close --abandon x
  [ "$status" -ne 0 ]; [[ "$output" == *"dk-resume <任務>"* ]]
  run dk-resume one
  [ "$status" -eq 0 ]
  [ "$(cat "$DK_ROOT/.sessions/cc-s2")" = "$(basename "$(tdir one)")" ]
  dk-process hi
  [ ! -s "$HERDR_CALLED" ]
}
@test "不在 Claude Code 裡：開子代理任務、--gate1、--run、dk-resume 都擋下" {
  run dk-task-new one "一" --staff subagent
  [ "$status" -ne 0 ]; [[ "$output" == *"Claude Code"* ]]; [ ! -e "$(tdir one)" ]
  CLAUDECODE=1 dk-task-new one "一" --staff subagent
  for c in "dk-task-new one --gate1" "dk-leader one --run" "dk-resume one"; do
    run $c
    [ "$status" -ne 0 ]; [[ "$output" == *"Claude Code"* ]]
  done
}
@test "席位綁著子代理任務時，沒有 herdr 照樣開不了 herdr 任務" {
  no_herdr
  dk-task-new one "一" --staff subagent
  run dk-task-new two "二"
  [ "$status" -ne 0 ]; [[ "$output" == *"--staff subagent"* ]]; [ ! -e "$(tdir two)" ]
}
@test "換了 session 直接跑 --gate1：認得指名的任務並綁上席位" {
  no_herdr
  dk-task-new one "一" --staff subagent
  export CLAUDE_CODE_SESSION_ID=s2
  run dk-task-new one --gate1
  [ "$status" -ne 0 ]; [[ "$output" == *"計畫審查"* ]]   # 是關卡的閘在擋，不是 herdr
  [ "$(cat "$DK_ROOT/.sessions/cc-s2")" = "$(basename "$(tdir one)")" ]
}

# ── dk_staff_dev_done、dk_staff_kind_check ──
@test "dev 交齊：上一波留下的 done 不算，沒有快照算已交，待命的不看" {
  d=$(FIXTURE_STAFF=subagent fixture_task login "登入"); fixture_brief "$d"
  sed -i 's/^| 1 | 實作 | qa .*/| 1 | 待命 | frontend-cart | 修 | S | 可用 | |/' "$d/brief.md"
  mkdir -p "$d/.blocked"; echo 'status: done' > "$d/state/backend.md"
  run lib "dk_staff_dev_done '$d' 1"; [ "$status" -ne 0 ]        # 還沒派
  echo "login-backend sub:a1 1 dev 1 1" > "$d/.panes"
  cksum < "$d/state/backend.md" > "$d/.blocked/login-backend.spawn"
  run lib "dk_staff_dev_done '$d' 1"; [ "$status" -ne 0 ]        # 內容沒變＝上一波的
  printf 'status: done\nwave: 1\n' > "$d/state/backend.md"
  run lib "dk_staff_dev_done '$d' 1"; [ "$status" -eq 0 ]
  cksum < "$d/state/backend.md" > "$d/.blocked/login-backend.spawn"; rm "$d/.blocked/login-backend.spawn"
  run lib "dk_staff_dev_done '$d' 1"; [ "$status" -eq 0 ]
  echo 'status: working' > "$d/state/backend.md"
  run lib "dk_staff_dev_done '$d' 1"; [ "$status" -ne 0 ]
  run lib "dk_staff_dev_done '$d' 9"; [ "$status" -ne 0 ]        # 沒有 dev 的波
}
@test "kind 不是 claude：講出是誰、哪個 kind、兩條出路" {
  run lib 'dk_staff_kind_check codex reviewer-a'
  [ "$status" -ne 0 ]
  [[ "$output" == *reviewer-a* && "$output" == *codex* && "$output" == *"--kind claude"* && "$output" == *herdr* ]]
  run lib 'dk_staff_kind_check claude x'; [ "$status" -eq 0 ]
}

# ── AC6：dk-brief-check ──
@test "brief-check：審查欄 kinds 含非 claude 是 FAIL，預設名單與角色 kind 只 WARN" {
  d=$(FIXTURE_STAFF=subagent fixture_task login "登入"); fixture_brief "$d"
  run dk-brief-check "$d/brief.md"
  [ "$status" -eq 1 ]
  [[ "$output" == *"FAIL 波次表 2"*codex* ]]
  sed -i 's/kinds: claude codex/kinds: claude/' "$d/brief.md"
  sed -i 's/^DK_REVIEW_KINDS=.*/DK_REVIEW_KINDS="claude codex"/' "$DK_ROOT/settings.env"
  sed -i 's/^kind: .*/kind: agy/' "$DK_ROOT/roles/backend.md"
  run dk-brief-check "$d/brief.md"
  [ "$status" -eq 0 ]
  [[ "$output" == *"WARN 波次表 1"*"--kinds claude"* ]]
  [[ "$output" == *"WARN 波次表 1 backend"*agy*"--kind claude"* ]]
  [[ "$output" != *"WARN 波次表 2"* ]]
}
@test "brief-check：herdr 任務不查 kind" {
  d=$(fixture_task login "登入"); fixture_brief "$d"
  sed -i 's/^DK_REVIEW_KINDS=.*/DK_REVIEW_KINDS="claude codex"/' "$DK_ROOT/settings.env"
  run dk-brief-check "$d/brief.md"
  [ "$status" -eq 0 ]; [[ "$output" != *"--kind"* ]]
}

# ── AC8 ──
@test "--run：切 worktree、跑依賴鉤子、寫紀錄，不碰 herdr；重跑不重做" {
  no_herdr
  approved_task one "一"; d=$(tdir one)
  sed -i 's/^DK_SETUP_CMD=.*/DK_SETUP_CMD="touch setup-ran"/' "$DK_ROOT/settings.env"
  export CLAUDE_CODE_SESSION_ID=s2
  run dk-leader one --run
  [ "$status" -eq 0 ]
  wt="$PROJECT/.worktrees/one"
  [ -f "$wt/setup-ran" ]; [ -f "$d/.repos" ]
  grep -q "^DK_WORKTREE=\"$wt\"" "$d/.task.env"
  grep -Eq '^DK_BASE="[0-9a-f]{40}"' "$d/.task.env"
  grep -q '^DK_TASK_TAB=""' "$d/.task.env"
  grep -Eq '^[^ ]+ materialize repos main$' "$d/process.md"
  grep -Eq '^[^ ]+ handoff run-leader subagent$' "$d/process.md"
  [ "$(cat "$DK_ROOT/.sessions/cc-s2")" = "$(basename "$d")" ]
  cp "$d/process.md" "$PROJECT/before"
  run dk-leader one --run
  [ "$status" -eq 0 ]; [[ "$output" == *"已交棒"* ]]
  cmp "$d/process.md" "$PROJECT/before"
  [ ! -s "$HERDR_CALLED" ]
}
@test "--run 失敗會還原：沒有 .repos、DK_WORKTREE 還是空的，排除後可重跑" {
  no_herdr
  approved_task one "一"; d=$(tdir one)
  git -C "$PROJECT" branch dk/one
  run dk-leader one --run
  [ "$status" -ne 0 ]
  [ ! -e "$d/.repos" ]; grep -q '^DK_WORKTREE=""' "$d/.task.env"; refute_grep 'handoff' "$d/process.md"
  git -C "$PROJECT" branch -D dk/one
  run dk-leader one --run
  [ "$status" -eq 0 ]; [ -f "$d/.repos" ]
}

@test "--run 在依賴鉤子裡被停掉也會還原；強制停掉留下的半套會講怎麼收" {
  no_herdr
  approved_task one "一"; d=$(tdir one)
  # shellcheck disable=SC2016
  sed -i 's/^DK_SETUP_CMD=.*/DK_SETUP_CMD='"'"'touch "$PROJECT\/hook-on"; sleep 1'"'"'/' "$DK_ROOT/settings.env"
  dk-leader one --run > "$PROJECT/out" 2>&1 3>&- & pid=$!
  i=0; while [ ! -e "$PROJECT/hook-on" ] && [ "$i" -lt 100 ]; do sleep 0.1; i=$((i+1)); done
  kill -TERM "$pid"; rc=0; wait "$pid" || rc=$?
  [ "$rc" -ne 0 ]; grep -q '被中斷.*已還原' "$PROJECT/out"
  [ ! -e "$d/.repos" ]; [ ! -e "$PROJECT/.worktrees/one" ]
  echo "main $PROJECT $PROJECT/.worktrees/one abc" > "$d/.repos"
  run dk-leader one --run
  [ "$status" -ne 0 ]; [[ "$output" == *"切到一半"*".worktrees/one"* ]]
  refute_grep handoff "$d/process.md"
}

@test "--run 帶 --kind、--model、--effort 會明講沒作用；沒帶就不提" {
  no_herdr
  approved_task one "一"; approved_task two "二"
  run dk-leader one --run --model opus
  [ "$status" -eq 0 ]; [[ "$output" == *"--model"*"沒有作用"* ]]
  run dk-leader two --run
  [ "$status" -eq 0 ]; [[ "$output" != *"沒有作用"* ]]
}
@test "已結案的任務：--run 擋下，--run 與 --gate1 都不搶席位" {
  no_herdr
  approved_task one "一"; dk-leader one --run; dk-task-close --abandon x
  dk-task-new two "二" --staff subagent
  run dk-leader one --run
  [ "$status" -ne 0 ]; [[ "$output" == *"已結案"* ]]
  run dk-task-new one --gate1
  [ "$(cat "$DK_ROOT/.sessions/cc-s1")" = "$(basename "$(tdir two)")" ]
}
@test "dk-session：在 herdr 裡交棒過的子代理任務是執行領導" {
  d=$(FIXTURE_STAFF=subagent fixture_task login "登入"); export CLAUDECODE=1
  hook() { echo '{"hook_event_name":"SessionStart","source":"compact","session_id":"s"}' | DK_SESSION_BOARD_SEC=20 "$DK_ROOT/hooks/dk-session"; }
  run hook; [[ "$output" == *"規劃領導"* ]]
  echo "2026-01-01T00:00 handoff run-leader subagent" >> "$d/process.md"
  run hook; [[ "$output" == *"執行領導"*"skills/run/SKILL.md"* ]]
}

# ── AC10 ──
@test "子代理任務不起守望：沒有 pid，恢復包也講明" {
  no_herdr; unset DK_NO_WATCH
  run dk-task-new one "一" --staff subagent
  [ "$status" -eq 0 ]; [[ "$output" == *"守望"* ]]
  run dk-resume one
  [ "$status" -eq 0 ]; [[ "$output" == *"沒有守望"* ]]
  grep -q '^DK_WATCH_PID=""' "$(tdir one)/.task.env"
  grep -q '^DK_EVENTS_PID=""' "$(tdir one)/.task.env"
  run pgrep -f "$PROJECT/.dkbo/bin/dk-watch"; [ -z "$output" ]
}
@test "dk-resume：在線員工看 state，並印換了 session 要怎麼重派" {
  d=$(FIXTURE_STAFF=subagent fixture_task login "登入"); fixture_brief "$d"
  no_herdr
  echo "login-backend sub:a1 $(date +%s) dev 1 1" > "$d/.panes"
  echo 'status: working' > "$d/state/backend.md"
  echo "2026-01-01T00:00 model 1 login-backend backend claude M sonnet/high" >> "$d/process.md"
  run dk-resume login
  [ "$status" -eq 0 ]
  [[ "$output" == *"login-backend(working"* ]]
  [[ "$output" == *"dk-spawn backend --resume --kind claude --tier M --model sonnet --effort high"* ]]
  # 這一輪已交件的不用重派；上一波留下的 done 不算
  mkdir -p "$d/.blocked"; echo 'status: done' > "$d/state/backend.md"
  run dk-resume login
  [[ "$output" == *"login-backend：已交件"* && "$output" != *"--resume"* ]]
  # 領導又送了一則、他還沒回：交過也要重派
  echo "2026-01-01T00:00 leader-login -> login-backend [BUG] 空密碼沒擋" > "$d/messages.log"
  run dk-resume login
  [[ "$output" == *"dk-spawn backend --resume"* && "$output" != *"已交件"* ]]
  : > "$d/messages.log"
  cksum < "$d/state/backend.md" > "$d/.blocked/login-backend.spawn"
  run dk-resume login
  [[ "$output" == *"dk-spawn backend --resume"* ]]
  [ ! -s "$HERDR_CALLED" ]
}

# ── 結案 ──
@test "席位綁著別的任務時結案，不動那個綁定" {
  no_herdr
  dk-task-new one "一" --staff subagent; dk-task-new two "二" --staff subagent
  DK_TASK_DIR="$(tdir one)" dk-task-close --abandon x
  [ "$(cat "$DK_ROOT/.sessions/cc-s1")" = "$(basename "$(tdir two)")" ]
}
@test "--auto 被退回也不叫 herdr" {
  no_herdr
  git -C "$PROJECT" add -A >/dev/null; git -C "$PROJECT" commit -qm base
  approved_task one "一"; dk-leader one --run
  printf '# 結案\n結果：   分支：x\n' > "$(tdir one)/report.md"
  run dk-task-close --auto
  [ "$status" -eq 6 ]; [[ "$output" == *"auto-declined"* ]]
  [ ! -s "$HERDR_CALLED" ]
}
@test "dk-task-close：放棄時清掉這個任務的每個 session 綁定，別的任務不動" {
  no_herdr
  dk-task-new one "一" --staff subagent
  export CLAUDE_CODE_SESSION_ID=s2; dk-resume one >/dev/null
  echo other > "$DK_ROOT/.sessions/cc-s3"
  run dk-task-close --abandon "不做了"
  [ "$status" -eq 0 ]
  [ ! -e "$DK_ROOT/.sessions/cc-s1" ]; [ ! -e "$DK_ROOT/.sessions/cc-s2" ]; [ -e "$DK_ROOT/.sessions/cc-s3" ]
  [ ! -s "$HERDR_CALLED" ]
}

# ── AC3：整條流程，一次 herdr 都不能叫 ──
report() { # FILE 結論
  mkdir -p "$(dirname "$1")"; printf '# 報告\n## 規格合規\n✅\n## Important\n無\n## Minor\n無\n## 結論\n%s\n' "$2" > "$1"
}
one_wave_brief() { # DIR — 一位 dev、一波、自動合併
  cat > "$1/brief.md" <<'B'
# 一
結案方式：自動合併

## 目標（≤3 行）
加一支。

## 全域約束
無

## 驗收標準
- [ ] AC1 有 src/a.sh

## 檔案所有權
| 成員 | 可改 | 只讀 |
|---|---|---|
| backend | src/** | — |

## 共用契約
無

## 波次表
| 波 | 型態 | 成員 | 做什麼 | 難度 | 完成條件 | 審查 |
|---|---|---|---|---|---|---|
| 1 | 實作 | backend | AC1 | M | 測試過 | 預設 |
B
  printf '# 需求\n加一支 a.sh\n' > "$1/request.md"
}
dev_done() { # DIR — 員工做的事：改檔、寫 state 與報告、照派工單的寫法回報
  local wt; wt=$(sed -n 's/^DK_WORKTREE="\(.*\)"$/\1/p' "$1/.task.env")
  mkdir -p "$wt/src"; echo 'echo a' > "$wt/src/a.sh"
  printf 'status: done\nwave: 1\ncurrent: 完成\ntouched:\n  - src/a.sh\nreport: state/backend.report.md\n' > "$1/state/backend.md"
  printf '# 報告\n## 做了什麼\n加 a.sh\n## 測試\n### 紅\ntest -f src/a.sh\nexit 1\n### 綠\ntest -f src/a.sh\nexit 0\n## 自我審查\n無\n## 疑慮\n無\n' > "$1/state/backend.report.md"
  DK_TASK_DIR="$1" dk-msg --as backend leader "[DONE] 好了"
}
# 開任務到開波（計畫審查兩輪、關卡①、交棒）
plan_to_wave() { # SHORT 名稱
  d=$(dk-task-new "$1" "$2" --staff subagent 2>/dev/null); one_wave_brief "$d"
  dk-brief-check
  dk-brief-review
  report "$d/state/reviewer-p1.report.md" "要改 1 處"; echo 'status: done' > "$d/state/reviewer-p1.md"
  DK_TASK_DIR="$d" dk-msg --as reviewer-p1 leader "[DONE] 第 1 輪"
  dk-process "brief-review verdict p1: 要改 1 處（改好了）"
  dk-spawn --started reviewer-p1 a0
  dk-brief-review --recheck
  report "$d/state/reviewer-p1.r2.report.md" "可以開工"; printf 'status: done\nr2\n' > "$d/state/reviewer-p1.md"
  dk-process "brief-review verdict p1: ok"
  dk-wave-close --agent "$1-reviewer-p1"
  dk-task-new "$1" --gate1
  dk-leader "$1" --run
  dk-wave-open 1
}
@test "整條流程沒有 herdr 也跑得完：開任務、計畫審查、開波、派工、審查、結波、自動合併" {
  no_herdr; unset DK_NO_WATCH
  sed -i 's/^DK_TEST_CMD=.*/DK_TEST_CMD="test -f src\/a.sh"/' "$DK_ROOT/settings.env"
  git -C "$PROJECT" add -A >/dev/null; git -C "$PROJECT" commit -qm base
  plan_to_wave one "一"
  dk-spawn backend
  dk-spawn --started backend a1
  dk-resume | grep -q 'one-backend('
  dk-msg backend "[TASK] 補一條"
  dev_done "$d"
  grep -Eq ' dev-done wave 1( |$)' "$d/process.md"
  dk-review-pack 1
  dk-review 1
  for r in $(sed -n 's/^one-\(reviewer-[a-z]\) .*/\1/p' "$d/.panes"); do
    report "$d/state/$r.report.md" "可以"; echo 'status: done' > "$d/state/$r.md"
    DK_TASK_DIR="$d" dk-msg --as "$r" leader "[DONE] review 波 1: Important 0 條"
    v="${v:+$v / }${r#reviewer-}: ok"
  done
  dk-process "review 1 verdict $v"
  dk-wave-close
  [ ! -s "$d/.panes" ]
  dk-process "review task skipped: 單波，波審查即整枝評議"
  printf '# 一 結案\n結果：   分支：dk/one\n## 未完成 / 遺留\n無\n## 時間\n' > "$d/report.md"
  run dk-task-close --auto
  echo "$output"
  [ "$status" -eq 0 ]; [[ "$output" == *"merged "* ]]
  [ -f "$PROJECT/src/a.sh" ]; [ ! -e "$PROJECT/.worktrees/one" ]; [ ! -e "$DK_ROOT/.sessions/cc-s1" ]
  [ ! -s "$HERDR_CALLED" ] || { cat "$HERDR_CALLED"; false; }
}
@test "手動合併與開工後放棄也不叫 herdr" {
  no_herdr
  git -C "$PROJECT" add -A >/dev/null; git -C "$PROJECT" commit -qm base
  for s in one two; do
    approved_task "$s" "任務 $s"; dk-leader "$s" --run
    d=$(tdir "$s"); printf '# 結案\n結果：   分支：x\n' > "$d/report.md"
    if [ "$s" = one ]; then
      echo x > "$PROJECT/.worktrees/one/x"; git -C "$PROJECT/.worktrees/one" add x; git -C "$PROJECT/.worktrees/one" commit -qm x
      dk-task-close
      [ -f "$PROJECT/x" ]
    else dk-task-close --abandon "不做了"; [ ! -e "$PROJECT/.worktrees/two" ]; fi
  done
  [ ! -s "$HERDR_CALLED" ]
}
@test "夾具清掉 CLAUDE_CONFIG_DIR：測試不受跑的地方影響" {
  run env CLAUDE_CONFIG_DIR=/x CLAUDECODE=1 bash -c '. "$1"; setup_project; echo "[${CLAUDE_CONFIG_DIR:-}${CLAUDECODE:-}]"; teardown_project' _ "$REPO_ROOT/tests/helpers.bash"
  [[ "$output" == *"[]"* ]]
}
