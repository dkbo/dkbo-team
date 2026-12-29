load ../helpers
load 11_chore
# 11_chore.bats 的後半（拆成兩檔讓 CI 能分開同時跑）。

@test "clearchore AC5: 沒有 flock → 警告照走" {
  code_chore
  local p f b n=0 nofl=""
  local IFS=:
  # 只把放著 flock 的目錄換成少了 flock 的鏡像，其他項目與先後順序照舊：PATH 前面可能有轉呼「下一個同名
  # 指令」的包裝腳本（例如 rm 的保護），整條攤平成一個目錄它就找不到下一個。
  for p in $PATH; do
    if [ -e "$p/flock" ]; then
      n=$((n+1)); mkdir -p "$PROJECT/nofl/$n"
      for f in "$p"/*; do b=${f##*/}; [ "$b" = flock ] || ln -s "$f" "$PROJECT/nofl/$n/$b" 2>/dev/null || true; done
      p="$PROJECT/nofl/$n"
    fi
    nofl="$nofl${nofl:+:}$p"
  done
  unset IFS
  [ -z "$(PATH="$nofl"; command -v flock)" ]
  PATH="$nofl" run "$DK_ROOT/bin/dk-chore-close" chore-frontend-1
  [ "$status" -eq 0 ] || { echo "$output"; false; }
  [[ "$output" == *"沒有 flock"* ]]; [ -f "$PROJECT/x.txt" ]
}

@test "clearchore AC5: 測試指令不繼承 merge.lock 的 fd" {
  code_chore
  set_cmd DK_TEST_CMD '[ ! -e /proc/$$/fd/7 ]'
  run dk-chore-close chore-frontend-1
  [ "$status" -eq 0 ] || { echo "$output"; false; }
}

@test "clearchore AC6: DK_TEST_CMD 空 → 警告沒有測試就合併，照走" {
  code_chore
  run dk-chore-close chore-frontend-1
  [ "$status" -eq 0 ] || { echo "$output"; false; }
  [[ "$output" == *"沒有測試就合併"* ]]; [ -f "$PROJECT/x.txt" ]
}

@test "clearchore AC6: --skip-tests 只略過鉤子與測試，仍接主分支，原因寫進關閉行與 INDEX" {
  code_chore
  main_commit m.txt new
  set_cmd DK_SETUP_CMD "echo . >> $PROJECT/.runs"
  set_cmd DK_TEST_CMD "echo . >> $PROJECT/.runs; exit 1"
  run dk-chore-close chore-frontend-1 --skip-tests 'CI 掛了 | 見 a\nb'
  [ "$status" -eq 0 ] || { echo "$output"; false; }
  [ ! -f "$PROJECT/.runs" ]; [ -f "$PROJECT/x.txt" ]
  git -C "$PROJECT" log --format=%s | grep -c "^Merge commit" >/dev/null   # 主分支先接進了雜務分支
  grep -qF '略過測試：CI 掛了 | 見 a\nb' "$(chore_files)"
  grep -Eq '^\| [^|]+ \| fix \| chore \| done \| merged [0-9a-f]{7}（略過測試：CI 掛了 ／ 見 a＼nb） \|' "$DK_ROOT/tasks/INDEX.md"
}

@test "clearchore AC6: --skip-tests 仍檢查衝突" {
  code_chore
  main_commit x.txt other
  run dk-chore-close chore-frontend-1 --skip-tests "趕"
  [ "$status" -eq 3 ] || { echo "$output"; false; }
  refute_grep -q '^pane close' "$HERDR_STUB_LOG"
}

@test "clearchore AC6: --skip-tests 原因空或含換行、缺值、與 --abandon 同給 → exit 1、什麼都不動" {
  code_chore
  run dk-chore-close chore-frontend-1 --skip-tests;           [ "$status" -eq 1 ]; [[ "$output" == *"原因"* ]]
  run dk-chore-close chore-frontend-1 --skip-tests "";        [ "$status" -eq 1 ]; [[ "$output" == *"原因"* ]]
  run dk-chore-close chore-frontend-1 --skip-tests "   ";     [ "$status" -eq 1 ]; [[ "$output" == *"原因"* ]]
  run dk-chore-close chore-frontend-1 --skip-tests $'a\nb';   [ "$status" -eq 1 ]; [[ "$output" == *"換行"* ]]
  run dk-chore-close chore-frontend-1 --skip-tests r --abandon; [ "$status" -eq 1 ]; [[ "$output" == *"--abandon"* ]]
  run dk-chore-close chore-frontend-1 --abandon --skip-tests r; [ "$status" -eq 1 ]; [[ "$output" == *"--abandon"* ]]
  run dk-chore-close chore-frontend-1 --bogus;                [ "$status" -eq 1 ]; [[ "$output" == *"--bogus"* ]]
  assert_untouched
}

@test "clearchore AC6: 非 --code 雜務給 --skip-tests → exit 1；不給就照舊、不跑測試" {
  dk-chore frontend "翻譯 README" >/dev/null
  done_msg chore-frontend-1 "ok"
  set_cmd DK_TEST_CMD 'exit 1'
  run dk-chore-close chore-frontend-1 --skip-tests r
  [ "$status" -eq 1 ]; [[ "$output" == *"--code"* ]]
  refute_grep -q '^pane close' "$HERDR_STUB_LOG"
  run dk-chore-close chore-frontend-1
  [ "$status" -eq 0 ] || { echo "$output"; false; }
}

@test "clearchore AC6: --abandon 不跑測試，並收掉先前紅掉留下的 test log" {
  code_chore
  set_cmd DK_TEST_CMD "echo . >> $PROJECT/.runs; exit 1"
  run dk-chore-close chore-frontend-1; [ "$status" -eq 7 ]
  run dk-chore-close chore-frontend-1 --abandon
  [ "$status" -eq 0 ] || { echo "$output"; false; }
  [ "$(runs)" = 1 ]
  [ -z "$(ls "$DK_ROOT/.sessions/chores")" ]
}

# ── reviewer-a Important 1／Minor 1、2 ────────────────────────────────────────
@test "clearchore AC5: 真合併衝突（主分支只多記憶 commit）→ exit 3、pane 與 worktree 留著；員工解完可重跑合併" {
  local f=.dkbo/tasks/BACKLOG.md
  mkdir -p "$PROJECT/.dkbo/tasks"; printf 'a\nb\n' > "$PROJECT/$f"
  git -C "$PROJECT" add "$f"; git -C "$PROJECT" commit -q -m backlog
  code_chore
  printf 'a\n' > "$wt/$f"; git -C "$wt" commit -qam 'drop row'
  printf 'a\nb2\n' > "$PROJECT/$f"; git -C "$PROJECT" commit -qm 'dkbo memory' "$f"
  run dk-chore-close chore-frontend-1
  [ "$status" -eq 3 ] || { echo "$output"; false; }
  [[ "$output" == *"BACKLOG.md"* ]]; [[ "$output" == *"$wt"* ]]
  refute git -C "$PROJECT" rev-parse -q --verify MERGE_HEAD
  assert_untouched
  refute git -C "$wt" merge main
  printf 'a\n' > "$wt/$f"; git -C "$wt" commit -qam resolve
  run dk-chore-close chore-frontend-1
  [ "$status" -eq 0 ] || { echo "$output"; false; }
  [ -f "$PROJECT/x.txt" ]; [ ! -d "$wt" ]
}

@test "clearchore AC5: 主樹未 commit 改動會被覆蓋 → exit 1、不當成衝突、什麼都留著" {
  main_commit y.txt base
  code_chore
  echo chore > "$wt/y.txt"; git -C "$wt" commit -qam y
  echo dirty > "$PROJECT/y.txt"
  run dk-chore-close chore-frontend-1
  [ "$status" -eq 1 ] || { echo "$output"; false; }
  [[ "$output" == *"未 commit"* ]]; [[ "$output" != *"衝突"* ]]
  [ "$(cat "$PROJECT/y.txt")" = dirty ]
  assert_untouched
}

@test "clearchore AC5: 主樹有還沒做完的 merge → exit 1、不 abort 別人的 merge" {
  code_chore
  git -C "$PROJECT" checkout -q -b other; main_commit o.txt o; git -C "$PROJECT" checkout -q main
  git -C "$PROJECT" merge -q --no-ff --no-commit other
  run dk-chore-close chore-frontend-1
  [ "$status" -eq 1 ] || { echo "$output"; false; }
  git -C "$PROJECT" rev-parse -q --verify MERGE_HEAD
  assert_untouched
}

@test "clearchore AC5: 真合併與記憶 commit 的 git 鉤子不繼承 merge.lock 的 fd" {
  code_chore
  local h
  for h in post-merge post-commit; do
    printf '#!/usr/bin/env bash\n[ ! -e /proc/$$/fd/7 ] || echo %s >> %s\necho ran-%s >> %s\n' \
      "$h" "$PROJECT/.fd7" "$h" "$PROJECT/.hooks" > "$PROJECT/.git/hooks/$h"
    chmod +x "$PROJECT/.git/hooks/$h"
  done
  run dk-chore-close chore-frontend-1
  [ "$status" -eq 0 ] || { echo "$output"; false; }
  grep -qx ran-post-merge "$PROJECT/.hooks"; grep -qx ran-post-commit "$PROJECT/.hooks"
  [ ! -e "$PROJECT/.fd7" ] || { cat "$PROJECT/.fd7"; false; }
}

@test "clearchore AC5: 測試在 worktree 留下產物 → 下一步與重跑的訊息都叫人清掉、別 commit" {
  code_chore
  set_cmd DK_TEST_CMD 'echo o > artifact.out; exit 1'
  run dk-chore-close chore-frontend-1
  [ "$status" -eq 7 ]; [[ "$output" == *"產物"* ]]
  run dk-chore-close chore-frontend-1
  [ "$status" -eq 1 ]; [[ "$output" == *"uncommitted"* ]]; [[ "$output" == *"產物"* ]]
}

# ── reviewer-a Important 2／Minor 7、8 ────────────────────────────────────────
@test "clearchore AC5: 測試期間分支又有 commit → exit 1、不合併、什麼都留著" {
  code_chore
  set_cmd DK_TEST_CMD 'echo z > z.txt; git add z.txt; git commit -qm late'
  run dk-chore-close chore-frontend-1
  [ "$status" -eq 1 ] || { echo "$output"; false; }
  [[ "$output" == *"新 commit"* ]]
  [ ! -f "$PROJECT/z.txt" ]
  assert_untouched
}

@test "clearchore AC5: 測試期間已追蹤檔被改、沒 commit → exit 1、改動留著" {
  code_chore
  set_cmd DK_TEST_CMD 'echo more >> x.txt'
  run dk-chore-close chore-frontend-1
  [ "$status" -eq 1 ] || { echo "$output"; false; }
  grep -qx more "$wt/x.txt"
  assert_untouched
}

@test "clearchore AC5: 綠燈之後、真合併之前又有 commit → exit 1、不合併" {
  code_chore
  set_cmd DK_TEST_CMD "echo . >> $PROJECT/.runs"
  mkdir -p "$PROJECT/.bin"   # 測試跑完後第一次查主分支時，扮演員工補一個 commit
  cat > "$PROJECT/.bin/git" <<X
#!/usr/bin/env bash
real=$(command -v git)
case "\$*" in *":(exclude)"*)
  if [ -f "$PROJECT/.runs" ] && [ ! -f "$PROJECT/.late" ]; then
    : > "$PROJECT/.late"; echo z > "$wt/z.txt"; "\$real" -C "$wt" add z.txt; "\$real" -C "$wt" commit -qm late
  fi;;
esac
exec "\$real" "\$@"
X
  chmod +x "$PROJECT/.bin/git"
  PATH="$PROJECT/.bin:$PATH" run dk-chore-close chore-frontend-1
  [ "$status" -eq 1 ] || { echo "$output"; false; }
  [ -f "$PROJECT/.late" ]; [ ! -f "$PROJECT/z.txt" ]
  assert_untouched
}

@test "clearchore AC5: 等 merge.lock 的期間檔被改 → exit 1、不測、不合併" {
  command -v flock >/dev/null || skip "no flock"
  code_chore
  set_cmd DK_TEST_CMD "echo . >> $PROJECT/.runs"
  ( flock 9; : > "$PROJECT/.held"; sleep 1; echo more >> "$wt/x.txt" ) 9>"$DK_ROOT/.sessions/merge.lock" >/dev/null 2>&1 3>&- &
  while [ ! -f "$PROJECT/.held" ]; do sleep 0.1; done
  run dk-chore-close chore-frontend-1
  wait
  [ "$status" -eq 1 ] || { echo "$output"; false; }
  [ ! -f "$PROJECT/.runs" ]
  assert_untouched
}

@test "clearchore AC5: 測試多出的未追蹤檔不擋，刪 worktree 前列出檔名" {
  code_chore
  set_cmd DK_TEST_CMD 'echo o > artifact.out; echo p > 產物.txt'
  run dk-chore-close chore-frontend-1
  [ "$status" -eq 0 ] || { echo "$output"; false; }
  [[ "$output" == *"artifact.out"* ]]; [[ "$output" == *"產物.txt"* ]]
  [ -f "$PROJECT/x.txt" ]; [ ! -d "$wt" ]
}

@test "clearchore AC5: 主樹做到一半的 merge／cherry-pick／revert／未解檔 → 跑測試前就 exit 1，不當成雜務衝突" {
  code_chore
  set_cmd DK_TEST_CMD "echo . >> $PROJECT/.runs"
  local k
  for k in merge cherry-pick revert unmerged; do
    busy_main "$k"
    run dk-chore-close chore-frontend-1
    [ "$status" -eq 1 ] || { echo "$k: $status $output"; false; }
    [[ "$output" == *"主樹"* ]]; [[ "$output" != *"merge conflict"* ]]
    [ ! -f "$PROJECT/.runs" ] || { echo "$k: 測試跑了"; false; }
    [ -n "$(git -C "$PROJECT" status --porcelain --untracked-files=no -- c.txt)" ]   # 主樹的半成品原樣
    assert_untouched
    git -C "$PROJECT" reset -q --hard; git -C "$PROJECT" branch -q -D other 2>/dev/null || true
    git -C "$PROJECT" rm -q c.txt; git -C "$PROJECT" commit -q -m "drop c.txt"
  done
}

# ── reviewer-a Important 3、4／Minor 10–13 ────────────────────────────────────
@test "clearchore AC5: 依賴鉤子期間已追蹤檔被改 → exit 1、列檔名、不測不合併、改動留著" {
  code_chore
  set_cmd DK_SETUP_CMD 'echo more >> x.txt'
  set_cmd DK_TEST_CMD "echo . >> $PROJECT/.runs; grep -qx more x.txt"   # 靠沒 commit 的那一行才會綠
  run dk-chore-close chore-frontend-1
  [ "$status" -eq 1 ] || { echo "$output"; false; }
  [[ "$output" == *"x.txt"* ]]; [[ "$output" == *"還原"* ]]; [[ "$output" == *"--skip-tests"* ]]
  [ ! -f "$PROJECT/.runs" ]
  grep -qx more "$wt/x.txt"
  assert_untouched
}

@test "clearchore AC5: DK_TEST_CMD 空、依賴鉤子改到已追蹤檔 → 一樣 exit 1" {
  code_chore
  set_cmd DK_SETUP_CMD 'echo more >> x.txt'
  run dk-chore-close chore-frontend-1
  [ "$status" -eq 1 ] || { echo "$output"; false; }
  [[ "$output" == *"x.txt"* ]]
  grep -qx more "$wt/x.txt"
  assert_untouched
}

@test "clearchore AC5: 重接主分支的當下已追蹤檔被改 → exit 1、不拿改過的內容再測" {
  code_chore
  set_cmd DK_TEST_CMD "echo . >> $PROJECT/.runs
if [ ! -f $PROJECT/m.txt ]; then echo n > $PROJECT/m.txt; git -C $PROJECT add m.txt; git -C $PROJECT commit -q -m adv; fi"
  # 重接的 merge 一完成就改檔，扮演員工在兩次測試之間動手
  printf '#!/usr/bin/env bash\n[ ! -f m.txt ] || [ ! -f x.txt ] || [ "$PWD" != "%s" ] || echo more >> x.txt\n' "$wt" > "$PROJECT/.git/hooks/post-merge"
  chmod +x "$PROJECT/.git/hooks/post-merge"
  run dk-chore-close chore-frontend-1
  [ "$status" -eq 1 ] || { echo "$output"; false; }
  [ "$(runs)" = 1 ]
  grep -qx more "$wt/x.txt"
  assert_untouched
}

@test "clearchore AC5: 測試自己改到已追蹤檔 → 訊息列檔名、叫人先還原" {
  code_chore
  set_cmd DK_TEST_CMD 'echo more >> x.txt'
  run dk-chore-close chore-frontend-1
  [ "$status" -eq 1 ] || { echo "$output"; false; }
  [[ "$output" == *"x.txt"* ]]; [[ "$output" == *"還原"* ]]; [[ "$output" == *"--skip-tests"* ]]
  assert_untouched
}

@test "clearchore AC5: 主樹是 detached HEAD → 跑測試前就 exit 1、什麼都留著；切回分支可重跑" {
  code_chore
  set_cmd DK_TEST_CMD "echo . >> $PROJECT/.runs"
  git -C "$PROJECT" checkout -q --detach
  run dk-chore-close chore-frontend-1
  [ "$status" -eq 1 ] || { echo "$output"; false; }
  [[ "$output" == *"detached HEAD"* ]]
  [ ! -f "$PROJECT/.runs" ]
  assert_untouched
  git -C "$PROJECT" checkout -q main
  run dk-chore-close chore-frontend-1
  [ "$status" -eq 0 ] || { echo "$output"; false; }
  [ -f "$PROJECT/x.txt" ]
}

@test "clearchore AC5: 接主分支失敗但不是衝突（未追蹤檔擋著）→ exit 1、不說成衝突、檔留著" {
  code_chore
  main_commit m.txt new
  mkdir -p "$PROJECT/.bin"   # 開頭的檢查會擋未追蹤檔，所以在接主分支前一刻才放進去
  cat > "$PROJECT/.bin/git" <<X
#!/usr/bin/env bash
case "\$*" in *":(exclude)"*) echo mine > "$wt/m.txt";; esac
exec $(command -v git) "\$@"
X
  chmod +x "$PROJECT/.bin/git"
  PATH="$PROJECT/.bin:$PATH" run dk-chore-close chore-frontend-1
  [ "$status" -eq 1 ] || { echo "$output"; false; }
  [[ "$output" == *"m.txt"* ]]; [[ "$output" != *"衝突"* ]]
  [ "$(cat "$wt/m.txt")" = mine ]
  assert_untouched
}

@test "clearchore AC5: 員工換到別的分支 commit → exit 1、不記 done" {
  dk-chore frontend "fix" --code >/dev/null
  wt="$PROJECT/.worktrees/chore-fix"
  git -C "$wt" checkout -q -b elsewhere
  echo x > "$wt/x.txt"; git -C "$wt" add x.txt; git -C "$wt" commit -q -m fix
  done_msg chore-frontend-1 "fix done"
  run dk-chore-close chore-frontend-1
  [ "$status" -eq 1 ] || { echo "$output"; false; }
  [[ "$output" == *"chore/fix"* ]]
  assert_untouched
}

@test "clearchore AC5: 未追蹤檔很多 → 只列前 20 個加總數" {
  code_chore
  set_cmd DK_TEST_CMD 'for i in $(seq 101 125); do echo o > "art$i.out"; done'
  run dk-chore-close chore-frontend-1
  [ "$status" -eq 0 ] || { echo "$output"; false; }
  [[ "$output" == *"art120.out"* ]]; [[ "$output" != *"art121.out"* ]]; [[ "$output" == *"25 個"* ]]
  [ -f "$PROJECT/x.txt" ]; [ ! -d "$wt" ]
}

@test "wsrepo AC10: 多 repo 的 --code 沒給 --repo → exit 1 說明，什麼都不開" {
  setup_multirepo
  run dk-chore frontend "fix" --code
  [ "$status" -eq 1 ] || { echo "$output"; false; }
  [[ "$output" == *"--repo"* ]]; [[ "$output" == *"api"* ]]
  [ ! -e "$PROJECT/.worktrees/chore-fix" ]; [ -z "$(chore_files)" ]
  refute_grep -q '^pane split' "$HERDR_STUB_LOG"
}

@test "wsrepo AC10: --repo 不認得、非 --code、單 repo 給 --repo → exit 1" {
  run dk-chore frontend "fix" --code --repo api
  [ "$status" -eq 1 ]; [[ "$output" == *"單 repo"* ]]
  setup_multirepo
  run dk-chore frontend "fix" --code --repo nope
  [ "$status" -eq 1 ]; [[ "$output" == *"nope"* ]]; [[ "$output" == *"shared"* ]]
  run dk-chore frontend "fix" --repo api
  [ "$status" -eq 1 ]; [[ "$output" == *"--code"* ]]
  run dk-chore frontend "fix" --code --repo
  [ "$status" -eq 1 ]; [[ "$output" == *"--repo"* ]]
  [ -z "$(chore_files)" ]
}

@test "wsrepo AC10: --repo api 在 api 開分支與 worktree，記錄檔寫 repo=api" {
  setup_multirepo
  run dk-chore frontend "fix" --code --repo api
  [ "$status" -eq 0 ] || { echo "$output"; false; }
  wt="$PROJECT/.worktrees/chore-fix"
  grep -qx "worktree $wt" <<< "$(git -C "$REPO_API" worktree list --porcelain)"
  [ "$(git -C "$wt" rev-parse --abbrev-ref HEAD)" = chore/fix ]
  refute git -C "$PROJECT" rev-parse --verify -q chore/fix
  grep -qx 'repo=api' "$DK_ROOT/.sessions/chores/chore-frontend-1"
  [[ "$(grep '^agent prompt chore-frontend-1 ' "$HERDR_STUB_LOG")" == *"repo api"* ]]
}

@test "wsrepo AC10: 多 repo 的非程式雜務、單 repo 的程式雜務都不寫 repo=" {
  dk-chore frontend "one" --code >/dev/null
  setup_multirepo
  run dk-chore frontend "two"
  [ "$status" -eq 0 ] || { echo "$output"; false; }
  refute_grep -q '^repo=' "$DK_ROOT/.sessions/chores/chore-frontend-1" "$DK_ROOT/.sessions/chores/chore-frontend-2"
}

@test "wsrepo AC10: api 雜務結案用 api 的依賴鉤子與測試指令，合進 api、不動主 repo" {
  setup_multirepo
  set_cmd DK_TEST_CMD "echo main >> $PROJECT/.runs; exit 1"
  set_cmd DK_SETUP_CMD "echo mainsetup >> $PROJECT/.runs; exit 1"
  set_cmd DK_SETUP_CMD_api "echo \"setup \$(pwd)\" >> $PROJECT/.runs"
  set_cmd DK_TEST_CMD_api "echo \"test \$(pwd)\" >> $PROJECT/.runs"
  api_chore
  run dk-chore-close chore-frontend-1
  [ "$status" -eq 0 ] || { echo "$output"; false; }
  [ "$(cat "$PROJECT/.runs")" = "setup $wt"$'\n'"test $wt" ]
  [ -f "$REPO_API/x.txt" ]; [ ! -f "$PROJECT/x.txt" ]; [ ! -d "$wt" ]
  grep -qx 'chore: fix' <<< "$(git -C "$REPO_API" log --format=%s -3)"
  refute git -C "$REPO_API" rev-parse --verify -q chore/fix
  sha=$(git -C "$REPO_API" rev-parse --short HEAD)
  grep -qF "| fix | chore | done | merged $sha（repo api） |" "$DK_ROOT/tasks/INDEX.md"
  grep -q '^dkbo memory: chore ' <<< "$(git -C "$PROJECT" log -1 --format=%s)"
}

@test "wsrepo AC10: api 的主分支有新 commit → 先接進雜務分支再測" {
  setup_multirepo
  api_chore
  api_commit m.txt new
  set_cmd DK_TEST_CMD_api "[ -f m.txt ] && [ -f x.txt ] && echo . >> $PROJECT/.runs"
  run dk-chore-close chore-frontend-1
  [ "$status" -eq 0 ] || { echo "$output"; false; }
  [ "$(runs)" = 1 ]; [ -f "$REPO_API/x.txt" ]
}

@test "wsrepo AC10: api 測試紅 → exit 7；接入衝突 → exit 3；都不合併、什麼都留著" {
  setup_multirepo
  api_chore
  set_cmd DK_TEST_CMD_api 'exit 1'
  run dk-chore-close chore-frontend-1
  [ "$status" -eq 7 ] || { echo "$output"; false; }
  assert_api_untouched
  echo other > "$REPO_API/x.txt"; git -C "$REPO_API" add x.txt; git -C "$REPO_API" commit -q -m clash
  run dk-chore-close chore-frontend-1
  [ "$status" -eq 3 ] || { echo "$output"; false; }
  [[ "$output" == *"x.txt"* ]]; [ "$(cat "$REPO_API/x.txt")" = other ]
  [ -d "$wt" ]
}

@test "wsrepo AC10: repo 沒有自己的測試指令 → 警告點名鍵、不借主 repo 的" {
  setup_multirepo
  set_cmd DK_TEST_CMD 'exit 1'
  dk-chore frontend "fix" --code --repo shared >/dev/null
  wt="$PROJECT/.worktrees/chore-fix"
  echo x > "$wt/x.txt"; git -C "$wt" add x.txt; git -C "$wt" commit -q -m fix
  done_msg chore-frontend-1 "ok"
  run dk-chore-close chore-frontend-1
  [ "$status" -eq 0 ] || { echo "$output"; false; }
  [[ "$output" == *"DK_TEST_CMD_shared 是空的"* ]]; [ -f "$REPO_SHARED/x.txt" ]
}

@test "wsrepo AC10: --repo main 用 DK_TEST_CMD、合進主 repo" {
  setup_multirepo
  set_cmd DK_TEST_CMD "echo . >> $PROJECT/.runs"
  set_cmd DK_TEST_CMD_api 'exit 1'
  dk-chore frontend "fix" --code --repo main >/dev/null
  wt="$PROJECT/.worktrees/chore-fix"
  echo x > "$wt/x.txt"; git -C "$wt" add x.txt; git -C "$wt" commit -q -m fix
  done_msg chore-frontend-1 "ok"
  run dk-chore-close chore-frontend-1
  [ "$status" -eq 0 ] || { echo "$output"; false; }
  [ "$(runs)" = 1 ]; [ -f "$PROJECT/x.txt" ]; [ ! -f "$REPO_API/x.txt" ]
}

@test "wsrepo AC10: api 主工作樹做到一半的 merge → exit 1 點名 repo、不動它" {
  setup_multirepo
  api_chore
  git -C "$REPO_API" checkout -q -b other; api_commit o.txt o; git -C "$REPO_API" checkout -q main
  git -C "$REPO_API" merge -q --no-ff --no-commit other
  run dk-chore-close chore-frontend-1
  [ "$status" -eq 1 ] || { echo "$output"; false; }
  [[ "$output" == *"repo api"* ]]
  git -C "$REPO_API" rev-parse -q --verify MERGE_HEAD
  assert_api_untouched
}

@test "wsrepo AC10: 記錄的 repo 不在 DK_REPOS 了 → exit 1、什麼都不動；--abandon 在 api 刪 worktree 與分支" {
  setup_multirepo
  api_chore
  cp "$DK_ROOT/settings.env" "$PROJECT/.settings.bak"
  sed -i 's/^DK_REPOS=.*/DK_REPOS=""/' "$DK_ROOT/settings.env"
  run dk-chore-close chore-frontend-1
  [ "$status" -eq 1 ] || { echo "$output"; false; }
  [[ "$output" == *"api"* ]]; [[ "$output" == *"DK_REPOS"* ]]
  assert_api_untouched
  cp "$PROJECT/.settings.bak" "$DK_ROOT/settings.env"
  run dk-chore-close chore-frontend-1 --abandon
  [ "$status" -eq 0 ] || { echo "$output"; false; }
  [ ! -d "$wt" ]; [ ! -f "$REPO_API/x.txt" ]
  refute git -C "$REPO_API" rev-parse --verify -q chore/fix
}

@test "wsrepo AC10: 專案路徑經過 symlink，--repo main 仍排除任務記憶、不接主分支" {
  setup_multirepo
  ln -s "$PROJECT" "$PROJECT-shared/link"
  export DK_ROOT="$PROJECT-shared/link/.dkbo"
  "$DK_ROOT/bin/dk-chore" frontend "fix" --code --repo main >/dev/null
  wt="$PROJECT/.worktrees/chore-fix"
  echo x > "$wt/x.txt"; git -C "$wt" add x.txt; git -C "$wt" commit -q -m fix
  done_msg chore-frontend-1 "ok"
  main_commit .dkbo/decisions.md d
  run "$DK_ROOT/bin/dk-chore-close" chore-frontend-1
  [ "$status" -eq 0 ] || { echo "$output"; false; }
  [ "$(git -C "$PROJECT" rev-list --merges --count main)" = 1 ]   # 只有雜務合併那一個
}

@test "wsrepo AC10: api 主工作樹有會被覆蓋的未 commit 改動 → 訊息點名 repo api" {
  setup_multirepo
  api_commit y.txt base
  api_chore
  echo chore > "$wt/y.txt"; git -C "$wt" commit -qam y
  echo dirty > "$REPO_API/y.txt"
  run dk-chore-close chore-frontend-1
  [ "$status" -eq 1 ] || { echo "$output"; false; }
  [[ "$output" == *"repo api"* ]]; [[ "$output" == *"$REPO_API"* ]]; [[ "$output" == *"未 commit"* ]]
  [ "$(cat "$REPO_API/y.txt")" = dirty ]
  assert_api_untouched
}

@test "wsrepo AC10: 兩個 repo 撞到同一個雜務 worktree → 清理指令指向擁有它的 repo" {
  setup_multirepo
  dk-chore frontend "fix" --code --repo api >/dev/null
  wt="$PROJECT/.worktrees/chore-fix"
  run dk-chore frontend "fix" --code --repo shared
  [ "$status" -eq 1 ] || { echo "$output"; false; }
  [[ "$output" == *"repo api"* ]]
  [[ "$output" == *"git -C $REPO_API worktree remove $wt"* ]]
  [[ "$output" == *"git -C $REPO_API branch -D chore/fix"* ]]
  [[ "$output" != *"$REPO_SHARED"* ]]
  [ -d "$wt" ]
}
@test "hostlocal: 程式雜務合併前不認本機換過的測試指令" {
  code_chore; set_cmd DK_TEST_CMD false; echo 'DK_TEST_CMD="true"' > "$DK_ROOT/settings.local.env"
  run dk-chore-close chore-frontend-1; [ "$status" -eq 7 ]; assert_untouched
}
@test "tier: 程式雜務碰到危險類別 → exit 1、不測不合併，pane、worktree、分支都留著，說明改開任務" {
  risky_chore; set_cmd DK_TEST_CMD "echo . >> $PROJECT/.runs"
  run dk-chore-close chore-frontend-1; [ "$status" -eq 1 ] || { echo "$output"; false; }
  [[ "$output" == *"併發與鎖（run.sh）"* && "$output" == *"改開任務"* ]]; [ ! -f "$PROJECT/.runs" ]; assert_untouched
}
@test "tier: 專案的 DK_RISK_PATHS 也擋；行數多但沒碰危險類別照常合併" {
  code_chore; seq 500 > "$wt/big.ts"; git -C "$wt" add big.ts; git -C "$wt" commit -q -m big
  echo 'DK_RISK_PATHS="x.txt"' >> "$DK_ROOT/settings.env"; run dk-chore-close chore-frontend-1; [ "$status" -eq 1 ]; assert_untouched
  echo 'DK_RISK_PATHS=""' >> "$DK_ROOT/settings.env"; run dk-chore-close chore-frontend-1; [ "$status" -eq 0 ] || { echo "$output"; false; }
}
@test "tier: --allow-risk 放行並把類別與原話寫進關閉行與 INDEX；空的、缺值、配 --abandon、非程式雜務都拒絕" {
  risky_chore
  for a in "--allow-risk" "--allow-risk --skip-tests" "--abandon --allow-risk x"; do run dk-chore-close chore-frontend-1 $a; [ "$status" -eq 1 ]; done
  run dk-chore-close chore-frontend-1 --allow-risk " "; [ "$status" -eq 1 ]; assert_untouched
  run dk-chore-close chore-frontend-1 --allow-risk '合了吧 | 我看過'; [ "$status" -eq 0 ] || { echo "$output"; false; }
  [ -f "$PROJECT/run.sh" ]; grep -qF '放行危險類別 併發與鎖（run.sh）：合了吧 | 我看過' "$(chore_files)"; grep -qF '合了吧 ／ 我看過' "$DK_ROOT/tasks/INDEX.md"
  dk-chore frontend "翻譯" >/dev/null; run dk-chore-close "$(ls "$DK_ROOT/.sessions/chores" | head -1)" --allow-risk x; [ "$status" -eq 1 ]
}
@test "tier: 沒碰到危險類別時帶 --allow-risk 照常合併、不留放行紀錄；主分支接進來的危險改動不算雜務的" {
  code_chore; main_commit lock.sh "flock 9"
  run dk-chore-close chore-frontend-1 --allow-risk "好"; [ "$status" -eq 0 ] || { echo "$output"; false; }
  refute_grep '放行危險類別' "$(chore_files)"
}
@test "tier: 測試期間員工補了危險的 commit → 不合併" {
  code_chore; set_cmd DK_TEST_CMD "[ -f run.sh ] || { echo 'flock 9' > run.sh; git add run.sh; git commit -q -m sneak; }"
  run dk-chore-close chore-frontend-1; [ "$status" -eq 1 ]; run dk-chore-close chore-frontend-1; [ "$status" -eq 1 ]; [[ "$output" == *"併發與鎖"* ]]; assert_untouched
}
@test "tier: 雜務的等級判不出來 → 當危險處理、不合併" {
  code_chore; mkdir -p "$PROJECT/.bin"
  printf '#!/usr/bin/env bash\ncase "$*" in *--numstat*) exit 128;; esac\nexec %s "$@"\n' "$(command -v git)" > "$PROJECT/.bin/git"; chmod +x "$PROJECT/.bin/git"
  PATH="$PROJECT/.bin:$PATH" run dk-chore-close chore-frontend-1; [ "$status" -eq 1 ]; [[ "$output" == *"判不出來"* ]]; assert_untouched
}

@test "同一台 herdr 上別的專案占用的編號會跳過（含審查員名）；別的名字不影響" {
  echo '{"result":{"agents":[{"name":"chore-backend-1"},{"name":"chore-it-2-rv"},{"name":"leader-x-3"},{"agent":"claude"}]}}' > "$HERDR_STUB_RESPONSES/agent_list.json"
  run dk-chore it "hello"; [ "$status" -eq 0 ]
  [ -e "$DK_ROOT/.sessions/chores/chore-it-3" ]
}
