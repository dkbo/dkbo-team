#!/usr/bin/env bats
load ../helpers
setup() { setup_project; }
teardown() { teardown_project; }

sub_on() { printf 'DK_WORKERS="subagents"\n' >> "$DK_ROOT/settings.env"; }
tdir() { echo "$DK_ROOT/tasks/$(date +%Y-%m-%d)-$1"; }
sub_fixture() { # SHORT NAME → 已實體化的子代理任務（fixture_task 加凍結鍵）
  local d; d=$(fixture_task "$1" "$2") || return 1
  echo 'DK_TASK_WORKERS="subagents"' >> "$d/.task.env"
  echo "$d"
}

# ── lib/workers.sh（共用契約）
@test "dk_session_key: pane id first, then the Claude Code session, neither is an error" {
  . "$DK_ROOT/lib/common.sh"
  CLAUDE_CODE_SESSION_ID=abc
  [ "$(dk_session_key)" = wB:p1 ]
  unset HERDR_PANE_ID
  [ "$(dk_session_key)" = cc-abc ]
  CLAUDE_CODE_SESSION_ID='../x'
  refute dk_session_key
  unset CLAUDE_CODE_SESSION_ID
  refute dk_session_key
}

@test "dk_subagents reads only the task's own .task.env, before or after dk_task_env" {
  d=$(fixture_task login "登入")
  sed -i '/^DK_TASK_WORKERS=/d' "$d/.task.env"   # 舊任務
  . "$DK_ROOT/lib/common.sh"
  export DK_WORKERS=subagents DK_TASK_WORKERS=subagents
  refute dk_subagents                       # 沒有這個鍵＝panes，環境變數不算
  dk_task_env
  [ -z "${DK_TASK_WORKERS:-}" ]             # source 前先 unset
  echo 'DK_TASK_WORKERS="subagents"' >> "$d/.task.env"
  export DK_TASK_WORKERS=panes
  dk_subagents
  rm "$DK_ROOT/.sessions/$HERDR_PANE_ID"
  refute dk_subagents                       # 判不出是哪個任務
  DK_TASK_DIR="$d"; dk_subagents
}

@test "dk_require_backend: subagent tasks pass without herdr, pane tasks still need it" {
  d=$(fixture_task login "登入")
  no_herdr
  export DK_TASK_DIR="$d"
  run bash -c '. "$DK_ROOT/lib/common.sh"; dk_require_backend; echo passed'
  [ "$status" -ne 0 ]; [[ "$output" == *"not running inside herdr"* ]]
  echo 'DK_TASK_WORKERS="subagents"' >> "$d/.task.env"
  run bash -c '. "$DK_ROOT/lib/common.sh"; dk_require_backend; echo passed'
  [ "$status" -eq 0 ]; [ "$output" = passed ]
}

@test "dk_task_dir falls back to the session binding and explains when there is no key at all" {
  d=$(sub_fixture login "登入")
  no_herdr s9
  echo "$(basename "$d")" > "$DK_ROOT/.sessions/cc-s9"
  run bash -c '. "$DK_ROOT/lib/common.sh"; dk_task_dir'
  [ "$status" -eq 0 ]; [ "$output" = "$d" ]
  unset CLAUDE_CODE_SESSION_ID
  run bash -c '. "$DK_ROOT/lib/common.sh"; dk_task_dir'
  [ "$status" -ne 0 ]; [[ "$output" == *CLAUDE_CODE_SESSION_ID* ]]
}

# ── AC1：設定鍵
@test "AC1: both settings templates carry DK_WORKERS=panes with a comment" {
  for f in "$REPO_ROOT/.dkbo/settings.env" "$REPO_ROOT/.dkbo/templates/seed/settings.seed.env"; do
    grep -Eq '^DK_WORKERS="panes" +# .*subagents' "$f"
  done
}

@test "AC1: a missing key means panes, settings.local.env may set it, a bad value stops dk-task-new" {
  sed -i '/^DK_WORKERS=/d' "$DK_ROOT/settings.env"
  DK_WORKERS=subagents run dk-task-new aa "A"
  [ "$status" -eq 0 ]
  refute_grep 'DK_TASK_WORKERS="subagents"' "$(tdir aa)/.task.env"
  echo 'DK_WORKERS="subagents"' > "$DK_ROOT/settings.local.env"
  run dk-task-new bb "B"
  [ "$status" -eq 0 ]; [[ "$output" != *"不能在本機設定"* ]]
  grep -qx 'DK_TASK_WORKERS="subagents"' "$(tdir bb)/.task.env"
  echo 'DK_WORKERS="windows"' > "$DK_ROOT/settings.local.env"
  run dk-task-new cc "C"
  [ "$status" -ne 0 ]; [[ "$output" == *windows* ]]
  [ ! -e "$(tdir cc)" ]
}

# ── AC2：--workers 與凍結
@test "AC2: --workers overrides the setting, freezes it and logs only subagents" {
  run dk-task-new aa "A" --workers subagents
  [ "$status" -eq 0 ]
  grep -qx 'DK_TASK_WORKERS="subagents"' "$(tdir aa)/.task.env"
  [ "$(grep -Ec '^[^ ]+ workers subagents$' "$(tdir aa)/process.md")" -eq 1 ]
  sub_on
  run dk-task-new bb "B" --workers panes
  [ "$status" -eq 0 ]
  grep -qx 'DK_TASK_WORKERS="panes"' "$(tdir bb)/.task.env"
  refute_grep -E '^[^ ]+ workers' "$(tdir bb)/process.md"
  run dk-task-new cc "C" --workers tabs
  [ "$status" -ne 0 ]; [[ "$output" == *tabs* ]]; [ ! -e "$(tdir cc)" ]
  run dk-task-new cc "C" --workers
  [ "$status" -ne 0 ]; [ ! -e "$(tdir cc)" ]
}

@test "dk-task-new in subagent mode never calls herdr and binds the pane it runs in" {
  : > "$HERDR_STUB_LOG"
  unset DK_NO_WATCH
  run dk-task-new aa "A" --workers subagents
  [ "$status" -eq 0 ]
  [ ! -s "$HERDR_STUB_LOG" ]
  [ "$(cat "$DK_ROOT/.sessions/wB:p1")" = "$(basename "$(tdir aa)")" ]
  refute_grep -E ' (watch|events|rename)' "$(tdir aa)/process.md"
}

@test "AC6: dk-task-new without herdr binds the Claude Code session; with no session id it explains and creates nothing" {
  no_herdr s1
  run dk-task-new aa "A" --workers subagents
  [ "$status" -eq 0 ]; [ "$output" = "$(tdir aa)" ]
  [ "$(cat "$DK_ROOT/.sessions/cc-s1")" = "$(basename "$(tdir aa)")" ]
  unset CLAUDE_CODE_SESSION_ID
  run dk-task-new bb "B" --workers subagents
  [ "$status" -ne 0 ]; [[ "$output" == *CLAUDE_CODE_SESSION_ID* ]]; [ ! -e "$(tdir bb)" ]
  run dk-task-new cc "C"
  [ "$status" -ne 0 ]; [[ "$output" == *"not running inside herdr"* ]]; [ ! -e "$(tdir cc)" ]
}

# ── AC3：不混用
@test "AC3: settings and environment changes do not move an existing task" {
  dk-task-new aa "A" --workers subagents
  dk-task-new bb "B"
  sub_on; echo 'DK_WORKERS="subagents"' > "$DK_ROOT/settings.local.env"
  export DK_WORKERS=subagents DK_TASK_WORKERS=subagents DK_TASK_DIR="$(tdir bb)"
  run bash -c '. "$DK_ROOT/lib/common.sh"; dk_task_env; dk_subagents'
  [ "$status" -eq 1 ]
  echo 'DK_WORKERS="panes"' > "$DK_ROOT/settings.local.env"
  export DK_WORKERS=panes DK_TASK_WORKERS=panes DK_TASK_DIR="$(tdir aa)"
  run bash -c '. "$DK_ROOT/lib/common.sh"; dk_task_env; dk_subagents'
  [ "$status" -eq 0 ]
}

@test "AC3: --workers is refused for an existing task, with and without --gate1" {
  dk-task-new aa "A"
  before=$(cat "$(tdir aa)/.task.env")
  run dk-task-new aa --gate1 --workers subagents
  [ "$status" -ne 0 ]; [[ "$output" == *"--workers"* ]]
  run dk-task-new aa "A" --workers subagents
  [ "$status" -ne 0 ]; [[ "$output" == *"--workers"* ]]
  [ "$(cat "$(tdir aa)/.task.env")" = "$before" ]
}

@test "AC3: --gate1 of a subagent task works without herdr" {
  no_herdr s1
  dk-task-new aa "A" --workers subagents
  fixture_brief "$(tdir aa)"
  echo "$(date +%Y-%m-%dT%H:%M) brief-review skipped: 測試" >> "$(tdir aa)/process.md"
  run dk-task-new aa --gate1
  [ "$status" -eq 0 ]
  grep -Eq '^[^ ]+ gate1 approved$' "$(tdir aa)/process.md"
}

# ── AC4：佇列與 BOSS 一律多窗格
@test "AC4: queued tasks are built as panes even when the setting says subagents" {
  mkdir -p "$DK_ROOT/.sessions/queue/aa" "$DK_ROOT/.sessions/queue/bb"
  sub_on
  run dk-task-new aa "A"
  [ "$status" -eq 0 ]; [[ "$output" == *佇列*多窗格* ]]
  grep -qx 'DK_TASK_WORKERS="panes"' "$(tdir aa)/.task.env"
  [ "$(grep -c '佇列.*多窗格' "$(tdir aa)/process.md")" -eq 1 ]
  run dk-task-new bb "B" --workers subagents
  [ "$status" -ne 0 ]; [[ "$output" == *佇列* ]]; [ ! -e "$(tdir bb)" ]
}

# ── AC9：dk-task-new 這一側
@test "AC9: a non-claude DK_LEADER_KIND stops a subagent task but not a pane task" {
  echo 'DK_LEADER_KIND="codex"' >> "$DK_ROOT/settings.env"
  run dk-task-new aa "A" --workers subagents
  [ "$status" -ne 0 ]; [[ "$output" == *DK_LEADER_KIND*codex* ]]; [ ! -e "$(tdir aa)" ]
  run dk-task-new aa "A"
  [ "$status" -eq 0 ]
}

# ── AC7：dk-leader --run
gated() { # SHORT → 沒有 herdr 的環境裡、過了關卡①的子代理任務
  dk-task-new "$1" "任務$1" --workers subagents >/dev/null
  echo "$(date +%Y-%m-%dT%H:%M) gate1 approved" >> "$(tdir "$1")/process.md"
}

@test "AC7: --run materializes the worktree without herdr and leaves the session as the run leader" {
  no_herdr s1
  gated aa; d=$(tdir aa)
  echo 'DK_SETUP_CMD="echo hi > setup-ran"' >> "$DK_ROOT/settings.env"
  run dk-leader aa --run
  [ "$status" -eq 0 ]
  [[ "$output" == *"這個 session 就是執行領導，繼續照 run 篇做"* ]]
  wt="$PROJECT/.worktrees/aa"
  [ -f "$wt/setup-ran" ]
  [ "$(git -C "$wt" branch --show-current)" = dk/aa ]
  [ "$(awk '{print $3}' "$d/.repos")" = "$wt" ]
  grep -qx "DK_WORKTREE=\"$wt\"" "$d/.task.env"
  grep -qx "DK_BASE=\"$(git rev-parse HEAD)\"" "$d/.task.env"
  grep -qx 'DK_TASK_TAB=""' "$d/.task.env"
  grep -Eq '^[^ ]+ materialize repos main$' "$d/process.md"
  grep -Eq '^[^ ]+ handoff run-leader ' "$d/process.md"
  refute_grep s1 "$d/process.md"            # process.md 進版控，不留 session id
}

@test "AC7: --run is idempotent and rebinds the session it is run from" {
  no_herdr s1
  gated aa; d=$(tdir aa)
  dk-leader aa --run
  cp "$d/process.md" "$PROJECT/p1"; cp "$d/.repos" "$PROJECT/r1"
  export CLAUDE_CODE_SESSION_ID=s2
  run dk-leader aa --run
  [ "$status" -eq 0 ]; [[ "$output" == *"這個 session 就是執行領導"* ]]
  cmp "$d/process.md" "$PROJECT/p1"; cmp "$d/.repos" "$PROJECT/r1"
  [ "$(cat "$DK_ROOT/.sessions/cc-s2")" = "$(basename "$d")" ]
}

@test "AC7: inside herdr a subagent task still makes no herdr call" {
  gated aa
  : > "$HERDR_STUB_LOG"
  run dk-leader aa --run
  [ "$status" -eq 0 ]
  [ ! -s "$HERDR_STUB_LOG" ]
}

@test "AC7: a failing --run restores everything" {
  no_herdr s1
  gated aa; d=$(tdir aa)
  git branch dk/aa
  cp "$d/.task.env" "$PROJECT/e1"
  run dk-leader aa --run
  [ "$status" -ne 0 ]; [[ "$output" == *"git worktree add"* ]]
  [ ! -e "$d/.repos" ]; [ ! -e "$PROJECT/.worktrees/aa" ]
  cmp "$d/.task.env" "$PROJECT/e1"
  git branch -D dk/aa
  run dk-leader aa --run
  [ "$status" -eq 0 ]
}

@test "AC7: --run still needs gate 1 and refuses a non-claude --kind" {
  no_herdr s1
  dk-task-new aa "A" --workers subagents
  run dk-leader aa --run
  [ "$status" -ne 0 ]; [[ "$output" == *"gate1 approved"* ]]
  echo "$(date +%Y-%m-%dT%H:%M) gate1 approved" >> "$(tdir aa)/process.md"
  run dk-leader aa --run --kind codex
  [ "$status" -ne 0 ]; [[ "$output" == *codex* ]]; [ ! -e "$(tdir aa)/.repos" ]
}

# ── AC6：dk-resume 的綁定
@test "AC6: after /clear changes the session id, dk-resume <short> rebinds and then works bare" {
  no_herdr s1
  gated aa
  export CLAUDE_CODE_SESSION_ID=s2
  run dk-resume
  [ "$status" -ne 0 ]; [[ "$output" == *dk-resume* ]]
  run dk-resume aa
  [ "$status" -eq 0 ]
  run dk-resume
  [ "$status" -eq 0 ]; [[ "$output" == *"任務aa"* ]]
  unset CLAUDE_CODE_SESSION_ID
  run dk-resume aa
  [ "$status" -ne 0 ]; [[ "$output" == *CLAUDE_CODE_SESSION_ID* ]]
}

# ── AC11：dk-resume、dk-watch
@test "AC11: dk-resume lists each worker's agent id, state and relay count, with no herdr call" {
  d=$(sub_fixture login "登入")
  printf 'login-backend subagent %s dev 1 0\nlogin-qa subagent %s review 1 0\n' "$(date +%s)" "$(date +%s)" > "$d/.panes"
  printf 'status: working\n' > "$d/state/backend.md"
  mkdir -p "$d/.workers"; echo a1b2c3 > "$d/.workers/login-backend.id"
  printf 'login-backend\t訊息一\nlogin-backend\t訊息二\n' > "$d/.workers/relay"
  : > "$HERDR_STUB_LOG"
  run dk-resume
  [ "$status" -eq 0 ]
  [ ! -s "$HERDR_STUB_LOG" ]
  grep -Eq '^login-backend .*a1b2c3.*working.*待轉 2' <<< "$output"
  grep -Eq '^login-qa .*沒綁.*no-state.*待轉 0' <<< "$output"
  [[ "$output" == *"dk-spawn"*"--resume"* ]]
  [[ "$output" == *"子代理模式"* ]]
}

@test "AC11: dk-watch starts nothing in subagent mode and says so in one line" {
  d=$(sub_fixture login "登入")
  unset DK_NO_WATCH
  : > "$HERDR_STUB_LOG"
  for a in "--ensure" "--events --ensure" "--once"; do
    # shellcheck disable=SC2086
    run dk-watch $a
    [ "$status" -eq 0 ]; [ "${#lines[@]}" -eq 1 ]; [[ "$output" == *子代理模式* ]]
  done
  [ ! -s "$HERDR_STUB_LOG" ]
  [ ! -s "$d/process.md" ]
  grep -qx 'DK_WATCH_PID=""' "$d/.task.env"
}

# ── AC11：dk-task-close
closable() { # → 可以合併的子代理任務
  local d; d=$(sub_fixture login "登入") || return 1
  echo x > "$WORKTREE_PATH/f.txt"; git -C "$WORKTREE_PATH" add f.txt; git -C "$WORKTREE_PATH" commit -q -m f
  printf '| 日期 | 名稱 | 類型 | 狀態 | 備註 |\n|---|---|---|---|---|\n| x | 登入 | task | running | — |\n' > "$DK_ROOT/tasks/INDEX.md"
  printf '# 登入\n結果：\n' > "$d/report.md"
  mkdir -p "$d/.workers"; echo '*' > "$d/.workers/.gitignore"; echo id > "$d/.workers/login-backend.id"
  echo "$d"
}

@test "AC11: dk-task-close merges without herdr, clears .workers and every session binding of the task" {
  d=$(closable)
  rm "$DK_ROOT/.sessions/$HERDR_PANE_ID"
  no_herdr s2
  basename "$d" > "$DK_ROOT/.sessions/cc-s1"; basename "$d" > "$DK_ROOT/.sessions/cc-s2"; echo other > "$DK_ROOT/.sessions/cc-s3"
  run dk-task-close
  [ "$status" -eq 0 ]; [[ "$output" == *"merged "* ]]
  [ -f "$PROJECT/f.txt" ]
  [ ! -e "$d/.workers" ]; [ ! -e "$d/.panes" ]
  [ ! -e "$DK_ROOT/.sessions/cc-s1" ]; [ ! -e "$DK_ROOT/.sessions/cc-s2" ]; [ -e "$DK_ROOT/.sessions/cc-s3" ]
  refute_grep . <(git ls-files .dkbo | grep '/\.workers/' || true)
}

@test "AC11: dk-task-close keeps its gates and makes no herdr call for close, abandon and auto" {
  d=$(closable)
  : > "$HERDR_STUB_LOG"
  echo "login-backend subagent 1 dev 1 0" > "$d/.panes"
  run dk-task-close
  [ "$status" -eq 1 ]; [[ "$output" == *"live panes remain"* ]]; [ -e "$d/.workers" ]
  : > "$d/.panes"
  run dk-task-close --auto
  [ "$status" -eq 6 ]
  run dk-task-close --abandon "不做了"
  [ "$status" -eq 0 ]
  [ ! -e "$d/.workers" ]
  [ ! -s "$HERDR_STUB_LOG" ]
}

# ── AC9：dk-brief-check
@test "AC9: dk-brief-check fails every non-claude source of a subagent task and names it" {
  d=$(sub_fixture login "登入"); fixture_brief "$d"
  run dk-brief-check
  [ "$status" -ne 0 ]
  grep -Eq '^FAIL .*波次表 2.*codex' <<< "$output"          # fixture 的波 2 寫 kinds: claude codex
  sed -i 's/kinds: claude codex/預設/' "$d/brief.md"
  run dk-brief-check
  [ "$status" -eq 0 ]
  sed -i 's/^kind: claude/kind: agy/' "$DK_ROOT/roles/qa.md"
  run dk-brief-check
  [ "$status" -ne 0 ]; grep -Eq '^FAIL .*qa.*agy' <<< "$output"; [[ "$output" == *"roles/qa.md"* ]]
  sed -i 's/^kind: agy/kind: claude/' "$DK_ROOT/roles/qa.md"
  echo 'DK_REVIEW_KINDS="claude codex"' >> "$DK_ROOT/settings.env"
  run dk-brief-check
  [ "$status" -ne 0 ]; grep -Eq '^FAIL .*DK_REVIEW_KINDS.*codex' <<< "$output"
}

@test "AC9: the same brief in a pane task is not touched by the claude-only rule" {
  d=$(fixture_task login "登入"); fixture_brief "$d"
  echo 'DK_REVIEW_KINDS="claude codex"' >> "$DK_ROOT/settings.env"
  run dk-brief-check
  [ "$status" -eq 0 ]
}

# ── AC12：install.sh
@test "AC12: install writes the worker definition idempotently and refreshes its own older copy" {
  .dkbo/install.sh
  f=.claude/agents/dkbo-worker.md
  grep -qx 'name: dkbo-worker' "$f"
  grep -qx 'disallowedTools: Agent' "$f"
  grep -q '"$CLAUDE_PROJECT_DIR"/.dkbo/hooks/dk-guard' "$f"
  cmp "$f" .dkbo/templates/agent-worker.md
  cp .gitignore "$PROJECT/.gi1"
  run .dkbo/install.sh
  [ "$status" -eq 0 ]; [[ "$output" != *dkbo-worker* ]]
  cmp .gitignore "$PROJECT/.gi1"
  echo '舊版多的一行' >> "$f"
  .dkbo/install.sh
  cmp "$f" .dkbo/templates/agent-worker.md
}

@test "AC12: install leaves a same-named definition that dkbo did not write, and warns" {
  mkdir -p .claude/agents
  printf -- '---\nname: dkbo-worker\n---\n我自己的\n' > .claude/agents/dkbo-worker.md
  cp .claude/agents/dkbo-worker.md "$PROJECT/.mine"
  run .dkbo/install.sh
  [ "$status" -eq 0 ]; [[ "$output" == *".claude/agents/dkbo-worker.md"* ]]
  cmp .claude/agents/dkbo-worker.md "$PROJECT/.mine"
}

@test "AC12: .workers is git-ignored after install, and in this repo" {
  .dkbo/install.sh
  mkdir -p .dkbo/tasks/2026-01-01-x/.workers; echo a > .dkbo/tasks/2026-01-01-x/.workers/a.prompt.md
  git check-ignore -q .dkbo/tasks/2026-01-01-x/.workers/a.prompt.md
  grep -qxF '.dkbo/tasks/*/.workers/' "$REPO_ROOT/.gitignore"
}

@test "install without herdr still stops, unless this machine is set to subagents" {
  no_herdr s1
  run .dkbo/install.sh
  [ "$status" -ne 0 ]; [[ "$output" == *herdr* ]]; [[ "$output" == *DK_WORKERS* ]]
  echo 'DK_WORKERS="subagents"' > .dkbo/settings.local.env
  run .dkbo/install.sh
  [ "$status" -eq 0 ]; [ -f .claude/agents/dkbo-worker.md ]
}

# ── 波 1 審查
@test "AC7: a setup hook that leaves a daemon behind does not block re-running a finished --run" {
  no_herdr s1
  gated aa
  echo 'DK_SETUP_CMD="sleep 5 & echo ok"' >> "$DK_ROOT/settings.env"
  dk-leader aa --run
  run dk-leader aa --run
  [ "$status" -eq 0 ]; [[ "$output" == *"這個 session 就是執行領導"* ]]
}

@test "AC7: a --run killed half way is redone from scratch, not reported as finished" {
  no_herdr s1
  gated aa; d=$(tdir aa)
  echo 'DK_SETUP_CMD="sleep 3"' >> "$DK_ROOT/settings.env"
  run timeout --foreground 1 dk-leader aa --run
  [ "$status" -ne 0 ]; [ -f "$d/.repos" ]                       # 被砍掉，rollback 沒跑到
  run dk-leader aa --run                                        # 鉤子的孤兒還在同一棵樹裡跑
  [ "$status" -ne 0 ]; [[ "$output" == *"還在跑"* ]]
  sleep 3
  echo 'DK_SETUP_CMD="echo hi > again"' >> "$DK_ROOT/settings.env"
  run dk-leader aa --run
  [ "$status" -eq 0 ]; [[ "$output" == *"這個 session 就是執行領導"* ]]
  [ -f "$PROJECT/.worktrees/aa/again" ]
  grep -qx "DK_WORKTREE=\"$PROJECT/.worktrees/aa\"" "$d/.task.env"
  refute_grep -x 'DK_BASE=""' "$d/.task.env"
  [ "$(grep -c ' handoff run-leader ' "$d/process.md")" -eq 1 ]
}

@test "AC7: a half-finished --run whose branch already has commits is left alone and explained" {
  no_herdr s1
  gated aa; d=$(tdir aa)
  dk-leader aa --run
  sed -i 's/^DK_WORKTREE=.*/DK_WORKTREE=""/' "$d/.task.env"
  git -C "$PROJECT/.worktrees/aa" commit -q --allow-empty -m work
  run dk-leader aa --run
  [ "$status" -ne 0 ]; [[ "$output" == *"dk/aa"* ]]
  [ -d "$PROJECT/.worktrees/aa" ]; [ -f "$d/.repos" ]
}

@test "AC7: a finished --run whose worktree has since disappeared does not claim success" {
  no_herdr s1
  gated aa
  dk-leader aa --run
  mv "$PROJECT/.worktrees/aa" "$PROJECT/moved"
  run dk-leader aa --run
  [ "$status" -ne 0 ]; [[ "$output" == *"$PROJECT/.worktrees/aa"* ]]
  [ -f "$(tdir aa)/.repos" ]
}

@test "dk-pending: the question's own task decides whether herdr is called; the binding only counts without --task" {
  p=$(dk-task-new pp "P"); d=$(dk-task-new aa "A" --workers subagents)   # 同一個 pane，綁定變成子代理的 aa
  : > "$HERDR_STUB_LOG"
  dk-pending add --task "$(basename "$d")" "選哪個" 甲 乙
  dk-pending add "選哪個二" 甲 乙                                         # 沒寫 --task：取目前綁定
  dk-pending answer 1A
  for _ in $(seq 30); do grep -q 'DECISION' "$d/messages.log" && break; sleep 0.1; done
  grep -q 'DECISION' "$d/messages.log"
  [ ! -s "$HERDR_STUB_LOG" ]
  dk-pending add --task "$(basename "$p")" "選哪個三" 甲 乙
  [ "$(grep -c 'notification show' "$HERDR_STUB_LOG")" -eq 1 ]
  dk-pending add --task - "選哪個四" 甲 乙
  [ "$(grep -c 'notification show' "$HERDR_STUB_LOG")" -eq 2 ]
}

@test "install with an outdated herdr warns instead of stopping when this machine is set to subagents" {
  mkdir -p "$PROJECT/.old"; printf '#!/bin/sh\necho "herdr 0.1.0"\n' > "$PROJECT/.old/herdr"; chmod +x "$PROJECT/.old/herdr"
  export PATH="$PROJECT/.old:$PATH"
  run .dkbo/install.sh
  [ "$status" -ne 0 ]
  echo 'DK_WORKERS="subagents"' > .dkbo/settings.local.env
  run .dkbo/install.sh
  [ "$status" -eq 0 ]; [[ "$output" == *herdr* ]]; [ -f .claude/agents/dkbo-worker.md ]
}

@test "AC12: the generated worker definition is git-ignored where the other generated files are, and only there" {
  .dkbo/install.sh
  refute git check-ignore -q .claude/agents/dkbo-worker.md      # 單 repo：skills 也不忽略，跟著進版控
  echo '.claude/skills/' >> .gitignore
  .dkbo/install.sh; .dkbo/install.sh
  git check-ignore -q .claude/agents/dkbo-worker.md
  [ "$(grep -cxF '.claude/agents/dkbo-worker.md' .gitignore)" -eq 1 ]
  sed -i '/^\.claude\//d' .gitignore
  echo 'DK_REPOS="hub=."' >> .dkbo/settings.env                 # 多 repo 產品：dk-ws init 之後才補 skills 那一行
  .dkbo/install.sh
  git check-ignore -q .claude/agents/dkbo-worker.md
}
