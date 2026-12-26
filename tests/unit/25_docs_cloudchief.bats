load ../helpers
setup() { setup_project; DOC="$DK_ROOT/CLOUD.md"; }
teardown() { teardown_project; }

# 雲端總管說明的文件斷言（AC7–AC10）。

has() { # FILE WORD…
  local f="$1" w; shift
  for w in "$@"; do
    grep -qF -- "$w" "$f" || { echo "$f 缺 $w"; return 1; }
  done
}

section() { # FILE HEADING：印出該 ## 節的內文（code block 裡的 ## 不算標題）
  awk -v h="## $2" '/^```/{c = !c} !c && /^## /{s = ($0 == h); next} s' "$1"
}

setup_script() { # 印出環境設定段裡以 #!/bin/bash 開頭的那個 code block
  section "$DOC" '環境設定' | awk '
    /^```/ { if (on) exit; open = !open; first = open; next }
    first { first = 0; if ($0 == "#!/bin/bash") on = 1 }
    on'
}

@test "cloudchief AC7: CLOUD.md 的七段依序，限制段寫清楚只支援哪個雲端" {
  got=$(awk '/^```/{c = !c; next} !c && /^## /' "$DOC")
  want=$(printf '## %s\n' 限制 三種角色 流程 授權界線 已知限制 環境設定 交代範本)
  [ "$got" = "$want" ] || { echo "$got"; false; }
  section "$DOC" '限制' > limit.txt
  has limit.txt '選用' '只支援 Claude Code 雲端' 'herdr' 'Claude、Codex、agy' 'PR'
}

@test "cloudchief AC8: 不含 email 與環境、session ID，附官方文件連結，沒做過的標未驗證" {
  [ "$(grep -cE "[[:alnum:]._-]+@[[:alnum:]-]+\.|env_|session_" "$DOC")" -eq 0 ]
  has "$DOC" 'https://code.claude.com/docs/en/claude-code-on-the-web' \
    'https://code.claude.com/docs/en/cloud-environments'
  section "$DOC" '流程' > flow.txt
  for w in '回傳一則訊息' '自己封存'; do
    grep -F -- "$w" flow.txt | grep -qF '（已驗證）' || { echo "流程的「$w」沒標已驗證"; false; }
  done
  grep -F '全自動：' flow.txt | grep -qF '（未驗證）'
}

@test "cloudchief: 在總管說一次就全自動，只認原話、要核對、範圍寫死" {
  section "$DOC" '授權界線' > auth.txt
  has auth.txt '逐字照抄' '不能代擬' '核對' '找不到、讀不到或對不上就停下來問你' '不換方法繞過'
  grep -F '只涵蓋' auth.txt | grep -qF '合併進收件分支'
  grep -F '每次都要另外問你' auth.txt > ask.txt
  has ask.txt '發正式版' '`master`' '刪除' '權限'
  section "$DOC" '交代範本' | awk '/^```/{n++; next} n == 1' > block.txt
  has block.txt '總管 session 的連結' '逐字照抄' '對不上就停下來問使用者' '只涵蓋'
}

@test "cloudchief AC9: 環境設定寫了建環境、網路等級與起 herdr" {
  section "$DOC" '環境設定' > env.txt
  has env.txt 'New environment' 'Limited' '套件管理器' 'herdr server' 'herdr workspace create' '未驗證'
}

@test "cloudchief AC9: setup script 語法過、repo 名只寫一處" {
  setup_script > setup.sh
  [ -s setup.sh ]
  bash -n setup.sh
  if command -v shellcheck >/dev/null; then shellcheck setup.sh; fi
  [ "$(grep -c 'dkbo-team' setup.sh)" -eq 1 ]
  grep -qx 'REPO=dkbo-team.*' setup.sh
}

@test "cloudchief AC9: setup script 換 repo 名後在暫存 HOME 跑得完" {
  setup_script | sed 's/^REPO=dkbo-team/REPO=myrepo/' > setup.sh
  mkdir -p bin home myrepo/.dkbo
  printf '#!/bin/sh\necho "herdr 0.9.5"\n' > bin/herdr
  printf '#!/bin/sh\nexit 1\n' > bin/curl
  chmod +x bin/herdr bin/curl
  echo 'touch installed' > myrepo/.dkbo/install.sh
  run env HOME="$PWD/home" PATH="$PWD/bin:$PATH" bash setup.sh
  [ "$status" -eq 0 ]
  [ -z "$output" ] || { echo "$output"; false; }
  [ -f myrepo/installed ]
  p=$(cd myrepo && pwd -P)
  jq -e --arg p "$p" '.hasCompletedOnboarding and .projects[$p].hasTrustDialogAccepted' home/.claude.json
}

@test "cloudchief AC9: 交代範本是一個 code block，七項都有" {
  section "$DOC" '交代範本' > tpl.txt
  [ "$(grep -c '^```' tpl.txt)" -eq 2 ]
  awk '/^```/{n++; next} n == 1' tpl.txt > block.txt
  has block.txt '需求' '範圍' '不做' '分支' '停下來' '親口' '結束後'
}

@test "cloudchief AC10: 兩份 README 各有一小段與文件清單連到 CLOUD.md" {
  for f in "$REPO_ROOT/README.md" "$REPO_ROOT/README.en.md"; do
    [ "$(grep -cF '](.dkbo/CLOUD.md)' "$f")" -eq 2 ] || { echo "$f 要有兩個連結"; false; }
  done
  section "$REPO_ROOT/README.md" '文件' | grep -qF '](.dkbo/CLOUD.md)'
  section "$REPO_ROOT/README.en.md" 'Documents' | grep -F '](.dkbo/CLOUD.md)' | grep -qF 'Chinese'
  [ "$(grep -F '](.dkbo/CLOUD.md)' "$REPO_ROOT/README.en.md" | grep -cF 'Chinese')" -eq 2 ]
}

@test "cloudchief AC8: 推得與沒做過的事標未驗證，用詞一致" {
  [ "$(grep -c '未實測' "$DOC")" -eq 0 ]
  grep -F 'dk-ship' "$DOC" | grep -qF '（未驗證）'
  grep -F '雲端・任務名」，' "$DOC" | grep -qF '（已驗證）'
  section "$DOC" '已知限制' > limits.txt
  grep -F '官方文件沒有說明' limits.txt > line.txt
  has line.txt '](https://code.claude.com/docs/en/claude-code-on-the-web)' \
    '](https://code.claude.com/docs/en/cloud-environments)'
}

@test "cloudchief AC9: 起 herdr 之後寫了怎麼跑 dkbo" {
  section "$DOC" '環境設定' > env.txt
  has env.txt 'root pane id' 'workspace id' 'export HERDR_ENV=1' 'export HERDR_PANE_ID=' \
    'export HERDR_WORKSPACE_ID=' 'dk-task-new' 'dk-brief-review' 'dk-leader <短名> --run' \
    'process.md' 'messages.log'
}

@test "cloudchief AC9: 交代範本指人一律寫使用者" {
  section "$DOC" '交代範本' | awk '/^```/{n++; next} n == 1' > block.txt
  has block.txt '問使用者' '等使用者'
  refute_grep -F '我' block.txt
}
