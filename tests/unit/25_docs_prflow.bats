load ../helpers
setup() { setup_project; }
teardown() { teardown_project; }

# 本機成果走 PR 交付的文件斷言（AC9、AC10）。

has() { # FILE WORD…
  local f="$1" w; shift
  for w in "$@"; do
    grep -qF -- "$w" "$f" || { echo "$f 缺 $w"; false; }
  done
}

in_text() { # TEXT WORD…
  local t="$1" w; shift
  for w in "$@"; do
    [[ "$t" == *"$w"* ]] || { echo "該段缺 $w"; false; }
  done
}

@test "prflow AC10: 三份 README 寫交付的設定、指令與登入" {
  local f
  for f in "$DK_ROOT/MANUAL.md" "$REPO_ROOT/README.md" "$REPO_ROOT/README.en.md"; do
    has "$f" 'DK_PR_BASE' 'dk-ship deliver' 'dk-ship sync' 'auto-deliver' 'DK_PRIVATE_WORDS' '--allow' 'gh auth login'
  done
}

@test "prflow AC10: .dkbo/MANUAL.md 一節講清楚工作分支、交付、長期同意、私有字與停下的處理" {
  local sec s
  sec=$(awk '/^## /{s = (index($0, "## PR 交付") == 1)} s' "$DK_ROOT/MANUAL.md")
  [ -n "$sec" ] || { echo "沒有「PR 交付」一節"; false; }
  in_text "$sec" '工作分支' '長期同意' '私有字' 'settings.local.env' 'git merge --squash' '家目錄' '在真的 GitHub 上跑成過' '還只用替身測過'
  for s in '**未登入**' '**私有字**' '**衝突**' '**CI 紅**' '**逾時**'; do
    grep -qF -- "- $s" <<< "$sec" || { echo "停下的情況缺 $s"; false; }
  done
}

@test "prflow AC10: 四份規則檔寫 deliver，授權只限交付到收件分支" {
  local f
  for f in "$DK_ROOT/LEADER.md" "$DK_ROOT"/skills/{run,auto,boss}/SKILL.md; do
    has "$f" 'DK_PR_BASE' 'dk-ship deliver'
  done
  in_text "$(grep -F '授權只認人親口' "$DK_ROOT/LEADER.md")" 'dk-ship deliver' 'auto-deliver on' '只限交付到收件分支'
}

@test "prflow AC10: 行數上限照舊" {
  [ "$(wc -l < "$DK_ROOT/skills/run/SKILL.md")" -le 60 ]
  [ "$(wc -l < "$DK_ROOT/LEADER.md")" -le 30 ]
  [ "$(wc -l < "$DK_ROOT/skills/auto/SKILL.md")" -le 40 ]
  [ "$(wc -l < "$DK_ROOT/skills/boss/SKILL.md")" -le 45 ]
}

@test "prflow AC9: README 開發段與 PROJECT.md 寫本機精簡測試、整套在哪跑" {
  local f
  has "$REPO_ROOT/.dkbo/PROJECT.md" 'tests/run.sh --changed origin/beta' '未追蹤'
  for f in "$REPO_ROOT/README.md" "$REPO_ROOT/README.en.md"; do
    has "$f" 'tests/run.sh --changed origin/beta'
  done
  has "$REPO_ROOT/changes/README.md" 'dk-ship deliver' 'DK_PR_BASE'
}

@test "prflow AC10: changes 小檔有 feat、升級說明與未實跑註記" {
  local t
  t=$(changes_text 2026-12-26-prflow 'DK_PR_BASE')
  in_text "$t" '- feat(ship)' '- 升級（PR 交付）：' '尚未在真的 GitHub 上實跑' 'DK_PRIVATE_WORDS'
}

@test "prflow AC10: 交付停下的待決項寫法、處理方式與結案清路徑照實作寫" {
  local sec line
  sec=$(awk '/^## /{s = (index($0, "## PR 交付") == 1)} s' "$DK_ROOT/MANUAL.md")
  in_text "$sec" '交付停下（' '<專案根>' 'dk-pending drop' '完全沒有 workflow' '拉回'
  line=$(grep -F '交付停下（' "$DK_ROOT/skills/auto/SKILL.md")
  in_text "$line" 'dk-ship deliver' '代號不算授權' 'dk-pending drop'
  has "$DK_ROOT/bin/dk-ship" '交付停下（' '改用 dk-ship deliver'
}
