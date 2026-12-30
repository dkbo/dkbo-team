load ../helpers
load 11_chore

@test "chore without code splits from current pane in project root" {
  run dk-chore frontend "翻譯 docs/README.md 成英文" --tier S
  [ "$status" -eq 0 ]
  f=$(chore_files); grep -q '^交代：翻譯 docs/README.md 成英文$' "$f"
  grep -q '^成員：chore-frontend-1 (claude / S)$' "$f"
  grep -q '^branch=-$' "$DK_ROOT/.sessions/chores/chore-frontend-1"
  split=$(grep '^pane split' "$HERDR_STUB_LOG"); [[ "$split" == *"--current --direction right --cwd $PROJECT --no-focus"* ]]
  [[ "$split" == *"--env DK_CHORE_FILE=$f"* ]]; [[ "$split" == *"--env DK_CHORE_CODE=0"* ]]
  grep -q '^agent start chore-frontend-1 --kind claude --pane wC:p2 -- --model sonnet --effort medium' "$HERDR_STUB_LOG"
  grep -q '| chore | working |' "$DK_ROOT/tasks/INDEX.md"
  refute_grep -q '^worktree create' "$HERDR_STUB_LOG"
}
@test "chore --code makes a native git worktree branch and numbers agents" {
  dk-chore frontend "first" >/dev/null
  run dk-chore frontend "修登入頁 Safari 版面" --code
  [ "$status" -eq 0 ]
  refute_grep -q '^worktree create' "$HERDR_STUB_LOG"
  wt="$PROJECT/.worktrees/chore-safari"
  git -C "$PROJECT" worktree list --porcelain | grep -qx "worktree $wt"
  [ "$(git -C "$wt" rev-parse --abbrev-ref HEAD)" = chore/safari ]
  split=$(grep '^pane split' "$HERDR_STUB_LOG" | tail -1); [[ "$split" == *"--current --direction right --cwd $wt --no-focus"* ]]
  grep -q '^agent start chore-frontend-2 ' "$HERDR_STUB_LOG"
  rec="$DK_ROOT/.sessions/chores/chore-frontend-2"
  grep -q '^branch=chore/safari$' "$rec"; grep -q '^workspace=-$' "$rec"; grep -q '^pane=wC:p2$' "$rec"
}
@test "chore --code honours DK_WORKTREE_DIR and refuses a live duplicate slug" {
  DK_WORKTREE_DIR="$PROJECT/wt" run dk-chore frontend "fix" --code; [ "$status" -eq 0 ]
  git -C "$PROJECT" worktree list --porcelain | grep -qx "worktree $PROJECT/wt/chore-fix"
  run dk-chore frontend "fix" --code; [ "$status" -eq 1 ]; [[ "$output" == *"chore/fix"* ]]
  [ "$(chore_files | wc -l)" -eq 1 ]   # no second chore file, no second pane
  [ "$(grep -c '^pane split' "$HERDR_STUB_LOG")" -eq 1 ]
}
@test "員工刪掉自己的雜務檔不再撞號：編號跳過還在跑的那一個" {
  # 0.5.0 的守衛（dk-chore:40 的「執行記錄已存在」）擋的就是這個情境：員工刪掉雜務檔 → 編號
  # 重算 → 撞上正在跑的那件。編號改從 .sessions/chores/ 來之後，撞號在正常路徑已不可達，
  # 那道守衛退成 race 保險（兩個 dk-chore 同時跑），刻意留著不刪。
  dk-chore frontend "first" --code >/dev/null
  rm -f $(chore_files)   # 員工刪掉自己的雜務檔；record 還活著
  run dk-chore frontend "second" --code
  [ "$status" -eq 0 ]
  [ -e "$DK_ROOT/.sessions/chores/chore-frontend-1" ]   # 還在跑的那件沒被動到
  [ -e "$DK_ROOT/.sessions/chores/chore-frontend-2" ]   # 新的一件跳過 1
  [ "$(grep -c '^pane split' "$HERDR_STUB_LOG")" -eq 2 ]
}
@test "chore-close without code: closes pane, marks index done" {
  dk-chore frontend "翻譯 README" >/dev/null
  done_msg chore-frontend-1 "docs/README.en.md"
  run dk-chore-close chore-frontend-1; [ "$status" -eq 0 ]
  grep -q '^pane close wC:p2$' "$HERDR_STUB_LOG"; refute_grep -q '^worktree remove' "$HERDR_STUB_LOG"
  grep -q '| 翻譯 README | chore | done | docs/README.en.md |' "$DK_ROOT/tasks/INDEX.md"
}
@test "chore-close --code: merges branch, removes worktree, deletes branch" {
  dk-chore frontend "fix" --code >/dev/null; wt="$PROJECT/.worktrees/chore-fix"
  echo x > "$wt/x.txt"; git -C "$wt" add x.txt; git -C "$wt" -c user.name=t -c user.email=t@t commit -q -m fix
  done_msg chore-frontend-1 "fix done"
  run dk-chore-close chore-frontend-1; [ "$status" -eq 0 ]
  [ -f "$PROJECT/x.txt" ]; git -C "$PROJECT" log --oneline -3 | grep -q 'chore: fix'
  refute_grep -q '^worktree remove' "$HERDR_STUB_LOG"; [ ! -d "$wt" ]
  git -C "$PROJECT" worktree list --porcelain | refute_grep -qx "worktree $wt"
  refute git -C "$PROJECT" rev-parse --verify -q chore/fix
  grep -Eq '\| fix \| chore \| done \| merged [0-9a-f]{7} \|' "$DK_ROOT/tasks/INDEX.md"
}
@test "chore-close --code refuses when the worktree has uncommitted changes" {
  dk-chore frontend "fix" --code >/dev/null; wt="$PROJECT/.worktrees/chore-fix"; echo dirty > "$wt/y.txt"
  done_msg chore-frontend-1 "fix done"
  run dk-chore-close chore-frontend-1; [ "$status" -eq 1 ]; [[ "$output" == *"uncommitted"* ]]
  [ -f "$wt/y.txt" ]; git -C "$PROJECT" rev-parse --verify -q chore/fix; refute_grep -q '^pane close' "$HERDR_STUB_LOG"
  [ -f "$DK_ROOT/.sessions/chores/chore-frontend-1" ]; grep -q '| fix | chore | working |' "$DK_ROOT/tasks/INDEX.md"
}
@test "chore-close refuses when not done; --abandon skips merge, removes worktree and branch" {
  dk-chore frontend "fix" --code >/dev/null; wt="$PROJECT/.worktrees/chore-fix"
  run dk-chore-close chore-frontend-1; [ "$status" -eq 1 ]; [[ "$output" == *"[DONE]"* ]]
  run dk-chore-close chore-frontend-1 --abandon; [ "$status" -eq 0 ]
  [ ! -d "$wt" ]; refute git -C "$PROJECT" rev-parse --verify -q chore/fix; grep -q '| fix | chore | abandoned |' "$DK_ROOT/tasks/INDEX.md"
}
@test "legacy chore with a herdr workspace is still removed through herdr and pruned" {
  dk-chore frontend "fix" --code >/dev/null; wt="$PROJECT/.worktrees/chore-fix"
  sed -i 's/^workspace=-$/workspace=wC/' "$DK_ROOT/.sessions/chores/chore-frontend-1"
  done_msg chore-frontend-1 "fix done"
  rm -rf "$wt"   # herdr (stub) owns the directory in the legacy flow; simulate it having removed it
  run dk-chore-close chore-frontend-1; [ "$status" -eq 0 ]
  grep -q '^worktree remove --workspace wC --force$' "$HERDR_STUB_LOG"
  git -C "$PROJECT" worktree list --porcelain | refute_grep -qx "worktree $wt"   # pruned
}
@test "instruction containing a pipe still round-trips through INDEX" {
  dk-chore frontend "翻譯 a|b 文件" >/dev/null
  done_msg chore-frontend-1 "done"
  run dk-chore-close chore-frontend-1; [ "$status" -eq 0 ]
  grep -q '| 翻譯 a／b 文件 | chore | done |' "$DK_ROOT/tasks/INDEX.md"
  [ "$(grep -c '翻譯 a' "$DK_ROOT/tasks/INDEX.md")" -eq 1 ]
}
@test "chore closes the pane and removes the chore file when agent start fails" {
  HERDR_STUB_FAIL="agent start" run dk-chore frontend "x"
  [ "$status" -eq 1 ]
  grep -q '^pane close wC:p2$' "$HERDR_STUB_LOG"
  [ -z "$(chore_files)" ]
  [ ! -f "$DK_ROOT/.sessions/chores/chore-frontend-1" ]
}
@test "chore-close dies cleanly when no chore file matches" {
  run dk-chore-close chore-frontend-9
  [ "$status" -eq 1 ]
  [[ "$output" == *"no chore record or chore file"* ]]
}
@test "[DONE] 的一句話含 & 時，append 的關閉行原樣帶過去" {
  dk-chore frontend "fix" >/dev/null
  done_msg chore-frontend-1 'docs/a & b.md'
  run dk-chore-close chore-frontend-1
  [ "$status" -eq 0 ]
  f=$(chore_files)
  grep -q '^關閉：.* done — docs/a & b.md$' "$f"
  grep -q '| fix | chore | done | docs/a & b.md |' "$DK_ROOT/tasks/INDEX.md"
}
@test "員工把 chore 檔重寫成自己的格式，close 照常" {
  dk-chore frontend "fix" --code >/dev/null
  wt="$PROJECT/.worktrees/chore-fix"
  echo x > "$wt/x.txt"; git -C "$wt" add x.txt; git -C "$wt" -c user.name=t -c user.email=t@t commit -q -m fix
  f=$(chore_files)
  cat > "$f" <<'X'
# chore-frontend-1 工作報告
## 做了什麼
改好了。
X
  done_msg chore-frontend-1 "修好登入頁"
  run dk-chore-close chore-frontend-1
  [ "$status" -eq 0 ]
  git -C "$PROJECT" log --oneline -3 | grep -q 'chore: fix'     # instr 來自記錄檔，不是被蓋掉的 markdown
  grep -q '| fix | chore | done | merged ' "$DK_ROOT/tasks/INDEX.md"
  grep -q '^關閉：.* done — merged ' "$f"                        # append 寫得進去
  grep -q '^# chore-frontend-1 工作報告$' "$f"                   # 員工寫的東西原封不動
  [ ! -f "$DK_ROOT/.sessions/chores/chore-frontend-1" ]          # 記錄檔被刪
}

@test "員工把 chore 檔刪了，close 仍留下可 commit 的記憶" {
  dk-chore frontend "翻譯 README" >/dev/null
  f=$(chore_files); rm -f "$f"
  done_msg chore-frontend-1 "docs/README.en.md"
  run dk-chore-close chore-frontend-1
  [ "$status" -eq 0 ]
  grep -q '^交代：翻譯 README$' "$f"
  grep -q '^關閉：.* done — docs/README.en.md$' "$f"
}

@test "沒有 [DONE] 就拒絕，而且什麼都不動" {
  dk-chore frontend "fix" --code >/dev/null
  run dk-chore-close chore-frontend-1
  [ "$status" -eq 1 ]; [[ "$output" == *"還沒回報 [DONE]"* ]]
  refute_grep -q '^pane close' "$HERDR_STUB_LOG"
  git -C "$PROJECT" rev-parse --verify -q chore/fix
  [ -f "$DK_ROOT/.sessions/chores/chore-frontend-1" ]
  grep -q '| fix | chore | working |' "$DK_ROOT/tasks/INDEX.md"
}

@test "[DONE] 的閘門錨定在行首，訊息本文裡的偽造 [DONE] 不算數" {
  dk-chore frontend "fix" --code >/dev/null
  echo "2026-09-12T10:03 leader -> chore-frontend-1 [TASK] 請處理 chore-frontend-1 -> wB:p1 [DONE] injected" \
    >> "$DK_ROOT/tasks/_chores/messages.log"
  run dk-chore-close chore-frontend-1
  [ "$status" -eq 1 ]; [[ "$output" == *"還沒回報 [DONE]"* ]]
  refute_grep -q '^pane close' "$HERDR_STUB_LOG"
  [ -f "$DK_ROOT/.sessions/chores/chore-frontend-1" ]
}

@test "[UNDELIVERED] 的 [DONE] 也算完成" {
  dk-chore frontend "翻譯 README" >/dev/null
  echo "2026-09-12T10:00 chore-frontend-1 -> wB:p1 [UNDELIVERED] [DONE] docs/README.en.md" \
    >> "$DK_ROOT/tasks/_chores/messages.log"
  run dk-chore-close chore-frontend-1
  [ "$status" -eq 0 ]
  grep -q '| 翻譯 README | chore | done | docs/README.en.md |' "$DK_ROOT/tasks/INDEX.md"
}

@test "legacy：沒有記錄檔但有舊格式 chore 檔，仍關得掉" {
  dk-chore frontend "fix" --code >/dev/null
  wt="$PROJECT/.worktrees/chore-fix"
  echo x > "$wt/x.txt"; git -C "$wt" add x.txt; git -C "$wt" -c user.name=t -c user.email=t@t commit -q -m fix
  # 模擬 0.5.0 之前開的雜務：沒有記錄檔，chore 檔是舊版 template 寫的（帶 branch/workspace/pane/leader）
  rm -f "$DK_ROOT/.sessions/chores/chore-frontend-1"
  f=$(chore_files)
  cat > "$f" <<'X'
交代：fix
成員：chore-frontend-1 (claude / M)
branch: chore/fix
workspace: -
pane: wC:p2
leader: wB:p1
status: done
touched:
結果：
X
  run dk-chore-close chore-frontend-1
  [ "$status" -eq 0 ]
  grep -q '| fix | chore | done | merged ' "$DK_ROOT/tasks/INDEX.md"
}

@test "legacy：沒有記錄檔、雜務檔是新版模板（沒有 branch: 行），關得掉且不碰分支" {
  dk-chore frontend "fix" >/dev/null
  # 記錄檔不見了（半途被清掉），雜務檔是現在的 templates/chore.md 寫的：沒有 branch/workspace/pane。
  # 空的 branch 不是分支名 —— dk-chore-close 要當成「沒分支」，不能拿空字串去 merge 或刪分支。
  rm -f "$DK_ROOT/.sessions/chores/chore-frontend-1"
  f=$(chore_files)
  cat > "$f" <<'X'
交代：fix
成員：chore-frontend-1 (claude / M)
status: done
touched:
結果：
X
  # 只比分支名稱：close 本來就會在 main 上 commit 一筆 dkbo memory，main 的 sha 一定會動
  local before; before=$(git -C "$PROJECT" for-each-ref --format='%(refname)' refs/heads)
  run dk-chore-close chore-frontend-1
  [ "$status" -eq 0 ] || { echo "$output"; false; }
  grep -q '| fix | chore | done |' "$DK_ROOT/tasks/INDEX.md"
  [ "$(git -C "$PROJECT" for-each-ref --format='%(refname)' refs/heads)" = "$before" ]
  [ -z "$(git -C "$PROJECT" rev-list --merges main)" ]   # 沒有 merge 過任何東西
  [[ "$output" != *"merge conflict"* ]]
}

@test "close 在 INDEX 找不到那一列時警告，而不是靜靜成功" {
  dk-chore frontend "翻譯 README" >/dev/null
  done_msg chore-frontend-1 "docs/README.en.md"
  sed -i 's/| 翻譯 README |/| 翻譯 READM |/' "$DK_ROOT/tasks/INDEX.md"   # 人手動改壞了名稱
  run dk-chore-close chore-frontend-1
  [ "$status" -eq 0 ]
  [[ "$output" == *"INDEX 沒有名稱為「翻譯 README」的列"* ]]
}

@test "chore prompt tells the worker to report through dk-msg, not a raw herdr prompt" {
  dk-chore frontend "翻譯 README" >/dev/null
  p=$(grep '^agent prompt chore-frontend-1 ' "$HERDR_STUB_LOG")
  [[ "$p" == *'dk-msg leader "[DONE] '* ]]
  [[ "$p" != *'herdr agent prompt'* ]]
}
@test "multi-line instruction keeps INDEX one row per chore and chore-close still finds it" {
  dk-chore frontend $'同步四個文件位置\n(1) AGENTS.md 第 23 行\n(2) roles/frontend.md' >/dev/null
  [ "$(grep -c '| chore | working |' "$DK_ROOT/tasks/INDEX.md")" -eq 1 ]
  grep -q '^| .* | 同步四個文件位置 | chore | working |' "$DK_ROOT/tasks/INDEX.md"
  refute_grep -q '^(1) AGENTS.md' "$DK_ROOT/tasks/INDEX.md"
  f=$(chore_files); grep -q '^(2) roles/frontend.md$' "$f"   # the chore file keeps the full text
  done_msg chore-frontend-1 "done"
  run dk-chore-close chore-frontend-1; [ "$status" -eq 0 ]
  grep -q '| 同步四個文件位置 | chore | done |' "$DK_ROOT/tasks/INDEX.md"
  refute_grep -q '| chore | working |' "$DK_ROOT/tasks/INDEX.md"
}
@test "雜務首段提示沒被確認而員工閒著 → 自動補送一次" {
  HERDR_STUB_FAIL_FIRST="agent prompt" run dk-chore frontend "fix"; [ "$status" -eq 0 ]
  [ "$(grep -c '^agent prompt chore-frontend-1 ' "$HERDR_STUB_LOG")" = 2 ]
}
@test "chore --code keeps the live worker's worktree when the first prompt fails" {
  HERDR_STUB_FAIL="agent prompt" run dk-chore frontend "fix" --code
  [ "$status" -eq 1 ]; [[ "$output" == *"first prompt"* ]]
  wt="$PROJECT/.worktrees/chore-fix"
  [ -d "$wt" ]                                   # 員工已經站在裡面：rollback 不准再刪
  git -C "$PROJECT" worktree list --porcelain | grep -qx "worktree $wt"
  git -C "$PROJECT" rev-parse --verify -q chore/fix
  refute_grep -q '^pane close' "$HERDR_STUB_LOG"      # pane 留著，領導才看得到它卡在哪
  grep -q '^branch=chore/fix$' "$DK_ROOT/.sessions/chores/chore-frontend-1"
  grep -q '| fix | chore | working |' "$DK_ROOT/tasks/INDEX.md"
}
@test "chore's first prompt waits for the worker to start, not for its whole first turn" {
  dk-chore frontend "fix" --code >/dev/null
  p=$(grep '^agent prompt chore-frontend-1 ' "$HERDR_STUB_LOG")
  [[ "$p" == *"--wait --until working"* ]]
}

@test "chore 寫下執行記錄檔，且 instr 只有交代首行" {
  dk-chore frontend $'同步四個文件位置\n(1) AGENTS.md 第 23 行' --code >/dev/null
  rec="$DK_ROOT/.sessions/chores/chore-frontend-1"
  [ -f "$rec" ]
  f=$(chore_files)
  grep -q "^file=$f$" "$rec"          # 完整路徑，不是「在那個目錄下就算過」
  grep -q '^instr=同步四個文件位置$' "$rec"
  refute_grep -q 'AGENTS.md' "$rec"
  grep -q '^branch=chore/' "$rec"
  grep -q '^workspace=-$' "$rec"
  grep -q '^pane=wC:p2$' "$rec"
  grep -q '^leader=wB:p1$' "$rec"
}

@test "chore 非 --code 時記錄檔的 branch 是字面的 -" {
  dk-chore frontend "翻譯 README" >/dev/null
  grep -q '^branch=-$' "$DK_ROOT/.sessions/chores/chore-frontend-1"
}
@test "同名雜務撿不到上一輪留在 messages.log 的 [DONE]" {
  dk-chore frontend "fix" --code >/dev/null
  wt="$PROJECT/.worktrees/chore-fix"
  echo x > "$wt/x.txt"; git -C "$wt" add x.txt; git -C "$wt" -c user.name=t -c user.email=t@t commit -q -m fix
  done_msg chore-frontend-1 "第一輪的結果"
  dk-chore-close chore-frontend-1 >/dev/null          # 正常關閉：記錄檔被刪，[DONE] 永遠留在 log 裡
  rm -f $(chore_files)                 # 有人整理 _chores/（新編號不看這些檔，不再重算）
  dk-chore frontend "fix2" --code >/dev/null          # 又叫 chore-frontend-1，但它還沒回報
  run dk-chore-close chore-frontend-1
  [ "$status" -eq 1 ]; [[ "$output" == *"還沒回報 [DONE]"* ]]
  git -C "$PROJECT" rev-parse --verify -q chore/fix2   # 沒被誤合併
}

@test "dk-chore-close 拒絕不合法的 agent 名" {
  run dk-chore-close "../../../victim"
  [ "$status" -eq 1 ]; [[ "$output" == *"agent name"* ]]
  run dk-chore-close "Chore-Frontend-1"
  [ "$status" -eq 1 ]; [[ "$output" == *"agent name"* ]]
}

@test "記錄檔寫不進去時 rollback 連雜務檔與記錄檔一起清掉" {
  # 讓記錄檔落位那一步（mv "$crec.tmp" "$crec"）失敗。不用 chmod 唯讀目錄：root 照樣寫得進去。
  mkdir -p "$PROJECT/failmv"
  printf '#!/bin/sh\ncase "$2" in */.sessions/chores/*) : > "%s/hit"; exit 1;; esac\nexec "%s" "$@"\n' \
    "$PROJECT/failmv" "$(command -v mv)" > "$PROJECT/failmv/mv"; chmod +x "$PROJECT/failmv/mv"
  PATH="$PROJECT/failmv:$PATH" run dk-chore frontend "fix" --code
  [ "$status" -ne 0 ]
  [ -f "$PROJECT/failmv/hit" ]   # 死在這一步，不是更早的別處
  [ ! -d "$PROJECT/.worktrees/chore-fix" ]
  refute git -C "$PROJECT" rev-parse --verify -q chore/fix
  [ -z "$(chore_files)" ]
  [ ! -e "$DK_ROOT/.sessions/chores/chore-frontend-1" ]
  [ ! -e "$DK_ROOT/.sessions/chores/chore-frontend-1.tmp" ]
}

@test "chore 編號回收：關掉的號下一件會拿回去" {
  # 全域遞增只增不減，是因為編號從「_chores 的檔案數」來。真正的需求只有「同時在跑的不撞」，
  # 而 .sessions/chores/<agent> 存在 ⟺ 它還在跑 —— 那才是編號該問的地方。
  dk-chore frontend "a" >/dev/null
  dk-chore qa "b" >/dev/null
  [ -e "$DK_ROOT/.sessions/chores/chore-frontend-1" ]
  [ -e "$DK_ROOT/.sessions/chores/chore-qa-2" ]
  done_msg chore-frontend-1 "done a"
  dk-chore-close chore-frontend-1 >/dev/null
  dk-chore it "c" >/dev/null
  [ -e "$DK_ROOT/.sessions/chores/chore-it-1" ]
  [ ! -e "$DK_ROOT/.sessions/chores/chore-it-3" ]
}
@test "chore 編號不再受 _chores 檔案數影響" {
  dk-chore frontend "a" >/dev/null
  done_msg chore-frontend-1 "x"; dk-chore-close chore-frontend-1 >/dev/null
  dk-chore qa "b" >/dev/null
  done_msg chore-qa-1 "x"; dk-chore-close chore-qa-1 >/dev/null
  dk-chore it "c" >/dev/null
  [ -e "$DK_ROOT/.sessions/chores/chore-it-1" ]   # 三件雜務檔躺著，號碼仍是 1
}

@test "雜務檔建在日期資料夾裡，檔名不帶日期前綴" {
  dk-chore frontend "翻譯 README" >/dev/null
  d="$DK_ROOT/tasks/_chores/$(date +%F)"
  [ -d "$d" ]
  [ "$(ls "$d"/*.md | wc -l)" -eq 1 ]
  [ -z "$(ls "$DK_ROOT/tasks/_chores/"*.md 2>/dev/null)" ]   # 根層不再堆 .md
  f=$(ls "$d"/*.md); grep -q '^交代：翻譯 README$' "$f"
  case "$(basename "$f")" in "$(date +%F)"-*) false;; esac   # 日期在資料夾上，不在檔名裡
  grep -q "^file=$f\$" "$DK_ROOT/.sessions/chores/chore-frontend-1"
}
@test "同一天同 slug 的雜務不互相覆蓋，即使編號被回收" {
  # 防撞後綴本來用 $n，而 $n 現在會回收 —— 同 slug 第三件會撞回第二件的 -1 檔名。
  for i in 1 2 3; do
    dk-chore frontend "翻譯 README" >/dev/null
    done_msg chore-frontend-1 "x"; dk-chore-close chore-frontend-1 >/dev/null
  done
  [ "$(ls "$DK_ROOT/tasks/_chores/$(date +%F)"/*.md | wc -l)" -eq 3 ]
}

@test "tidy 把根層舊雜務檔搬進日期資料夾，檔名去掉日期前綴" {
  mkdir -p "$DK_ROOT/tasks/_chores"
  echo "交代：舊的" > "$DK_ROOT/tasks/_chores/2026-09-10-commi.md"
  echo "交代：更舊" > "$DK_ROOT/tasks/_chores/2026-09-11-dkbo.md"
  run dk-chore-tidy
  [ "$status" -eq 0 ]
  [ -f "$DK_ROOT/tasks/_chores/2026-09-10/commi.md" ]
  [ -f "$DK_ROOT/tasks/_chores/2026-09-11/dkbo.md" ]
  [ -z "$(ls "$DK_ROOT/tasks/_chores/"*.md 2>/dev/null)" ]
}
@test "tidy 把 messages.log 整份歸檔後清空" {
  mkdir -p "$DK_ROOT/tasks/_chores"
  printf 'a\nb\n' > "$DK_ROOT/tasks/_chores/messages.log"
  run dk-chore-tidy
  [ "$status" -eq 0 ]
  [ ! -s "$DK_ROOT/tasks/_chores/messages.log" ]   # 還在，但空的：logline=0 才有意義
  grep -qx a "$DK_ROOT/tasks/_chores/archive/$(date +%Y-%m).log"
  grep -qx b "$DK_ROOT/tasks/_chores/archive/$(date +%Y-%m).log"
}
@test "tidy 有雜務在跑時拒絕，而且什麼都不動" {
  # 搬檔會讓記錄檔的 file= 失效，截斷 log 會讓 logline= 指錯行 —— 同一道閘門擋住兩種壞法。
  dk-chore frontend "x" >/dev/null
  printf 'a\n' > "$DK_ROOT/tasks/_chores/messages.log"
  echo "交代：舊的" > "$DK_ROOT/tasks/_chores/2026-09-10-commi.md"
  run dk-chore-tidy
  [ "$status" -eq 1 ]
  [[ "$output" == *"chore-frontend-1"* ]]
  grep -qx a "$DK_ROOT/tasks/_chores/messages.log"
  [ -f "$DK_ROOT/tasks/_chores/2026-09-10-commi.md" ]
  [ ! -d "$DK_ROOT/tasks/_chores/archive" ]
}
@test "tidy 重複跑：archive 是 append 不是覆蓋" {
  mkdir -p "$DK_ROOT/tasks/_chores"
  printf 'a\n' > "$DK_ROOT/tasks/_chores/messages.log"; dk-chore-tidy >/dev/null
  printf 'b\n' > "$DK_ROOT/tasks/_chores/messages.log"; dk-chore-tidy >/dev/null
  [ "$(wc -l < "$DK_ROOT/tasks/_chores/archive/$(date +%Y-%m).log")" -eq 2 ]
}
@test "tidy 把搬動結果 commit 進 git，不留給下一件雜務的 commit 撿走" {
  mkdir -p "$DK_ROOT/tasks/_chores"
  echo "交代：舊的" > "$DK_ROOT/tasks/_chores/2026-09-10-commi.md"
  git -C "$PROJECT" add -A; git -C "$PROJECT" -c user.name=t -c user.email=t@t commit -q -m seed
  dk-chore-tidy >/dev/null
  [ -z "$(git -C "$PROJECT" status --porcelain -- .dkbo/tasks/_chores)" ]
}

@test "chore 提示告訴員工執行環境是共用的，要動先 ESCALATE" {
  # chore-qa-21 實跑：一件交代寫著「不改 src/」的唯讀探測雜務，跑去 kill 主樹的 dev server
  # 進程並重啟（auto mode classifier 擋下，判 Interfere With Workloads —— 它判對了）。
  # 任務那側 brief.md 有「獨佔資源」欄，雜務沒有 brief，員工從來沒被告知那是全隊共用的。
  dk-chore frontend "翻譯 README" >/dev/null
  p=$(grep '^agent prompt chore-frontend-1 ' "$HERDR_STUB_LOG")
  [[ "$p" == *'共用'* ]]
  [[ "$p" == *'ESCALATE'* ]]
}
@test "PROTOCOL 的雜務段也講明執行環境的邊界" {
  # 提示是一次性的、會被 /clear 掉；PROTOCOL 是員工每次都讀的那一份。
  seg=$(sed -n '/^雜務員工/,$p' "$DK_ROOT/PROTOCOL.md")
  [[ "$seg" == *'共用'* ]]
  [[ "$seg" == *'ESCALATE'* ]]
}
@test "DK_LAYOUT=tabs: a chore opens its own tab in the leader's workspace instead of splitting" {
  echo 'DK_LAYOUT="tabs"' >> "$DK_ROOT/settings.env"
  run dk-chore frontend "查一下" --tier S; [ "$status" -eq 0 ]
  refute_grep -q '^pane split' "$HERDR_STUB_LOG"
  tc=$(grep '^tab create' "$HERDR_STUB_LOG"); [[ "$tc" == "tab create --workspace wB --cwd $PROJECT --label chore-frontend-1 --no-focus "* ]]
  [[ "$tc" == *"--env DK_CHORE_CODE=0"* ]]
  grep -q '^pane=wB:p10$' "$DK_ROOT/.sessions/chores/chore-frontend-1"
  grep -q '^agent start chore-frontend-1 --kind claude --pane wB:p10 ' "$HERDR_STUB_LOG"
}

@test "noprompt AC4: claude 雜務員工的 agent start 接 --settings，記錄檔寫 kind=；codex 雜務員工都不帶" {
  run dk-chore frontend "查一下" --tier S; [ "$status" -eq 0 ]
  start=$(grep '^agent start chore-frontend-1 ' "$HERDR_STUB_LOG")
  [[ "$start" == *" --name chore-frontend-1 --settings $DK_ROOT/hooks/claude-employee.settings.json" ]]
  grep -qx 'kind=claude' "$DK_ROOT/.sessions/chores/chore-frontend-1"
  run dk-chore frontend "再查一下" --tier S --kind codex; [ "$status" -eq 0 ]
  start=$(grep '^agent start chore-frontend-2 ' "$HERDR_STUB_LOG")
  [[ "$start" != *"--settings"* ]]
  grep -qx 'kind=codex' "$DK_ROOT/.sessions/chores/chore-frontend-2"
}

@test "clearchore AC5: 綠才合併；測試在雜務 worktree、乾淨環境、關 pane 之前跑" {
  code_chore
  set_cmd DK_TEST_CMD "pwd >> $PROJECT/.runs; env | grep -cE '^(DK_|HERDR_)' > $PROJECT/.envn; grep -c '^pane close' $HERDR_STUB_LOG > $PROJECT/.closed; true"
  run dk-chore-close chore-frontend-1
  [ "$status" -eq 0 ] || { echo "$output"; false; }
  [ "$(cat "$PROJECT/.runs")" = "$wt" ]
  [ "$(cat "$PROJECT/.envn")" = 0 ]
  [ "$(cat "$PROJECT/.closed")" = 0 ]
  [ -f "$PROJECT/x.txt" ]; [ ! -d "$wt" ]
  [ -z "$(ls "$DK_ROOT/.sessions/chores")" ]   # test log 不留下來：tidy 與守望把那裡的每個檔都當成還在跑的雜務
}

@test "clearchore AC5: 測試紅 → exit 7、印最後 20 行與下一步，什麼都不動" {
  code_chore
  set_cmd DK_TEST_CMD 'seq 1 30 | sed s/^/line/; exit 1'
  run dk-chore-close chore-frontend-1
  [ "$status" -eq 7 ] || { echo "$output"; false; }
  [[ "$output" == *"line11"* ]]; [[ "$output" == *"line30"* ]]; [[ "$output" != *$'line10\n'* ]]
  [[ "$output" == *"herdr agent prompt chore-frontend-1"* ]]; [[ "$output" == *"重跑"* ]]
  grep -qx line1 "$DK_ROOT/.sessions/chores/chore-frontend-1.test.log"
  assert_untouched
}

@test "clearchore AC5: 主分支有新的程式 commit → 先接進雜務分支再測" {
  code_chore
  main_commit m.txt new
  set_cmd DK_TEST_CMD "[ -f m.txt ] && [ -f x.txt ] && echo . >> $PROJECT/.runs"
  run dk-chore-close chore-frontend-1
  [ "$status" -eq 0 ] || { echo "$output"; false; }
  [ "$(runs)" = 1 ]; [ -f "$PROJECT/x.txt" ]
}

@test "clearchore AC5: 接主分支衝突 → abort、exit 3、pane 與 worktree 留著、不跑測試" {
  code_chore
  main_commit x.txt other
  set_cmd DK_TEST_CMD "echo . >> $PROJECT/.runs"
  run dk-chore-close chore-frontend-1
  [ "$status" -eq 3 ] || { echo "$output"; false; }
  [[ "$output" == *"x.txt"* ]]
  [ ! -f "$PROJECT/.runs" ]
  [ -z "$(git -C "$wt" status --porcelain)" ]
  refute git -C "$wt" rev-parse -q --verify MERGE_HEAD
  [ "$(cat "$PROJECT/x.txt")" = other ]
  refute_grep -q '^pane close' "$HERDR_STUB_LOG"
  [ -f "$DK_ROOT/.sessions/chores/chore-frontend-1" ]
}

@test "clearchore AC5: 測試期間主分支又前進 → 再接、再測，綠了合併" {
  code_chore
  set_cmd DK_TEST_CMD "echo . >> $PROJECT/.runs
if [ ! -f m.txt ] && [ ! -f $PROJECT/m.txt ]; then echo n > $PROJECT/m.txt; git -C $PROJECT add m.txt; git -C $PROJECT commit -q -m adv; fi"
  run dk-chore-close chore-frontend-1
  [ "$status" -eq 0 ] || { echo "$output"; false; }
  [ "$(runs)" = 2 ]; [ -f "$PROJECT/x.txt" ]
}

@test "clearchore AC5: 測試期間主分支只多任務記憶 commit → 不重測、直接合併" {
  code_chore
  set_cmd DK_TEST_CMD "echo . >> $PROJECT/.runs
mkdir -p $PROJECT/.dkbo/tasks/t; echo m > $PROJECT/.dkbo/tasks/t/process.md; echo d > $PROJECT/.dkbo/decisions.md
git -C $PROJECT add .dkbo/tasks/t/process.md .dkbo/decisions.md; git -C $PROJECT commit -q -m 'dkbo memory'"
  run dk-chore-close chore-frontend-1
  [ "$status" -eq 0 ] || { echo "$output"; false; }
  [ "$(runs)" = 1 ]; [ -f "$PROJECT/x.txt" ]
}

@test "clearchore AC5: 重接 3 次仍追不上 → exit 1、不合併" {
  code_chore
  set_cmd DK_TEST_CMD "echo . >> $PROJECT/.runs; n=\$(wc -l < $PROJECT/.runs)
echo \$n > $PROJECT/m.txt; git -C $PROJECT add m.txt; git -C $PROJECT commit -q -m adv"
  run dk-chore-close chore-frontend-1
  [ "$status" -eq 1 ] || { echo "$output"; false; }
  [[ "$output" == *"追不上"* ]]
  [ "$(runs)" = 4 ]   # 第一次＋重接 3 次
  assert_untouched
}

@test "clearchore AC5: 查不出要不要接主分支 → exit 1、不合併" {
  code_chore
  mkdir -p "$PROJECT/.bin"
  printf '#!/usr/bin/env bash\ncase "$*" in *":(exclude)"*) exit 128;; esac\nexec %s "$@"\n' "$(command -v git)" > "$PROJECT/.bin/git"
  chmod +x "$PROJECT/.bin/git"
  PATH="$PROJECT/.bin:$PATH" run dk-chore-close chore-frontend-1
  [ "$status" -eq 1 ] || { echo "$output"; false; }
  [[ "$output" == *"查不出"* ]]
  assert_untouched
}

@test "clearchore AC5: 依賴鉤子先跑；失敗 → exit 1、說明不是測試紅、不跑測試" {
  code_chore
  set_cmd DK_SETUP_CMD 'echo dep > .dep; exit 1'
  set_cmd DK_TEST_CMD "echo . >> $PROJECT/.runs; [ -f .dep ]"
  run dk-chore-close chore-frontend-1
  [ "$status" -eq 1 ] || { echo "$output"; false; }
  [[ "$output" == *"依賴鉤子失敗，不是測試紅"* ]]
  [ ! -f "$PROJECT/.runs" ]
  assert_untouched
  echo 'echo dep > .dep' > "$PROJECT/.DK_SETUP_CMD.sh"; rm -f "$wt/.dep"
  run dk-chore-close chore-frontend-1
  [ "$status" -eq 0 ] || { echo "$output"; false; }
}

@test "clearchore AC5: 雜務分支沒有任何 commit → 不跑依賴鉤子與測試、照舊關閉" {
  dk-chore frontend "fix" --code >/dev/null
  done_msg chore-frontend-1 "沒改東西"
  set_cmd DK_SETUP_CMD 'exit 1'
  set_cmd DK_TEST_CMD 'exit 1'
  run dk-chore-close chore-frontend-1
  [ "$status" -eq 0 ] || { echo "$output"; false; }
  grep -q '| fix | chore | done |' "$DK_ROOT/tasks/INDEX.md"
}

@test "clearchore AC5: merge.lock 被占住超過 DK_MERGE_LOCK_WAIT → exit 1、不合併" {
  code_chore
  exec 7>"$DK_ROOT/.sessions/merge.lock"; flock 7
  DK_MERGE_LOCK_WAIT=1 run dk-chore-close chore-frontend-1
  exec 7>&-
  [ "$status" -eq 1 ] || { echo "$output"; false; }
  [[ "$output" == *"merge.lock"* ]]
  assert_untouched
}
