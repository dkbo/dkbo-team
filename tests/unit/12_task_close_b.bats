load ../helpers
load 12_task_close
# 12_task_close.bats 的後半（拆成兩檔讓 CI 能分開同時跑）。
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
