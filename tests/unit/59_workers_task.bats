#!/usr/bin/env bats
# 員工方式（DK_WORKERS／--workers）：任務這一側。派工那一側在 60。
load ../helpers

setup() {
  setup_project
  unset CLAUDE_CODE_SESSION_ID CLAUDE_CODE_SUBAGENT_MODEL_FORCE CLAUDE_CODE_EFFORT_LEVEL
}
teardown() { teardown_project; }

# 不在 herdr 裡：變數清掉，PATH 最前面放一個「一被叫到就記一筆並失敗」的 herdr
no_herdr() {
  unset HERDR_ENV HERDR_PANE_ID HERDR_WORKSPACE_ID HERDR_TAB_ID
  trap_herdr
  export CLAUDE_CODE_SESSION_ID=sess-aaa
}
trap_herdr() {
  mkdir -p "$PROJECT/trap"; : > "$PROJECT/trap.log"
  printf '#!/usr/bin/env bash\necho "$*" >> "%s"\nexit 1\n' "$PROJECT/trap.log" > "$PROJECT/trap/herdr"
  chmod +x "$PROJECT/trap/herdr"; export PATH="$PROJECT/trap:$PATH"
}
herdr_untouched() { [ ! -s "$PROJECT/trap.log" ] || { cat "$PROJECT/trap.log" >&2; return 1; }; }
set_key() { printf '%s="%s"\n' "$1" "$2" >> "$DK_ROOT/settings.env"; }
lib() { bash -c 'set -euo pipefail; . "$DK_ROOT/lib/common.sh"; '"$1"; }

# ── C1、C2 ───────────────────────────────────────────────────────────────────
@test "dk_workers_of reads only the frozen value in .task.env" {
  d="$DK_ROOT/tasks/2026-01-01-x"; mkdir -p "$d"
  echo 'DK_SHORT="x"' > "$d/.task.env"
  export D="$d"
  [ "$(DK_TASK_WORKERS=subagents lib 'dk_workers_of "$D"')" = panes ]
  echo 'DK_TASK_WORKERS="subagents"' >> "$d/.task.env"
  [ "$(DK_TASK_WORKERS=panes lib 'dk_workers_of "$D"')" = subagents ]
  lib 'dk_sub_mode "$D"'
  [ "$(lib 'dk_workers_of "$D/none"')" = panes ]
}

@test "dk_bind_key prefers the herdr pane, then the claude session" {
  export CLAUDE_CODE_SESSION_ID=sess-aaa
  [ "$(lib dk_bind_key)" = "$HERDR_PANE_ID" ]
  unset HERDR_PANE_ID
  [ "$(lib dk_bind_key)" = cc-sess-aaa ]
  [ "$(lib dk_session_mark)" = sess-aaa ]
  CLAUDE_CODE_SESSION_ID='../x' run lib dk_bind_key
  [ "$status" -ne 0 ]; [ -z "$output" ]
  unset CLAUDE_CODE_SESSION_ID
  run lib dk_bind_key
  [ "$status" -ne 0 ]
  [ -z "$(lib dk_session_mark)" ]
}

@test "dk_require_workers lets a bound subagent task run without herdr and nothing else" {
  no_herdr
  run lib dk_sub_mode
  [ "$status" -ne 0 ]; [ -z "$output" ]
  run lib dk_require_workers
  [ "$status" -ne 0 ]; [[ "$output" == *"not running inside herdr"* ]]
  d="$DK_ROOT/tasks/2026-01-01-x"; mkdir -p "$d"
  echo 'DK_TASK_WORKERS="subagents"' > "$d/.task.env"
  echo 2026-01-01-x > "$DK_ROOT/.sessions/cc-sess-aaa"
  lib dk_require_workers
  [ "$(lib dk_task_dir)" = "$d" ]
  echo 'DK_SHORT="x"' > "$d/.task.env"
  run lib dk_require_workers
  [ "$status" -ne 0 ]
  herdr_untouched
}

# ── AC1 ──────────────────────────────────────────────────────────────────────
@test "DK_WORKERS defaults to panes, ignores the environment and is refused in settings.local.env" {
  grep -q '^DK_WORKERS="panes"  *# ' "$REPO_ROOT/.dkbo/settings.env"
  grep -q '^DK_WORKERS="panes"  *# ' "$REPO_ROOT/.dkbo/templates/seed/settings.seed.env"
  sed -i '/^DK_WORKERS=/d' "$DK_ROOT/settings.env"
  [ "$(DK_WORKERS=subagents lib 'dk_settings; echo $DK_WORKERS')" = panes ]
  echo 'DK_WORKERS="subagents"' > "$DK_ROOT/settings.local.env"
  run lib 'dk_settings; echo "got=$DK_WORKERS"'
  [[ "$output" == *"DK_WORKERS"*"got=panes"* ]]
}

# ── AC2：dk-task-new --workers ───────────────────────────────────────────────
@test "dk-task-new freezes the workers value; settings and environment changes do not touch it" {
  d=$(dk-task-new login 登入)
  grep -qx 'DK_TASK_WORKERS="panes"' "$d/.task.env"
  grep -Eq '^[^ ]+ workers panes$' "$d/process.md"
  set_key DK_WORKERS subagents
  d2=$(dk-task-new cart 購物車)
  grep -qx 'DK_TASK_WORKERS="subagents"' "$d2/.task.env"
  grep -Eq '^[^ ]+ workers subagents$' "$d2/process.md"
  d3=$(dk-task-new pay 付款 --workers panes)
  grep -qx 'DK_TASK_WORKERS="panes"' "$d3/.task.env"
  # 舊任務與已建立的任務都不跟著設定或環境走
  export D="$d" D2="$d2" DK_TASK_WORKERS=subagents
  [ "$(lib 'dk_workers_of "$D"')" = panes ]
  set_key DK_WORKERS panes; export DK_TASK_WORKERS=panes
  [ "$(lib 'dk_workers_of "$D2"')" = subagents ]
}

@test "dk-task-new refuses an unknown workers value and lists the legal ones" {
  run dk-task-new login 登入 --workers tmux
  [ "$status" -ne 0 ]; [[ "$output" == *"tmux"*"panes"*"subagents"* ]]
  run dk-task-new login 登入 --workers
  [ "$status" -ne 0 ]
  set_key DK_WORKERS herdr
  run dk-task-new login 登入
  [ "$status" -ne 0 ]; [[ "$output" == *"DK_WORKERS"*"panes"*"subagents"* ]]
  refute compgen -G "$DK_ROOT/tasks/*-login"
}

@test "--workers cannot be combined with --gate1" {
  d=$(dk-task-new login 登入)
  run dk-task-new login --gate1 --workers subagents
  [ "$status" -ne 0 ]; [[ "$output" == *"--workers"* ]]
  grep -qx 'DK_TASK_WORKERS="panes"' "$d/.task.env"
}

# ── AC3：佇列任務一律 panes ──────────────────────────────────────────────────
@test "queued tasks stay on panes and say why; an explicit --workers subagents dies" {
  mkdir -p "$DK_ROOT/.sessions/queue/login"
  run dk-task-new login 登入 --workers subagents
  [ "$status" -ne 0 ]; [[ "$output" == *"佇列"* ]]
  refute compgen -G "$DK_ROOT/tasks/*-login"
  set_key DK_WORKERS subagents
  d=$(dk-task-new login 登入 2>"$PROJECT/err")
  grep -q '佇列' "$PROJECT/err"
  grep -qx 'DK_TASK_WORKERS="panes"' "$d/.task.env"
  grep -Eq '^[^ ]+ workers panes$' "$d/process.md"
  grep -Eq '^[^ ]+ workers-queue: .*佇列' "$d/process.md"
}

# ── AC4 (a)(b)(e) ────────────────────────────────────────────────────────────
@test "subagent tasks need a claude leader; other kinds in settings and roles are warned one by one" {
  no_herdr
  sed -i 's/^kind: claude/kind: codex/' "$DK_ROOT/roles/qa.md"
  set_key DK_REVIEW_KINDS "claude agy"
  run dk-task-new login 登入 --workers subagents
  [ "$status" -eq 0 ]
  [[ "$output" == *"WARN"*"DK_REVIEW_KINDS"*"agy"* ]]
  [[ "$output" == *"WARN"*"qa"*"codex"* ]]
  set_key DK_LEADER_KIND codex
  run dk-task-new cart 購物車 --workers subagents
  [ "$status" -ne 0 ]; [[ "$output" == *"DK_LEADER_KIND"*"codex"* ]]
  refute compgen -G "$DK_ROOT/tasks/*-cart"
}

@test "dk-brief-check: non-claude review kinds fail and non-claude roles warn in subagent tasks only" {
  d=$(dk-task-new login 登入 --workers subagents); fixture_brief "$d"
  sed -i 's/^kind: claude/kind: codex/' "$DK_ROOT/roles/qa.md"
  run dk-brief-check "$d/brief.md"
  [ "$status" -eq 1 ]
  [[ "$output" == *"FAIL 波次表 2"*"codex"* ]]
  [[ "$output" == *"WARN 波次表 1 qa"*"--kind claude"* ]]
  sed -i 's/kinds: claude codex/kinds: claude/' "$d/brief.md"
  run dk-brief-check "$d/brief.md"
  [ "$status" -eq 0 ]
  sed -i 's/^DK_TASK_WORKERS=.*/DK_TASK_WORKERS="panes"/; ' "$d/.task.env"
  sed -i 's/kinds: claude /kinds: claude codex /' "$d/brief.md"
  run dk-brief-check "$d/brief.md"
  [ "$status" -eq 0 ]; [[ "$output" != *"--kind claude"* ]]
}

gate1_task() { # 建一個過了關卡①的子代理任務，印它的資料夾
  local d; d=$(dk-task-new login 登入 --workers subagents) || return 1
  fixture_brief "$d"
  dk-process "brief-review skipped: 測試"
  dk-task-new login --gate1 >&2 || return 1
  echo "$d"
}

@test "dk-leader --run keeps the same session: no tab, no herdr, idempotent" {
  no_herdr; d=$(gate1_task)
  for f in --kind --model --effort; do
    run dk-leader login --run "$f" claude
    [ "$status" -ne 0 ]; [[ "$output" == *"同一個 session"* ]]
  done
  [ ! -f "$d/.repos" ]
  set_key DK_SETUP_CMD "echo x > setup-ran"
  run dk-leader login --run
  [ "$status" -eq 0 ]; [[ "$output" == *"同一個 session"*"run 篇"* ]]
  wt=$(sed -n 's/^DK_WORKTREE="\(.*\)"/\1/p' "$d/.task.env")
  [ -f "$wt/setup-ran" ]
  [ "$(git -C "$wt" branch --show-current)" = dk/login ]
  grep -q '^DK_BASE="[0-9a-f]\{40\}"$' "$d/.task.env"
  grep -qx 'DK_TASK_TAB=""' "$d/.task.env"
  grep -Eq '^[^ ]+ materialize repos ' "$d/process.md"
  grep -Eq '^[^ ]+ handoff run-leader pane same-session$' "$d/process.md"
  cp "$d/process.md" "$PROJECT/p1"
  run dk-leader login --run
  [ "$status" -eq 0 ]; [[ "$output" == *"已交棒"* ]]
  cmp "$d/process.md" "$PROJECT/p1"
  [ "$(cat "$DK_ROOT/.sessions/cc-sess-aaa")" = "$(basename "$d")" ]
  herdr_untouched
}

@test "dk-leader --run rolls back when a worktree cannot be cut and reports a half-cut one" {
  no_herdr; d=$(gate1_task)
  git -C "$PROJECT" branch dk/login
  run dk-leader login --run
  [ "$status" -ne 0 ]; [ ! -f "$d/.repos" ]
  refute_grep -q 'handoff' "$d/process.md"
  git -C "$PROJECT" branch -D dk/login
  echo "main $PROJECT $PROJECT/.worktrees/login 0" > "$d/.repos"   # 上次切到一半被中斷
  run dk-leader login --run
  [ "$status" -ne 0 ]; [[ "$output" == *".repos"* ]]
  refute_grep -q 'handoff' "$d/process.md"
  herdr_untouched
}

# ── C6：dk-watch ─────────────────────────────────────────────────────────────
@test "dk-watch does nothing for a subagent task" {
  no_herdr; unset DK_NO_WATCH
  d=$(dk-task-new login 登入 --workers subagents)
  for a in "" --ensure --events --once; do
    run dk-watch $a
    [ "$status" -eq 0 ]; [ "$output" = "watch: 子代理模式不用守望" ]
  done
  grep -qx 'DK_WATCH_PID=""' "$d/.task.env"; grep -qx 'DK_EVENTS_PID=""' "$d/.task.env"
  herdr_untouched
}

# ── AC5：不用 herdr（本切片這幾支）＋AC9 結案清理 ────────────────────────────
sub_run() { # 到交棒為止，並在任務分支上放一個 commit；設 d、wt
  d=$(gate1_task); dk-leader login --run >/dev/null
  wt=$(sed -n 's/^DK_WORKTREE="\(.*\)"/\1/p' "$d/.task.env")
  echo hi > "$wt/f.txt"; git -C "$wt" add f.txt; git -C "$wt" commit -q -m wave1
  echo "$(basename "$d")" > "$DK_ROOT/.sessions/cc-sess-old"     # /clear 之前的 session
  echo "2020-01-01-other" > "$DK_ROOT/.sessions/cc-sess-other"
  mkdir -p "$DK_ROOT/.sessions/sub/$(basename "$d")"
  echo "ag1 sess-aaa" > "$DK_ROOT/.sessions/sub/$(basename "$d")/login-backend"
}
bindings_gone() {
  refute grep -rqxF "$(basename "$d")" "$DK_ROOT/.sessions"
  [ ! -e "$DK_ROOT/.sessions/sub/$(basename "$d")" ]
  [ -f "$DK_ROOT/.sessions/cc-sess-other" ]
}
no_session_in_git() { git -C "$PROJECT" log --all -p | refute_grep 'sess-aaa\|sess-old'; }

@test "a subagent task merges without herdr and leaves no binding behind" {
  no_herdr; sub_run
  echo '# r' > "$d/report.md"
  run dk-task-close
  [ "$status" -eq 0 ]; [[ "$output" == *"merged "* ]]; [[ "$output" != *"herdr"* ]]
  [ -f "$PROJECT/f.txt" ]; [ ! -d "$wt" ]
  bindings_gone; no_session_in_git; herdr_untouched
}

@test "a subagent task can be abandoned without herdr" {
  no_herdr; sub_run
  run dk-task-close --abandon 不做了
  [ "$status" -eq 0 ]; [ ! -d "$wt" ]
  bindings_gone; no_session_in_git; herdr_untouched
}

@test "--auto on a subagent task: declines in text, merge-close equals merge" {
  no_herdr; sub_run
  sed -i 's/^DK_FINISH=.*/DK_FINISH="merge-close"/' "$d/.task.env"
  printf '# r\n結果：\n' > "$d/report.md"
  run dk-task-close --auto
  [ "$status" -eq 6 ]; [[ "$output" == *"等你拍板"*"auto-declined: "* ]]
  no_session_in_git
  sha=$(git -C "$wt" rev-parse --short HEAD)
  for l in "wave-open 1 base x" "wave-close 1 tests ok (true)" "commit $sha wave 1" "review 1 verdict a: ok" "review task skipped: 單波"; do dk-process "$l"; done
  run dk-task-close --auto
  [ "$status" -eq 0 ]; [[ "$output" == *"已自動合併"* ]]
  refute_grep -q 'task tab close' "$d/process.md"
  bindings_gone; herdr_untouched
}

@test "inside herdr a subagent task still never calls it" {
  trap_herdr; export CLAUDE_CODE_SESSION_ID=sess-aaa
  sub_run
  [ "$(cat "$DK_ROOT/.sessions/$HERDR_PANE_ID")" = "$(basename "$d")" ]
  dk-resume login >/dev/null
  dk-pending add "選哪個" A B >/dev/null
  dk-watch --ensure
  echo '# r' > "$d/report.md"
  dk-task-close
  bindings_gone; herdr_untouched
}

@test "dk-pending, dk-status, dk-metrics and dk-timeline work for a subagent task without herdr" {
  no_herdr; sub_run
  run dk-pending add "選哪個" A B
  [ "$status" -eq 0 ]; [[ "$output" == *"待決 1"* ]]
  [ "$(dk-pending add "再選一個" A B 2>/dev/null)" = 2 ]
  dk-status --json | jq -e . >/dev/null
  dk-status --json login | jq -e . >/dev/null
  dk-metrics login >/dev/null
  dk-timeline login >/dev/null
  herdr_untouched
}

@test "a panes task still refuses to run outside herdr" {
  d=$(fixture_task login 登入); no_herdr
  run dk-task-new cart 購物車;    [ "$status" -ne 0 ]; [[ "$output" == *"not running inside herdr"* ]]
  run dk-task-new login --gate1;  [ "$status" -ne 0 ]; [[ "$output" == *"not running inside herdr"* ]]
  run dk-leader login --run;      [ "$status" -ne 0 ]; [[ "$output" == *"not running inside herdr"* ]]
  run dk-leader cart 購物車;      [ "$status" -ne 0 ]; [[ "$output" == *"not running inside herdr"* ]]
  run dk-resume login;            [ "$status" -ne 0 ]
  [ ! -e "$DK_ROOT/.sessions/cc-sess-aaa" ]
}

@test "a subagent task needs something to bind to" {
  no_herdr; unset CLAUDE_CODE_SESSION_ID
  run dk-task-new login 登入 --workers subagents
  [ "$status" -ne 0 ]; [[ "$output" == *"CLAUDE_CODE_SESSION_ID"* ]]
  refute compgen -G "$DK_ROOT/tasks/*-login"
}

# ── AC9：dk-resume ───────────────────────────────────────────────────────────
@test "dk-resume tells per member whether to SendMessage or respawn" {
  no_herdr; sub_run; n=$(basename "$d"); s="$DK_ROOT/.sessions/sub/$n"
  now=$(date +%s)
  printf '%s\n' "login-backend sub:ag1 $now dev 1 0" "login-qa sub:ag2 $now review 1 0" \
    "login-it sub:- $now dev 1 0" "login-frontend sub:ag4 $now dev 1 0" "login-reviewer-a sub:ag5 $now review 0 0" > "$d/.panes"
  echo "ag2 -" > "$s/login-qa"; echo "ag4 sess-old" > "$s/login-frontend"; echo "ag5 sess-old" > "$s/login-reviewer-a"
  dk-process "model 1 login-frontend frontend claude M sonnet/high"
  dk-process "model 1 login-backend backend claude L opus/medium"
  sed -i 's/^DK_WAVE=.*/DK_WAVE="1"/' "$d/.task.env"
  run dk-resume login
  [ "$status" -eq 0 ]
  [[ "$output" == *"watch: 子代理模式不用守望"* ]]
  grep -q 'login-backend.*同一個 session → SendMessage 給 ag1' <<< "$output"
  grep -q 'login-qa.*session 不同.*dk-spawn qa --resume' <<< "$output"
  grep -q 'login-it.*未登記.*dk-spawn it --resume' <<< "$output"
  grep -q 'login-frontend.*session 不同.*dk-spawn frontend --resume --kind claude --tier M --model sonnet --effort high' <<< "$output"
  grep -q 'login-reviewer-a.*session 不同.*dk-wave-close --agent login-reviewer-a.*dk-review 1' <<< "$output"
  # /clear 之後是新的 session：重新綁定，原本那位也要重派
  export CLAUDE_CODE_SESSION_ID=sess-new
  run dk-resume; [ "$status" -ne 0 ]
  run dk-resume login; [ "$status" -eq 0 ]
  [ "$(cat "$DK_ROOT/.sessions/cc-sess-new")" = "$n" ]
  grep -q 'login-backend.*session 不同.*dk-spawn backend --resume --kind claude --tier L --model opus --effort medium' <<< "$output"
  herdr_untouched
}

@test "dk-resume prints nothing odd on stderr for a member that was never registered" {
  no_herdr; sub_run; echo "login-it sub:ag9 $(date +%s) dev 1 0" > "$d/.panes"
  dk-resume login > "$PROJECT/out" 2> "$PROJECT/err"
  grep -q 'login-it.*session 不同' "$PROJECT/out"
  [ ! -s "$PROJECT/err" ] || { cat "$PROJECT/err"; false; }
}

# ── 一個 session 一次只帶一個任務 ────────────────────────────────────────────
swapped() { grep -qF "這個 session 原本在跑 $1，現在換成 $2；回去先 dk-resume $1" "$PROJECT/err"; }
no_swap() { refute_grep '這個 session 原本在跑' "$PROJECT/err"; }

@test "rebinding the session away from an open subagent task says so in dk-task-new, dk-resume and dk-leader" {
  no_herdr; gate1_task 2>"$PROJECT/err" >/dev/null; no_swap
  c=$(dk-task-new cart 購物車 --workers subagents 2>"$PROJECT/err"); swapped login cart; [ -d "$c" ]
  dk-resume login 2>"$PROJECT/err" >/dev/null; swapped cart login
  dk-resume login 2>"$PROJECT/err" >/dev/null; no_swap          # 綁的就是它
  dk-resume cart 2>/dev/null >/dev/null
  dk-leader login --run 2>"$PROJECT/err" >/dev/null; swapped cart login
  dk-leader login --run 2>"$PROJECT/err" >/dev/null; no_swap
  dk-resume cart 2>/dev/null >/dev/null; rm "$c/.panes"         # 結案的任務不用回去
  dk-resume login 2>"$PROJECT/err" >/dev/null; no_swap
  herdr_untouched
}

@test "rebinding between panes tasks stays silent; one subagent side is enough to say so" {
  export CLAUDE_CODE_SESSION_ID=sess-aaa
  dk-task-new login 登入 >/dev/null 2>&1
  dk-task-new cart 購物車 2>"$PROJECT/err" >/dev/null; no_swap
  dk-resume login 2>"$PROJECT/err" >/dev/null; no_swap
  dk-task-new pay 付款 --workers subagents 2>"$PROJECT/err" >/dev/null; swapped login pay
  dk-resume cart 2>"$PROJECT/err" >/dev/null; swapped pay cart
}

@test "dk-task-new warns when a subagent task is made where no claude session can be seen" {
  dk-task-new login 登入 --workers subagents 2>"$PROJECT/err" >/dev/null
  grep -q 'WARN.*CLAUDE_CODE_SESSION_ID.*Claude Code' "$PROJECT/err"
  dk-task-new cart 購物車 2>"$PROJECT/err" >/dev/null; refute_grep CLAUDE_CODE_SESSION_ID "$PROJECT/err"
  CLAUDE_CODE_SESSION_ID=sess-aaa dk-task-new pay 付款 --workers subagents 2>"$PROJECT/err" >/dev/null
  refute_grep CLAUDE_CODE_SESSION_ID "$PROJECT/err"
}

@test "dk-leader --run writes DK_BASE before DK_WORKTREE; a half-cut task asks to check the last run first" {
  no_herdr; d=$(gate1_task)
  # DK_WORKTREE 有值就當成切好了，所以它要最後寫；記下 dk_env_set 每次改哪個鍵
  printf '#!/usr/bin/env bash\nfor a; do case "$a" in k=DK_BASE|k=DK_WORKTREE) echo "$a" >> "%s";; esac; done\nexec "%s" "$@"\n' \
    "$PROJECT/keys" "$(type -P awk)" > "$PROJECT/trap/awk"; chmod +x "$PROJECT/trap/awk"
  dk-leader login --run >/dev/null; rm "$PROJECT/trap/awk"; hash -r
  [ "$(tr '\n' ' ' < "$PROJECT/keys")" = "k=DK_BASE k=DK_WORKTREE " ] || { cat "$PROJECT/keys"; false; }
  sed -i 's/^DK_WORKTREE=.*/DK_WORKTREE=""/' "$d/.task.env"
  run dk-leader login --run
  [ "$status" -ne 0 ]; [[ "$output" == *"先確認"*"沒有在跑"*"再刪"*"專案主樹（--no-worktree）"*"主樹不要刪"*"只刪 .repos"* ]] || { echo "$output"; false; }
}

# ── install.sh ───────────────────────────────────────────────────────────────
@test "install.sh warns and goes on without herdr, still refuses an old one" {
  t="$PROJECT/target"; mkdir -p "$t"; cp -r "$DK_ROOT" "$t/.dkbo"
  mkdir -p "$PROJECT/bin"   # 一個沒有 herdr 的 PATH
  for c in bash env dirname basename mkdir ln cat cp grep sed awk tail head tr touch chmod readlink rm git cut sort uname mktemp ls date; do
    p=$(command -v "$c") && ln -sf "$p" "$PROJECT/bin/$c"
  done
  run env -u DK_ROOT -u DK_PROJECT_ROOT PATH="$PROJECT/bin" "$t/.dkbo/install.sh"
  [ "$status" -eq 0 ]; [[ "$output" == *"herdr"*"subagents"*"installed into"* ]]
  [ -L "$t/.claude/skills/dkbo-run" ]
  run env -u DK_ROOT -u DK_PROJECT_ROOT HERDR_STUB_VERSION=0.8.0 "$t/.dkbo/install.sh"
  [ "$status" -ne 0 ]; [[ "$output" == *"older"* ]]
}
