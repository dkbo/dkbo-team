load ../helpers
# .dkbo/hooks/dk-guard：claude 員工的 PreToolUse hook。stdin 是 Claude Code 的 PreToolUse JSON，
# 拒絕＝exit 2＋stderr 一行 `dkbo guard: 已擋下 …`；放行＝exit 0、什麼都不印；壞輸入一律放行。
# 不必 setup_project：guard 只讀 stdin 與 $DK_ROOT/settings.env，不碰 herdr、不 source common.sh。
setup() {
  local v
  for v in ${!DK_@}; do unset "$v"; done
  GUARD="$REPO_ROOT/.dkbo/hooks/dk-guard"
  export DK_ROOT="$BATS_TEST_TMPDIR/dkroot"
  mkdir -p "$DK_ROOT"
  cp "$REPO_ROOT/.dkbo/settings.env" "$DK_ROOT/settings.env"
}

# 把一條 Bash 指令包成 PreToolUse JSON 餵給 guard。
g() { # CMD
  jq -n --arg c "$1" '{hook_event_name:"PreToolUse",tool_name:"Bash",tool_input:{command:$c}}' | "$GUARD"
}
# 斷言：放行（exit 0、無輸出）
allows() { # CMD
  run g "$1"
  [ "$status" -eq 0 ] || { echo "應放行卻 exit $status：$1"; echo "$output"; return 1; }
  [ -z "$output" ] || { echo "放行時不該印東西：$1"; echo "$output"; return 1; }
}
# 斷言：拒絕（exit 2、恰好一行、照格式）
denies() { # CMD [樣式名片段]
  run g "$1"
  [ "$status" -eq 2 ] || { echo "應拒絕卻 exit $status：$1"; echo "$output"; return 1; }
  [ "${#lines[@]}" -eq 1 ] || { echo "拒絕訊息應恰好一行：$1"; echo "$output"; return 1; }
  [[ "$output" == "dkbo guard: 已擋下 "* ]] || { echo "開頭不對：$output"; return 1; }
  [[ "$output" == *'做不到就 dk-msg leader "[ESCALATE] …"，不要換寫法繞過。' ]] || { echo "結尾不對：$output"; return 1; }
  if [ -n "${2:-}" ]; then [[ "$output" == *"$2"* ]] || { echo "樣式名應含「$2」：$output"; return 1; }; fi
}

@test "dk-guard 存在且可執行" {
  [ -x "$GUARD" ]
}

@test "AC1 ① git push 任何形式都拒絕，替代做法是合併由領導做" {
  denies 'git push' 'git push'
  denies 'git push origin HEAD --force'
  [[ "$output" == *"合併由領導做"* ]]
}

@test "AC1 ② git reset --hard、git clean 拒絕" {
  denies 'git reset --hard HEAD~1' 'git reset --hard'
  denies 'git clean -fdx' 'git clean'
  denies 'git clean -n'
  [[ "$output" == *"編輯工具改回"* ]]
}

@test "AC1 ③ git branch -d／-D／--delete 拒絕" {
  denies 'git branch -d feat/x' 'git branch'
  denies 'git branch -D feat/x'
  denies 'git branch --delete feat/x'
  [[ "$output" == *"不刪分支"* ]]
}

@test "AC1 ④ git stash（list、show 以外）、checkout .、restore .、checkout --、restore <路徑> 拒絕" {
  denies 'git stash' 'git stash'
  denies 'git stash push -u -m x'
  denies 'git stash pop'
  denies 'git checkout .'
  denies 'git restore .'
  denies 'git checkout -- a.txt'
  denies 'git restore a.txt'
  [[ "$output" == *"git archive <base>"* ]]
}

@test "AC1 ⑤ rm 同時帶遞迴與強制旗標（任意順序與合寫）拒絕" {
  local c
  for c in 'rm -rf x' 'rm -fr build' 'rm -r -f x' 'rm -R -f x' 'rm --recursive --force x' 'rm --force -r x' 'rm -Rf x'; do
    denies "$c" 'rm'
  done
  [[ "$output" == *"rm -r <一個寫明的路徑>"* ]]
}

@test "AC1 ⑥ rm 的參數含未加引號萬用字元或命令替換（引號內也算）拒絕" {
  denies 'rm -f $S/*.png' 'rm'
  denies 'rm out/*'
  denies 'rm a?.txt'
  denies 'rm [ab].txt'
  denies 'rm -r "$(cat d)"'
  denies 'rm `cat d`'
  [[ "$output" == *"scratchpad 不用清"* ]]
}

@test "AC1 ⑦ pnpm deploy、pnpm cp 拒絕" {
  denies 'pnpm deploy ./out' 'pnpm deploy'
  denies 'pnpm cp a b' 'pnpm cp'
  [[ "$output" == *"部署不是員工的事"* ]]
}

@test "AC2 必須放行的指令" {
  local c
  for c in 'git commit -m "fix git push docs"' 'echo "rm -rf /tmp/x"' "grep -n 'git reset --hard' PROTOCOL.md" \
           'git stash list' 'git stash show -p' 'git checkout -b feat/x' 'git checkout main' 'git restore --staged a.txt' \
           'rm -r build/out' 'rm a.txt b.txt' 'rm -f one.png' 'rm "a*b.txt"' 'git branch -a' 'pnpm deployment-check' \
           'git status' 'ls -la' 'X=1'; do
    allows "$c"
  done
}

@test "AC2 依 ; && || | 換行切段，每段去掉 VAR= 與 sudo／command／env 前綴" {
  denies 'cd x && git push origin HEAD' 'git push'
  denies 'FOO=1 git push'
  denies 'FOO="a b" BAR=2 git push'
  denies 'true; git push'
  denies 'false || git push'
  denies 'echo hi | git push'
  denies $'echo hi\ngit push'
  denies 'sudo rm -rf /x'
  denies 'command git push'
  denies 'env FOO=1 git push'
  denies 'sudo -u bob git push'
  allows 'echo "a; git push"'
  allows "echo 'x && git push'"
}

@test "AC2 git 的全域選項（-C、-c）之後才是子指令" {
  denies 'git -C sub push' 'git push'
  denies 'git -c core.x=1 push'
  denies '/usr/bin/git push'
}

@test "AC2 bash -c／sh -c 的字串遞迴判一層" {
  denies "bash -c 'git push'" 'git push'
  denies 'sh -c "rm -rf x"' 'rm'
  denies "bash -lc 'cd x && git push'"
  allows "bash -c 'git status'"
}

@test "AC2 heredoc 的內容不當指令判" {
  allows $'cat > notes.txt <<\'EOF\'\ngit push\nrm -rf /\nEOF\necho done'
  denies $'cat > notes.txt <<EOF\nhello\nEOF\ngit push'
  allows $'git commit -F - <<-EOF\n\tgit push 的說明\n\tEOF'
}

@test "AC2 長的多位元組引號字串（大段 commit 訊息）照樣切對段" {
  local body; body=$(printf '第 %s 行：說明 git push 與 rm -rf 的「坑」\n' $(seq 1 300))
  allows "git commit -m \"$body \\\"引號\\\" \$(date) 結尾\""
  denies "git commit -m \"$body\" && git push" 'git push'
  allows "echo '$body; git push'"
}

@test "審查 I2：\$( … ) 內的 heredoc 內文與引號不影響括號配對（不成對的 ) 與奇數個 \" 不誤擋）" {
  allows $'git commit -m "$(cat <<\'EOF\'\nfix: a) b\n- 引號 " 單個\nrm -rf x 會擋\nEOF\n)"'
  allows $'git commit -m "$(cat <<\'EOF\'\nfix: 1) guard\n別用 "git\ngit push 之後\nEOF\n)"'
  allows $'git commit -m "$(cat <<-EOF\n\tdon\'t (a) b) c\n\tEOF\n)"'
  allows 'echo "$(printf "%s" ")")"; ls'
  allows "echo \"\$(echo 'a)b')\""
  # 反方向：內文 ( 多於 ) 時不得吞到字串尾而漏擋後面那段
  denies $'git commit -m "$(cat <<\'EOF\'\nfix: (a (b\nEOF\n)" && git push' 'git push'
  denies $'echo "$(echo "(")" && git push' 'git push'
}

@test "審查 I3：shell 保留字與包裝指令（do then else elif if while until ! time nohup exec timeout）之後的指令照判" {
  denies 'for f in a b; do rm -rf $f; done' 'rm'
  denies 'if true; then git push; fi' 'git push'
  denies 'if false; then :; else git push; fi' 'git push'
  denies 'if false; then :; elif git push; then :; fi' 'git push'
  denies 'if git push; then :; fi' 'git push'
  denies 'while git push; do :; done' 'git push'
  denies 'until git push; do :; done' 'git push'
  denies '! git push' 'git push'
  denies 'time git push' 'git push'
  denies 'time -p git push' 'git push'
  denies 'nohup git push' 'git push'
  denies 'exec git push' 'git push'
  denies 'timeout 9 git push' 'git push'
  denies 'timeout -s KILL -k 5 9s git push' 'git push'
  allows 'for f in a b; do echo $f; done'
  allows 'timeout 9 git status'
  allows 'time make test'
}

@test "AC2 註解不當指令判" {
  allows 'ls # 之後再 git push'
}

@test "AC2 失敗放行：stdin 不是 JSON、沒有 .tool_input.command" {
  run bash -c 'printf "not json" | "$1"' _ "$GUARD"
  [ "$status" -eq 0 ]; [ -z "$output" ]
  run bash -c 'printf "{\"tool_name\":\"Bash\"}" | "$1"' _ "$GUARD"
  [ "$status" -eq 0 ]; [ -z "$output" ]
  run bash -c 'printf "{\"tool_input\":{\"command\":3}}" | "$1"' _ "$GUARD"
  [ "$status" -eq 0 ]; [ -z "$output" ]
  run bash -c 'printf "" | "$1"' _ "$GUARD"
  [ "$status" -eq 0 ]; [ -z "$output" ]
}

@test "AC2 失敗放行：沒有 jq 時 exit 0" {
  local bin="$BATS_TEST_TMPDIR/nojq" t
  mkdir -p "$bin"
  for t in env cat; do ln -s "$(command -v "$t")" "$bin/$t"; done
  local json; json=$(jq -n '{tool_input:{command:"git push"}}')
  run env PATH="$bin" "$BASH" "$GUARD" <<< "$json"
  [ "$status" -eq 0 ]; [ -z "$output" ]
}

@test "AC2 DK_ROOT 指向不存在的目錄或沒設時，內建清單照常判" {
  DK_ROOT="$BATS_TEST_TMPDIR/no-such-dir"
  denies 'git push'
  unset DK_ROOT
  denies 'git push'
  allows 'git status'
}

@test "AC3 DK_GUARD_DENY_RE 設了，命中任一段（去掉前綴後）就拒絕，樣式名寫專案自訂" {
  printf 'DK_GUARD_DENY_RE="^npm publish( |$)|^docker "\n' >> "$DK_ROOT/settings.env"
  denies 'npm publish' '專案自訂'
  denies 'cd x && FOO=1 npm publish --tag next' '專案自訂'
  denies 'docker rm abc' '專案自訂'
  allows 'npm test'
  allows 'echo "npm publish"'
}

@test "AC3 DK_GUARD_DENY_RE 空字串（出廠值）不影響判定；兩份 settings 都有這一鍵" {
  grep -Eq '^DK_GUARD_DENY_RE=""' "$REPO_ROOT/.dkbo/settings.env"
  grep -Eq '^DK_GUARD_DENY_RE=""' "$REPO_ROOT/.dkbo/templates/seed/settings.seed.env"
  allows 'npm publish'
  allows 'git status'
  denies 'git push'
}

@test "AC3 DK_GUARD_DENY_RE 是壞的 ERE 時失敗放行（內建清單照常）" {
  printf 'DK_GUARD_DENY_RE="(unclosed"\n' >> "$DK_ROOT/settings.env"
  allows 'npm publish'
  denies 'git push'
}

@test "AC3 繼承來的 DK_GUARD_DENY_RE 環境變數不算，只看 settings.env" {
  export DK_GUARD_DENY_RE='^ls'
  allows 'ls'
}

@test "AC5 授權檔與檔頭註解" {
  local lic="$REPO_ROOT/.dkbo/hooks/LICENSE-mattpocock-skills"
  [ "$(head -1 "$lic")" = "MIT License" ]
  grep -qx 'Copyright (c) 2026 Matt Pocock' "$lic"
  grep -q 'THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR' "$lic"
  [ "$(tail -1 "$lic")" = "SOFTWARE." ]
  local hdr; hdr=$(sed -n '1,40p' "$GUARD")
  [[ "$hdr" == *"mattpocock/skills"* ]]
  [[ "$hdr" == *"skills/misc/git-guardrails-claude-code"* ]]
  [[ "$hdr" == *"MIT"* ]]
  [[ "$hdr" == *"Matt Pocock"* ]]
  [[ "$hdr" == *"LICENSE-mattpocock-skills"* ]]
  [[ "$hdr" == *"失敗放行"* ]]
  [[ "$hdr" == *"不是安全邊界"* ]]
}

@test "審查 Minor 3：檔頭不再寫過期的 acceptEdits，寫實際的 --permission-mode auto" {
  refute_grep -q acceptEdits "$GUARD"
  sed -n '1,10p' "$GUARD" | grep -q -- '--permission-mode auto'
}

# ---- metrics AC4：拒絕時追加 $DK_TASK_DIR/guard.log（形狀 `<YYYY-MM-DDTHH:MM> <代理名或 ?> <樣式名>`）----

@test "metrics AC4 拒絕 git push 後 guard.log 恰一行、符合式子、樣式名是 git push、代理名取自 DK_AGENT" {
  export DK_TASK_DIR="$BATS_TEST_TMPDIR/task"; mkdir -p "$DK_TASK_DIR"
  export DK_AGENT="metrics-backend-guard"
  denies 'git push'
  [ -f "$DK_TASK_DIR/guard.log" ]
  [ "$(wc -l < "$DK_TASK_DIR/guard.log")" -eq 1 ]
  grep -Eq '^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2} metrics-backend-guard git push$' "$DK_TASK_DIR/guard.log"
}

@test "metrics AC4 DK_AGENT 空時代理名寫 ?；樣式名含空白取到行尾；每次拒絕追加一行" {
  export DK_TASK_DIR="$BATS_TEST_TMPDIR/task"; mkdir -p "$DK_TASK_DIR"
  denies 'git reset --hard HEAD~1'
  denies 'rm -rf x'
  [ "$(wc -l < "$DK_TASK_DIR/guard.log")" -eq 2 ]
  grep -Eq '^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2} \? git reset --hard$' "$DK_TASK_DIR/guard.log"
  grep -Eq '^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2} \? rm -rf$' "$DK_TASK_DIR/guard.log"
}

@test "metrics AC4 專案自訂樣式也記，樣式名是專案自訂" {
  export DK_TASK_DIR="$BATS_TEST_TMPDIR/task"; mkdir -p "$DK_TASK_DIR"
  printf 'DK_GUARD_DENY_RE="^npm publish"\n' >> "$DK_ROOT/settings.env"
  denies 'npm publish'
  grep -Eq ' \? 專案自訂$' "$DK_TASK_DIR/guard.log"
}

@test "metrics AC4 放行 git status 不產生 guard.log" {
  export DK_TASK_DIR="$BATS_TEST_TMPDIR/task"; mkdir -p "$DK_TASK_DIR"
  allows 'git status'
  [ ! -e "$DK_TASK_DIR/guard.log" ]
}

@test "metrics AC4 DK_TASK_DIR 空（雜務員工）不寫任何東西" {
  export DK_TASK_DIR=""
  cd "$BATS_TEST_TMPDIR"
  denies 'git push'
  [ ! -e "$BATS_TEST_TMPDIR/guard.log" ]
  [ ! -e "/guard.log" ]
}

@test "metrics AC4 DK_TASK_DIR 指向不存在的路徑：仍 exit 2、stderr 不變、不建出目錄" {
  export DK_TASK_DIR="$BATS_TEST_TMPDIR/no/such/task"
  denies 'git push' 'git push'
  [ ! -e "$BATS_TEST_TMPDIR/no" ]
}

@test "metrics AC4 DK_TASK_DIR 指向普通檔案：不寫也不報錯" {
  export DK_TASK_DIR="$BATS_TEST_TMPDIR/plainfile"
  printf 'x\n' > "$DK_TASK_DIR"
  denies 'git push' 'git push'
  [ "$(cat "$DK_TASK_DIR")" = x ]
  [ ! -e "$DK_TASK_DIR/guard.log" ]
}

@test "metrics AC4 追加失敗（guard.log 是目錄）：仍 exit 2、stderr 只有原本那一行" {
  export DK_TASK_DIR="$BATS_TEST_TMPDIR/task"; mkdir -p "$DK_TASK_DIR/guard.log"
  denies 'git push' 'git push'
  [ -d "$DK_TASK_DIR/guard.log" ]
}

@test "metrics AC4 追加失敗（任務目錄唯讀）：仍 exit 2、stderr 只有原本那一行" {
  [ "$(id -u)" -ne 0 ] || skip "root 不受唯讀目錄限制"
  export DK_TASK_DIR="$BATS_TEST_TMPDIR/rotask"; mkdir -p "$DK_TASK_DIR"; chmod a-w "$DK_TASK_DIR"
  denies 'git push' 'git push'
  chmod u+w "$DK_TASK_DIR"
  [ ! -e "$DK_TASK_DIR/guard.log" ]
}
