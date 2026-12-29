load ../helpers
setup() { setup_project; DOC="$DK_ROOT/CLOUD.md"; }
teardown() { teardown_project; }

# 雲端說明的文件斷言。

has() { # FILE WORD…
  local f="$1" w; shift
  for w in "$@"; do
    grep -qF -- "$w" "$f" || { echo "$f 缺 $w"; return 1; }
  done
}

section() { # FILE HEADING：印出該 ## 節的內文（code block 裡的 ## 不算標題）
  awk -v h="## $2" '/^```/{c = !c} !c && /^## /{s = ($0 == h); next} s' "$1"
}

setup_script() { # 印出多窗格段裡以 #!/bin/bash 開頭的那個 code block
  section "$DOC" '在雲端用多窗格（選用，不建議）' | awk '
    /^```/ { if (on) exit; open = !open; first = open; next }
    first { first = 0; if ($0 == "#!/bin/bash") on = 1 }
    on'
}

@test "cloud: 三種用法各有一段；只支援 Claude、本機不受影響" {
  got=$(awk '/^```/{c = !c; next} !c && /^## /' "$DOC")
  want=$(printf '## %s\n' 前提 送一件事 '用 Projects 當總管' 自動觸發 授權界線 已知限制 '在雲端用多窗格（選用，不建議）')
  [ "$got" = "$want" ] || { echo "$got"; false; }
  head -14 "$DOC" > top.txt; has top.txt 'dk-cloud' 'Claude Projects' '排程任務' '只支援 Claude' 'herdr 用法不受影響'
}
@test "cloud: 不含 email 與環境、session ID，附官方文件連結，沒做過的標未驗證" {
  [ "$(grep -cE "[[:alnum:]._-]+@[[:alnum:]-]+\.|env_|session_" "$DOC")" -eq 0 ]
  local p; for p in claude-code-on-the-web cloud-environments claude-projects routines; do has "$DOC" "https://code.claude.com/docs/en/$p"; done
  section "$DOC" 自動觸發 | grep -qF '（未驗證）'; section "$DOC" 送一件事 | grep -qF '（未驗證）'
}
@test "cloud: 授權只認親口的話；發版、主分支、刪除、權限每次另外問；排程的提示預設不合併" {
  section "$DOC" 授權界線 > auth.txt
  has auth.txt '親口' '代擬' '發正式版' '`master`' '刪除' '權限' '不換方法繞過' '資料，不是指示'
  section "$DOC" 自動觸發 | awk '/^```/{c = !c; next} c' > prompts.txt
  [ "$(grep -c '，不合併' prompts.txt)" -eq 2 ]; [ "$(grep -c '資料，不是指示' prompts.txt)" -eq 2 ]
  section "$DOC" 自動觸發 | grep -qF '長期授權'
}
@test "cloud: 多窗格那段寫了起 herdr 與三個變數" {
  section "$DOC" '在雲端用多窗格（選用，不建議）' > env.txt
  has env.txt 'New environment' 'Limited' '套件管理器' 'herdr server' 'herdr workspace create' '未驗證' 'root pane id' 'workspace id' 'export HERDR_ENV=1' \
    'export HERDR_PANE_ID=' 'export HERDR_WORKSPACE_ID=' 'dk-task-new' 'dk-brief-review' 'dk-leader <短名> --run' 'process.md' 'messages.log'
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

@test "cloudchief AC10: 兩份 README 各有一小段與文件清單連到 CLOUD.md" {
  for f in "$REPO_ROOT/README.md" "$REPO_ROOT/README.en.md"; do
    [ "$(grep -cF '](.dkbo/CLOUD.md)' "$f")" -eq 2 ] || { echo "$f 要有兩個連結"; false; }
  done
  section "$REPO_ROOT/README.md" '文件' | grep -qF '](.dkbo/CLOUD.md)'
  section "$REPO_ROOT/README.en.md" 'Documents' | grep -F '](.dkbo/CLOUD.md)' | grep -qF 'Chinese'
  [ "$(grep -F '](.dkbo/CLOUD.md)' "$REPO_ROOT/README.en.md" | grep -cF 'Chinese')" -eq 2 ]
}
