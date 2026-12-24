load ../helpers
setup() { setup_project; }
teardown() { teardown_project; }

# 產品資料夾與多倉自動合併的文件斷言（AC11；波 1 是自動合併與 dk-ws，波 2 是推送與雜務）。

has() { # FILE WORD…
  local f="$1" w; shift
  for w in "$@"; do
    grep -qF -- "$w" "$f" || { echo "$f 缺 $w"; false; }
  done
}

section() { # FILE HEADING
  H="$2" awk '/^## /{s = (index($0, ENVIRON["H"]) == 1)} s' "$1"
}

in_section() { # TEXT WORD…
  local sec="$1" w; shift
  for w in "$@"; do
    [[ "$sec" == *"$w"* ]] || { echo "該段缺 $w"; false; }
  done
}

@test "wsrepo AC11: .dkbo/README.md 有一節講資料夾規則、dk-ws 用法、多倉自動合併與中途失敗" {
  sec=$(section "$DK_ROOT/README.md" "## 產品資料夾與多倉")
  [ -n "$sec" ] || { echo "沒有「產品資料夾與多倉」一節"; false; }
  in_section "$sec" '~/ws/<產品>/<repo>' 'DK_WS' 'hub=.' 'dk-ws list' \
    'dk-ws init <產品>' 'dk-ws add <產品> <來源>' '--move "<人的原話>"' 'dk-ws check' \
    'dk-ws upgrade' 'dk-ws remote <產品> "<人的原話>"' 'DK_AGENT' '絕不刪' \
    'main-sync repo' '主 repo 最後' 'exit 4' '重跑' 'DK_TEST_CMD_<名>' '不支援'
}

@test "wsrepo AC7: upgrade 只有角色檔改過才不換，其餘照換並列出，未追蹤的跳過整個產品" {
  line=$(grep -F -- '- `upgrade` 只換發佈內容' "$DK_ROOT/README.md")
  in_section "$line" '只有角色檔改過才不換' '照換' '舊版在 git' '沒被 git 追蹤' '跳過'
  refute_grep -F '被你改過的發佈檔與角色檔也不換' "$DK_ROOT/README.md"
}

@test "wsrepo AC11: README 照實作寫：哪些子指令擋員工、接入 log、合併行、exit 1 前置" {
  sec=$(section "$DK_ROOT/README.md" "## 產品資料夾與多倉")
  line=$(grep -F 'DK_AGENT' <<< "$sec")
  in_section "$line" '`init`、`add`、`upgrade`、`remote`' '`list`、`check` 只讀、不擋'
  in_section "$sec" 'waves/main-sync.<名>.test.log' '「合併：」' 'detached HEAD' '不再重測'
}

@test "wsrepo AC1、AC7: README 講衝突解掉後全部重測、查不到基準也列出被換掉的檔" {
  sec=$(section "$DK_ROOT/README.md" "## 產品資料夾與多倉")
  line=$(grep -F -- '- **重測**' <<< "$sec")
  in_section "$line" '接入衝突' '解掉後重跑' '不用再接' '所有有變更的 repo'
  line=$(grep -F -- '- `upgrade` 只換發佈內容' <<< "$sec")
  in_section "$line" '查不到基準' '被換掉的檔'
  row=$(grep -F '| `dk-task-close` exit 3 |' "$DK_ROOT/README.md")
  [[ "$row" == *'重測'* ]] || { echo "exit 3 列沒講解掉後重測"; false; }
}

@test "wsrepo AC11: README 講要從乾淨的 dkbo 來源跑、check 不報 hub 缺測試指令" {
  sec=$(section "$DK_ROOT/README.md" "## 產品資料夾與多倉")
  in_section "$sec" '乾淨的 dkbo 來源' '自訂或改過的角色'
  row=$(grep -F '| `dk-ws check [<產品>]` |' <<< "$sec")
  [[ "$row" == *'`hub` 缺 `DK_TEST_CMD` 不報'* && "$row" == *'`--auto`'* ]] || { echo "check 列沒寫 hub 的例外"; false; }
}

@test "wsrepo AC11: README 講接入還原不了會點名、herdr 沒回報工作目錄只提醒" {
  sec=$(section "$DK_ROOT/README.md" "## 產品資料夾與多倉")
  line=$(grep -F -- '- **接主分支**' <<< "$sec")
  in_section "$line" '還原不了' '點名'
  line=$(grep -F -- '- `add` 的前置' <<< "$sec")
  in_section "$line" '沒回報工作目錄' '只提醒'
}

@test "wsrepo AC11: .dkbo/README.md 的結案、自動合併與疑難排解不再說多 repo 一律不行" {
  f="$DK_ROOT/README.md"
  refute_grep -F '不是 in-tree 或多 repo 任務' "$f"
  refute_grep -F '多 repo、in-tree 與 legacy 任務不接' "$f"
  refute_grep -F '不要整個重跑' "$f"
  row=$(grep -F '| `dk-task-close` exit 4 |' "$f")
  [[ "$row" == *'重跑'* && "$row" == *'不重合'* ]] || { echo "exit 4 列沒講重跑接著合"; false; }
  has "$f" 'dk-ws upgrade'
}

@test "wsrepo AC11: 兩份頂層 README 的指令表有 dk-ws、有產品資料夾目錄圖" {
  for f in "$REPO_ROOT/README.md" "$REPO_ROOT/README.en.md"; do
    grep -qE '^\| `dk-ws`' "$f" || { echo "$f 指令表缺 dk-ws 列"; false; }
    has "$f" 'DK_WS' '~/ws/' '<repo>'
  done
}

@test "wsrepo AC11: LEADER.md 授權段列出搬專案與更新 dkbo" {
  sec=$(section "$DK_ROOT/LEADER.md" "## 待決清單與授權")
  in_section "$sec" '搬專案' '更新 dkbo' 'dk-ws'
}

@test "wsrepo AC11: run 篇講多倉也能 --auto、exit 4 排除後重跑接著合" {
  line=$(grep -F '報告寫完看 `.task.env` 的 `DK_FINISH`' "$DK_ROOT/skills/run/SKILL.md")
  [[ "$line" == *'多倉'* && "$line" == *'--auto'* && "$line" == *'exit 4'* && "$line" == *'接著合'* ]] \
    || { echo "run 篇結案段缺多倉說明"; false; }
}

@test "wsrepo AC11: init 篇在產品資料夾裡照 DK_REPOS 逐 repo 問測試指令、auto 篇的題目標明 repo" {
  has "$DK_ROOT/skills/init/SKILL.md" 'dk-ws' '照 `DK_REPOS` 逐 repo'
  has "$DK_ROOT/skills/auto/SKILL.md" '多倉' '標明' 'repo'
}

@test "wsrepo AC11: .dkbo/README.md 的 push 段講多 repo 一次推整個產品、ci 與 fix-request 帶 repo 名" {
  f="$DK_ROOT/README.md"
  refute_grep -F '有 upstream（多 repo 專案不支援）' "$f"
  sec=$(section "$f" "## 推送與等 CI")
  line=$(grep -F -- '- 多 repo 專案' <<< "$sec")
  in_section "$line" '整個產品' '一個都不推' '主 repo 最後' 'exit 1' '<名>:<sha>' 'fix-request' 'CI'
  has "$f" '多 repo 專案與沒有自己 worktree 的任務不支援'
}

@test "wsrepo AC11: .dkbo/README.md 的雜務段講多 repo 用 --repo、接與測都在那個 repo" {
  f="$DK_ROOT/README.md"
  refute_grep -F '多 repo 專案的程式雜務只在主 repo 進行' "$f"
  sec=$(section "$f" "## 雜務測試關卡")
  line=$(grep -F -- '- 多 repo 專案' <<< "$sec")
  in_section "$line" '--repo <名>' 'exit 1' 'repo=<名>' 'DK_TEST_CMD_<名>' 'DK_SETUP_CMD_<名>' '非程式雜務'
}

@test "wsrepo AC11: brain 篇寫多 repo 的程式雜務要帶 --repo <名>" {
  has "$DK_ROOT/skills/brain/SKILL.md" '--repo <名>' '多 repo'
}

@test "wsrepo AC11: 兩份頂層 README 的雜務與推送列講多 repo" {
  for f in "$REPO_ROOT/README.md" "$REPO_ROOT/README.en.md"; do
    row=$(grep -E '^\| `dk-chore`' "$f"); in_section "$row" '--repo'
    row=$(grep -E '^\| `dk-ship`' "$f"); in_section "$row" ':<sha>'
  done
}

@test "wsrepo AC11: README 照實作寫多 repo 的推送與雜務：重跑、ci 與 fix-request 的退出碼、沒有測試指令" {
  sec=$(section "$DK_ROOT/README.md" "## 推送與等 CI")
  line=$(grep -F -- '- 多 repo 專案' <<< "$sec")
  in_section "$line" '重跑' '已推的會略過' '只給 sha' 'exit 2' '有紅 3' '不是 `github.com`' '每個紅的 repo 各一份' 'PR'
  sec=$(section "$DK_ROOT/README.md" "## 雜務測試關卡")
  line=$(grep -F -- '- 多 repo 專案' <<< "$sec")
  in_section "$line" '不借主 repo 的' '（repo <名>）' '什麼都不動'
  refute_grep -F '那個 repo 的 `DK_TEST_CMD_<名>`' "$DK_ROOT/skills/brain/SKILL.md"
}

@test "wsrepo AC11: 各篇行數上限" {
  [ "$(wc -l < "$DK_ROOT/LEADER.md")" -le 30 ]
  [ "$(wc -l < "$DK_ROOT/skills/run/SKILL.md")" -le 60 ]
  [ "$(wc -l < "$DK_ROOT/skills/auto/SKILL.md")" -le 40 ]
  [ "$(wc -l < "$DK_ROOT/skills/brain/SKILL.md")" -le 40 ]
}

@test "wsrepo AC11: 本任務條目含升級提醒與尚未實跑" {
  txt=$(changes_text 2026-12-24-wsrepo '升級（產品資料夾與多倉）') || { echo "讀不到本任務條目"; false; }
  in_section "$txt" '- 升級（產品資料夾與多倉）：' '尚未在真的多倉產品上實跑' 'dk-ws' '--auto' 'dk-ship push' '--repo <名>'
}

@test "wsrepo AC11: 小檔還在時格式合規，至多一條測試行" {
  f="$REPO_ROOT/changes/2026-12-24-wsrepo.md"
  [ -f "$f" ] || skip "小檔已在出版時合成"
  bad=$(grep -vnE '^(- |  |$)' "$f" || true)
  [ -z "$bad" ] || { echo "格式不合: $bad"; false; }
  [ "$(grep -c '^- 測試：' "$f")" -le 1 ]
}
