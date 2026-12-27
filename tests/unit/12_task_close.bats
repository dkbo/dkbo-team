load ../helpers
setup() {
  setup_project; d=$(fixture_task login 使用者登入)
  git -C "$PROJECT" -c user.name=t -c user.email=t@t commit -q --allow-empty -m base
  echo hi > "$WORKTREE_PATH/f.txt"; git -C "$WORKTREE_PATH" add f.txt; git -C "$WORKTREE_PATH" -c user.name=t -c user.email=t@t commit -q -m wave1
  printf '| 2026-09-10 | 使用者登入 | task | running | — |\n' >> "$DK_ROOT/tasks/INDEX.md"
  : > "$d/.panes"
}
teardown() { teardown_project; }

@test "refuses without report or with live panes" {
  run dk-task-close; [ "$status" -eq 1 ]; [[ "$output" == *"report.md"* ]]
  echo '# r' > "$d/report.md"; echo 'x wC:p9' > "$d/.panes"
  run dk-task-close; [ "$status" -eq 1 ]; [[ "$output" == *"dk-wave-close"* ]]
}
@test "merges, removes worktree, clears binding and index" {
  echo '# r' > "$d/report.md"
  run dk-task-close; [ "$status" -eq 0 ]
  [ -f "$PROJECT/f.txt" ]; git -C "$PROJECT" log --oneline -3 | grep -q 'task login: 使用者登入'
  refute_grep -q '^worktree remove' "$HERDR_STUB_LOG"; [ ! -d "$WORKTREE_PATH" ]
  git -C "$PROJECT" worktree list --porcelain | refute_grep -qx "worktree $WORKTREE_PATH"
  grep -q '^agent rename wB:p1 --clear$' "$HERDR_STUB_LOG"
  [ ! -f "$DK_ROOT/.sessions/wB:p1" ]
  grep -Eq '\| 使用者登入 \| task \| done \| merged [0-9a-f]{7} \|' "$DK_ROOT/tasks/INDEX.md"
  grep -q 'task-close merged' "$d/process.md"
}
@test "conflict aborts with exit 3 and keeps binding" {
  echo '# r' > "$d/report.md"; echo other > "$PROJECT/f.txt"
  git -C "$PROJECT" add f.txt; git -C "$PROJECT" -c user.name=t -c user.email=t@t commit -q -m clash
  run dk-task-close; [ "$status" -eq 3 ]
  # parallel AC3：主分支有動就先接主分支，衝突在接入那一步就被抓到（記 main-sync conflict）
  [ -f "$DK_ROOT/.sessions/wB:p1" ]; grep -q 'main-sync conflict: f.txt' "$d/process.md"
  git -C "$PROJECT" diff --quiet   # merge aborted cleanly
}
@test "abandon writes report, deletes branch, marks index" {
  run dk-task-close --abandon "需求改了"; [ "$status" -eq 0 ]
  grep -q '需求改了' "$d/report.md"; grep -q 'abandoned' "$d/report.md"
  [ ! -d "$WORKTREE_PATH" ]
  refute git -C "$PROJECT" rev-parse --verify -q dk/login
  grep -q '| abandoned | 需求改了 |' "$DK_ROOT/tasks/INDEX.md"
}
@test "in-tree task (no worktree) closes without merge" {
  echo '# r' > "$d/report.md"
  sed -i "s|^DK_WORKTREE=.*|DK_WORKTREE=\"$PROJECT\"|; s|^DK_WORKSPACE=.*|DK_WORKSPACE=\"\"|" "$d/.task.env"
  run dk-task-close; [ "$status" -eq 0 ]; [[ "$output" == closed* ]]
  refute_grep -q '^worktree remove' "$HERDR_STUB_LOG"
  grep -q '^agent rename wB:p1 --clear$' "$HERDR_STUB_LOG"
  [ ! -f "$DK_ROOT/.sessions/wB:p1" ]
  grep -Eq '\| 使用者登入 \| task \| done \| in-tree [0-9a-f]{7} \|' "$DK_ROOT/tasks/INDEX.md"
  grep -q 'task-close in-tree' "$d/process.md"
  git -C "$PROJECT" rev-parse --verify -q dk/login   # branch untouched
}
@test "task-close closes overflow tabs listed in DK_TABS" {
  echo '# r' > "$d/report.md"; sed -i 's/^DK_TABS=.*/DK_TABS="2=wB:t2 3=wB:t3"/' "$d/.task.env"
  run dk-task-close; [ "$status" -eq 0 ]; grep -q '^tab close wB:t2$' "$HERDR_STUB_LOG"; grep -q '^tab close wB:t3$' "$HERDR_STUB_LOG"
}
@test "legacy task (no DK_BASE) falls back to herdr worktree remove with a warning" {
  echo '# r' > "$d/report.md"; sed -i '/^DK_BASE=/d; s/^DK_WORKSPACE=.*/DK_WORKSPACE="wC"/' "$d/.task.env"
  run dk-task-close; [ "$status" -eq 0 ]; [[ "$output" == *"legacy"* ]]; grep -q '^worktree remove --workspace wC --force$' "$HERDR_STUB_LOG"
}
@test "task-close deletes the merged task branch" {
  echo '# r' > "$d/report.md"
  run dk-task-close; [ "$status" -eq 0 ]
  refute git -C "$PROJECT" rev-parse --verify -q dk/login
}
@test "task-close refuses when the worktree has uncommitted changes" {
  echo '# r' > "$d/report.md"; echo dirty > "$WORKTREE_PATH/g.txt"
  run dk-task-close; [ "$status" -eq 1 ]; [[ "$output" == *"uncommitted"* ]]
  [ -d "$WORKTREE_PATH" ]; [ -f "$WORKTREE_PATH/g.txt" ]   # nothing discarded
  git -C "$PROJECT" rev-parse --verify -q dk/login; [ -f "$DK_ROOT/.sessions/wB:p1" ]
  git -C "$PROJECT" log --oneline -1 | refute_grep -q 'task login'
}

@test "task-close commits the task's memory in the main tree" {
  # e2e 實測：結案後整個 .dkbo/tasks/<t>/ 仍是 untracked，README 與 decisions.md 都聲稱
  # 記憶「進 git」但沒有任何一步做（RESULTS-2026-09-11 ⑨）
  : > "$d/report.md"
  run dk-task-close; [ "$status" -eq 0 ]
  t="$DK_ROOT/tasks/$(date +%F)-login"
  [ -z "$(git -C "$PROJECT" status --porcelain -- "$t" "$DK_ROOT/tasks/INDEX.md")" ]   # 任務目錄與 INDEX 都已進 git
  git -C "$PROJECT" log -1 --name-only --format=%s | grep -q "memory"
  git -C "$PROJECT" ls-files --error-unmatch "$DK_ROOT/tasks/$(date +%F)-login/brief.md" >/dev/null
  git -C "$PROJECT" ls-files --error-unmatch "$DK_ROOT/tasks/INDEX.md" >/dev/null
}
@test "task-close leaves unrelated working-tree changes alone" {
  : > "$d/report.md"; echo dirty > "$PROJECT/unrelated.txt"
  run dk-task-close; [ "$status" -eq 0 ]
  [ -n "$(git -C "$PROJECT" status --porcelain -- unrelated.txt)" ]
}
@test "有 minor 但 report 沒提到只警告，不擋結案" {
  echo "2026-09-19T10:00 minor 1: 命名不一致" >> "$d/process.md"
  printf '# x 結案\n## 完成\n做完了\n' > "$d/report.md"
  run dk-task-close; [ "$status" -eq 0 ]; [[ "$output" == *"minor"* ]]
}
@test "report.md 只留著範本的指引行不算提到 minor，警告不會被消掉" {
  # Minor 3：templates/report.md 的「未完成 / 遺留」段本身就有一行括號開頭的指引，
  # 那行含 Minor 三個字，會讓 grep -qi minor 永遠命中、警告永遠沉默。
  echo "2026-09-19T10:00 minor 1: 命名不一致" >> "$d/process.md"
  printf '# x 結案\n## 未完成 / 遺留\n（未經審查的波；整枝評議 triage 後決定不修的 Minor，一條一行）\n' > "$d/report.md"
  run dk-task-close; [ "$status" -eq 0 ]; [[ "$output" == *"minor"* ]]
}
@test "AC9: 結案把 dk-timeline 的時間表填進 report.md 的 ## 時間 段" {
  cat > "$d/process.md" <<'P'
2026-09-19T20:39 task-new login
2026-09-19T20:45 gate1 approved
2026-09-19T20:45 wave-open 1 base abc1234 members backend
2026-09-19T21:04 dev-done wave 1 (1: backend)
2026-09-19T21:04 review 1 spawned login-reviewer-a(claude)
2026-09-19T21:11 review 1 verdict a: ok
2026-09-19T21:12 wave-close 1 tests ok (x) 2 agents closed
P
  printf '# r 結案\n## 完成\nx\n## 時間\n（由 dk-task-close 填）\n' > "$d/report.md"
  run dk-task-close; [ "$status" -eq 0 ]
  grep -qx '| 計畫 | 2026-09-19T20:39 | 2026-09-19T20:45 | 6m | — | — |' "$d/report.md"
  grep -qx '| 波 1 | 2026-09-19T20:45 | 2026-09-19T21:12 | 27m | 19m | 7m |' "$d/report.md"
  grep -q '^| 任務 | 2026-09-19T20:39 | ' "$d/report.md"   # 結束欄是這次 task-close 的當下
  refute_grep -F '由 dk-task-close 填' "$d/report.md"      # 範本的指引行被實際內容取代
  grep -qx '## 完成' "$d/report.md"                         # 其他段落不動
  # 0.10.0：任務記憶在合併之前先 commit 一次（AC13），所以 report.md 落在那一筆裡而不是
  # HEAD（HEAD 是合併後撿 INDEX 與 process 尾巴的第二筆）。錨點跟著換，強度不變。
  m=$(git -C "$PROJECT" log --format='%H %s' | grep 'dkbo memory: task login' | tail -1 | cut -d' ' -f1)
  git -C "$PROJECT" show --stat "$m" | grep -q report.md    # 填完才 commit 任務記憶
}
@test "時間表：dk-timeline 成功時的 stderr 不進 report.md，照樣看得到" {
  printf '%s\n' '#!/usr/bin/env bash' 'echo "警告-STDERR" >&2' 'echo "| 任務 | stdout-only |"' > "$DK_ROOT/bin/dk-timeline"
  printf '# r 結案\n## 完成\nx\n## 時間\n（由 dk-task-close 填）\n' > "$d/report.md"
  run dk-task-close; [ "$status" -eq 0 ]; [[ "$output" == *"警告-STDERR"* ]]
  grep -qxF '| 任務 | stdout-only |' "$d/report.md"; refute_grep -F '警告-STDERR' "$d/report.md"
}
@test "時間表：dk-timeline 失敗時印含原因的警告，「## 時間」那段不動、照常結案" {
  printf '%s\n' '#!/usr/bin/env bash' 'echo "| 半張表 |"' 'echo "壞掉的原因" >&2' 'exit 1' > "$DK_ROOT/bin/dk-timeline"
  printf '# r 結案\n## 完成\nx\n## 時間\n（由 dk-task-close 填）\n' > "$d/report.md"
  run dk-task-close; [ "$status" -eq 0 ]; [[ "$output" == *"「## 時間」沒填"*"壞掉的原因"* ]]
  grep -qxF '（由 dk-task-close 填）' "$d/report.md"; refute_grep -F -e '半張表' -e '壞掉的原因' "$d/report.md"
}
# 每個裝得到的 awk 各跑一次：original-awk（macOS 那支）的 -v 不收多行值
timeline_with_awk() { # 名稱 指令…
  local name="$1"; shift
  command -v "$1" >/dev/null 2>&1 || skip "這台沒裝 $name"
  mkdir -p "$BATS_TEST_TMPDIR/awk"
  printf '#!/bin/sh\nexec %s "$@"\n' "$(command -v "$1")${2:+ $2}" > "$BATS_TEST_TMPDIR/awk/awk"; chmod +x "$BATS_TEST_TMPDIR/awk/awk"
  printf '%s\n' '#!/usr/bin/env bash' "printf '%s\\n' '任務 x' '| a\\nb | c&d |' '| 第三行 |'" > "$DK_ROOT/bin/dk-timeline"
  printf '# r 結案\n結果：等人   分支：dk/login\n## 完成\nx\n## 時間\n（由 dk-task-close 填）\n## 遺留\ny\n' > "$d/report.md"
  PATH="$BATS_TEST_TMPDIR/awk:$PATH" run dk-task-close
  [ "$status" -eq 0 ] || { echo "$output"; false; }
  diff <(sed -n '/^## 完成$/,$p' "$d/report.md") <(printf '%s\n' '## 完成' x '## 時間' '任務 x' '| a\nb | c&d |' '| 第三行 |' '## 遺留' y)
  grep -qE '^結果：merged [0-9a-f]{7}   分支：dk/login$' "$d/report.md"
  grep -qE '^摘要：merged ' "$d/report.md"
}
@test "時間表多行：gawk" { timeline_with_awk gawk gawk; }
@test "時間表多行：mawk" { timeline_with_awk mawk mawk; }
@test "時間表多行：original-awk" { timeline_with_awk original-awk original-awk; }
@test "時間表多行：busybox awk" { timeline_with_awk busybox busybox awk; }
@test "AC9: --abandon 不附時間表" {
  echo '2026-09-19T20:39 task-new login' > "$d/process.md"
  run dk-task-close --abandon "需求改了"; [ "$status" -eq 0 ]
  refute_grep -F '| 階段 |' "$d/report.md"
}
@test "AC9: 範本有 ## 時間 段且註明由 dk-task-close 填" {
  grep -qx '## 時間' "$REPO_ROOT/.dkbo/templates/report.md"
  grep -q 'dk-task-close' "$REPO_ROOT/.dkbo/templates/report.md"
}

# --- 0.10.0：記憶先 commit、兩階段合併、exit 3/4/5、不關 workspace（AC13 AC14）------

# setup() 已經用單 repo 建過一次任務（worktree 在 .worktrees/login），多 repo 的佈局是
# .worktrees/login/<名>，兩者在同一個路徑上打架 —— 先把單 repo 那份收掉再重建。
remk_multirepo() {
  git -C "$PROJECT" worktree remove --force "$WORKTREE_PATH" >/dev/null 2>&1 || true
  git -C "$PROJECT" branch -D dk/login >/dev/null 2>&1 || true
  rm -rf "$DK_ROOT/tasks/$(date +%F)-login"
  setup_multirepo
  d=$(fixture_task login 使用者登入)
  : > "$d/.panes"
}
# 三個 repo 的分支上各改一次 f.txt（內容＝repo 名），讓每個 repo 都真的有東西要合。
seed_branch_commits() {
  local n wt
  for n in main api shared; do
    wt="$PROJECT/.worktrees/login/$n"
    echo "${1:-$n}" > "$wt/f.txt"; git -C "$wt" add f.txt
    git -C "$wt" -c user.name=t -c user.email=t@t commit -q -m wave1
  done
}

@test "AC13: 任務記憶在合併之前就先 commit 一次" {
  # BACKLOG 2026-09-19「暫存中的改名擋住 merge」：任務目錄還在未追蹤狀態時 merge 會被擋。
  echo '# r' > "$d/report.md"
  run dk-task-close; [ "$status" -eq 0 ]
  m=$(git -C "$PROJECT" log --format='%H %s' | grep 'dkbo memory: task login' | tail -1 | cut -d' ' -f1)
  mg=$(git -C "$PROJECT" log --format='%H %s' | grep -m1 'task login: 使用者登入' | cut -d' ' -f1)
  [ -n "$m" ]; [ -n "$mg" ]
  git -C "$PROJECT" merge-base --is-ancestor "$m" "$mg"   # 記憶那一筆在合併那一筆之前
  git -C "$PROJECT" show --stat "$m" | grep -q report.md
}

@test "AC14: 結案不呼叫 herdr tab close 也不呼叫 workspace close，最後一行叫人自己關任務 tab" {
  echo '# r' > "$d/report.md"; echo 'DK_TASK_TAB="wB:t9"' >> "$d/.task.env"
  run dk-task-close; [ "$status" -eq 0 ]
  refute_grep '^workspace close' "$HERDR_STUB_LOG"
  refute_grep '^tab close wB:t9$' "$HERDR_STUB_LOG"
  [[ "${lines[$((${#lines[@]}-1))]}" == *"herdr tab close wB:t9"* ]]
}

@test "AC14 反面：DK_TASK_TAB 是空的（計畫階段就放棄）時不印收尾提示" {
  echo '# r' > "$d/report.md"
  run dk-task-close; [ "$status" -eq 0 ]
  refute_grep 'herdr tab close' <(printf '%s\n' "$output")
}

@test "AC13: 主樹有會被覆蓋的本地變更 → exit 5，一個 repo 都沒合" {
  echo '# r' > "$d/report.md"
  echo local > "$PROJECT/f.txt"     # 分支上也有 f.txt，合併會覆蓋它
  run dk-task-close; [ "$status" -eq 5 ]
  [[ "$output" == *"本地變更"* ]]
  refute_grep 'task-close merged' "$d/process.md"
  [ -f "$DK_ROOT/.sessions/wB:p1" ]; [ -d "$WORKTREE_PATH" ]
  [ "$(cat "$PROJECT/f.txt")" = local ]
}

@test "AC13: 多 repo 任一個衝突 → exit 3、列出全部衝突 repo、誰都不合" {
  remk_multirepo
  echo '# r' > "$d/report.md"
  # 三個 repo 都在分支上改了 f.txt；api 與 shared 的主樹也各自改了同一個檔 → 衝突
  seed_branch_commits branch
  for r in "$REPO_API" "$REPO_SHARED"; do
    echo trunk > "$r/f.txt"; git -C "$r" add f.txt
    git -C "$r" -c user.name=t -c user.email=t@t commit -q -m clash
  done
  run dk-task-close; [ "$status" -eq 3 ]
  [[ "$output" == *"api"* ]]; [[ "$output" == *"shared"* ]]
  grep -q 'merge-conflict' "$d/process.md"
  [ ! -e "$PROJECT/f.txt" ]                          # 主 repo 也沒被合進去
  git -C "$PROJECT" diff --quiet                     # 預檢的 merge 都 abort 乾淨了
  git -C "$REPO_API" diff --quiet
  [ -d "$PROJECT/.worktrees/login/api" ]             # worktree 與分支一律保留
}

@test "AC13: 真合併中途失敗 → exit 4，印 merged／failed／not attempted" {
  remk_multirepo
  echo '# r' > "$d/report.md"
  seed_branch_commits branch
  # 預檢用 --no-commit，不跑 commit-msg 鉤子；真合併要建 commit 才跑。這是「預檢過、
  # 真合併炸」唯一能在測試裡穩定造出來的縫。
  printf '#!/bin/sh\nexit 1\n' > "$REPO_API/.git/hooks/commit-msg"
  chmod +x "$REPO_API/.git/hooks/commit-msg"
  run dk-task-close; [ "$status" -eq 4 ]
  [[ "$output" == *"merged"* ]]; [[ "$output" == *"main"* ]]
  [[ "$output" == *"failed"* ]]; [[ "$output" == *"api"* ]]
  [[ "$output" == *"not attempted"* ]]; [[ "$output" == *"shared"* ]]
  [ -d "$PROJECT/.worktrees/login/shared" ]          # worktree 與分支一律不刪
  git -C "$REPO_SHARED" rev-parse --verify -q dk/login
  [ -f "$DK_ROOT/.sessions/wB:p1" ]
}

@test "AC13: 多 repo 全過 → 逐 repo 合併、逐 repo 刪 worktree 與分支" {
  remk_multirepo
  echo '# r' > "$d/report.md"
  seed_branch_commits
  run dk-task-close; [ "$status" -eq 0 ]
  [ "$(cat "$PROJECT/f.txt")" = main ]
  [ "$(cat "$REPO_API/f.txt")" = api ]
  [ "$(cat "$REPO_SHARED/f.txt")" = shared ]
  for n in main api shared; do [ ! -d "$PROJECT/.worktrees/login/$n" ]; done
  refute_grep -qx 'dk/login' <(git -C "$REPO_API" branch --format='%(refname:short)')
  refute_grep -qx 'dk/login' <(git -C "$REPO_SHARED" branch --format='%(refname:short)')
  refute_grep '^workspace close' "$HERDR_STUB_LOG"
}

@test "AC13: 某個 repo 的 worktree 髒了就擋下，訊息帶 repo 前綴" {
  remk_multirepo
  echo '# r' > "$d/report.md"
  echo dirty > "$PROJECT/.worktrees/login/shared/g.txt"
  run dk-task-close; [ "$status" -eq 1 ]
  [[ "$output" == *"uncommitted"* ]]; [[ "$output" == *"shared:"* ]]
  [ -f "$DK_ROOT/.sessions/wB:p1" ]
}

@test "AC2/AC13: 計畫階段（沒有 .repos）--abandon 也收得乾淨" {
  rm -f "$d/.repos"
  sed -i 's#^DK_WORKTREE=.*#DK_WORKTREE=""#; s#^DK_BASE=.*#DK_BASE=""#' "$d/.task.env"
  run dk-task-close --abandon "計畫完不做了"; [ "$status" -eq 0 ]
  grep -q '計畫完不做了' "$d/report.md"
  grep -q '| abandoned | 計畫完不做了 |' "$DK_ROOT/tasks/INDEX.md"
  [ ! -f "$DK_ROOT/.sessions/wB:p1" ]
  grep -q '^agent rename wB:p1 --clear$' "$HERDR_STUB_LOG"
  [ -z "$(git -C "$PROJECT" status --porcelain -- "$d")" ]   # 記憶進了 git
}

@test "AC13: --abandon 逐 repo 刪 worktree 與分支" {
  remk_multirepo
  run dk-task-close --abandon "需求改了"; [ "$status" -eq 0 ]
  for n in main api shared; do [ ! -d "$PROJECT/.worktrees/login/$n" ]; done
  refute_grep -qx 'dk/login' <(git -C "$REPO_API" branch --format='%(refname:short)')
  refute_grep -qx 'dk/login' <(git -C "$REPO_SHARED" branch --format='%(refname:short)')
}

@test "AC11: merged 之後時間表是最終值（不帶進行中），結果：行的值改成 merged <sha>" {
  cat > "$d/process.md" <<'P'
2026-09-19T20:39 task-new login
2026-09-19T20:45 gate1 approved
2026-09-19T20:45 wave-open 1 base abc1234 members backend
2026-09-19T21:04 dev-done wave 1 (1: backend)
2026-09-19T21:04 review 1 spawned login-reviewer-a(claude)
2026-09-19T21:11 review 1 verdict a: ok
2026-09-19T21:12 wave-close 1 tests ok (x) 2 agents closed
P
  printf '# r 結案\n結果：merged   分支：dk/login   波數：1\n## 完成\nx\n' > "$d/report.md"
  run dk-task-close; [ "$status" -eq 0 ]
  refute_grep '（進行中）' "$d/report.md"
  grep -qE '^結果：merged [0-9a-f]{7}   分支：dk/login   波數：1$' "$d/report.md"
  # 是合併之後那一次 commit（撿走這一行改寫）而不是合併之前那一次
  m=$(git -C "$PROJECT" log --format='%H %s' | grep 'dkbo memory: task login' | head -1 | cut -d' ' -f1)
  git -C "$PROJECT" show "$m" | grep -qE '^\+結果：merged [0-9a-f]{7}'
}
@test "AC11: in-tree 結案也改寫結果：行" {
  sed -i "s|^DK_WORKTREE=.*|DK_WORKTREE=\"$PROJECT\"|; s|^DK_WORKSPACE=.*|DK_WORKSPACE=\"\"|" "$d/.task.env"
  printf '# r 結案\n結果：in-tree   分支：dk/login   波數：1\n' > "$d/report.md"
  run dk-task-close; [ "$status" -eq 0 ]
  grep -qE '^結果：in-tree [0-9a-f]{7}   分支：dk/login   波數：1$' "$d/report.md"
}
@test "AC11: 沒有「結果：」開頭的行就不動，也不報錯" {
  printf '# r 結案\n## 完成\nx\n' > "$d/report.md"
  run dk-task-close; [ "$status" -eq 0 ]
  refute_grep '^結果：' "$d/report.md"
}
@test "AC11: 只換值那一段，其他欄位（分支、波數）原樣保留、不受三個空白位置影響" {
  printf '# r 結案\n結果：merged 舊sha   分支：dk/login   波數：3\n' > "$d/report.md"
  run dk-task-close; [ "$status" -eq 0 ]
  grep -qE '^結果：merged [0-9a-f]{7}   分支：dk/login   波數：3$' "$d/report.md"
}

@test "AC13 反面: 沒有 .repos 又不是 --abandon → exit 1，不去合一個不存在的分支" {
  rm -f "$d/.repos"
  sed -i 's#^DK_WORKTREE=.*#DK_WORKTREE=""#; s#^DK_BASE=.*#DK_BASE=""#' "$d/.task.env"
  echo '# r' > "$d/report.md"
  run dk-task-close; [ "$status" -eq 1 ]
  [[ "$output" == *"尚未實體化"* ]]; [[ "$output" == *"--abandon"* ]]
  [ -f "$DK_ROOT/.sessions/wB:p1" ]
  refute_grep 'task-close' "$d/process.md"
}

# --- autofinish：dk-task-close --auto（AC3–AC6）---------------------------------------
# 夾具是「乾乾淨淨跑完」的單波任務：審查複看後全 ok、整枝評議被單波取代、測試一次就綠、
# 最後一條 commit 行就是任務分支的 HEAD（⑩）。各條退回測試只弄壞一件事。
auto_fixture() { # [DK_FINISH 值（預設 merge）]
  local sha; sha=$(git -C "$PROJECT" rev-parse --short=7 dk/login)
  printf 'DK_FINISH="%s"\n' "${1-merge}" >> "$d/.task.env"
  cat > "$d/process.md" <<P
2026-09-19T10:00 task-new login
2026-09-19T10:01 gate1 approved
2026-09-19T10:02 wave-open 1 base abc1234 members backend
2026-09-19T10:20 review 1 verdict a: important 3
2026-09-19T10:30 review 1 verdict a: ok（複看 Important 0）
2026-09-19T10:31 wave-close 1 tests ok (x) 1 agents closed
2026-09-19T10:31 commit $sha wave 1
2026-09-19T10:32 review task skipped: 單波，波 1 審查即整枝評議
P
  printf '# r 結案\n結果：merged   分支：dk/login   波數：1\n摘要：（由 dk-task-close 填入，不要手填）\n## 完成\nx\n## 未完成 / 遺留\n' > "$d/report.md"
}
# 把夾具改成兩波：第二波的 commit 行才對到 HEAD，第一波給一個假 sha。
auto_two_waves() { # TASK_REVIEW_LINE
  local sha; sha=$(git -C "$PROJECT" rev-parse --short=7 dk/login)
  cat > "$d/process.md" <<P
2026-09-19T10:00 task-new login
2026-09-19T10:01 gate1 approved
2026-09-19T10:02 wave-open 1 base abc1234 members backend
2026-09-19T10:20 review 1 verdict a: ok
2026-09-19T10:31 wave-close 1 tests ok (x) 1 agents closed
2026-09-19T10:31 commit 1234abc wave 1
2026-09-19T10:40 wave-open 2 base 1234abc members backend
2026-09-19T10:50 review 2 verdict a: ok / b: ok
2026-09-19T10:51 wave-close 2 tests ok (x) 1 agents closed
2026-09-19T10:51 commit $sha wave 2
2026-09-19T11:00 $1
P
}
auto_merged() {
  [ "$status" -eq 0 ]; [[ "$output" == *"merged "* ]]
  git -C "$PROJECT" log --oneline -3 | grep -q 'task login: 使用者登入'
  refute_grep -q 'auto-declined' "$d/process.md"
  grep -q '^notification show dkbo: 使用者登入 已自動合併 [0-9a-f]\{7\}' "$HERDR_STUB_LOG"
}
auto_declined() { # REASON —— 什麼都沒合、worktree 與分支都在、四個地方都寫了原因
  [ "$status" -eq 6 ]
  [[ "$output" == *"auto-declined: "*"$1"* ]]
  grep -q "^[^ ]* auto-declined: .*$1" "$d/process.md"
  sed -n 2p "$d/report.md" | grep -q "^⚠ 未自動合併：.*$1"
  [ -d "$WORKTREE_PATH" ]; git -C "$PROJECT" rev-parse --verify -q dk/login >/dev/null
  git -C "$PROJECT" log --oneline | refute_grep -q 'task login: 使用者登入'
  [ -f "$DK_ROOT/.sessions/wB:p1" ]
  grep -q "^notification show dkbo: 使用者登入 等你拍板 --body .*$1" "$HERDR_STUB_LOG"
  refute_grep -q 'task-close merged' "$d/process.md"
}

@test "autofinish 合併: 單波（複看後 ok、整枝評議被單波取代）" {
  auto_fixture
  run dk-task-close --auto; auto_merged
}
@test "autofinish 合併: 兩波、整枝評議一次全 ok" {
  auto_fixture; auto_two_waves 'review task verdict a: ok — 無 Important'
  run dk-task-close --auto; auto_merged
}
@test "autofinish 合併: 整枝評議被修復波取代" {
  auto_fixture; auto_two_waves 'review task skipped: 修復波 3 的 L 檔審查即第 2 輪整枝評議'
  run dk-task-close --auto; auto_merged
}
@test "autofinish 合併: 自主裁定不擋合併（5 條 ruling: [自主]）" {
  auto_fixture
  for i in 1 2 3 4 5; do echo "2026-09-19T10:4$i ruling: [自主] 第 $i 條" >> "$d/process.md"; done
  run dk-task-close --auto; auto_merged
}
@test "autofinish 合併: ruling 自由文字提到 review-drift 與 tests failed 不算（行首錨定）" {
  auto_fixture
  echo '2026-09-19T10:45 ruling: [自主] 沒有 review-drift 1: x，也沒有 wave-close 1 tests failed' >> "$d/process.md"
  echo '2026-09-19T10:46 更正: review-drift 2: 是誤記' >> "$d/process.md"
  run dk-task-close --auto; auto_merged
}

@test "autofinish 退回①: DK_FINISH 是空值或 wait" {
  auto_fixture ""
  run dk-task-close --auto; auto_declined '結案方式是等人'
  sed -i 's/^DK_FINISH=.*/DK_FINISH="wait"/' "$d/.task.env"
  run dk-task-close --auto; auto_declined '結案方式是等人'
  [ "$(grep -c '^⚠ 未自動合併：' "$d/report.md")" -eq 1 ]   # 已有就取代，不重複插入
}
@test "autofinish 退回②: in-tree 任務" {
  auto_fixture
  sed -i "s|^DK_WORKTREE=.*|DK_WORKTREE=\"$PROJECT\"|" "$d/.task.env"
  run dk-task-close --auto; [ "$status" -eq 6 ]; [[ "$output" == *"auto-declined: in-tree 任務不支援自動合併"* ]]
  refute_grep -q 'task-close in-tree' "$d/process.md"
  sed -n 2p "$d/report.md" | grep -q '^⚠ 未自動合併：in-tree 任務不支援自動合併'
}
@test "autofinish ②: 多 repo 任務不再因為多 repo 退回，其餘條件照判（wsrepo AC2 改寫）" {
  remk_multirepo; seed_branch_commits
  auto_fixture ""
  run dk-task-close --auto; [ "$status" -eq 6 ]
  [[ "$output" != *"多 repo 任務暫不支援自動合併"* ]]
  [[ "$output" == *"結案方式是等人"* ]]; [[ "$output" == *"shared: 沒有測試"* ]]
  [[ "$output" == *"api: 最後一次結波之後還有 commit"* ]]   # 夾具只有主 repo 的結波行
  [ ! -e "$PROJECT/f.txt" ]; [ ! -e "$REPO_API/f.txt" ]
}
@test "autofinish 退回③: 沒有 verdict" {
  auto_fixture; sed -i '/review 1 verdict/d' "$d/process.md"
  run dk-task-close --auto; auto_declined '波 1 的審查不是全 ok'
}
@test "autofinish 退回③: 最後一條 verdict 是 important 2" {
  auto_fixture; echo '2026-09-19T10:40 review 1 verdict a: important 2' >> "$d/process.md"
  run dk-task-close --auto; auto_declined '波 1 的審查不是全 ok'
}
@test "autofinish 退回③: 有一位 reviewer skipped" {
  auto_fixture; echo '2026-09-19T10:40 review 1 verdict a: ok / b: skipped (逾時)' >> "$d/process.md"
  run dk-task-close --auto; auto_declined '波 1 的審查不是全 ok'
}
@test "autofinish 退回③: 純文件波被 skipped 跳過" {
  auto_fixture; auto_two_waves 'review task verdict a: ok'
  sed -i 's/review 2 verdict a: ok \/ b: ok/review 2 skipped: 純文件/' "$d/process.md"
  run dk-task-close --auto; auto_declined '波 2 的審查不是全 ok'
  [[ "$output" != *"波 1 的審查"* ]]
}
@test "autofinish 退回④: 沒有任何 task 行" {
  auto_fixture; sed -i '/review task/d' "$d/process.md"
  run dk-task-close --auto; auto_declined '沒有通過的整枝評議'
}
@test "autofinish 退回④: skipped 理由不是單波或修復波" {
  auto_fixture; echo '2026-09-19T10:40 review task skipped: all kinds down' >> "$d/process.md"
  run dk-task-close --auto; auto_declined '沒有通過的整枝評議'
}
@test "autofinish 退回④: task verdict 全 skipped" {
  auto_fixture; echo '2026-09-19T10:40 review task(L) verdict a: skipped (逾時) / b: skipped (額度)' >> "$d/process.md"
  run dk-task-close --auto; auto_declined '沒有通過的整枝評議'
}
@test "autofinish 退回④: 只有 ruling 自由文字提到 review task verdict" {
  auto_fixture; sed -i '/review task/d' "$d/process.md"
  echo '2026-09-19T10:40 ruling: [自主] review task verdict a: ok 之後再補' >> "$d/process.md"
  run dk-task-close --auto; auto_declined '沒有通過的整枝評議'
}
@test "autofinish 退回④: 兩個波號配單波開頭的 skipped" {
  auto_fixture; auto_two_waves 'review task skipped: 單波，波 1 審查即整枝評議'
  run dk-task-close --auto; auto_declined '沒有通過的整枝評議'
}
@test "autofinish 退回⑤: 有 review-drift 行，之後複看 ok 也一樣" {
  auto_fixture
  echo '2026-09-19T10:35 review-drift 1: f.txt' >> "$d/process.md"
  echo '2026-09-19T10:36 review 1 verdict a: ok（複看）' >> "$d/process.md"
  run dk-task-close --auto; auto_declined '波 1 審查後有改動'
}
@test "autofinish 退回⑥: tests failed 之後又 tests ok（紅過就退回）" {
  auto_fixture; sed -i 's/^\(.*\) wave-close 1 tests ok/\1 wave-close 1 tests failed (x)\n\1 wave-close 1 tests ok/' "$d/process.md"
  grep -q 'wave-close 1 tests failed' "$d/process.md"
  run dk-task-close --auto; auto_declined '波 1 測試紅過或沒有測試'
}
@test "autofinish 退回⑥: tests skipped (no DK_TEST_CMD)" {
  auto_fixture; sed -i 's/wave-close 1 tests ok (x)/wave-close 1 tests skipped (no DK_TEST_CMD)/' "$d/process.md"
  run dk-task-close --auto; auto_declined '波 1 測試紅過或沒有測試'
}
@test "autofinish 退回⑥: 有 wave-open 2 卻沒有 wave-close 2 tests" {
  auto_fixture; auto_two_waves 'review task verdict a: ok'
  sed -i '/wave-close 2 tests/d' "$d/process.md"
  run dk-task-close --auto; auto_declined '波 2 測試紅過或沒有測試'
}
@test "autofinish 退回⑦: AC 行有【未達成】標記；只寫未達成三個字的不退回" {
  auto_fixture
  printf '\n## 驗收標準\n- [ ] AC1 登入頁說明未達成時的提示\n- [x] AC2 記住我 【未達成】\n## 檔案所有權\n' >> "$d/brief.md"
  run dk-task-close --auto; auto_declined '有驗收項未達成'
}
@test "autofinish 合併⑦反面: AC 文字有未達成三個字但沒有標記" {
  auto_fixture
  printf '\n## 驗收標準\n- [ ] AC1 登入頁說明未達成時的提示\n' >> "$d/brief.md"
  run dk-task-close --auto; auto_merged
}
@test "autofinish ⑧: 主分支在開工後有新 commit → 接主分支、測試綠、自動合併（parallel AC4 改期望值）" {
  auto_fixture; echo 'DK_TEST_CMD="true"' >> "$DK_ROOT/settings.env"
  echo x > "$PROJECT/other.txt"; git -C "$PROJECT" add other.txt; git -C "$PROJECT" -c user.name=t -c user.email=t@t commit -q -m other
  run dk-task-close --auto; auto_merged
  grep -qE '^[^ ]+ main-sync tests ok \(true\)$' "$d/process.md"
  [ -f "$PROJECT/other.txt" ]; [ -f "$PROJECT/f.txt" ]
}
@test "autofinish 退回⑧: legacy 任務（沒有 DK_BASE）原因文字照舊" {
  auto_fixture; sed -i '/^DK_BASE=/d' "$d/.task.env"
  run dk-task-close --auto; auto_declined '主分支在開工後有新 commit，合併結果沒被測過'
}
@test "autofinish 合併⑧反面: 主分支只動了 .dkbo/tasks/" {
  auto_fixture
  mkdir -p "$DK_ROOT/tasks/x"; echo x > "$DK_ROOT/tasks/x/n.md"
  git -C "$PROJECT" add "$DK_ROOT/tasks/x/n.md"; git -C "$PROJECT" -c user.name=t -c user.email=t@t commit -q -m chore
  run dk-task-close --auto; auto_merged
}
@test "autofinish 退回⑩: 最後一次結波之後 worktree 又多一個 commit" {
  auto_fixture
  echo more > "$WORKTREE_PATH/g.txt"; git -C "$WORKTREE_PATH" add g.txt; git -C "$WORKTREE_PATH" -c user.name=t -c user.email=t@t commit -q -m hand
  run dk-task-close --auto; auto_declined '最後一次結波之後還有 commit，沒審過也沒測過'
}
@test "autofinish 退回⑨: 合併衝突回 6 不回 3，照舊記 merge-conflict" {
  # parallel AC4：非 legacy 任務的主分支衝突改在接主分支那一步抓到（見 queue AC4）；
  # 預檢衝突（⑨）只剩不接主分支的 legacy 任務會走到，用它守住這條路徑。
  auto_fixture; sed -i '/^DK_BASE=/d' "$d/.task.env"
  echo other > "$PROJECT/f.txt"; git -C "$PROJECT" add f.txt; git -C "$PROJECT" -c user.name=t -c user.email=t@t commit -q -m clash
  run dk-task-close --auto; auto_declined '合併有衝突'
  grep -q '^[^ ]* merge-conflict dk/login repos: main' "$d/process.md"
  git -C "$PROJECT" diff --quiet
}
@test "autofinish: 主樹有會被覆蓋的本地變更 → exit 5，優先於所有退回原因、不寫 report" {
  auto_fixture ""
  echo local > "$PROJECT/f.txt"
  run dk-task-close --auto; [ "$status" -eq 5 ]
  refute_grep -q '⚠ 未自動合併' "$d/report.md"
  refute_grep -q 'auto-declined' "$d/process.md"
}
@test "autofinish 退回: 三條同時不成立時三條都列出、以；分隔" {
  auto_fixture wait
  sed -i '/review 1 verdict/d; /review task/d' "$d/process.md"
  run dk-task-close --auto; [ "$status" -eq 6 ]
  grep -q '^[^ ]* auto-declined: 結案方式是等人；波 1 的審查不是全 ok；沒有通過的整枝評議$' "$d/process.md"
  sed -n 2p "$d/report.md" | grep -qx '⚠ 未自動合併：結案方式是等人；波 1 的審查不是全 ok；沒有通過的整枝評議'
}
@test "autofinish: 退回後不帶 --auto 重跑照常合併，⚠ 行消失" {
  auto_fixture wait
  run dk-task-close --auto; [ "$status" -eq 6 ]
  run dk-task-close; [ "$status" -eq 0 ]; [[ "$output" == *"merged "* ]]
  refute_grep -q '⚠ 未自動合併' "$d/report.md"
  sed -n 1p "$d/report.md" | grep -qx '# r 結案'
}
@test "autofinish: --auto 與 --abandon 同時給 → dk_die" {
  auto_fixture
  run dk-task-close --auto --abandon "x"; [ "$status" -ne 0 ]; [ "$status" -ne 6 ]
  run dk-task-close --abandon "x" --auto; [ "$status" -ne 0 ]
  [ -d "$WORKTREE_PATH" ]; git -C "$PROJECT" rev-parse --verify -q dk/login >/dev/null
}
@test "autofinish: 檔頭的退出碼註解有 6" {
  sed -n 1,8p "$REPO_ROOT/.dkbo/bin/dk-task-close" | grep -qF '6 --auto 退回等人'
}

@test "AC5 摘要: merged 寫在結果：行下一行，數字正確" {
  auto_fixture
  echo '2026-09-19T10:41 ruling: [自主] 甲' >> "$d/process.md"; echo '2026-09-19T10:42 ruling: [自主] 乙' >> "$d/process.md"
  printf -- '- 遺留一\n- 遺留二\n- 遺留三\n## 驗證\n- 不算這條\n' >> "$d/report.md"
  run dk-task-close; [ "$status" -eq 0 ]
  sed -n 3p "$d/report.md" | grep -qE '^摘要：merged [0-9a-f]{7}・自主裁定 2 條・遺留 3 條$'
  [ "$(grep -c '^摘要：' "$d/report.md")" -eq 1 ]   # 範本的佔位行被取代，不重複
}
@test "AC5 摘要: in-tree" {
  sed -i "s|^DK_WORKTREE=.*|DK_WORKTREE=\"$PROJECT\"|; s|^DK_WORKSPACE=.*|DK_WORKSPACE=\"\"|" "$d/.task.env"
  printf '# r 結案\n結果：in-tree   分支：dk/login\n## 未完成 / 遺留\n- 一條\n' > "$d/report.md"
  run dk-task-close; [ "$status" -eq 0 ]
  sed -n 3p "$d/report.md" | grep -qE '^摘要：in-tree [0-9a-f]{7}・自主裁定 0 條・遺留 1 條$'
}
@test "AC5 摘要: 已有摘要行就取代、不重複；沒有結果：行就不寫" {
  printf '# r 結案\n結果：merged\n摘要：merged 0000000・自主裁定 9 條・遺留 9 條\n' > "$d/report.md"
  run dk-task-close; [ "$status" -eq 0 ]
  [ "$(grep -c '^摘要：' "$d/report.md")" -eq 1 ]; refute_grep -q '9 條' "$d/report.md"
}
@test "AC5 摘要: 沒有結果：行不寫也不報錯" {
  printf '# r 結案\n## 完成\nx\n' > "$d/report.md"
  run dk-task-close; [ "$status" -eq 0 ]; refute_grep -q '^摘要：' "$d/report.md"
}
@test "AC5 摘要: --abandon 不寫摘要" {
  run dk-task-close --abandon "需求改了"; [ "$status" -eq 0 ]; refute_grep -q '^摘要：' "$d/report.md"
}
@test "AC5: 範本在結果：行下有摘要佔位行" {
  grep -A1 '^結果：' "$REPO_ROOT/.dkbo/templates/report.md" | sed -n 2p | grep -qx '摘要：（由 dk-task-close 填入，不要手填）'
}

wait_stub() { # PATTERN [秒數，預設 5] —— 最多等這麼久等 stub log 出現那一行
  local i
  for i in $(seq 1 "$(( ${2:-5} * 10 ))"); do grep -q "$1" "$HERDR_STUB_LOG" && return 0; sleep 0.1; done
  return 1
}
@test "AC6: merge-close 合併後由背景行程關任務 tab，不印叫人自己關那一句" {
  auto_fixture merge-close; echo 'DK_TASK_TAB="wB:t9"' >> "$d/.task.env"
  DK_TAB_CLOSE_DELAY=0 run dk-task-close --auto; auto_merged
  grep -q '^[^ ]* task tab close scheduled wB:t9$' "$d/process.md"
  [[ "$output" != *"任務 tab 沒有自動關"* ]]
  wait_stub '^tab close wB:t9$'
  # process 行在最後一次 commit 記憶之前寫，所以已經進了 git
  [ -z "$(git -C "$PROJECT" status --porcelain -- "$d/process.md")" ]
}
@test "AC6: 延遲關 tab 不卡呼叫端：延遲遠大於返回門檻，先返回、之後才關" {
  # 延遲 8 秒、返回門檻 5 秒：機器再慢，dk-task-close 本身也跑不到 5 秒；若背景行程
  # 卡住呼叫端，就一定超過 8 秒。兩者之間的距離讓這條不受負載影響、又仍證明不阻塞。
  auto_fixture merge-close; echo 'DK_TASK_TAB="wB:t9"' >> "$d/.task.env"
  s=$SECONDS
  DK_TAB_CLOSE_DELAY=8 run dk-task-close --auto; [ "$status" -eq 0 ]
  [ $((SECONDS - s)) -lt 5 ]
  refute_grep -q '^tab close wB:t9$' "$HERDR_STUB_LOG"
  wait_stub '^tab close wB:t9$' 15
}
@test "AC6: DK_FINISH=merge 不關 tab，照印那一句" {
  auto_fixture merge; echo 'DK_TASK_TAB="wB:t9"' >> "$d/.task.env"
  DK_TAB_CLOSE_DELAY=0 run dk-task-close --auto; auto_merged
  sleep 0.3; refute_grep -q '^tab close wB:t9$' "$HERDR_STUB_LOG"
  [[ "$output" == *"herdr tab close wB:t9"* ]]
}
@test "AC6: 不帶 --auto 即使 DK_FINISH=merge-close 也不關 tab、不發已自動合併" {
  auto_fixture merge-close; echo 'DK_TASK_TAB="wB:t9"' >> "$d/.task.env"
  DK_TAB_CLOSE_DELAY=0 run dk-task-close; [ "$status" -eq 0 ]
  sleep 0.3; refute_grep -q '^tab close wB:t9$' "$HERDR_STUB_LOG"
  refute_grep -q '已自動合併' "$HERDR_STUB_LOG"
  refute_grep -q 'task tab close scheduled' "$d/process.md"
}
@test "AC6: 真合併中途失敗（exit 4）不關 tab、不發已自動合併" {
  auto_fixture merge-close; echo 'DK_TASK_TAB="wB:t9"' >> "$d/.task.env"
  # 只擋合併那一筆（訊息以 task login 開頭）；任務記憶的 commit 要照常進，否則暫存區會擋下預檢
  printf '#!/bin/sh\ngrep -q "^task login" "$1" && exit 1\nexit 0\n' > "$PROJECT/.git/hooks/commit-msg"; chmod +x "$PROJECT/.git/hooks/commit-msg"
  DK_TAB_CLOSE_DELAY=0 run dk-task-close --auto; [ "$status" -eq 4 ]
  sleep 0.3; refute_grep -q '^tab close wB:t9$' "$HERDR_STUB_LOG"
  refute_grep -q '已自動合併' "$HERDR_STUB_LOG"
}

# --- 波 1 審查修復（Minor 1、2、4）----------------------------------------------------
@test "Minor 1: 同一段 ok 之後又出現 <別名>: 就不是 ok（逗號、全形分號都算）" {
  auto_fixture
  echo '2026-09-19T10:40 review 1 verdict a: ok, b: important 2' >> "$d/process.md"
  run dk-task-close --auto; auto_declined '波 1 的審查不是全 ok'
  echo '2026-09-19T10:41 review 1 verdict a: ok；b: important 2' >> "$d/process.md"
  run dk-task-close --auto; auto_declined '波 1 的審查不是全 ok'
}
@test "Minor 2: 未知參數 dk_die，不合併" {
  auto_fixture
  run dk-task-close --atuo; [ "$status" -eq 1 ]; [[ "$output" == *"--atuo"* ]]
  [ -d "$WORKTREE_PATH" ]; git -C "$PROJECT" log --oneline | refute_grep -q 'task login: 使用者登入'
  refute_grep -q 'task-close' "$d/process.md"
}
@test "Minor 4: .task.env 沒有 DK_FINISH 時不吃環境繼承的值" {
  auto_fixture; sed -i '/^DK_FINISH=/d' "$d/.task.env"
  DK_FINISH=merge run dk-task-close --auto; auto_declined '結案方式是等人'
}

# --- parallel AC3：合併佇列（不帶 --auto）---------------------------------------------
# 主分支上 commit 一個程式變動（不是任務記憶）。
main_change() { # FILE CONTENT
  echo "$2" > "$PROJECT/$1"; git -C "$PROJECT" add "$1"
  git -C "$PROJECT" -c user.name=t -c user.email=t@t commit -q -m "main $1"
}
test_cmd() { echo "DK_TEST_CMD=\"$1\"" >> "$DK_ROOT/settings.env"; }   # 後寫的蓋前面的
sync_line() { grep -E '^[^ ]+ main-sync [0-9a-f]{7,} [0-9a-f]{7,} [0-9a-f]{7,}$' "$d/process.md"; }

@test "queue AC3: 主分支有程式變動、無衝突、測試綠 → 接入、三個 sha、tests ok、兩邊都進主分支" {
  echo '# r' > "$d/report.md"; test_cmd true; main_change other.txt x
  pre=$(git -C "$PROJECT" rev-parse --short dk/login)
  run dk-task-close; [ "$status" -eq 0 ]
  l=$(sync_line); [ "$(printf '%s\n' "$l" | grep -c .)" -eq 1 ]
  [[ "$(echo "$l" | cut -d' ' -f3)" == "$pre"* ]]
  grep -qE '^[^ ]+ main-sync tests ok \(true\)$' "$d/process.md"
  [ -f "$PROJECT/f.txt" ]; [ -f "$PROJECT/other.txt" ]
  git -C "$PROJECT" log --oneline -3 | grep -q 'task login: 使用者登入'
  [ -f "$d/waves/main-sync.test.log" ]
}
@test "queue AC3: 主分支只動 .dkbo/tasks/ → 不接、沒有 main-sync 行" {
  echo '# r' > "$d/report.md"; test_cmd true
  mkdir -p "$DK_ROOT/tasks/x"; echo x > "$DK_ROOT/tasks/x/n.md"
  git -C "$PROJECT" add "$DK_ROOT/tasks/x/n.md"; git -C "$PROJECT" -c user.name=t -c user.email=t@t commit -q -m chore
  run dk-task-close; [ "$status" -eq 0 ]
  refute_grep -qE '^[^ ]+ main-sync' "$d/process.md"
}
@test "queue AC3: 接主分支衝突 → exit 3、worktree 沒有 MERGE_HEAD 與衝突標記、分支 HEAD 沒變" {
  echo '# r' > "$d/report.md"; test_cmd true; main_change f.txt other
  pre=$(git -C "$PROJECT" rev-parse dk/login)
  run dk-task-close; [ "$status" -eq 3 ]
  [[ "$output" == *"f.txt"* ]]; [[ "$output" == *"一個 repo 都沒有合併"* ]]
  grep -qE '^[^ ]+ main-sync conflict: f.txt$' "$d/process.md"
  refute git -C "$WORKTREE_PATH" rev-parse -q --verify MERGE_HEAD
  refute_grep -q '^<<<<<<<' "$WORKTREE_PATH/f.txt"
  [ -z "$(git -C "$WORKTREE_PATH" status --porcelain)" ]
  [ "$(git -C "$PROJECT" rev-parse dk/login)" = "$pre" ]
  [ -z "$(git -C "$PROJECT" status --porcelain -- "$d/process.md")" ]   # process 行已進 git
}
@test "queue AC3: 接入後測試紅 → exit 7、merge commit 留著；不修就重跑仍 7（blocked，--no-sync 也一樣）；補修復波才合併" {
  echo '# r' > "$d/report.md"; test_cmd false; main_change other.txt x
  mainsha=$(git -C "$PROJECT" rev-parse main)
  run dk-task-close; [ "$status" -eq 7 ]
  grep -qE '^[^ ]+ main-sync tests failed \(false\)$' "$d/process.md"
  post=$(sync_line | cut -d' ' -f5)
  [[ "$(git -C "$PROJECT" rev-parse dk/login)" == "$post"* ]]
  git -C "$PROJECT" rev-parse -q --verify 'dk/login^2' >/dev/null       # 是 merge commit
  git -C "$PROJECT" log --oneline main | refute_grep -q 'task login: 使用者登入'
  [ -d "$WORKTREE_PATH" ]; [ -f "$DK_ROOT/.sessions/wB:p1" ]
  [ -z "$(git -C "$PROJECT" status --porcelain -- "$d/process.md")" ]
  test_cmd true
  run dk-task-close; [ "$status" -eq 7 ]; [[ "$output" == *"main-sync blocked"* ]]
  grep -qE '^[^ ]+ main-sync blocked: 接主分支後測試紅、還沒有修復波$' "$d/process.md"
  run dk-task-close --no-sync; [ "$status" -eq 7 ]
  [ "$(grep -cE '^[^ ]+ main-sync blocked: ' "$d/process.md")" -eq 2 ]
  git -C "$PROJECT" log --oneline main | refute_grep -q 'task login: 使用者登入'
  [ "$(sync_line | grep -c .)" -eq 1 ]                                   # 沒有再接一次
  # 模擬修復波：worktree 補一個 commit、記結波行
  echo fix > "$WORKTREE_PATH/fix.txt"; git -C "$WORKTREE_PATH" add fix.txt
  git -C "$WORKTREE_PATH" -c user.name=t -c user.email=t@t commit -q -m wave2
  echo "2026-09-19T12:00 commit $(git -C "$PROJECT" rev-parse --short dk/login) wave 2" >> "$d/process.md"
  run dk-task-close; [ "$status" -eq 0 ]
  [ -f "$PROJECT/fix.txt" ]; [ -f "$PROJECT/other.txt" ]
  git -C "$PROJECT" merge-base --is-ancestor "$mainsha" main
}
@test "queue AC3: DK_TEST_CMD 空 → 照常合併、記 skipped、stderr 警告" {
  echo '# r' > "$d/report.md"; main_change other.txt x
  run dk-task-close; [ "$status" -eq 0 ]
  grep -qE '^[^ ]+ main-sync tests skipped \(no DK_TEST_CMD\)$' "$d/process.md"
  [[ "$output" == *"接主分支後沒有測試"* ]]
  [ -f "$PROJECT/f.txt" ]; [ -f "$PROJECT/other.txt" ]
}
@test "queue AC3: --no-sync → 記 skipped、不接，照舊預檢（衝突走 merge-conflict、exit 3）" {
  echo '# r' > "$d/report.md"; test_cmd true; main_change f.txt other
  pre=$(git -C "$PROJECT" rev-parse dk/login)
  run dk-task-close --no-sync; [ "$status" -eq 3 ]
  grep -qE '^[^ ]+ main-sync skipped: --no-sync$' "$d/process.md"
  grep -qE '^[^ ]+ merge-conflict dk/login' "$d/process.md"
  refute_grep -qE '^[^ ]+ main-sync conflict' "$d/process.md"
  [ "$(git -C "$PROJECT" rev-parse dk/login)" = "$pre" ]
}
@test "queue AC3: --no-sync 與 --auto 或 --abandon 同時給 → dk_die" {
  echo '# r' > "$d/report.md"
  run dk-task-close --no-sync --auto; [ "$status" -ne 0 ]; [ "$status" -ne 6 ]
  run dk-task-close --auto --no-sync; [ "$status" -ne 0 ]; [ "$status" -ne 6 ]
  run dk-task-close --abandon x --no-sync; [ "$status" -ne 0 ]
  [ -d "$WORKTREE_PATH" ]; git -C "$PROJECT" rev-parse --verify -q dk/login >/dev/null
}
@test "queue AC3: 鎖被別的行程拿著、DK_MERGE_LOCK_WAIT=1 → exit 1、merge-lock timeout" {
  command -v flock >/dev/null || skip "no flock"
  echo '# r' > "$d/report.md"; mkdir -p "$DK_ROOT/.sessions"
  exec 9>"$DK_ROOT/.sessions/merge.lock"; flock 9
  DK_MERGE_LOCK_WAIT=1 run dk-task-close
  exec 9>&-
  [ "$status" -eq 1 ]; [[ "$output" == *"merge.lock"* ]]
  grep -qE '^[^ ]+ merge-lock timeout$' "$d/process.md"
  git -C "$PROJECT" log --oneline | refute_grep -q 'task login: 使用者登入'
}
@test "queue AC3: 背景關 tab 的行程沒拿著鎖（dk-task-close 一返回鎖就空）" {
  command -v flock >/dev/null || skip "no flock"
  auto_fixture merge-close; echo 'DK_TASK_TAB="wB:t9"' >> "$d/.task.env"
  DK_TAB_CLOSE_DELAY=2 run dk-task-close --auto; auto_merged
  flock -n "$DK_ROOT/.sessions/merge.lock" true
}
@test "queue AC3: 沒有 flock → stderr 警告、記 merge-lock unavailable、照舊合併" {
  echo '# r' > "$d/report.md"
  command -v flock >/dev/null || skip "no flock to hide"
  # 造一個 PATH：原 PATH 各目錄的每個指令都連過來（先出現的優先），唯獨 flock 不連
  mkdir -p "$PROJECT/nofl"
  for p in $(echo "$PATH" | tr ':' ' '); do
    [ -d "$p" ] || continue
    for f in "$p"/*; do b=${f##*/}; [ "$b" = flock ] && continue; [ -e "$PROJECT/nofl/$b" ] || ln -s "$f" "$PROJECT/nofl/$b" 2>/dev/null || true; done
  done
  PATH="$PROJECT/nofl" run "$DK_ROOT/bin/dk-task-close"; [ "$status" -eq 0 ]   # 絕對路徑：連結過來的 bin 找不到 ../lib
  grep -qE '^[^ ]+ merge-lock unavailable$' "$d/process.md"
  [[ "$output" == *"flock"* ]]
}
@test "queue AC3: 兩個任務先後結案，第二個接到第一個的合併、測試綠後合併" {
  test_cmd true
  d2=$(WORKTREE_PATH="$PROJECT/.worktrees/pay" fixture_task pay 付款)
  echo pay > "$PROJECT/.worktrees/pay/g.txt"; git -C "$PROJECT/.worktrees/pay" add g.txt
  git -C "$PROJECT/.worktrees/pay" -c user.name=t -c user.email=t@t commit -q -m pay1
  printf '| 2026-09-10 | 付款 | task | running | — |\n' >> "$DK_ROOT/tasks/INDEX.md"
  : > "$d2/.panes"; echo '# r' > "$d2/report.md"; echo '# r' > "$d/report.md"
  basename "$d" > "$DK_ROOT/.sessions/wB:p1"
  run dk-task-close; [ "$status" -eq 0 ]
  refute_grep -qE '^[^ ]+ main-sync' "$d/process.md"
  basename "$d2" > "$DK_ROOT/.sessions/wB:p1"
  run dk-task-close; [ "$status" -eq 0 ]
  grep -qE '^[^ ]+ main-sync [0-9a-f]{7,} [0-9a-f]{7,} [0-9a-f]{7,}$' "$d2/process.md"
  grep -qE '^[^ ]+ main-sync tests ok \(true\)$' "$d2/process.md"
  [ -f "$PROJECT/f.txt" ]; [ -f "$PROJECT/g.txt" ]
  git -C "$PROJECT" log --oneline -3 | grep -q 'task pay: 付款'
}
@test "queue AC3: 檔頭的退出碼註解有 7" {
  sed -n 1,10p "$REPO_ROOT/.dkbo/bin/dk-task-close" | grep -qF '7 接主分支後測試紅'
}

# --- parallel AC4：--auto 的新順序、⑥⑧⑩ ---------------------------------------------
@test "queue AC4 退回⑧: 接主分支衝突 → exit 6、恰一行 main-sync conflict、沒有 merge-conflict（預檢沒跑）" {
  auto_fixture; test_cmd true; main_change f.txt other
  run dk-task-close --auto; auto_declined '接主分支有衝突'
  [ "$(grep -cE '^[^ ]+ main-sync conflict: ' "$d/process.md")" -eq 1 ]
  refute_grep -qE '^[^ ]+ merge-conflict ' "$d/process.md"
}
@test "queue AC4 退回⑧: 接入後測試紅 → exit 6、原因接主分支後測試紅、merge commit 留著" {
  auto_fixture; test_cmd false; main_change other.txt x
  run dk-task-close --auto; auto_declined '接主分支後測試紅'
  git -C "$PROJECT" rev-parse -q --verify 'dk/login^2' >/dev/null
}
@test "queue AC4 退回⑧: DK_TEST_CMD 空且需要接 → 接主分支後沒有測試" {
  auto_fixture; main_change other.txt x
  run dk-task-close --auto; auto_declined '接主分支後沒有測試'
}
@test "queue AC4 退回⑥: main-sync tests failed 之後有修復波（HEAD 等於它）→ 接主分支後測試紅過" {
  auto_fixture; test_cmd true
  echo '2026-09-19T10:40 main-sync tests failed (x)' >> "$d/process.md"
  echo fix > "$WORKTREE_PATH/fix.txt"; git -C "$WORKTREE_PATH" add fix.txt
  git -C "$WORKTREE_PATH" -c user.name=t -c user.email=t@t commit -q -m wave2
  echo "2026-09-19T10:50 commit $(git -C "$PROJECT" rev-parse --short dk/login) wave 2" >> "$d/process.md"
  run dk-task-close --auto; auto_declined '接主分支後測試紅過'
  [[ "$output" != *"最後一次結波"* ]]
}
@test "queue AC4: ③ 不成立時主分支也動了 → 退回、不接、任務分支 HEAD 沒變" {
  auto_fixture; test_cmd true; main_change other.txt x
  echo '2026-09-19T10:40 review 1 verdict a: important 2' >> "$d/process.md"
  pre=$(git -C "$PROJECT" rev-parse dk/login)
  run dk-task-close --auto; auto_declined '波 1 的審查不是全 ok'
  [ "$(git -C "$PROJECT" rev-parse dk/login)" = "$pre" ]
  refute_grep -qE '^[^ ]+ main-sync' "$d/process.md"
}
@test "queue AC4 ⑩: commit A wave 1、main-sync A M B 且 HEAD 是 B → 過" {
  auto_fixture
  a=$(git -C "$PROJECT" rev-parse --short=7 dk/login)
  echo b > "$WORKTREE_PATH/b.txt"; git -C "$WORKTREE_PATH" add b.txt
  git -C "$WORKTREE_PATH" -c user.name=t -c user.email=t@t commit -q -m sync
  b=$(git -C "$PROJECT" rev-parse --short=9 dk/login)
  echo "2026-09-19T10:40 main-sync $a abcdef1 $b" >> "$d/process.md"
  echo '2026-09-19T10:41 main-sync tests ok (x)' >> "$d/process.md"   # 沒有這一行就是「測試被中斷」，會補跑
  run dk-task-close --auto; auto_merged
}
@test "queue AC4 ⑩: main-sync X M B（X 不是最後結波的 sha）→ 不過" {
  auto_fixture
  echo b > "$WORKTREE_PATH/b.txt"; git -C "$WORKTREE_PATH" add b.txt
  git -C "$WORKTREE_PATH" -c user.name=t -c user.email=t@t commit -q -m sync
  b=$(git -C "$PROJECT" rev-parse --short dk/login)
  echo "2026-09-19T10:40 main-sync 0000000 abcdef1 $b" >> "$d/process.md"
  run dk-task-close --auto; auto_declined '最後一次結波之後還有 commit，沒審過也沒測過'
}

# --- parallel 審查後補（reviewer-a Important 1、2、Minor 1、2）------------------------
# 接入做完、測試跑到一半被中斷：merge commit 與三 sha 行都在，沒有 main-sync tests 行。
interrupted_sync() {
  local a m b
  main_change other.txt x
  a=$(git -C "$PROJECT" rev-parse --short dk/login); m=$(git -C "$PROJECT" rev-parse --short main)
  git -C "$WORKTREE_PATH" -c user.name=t -c user.email=t@t merge -q --no-ff --no-edit main
  b=$(git -C "$PROJECT" rev-parse --short dk/login)
  echo "2026-09-19T11:00 main-sync $a $m $b" >> "$d/process.md"
}
not_merged() {
  git -C "$PROJECT" log --oneline main | refute_grep -q 'task login: 使用者登入'
  [ -d "$WORKTREE_PATH" ]; git -C "$PROJECT" rev-parse --verify -q dk/login >/dev/null
}
# 當測試指令用：第一次跑時在主分支上再 commit 一個檔，然後回綠。
moving_main_cmd() {
  cat > "$BATS_TEST_TMPDIR/mv.sh" <<S
cd "$PROJECT" || exit 1
[ -f late.txt ] && exit 0
echo late > late.txt; git add late.txt; git -c user.name=t -c user.email=t@t commit -q -m late
S
  test_cmd "bash $BATS_TEST_TMPDIR/mv.sh"
}

@test "queue 審後: 主樹是 detached HEAD → exit 1、不合併、分支與 worktree 還在、INDEX 不變；--abandon 不受影響" {
  echo '# r' > "$d/report.md"; git -C "$PROJECT" checkout -q --detach
  pre=$(git -C "$PROJECT" rev-parse HEAD)
  run dk-task-close; [ "$status" -eq 1 ]; [[ "$output" == *"detached HEAD"* ]]
  not_merged; [ "$(git -C "$PROJECT" rev-parse HEAD)" = "$pre" ]
  grep -Eq '\| 使用者登入 \| task \| running \|' "$DK_ROOT/tasks/INDEX.md"
  run dk-task-close --abandon x; [ "$status" -eq 0 ]
}
@test "queue 審後: 接入後測試被中斷（沒有 tests 行）→ 重跑補跑測試，紅 → exit 7、主分支沒動" {
  echo '# r' > "$d/report.md"; test_cmd false; interrupted_sync
  run dk-task-close; [ "$status" -eq 7 ]; not_merged
  [ "$(grep -cE '^[^ ]+ main-sync tests failed \(false\)$' "$d/process.md")" -eq 1 ]
  [ "$(sync_line | grep -c .)" -eq 1 ]   # 沒有再接一次
}
@test "queue 審後: 接入後測試被中斷 → 重跑補跑測試，綠 → tests ok 且合併" {
  echo '# r' > "$d/report.md"; test_cmd true; interrupted_sync
  run dk-task-close; [ "$status" -eq 0 ]; [[ "$output" == *"merged "* ]]
  [ "$(grep -cE '^[^ ]+ main-sync tests ok \(true\)$' "$d/process.md")" -eq 1 ]
}
@test "queue 審後: 接入後測試被中斷，--no-sync 繞不過：紅 → exit 7" {
  echo '# r' > "$d/report.md"; test_cmd false; interrupted_sync
  run dk-task-close --no-sync; [ "$status" -eq 7 ]; not_merged
  grep -qE '^[^ ]+ main-sync tests failed \(false\)$' "$d/process.md"
}
@test "queue 審後: 之前那次接入有 tests ok、這次接入被中斷 → 舊的 ok 不算，照樣補跑" {
  echo '# r' > "$d/report.md"; test_cmd false
  echo '2026-09-19T10:58 main-sync 1111111 2222222 3333333' >> "$d/process.md"
  echo '2026-09-19T10:59 main-sync tests ok (x)' >> "$d/process.md"
  interrupted_sync
  run dk-task-close; [ "$status" -eq 7 ]; not_merged
}
@test "queue 審後: 中斷後帶 --auto 重跑，補跑紅 → exit 6 接主分支後測試紅；綠 → 自動合併" {
  auto_fixture; test_cmd false; interrupted_sync; cp "$d/process.md" "$BATS_TEST_TMPDIR/p.md"
  run dk-task-close --auto; auto_declined '接主分支後測試紅'
  cp "$BATS_TEST_TMPDIR/p.md" "$d/process.md"; test_cmd true   # 同一個中斷現場，換成會綠的測試
  run dk-task-close --auto; auto_merged
  grep -qE '^[^ ]+ main-sync tests ok \(true\)$' "$d/process.md"
}
@test "queue 審後: DK_TEST_CMD 空連跑兩次 --auto → 兩次都 exit 6；補上測試指令後補跑、綠了才合併" {
  auto_fixture; main_change other.txt x
  run dk-task-close --auto; auto_declined '接主分支後沒有測試'
  run dk-task-close --auto; auto_declined '接主分支後沒有測試'
  test_cmd true
  run dk-task-close --auto; [ "$status" -eq 0 ]
  grep -qE '^[^ ]+ main-sync tests ok \(true\)$' "$d/process.md"
}
@test "queue 審後: 測試中途主分支又動 → 不帶 --auto 警告後照常合併" {
  echo '# r' > "$d/report.md"; main_change other.txt x; moving_main_cmd
  run dk-task-close; [ "$status" -eq 0 ]
  [[ "$output" == *"主分支又有新 commit"* ]]
  [ -f "$PROJECT/f.txt" ]; [ -f "$PROJECT/late.txt" ]
}
@test "queue 審後: 測試中途主分支又動 → --auto 退回 exit 6" {
  auto_fixture; main_change other.txt x; moving_main_cmd
  run dk-task-close --auto; auto_declined '主分支在開工後有新 commit，合併結果沒被測過'
}
@test "queue 審後: 查需不需要接主分支的 git 指令失敗 → exit 1、不合併（帶不帶 --auto 都一樣）" {
  auto_fixture; test_cmd true; main_change other.txt x
  real=$(command -v git); mkdir -p "$BATS_TEST_TMPDIR/gitbin"
  printf '#!/usr/bin/env bash\ncase " $* " in *" rev-list --count dk/login..HEAD "*) exit 128;; esac\nexec "%s" "$@"\n' "$real" > "$BATS_TEST_TMPDIR/gitbin/git"
  chmod +x "$BATS_TEST_TMPDIR/gitbin/git"
  PATH="$BATS_TEST_TMPDIR/gitbin:$PATH" run dk-task-close; [ "$status" -eq 1 ]; not_merged
  PATH="$BATS_TEST_TMPDIR/gitbin:$PATH" run dk-task-close --auto; [ "$status" -eq 1 ]; not_merged
}

# --- parallel 複看後補（AC3 ⑤）：沒有接入記錄的 merge commit 也要有測試 ----------------
# 接入衝突 exit 3 之後，人在 worktree 手動 merge、解完 commit（process 沒有三 sha 行）。
hand_resolved() {
  echo '# r' > "$d/report.md"; test_cmd true; main_change f.txt other
  run dk-task-close; [ "$status" -eq 3 ]
  git -C "$WORKTREE_PATH" -c user.name=t -c user.email=t@t merge -q main >/dev/null 2>&1 || true
  echo resolved > "$WORKTREE_PATH/f.txt"; git -C "$WORKTREE_PATH" add f.txt
  git -C "$WORKTREE_PATH" -c user.name=t -c user.email=t@t commit -q -m resolve
}
@test "queue 複看: 衝突 exit 3 後手動解完重跑，測試紅 → exit 7、主分支沒動（--no-sync 也一樣）" {
  hand_resolved; test_cmd false
  run dk-task-close; [ "$status" -eq 7 ]; not_merged
  grep -qE '^[^ ]+ main-sync tests failed \(false\)$' "$d/process.md"
  refute sync_line                                                       # 不補寫三 sha 行
  run dk-task-close --no-sync; [ "$status" -eq 7 ]; not_merged
}
@test "queue 複看: 衝突 exit 3 後手動解完重跑，測試綠 → tests ok 且合併" {
  hand_resolved
  run dk-task-close; [ "$status" -eq 0 ]; [ "$(cat "$PROJECT/f.txt")" = resolved ]
  [ "$(grep -cE '^[^ ]+ main-sync tests ok \(true\)$' "$d/process.md")" -eq 1 ]
  refute sync_line
}
@test "queue 複看: 結波之後有接入的 merge commit 卻沒有三 sha 行（merge 後就被中斷）→ 補跑，紅 → exit 7" {
  auto_fixture; test_cmd false; interrupted_sync; sed -i '/ main-sync /d' "$d/process.md"
  run dk-task-close; [ "$status" -eq 7 ]; not_merged
  grep -qE '^[^ ]+ main-sync tests failed \(false\)$' "$d/process.md"
}
@test "queue 複看: 修復波的結波 commit 就是 HEAD → 不補跑，之前的 merge commit 已由結波測過" {
  auto_fixture; test_cmd false; interrupted_sync; sed -i '/ main-sync /d' "$d/process.md"
  echo "2026-09-19T12:00 commit $(git -C "$PROJECT" rev-parse --short dk/login) wave 2" >> "$d/process.md"
  run dk-task-close; [ "$status" -eq 0 ]
  refute_grep -qE '^[^ ]+ main-sync' "$d/process.md"
}
@test "queue 複看: 查 merge commit 的 git 指令失敗 → exit 1、不合併" {
  auto_fixture; test_cmd true
  real=$(command -v git); mkdir -p "$BATS_TEST_TMPDIR/gitbin"
  printf '#!/usr/bin/env bash\ncase " $* " in *" rev-list --merges "*) exit 128;; esac\nexec "%s" "$@"\n' "$real" > "$BATS_TEST_TMPDIR/gitbin/git"
  chmod +x "$BATS_TEST_TMPDIR/gitbin/git"
  PATH="$BATS_TEST_TMPDIR/gitbin:$PATH" run dk-task-close; [ "$status" -eq 1 ]; not_merged
}

@test "minorfix AC6: 結波 sha 或 DK_BASE 在 repo 裡找不到 → exit 1，訊息印出 sha 與來源" {
  echo '# r' > "$d/report.md"
  echo '2026-09-19T10:31 commit deadbee wave 3' > "$d/process.md"
  run dk-task-close; [ "$status" -eq 1 ]
  [[ "$output" == *"查不出要不要接主分支"* ]]
  [[ "$output" == *"找不到 deadbee（來自 process.md 的 commit deadbee wave 3）"* ]]
  : > "$d/process.md"
  sed -i 's/^DK_BASE=.*/DK_BASE="badcafe"/' "$d/.task.env"
  run dk-task-close; [ "$status" -eq 1 ]
  [[ "$output" == *"找不到 badcafe（來自 .task.env 的 DK_BASE）"* ]]
  [ -d "$WORKTREE_PATH" ]; git -C "$PROJECT" rev-parse --verify -q dk/login
  [ ! -f "$PROJECT/f.txt" ]
}
@test "hostlocal 退回: 測試指令被本機設定換過" {
  auto_fixture; echo 'DK_TEST_CMD="true"' > "$DK_ROOT/settings.local.env"
  run dk-task-close --auto; auto_declined "測試指令被本機設定換過"
}
@test "hostlocal 退回: 結波時換過、之後刪掉本機檔也一樣" {
  auto_fixture; echo '2026-09-19T10:31 tests-local: DK_TEST_CMD' >> "$d/process.md"
  run dk-task-close --auto; auto_declined "測試指令被本機設定換過"
}

# --- subworker AC8：子代理任務結案不需要 herdr ------------------------------------------
sub() { # setup 的任務換成子代理模式、沒有 herdr、綁在 cc-sess-a，另一個 session 也綁過
  sed -i 's/^DK_TASK_WORKERS=.*/DK_TASK_WORKERS="subagents"/' "$d/.task.env"; rm -f "$DK_ROOT/.sessions/wB:p1"
  no_herdr; claude_host sess-a; unset DK_ROLE
  basename "$d" > "$DK_ROOT/.sessions/cc-sess-a"; basename "$d" > "$DK_ROOT/.sessions/cc-old"; echo 2026-01-01-other > "$DK_ROOT/.sessions/cc-else"
}
unbound() { [ ! -e "$DK_ROOT/.sessions/cc-sess-a" ]; [ ! -e "$DK_ROOT/.sessions/cc-old" ]; [ -f "$DK_ROOT/.sessions/cc-else" ]; }
@test "subworker: 沒有 herdr 結案合併，清掉這個任務的所有 cc-* 綁定、別的任務不動" {
  sub; echo '# r' > "$d/report.md"
  run dk-task-close; [ "$status" -eq 0 ] || { echo "$output"; false; }
  [[ "$output" == *"merged "* ]]; [[ "$output" != *herdr* ]]; [ -f "$PROJECT/f.txt" ]; [ ! -d "$WORKTREE_PATH" ]; unbound
  refute_grep 'herdr-degraded' "$d/process.md"; [ -z "$(stub_calls)" ]
}
@test "subworker: --abandon 沒有 herdr 也走得完" {
  sub; run dk-task-close --abandon 不做了; [ "$status" -eq 0 ] || { echo "$output"; false; }; [[ "$output" == *abandoned* ]]; unbound
}
@test "subworker: --auto 退回等人不叫通知；merge-close 當成 merge，沒有 tab 可關" {
  auto_fixture; sub; sed -i 's/^DK_FINISH=.*/DK_FINISH="wait"/' "$d/.task.env"
  run dk-task-close --auto; [ "$status" -eq 6 ] || { echo "$output"; false; }; [[ "$output" == *"結案方式是等人"* ]]; [ -f "$DK_ROOT/.sessions/cc-sess-a" ]
  sed -i 's/^DK_FINISH=.*/DK_FINISH="merge-close"/' "$d/.task.env"
  run dk-task-close --auto; [ "$status" -eq 0 ] || { echo "$output"; false; }
  [[ "$output" == *"merged "* ]]; refute_grep 'tab close' "$d/process.md"; unbound; [ -z "$(stub_calls)" ]
}
@test "subworker: 在 herdr 裡的子代理任務結案也不叫 herdr" {
  sed -i 's/^DK_TASK_WORKERS=.*/DK_TASK_WORKERS="subagents"/' "$d/.task.env"; echo '# r' > "$d/report.md"; : > "$HERDR_STUB_LOG"
  run dk-task-close; [ "$status" -eq 0 ]; [ -z "$(stub_calls)" ] || { stub_calls; false; }; [ ! -e "$DK_ROOT/.sessions/wB:p1" ]
}
@test "subworker fix2: 結案清掉綁這個任務的 .sessions/none；綁別的任務不動" {
  sub; echo '# r' > "$d/report.md"; basename "$d" > "$DK_ROOT/.sessions/none"
  run dk-task-close; [ "$status" -eq 0 ]; [ ! -e "$DK_ROOT/.sessions/none" ]
}
@test "subworker fix2: .sessions/none 綁別的任務 → 結案不動它" {
  sub; echo '# r' > "$d/report.md"; echo 2026-01-01-other > "$DK_ROOT/.sessions/none"
  run dk-task-close; [ "$status" -eq 0 ]; [ "$(cat "$DK_ROOT/.sessions/none")" = 2026-01-01-other ]
}
