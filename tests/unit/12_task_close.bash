# shellcheck shell=bash
# 12_task_close.bats 與 12_task_close_b.bats 共用的函式與 setup。
setup() {
  setup_project; d=$(fixture_task login 使用者登入)
  git -C "$PROJECT" -c user.name=t -c user.email=t@t commit -q --allow-empty -m base
  echo hi > "$WORKTREE_PATH/f.txt"; git -C "$WORKTREE_PATH" add f.txt; git -C "$WORKTREE_PATH" -c user.name=t -c user.email=t@t commit -q -m wave1
  printf '| 2026-09-10 | 使用者登入 | task | running | — |\n' >> "$DK_ROOT/tasks/INDEX.md"
  : > "$d/.panes"
}
teardown() { teardown_project; }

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

wait_stub() { # PATTERN [秒數，預設 5] —— 最多等這麼久等 stub log 出現那一行
  local i
  for i in $(seq 1 "$(( ${2:-5} * 10 ))"); do grep -q "$1" "$HERDR_STUB_LOG" && return 0; sleep 0.1; done
  return 1
}

# --- parallel AC3：合併佇列（不帶 --auto）---------------------------------------------
# 主分支上 commit 一個程式變動（不是任務記憶）。
main_change() { # FILE CONTENT
  echo "$2" > "$PROJECT/$1"; git -C "$PROJECT" add "$1"
  git -C "$PROJECT" -c user.name=t -c user.email=t@t commit -q -m "main $1"
}
test_cmd() { echo "DK_TEST_CMD=\"$1\"" >> "$DK_ROOT/settings.env"; }   # 後寫的蓋前面的
sync_line() { grep -E '^[^ ]+ main-sync [0-9a-f]{7,} [0-9a-f]{7,} [0-9a-f]{7,}$' "$d/process.md"; }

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

# --- parallel 複看後補（AC3 ⑤）：沒有接入記錄的 merge commit 也要有測試 ----------------
# 接入衝突 exit 3 之後，人在 worktree 手動 merge、解完 commit（process 沒有三 sha 行）。
hand_resolved() {
  echo '# r' > "$d/report.md"; test_cmd true; main_change f.txt other
  run dk-task-close; [ "$status" -eq 3 ]
  git -C "$WORKTREE_PATH" -c user.name=t -c user.email=t@t merge -q main >/dev/null 2>&1 || true
  echo resolved > "$WORKTREE_PATH/f.txt"; git -C "$WORKTREE_PATH" add f.txt
  git -C "$WORKTREE_PATH" -c user.name=t -c user.email=t@t commit -q -m resolve
}

# --- subworker AC8：子代理任務結案不需要 herdr ------------------------------------------
sub() { # setup 的任務換成子代理模式、沒有 herdr、綁在 cc-sess-a，另一個 session 也綁過
  sed -i 's/^DK_TASK_WORKERS=.*/DK_TASK_WORKERS="subagents"/' "$d/.task.env"; rm -f "$DK_ROOT/.sessions/wB:p1"
  no_herdr; claude_host sess-a; unset DK_ROLE
  basename "$d" > "$DK_ROOT/.sessions/cc-sess-a"; basename "$d" > "$DK_ROOT/.sessions/cc-old"; echo 2026-01-01-other > "$DK_ROOT/.sessions/cc-else"
}
unbound() { [ ! -e "$DK_ROOT/.sessions/cc-sess-a" ]; [ ! -e "$DK_ROOT/.sessions/cc-old" ]; [ -f "$DK_ROOT/.sessions/cc-else" ]; }
