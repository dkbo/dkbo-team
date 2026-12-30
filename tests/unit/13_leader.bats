load ../helpers
setup() { setup_project; }
teardown() { teardown_project; }

@test "dk-leader opens a named leader pane" {
  run dk-leader pay "金流"; [ "$status" -eq 0 ]; [ "$output" = "leader-pay wC:p2" ]
  grep -q -- "--current --direction right --cwd $PROJECT --no-focus --env DK_ROOT=$DK_ROOT --env HERDR_ENV=1" "$HERDR_STUB_LOG"
  grep -q '^agent start leader-pay --kind claude --pane wC:p2 -- --model opus --effort medium --permission-mode auto --add-dir '"$PROJECT"' --settings '"$DK_ROOT"'/hooks/claude-leader.settings.json --name '"$(basename "$PROJECT")"'・金流$' "$HERDR_STUB_LOG"
  grep -q 'dk-task-new pay "金流"' "$HERDR_STUB_LOG"
}
@test "dk-leader validates short name" { run dk-leader Pay x; [ "$status" -eq 1 ]; }
@test "dk-leader rejects a display name with backslash/quote/dollar/backtick" {
  run dk-leader pay 'abc\'; [ "$status" -eq 1 ]
}
@test "dk-leader rejects unknown model/effort and unknown kind" {
  run dk-leader pay x --model gpt-5; [ "$status" -eq 1 ]; [[ "$output" == *"unknown model"* ]]
  run dk-leader pay x --effort ultra; [ "$status" -eq 1 ]; [[ "$output" == *"unknown effort"* ]]
  run dk-leader pay x --kind nope;  [ "$status" -eq 1 ]
  refute_grep '^agent start' "$HERDR_STUB_LOG"
}
@test "dk-leader dies cleanly when pane split fails" {
  HERDR_STUB_FAIL="pane split" run dk-leader pay x; [ "$status" -eq 1 ]; [[ "$output" == *"no pane_id"* ]]
}
@test "dk-leader's first prompt waits for the leader to start, and a failure keeps the pane" {
  dk-leader pay "金流" >/dev/null
  p=$(grep '^agent prompt leader-pay ' "$HERDR_STUB_LOG")
  [[ "$p" == *"--wait --until working"* ]]
  : > "$HERDR_STUB_LOG"
  HERDR_STUB_FAIL="agent prompt" run dk-leader pay "金流"
  [ "$status" -eq 1 ]; [[ "$output" == *"first prompt"* ]]
  refute_grep '^pane close' "$HERDR_STUB_LOG"
}

@test "領導首段提示沒被確認而它閒著 → 自動補送一次" {
  HERDR_STUB_FAIL_FIRST="agent prompt" run dk-leader pay "金流"; [ "$status" -eq 0 ]
  [ "$(grep -c '^agent prompt leader-pay ' "$HERDR_STUB_LOG")" = 2 ]
}

# --- dk-leader <short> --run：實體化 + 交棒（0.10.0） ---------------------------
# 單 repo 與多 repo（DK_REPOS）兩種模式。

mk() { # 一個過了關卡①、還沒實體化的任務
  dk-task-new login "使用者登入" >/dev/null
  dk-process "brief-review skipped: 單元測試"
  dk-task-new login --gate1 >/dev/null
  d="$DK_ROOT/tasks/$(date +%F)-login"
}

@test "--run 實體化 worktree 與任務根 tab、改寫 .task.env、交棒給根 pane" {
  mk
  base=$(git -C "$PROJECT" rev-parse HEAD)
  run dk-leader login --run; [ "$status" -eq 0 ]
  # worktree 與分支（原本在 05_task_new，0.10.0 起是 --run 的事）
  git -C "$PROJECT" worktree list --porcelain | grep -qx "worktree $WORKTREE_PATH"
  [ "$(git -C "$WORKTREE_PATH" rev-parse --abbrev-ref HEAD)" = dk/login ]
  # 任務根 tab：開在人當下所在的 workspace（HERDR_WORKSPACE_ID，這裡與 DK_WORKSPACE 同為 wB），label 是 tab 標題
  grep -q "^tab create --workspace wB --cwd $PROJECT --label $(basename "$PROJECT")・使用者登入・準備中 --no-focus --env DK_ROOT=$DK_ROOT --env HERDR_ENV=1\$" "$HERDR_STUB_LOG"
  refute_grep '^workspace create' "$HERDR_STUB_LOG"
  refute_grep '^workspace get' "$HERDR_STUB_LOG"
  refute_grep '^tab rename' "$HERDR_STUB_LOG"
  # .task.env：DK_TASK_TAB／DK_ROOT_PANE／DK_LEADER_PANE／DK_WORKTREE／DK_BASE 五欄，DK_WORKSPACE 維持原值
  grep -q '^DK_WORKSPACE="wB"$' "$d/.task.env"
  grep -q '^DK_TASK_TAB="wB:t2"$' "$d/.task.env"
  grep -q '^DK_ROOT_PANE="wB:p10"$' "$d/.task.env"
  grep -q '^DK_LEADER_PANE="wB:p10"$' "$d/.task.env"
  grep -q "^DK_WORKTREE=\"$WORKTREE_PATH\"$" "$d/.task.env"
  grep -q "^DK_BASE=\"$base\"$" "$d/.task.env"
  # 交棒
  grep -q '^agent rename wB:p1 --clear$' "$HERDR_STUB_LOG"
  grep -q "^agent start leader-login --kind claude --pane wB:p10 -- --model opus --effort medium --permission-mode auto --add-dir $PROJECT --settings $DK_ROOT/hooks/claude-leader.settings.json --name $(basename "$PROJECT")・使用者登入 --remote-control $(basename "$PROJECT")・使用者登入\$" "$HERDR_STUB_LOG"
  grep -q '^agent prompt leader-login .*--wait --until working' "$HERDR_STUB_LOG"
  [ "$(cat "$DK_ROOT/.sessions/wB:p10")" = "$(basename "$d")" ]
  [ ! -f "$DK_ROOT/.sessions/wB:p1" ]
  grep -q 'materialize repos main tab wB:t2' "$d/process.md"
  grep -q 'handoff run-leader pane wB:p10' "$d/process.md"
}

@test "--run: DK_WORKSPACE 原本是空的就用 HERDR_WORKSPACE_ID 補上並落盤（Important 1 正面）" {
  HERDR_WORKSPACE_ID="" dk-task-new login "使用者登入" >/dev/null
  dk-process "brief-review skipped: 單元測試"
  dk-task-new login --gate1 >/dev/null
  d="$DK_ROOT/tasks/$(date +%F)-login"
  grep -q '^DK_WORKSPACE=""$' "$d/.task.env"
  HERDR_WORKSPACE_ID="wX" run dk-leader login --run; [ "$status" -eq 0 ]
  grep -q '^DK_WORKSPACE="wX"$' "$d/.task.env"
  grep -q -- "--workspace wX " "$HERDR_STUB_LOG"
}

@test "--run: DK_WORKSPACE 原本非空時以當下的 HERDR_WORKSPACE_ID 為準並回寫（Important 1 反面；bklog AC11 語意反轉）" {
  # 0.16.0 起 tab 開在人叫 /dkbo-run 當下所在的 workspace（人拍板的語意反轉，ruling 2026-09-24T14:52）：
  # 原本這條守的是「非空就不被改寫」，現在守的是它的反面
  mk   # HERDR_WORKSPACE_ID=wB 建立時已落盤 DK_WORKSPACE="wB"
  HERDR_WORKSPACE_ID="wZ" run dk-leader login --run; [ "$status" -eq 0 ]
  grep -q '^DK_WORKSPACE="wZ"$' "$d/.task.env"
  grep -q -- "--workspace wZ " "$HERDR_STUB_LOG"
  refute_grep -- "--workspace wB " "$HERDR_STUB_LOG"
}

@test "--run: DK_WORKSPACE 與 HERDR_WORKSPACE_ID 都是空的就拒絕並說明要在 herdr 內跑（AC1）" {
  HERDR_WORKSPACE_ID="" dk-task-new login "使用者登入" >/dev/null
  dk-process "brief-review skipped: 單元測試"
  dk-task-new login --gate1 >/dev/null
  d="$DK_ROOT/tasks/$(date +%F)-login"
  grep -q '^DK_WORKSPACE=""$' "$d/.task.env"
  HERDR_WORKSPACE_ID="" run dk-leader login --run
  [ "$status" -ne 0 ]
  [[ "$output" == *"都是空的"* ]]
  refute_grep '^tab create' "$HERDR_STUB_LOG"
  git -C "$PROJECT" worktree list --porcelain > "$PROJECT/.worktree-list"
  refute_grep -x "worktree $WORKTREE_PATH" "$PROJECT/.worktree-list"
  git -C "$PROJECT" branch --list > "$PROJECT/.branch-list"
  refute_grep 'dk/login' "$PROJECT/.branch-list"
  [ ! -f "$d/.repos" ]
}

@test "--run 起 codex 領導時不帶 --name（AC19 反面）" {
  mk
  run dk-leader login --run --kind codex; [ "$status" -eq 0 ]
  grep -q '^agent start leader-login --kind codex --pane wB:p10 -- ' "$HERDR_STUB_LOG"
  refute_grep -- '--name ' "$HERDR_STUB_LOG"
}

@test "--run 主 repo的 .dkbo/tasks/INDEX.md 已追蹤且已修改時仍要過（Important 1 回歸：本倉這種 .dkbo/ 進版控的專案）" {
  mk
  git -C "$PROJECT" add .dkbo
  git -C "$PROJECT" -c user.name=t -c user.email=t@t commit -q -m "track .dkbo"
  echo more >> "$DK_ROOT/tasks/INDEX.md"   # .dkbo/tasks/INDEX.md 已追蹤且已修改
  run dk-leader login --run; [ "$status" -eq 0 ]
}

@test "--run 尊重 DK_WORKTREE_DIR" {
  mk
  DK_WORKTREE_DIR="$PROJECT/wt" run dk-leader login --run; [ "$status" -eq 0 ]
  grep -q "^DK_WORKTREE=\"$PROJECT/wt/login\"$" "$d/.task.env"
  [ -d "$PROJECT/wt/login" ]
}

@test "--run 對 DK_NO_WORKTREE 的任務不切 worktree，DK_WORKTREE 指主樹" {
  dk-task-new login "使用者登入" --no-worktree >/dev/null
  dk-process "brief-review skipped: 單元測試"; dk-task-new login --gate1 >/dev/null
  d="$DK_ROOT/tasks/$(date +%F)-login"
  run dk-leader login --run; [ "$status" -eq 0 ]
  grep -q "^DK_WORKTREE=\"$PROJECT\"$" "$d/.task.env"
  grep -Eq '^DK_BASE="[0-9a-f]{40}"$' "$d/.task.env"
  [ ! -e "$WORKTREE_PATH" ]
  grep -q '^tab create ' "$HERDR_STUB_LOG"
}

@test "--run 在分支已存在時拒絕，.task.env 原封不動" {
  mk
  git -C "$PROJECT" branch dk/login
  run dk-leader login --run; [ "$status" -eq 1 ]; [[ "$output" == *"git worktree add 失敗"* ]]
  grep -q '^DK_WORKTREE=""$' "$d/.task.env"; grep -q '^DK_WORKSPACE="wB"$' "$d/.task.env"
  grep -q '^DK_TASK_TAB=""$' "$d/.task.env"
  refute_grep '^tab create' "$HERDR_STUB_LOG"
}

@test "--run: tab create 失敗就清掉 worktree、分支並還原 .task.env" {
  mk
  HERDR_STUB_FAIL="tab create" run dk-leader login --run; [ "$status" -ne 0 ]
  [ ! -e "$WORKTREE_PATH" ]
  refute_grep -qx 'dk/login' <(git -C "$PROJECT" branch --format='%(refname:short)')
  grep -q '^DK_WORKTREE=""$' "$d/.task.env"; grep -q '^DK_BASE=""$' "$d/.task.env"
  grep -q '^DK_TASK_TAB=""$' "$d/.task.env"
  grep -q '^DK_WORKSPACE="wB"$' "$d/.task.env"; grep -q '^DK_ROOT_PANE="wB:p1"$' "$d/.task.env"
  grep -q '^DK_LEADER_PANE="wB:p1"$' "$d/.task.env"
  refute_grep '^agent start' "$HERDR_STUB_LOG"
}

@test "--run: 交棒前失敗時 rollback 連 tab 一起關掉" {
  mk
  HERDR_STUB_FAIL="agent rename" run dk-leader login --run; [ "$status" -ne 0 ]
  grep -q '^tab close wB:t2$' "$HERDR_STUB_LOG"
  [ ! -e "$WORKTREE_PATH" ]
  refute_grep -qx 'dk/login' <(git -C "$PROJECT" branch --format='%(refname:short)')
  grep -q '^DK_WORKTREE=""$' "$d/.task.env"; grep -q '^DK_WORKSPACE="wB"$' "$d/.task.env"
  grep -q '^DK_TASK_TAB=""$' "$d/.task.env"
  refute_grep '^agent start' "$HERDR_STUB_LOG"
}

@test "--run 需要關卡①、也不准有開著的波" {
  dk-task-new login "使用者登入" >/dev/null
  d="$DK_ROOT/tasks/$(date +%F)-login"
  run dk-leader login --run; [ "$status" -eq 1 ]; [[ "$output" == *"gate1"* ]]
  dk-process "brief-review skipped: 單元測試"; dk-task-new login --gate1 >/dev/null
  sed -i 's/^DK_WAVE=.*/DK_WAVE="1"/' "$d/.task.env"
  run dk-leader login --run; [ "$status" -eq 1 ]; [[ "$output" == *"波"* ]]
  refute_grep '^tab create' "$HERDR_STUB_LOG"
  [ ! -e "$WORKTREE_PATH" ]
}

@test "--run 對不存在的任務乾淨地死" {
  run dk-leader nosuch --run; [ "$status" -eq 1 ]; [[ "$output" == *"nosuch"* ]]
}

@test "--run 重跑是幂等的：已交棒就只印一行" {
  mk
  dk-leader login --run >/dev/null
  : > "$HERDR_STUB_LOG"
  run dk-leader login --run; [ "$status" -eq 0 ]; [[ "$output" == *"已交棒"* ]]
  refute_grep '^tab create' "$HERDR_STUB_LOG"
  refute_grep '^agent start' "$HERDR_STUB_LOG"
}

@test "--run 已實體化但根 pane 沒有領導：跳過實體化，只重做交棒" {
  mk
  dk-leader login --run >/dev/null
  rm -f "$HERDR_STUB_RESPONSES/agent_get.wB:p10.json"   # 執行領導掛了
  : > "$HERDR_STUB_LOG"
  run dk-leader login --run; [ "$status" -eq 0 ]
  refute_grep '^tab create' "$HERDR_STUB_LOG"
  grep -q '^agent start leader-login --kind claude --pane wB:p10 -- ' "$HERDR_STUB_LOG"
  git -C "$PROJECT" worktree list --porcelain | grep -qx "worktree $WORKTREE_PATH"
}

@test "--run: 已實體化但任務 tab 已不在時拒絕並提示人工收拾" {
  mk
  dk-leader login --run >/dev/null
  : > "$HERDR_STUB_LOG"
  HERDR_STUB_FAIL="tab get" run dk-leader login --run
  [ "$status" -eq 1 ]; [[ "$output" == *"已不在；先人工收拾"* ]]
  refute_grep '^agent start' "$HERDR_STUB_LOG"
}

# --- 多 repo（DK_REPOS 非空）：AC3 AC4 AC20 ------------------------------------

@test "--run 多 repo：每個 repo 一個 worktree、.repos 三列、DK_WORKTREE 是主 repo 的" {
  setup_multirepo; mk
  run dk-leader login --run; [ "$status" -eq 0 ]
  for n in main api shared; do
    [ -d "$PROJECT/.worktrees/login/$n" ]
    [ "$(git -C "$PROJECT/.worktrees/login/$n" rev-parse --abbrev-ref HEAD)" = dk/login ]
  done
  [ "$(grep -c . "$d/.repos")" -eq 3 ]
  grep -q "^main $PROJECT $PROJECT/.worktrees/login/main [0-9a-f]\{40\}$" "$d/.repos"
  grep -q "^api $REPO_API $PROJECT/.worktrees/login/api [0-9a-f]\{40\}$" "$d/.repos"
  grep -q "^shared $REPO_SHARED $PROJECT/.worktrees/login/shared [0-9a-f]\{40\}$" "$d/.repos"
  [ "$(head -1 "$d/.repos" | awk '{print $1}')" = main ]   # 主 repo 永遠第一列
  grep -q "^DK_WORKTREE=\"$PROJECT/.worktrees/login/main\"\$" "$d/.task.env"
  grep -q "^DK_BASE=\"$(git -C "$PROJECT" rev-parse HEAD)\"\$" "$d/.task.env"
  grep -q 'materialize repos main api shared tab wB:t2' "$d/process.md"
}

@test "--run 單 repo 也寫 .repos：一列，名字 main" {
  mk
  run dk-leader login --run; [ "$status" -eq 0 ]
  [ "$(grep -c . "$d/.repos")" -eq 1 ]
  grep -q "^main $PROJECT $WORKTREE_PATH [0-9a-f]\{40\}\$" "$d/.repos"
}

@test "--run 多 repo 下拒絕 DK_NO_WORKTREE" {
  setup_multirepo
  dk-task-new login "使用者登入" --no-worktree >/dev/null
  dk-process "brief-review skipped: 單元測試"; dk-task-new login --gate1 >/dev/null
  d="$DK_ROOT/tasks/$(date +%F)-login"
  run dk-leader login --run; [ "$status" -eq 1 ]; [[ "$output" == *"DK_NO_WORKTREE"* ]]
  refute_grep '^tab create' "$HERDR_STUB_LOG"
  [ ! -e "$d/.repos" ]; [ ! -e "$PROJECT/.worktrees/login" ]
}

@test "--run 任一 repo 工作樹不乾淨就拒絕並點名該 repo" {
  setup_multirepo; mk
  repo_dirty_tracked "$REPO_API"
  run dk-leader login --run; [ "$status" -eq 1 ]; [[ "$output" == *"api"* ]]
  [ ! -e "$PROJECT/.worktrees/login" ]; [ ! -e "$d/.repos" ]
  refute_grep '^tab create' "$HERDR_STUB_LOG"
}

@test "--run 多 repo：tab create 失敗就清掉全部 worktree、分支與 .repos" {
  setup_multirepo; mk
  HERDR_STUB_FAIL="tab create" run dk-leader login --run; [ "$status" -ne 0 ]
  [ ! -e "$PROJECT/.worktrees/login/main" ]
  [ ! -e "$PROJECT/.worktrees/login/api" ]
  [ ! -e "$PROJECT/.worktrees/login/shared" ]
  refute_grep -qx 'dk/login' <(git -C "$PROJECT" branch --format='%(refname:short)')
  refute_grep -qx 'dk/login' <(git -C "$REPO_API" branch --format='%(refname:short)')
  refute_grep -qx 'dk/login' <(git -C "$REPO_SHARED" branch --format='%(refname:short)')
  [ ! -e "$d/.repos" ]
  grep -q '^DK_WORKTREE=""$' "$d/.task.env"; grep -q '^DK_WORKSPACE="wB"$' "$d/.task.env"
  grep -q '^DK_TASK_TAB=""$' "$d/.task.env"
}

@test "--run 多 repo：交棒前失敗時 rollback 連 tab 一起關掉" {
  setup_multirepo; mk
  HERDR_STUB_FAIL="agent rename" run dk-leader login --run; [ "$status" -ne 0 ]
  grep -q '^tab close wB:t2$' "$HERDR_STUB_LOG"
  [ ! -e "$PROJECT/.worktrees/login/main" ]
  [ ! -e "$PROJECT/.worktrees/login/api" ]
  [ ! -e "$PROJECT/.worktrees/login/shared" ]
  [ ! -e "$d/.repos" ]
  grep -q '^DK_WORKTREE=""$' "$d/.task.env"; grep -q '^DK_TASK_TAB=""$' "$d/.task.env"
  refute_grep '^agent start' "$HERDR_STUB_LOG"
}

@test "--run 某個 repo 的 dk/<short> 分支已存在時點名它並清掉先切好的" {
  setup_multirepo; mk
  git -C "$REPO_SHARED" branch dk/login
  run dk-leader login --run; [ "$status" -eq 1 ]; [[ "$output" == *"shared"* ]]
  [ ! -e "$PROJECT/.worktrees/login/main" ]; [ ! -e "$PROJECT/.worktrees/login/api" ]
  refute_grep -qx 'dk/login' <(git -C "$REPO_API" branch --format='%(refname:short)')
  [ ! -e "$d/.repos" ]
  refute_grep '^tab create' "$HERDR_STUB_LOG"
}

@test "AC20: 每個 worktree 切好後在該 worktree 內、乾淨環境跑 DK_SETUP_CMD_<名>" {
  setup_multirepo
  cat > "$PROJECT/setup.sh" <<'S'
#!/usr/bin/env bash
pwd > setup-ran.txt
env | grep -c '^DK_' >> setup-ran.txt || true
S
  chmod +x "$PROJECT/setup.sh"
  printf 'DK_SETUP_CMD_api="%s"\n' "$PROJECT/setup.sh" >> "$DK_ROOT/settings.env"
  mk
  run dk-leader login --run; [ "$status" -eq 0 ]
  f="$PROJECT/.worktrees/login/api/setup-ran.txt"
  [ -f "$f" ]
  [ "$(sed -n 1p "$f")" = "$PROJECT/.worktrees/login/api" ]   # cwd 是那個 repo 的 worktree
  [ "$(sed -n 2p "$f")" = 0 ]                                  # 一個 DK_* 都沒漏進去
  [ ! -e "$PROJECT/.worktrees/login/main/setup-ran.txt" ]      # 沒設 DK_SETUP_CMD 就不跑
  [ ! -e "$PROJECT/.worktrees/login/shared/setup-ran.txt" ]
}

@test "AC20: 鉤子失敗只警告並記 process，不 rollback" {
  setup_multirepo
  printf 'DK_SETUP_CMD_api="exit 7"\n' >> "$DK_ROOT/settings.env"
  mk
  run dk-leader login --run; [ "$status" -eq 0 ]
  [[ "$output" == *"setup"* ]]
  grep -q 'setup api failed' "$d/process.md"
  [ -d "$PROJECT/.worktrees/login/api" ]        # worktree 本身是好的，不因鉤子而收掉
  grep -q '^agent start leader-login ' "$HERDR_STUB_LOG"
}

@test "AC20: 單 repo 模式也跑 DK_SETUP_CMD" {
  printf 'DK_SETUP_CMD="pwd > setup-ran.txt"\n' >> "$DK_ROOT/settings.env"
  mk
  run dk-leader login --run; [ "$status" -eq 0 ]
  [ "$(cat "$WORKTREE_PATH/setup-ran.txt")" = "$WORKTREE_PATH" ]
}

@test "AC20 回歸: 鉤子讀一次 stdin 仍能跑完 N 個 repo（Important 2）" {
  setup_multirepo
  printf 'DK_SETUP_CMD_api="cat >/dev/null; pwd > setup-ran.txt"\n' >> "$DK_ROOT/settings.env"
  printf 'DK_SETUP_CMD_shared="pwd > setup-ran.txt"\n' >> "$DK_ROOT/settings.env"
  mk
  run dk-leader login --run; [ "$status" -eq 0 ]
  [ -f "$PROJECT/.worktrees/login/api/setup-ran.txt" ]
  [ -f "$PROJECT/.worktrees/login/shared/setup-ran.txt" ]
}

@test "--run 的已實體化判別器是 .repos，不是 DK_WORKTREE" {
  mk
  dk-leader login --run >/dev/null
  rm -f "$HERDR_STUB_RESPONSES/agent_get.wB:p10.json"   # 執行領導掛了，要重交棒
  sed -i 's#^DK_WORKTREE=.*#DK_WORKTREE=""#' "$d/.task.env"
  : > "$HERDR_STUB_LOG"
  run dk-leader login --run; [ "$status" -eq 0 ]
  refute_grep '^tab create' "$HERDR_STUB_LOG"
  git -C "$PROJECT" worktree list --porcelain | grep -qx "worktree $WORKTREE_PATH"
}

# ── bklog AC11：--run 的 tab 開在人當下所在的 workspace ───────────────────────
@test "bklog AC11: HERDR_WORKSPACE_ID 與 DK_WORKSPACE 不同 → tab 開在當下的、回寫 DK_WORKSPACE 並記 process" {
  mk   # 建立時落盤 DK_WORKSPACE="wB"；人後來換到 wZ 叫 /dkbo-run
  HERDR_WORKSPACE_ID="wZ" run dk-leader login --run; [ "$status" -eq 0 ]
  grep -q -- "^tab create --workspace wZ " "$HERDR_STUB_LOG"
  refute_grep -- "--workspace wB " "$HERDR_STUB_LOG"
  grep -q '^DK_WORKSPACE="wZ"$' "$d/.task.env"
  grep -qF ' workspace wB → wZ（--run 開在當下所在的 workspace）' "$d/process.md"
  [[ "$output" == *"workspace wB → wZ"* ]]
}
@test "bklog AC11: HERDR_WORKSPACE_ID 空時退回 DK_WORKSPACE，不記 workspace 行" {
  mk
  HERDR_WORKSPACE_ID="" run dk-leader login --run; [ "$status" -eq 0 ]
  grep -q -- "^tab create --workspace wB " "$HERDR_STUB_LOG"
  grep -q '^DK_WORKSPACE="wB"$' "$d/.task.env"
  refute_grep -F ' workspace wB → ' "$d/process.md"
}
@test "bklog AC11: 兩者相同時不回寫也不記 process" {
  mk
  run dk-leader login --run; [ "$status" -eq 0 ]   # setup 的 HERDR_WORKSPACE_ID=wB
  grep -q -- "^tab create --workspace wB " "$HERDR_STUB_LOG"
  refute_grep -F '（--run 開在當下所在的 workspace）' "$d/process.md"
  refute_grep -qF '→' <<< "$output"
}
@test "DK_LAYOUT=tabs: the planning leader opens a titled planning tab instead of splitting" {
  echo 'DK_LAYOUT="tabs"' >> "$DK_ROOT/settings.env"
  run dk-leader pay "金流"; [ "$status" -eq 0 ]; [ "$output" = "leader-pay wB:p10" ]
  refute_grep -q '^pane split' "$HERDR_STUB_LOG"
  grep -q "^tab create --workspace wB --cwd $PROJECT --label $(basename "$PROJECT")・金流・計畫中 --no-focus --env DK_ROOT=$DK_ROOT --env HERDR_ENV=1\$" "$HERDR_STUB_LOG"
}

@test "--run 不洗掉 --gate1 凍結的 DK_FINISH" {
  dk-task-new login "使用者登入" >/dev/null; d="$DK_ROOT/tasks/$(date +%F)-login"
  dk-process "brief-review skipped: 單元測試"
  sed -i 's/^結案方式：.*/結案方式：自動合併/' "$d/brief.md"
  dk-task-new login --gate1 >/dev/null
  grep -q '^DK_FINISH="merge"$' "$d/.task.env"
  run dk-leader login --run; [ "$status" -eq 0 ]
  grep -q '^DK_FINISH="merge"$' "$d/.task.env"
}

# --- subworker AC8：子代理任務的 --run ------------------------------------------------
mks() { # 沒有 herdr、session A 開題到關卡①
  no_herdr; claude_host sess-a
  d=$(dk-task-new login "使用者登入" --workers subagents)
  dk-process "brief-review skipped: 單元測試"; dk-task-new login --gate1 >/dev/null
}
@test "subworker: --run 切 worktree、寫 .repos、跑鉤子，不開 tab、不起領導，綁到目前 session" {
  mks; echo 'DK_SETUP_CMD="pwd > setup.ran"' >> "$DK_ROOT/settings.env"
  base=$(git -C "$PROJECT" rev-parse HEAD)
  export CLAUDE_CODE_SESSION_ID=sess-b
  run dk-leader login --run; [ "$status" -eq 0 ] || { echo "$output"; false; }
  [[ "$output" == *"同一個 session 接著照 run 篇跑"* ]]
  [ "$(cat "$WORKTREE_PATH/setup.ran")" = "$WORKTREE_PATH" ]; [ "$(git -C "$WORKTREE_PATH" rev-parse --abbrev-ref HEAD)" = dk/login ]
  [ "$(cat "$d/.repos")" = "main $PROJECT $WORKTREE_PATH $base" ]
  grep -qx "DK_WORKTREE=\"$WORKTREE_PATH\"" "$d/.task.env"; grep -qx "DK_BASE=\"$base\"" "$d/.task.env"; grep -qx 'DK_TASK_TAB=""' "$d/.task.env"
  [ "$(cat "$DK_ROOT/.sessions/cc-sess-b")" = "$(basename "$d")" ]
  grep -Eq '^[^ ]+ materialize repos main$' "$d/process.md"; grep -Eq '^[^ ]+ handoff run-leader subagents$' "$d/process.md"
  refute_grep 'sess-' "$d/process.md"   # process.md 進版控，不記 session 編號
  [ -z "$(stub_calls)" ]
}
@test "subworker: --run 重跑冪等；換了 session 再跑就改綁，不重切 worktree" {
  mks; dk-leader login --run >/dev/null; sum=$(cksum < "$d/process.md")
  run dk-leader login --run; [ "$status" -eq 0 ]; [[ "$output" == *"接著照 run 篇跑"* ]]; [ "$(cksum < "$d/process.md")" = "$sum" ]
  CLAUDE_CODE_SESSION_ID=sess-c run dk-leader login --run; [ "$status" -eq 0 ]
  [ "$(cat "$DK_ROOT/.sessions/cc-sess-c")" = "$(basename "$d")" ]; [ "$(cksum < "$d/process.md")" = "$sum" ]
}
@test "subworker: --run 失敗（分支已存在）就還原：沒有 .repos、.task.env 原封不動；沒過關卡①照擋" {
  mks; git -C "$PROJECT" branch dk/login; sum=$(cksum < "$d/.task.env")
  run dk-leader login --run; [ "$status" -eq 1 ]; [[ "$output" == *"dk/login"* ]]
  [ ! -e "$d/.repos" ]; [ ! -e "$WORKTREE_PATH" ]; [ "$(cksum < "$d/.task.env")" = "$sum" ]
  dk-task-new pay p --workers subagents >/dev/null
  run dk-leader pay --run; [ "$status" -eq 1 ]; [[ "$output" == *"關卡①"* ]]
}
@test "subworker: A 開題到 gate1，B 跑 --run 之後 dk-wave-open 1 成功" {
  mks; fixture_brief "$d"
  export CLAUDE_CODE_SESSION_ID=sess-b
  dk-leader login --run >/dev/null
  run dk-wave-open 1; [ "$status" -eq 0 ] || { echo "$output"; false; }
  grep -q '^DK_WAVE="1"' "$d/.task.env"
}
@test "subworker: 沒有 herdr 時開第二位領導、或多窗格任務的 --run 照舊擋下" {
  dk-task-new pay p >/dev/null; mks
  run dk-leader pay --run; [ "$status" -eq 1 ]; [[ "$output" == "dk: not running inside herdr"* ]]
  run dk-leader pay "付款"; [ "$status" -eq 1 ]; [[ "$output" == "dk: not running inside herdr"* ]]
}

# --- subworker fix2：--run 中斷後重跑 ----------------------------------------------------
cut_run() { # 依賴鉤子跑到一半，連同整個行程群組一起被砍（Bash 工具逾時就是這樣）
  sed -i '/^DK_SETUP_CMD=/d' "$DK_ROOT/settings.env"; echo "DK_SETUP_CMD=\"${1:-touch $PROJECT/hook.on; sleep 30}\"" >> "$DK_ROOT/settings.env"
  local i=0 p
  setsid dk-leader login --run >/dev/null 2>&1 3>&- & p=$!
  while [ ! -e "$PROJECT/hook.on" ] && [ "$i" -lt 100 ]; do sleep 0.1; i=$((i + 1)); done
  [ -e "$PROJECT/hook.on" ]; kill -KILL -- "-$p"; wait "$p" 2>/dev/null || true
  [ -f "$d/.repos" ]; grep -qx 'DK_WORKTREE=""' "$d/.task.env"
  sed -i '/^DK_SETUP_CMD=/d' "$DK_ROOT/settings.env"; echo 'DK_SETUP_CMD="pwd > ../ran"' >> "$DK_ROOT/settings.env"
}
@test "subworker fix2: 鉤子跑到一半被砍 → 重跑收掉重切、鉤子重跑 → dk-wave-open 1 成功" {
  mks; fixture_brief "$d"; cut_run
  run dk-leader login --run; [ "$status" -eq 0 ] || { echo "$output"; false; }
  [ "$(cat "$PROJECT/.worktrees/ran")" = "$WORKTREE_PATH" ]; grep -qx "DK_WORKTREE=\"$WORKTREE_PATH\"" "$d/.task.env"
  run dk-wave-open 1; [ "$status" -eq 0 ] || { echo "$output"; false; }
}
@test "subworker fix2: 多 repo 切到一半被砍 → 重跑把每個 repo 都切好" {
  no_herdr; claude_host sess-a; setup_multirepo; echo "DK_SETUP_CMD_api=\"touch $PROJECT/hook.on; sleep 30\"" >> "$DK_ROOT/settings.env"
  d=$(dk-task-new login x --workers subagents); dk-process "brief-review skipped: 測試"; dk-task-new login --gate1 >/dev/null
  cut_run true; [ ! -d "$PROJECT/.worktrees/login/shared" ]; sed -i '/^DK_SETUP_CMD_api=/d' "$DK_ROOT/settings.env"
  run dk-leader login --run; [ "$status" -eq 0 ] || { echo "$output"; false; }
  for r in main api shared; do [ -e "$PROJECT/.worktrees/login/$r/.git" ] || { echo "沒切 $r"; false; }; done
}
@test "subworker fix2: 半成品裡有未 commit 的變更 → 報錯寫怎麼處理，什麼都不刪" {
  mks; cut_run; echo keep > "$WORKTREE_PATH/mine.txt"
  run dk-leader login --run; [ "$status" -eq 1 ]; [[ "$output" == *"$WORKTREE_PATH"*"未 commit"* ]] || { echo "$output"; false; }; [[ "$output" == *"worktree remove"* ]]
  [ "$(cat "$WORKTREE_PATH/mine.txt")" = keep ]; [ -f "$d/.repos" ]
}
@test "subworker fix2: worktree 不見了但分支上有 commit → 報錯，不刪分支；沒有新 commit 就重切" {
  mks; dk-leader login --run >/dev/null; rm -r "$WORKTREE_PATH"
  run dk-leader login --run; [ "$status" -eq 0 ] || { echo "$output"; false; }; [ -e "$WORKTREE_PATH/.git" ]
  git -C "$WORKTREE_PATH" commit -q --allow-empty -m work; sha=$(git -C "$PROJECT" rev-parse dk/login); rm -r "$WORKTREE_PATH"
  run dk-leader login --run; [ "$status" -eq 1 ]; [[ "$output" == *"dk/login"*"commit"* ]] || { echo "$output"; false; }
  [ "$(git -C "$PROJECT" rev-parse dk/login)" = "$sha" ]
}
@test "subworker fix2: 前一次 --run 還在跑 → 重跑報錯，不動它切到一半的 worktree" {
  mks; echo "DK_SETUP_CMD=\"touch $PROJECT/hook.on; sleep 3\"" >> "$DK_ROOT/settings.env"
  dk-leader login --run >/dev/null 2>&1 3>&- & p=$!
  i=0; while [ ! -e "$PROJECT/hook.on" ] && [ "$i" -lt 100 ]; do sleep 0.1; i=$((i + 1)); done
  run dk-leader login --run; [ "$status" -eq 1 ]; [[ "$output" == *"還在跑"* ]] || { echo "$output"; false; }
  wait "$p"; run dk-leader login --run; [ "$status" -eq 0 ]; [ -e "$WORKTREE_PATH/.git" ]
}
@test "subworker fix2: 已結案的子代理任務再跑 --run → 報錯，不重切" {
  mks; dk-leader login --run >/dev/null; dk-task-close --abandon x >/dev/null
  run dk-leader login --run; [ "$status" -eq 1 ]; [[ "$output" == *"已結案"* ]]; [ ! -e "$WORKTREE_PATH" ]
}
@test "subworker fix2: 子代理任務的 --run 帶 --kind／--model／--effort → 印一行已忽略；沒帶不印" {
  mks; run dk-leader login --run --model opus --effort high; [ "$status" -eq 0 ]
  [ "$(grep -c '已忽略' <<< "$output")" -eq 1 ]; [[ "$output" == *"--model --effort"*"用不到，已忽略"* ]]
  run dk-leader login --run; [[ "$output" != *"已忽略"* ]]
}

# --- subworker fix3：收半成品時不無聲弄丟東西 ----------------------------------------------
@test "subworker fix3: 半成品裡有被 gitignore 的檔 → 改名留著並印在哪裡、重切；再來一次也不擋" {
  echo .env > "$PROJECT/.gitignore"; git -C "$PROJECT" add .gitignore; git -C "$PROJECT" commit -q -m ignore
  mks; fixture_brief "$d"
  for i in 1 2; do
    rm -f "$PROJECT/hook.on"; cut_run; echo "secret$i" > "$WORKTREE_PATH/.env"
    run dk-leader login --run; [ "$status" -eq 0 ] || { echo "$output"; false; }
    [[ "$output" == *"$WORKTREE_PATH.kept-$i"* ]] || { echo "$output"; false; }
    [ "$(cat "$WORKTREE_PATH.kept-$i/.env")" = "secret$i" ]; [ ! -e "$WORKTREE_PATH.kept-$i/.git" ]
    [ -e "$WORKTREE_PATH/.git" ]; [ ! -e "$WORKTREE_PATH/.env" ]
    [ "$(git -C "$PROJECT" worktree list --porcelain | grep -c '^worktree ')" -eq 2 ]
    if [ "$i" = 1 ]; then sed -i 's/^DK_WORKTREE=.*/DK_WORKTREE=""/' "$d/.task.env"; git -C "$PROJECT" worktree remove "$WORKTREE_PATH"; git -C "$PROJECT" branch -q -D dk/login; rm "$d/.repos"; fi
  done
  run dk-wave-open 1; [ "$status" -eq 0 ] || { echo "$output"; false; }
}
@test "subworker fix3: 那個路徑是別的分支的 worktree → 報錯，兩個 repo 都什麼都不動" {
  no_herdr; claude_host sess-a; setup_multirepo; echo "DK_SETUP_CMD=\"touch $PROJECT/hook.on; sleep 30\"" >> "$DK_ROOT/settings.env"
  d=$(dk-task-new login x --workers subagents); dk-process "brief-review skipped: 測試"; dk-task-new login --gate1 >/dev/null
  cut_run; mine="$PROJECT/.worktrees/login/api"; git -C "$REPO_API" worktree add -q -b mine "$mine"
  run dk-leader login --run; [ "$status" -eq 1 ]; [[ "$output" == *"$mine"*"dk/login"* ]] || { echo "$output"; false; }
  [ "$(git -C "$mine" symbolic-ref HEAD)" = refs/heads/mine ]; [ -e "$PROJECT/.worktrees/login/main/.git" ]; [ -f "$d/.repos" ]
}
@test "subworker fix3: 鎖被佔時告訴人怎麼找是誰拿著" {
  mks; cut_run; exec 7>"$DK_ROOT/.sessions/$(basename "$d").run.lock"; flock -n 7
  run dk-leader login --run 7>&-; exec 7>&-
  [ "$status" -eq 1 ]; [[ "$output" == *"fuser $DK_ROOT/.sessions/$(basename "$d").run.lock"* ]] || { echo "$output"; false; }
  [ -e "$WORKTREE_PATH/.git" ]
}

# --- subworker fix4：專案路徑經過 symlink（git 的登記印的是真實路徑）---------------------------
link_cut() { # 專案改從 symlink 進去、--run 被砍；另有一個人自己的 worktree，資料夾暫時不在
  echo .env > "$PROJECT/.gitignore"; git -C "$PROJECT" add .gitignore; git -C "$PROJECT" commit -q -m ignore
  L="$BATS_TEST_TMPDIR/link"; ln -s "$PROJECT" "$L"; export DK_ROOT="$L/.dkbo"; cd "$L"
  mks; fixture_brief "$d"; cut_run; W="$L/.worktrees/login"; grep -q " $W " "$d/.repos"
  git -C "$PROJECT" worktree add -q -b other "$BATS_TEST_TMPDIR/other"; mv "$BATS_TEST_TMPDIR/other" "$BATS_TEST_TMPDIR/away"
}
link_ok() {
  run dk-leader login --run; [ "$status" -eq 0 ] || { echo "$output"; false; }
  [ -e "$W/.git" ]; [ -d "$W.kept-1" ]
  git -C "$PROJECT" worktree list --porcelain | grep -qx 'branch refs/heads/other'   # 人自己的登記還在
  run dk-wave-open 1; [ "$status" -eq 0 ] || { echo "$output"; false; }
}
@test "subworker fix4: symlink 專案、被砍、有 ignored 檔 → 重跑改名留存、重切、開得了波" {
  link_cut; echo secret > "$W/.env"; link_ok; [ "$(cat "$W.kept-1/.env")" = secret ]
}
@test "subworker fix4: symlink 專案、worktree 已不在但登記還在 → 重跑也會好" {
  link_cut; mv "$W" "$W.kept-1"; rm "$W.kept-1/.git"; link_ok
}
@test "DK_PROFILE=economy：領導也用 sonnet/medium" {
  echo 'DK_PROFILE="economy"' >> "$DK_ROOT/settings.env"; run dk-leader pay 金流; [ "$status" -eq 0 ]
  grep -q '^agent start leader-pay .*-- --model sonnet --effort medium' "$HERDR_STUB_LOG"
}
