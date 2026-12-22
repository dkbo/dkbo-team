load ../helpers
setup() { setup_project; }
teardown() { teardown_project; }

# 並跑任務（重疊檢查、合併佇列、CHANGELOG 小檔）的文件斷言。
# 之後的任務也照這個慣例：新檔 25_docs_<任務短名>.bats，條目一律用 changes_text 讀，出版之後照過。

@test "parallel AC6: run SKILL 寫明取鎖、接主分支、exit 7 與 main-sync blocked，且沒超過 60 行" {
  f="$REPO_ROOT/.dkbo/skills/run/SKILL.md"
  for w in 'exit 7' '接主分支' 'merge.lock' 'main-sync blocked'; do
    grep -qF -- "$w" "$f" || { echo "run SKILL 缺 $w"; false; }
  done
  [ "$(wc -l < "$f")" -le 60 ]
}

@test "parallel AC6: plan SKILL 區分 WARN 並跑與 INFO 並跑，自動合併條件改成接主分支後測試一次就綠" {
  f="$REPO_ROOT/.dkbo/skills/plan/SKILL.md"
  for w in 'WARN 並跑' 'INFO 並跑' '接主分支後測試一次就綠'; do
    grep -qF -- "$w" "$f" || { echo "plan SKILL 缺 $w"; false; }
  done
  refute_grep -qF '開工後主分支沒動' "$f"
  [ "$(wc -l < "$f")" -le 25 ]
}

@test "parallel AC6: .dkbo/README.md 寫合併佇列與並跑檢查的鍵、旗標、行首 token" {
  f="$REPO_ROOT/.dkbo/README.md"
  for w in 'DK_HOTSPOTS' 'DK_MERGE_LOCK_WAIT' '--no-sync' 'main-sync' 'rebase' 'merge.lock' 'exit 7'; do
    grep -qF -- "$w" "$f" || { echo ".dkbo/README.md 缺 $w"; false; }
  done
  refute_grep -qF '開工後主分支沒動過' "$f"
}

@test "parallel AC6: 兩份頂層 README 提到 changes/ 與 tools/changelog-release" {
  for f in README.md README.en.md; do
    for w in 'changes/' 'tools/changelog-release'; do
      grep -qF -- "$w" "$REPO_ROOT/$f" || { echo "$f 缺 $w"; false; }
    done
  done
}

@test "parallel AC6: PROJECT.md 的 shellcheck 檔案集合含 tools/changelog-release 與 dk-guard，且沒超過 40 行" {
  f="$REPO_ROOT/.dkbo/PROJECT.md"
  grep -qF 'tools/changelog-release' "$f"
  grep -qF '.dkbo/hooks/dk-guard' "$f"
  [ "$(wc -l < "$f")" -le 40 ]
}

@test "parallel AC6: CHANGELOG 檔頭說明小檔與 tools/changelog-release，Unreleased 節不含本任務條目" {
  head -n 6 "$REPO_ROOT/CHANGELOG.md" | grep -qF 'changes/'
  head -n 6 "$REPO_ROOT/CHANGELOG.md" | grep -qF 'tools/changelog-release'
  sec=$(awk '/^## Unreleased/{f=1;next} /^## [0-9]/{f=0} f' "$REPO_ROOT/CHANGELOG.md")
  [[ "$sec" != *'feat(parallel)'* ]] || { echo "Unreleased 節不該有 feat(parallel)"; false; }
}

@test "parallel AC6: 本任務條目（小檔或出版後的版本節）含四個條目與升級提醒" {
  txt=$(changes_text 2026-12-20-parallel 'feat(parallel)') || { echo "讀不到本任務條目"; false; }
  for w in 'feat(parallel)' 'feat(queue)' 'docs(changelog)' '升級（並跑）' 'DK_HOTSPOTS' '尚未實跑'; do
    [[ "$txt" == *"$w"* ]] || { echo "條目缺 $w"; false; }
  done
}

@test "parallel AC6: 小檔還在時格式合規，恰有一條測試行" {
  f="$REPO_ROOT/changes/2026-12-20-parallel.md"
  [ -f "$f" ] || skip "小檔已在出版時合成"
  bad=$(grep -vnE '^(- |  |$)' "$f" || true)
  [ -z "$bad" ] || { echo "格式不合: $bad"; false; }
  [ "$(grep -cE '^- 測試：\+[0-9]+（' "$f")" -eq 1 ]
  [ "$(grep -c '^- 測試：' "$f")" -eq 1 ]
}

@test "parallel 修復: 中斷後補跑測試、detached HEAD 不結案、重跑例外與讀不到所有權表的處理" {
  d="$REPO_ROOT/.dkbo/README.md"; r="$REPO_ROOT/.dkbo/skills/run/SKILL.md"
  for f in "$d" "$r"; do
    for w in '補跑' 'detached HEAD'; do
      grep -qF -- "$w" "$f" || { echo "$f 缺 $w"; false; }
    done
  done
  grep -F '照常合併並拿掉那一行' "$d" | grep -qF 'main-sync blocked' || { echo "不帶 --auto 重跑的例外沒寫"; false; }
  grep -qF '讀不到所有權表' "$REPO_ROOT/.dkbo/skills/plan/SKILL.md" || { echo "plan SKILL 沒說讀不到所有權表怎麼處理"; false; }
  refute_grep -qF '本倉的 CHANGELOG' "$d"
  grep -F '| `dk-task-close` exit 3 |' "$d" | grep -qF '手動解完重跑會先補跑測試' || { echo "exit 3 那列沒寫手動解完會補跑"; false; }
  txt=$(changes_text 2026-12-20-parallel 'feat(parallel)') || { echo "讀不到本任務條目"; false; }
  for w in '補跑' 'detached HEAD' '手動解完重跑會先補跑測試'; do
    [[ "$txt" == *"$w"* ]] || { echo "本任務條目缺 $w"; false; }
  done
}
