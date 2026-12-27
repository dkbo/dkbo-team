load ../helpers
# 子代理模式（AC1–AC8）。herdr 樁在這裡一被呼叫就失敗：子代理任務不得碰 herdr。
setup() {
  setup_project
  git -C "$PROJECT" config user.name t
  # 不讓夾具的未追蹤 .dkbo/ 與紀錄檔干擾主樹快照與合併
  printf '.herdr-*\n.account-state/\n.xdg-state/\nnoherdr/\n' >> "$PROJECT/.git/info/exclude"
  git -C "$PROJECT" add .dkbo >/dev/null; git -C "$PROJECT" commit -qm dkbo
  unset CLAUDE_CODE_EFFORT_LEVEL
}
teardown() { teardown_project; }

no_herdr() { # 拿掉 herdr 環境；stub 換成「呼叫即失敗」
  unset HERDR_ENV HERDR_PANE_ID HERDR_WORKSPACE_ID HERDR_TAB_ID
  mkdir -p "$PROJECT/noherdr"
  printf '#!/usr/bin/env bash\necho "$*" >> "%s/.herdr-forbidden"\nexit 99\n' "$PROJECT" > "$PROJECT/noherdr/herdr"
  chmod +x "$PROJECT/noherdr/herdr"; export PATH="$PROJECT/noherdr:$PATH"
}
no_herdr_calls() { refute test -e "$PROJECT/.herdr-forbidden"; [ ! -s "$HERDR_STUB_LOG" ]; }
new_sub() { dk-task-new login 使用者登入 --staff subagent >/dev/null; d="$DK_ROOT/tasks/$(date +%Y-%m-%d)-login"; }
sub_task() { no_herdr; new_sub; fixture_brief "$d"; sed -i 's/kinds: claude codex/預設/' "$d/brief.md"; }
run_task() { # 實體化並開第 1 波
  sub_task; dk-process "gate1 approved"; dk-leader login --run >/dev/null; wt="$PROJECT/.worktrees/login"
  dk-wave-open 1 >/dev/null
}
done_state() { # AGENT_SHORT — 寫好 done 的 state 與報告
  printf 'status: done\nwave: 1\ntouched: []\nreport: state/%s.report.md\n' "$1" > "$d/state/$1.md"
  printf '## 做了什麼\nx\n## 測試\n### 紅\n不適用: x\n### 綠\n不適用: x\n' > "$d/state/$1.report.md"
}

@test "AC1 預設 panes：只多 DK_STAFF 鍵，process 不記 staff；settings 有 DK_STAFF_MODE" {
  grep -q '^DK_STAFF_MODE="panes"' "$DK_ROOT/settings.env"
  run dk-task-new login 登入; [ "$status" -eq 0 ]
  d="$DK_ROOT/tasks/$(date +%Y-%m-%d)-login"
  grep -q '^DK_STAFF="panes"$' "$d/.task.env"; refute_grep ' staff ' "$d/process.md"
}
@test "AC1 --staff 覆蓋設定並凍結；帶 --staff 就記 process；其他值被拒" {
  run dk-task-new a 甲 --staff panes; [ "$status" -eq 0 ]; grep -q ' staff panes$' "$DK_ROOT"/tasks/*-a/process.md
  run dk-task-new b 乙 --staff tmux; [ "$status" -eq 1 ]; [[ "$output" == *"--staff"* ]]
  echo 'DK_STAFF_MODE="nope"' >> "$DK_ROOT/settings.env"
  run dk-task-new b 乙; [ "$status" -eq 1 ]; [[ "$output" == *DK_STAFF_MODE* ]]
  echo 'DK_STAFF_MODE="subagent"' >> "$DK_ROOT/settings.env"
  run dk-task-new c 丙; [ "$status" -eq 0 ]; d=$(echo "$DK_ROOT"/tasks/*-c)
  grep -q '^DK_STAFF="subagent"$' "$d/.task.env"; grep -q ' staff subagent$' "$d/process.md"
  echo 'DK_STAFF_MODE="panes"' >> "$DK_ROOT/settings.env"
  grep -q '^DK_STAFF="subagent"$' "$d/.task.env"
}
@test "AC1 沒有 DK_STAFF 鍵的舊任務是 panes，不吃繼承的 DK_STAFF" {
  d=$(fixture_task login 登入); export DK_STAFF=subagent
  run dk-spawn qa; [ "$status" -eq 0 ]; grep -q '^agent start login-qa ' "$HERDR_STUB_LOG"
}
@test "AC2 沒有 herdr 走完整串" {
  export DK_PR_BASE=""
  sub_task
  printf '## 做什麼\n做登入\n' > "$d/request.md"
  dk-brief-check
  dk-brief-review
  dk-sub id reviewer-p1 ag1; done_state reviewer-p1
  printf '## 結論\n可以開工\n' >> "$d/state/reviewer-p1.report.md"; dk-sub done reviewer-p1
  dk-process "brief-review verdict p1: 要改 0 處"
  dk-wave-close --agent login-reviewer-p1
  run dk-brief-review --recheck; [ "$status" -eq 0 ]
  done_state reviewer-p2; printf '## 結論\n可以開工\n' > "$d/state/reviewer-p2.r2.report.md"
  dk-process "brief-review verdict p2: 要改 0 處"
  dk-wave-close --agent login-reviewer-p2
  dk-task-new login --gate1
  dk-leader login --run
  run dk-leader login --run; [ "$status" -eq 0 ]
  dk-wave-open 1
  dk-spawn backend; dk-spawn qa
  wt="$PROJECT/.worktrees/login"; mkdir -p "$wt/src/api"; echo x > "$wt/src/api/a.ts"
  done_state backend; sed -i 's#^touched: \[\]#touched:\n  - src/api/a.ts#' "$d/state/backend.md"; done_state qa
  dk-sub done backend; dk-sub done qa
  dk-review-pack 1
  dk-review
  done_state reviewer-a; dk-sub done reviewer-a
  dk-process "review 1 verdict a: ok"
  dk-wave-close
  printf '# x\n結果：待定\n' > "$d/report.md"
  run dk-task-close; [ "$status" -eq 0 ]; [[ "$output" == *merged* ]]
  [ -f "$PROJECT/src/api/a.ts" ]; refute test -e "$DK_ROOT/.sessions/subagent"
  no_herdr_calls
}
@test "AC3 派工單、model/effort、process 行、.panes 列" {
  run_task
  run dk-spawn backend --tier L; [ "$status" -eq 0 ]
  [[ "$output" == *"model=opus effort=medium"* ]]; [[ "$output" == *"subagent_type=general-purpose"* ]]
  grep -q ' spawn login-backend (claude L)$' "$d/process.md"
  grep -q ' model 1 login-backend dev claude L opus/medium$' "$d/process.md"
  grep -Eq '^login-backend sub [0-9]+ dev 1 0$' "$d/.panes"
  s="$d/spawn/login-backend.md"
  grep -qF "$DK_ROOT/roles/backend.md" "$s"; grep -qF "$d/state/backend.md" "$s"; grep -q '不要跑 dk-msg' "$s"; grep -q '禁止再開子代理' "$s"
  run dk-spawn qa --model haiku --effort low; [[ "$output" == *"model=haiku effort=low"* ]]; [[ "$output" != *CLAUDE_CODE_EFFORT_LEVEL* ]]
  CLAUDE_CODE_EFFORT_LEVEL=max run dk-spawn frontend; [[ "$output" == *"CLAUDE_CODE_EFFORT_LEVEL=max"* ]]
  no_herdr_calls
}
@test "AC3 --resume／--handoff 換列、作廢舊 ID、第一步要停掉它" {
  run_task; dk-spawn backend >/dev/null 2>&1
  run dk-spawn backend; [ "$status" -eq 1 ]; [[ "$output" == *--resume* ]]
  dk-sub id backend ag-old
  run dk-spawn backend --resume; [ "$status" -eq 0 ]
  [ "${lines[0]}" = "dk-spawn: 第一步：先停掉舊的子代理 TaskStop ag-old" ]
  [ "$(grep -c '^login-backend ' "$d/.panes")" = 1 ]; grep -q 續作 "$d/spawn/login-backend.md"
  run dk-msg backend "[TASK] x"; [ "$status" -ne 0 ]
  run dk-spawn backend --handoff 修不好; [ "$status" -eq 0 ]; [[ "$output" != *TaskStop* ]]; grep -q 接手 "$d/spawn/login-backend.md"
}
@test "AC4 非 claude 一律在派任何人之前失敗" {
  run_task
  run dk-spawn backend --kind codex; [ "$status" -eq 1 ]; [[ "$output" == *"--kind"* ]]
  sed -i 's/^kind: claude/kind: codex/' "$DK_ROOT/roles/qa.md"
  run dk-spawn qa; [ "$status" -eq 1 ]; [[ "$output" == *"roles/qa.md"* ]]
  mkdir -p "$d/waves"; echo x > "$d/waves/1.diff"
  run dk-review --kinds "claude codex"; [ "$status" -eq 1 ]; [[ "$output" == *"--kinds"* ]]
  echo 'DK_REVIEW_KINDS="claude agy"' >> "$DK_ROOT/settings.env"
  dk-kind down agy >/dev/null 2>&1 || true   # 熔斷過濾之前就要檢查
  run dk-review; [ "$status" -eq 1 ]; [[ "$output" == *DK_REVIEW_KINDS* ]]
  sed -i 's/^kind: codex/kind: claude/' "$DK_ROOT/roles/qa.md"   # 不然計畫審查前的 dk-brief-check 先擋
  printf 'x\n' > "$d/request.md"
  run dk-brief-review; [ "$status" -eq 1 ]; [[ "$output" == *DK_REVIEW_KINDS* ]]
  run dk-brief-review --recheck --kinds codex; [ "$status" -eq 1 ]; [[ "$output" == *"--kinds"* ]]
  sed -i 's/| 測試過 | 預設 |$/| 測試過 | kinds: claude codex |/' "$d/brief.md"
  run dk-brief-check; [ "$status" -eq 1 ]; [[ "$output" == *"子代理任務只能用 claude"* ]]
  refute test -e "$d/spawn"; [ ! -s "$d/.panes" ]
}
@test "AC4 DK_LEADER_KIND 非 claude 拒建子代理任務" {
  echo 'DK_LEADER_KIND="codex"' >> "$DK_ROOT/settings.env"
  run dk-task-new login 登入 --staff subagent; [ "$status" -eq 1 ]; [[ "$output" == *DK_LEADER_KIND* ]]
  refute compgen -G "$DK_ROOT/tasks/*-login"
}
@test "AC5 佇列任務一律 panes" {
  mkdir -p "$DK_ROOT/.sessions/queue/login"
  run dk-task-new login 登入 --staff subagent; [ "$status" -eq 1 ]; [[ "$output" == *佇列* ]]
  echo 'DK_STAFF_MODE="subagent"' >> "$DK_ROOT/settings.env"
  run dk-task-new login 登入; [ "$status" -eq 0 ]; [[ "$output" == *"佇列任務一律 panes"* ]]
  d=$(echo "$DK_ROOT"/tasks/*-login)
  grep -q '^DK_STAFF="panes"$' "$d/.task.env"; grep -q ' staff panes（佇列任務' "$d/process.md"
}
@test "AC6 dk-msg：有 ID 印 SendMessage，沒有就非零；不碰 herdr" {
  run_task; dk-spawn backend >/dev/null 2>&1
  run dk-msg backend "[TASK] 補報告，見 state/backend.md"; [ "$status" -ne 0 ]
  [[ "$output" == *"dk-sub id"* ]]; [[ "$output" == *"--resume"* ]]; [[ "$output" == *"dk-wave-close --agent"* ]]
  grep -q 'UNDELIVERED' "$d/messages.log"
  dk-sub id backend ag1
  run dk-msg backend "[TASK] 補報告，見 state/backend.md"; [ "$status" -eq 0 ]
  [[ "$output" == *"SendMessage 給 ag1"* ]]; [[ "$output" == *"$d/state/backend.md"* ]]; [[ "$output" == *"不要跑 dk-msg"* ]]
  grep -q 'leader-login -> login-backend \[TASK\]' "$d/messages.log"
  run dk-msg leader "[ESCALATE] x"; [ "$status" -eq 0 ]
  no_herdr_calls
}
@test "AC6 dk-sub done 的檢查與 dev-done（待命不算、返工再記）" {
  run_task
  sed -i 's#^| 1 | 實作 | qa .*#&\n| 1 | 實作 | frontend | 做 | M | 過 | |\n| 1 | 待命 | it | 做 | M | 過 | |#' "$d/brief.md"
  run dk-sub done backend; [ "$status" -ne 0 ]; [[ "$output" == *".panes"* ]]
  dk-spawn backend >/dev/null 2>&1; dk-spawn frontend >/dev/null 2>&1; dk-spawn qa >/dev/null 2>&1
  run dk-sub done backend; [ "$status" -ne 0 ]; [[ "$output" == *"status: done"* ]]
  printf 'status: done\ntouched: []\n' > "$d/state/backend.md"
  run dk-sub done backend; [ "$status" -ne 0 ]; [[ "$output" == *report* ]]; refute_grep ' sub-done ' "$d/process.md"
  done_state backend; dk-sub done backend; refute_grep ' dev-done ' "$d/process.md"
  grep -q 'login-backend -> leader-login \[DONE\]' "$d/messages.log"
  done_state frontend; dk-sub done frontend
  grep -q ' dev-done wave 1 (2: backend, frontend)$' "$d/process.md"
  done_state qa; dk-sub done qa; [ "$(grep -c ' dev-done ' "$d/process.md")" = 1 ]
  dk-sub done backend; [ "$(grep -c ' dev-done ' "$d/process.md")" = 2 ]
  dk-spawn frontend --resume >/dev/null 2>&1; dk-sub done backend; [ "$(grep -c ' dev-done ' "$d/process.md")" = 2 ]
}
@test "AC7 同時只能一個子代理任務；沒有 pane id 找得到；resume 重綁；不起守望" {
  sub_task
  run dk-task-new other 別的 --staff subagent; [ "$status" -eq 1 ]; [[ "$output" == *"$(basename "$d")"* ]]
  run dk-process hello; [ "$status" -eq 0 ]; grep -q hello "$d/process.md"
  rm "$DK_ROOT/.sessions/subagent"
  run dk-process x; [ "$status" -ne 0 ]
  run dk-resume login; [ "$status" -eq 0 ]; [[ "$output" == *"子代理模式不啟動守望"* ]]
  [ "$(cat "$DK_ROOT/.sessions/subagent")" = "$(basename "$d")" ]
  unset DK_NO_WATCH; run dk-watch --ensure; [ "$status" -eq 0 ]; grep -q '^DK_WATCH_PID=""' "$d/.task.env"
  no_herdr_calls
}
@test "AC8 主樹有新檔 → 拒絕；--force 過" {
  run_task; dk-spawn qa >/dev/null 2>&1; done_state qa; dk-process "review 1 skipped: x"
  echo y > "$PROJECT/stray.txt"
  run dk-wave-close; [ "$status" -eq 1 ]; [[ "$output" == *"stray.txt（開波後新的"* ]]; [[ "$output" == *"別的任務結案"* ]]; [[ "$output" == *"--force"* ]]
  run dk-wave-close --force; [ "$status" -eq 0 ]; no_herdr_calls
}
@test "AC8 舊髒檔再改、或變乾淨 → 拒絕；沒動就過" {
  echo 1 > "$PROJECT/a.txt"; echo 1 > "$PROJECT/b.txt"
  run_task; dk-spawn qa >/dev/null 2>&1; done_state qa; dk-process "review 1 skipped: x"
  echo 2 > "$PROJECT/a.txt"; rm "$PROJECT/b.txt"
  run dk-wave-close; [ "$status" -eq 1 ]; [[ "$output" == *"a.txt（開波時就有的"* ]]; [[ "$output" == *"b.txt（開波時未提交、現在是乾淨的"* ]]
  echo 1 > "$PROJECT/a.txt"; echo 1 > "$PROJECT/b.txt"; echo z >> "$DK_ROOT/decisions.md"
  run dk-wave-close; [ "$status" -eq 0 ]
}
@test "AC8 主樹多一個 commit → 拒絕" {
  run_task; dk-spawn qa >/dev/null 2>&1; done_state qa; dk-process "review 1 skipped: x"
  echo y > "$PROJECT/c.txt"; git -C "$PROJECT" add c.txt; git -C "$PROJECT" commit -qm c
  run dk-wave-close; [ "$status" -eq 1 ]; [[ "$output" == *"c.txt（開波後的 commit 帶到）"* ]]
}

# ── 波 1 審查的退回 ──────────────────────────────────────────────────────────
two_devs() { sed -i 's#^| 1 | 實作 | qa .*#&\n| 1 | 實作 | frontend | 做 | M | 過 | |#' "$d/brief.md"; }
rewrite() { echo "notes: $RANDOM$RANDOM" >> "$d/state/$1.md"; }   # 員工真的改寫了 state

@test "返修1 舊的 status: done 不算本次交件：派工與 [TASK]／[BUG] 之後 state 要變過" {
  run_task; done_state backend; dk-spawn backend >/dev/null 2>&1
  run dk-sub done backend; [ "$status" -ne 0 ]; [[ "$output" == *"沒有改過"* ]]; refute_grep ' sub-done ' "$d/process.md"
  rewrite backend; dk-sub done backend
  dk-sub id backend ag1; dk-msg backend "[BUG] 修一下" >/dev/null 2>&1
  run dk-sub done backend; [ "$status" -ne 0 ]; [[ "$output" == *"沒有改過"* ]]
  rewrite backend; dk-sub done backend
  dk-msg backend "[TASK] 再補" >/dev/null 2>&1
  run dk-sub done backend; [ "$status" -ne 0 ]
}
@test "返修2 兩位 dev 都退回時，只有一位改完不記 dev-done；[BUG] 印記 rework 的提示" {
  run_task; two_devs; dk-spawn backend >/dev/null 2>&1; dk-spawn frontend >/dev/null 2>&1
  done_state backend; done_state frontend; dk-sub done backend; dk-sub done frontend
  [ "$(grep -c ' dev-done ' "$d/process.md")" = 1 ]
  dk-sub id backend a1; dk-sub id frontend a2
  run dk-msg backend "[BUG] x"; [ "$status" -eq 0 ]; [[ "$output" == *'dk-process "rework'* ]]
  dk-msg frontend "[BUG] y" >/dev/null 2>&1
  rewrite backend; dk-sub done backend; [ "$(grep -c ' dev-done ' "$d/process.md")" = 1 ]
  rewrite frontend; dk-sub done frontend; [ "$(grep -c ' dev-done ' "$d/process.md")" = 2 ]
}
@test "返修3 --run 中斷後重跑接得上：worktree 還在、或只剩分支" {
  sub_task; dk-process "gate1 approved"; dk-leader login --run >/dev/null; wt="$PROJECT/.worktrees/login"
  blank() { sed -i 's/^DK_WORKTREE=.*/DK_WORKTREE=""/; s/^DK_BASE=.*/DK_BASE=""/' "$d/.task.env"; }
  blank; run dk-leader login --run; [ "$status" -eq 0 ]; grep -q "^DK_WORKTREE=\"$wt\"" "$d/.task.env"; refute_grep '^DK_BASE=""' "$d/.task.env"
  blank; git -C "$PROJECT" worktree remove --force "$wt"
  run dk-leader login --run; [ "$status" -eq 0 ]; [ -d "$wt" ]
  blank; git -C "$wt" checkout -q --detach; run dk-leader login --run; [ "$status" -eq 0 ]
  [ "$(git -C "$wt" symbolic-ref --short HEAD)" = dk/login ]
  run dk-wave-open 1; [ "$status" -eq 0 ]; no_herdr_calls
}
@test "返修4 --no-worktree 的派工單不叫員工別改主樹" {
  no_herdr; dk-task-new login 使用者登入 --staff subagent --no-worktree >/dev/null; d=$(echo "$DK_ROOT"/tasks/*-login)
  fixture_brief "$d"; sed -i 's/kinds: claude codex/預設/' "$d/brief.md"
  dk-process "gate1 approved"; dk-leader login --run >/dev/null; dk-wave-open 1 >/dev/null; dk-spawn backend >/dev/null 2>&1
  refute_grep '不要改主樹' "$d/spawn/login-backend.md"; grep -q '就地做' "$d/spawn/login-backend.md"
}
@test "返修5 角色檔 kind 非 claude：brief-check FAIL、wave-open 在派任何人之前擋下" {
  sub_task; dk-process "gate1 approved"; dk-leader login --run >/dev/null
  sed -i 's/^kind: claude/kind: codex/' "$DK_ROOT/roles/qa.md"
  run dk-brief-check; [ "$status" -eq 1 ]; [[ "$output" == *"roles/qa.md"*"指定了 'codex'"* ]]
  run dk-wave-open 1; [ "$status" -eq 1 ]; [[ "$output" == *"roles/qa.md"* ]]
  grep -q '^DK_WAVE=""' "$d/.task.env"; refute test -e "$d/briefs/backend.md"
  run dk-spawn qa; [ "$status" -eq 1 ]; [[ "$output" == *"指定了 'codex'"* ]]
}
@test "返修 minor：pm 記 tab 0、不擋開波" {
  sub_task; dk-process "gate1 approved"; dk-leader login --run >/dev/null; dk-spawn pm >/dev/null 2>&1
  grep -Eq '^login-pm sub [0-9]+ [a-z]+ 0 0$' "$d/.panes"
  run dk-wave-open 1; [ "$status" -eq 0 ]
}
@test "返修 minor：「只一個子代理任務」在鎖內檢查" {
  command -v flock >/dev/null || skip "no flock"
  no_herdr; mkdir -p "$DK_ROOT/.sessions"
  exec 9>"$DK_ROOT/.sessions/subagent.lock"; flock 9
  DK_SUB_LOCK_WAIT=1 run dk-task-new login 登入 --staff subagent
  exec 9>&-
  [ "$status" -eq 1 ]; [[ "$output" == *"subagent.lock"* ]]; refute compgen -G "$DK_ROOT/tasks/*-login"
}
