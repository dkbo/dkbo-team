load ../helpers
setup() { setup_project; }
teardown() { teardown_project; }

# 多 repo 產品只用 AGENTS.md 的文件斷言（AC9）。

has() { # TEXT WORD…
  local t="$1" w; shift
  for w in "$@"; do [[ "$t" == *"$w"* ]] || { echo "缺 $w"; false; }; done
}
section() { H="$2" awk '/^## /{s = (index($0, ENVIRON["H"]) == 1)} s' "$1"; }   # FILE HEADING
SETTING='{"pluginConfigs":{"cc-plugin-agents-md@builtin":{"options":{"instructionFiles":"claude-md-and-agents-md"}}}}'
FACTS=(AGENTS.md CLAUDE.md '.claude/CLAUDE.md' CLAUDE.local.md '2.1.277' '2.1.281' Bedrock 'agents-md@builtin' '2.1.285'
  '~/.claude/settings.json' "$SETTING" 'web_admin=web-admin' 'claude-md-and-agents-md' '/web-admin/' 'DK_TEST_CMD_web_admin')

@test "hubagents AC9: .dkbo/README.md 的產品資料夾一節寫明只用 AGENTS.md、版本、設定與手動加法" {
  sec=$(section "$REPO_ROOT/.dkbo/README.md" "## 產品資料夾與多倉")
  has "$sec" "${FACTS[@]}" '只用 `AGENTS.md`' '首段提示' 'dk-ws check'
}
@test "hubagents AC9: README.md 的產品資料夾一節" {
  sec=$(section "$REPO_ROOT/README.md" "## 產品資料夾")
  has "$sec" "${FACTS[@]}" '只用 `AGENTS.md`' '首段提示'
}
@test "hubagents AC9: README.en.md 的 Product folders 一節" {
  sec=$(section "$REPO_ROOT/README.en.md" "## Product folders")
  has "$sec" "${FACTS[@]}" 'only `AGENTS.md`' 'first prompt'
}
@test "hubagents AC9: 安裝步驟、驗證段與 init 第 3b 步不再叫多 repo 產品建 CLAUDE.md" {
  line=$(grep -F '2. `.dkbo/install.sh`' "$REPO_ROOT/.dkbo/README.md"); has "$line" '單 repo' '多 repo' '不建'
  sec=$(section "$REPO_ROOT/.dkbo/README.md" "## 驗證"); has "$sec" '多 repo' '沒有 `CLAUDE.md`'
  line=$(grep -F '3b. ' "$REPO_ROOT/.dkbo/skills/init/SKILL.md"); has "$line" '多 repo' '不建 `CLAUDE.md`' '.dkbo/install.sh'
}
@test "hubagents: CHANGELOG 小檔有本任務的條目" {
  text=$(changes_text 2026-12-26-hubagents 'web_admin=web-admin')
  has "$text" AGENTS.md CLAUDE.md 'dk-ws check' 'web_admin=web-admin' '2.1.277'
}
@test "hubagents review: 文件寫明刪檔例外、員工讀不到產品層自訂規則、check 看不到的範圍" {
  local f
  for f in README.md README.en.md .dkbo/README.md; do
    refute_grep -e '不刪你的任何檔案。' -e 'never deletes your files\.' "$REPO_ROOT/$f"
  done
  has "$(section "$REPO_ROOT/README.md" "## 產品資料夾")" '唯一的例外' '寫在產品層 `AGENTS.md` 的規則'
  has "$(section "$REPO_ROOT/README.en.md" "## Product folders")" 'only exception' 'rules you wrote in the product-level `AGENTS.md`'
  has "$(section "$REPO_ROOT/.dkbo/README.md" "## 產品資料夾與多倉")" '寫在產品層 `AGENTS.md` 的規則' '更上層' '~/CLAUDE.md' 'CLAUDE_CONFIG_DIR'
}
