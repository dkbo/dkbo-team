load ../helpers
setup() { setup_project; }
teardown() { teardown_project; }

# PR 與 CI 後段的文件斷言（AC7、AC8）。

has() { # FILE WORD…
  local f="$1" w; shift
  for w in "$@"; do
    grep -qF -- "$w" "$f" || { echo "$f 缺 $w"; false; }
  done
}

@test "shipci AC7: auto SKILL 寫 CI 紅的待決項與佇列跑完之後的推送" {
  f="$DK_ROOT/skills/auto/SKILL.md"
  has "$f" 'dk-ship fix-request' 'dk-ship push' 'dk-queue add' 'CI 紅' '原話'
  section() { awk -v h="$1" '/^## /{s = (index($0, h) == 1)} s' "$f"; }
  [[ "$(section '## ⑤')" == *'dk-ship fix-request'* ]] || { echo "⑤ 段沒寫 dk-ship fix-request"; false; }
  [[ "$(section '## ⑥')" == *'dk-ship push'* ]] || { echo "⑥ 段沒寫 dk-ship push"; false; }
}

@test "shipci AC7: LEADER.md 的授權段把推送列進去" {
  line=$(grep -F '授權只認人親口' "$DK_ROOT/LEADER.md")
  [[ "$line" == *'推送'* && "$line" == *'dk-ship push'* ]] || { echo "授權段沒列推送: $line"; false; }
}

@test "shipci AC7: run 篇的結案段寫 PR 流程" {
  f="$DK_ROOT/skills/run/SKILL.md"
  has "$f" 'dk-ship pr' 'dk-ship pr-merge' 'dk-ship pr-watch' 'dk-ship pr-findings' '不跑 ' '合併 PR'
  s=$(awk '/^## /{s = ($0 == "## 結案")} s' "$f")
  for w in 'dk-ship pr-merge' '不跑 `dk-task-close`' 'pending-drop' 'BACKLOG' 'dk-pending add --auth' '開 issue'; do
    [[ "$s" == *"$w"* ]] || { echo "結案段缺 $w"; false; }
  done
}

@test "shipci AC7: run 篇的 pending-grant 依題目區分，走 PR 的任務不直接在本機合併" {
  line=$(grep -F '佇列任務的自動合併被退回' "$DK_ROOT/skills/run/SKILL.md")
  [[ "$line" == *'合併 PR'* && "$line" == *'dk-ship pr-merge'* ]] || { echo "pending-grant 沒依題目區分: $line"; false; }
}

@test "shipci AC7: LEADER.md 的授權段把合併 PR 列進去" {
  line=$(grep -F '授權只認人親口' "$DK_ROOT/LEADER.md")
  [[ "$line" == *'合併 PR'* && "$line" == *'dk-ship pr-merge'* ]] || { echo "授權段沒列合併 PR: $line"; false; }
}

@test "shipci AC7: 三份 README 寫 PR 子指令與不會推的兩種情況" {
  for f in "$DK_ROOT/README.md" "$REPO_ROOT/README.md" "$REPO_ROOT/README.en.md"; do
    has "$f" 'dk-ship pr ' 'dk-ship pr-merge'
  done
  has "$DK_ROOT/README.md" 'dk-ship pr-watch' 'dk-ship pr-findings' 'ssh.github.com:443' '主機別名' '沒有任何 workflow'
}

@test "shipci AC7: 三份 README 有 dk-ship、gh、限流與退出碼" {
  for f in "$DK_ROOT/README.md" "$REPO_ROOT/README.md" "$REPO_ROOT/README.en.md"; do
    has "$f" 'dk-ship push' 'dk-ship ci' '`gh`' '`curl`' 'exit 4'
  done
  has "$DK_ROOT/README.md" '60 次'
  has "$REPO_ROOT/README.md" '60 次'
  has "$REPO_ROOT/README.en.md" '60 requests'
  refute_grep -F '60 次' "$REPO_ROOT/README.en.md"
  for f in "$REPO_ROOT/README.md" "$REPO_ROOT/README.en.md"; do
    grep -qE '^\| `dk-ship' "$f" || { echo "$f 指令表缺 dk-ship"; false; }
  done
}

@test "shipci AC7: 三篇規範的行數上限" {
  [ "$(wc -l < "$DK_ROOT/skills/auto/SKILL.md")" -le 40 ]
  [ "$(wc -l < "$DK_ROOT/skills/run/SKILL.md")" -le 60 ]
  [ "$(wc -l < "$DK_ROOT/LEADER.md")" -le 30 ]
}

@test "shipci AC7: 本任務條目（小檔或出版後的版本節）含升級提醒" {
  txt=$(changes_text 2026-12-24-shipci '升級（PR 與 CI）') || { echo "讀不到本任務條目"; false; }
  for w in '升級（PR 與 CI）' 'dk-ship' '`gh`' '選用' 'PR 流程尚未實跑'; do
    [[ "$txt" == *"$w"* ]] || { echo "條目缺 $w"; false; }
  done
}

@test "shipci AC8: 小檔還在時格式合規，恰有一條測試行" {
  f="$REPO_ROOT/changes/2026-12-24-shipci.md"
  [ -f "$f" ] || skip "小檔已在出版時合成"
  bad=$(grep -vnE '^(- |  |$)' "$f" || true)
  [ -z "$bad" ] || { echo "格式不合: $bad"; false; }
  [ "$(grep -cE '^- 測試：\+[0-9]+（' "$f")" -eq 1 ]
  [ "$(grep -c '^- 測試：' "$f")" -eq 1 ]
}
