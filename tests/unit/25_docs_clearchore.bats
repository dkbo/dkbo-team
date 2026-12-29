load ../helpers
setup() { setup_project; }
teardown() { teardown_project; }

# 清對話自動恢復與雜務測試關卡的文件斷言（AC7）。

has() { # FILE WORD…
  local f="$1" w; shift
  for w in "$@"; do
    grep -qF -- "$w" "$f" || { echo "$f 缺 $w"; false; }
  done
}

section() { # FILE HEADING
  H="$2" awk '/^## /{s = (index($0, ENVIRON["H"]) == 1)} s' "$1"
}

@test "clearchore AC7: .dkbo/MANUAL.md 講 /clear 自動恢復：對誰有效、怎麼運作、DK_CTX_WARN" {
  sec=$(section "$DK_ROOT/MANUAL.md" "## 清對話自動恢復")
  for w in '`/clear`' '`dk-leader` 起的 claude 領導' '`dk-resume`' 'hooks/dk-session' 'claude-leader.settings.json' \
    'resume' 'compact' '只有 `/clear`' 'codex' 'agy' 'DK_CTX_WARN' '150000' '`"0"`' '100000'; do
    [[ "$sec" == *"$w"* ]] || { echo "清對話自動恢復段缺 $w"; false; }
  done
  refute_grep -F '然後叫 `/dkbo-run`（它第一步就是 `dk-resume`）' "$DK_ROOT/MANUAL.md"
}

@test "clearchore AC7: 目錄表的 kinds/ 列提到 kind_leader_args" {
  line=$(grep -F '| `kinds/` |' "$DK_ROOT/MANUAL.md")
  [[ "$line" == *'kind_leader_args'* && "$line" == *'claude-leader.settings.json'* ]] || { echo "kinds/ 列缺 kind_leader_args"; false; }
}

@test "clearchore AC7: .dkbo/MANUAL.md 講雜務測試關卡、exit 3／7、--skip-tests" {
  sec=$(section "$DK_ROOT/MANUAL.md" "## 雜務測試關卡")
  for w in 'dk-chore-close' 'DK_TEST_CMD' 'DK_SETUP_CMD' '依賴鉤子失敗' 'exit 1' 'exit 3' 'exit 7' \
    '--skip-tests "<原因>"' '沒有測試就合併' '.sessions/chores/<agent>.test.log' '--abandon' 'merge.lock' \
    '合併成功才關 pane' '主樹不能合併' '有會被合併覆蓋的未 commit 改動' '一開始就有未追蹤檔' '別 commit' \
    '只合併測過的那個 commit' 'cherry-pick' 'revert' '未解' '未追蹤檔' '前 20' \
    '已追蹤檔' '分支有新 commit' 'detached HEAD' '找不到雜務分支的 worktree' '不是衝突'; do
    [[ "$sec" == *"$w"* ]] || { echo "雜務測試關卡段缺 $w"; false; }
  done
}

@test "clearchore AC7: 兩份頂層 README 的設定清單、dk-chore 列與清對話說法" {
  for f in "$REPO_ROOT/README.md" "$REPO_ROOT/README.en.md"; do
    line=$(grep -E '^  settings\.env ' "$f")
    [[ "$line" == *'DK_CTX_WARN'* ]] || { echo "$f 設定清單缺 DK_CTX_WARN"; false; }
    row=$(grep -E '^\| `dk-chore` / `dk-chore-close`' "$f")
    [[ "$row" == *'--code'* && "$row" == *'--skip-tests'* ]] || { echo "$f dk-chore-close 列沒補半句"; false; }
    has "$f" '`/clear`' 'DK_CTX_WARN' 'dk-leader'
  done
}

@test "clearchore AC7: run 篇的 uncommitted changes 那條說測試產物清掉就好" {
  line=$(grep -F '回 `uncommitted changes`' "$DK_ROOT/skills/run/SKILL.md")
  [[ "$line" == *'（測試產物清掉就好）'* ]] || { echo "run 篇 uncommitted 那條缺 測試產物清掉就好"; false; }
}

@test "clearchore AC7: brain 篇講何時用雜務、先測才合併、exit 7、進度寫雜務檔，仍 ≤40 行" {
  f="$DK_ROOT/skills/brain/SKILL.md"
  # 什麼算小改只寫在 LEADER.md「流程級別」，brain 篇引用不重寫
  has "$DK_ROOT/LEADER.md" '原因清楚' '同一模組' '三處以內' 'guard' '授權' '安全閘' '合併'
  has "$f" '會先跑 `DK_TEST_CMD` 那條測試指令，綠了才合併' \
    'exit 7' 'exit 3' '--skip-tests' '把進度寫進雜務檔' '主樹不能合併' '有未 commit 改動' '別 commit' 'cherry-pick' '已追蹤檔' '分支有新 commit' 'detached HEAD' '找不到雜務分支的 worktree'
  [ "$(wc -l < "$f")" -le 40 ]
}

@test "clearchore AC7: LEADER.md 改成人打 /clear 即可，保留 codex、agy 做法；行數上限照舊" {
  f="$DK_ROOT/LEADER.md"
  sec=$(section "$f" "## 自己上下文吃緊")
  for w in '`/clear`' '不用重新叫 skill' 'codex' 'agy' '重新叫'; do
    [[ "$sec" == *"$w"* ]] || { echo "LEADER 上下文段缺 $w"; false; }
  done
  [ "$(wc -l < "$f")" -le 30 ]
  [ "$(wc -l < "$DK_ROOT/skills/run/SKILL.md")" -le 60 ]
  [ "$(wc -l < "$DK_ROOT/skills/plan/SKILL.md")" -le 25 ]
}

@test "clearchore AC7: PROJECT.md 的 shellcheck 集合含 hooks/dk-session，BACKLOG 該列已刪" {
  line=$(grep -F 'shellcheck' "$DK_ROOT/PROJECT.md")
  [[ "$line" == *'.dkbo/hooks/dk-session'* ]] || { echo "PROJECT.md 的 shellcheck 集合缺 hooks/dk-session"; false; }
  refute_grep -F '對已結案的任務跑 `dk-resume <任務>` 會重啟守望' "$REPO_ROOT/.dkbo/tasks/BACKLOG.md"
  for f in README.md README.en.md; do
    line=$(grep -E '^shellcheck \.dkbo/' "$REPO_ROOT/$f")
    [[ "$line" == *'.dkbo/hooks/dk-guard .dkbo/hooks/dk-session '* ]] || { echo "$f 的 shellcheck 指令缺 hooks/dk-session"; false; }
  done
}

@test "clearchore AC7: 本任務條目含升級提醒" {
  txt=$(changes_text 2026-12-24-clearchore '升級（清對話與雜務）') || { echo "讀不到本任務條目"; false; }
  for w in '- 升級（清對話與雜務）：' '變慢' 'DK_CTX_WARN' '不補就沒有長度提醒' '/clear' '--skip-tests' 'exit 7' '尚未實跑' '合併成功才關 pane' '不認得的參數' '只合併測過的那個 commit' '依賴鉤子或測試會改已追蹤檔' 'detached HEAD'; do
    [[ "$txt" == *"$w"* ]] || { echo "條目缺 $w"; false; }
  done
}

@test "clearchore AC7: 小檔還在時格式合規，恰有一條測試行" {
  f="$REPO_ROOT/changes/2026-12-24-clearchore.md"
  [ -f "$f" ] || skip "小檔已在出版時合成"
  bad=$(grep -vnE '^(- |  |$)' "$f" || true)
  [ -z "$bad" ] || { echo "格式不合: $bad"; false; }
  [ "$(grep -cE '^- 測試：\+[0-9]+（' "$f")" -eq 1 ]
  [ "$(grep -c '^- 測試：' "$f")" -eq 1 ]
}
